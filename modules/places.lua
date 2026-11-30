-- places: motel rooms, apartments and houses you rent or buy (the list is in data/places.lua, the rules
-- are checked in server/places.lua). walk into a circle and press E:
--   free        a menu with the price: rent it or buy it
--   somebody's  locked (it says whose)
--   a key       you can open the stash
--   yours       rest, stash, wardrobe, keys (give one to the nearest person, take it back), give it up
-- a place whose rent could not be paid is locked until you pay, nothing in it is lost.
-- the menu itself (rows and controls) is in modules/menu.lua.

local M = FrameOS.menu

local function money(n)
    return FrameOS.formatMoney and FrameOS.formatMoney(n) or ('$' .. n)
end

-- the pushed state of one place: nil when it is not yours, else { kind, paidUntil, locked }
local function mine(id)
    return FrameOS.data.places and FrameOS.data.places[id]
end

-- what the server says about a place that is not free: { state = 'mine' | 'key' | 'taken', owner, keys }
local function info(id)
    return FrameOS.data.placeInfo and FrameOS.data.placeInfo[id]
end

local function daysLeft(state)
    if not state.paidUntil then return nil end
    local now = FrameOS.data.now or state.paidUntil
    return math.max(0, math.ceil((state.paidUntil - now) / 86400))
end

local busy = false
local closeMenu = nil
function FrameOS.closePlaceMenu() if closeMenu then closeMenu() end end   -- shells.lua: you were let in

-- the menu for one place. what you pick is done after the menu closes (rest and stash have screens of their own).
local function openPlace(id)
    local place = Config.places[id]
    busy = true
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)

    local result = nil     -- 'enter', 'rest', 'stash', 'wardrobe'
    local hasInside = Config.shellOf(id) ~= nil and FrameOS.enterPlace ~= nil
    local shell = Config.shellOf(id)
    local walk = Config.walkinOf(id)                       -- a walk-in: the real door, the lock is in the menu
    local interior = hasInside or walk ~= nil              -- stash and wardrobe are inside, not at the door
    local restInside = (hasInside and shell.rest ~= nil) or (walk ~= nil and walk.rest ~= nil)
    local leave = false
    closeMenu = function() leave = true end
    local function row(label, text, fn)
        return { label = label, text = function() return text or '' end, enter = fn }
    end

    local function doorRow()
        local open = FrameOS.doorsOpen and FrameOS.doorsOpen[id]
        return row('Door', open and 'unlocked, press to lock' or 'locked, press to unlock', function()
            local answer = FrameOS.request('placeDoor', id)
            if answer then
                FrameOS.notify(answer.open and 'The door is unlocked' or 'The door is locked')
                Wait(300)
            end
        end)
    end

    local pages = { main = { title = place.name, build = function()
        local state = mine(id)
        local about = info(id)
        local rows = {}
        if not about then
            -- free
            if place.kind == 'rent' then
                table.insert(rows, row('Rent it', money(place.rent) .. ' a week', function()
                    if FrameOS.request('placeBuy', id) then
                        FrameOS.notify('You rent ' .. place.name)
                    end
                end))
            else
                table.insert(rows, row('Buy it', money(place.price), function()
                    if FrameOS.request('placeBuy', id) then
                        FrameOS.notify('You bought ' .. place.name)
                    end
                end))
            end
            if not interior then
                table.insert(rows, row('Stash', place.stash .. ' kg'))
            end
        elseif about.state == 'taken' then
            table.insert(rows, row('Locked', 'belongs to ' .. (about.owner or 'someone')))
            if hasInside or walk then
                table.insert(rows, row('Ring the doorbell', nil, function()
                    if FrameOS.request('placeRing', id) then
                        FrameOS.notify('You rang the doorbell')
                    end
                end))
            end
        elseif about.state == 'key' then
            table.insert(rows, row('You have a key', 'from ' .. (about.owner or 'the owner')))
            if hasInside and about.open then
                table.insert(rows, row('Go inside', nil, function() result = 'enter'; leave = true end))
            end
            if walk and about.open then
                table.insert(rows, doorRow())
            end
            if about.open then
                if not interior then
                    table.insert(rows, row('Stash', place.stash .. ' kg', function() result = 'stash'; leave = true end))
                end
            else
                table.insert(rows, row('Locked', 'the rent is not paid'))
            end
        elseif state and state.locked then
            table.insert(rows, row('Pay the rent', money(place.rent), function()
                if FrameOS.request('placePay', id) then
                    FrameOS.notify('Rent paid')
                end
            end))
        elseif state then
            if hasInside then
                table.insert(rows, row('Go inside', nil, function() result = 'enter'; leave = true end))
            end
            if not restInside then
                table.insert(rows, row('Rest and save', nil, function() result = 'rest'; leave = true end))
            end
            if walk then
                table.insert(rows, doorRow())
            end
            if not interior then   -- with a shell or a walk-in the stash and wardrobe are inside
                table.insert(rows, row('Stash', place.stash .. ' kg', function() result = 'stash'; leave = true end))
                table.insert(rows, row('Wardrobe', nil, function() result = 'wardrobe'; leave = true end))
            end
            table.insert(rows, row('Keys', #((about and about.keys) or {}) .. ' given out', function() M.openPage('keys') end))
            if state.kind == 'rent' then
                local days = daysLeft(state)
                table.insert(rows, row('Rent paid for', days .. (days == 1 and ' day' or ' days') .. '  (taken from your bank)'))
            end
        end
        if state and about and about.state == 'mine' then
            local text = state.kind == 'own' and ('back ' .. money(math.floor((place.price or 0) * Config.placeRefund))) or ''
            table.insert(rows, row('Give it up', text, function()
                if FrameOS.request('placeLeave', id) then
                    FrameOS.notify('You gave up ' .. place.name)
                end
            end))
        end
        return rows
    end },
    keys = { title = place.name .. ' keys', build = function()
        local rows = {}
        table.insert(rows, row('Give a key to the nearest person', nil, function()
            local answer = FrameOS.request('placeKey', id, 'give')
            if answer then
                FrameOS.notify('You gave a key to ' .. tostring(answer.name))
                Wait(300)
            end
        end))
        local about = info(id)
        for _, key in ipairs(about and about.keys or {}) do
            table.insert(rows, row(key.name, 'take the key back', function()
                if FrameOS.request('placeKey', id, 'take', key.license) then
                    FrameOS.notify('Took the key back from ' .. key.name)
                    Wait(300)
                end
            end))
        end
        return rows
    end } }

    FrameOS.uiHidden = true
    local ok, err = pcall(M.run, {
        pages = pages,
        finished = function() return leave end,
        root = function() leave = true end,
    })
    FrameOS.uiHidden = false
    closeMenu = nil
    FreezeEntityPosition(PlayerPedId(), false)
    busy = false
    if not ok then
        print('[FrameOS] place menu error: ' .. tostring(err))
        return
    end
    if result == 'enter' then
        FrameOS.enterPlace(id)
    elseif result == 'rest' and FrameOS.rest then
        if FrameOS.request('placeStatus') then (FrameOS.homeRest or FrameOS.rest)() end
    elseif result == 'stash' and FrameOS.openStorage then
        FrameOS.openStorage('stash', id)
    elseif result == 'wardrobe' and FrameOS.openWardrobe then
        FrameOS.openWardrobe('place', id)
    end
end

-- ---------------------------------------------------------------- map icons and circles

local blips = {}    -- id -> blip, or group name -> blip
local function blipFor(id, place)
    return place.group or id
end
for id, place in pairs(Config.places) do
    local key = blipFor(id, place)
    if not blips[key] then
        local at = place.group and Config.placeGroups[place.group] or place
        local b = FrameOS.addBlip(at.x, at.y, at.z, Config.placeBlip.sprite, Config.placeBlip.free, at.name or place.name)
        if b then blips[key] = b end
    end
end

-- green when you have the place (or a room in the group), yellow when not
local function recolor()
    local owned = {}
    for id, place in pairs(Config.places) do
        if mine(id) then owned[blipFor(id, place)] = true end
    end
    for key, b in pairs(blips) do
        SetBlipColour(b, owned[key] and Config.placeBlip.mine or Config.placeBlip.free)
    end
end

CreateThread(function()
    local nextBlips = 0
    while true do
        local sleep = 500
        if not busy and FrameOS.loaded then
            if GetGameTimer() > nextBlips then
                nextBlips = GetGameTimer() + 5000
                recolor()
            end
            local coords = GetEntityCoords(PlayerPedId())
            for id, place in pairs(Config.places) do
                local dist = #(coords - vector3(place.x, place.y, place.z))
                if dist < 25.0 then
                    sleep = 0
                    local owned = mine(id)
                    local color = owned and { 80, 220, 120 } or { 255, 200, 80 }
                    DrawMarker(1, place.x, place.y, place.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.3, 1.3, 0.5,
                        color[1], color[2], color[3], 140, false, false, 2, false, nil, nil, false)
                    if dist < 1.5 and FrameOS.onFoot() then
                        FrameOS.help('Press ~INPUT_CONTEXT~ for ' .. place.name)
                        if IsControlJustPressed(0, 38) then
                            FrameOS.request('placeStatus')   -- settles the rent first, the new state arrives with the data
                            Wait(300)
                            openPlace(id)
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- at spawn: settle the rent and warn about a rent that is nearly out or a locked place
FrameOS.onSpawn(function()
    local waited = 0
    while not FrameOS.loaded and waited < 15000 do
        Wait(100)
        waited = waited + 100
    end
    if not FrameOS.loaded then return end
    FrameOS.ask('placeStatus')
    Wait(500)
    for id, state in pairs(FrameOS.data.places or {}) do
        local place = Config.places[id]
        if place and state.locked then
            FrameOS.notify(place.name .. ': the rent could not be paid, pay it at the door')
        elseif place and state.kind == 'rent' and daysLeft(state) and daysLeft(state) <= 1 then
            FrameOS.notify(place.name .. ': rent is due soon, keep ' .. money(place.rent) .. ' in the bank')
        end
    end
end)
