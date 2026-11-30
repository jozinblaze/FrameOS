-- walk-ins: places inside the real map (data/walkins.lua). this file does three things:
--   1. locks the real doors. every door starts locked, the server says which places are open (the event frameos:doors)
--   2. draws the circles inside (stash G, wardrobe H, rest E) and lets the owner answer the doorbell with Y
--   3. the admin tools for measuring one: /zoneadd, /walkspot, /doorinfo, /doorsave (see the top of data/walkins.lua)
-- the server checks everything again (placeAccess), the client only decides what to draw.
--   FrameOS.doorsOpen    place id -> true while the doors are open (the door menu in places.lua reads it)

FrameOS.doorsOpen = {}

-- ---------------------------------------------------------------- the real doors

local registered = {}

local function applyDoors()
    for id, w in pairs(Config.walkins) do
        if Config.walkinOf(id) then
            local open = FrameOS.doorsOpen[id] == true
            for index, door in ipairs(w.doors or {}) do
                local hash = joaat('frameos_' .. id .. '_' .. index)
                if not registered[hash] then
                    AddDoorToSystem(hash, door.model, door.x, door.y, door.z, false, false, false)
                    registered[hash] = true
                end
                DoorSystemSetDoorState(hash, open and 0 or 1, false, true)   -- 0 unlocked, 1 locked
            end
        end
    end
end

RegisterNetEvent('frameos:doors', function(open)
    FrameOS.doorsOpen = open or {}
    applyDoors()
end)

CreateThread(function()
    applyDoors()                       -- everything locked until the server says otherwise
    while not FrameOS.loaded do Wait(500) end
    local answer = FrameOS.request('doorStates')
    if answer and answer.open then
        FrameOS.doorsOpen = answer.open
        applyDoors()
    end
    -- doors that stream back in forget nothing, but a second look now and then is cheap
    while true do
        Wait(30000)
        applyDoors()
    end
end)

-- ---------------------------------------------------------------- inside: the circles and the doorbell

local ringing = nil    -- { id, name, ends }

RegisterNetEvent('frameos:doorbell', function(id, who, name)
    local w = Config.walkinOf(id)
    if not w then return end
    ringing = { id = id, name = name, ends = GetGameTimer() + 20000 }
end)

local function role(id)
    local state = FrameOS.data.placeInfo and FrameOS.data.placeInfo[id]
    if not state then return nil end
    if state.state == 'mine' then return 'owner' end
    if state.state == 'key' and state.open then return 'key' end
    return nil
end

CreateThread(function()
    while true do
        local sleep = 700
        if FrameOS.loaded and not FrameOS.uiHidden then
            local coords = GetEntityCoords(PlayerPedId())
            for id, w in pairs(Config.walkins) do
                local mineRole = Config.walkinOf(id) and role(id)
                if mineRole and Config.inZone(w.zone, coords.x, coords.y, coords.z) then
                    sleep = 0
                    local list = {
                        { p = w.stash,    color = { 255, 200, 80 },  text = 'Press ~INPUT_DETONATE~ for the stash', key = 47, what = 'stash' },
                        { p = w.wardrobe, color = { 160, 255, 160 }, text = 'Press H for the wardrobe',             key = 74, what = 'wardrobe', owner = true },
                        { p = w.rest,     color = { 150, 190, 255 }, text = 'Press ~INPUT_CONTEXT~ to rest and save', key = 38, what = 'rest', owner = true },
                    }
                    for _, spot in ipairs(list) do
                        if spot.p and (mineRole == 'owner' or not spot.owner) then
                            local pos = vector3(spot.p.x, spot.p.y, spot.p.z)
                            local dist = #(coords - pos)
                            if dist < 12.0 then
                                DrawMarker(1, pos.x, pos.y, pos.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.4,
                                    spot.color[1], spot.color[2], spot.color[3], 140, false, false, 2, false, nil, nil, false)
                                if dist < 1.3 and FrameOS.onFoot() then
                                    FrameOS.help(spot.text)
                                    if IsControlJustPressed(0, spot.key) then
                                        if spot.what == 'stash' and FrameOS.openStorage then
                                            FrameOS.openStorage('stash', id)
                                        elseif spot.what == 'wardrobe' and FrameOS.openWardrobe then
                                            FrameOS.openWardrobe('place', id)
                                        elseif spot.what == 'rest' and FrameOS.rest then
                                            if FrameOS.request('placeStatus') and FrameOS.request('placeRest', id) then (FrameOS.homeRest or FrameOS.rest)() end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        -- somebody rang: the owner or a key holder inside answers with Y
        if ringing then
            if GetGameTimer() > ringing.ends then
                ringing = nil
            else
                local w = Config.walkins[ringing.id]
                local coords = GetEntityCoords(PlayerPedId())
                if w and Config.inZone(w.zone, coords.x, coords.y, coords.z) then
                    if not ringing.told then
                        ringing.told = true
                        local place = Config.places[ringing.id]
                        FrameOS.notify(ringing.name .. ' is at the door of ' .. (place and place.name or 'your place') .. '. Press Y to open it')
                    end
                    sleep = 0
                    if IsControlJustPressed(0, 246) then
                        local id = ringing.id
                        ringing = nil
                        if FrameOS.request('placeDoorOpen', id) then
                            FrameOS.notify('The door is open for a moment')
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- ---------------------------------------------------------------- the door prompt
-- walk up to one of the real doors of a place that is yours (or you hold the key to) and press E to lock or unlock it.
-- no circle: the doors are the ones saved in data/walkins.lua. the server decides, it checks the key and that you are
-- at the door, and every player is told the new state (the frameos:doors event above).

local pending = false

CreateThread(function()
    while true do
        local sleep = 400
        if FrameOS.loaded and not FrameOS.uiHidden and FrameOS.onFoot() then
            local coords = GetEntityCoords(PlayerPedId())
            local reach = Config.doorReach or 1.6
            for id, w in pairs(Config.walkins) do
                if Config.walkinOf(id) and role(id) then
                    for _, door in ipairs(w.doors or {}) do
                        local flat = #(vector3(coords.x, coords.y, 0.0) - vector3(door.x, door.y, 0.0))
                        if flat < reach and math.abs(coords.z - door.z) < 2.5 then
                            -- the bed has an E of its own: it wins when you stand on it. the door point does NOT count:
                            -- it can sit right at the door (Floyd's apartment) and the owner gets this prompt there
                            local atRest = w.rest and #(coords - vector3(w.rest.x, w.rest.y, w.rest.z)) < 1.5
                            if not atRest then
                                sleep = 0
                                local open = FrameOS.doorsOpen[id] == true
                                FrameOS.help((open and 'Unlocked. Press ~INPUT_CONTEXT~ to lock' or 'Locked. Press ~INPUT_CONTEXT~ to unlock') .. '    ~INPUT_DETONATE~ for options')
                                if IsControlJustPressed(0, 47) and FrameOS.openPlaceMenu then FrameOS.openPlaceMenu(id) end
                                if IsControlJustPressed(0, 38) and not pending then
                                    pending = true
                                    -- pcall: an error in here must never kill this loop, or the prompt would be gone until a restart
                                    local ok, err = pcall(function()
                                        local answer = FrameOS.request('placeDoor', id, not open)
                                        if answer then
                                            if FrameOS.doorFeedback then FrameOS.doorFeedback() end
                                            FrameOS.notify(answer.open and 'Unlocked' or 'Locked')
                                        end
                                    end)
                                    if not ok then print('[FrameOS] door prompt error: ' .. tostring(err)) end
                                    pending = false
                                end
                            end
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- ---------------------------------------------------------------- tools for measuring one

local saved = FrameOS.load('walkinsaved', {})    -- place id -> { corners = {{x,y,z}}, stash, wardrobe, rest, doors = {} }
local function entry(id)
    saved[id] = saved[id] or { corners = {}, doors = {} }
    return saved[id]
end
local function checkPlace(id)
    if not id or not Config.places[string.lower(id)] then
        FrameOS.notify('Use the id of a place from data/places.lua, for example aunt')
        return nil
    end
    return string.lower(id)
end
local function keep() FrameOS.save('walkinsaved', saved) end

-- the corners are drawn while you place them
local drawing = nil
CreateThread(function()
    while true do
        local sleep = 1000
        if drawing and saved[drawing] then
            local corners = saved[drawing].corners
            if #corners > 0 then
                sleep = 0
                for i, c in ipairs(corners) do
                    DrawMarker(1, c.x, c.y, c.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.3, 3.0, 255, 80, 80, 150, false, false, 2, false, nil, nil, false)
                    local n = corners[i % #corners + 1]
                    DrawLine(c.x, c.y, c.z + 1.0, n.x, n.y, n.z + 1.0, 255, 80, 80, 255)
                end
            end
        end
        Wait(sleep)
    end
end)

FrameOS.testCommand('zoneadd', 'adds a corner of the inside of a walk-in where you stand, example: /zoneadd aunt', function(source, args)
    local id = checkPlace(args[1])
    if not id then return end
    local c = GetEntityCoords(PlayerPedId())
    local e = entry(id)
    e.corners[#e.corners + 1] = { x = c.x, y = c.y, z = c.z }
    drawing = id
    keep()
    FrameOS.notify(id .. ': corner ' .. #e.corners .. ' saved. Go around the room, then /exportpresets')
end)

FrameOS.testCommand('zoneundo', 'removes the last corner, example: /zoneundo aunt', function(source, args)
    local id = checkPlace(args[1])
    if not id then return end
    local e = entry(id)
    e.corners[#e.corners] = nil
    drawing = id
    keep()
    FrameOS.notify(id .. ': ' .. #e.corners .. ' corners')
end)

FrameOS.testCommand('zoneclear', 'forgets all corners, example: /zoneclear aunt', function(source, args)
    local id = checkPlace(args[1])
    if not id then return end
    entry(id).corners = {}
    keep()
    FrameOS.notify(id .. ': corners cleared')
end)

-- why is a circle not showing? this says where you are against the zone, and your height against its floor and ceiling
FrameOS.testCommand('zoneinfo', 'tells you if you are inside the zone of a walk-in, example: /zoneinfo hills', function(source, args)
    local id = args[1] and string.lower(args[1])
    local w = id and Config.walkins[id]
    if not w or not w.zone then
        FrameOS.notify('Usage: /zoneinfo <place>  (a place that has a zone in data/walkins.lua)')
        return
    end
    local c = GetEntityCoords(PlayerPedId())
    local flat = Config.inZone({ points = w.zone.points }, c.x, c.y, nil)
    local high = Config.inZone(w.zone, c.x, c.y, c.z)
    local text = string.format('%s: you are at height %.2f, the zone goes from %.1f to %.1f. ', id, c.z, w.zone.minZ or -9999, w.zone.maxZ or 9999)
    if high then
        text = text .. 'You are inside.'
    elseif flat then
        text = text .. 'Inside the floor plan but outside the height: change minZ or maxZ.'
    else
        text = text .. 'Outside the floor plan.'
    end
    print('[FrameOS] ' .. text)
    FrameOS.notify(text)
end)

FrameOS.testCommand('walkspot', 'saves where you stand as the stash, wardrobe or rest, example: /walkspot aunt stash', function(source, args)
    local id = checkPlace(args[1])
    local what = args[2] and string.lower(args[2])
    if not id then return end
    if what ~= 'stash' and what ~= 'wardrobe' and what ~= 'rest' then
        FrameOS.notify('Usage: /walkspot <place> stash, wardrobe or rest')
        return
    end
    local c = GetEntityCoords(PlayerPedId())
    entry(id)[what] = { x = c.x, y = c.y, z = c.z }
    keep()
    FrameOS.notify(id .. ': ' .. what .. ' saved')
end)

FrameOS.testCommand('placedoor', 'saves where you stand as the door circle (the menu) of a place, example: /placedoor aunt', function(source, args)
    local id = checkPlace(args[1])
    if not id then return end
    local c = GetEntityCoords(PlayerPedId())
    entry(id).circle = { x = c.x, y = c.y, z = c.z, h = GetEntityHeading(PlayerPedId()) }
    keep()
    FrameOS.notify(id .. ': door circle saved, /exportpresets gives the numbers for data/places.lua')
end)

-- the door you are aiming at, or else the closest object within 3 meters
local function aimedObject()
    local cam = GetGameplayCamCoord()
    local rot = GetGameplayCamRot(2)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    local flat = math.abs(math.cos(rx))
    local to = vector3(cam.x - math.sin(rz) * flat * 8.0, cam.y + math.cos(rz) * flat * 8.0, cam.z + math.sin(rx) * 8.0)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, to.x, to.y, to.z, 16, PlayerPedId(), 0)
    local _, hit, _, _, entity = GetShapeTestResult(ray)
    if hit == 1 and entity and entity ~= 0 and GetEntityType(entity) == 3 then
        return entity
    end
    local me = GetEntityCoords(PlayerPedId())
    local best, bestDist = nil, 3.0
    for _, object in ipairs(GetGamePool('CObject')) do
        local d = #(GetEntityCoords(object) - me)
        if d < bestDist then best, bestDist = object, d end
    end
    return best
end

FrameOS.testCommand('doorinfo', 'tells you what the door you aim at is (model and spot). then /doorsave <place> keeps it', function()
    local object = aimedObject()
    if not object then
        FrameOS.notify('No door found: aim the crosshair at it, within 8 meters')
        return
    end
    local c = GetEntityCoords(object)
    local model = GetEntityModel(object)
    local text = string.format('door model %d at %.2f, %.2f, %.2f', model, c.x, c.y, c.z)
    print('[FrameOS] ' .. text)
    FrameOS.notify(text .. '  (also in F8). /doorsave <place> keeps it')
end)

FrameOS.testCommand('doorsave', 'keeps the door you aim at for a walk-in, example: /doorsave aunt', function(source, args)
    local id = checkPlace(args[1])
    if not id then return end
    local object = aimedObject()
    if not object then
        FrameOS.notify('No door found: aim the crosshair at it, within 8 meters')
        return
    end
    local c = GetEntityCoords(object)
    local e = entry(id)
    e.doors[#e.doors + 1] = { model = GetEntityModel(object), x = c.x, y = c.y, z = c.z }
    keep()
    FrameOS.notify(id .. ': door ' .. #e.doors .. ' saved (a double door is two saves)')
end)

FrameOS.testCommand('doorclear', 'forgets the saved doors of a walk-in, example: /doorclear aunt', function(source, args)
    local id = checkPlace(args[1])
    if not id then return end
    entry(id).doors = {}
    keep()
    FrameOS.notify(id .. ': doors cleared')
end)

FrameOS.addExport(function()
    local lines = { '-- walk-ins: paste each block into Config.walkins in data/walkins.lua (replace the old one) and restart' }
    local ids = {}
    for id, e in pairs(saved) do if #e.corners > 0 or e.stash or e.wardrobe or e.rest or #e.doors > 0 or e.circle then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local e = saved[id]
        if e.circle then
            table.insert(lines, string.format("-- %s door circle, put in its row in data/places.lua:  x = %.2f, y = %.2f, z = %.2f, h = %.1f,", id, e.circle.x, e.circle.y, e.circle.z, e.circle.h))
        end
        table.insert(lines, id .. ' = {')
        if #e.corners > 0 then
            local pts, lo, hi = {}, 99999, -99999
            for _, c in ipairs(e.corners) do
                pts[#pts + 1] = string.format('{ x = %.2f, y = %.2f }', c.x, c.y)
                lo = math.min(lo, c.z); hi = math.max(hi, c.z)
            end
            -- the floor and the ceiling also have to include every spot (a bed upstairs is higher than the corners)
            for _, what in ipairs({ 'stash', 'wardrobe', 'rest' }) do
                if e[what] then lo = math.min(lo, e[what].z); hi = math.max(hi, e[what].z) end
            end
            table.insert(lines, string.format('    zone = { points = { %s }, minZ = %.1f, maxZ = %.1f },', table.concat(pts, ', '), lo - 1.5, hi + 3.5))
        end
        for _, what in ipairs({ 'stash', 'wardrobe', 'rest' }) do
            local s = e[what]
            if s then table.insert(lines, string.format('    %s = { x = %.2f, y = %.2f, z = %.2f },', what, s.x, s.y, s.z)) end
        end
        if #e.doors > 0 then
            table.insert(lines, '    doors = {')
            for _, d in ipairs(e.doors) do
                table.insert(lines, string.format('        { model = %d, x = %.2f, y = %.2f, z = %.2f },', d.model, d.x, d.y, d.z))
            end
            table.insert(lines, '    },')
        end
        table.insert(lines, '},')
    end
    return lines
end)
