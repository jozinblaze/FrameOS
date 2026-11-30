-- places: motel rooms, apartments and houses you rent or buy (the list is in data/places.lua, the rules
-- are checked in server/places.lua). there is no circle: walk up to the door point (Config.placeMarkers draws it while you measure) and the line on screen says what E does:
--   free        a menu with the price: rent it or buy it, then a confirm page (nothing is paid before it)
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
            -- the price is shown, and nothing is paid until you confirm on the next page
            if place.kind == 'rent' then
                table.insert(rows, row('Rent it', money(place.rent) .. ' a week', function() M.openPage('confirmBuy') end))
            else
                table.insert(rows, row('Buy it', money(place.price), function() M.openPage('confirmBuy') end))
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
            table.insert(rows, row('Give it up', text, function() M.openPage('confirmLeave') end))
        end
        return rows
    end },
    confirmBuy = { title = place.name, build = function()
        local rent = place.kind == 'rent'
        return {
            row(rent and 'Confirm: rent it' or 'Confirm: buy it', rent and (money(place.rent) .. ' a week, from your cash or bank') or money(place.price), function()
                if FrameOS.request('placeBuy', id) then
                    FrameOS.notify((rent and 'You rent ' or 'You bought ') .. place.name)
                end
                leave = true
            end),
            row('Cancel', nil, function() M.goBack() end),
        }
    end },
    confirmLeave = { title = 'Give up ' .. place.name .. '?', build = function()
        local state = mine(id)
        local back = state and state.kind == 'own' and math.floor((place.price or 0) * Config.placeRefund) or 0
        return {
            row('Confirm: give it up', back > 0 and ('you get back ' .. money(back)) or 'the stash must be empty', function()
                if FrameOS.request('placeLeave', id) then
                    FrameOS.notify('You gave up ' .. place.name)
                    leave = true
                else
                    M.goBack()
                end
            end),
            row('Cancel', nil, function() M.goBack() end),
        }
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

-- an error in what a key does must never end the loop below, or every door point would be dead until a restart
local function safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print('[FrameOS] place prompt error: ' .. tostring(err)) end
end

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
                    sleep = math.min(sleep, 100)   -- min: with many rooms close by, a later one must not slow the loop down again
                    if Config.placeMarkers then   -- only for measuring: the door point is not drawn
                        sleep = 0
                        DrawMarker(1, place.x, place.y, place.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.3, 1.3, 0.5,
                            255, 200, 80, 140, false, false, 2, false, nil, nil, false)
                    end
                    if dist < 1.5 and FrameOS.onFoot() then
                        sleep = 0
                        local about = info(id)
                        local owned = about and (about.state == 'mine' or about.state == 'key')
                        local walk = Config.walkinOf(id)
                        if owned and walk and walk.doors and #walk.doors > 0 then
                            -- a walk-in with real doors: the prompt is at the doors (modules/walkins.lua), nothing here
                        elseif owned then
                            -- your own place with no real door (a shell room): E goes in, G is the menu
                            local state = mine(id)
                            local usable = (about.state == 'mine' and not (state and state.locked)) or (about.state == 'key' and about.open)
                            if usable and Config.shellOf(id) and FrameOS.enterPlace then
                                FrameOS.help('Press ~INPUT_CONTEXT~ to go in    ~INPUT_DETONATE~ for options')
                                if IsControlJustPressed(0, 38) then
                                    safe(function() FrameOS.request('placeStatus'); FrameOS.enterPlace(id) end)
                                end
                            else
                                FrameOS.help('Press ~INPUT_CONTEXT~ for ' .. place.name)
                                if IsControlJustPressed(0, 38) then safe(FrameOS.openPlaceMenu, id) end
                            end
                            if IsControlJustPressed(0, 47) then safe(FrameOS.openPlaceMenu, id) end
                        else
                            -- free, or somebody else's: the menu has the price and the doorbell
                            FrameOS.help('Press ~INPUT_CONTEXT~ for ' .. place.name)
                            if IsControlJustPressed(0, 38) then safe(FrameOS.openPlaceMenu, id) end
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

-- ---------------------------------------------------------------- the menu and the key commands (no circle needed)

-- the place menu of one place (the door prompt's G key, /housemenu)
function FrameOS.openPlaceMenu(id)
    if busy or not Config.places[id] then return end
    FrameOS.request('placeStatus')   -- settles the rent first, the new state arrives with the data
    Wait(300)
    openPlace(id)
end

-- which of your places you are standing in: inside its shell, or inside the zone of a walk-in
local function placeHere()
    local shellId = FrameOS.currentShellPlace and FrameOS.currentShellPlace()
    if shellId then return shellId end
    local c = GetEntityCoords(PlayerPedId())
    for id, w in pairs(Config.walkins or {}) do
        if Config.walkinOf(id) and info(id) and (info(id).state == 'mine' or info(id).state == 'key') and Config.inZone(w.zone, c.x, c.y, c.z) then
            return id
        end
    end
    return nil
end

FrameOS.command('housemenu', 'opens the menu of the place you are inside (lock, keys, give up)', function()
    local id = placeHere()
    if not id then
        FrameOS.notify('You are not inside one of your places')
        return
    end
    FrameOS.openPlaceMenu(id)
end)

FrameOS.command('givekeys', 'gives a key to the place you are in (or at the door of) to a player, example: /givekeys 3', function(source, args)
    local target = tonumber(args[1])
    if not target then
        FrameOS.notify('Usage: /givekeys <player id>')
        return
    end
    local id = placeHere() or FrameOS.nearestOwnPlace and FrameOS.nearestOwnPlace()
    if not id then
        FrameOS.notify('Stand inside your place or at its door')
        return
    end
    local answer = FrameOS.request('placeKey', id, 'give', target)
    if answer then FrameOS.notify('You gave a key to ' .. tostring(answer.name)) end
end)

FrameOS.command('takekeys', 'takes a key back from a player, example: /takekeys 3', function(source, args)
    local target = tonumber(args[1])
    if not target then
        FrameOS.notify('Usage: /takekeys <player id>')
        return
    end
    local id = placeHere() or FrameOS.nearestOwnPlace and FrameOS.nearestOwnPlace()
    if not id then
        FrameOS.notify('Stand inside your place or at its door')
        return
    end
    local answer = FrameOS.request('placeKey', id, 'take', target)
    if answer then FrameOS.notify('Took the key back from ' .. tostring(answer.name)) end
end)

-- your own place whose door point or real door is within 3 m (for the key commands when you are outside)
function FrameOS.nearestOwnPlace()
    local c = GetEntityCoords(PlayerPedId())
    local best, bestDist = nil, 3.0
    for id, place in pairs(Config.places) do
        local state = mine(id)
        if state then
            local d = #(c - vector3(place.x, place.y, place.z))
            local w = Config.walkins and Config.walkins[id]
            for _, door in ipairs(w and w.doors or {}) do
                d = math.min(d, #(c - vector3(door.x, door.y, door.z)))
            end
            if d < bestDist then best, bestDist = id, d end
        end
    end
    return best
end
