-- shells: going inside a place that has a shell (data/shells.lua), and the tools to measure a shell.
-- the server decides who may go in and keeps each place in its own private instance (server/instances.lua).
-- this file builds the room on your screen and runs the circles inside it:
--   E at the exit circle leaves     G the stash     H the wardrobe
-- while you are inside, your saved position is the door outside, so logging out in a room never leaves you under the map.
--
--   FrameOS.enterPlace(id)    asks to go in (the door menu in modules/places.lua uses it)
--   FrameOS.insideShell       nil, or { id, door } while you are inside
--
-- tools (admin test commands): /shellview <model>, /shellsave <enter|exit|stash|wardrobe>, /shellleave. see data/shells.lua.

local origin = Config.shellOrigin
FrameOS.insideShell = nil

local current = nil     -- { id, spec, object }

local function at(spec, point)
    return vector3(spec.origin.x + point.x, spec.origin.y + point.y, spec.origin.z + point.z)
end

-- builds the room and puts you in it. spec is what the server sent.
local function buildAndEnter(id, spec)
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end

    local model = joaat(spec.model)
    if not FrameOS.loadModel(model, 8000) then
        FrameOS.notify('The room could not be loaded')
        FrameOS.request('placeExit')
        DoScreenFadeIn(500)
        return false
    end
    local o = spec.origin
    local object = CreateObjectNoOffset(model, o.x, o.y, o.z, false, false, false)   -- only your own game has it
    FreezeEntityPosition(object, true)
    SetModelAsNoLongerNeeded(model)

    local ped = PlayerPedId()
    local spot = at(spec, spec.enter)
    RequestCollisionAtCoord(spot.x, spot.y, spot.z)
    SetEntityCoords(ped, spot.x, spot.y, spot.z, false, false, false, false)
    SetEntityHeading(ped, spec.enter.h or 0.0)
    local waited = 0
    while not HasCollisionLoadedAroundEntity(ped) and waited < 4000 do
        Wait(50)
        waited = waited + 50
    end

    local place = Config.places[id]
    current = { id = id, spec = spec, object = object }
    FrameOS.insideShell = { id = id, door = { x = place.x, y = place.y, z = place.z } }
    Wait(300)
    DoScreenFadeIn(500)
    return true
end

local function leave()
    if not current then return end
    local answer = FrameOS.request('placeExit')
    if not answer then return end
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end
    local door = answer.door
    local ped = PlayerPedId()
    SetEntityCoords(ped, door.x, door.y, door.z, false, false, false, false)
    SetEntityHeading(ped, door.h or 0.0)
    if current.object then DeleteObject(current.object) end
    current = nil
    FrameOS.insideShell = nil
    Wait(300)
    DoScreenFadeIn(500)
end

function FrameOS.currentShellPlace() return current and current.id end   -- the place you are inside, or nil

-- ask the server to go in through a door. returns true if you are inside afterwards.
function FrameOS.enterPlace(id)
    if current then return false end
    local answer = FrameOS.request('placeEnter', id)
    if answer and answer.shell then
        return buildAndEnter(id, answer.shell)
    end
    return false
end

-- the server let you in (the doorbell)
RegisterNetEvent('frameos:enterShell', function(id, spec)
    if not current then
        CreateThread(function()
            -- the doorbell menu is still open on your screen: close it first
            if FrameOS.closePlaceMenu then FrameOS.closePlaceMenu() end
            Wait(150)
            buildAndEnter(id, spec)
        end)
    end
end)

-- ---------------------------------------------------------------- the doorbell

local ringing = nil    -- { who, name, until }

RegisterNetEvent('frameos:doorbell', function(id, who, name)
    if Config.walkinOf(id) then return end    -- a walk-in: modules/walkins.lua answers it
    local place = Config.places[id]
    ringing = { who = who, name = name, ends = GetGameTimer() + 20000 }
    FrameOS.notify(name .. ' is at the door of ' .. (place and place.name or 'your place') .. '. Press Y to let them in')
end)

-- ---------------------------------------------------------------- inside: the circles

CreateThread(function()
    while true do
        local sleep = 500
        if current and not FrameOS.uiHidden then
            sleep = 0
            local spec = current.spec
            local coords = GetEntityCoords(PlayerPedId())
            -- what you may use in here: the owner everything, a key holder the stash, a guest only the way out
            local role = spec.role or 'owner'
            local points = {
                { p = spec.exit,     color = { 255, 120, 120 }, text = 'Press ~INPUT_CONTEXT~ to leave' },
            }
            if role == 'owner' or role == 'key' then
                points[2] = { p = spec.stash, color = { 255, 200, 80 }, text = 'Press ~INPUT_DETONATE~ for the stash' }
            end
            if role == 'owner' then
                points[3] = { p = spec.wardrobe, color = { 160, 255, 160 }, text = 'Press H for the wardrobe' }
                if spec.rest then
                    points[4] = { p = spec.rest, color = { 150, 190, 255 }, text = 'Press ~INPUT_CONTEXT~ to rest and save' }
                end
            end
            for index, point in ipairs(points) do
                local pos = at(spec, point.p)
                local dist = #(coords - pos)
                if dist < 12.0 then
                    DrawMarker(1, pos.x, pos.y, pos.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.4,
                        point.color[1], point.color[2], point.color[3], 140, false, false, 2, false, nil, nil, false)
                    if dist < 1.3 and FrameOS.onFoot() then
                        FrameOS.help(point.text)
                        if index == 1 and IsControlJustPressed(0, 38) then
                            leave()
                        elseif index == 2 and IsControlJustPressed(0, 47) and FrameOS.openStorage then
                            FrameOS.openStorage('stash', current.id)
                        elseif index == 3 and IsControlJustPressed(0, 74) and FrameOS.openWardrobe then
                            FrameOS.openWardrobe('place', current.id)
                        elseif index == 4 and IsControlJustPressed(0, 38) and FrameOS.rest then
                            if FrameOS.request('placeStatus') and FrameOS.request('placeRest') then (FrameOS.homeRest or FrameOS.rest)() end
                        end
                    end
                end
            end
        end
        -- somebody rang and you can let them in
        if ringing then
            if GetGameTimer() > ringing.ends then
                ringing = nil
            elseif current then
                sleep = 0
                if IsControlJustPressed(0, 246) then   -- 246 is the Y key
                    local who = ringing.who
                    ringing = nil
                    if FrameOS.request('placeLetIn', who) then
                        FrameOS.notify('You let them in')
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- ---------------------------------------------------------------- tools for measuring a shell

local viewing = nil      -- { object, model }
local points = FrameOS.load('shellpoints', {})   -- model -> { enter = { x, y, z, h }, ... } measured from the origin

FrameOS.testCommand('shellview', 'spawns a shell and puts you inside it, example: /shellview shell_motel (/shellleave to get out)', function(source, args)
    if not args[1] then
        FrameOS.notify('Usage: /shellview <model name>')
        return
    end
    CreateThread(function()
        if viewing then
            FrameOS.notify('Already viewing one, use /shellleave first')
            return
        end
        local model = joaat(args[1])
        if not FrameOS.loadModel(model, 8000) then
            FrameOS.notify('That model does not exist: ' .. args[1])
            return
        end
        local ped = PlayerPedId()
        viewing = { before = GetEntityCoords(ped), model = args[1] }
        viewing.object = CreateObjectNoOffset(model, origin.x, origin.y, origin.z, false, false, false)
        FreezeEntityPosition(viewing.object, true)
        -- where to stand: your saved exit, else the catalog door, else the middle of the model's box
        local saved = points[args[1]]
        local door = (saved and (saved.exit or saved.enter)) or Config.shellDoor(args[1])
        local sx, sy, sz, sh = origin.x, origin.y, origin.z + 2.0, 0.0
        if door then
            sx, sy, sz, sh = origin.x + door.x, origin.y + door.y, origin.z + door.z, door.h or 0.0
        else
            local lo, hi = GetModelDimensions(model)
            if lo and hi then
                sx = origin.x + (lo.x + hi.x) / 2
                sy = origin.y + (lo.y + hi.y) / 2
                sz = origin.z + lo.z + 1.5
            end
        end
        RequestCollisionAtCoord(sx, sy, sz)
        SetEntityCoords(ped, sx, sy, sz, false, false, false, false)
        SetEntityHeading(ped, sh)
        local waited = 0
        while not HasCollisionLoadedAroundEntity(ped) and waited < 4000 do
            Wait(50)
            waited = waited + 50
        end
        FrameOS.notify('Inside ' .. args[1] .. (door and '' or ' (no door known, you are in the middle)') .. '. Use /shellsave exit, stash or wardrobe')
    end)
end)

FrameOS.testCommand('shellsave', 'saves where you stand in the shell, example: /shellsave exit (enter, exit, stash, wardrobe or rest)', function(source, args)
    local name = args[1] and string.lower(args[1])
    if not viewing then
        FrameOS.notify('Use /shellview <model> first')
        return
    end
    if name ~= 'enter' and name ~= 'exit' and name ~= 'stash' and name ~= 'wardrobe' and name ~= 'rest' then
        FrameOS.notify('Usage: /shellsave enter, exit, stash, wardrobe or rest')
        return
    end
    local c = GetEntityCoords(PlayerPedId())
    points[viewing.model] = points[viewing.model] or {}
    points[viewing.model][name] = {
        x = c.x - origin.x, y = c.y - origin.y, z = c.z - origin.z, h = GetEntityHeading(PlayerPedId()),
    }
    FrameOS.save('shellpoints', points)
    FrameOS.notify('Saved ' .. name .. ' for ' .. viewing.model .. '. /exportpresets writes them all')
end)

FrameOS.testCommand('shellleave', 'leaves the shell you are viewing', function()
    if not viewing then
        FrameOS.notify('You are not viewing a shell')
        return
    end
    local ped = PlayerPedId()
    SetEntityCoords(ped, viewing.before.x, viewing.before.y, viewing.before.z, false, false, false, false)
    if viewing.object then DeleteObject(viewing.object) end
    viewing = nil
end)

FrameOS.addExport(function()
    local lines = { '-- shell spots (measured from Config.shellOrigin). paste into the shell in data/shells.lua' }
    for model, spots in pairs(points) do
        table.insert(lines, "-- model '" .. model .. "'")
        for _, name in ipairs({ 'enter', 'exit', 'stash', 'wardrobe', 'rest' }) do
            local s = spots[name]
            if s then
                table.insert(lines, string.format("%s = { x = %.2f, y = %.2f, z = %.2f, h = %.1f },", name, s.x, s.y, s.z, s.h))
            end
        end
    end
    return lines
end)
