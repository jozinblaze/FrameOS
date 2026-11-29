-- garages (screen side): the circles, parking, taking a car out, the depot, giving a car away. the rules and the
-- list of where each car is live on the server (server/garages.lua), the places are in data/garages.lua.
--   drive an owned car into a circle and press E: it is parked.  walk into a circle and press E: the menu with
--   the cars parked there (or, at a depot, your lost cars for Config.depotFee).
--   FrameOS.carWhere(car)   the name of the garage a car is parked in, or nil when it is out
-- the file garage.lua is the older one that only spawns cars.

local M = FrameOS.menu

-- every garage this player can use right now: public ones always, house garages only for the owner and key holders
local function usable()
    local list = {}
    for id, g in pairs(Config.garages) do
        list[#list + 1] = { id = id, g = g }
    end
    for placeId in pairs(Config.placeGarages) do
        local g, gid = Config.garageOf('place:' .. placeId)
        local state = FrameOS.data.placeInfo and FrameOS.data.placeInfo[placeId]
        if g and state and (state.state == 'mine' or (state.state == 'key' and state.open)) then
            list[#list + 1] = { id = gid, g = g }
        end
    end
    return list
end

function FrameOS.carWhere(car)
    local g = car.garage and Config.garageOf(car.garage)
    if not g then return nil end
    if g.place then
        local state = FrameOS.data.placeInfo and FrameOS.data.placeInfo[g.place]
        if not state or not (state.state == 'mine' or (state.state == 'key' and state.open)) then return nil end
    end
    return g.label
end

-- map icons of the public garages
if Config.garageBlips ~= false then
    for _, g in pairs(Config.garages) do
        if g.blip then
            FrameOS.addBlip(g.x, g.y, g.z, g.blip.sprite, g.blip.color, g.label)
        end
    end
end

local function ownedCar(vehicle)
    local plate = GetVehicleNumberPlateText(vehicle)
    if not plate then return nil end
    plate = plate:match('^%s*(.-)%s*$')
    for _, car in ipairs(FrameOS.data.owned) do
        if car.plate == plate then return car end
    end
    return nil
end

-- the first spawn spot with no vehicle on it
local function freeSpot(g)
    for _, spot in ipairs(g.spawns) do
        if not IsAnyVehicleNearPoint(spot.x, spot.y, spot.z, 2.5) then
            return spot
        end
    end
    return nil
end

local busy = false

-- park the car you are driving
local function park(id, g, vehicle, car)
    busy = true
    local answer = FrameOS.request('garageStore', id, car.id, GetVehicleClass(vehicle))
    if answer then
        FrameOS.notify('Parked the ' .. tostring(answer.name) .. ' at ' .. g.label)
        local ped = PlayerPedId()
        TaskLeaveVehicle(ped, vehicle, 0)
        local waited = 0
        while IsPedInAnyVehicle(ped, false) and waited < 3000 do
            Wait(100)
            waited = waited + 100
        end
        FrameOS.forgetVehicle(vehicle)
        SetEntityAsMissionEntity(vehicle, true, true)
        DeleteVehicle(vehicle)
    end
    Wait(500)
    busy = false
end

-- the menu: the cars here
local function openMenu(id, g)
    busy = true
    local info = FrameOS.request('garageList', id)
    if not info then
        busy = false
        return
    end
    local chosen = nil
    local leave = false
    local function money(n) return FrameOS.formatMoney and FrameOS.formatMoney(n) or ('$' .. n) end
    local pages = { main = { title = info.label, build = function()
        local rows = {}
        for _, car in ipairs(info.cars) do
            local text = car.plate
            if info.kind == 'depot' then text = text .. '  ' .. money(info.fee) end
            table.insert(rows, { label = car.name, text = function() return text end, enter = function()
                local spot = freeSpot(g)
                if not spot then
                    FrameOS.notify('There is no free spot, move a car out of the way')
                    return
                end
                chosen = { car = car, spot = spot }
                leave = true
            end })
        end
        if #info.cars == 0 then
            local what = info.kind == 'depot' and 'None of your cars are lost' or 'No cars parked here'
            table.insert(rows, { label = what, text = function() return '' end })
        end
        if info.kind ~= 'depot' then
            table.insert(rows, { label = 'Parked here', text = function() return info.used .. ' of ' .. info.limit end })
        end
        return rows
    end } }
    FrameOS.uiHidden = true
    FreezeEntityPosition(PlayerPedId(), true)
    local ok, err = pcall(M.run, { pages = pages, finished = function() return leave end, root = function() leave = true end })
    FrameOS.uiHidden = false
    FreezeEntityPosition(PlayerPedId(), false)
    if not ok then
        print('[FrameOS] garage menu error: ' .. tostring(err))
    elseif chosen then
        local answer = FrameOS.request('garageTake', id, chosen.car.id)
        if answer and answer.car then
            FrameOS.spawnVehicle(answer.car.model, chosen.spot, answer.car, true)
        end
    end
    Wait(300)
    busy = false
end

-- the circles. a slow scan finds the garages within 40 m, and only those are watched every frame
local nearby = {}
CreateThread(function()
    while true do
        if FrameOS.loaded then
            local coords = GetEntityCoords(PlayerPedId())
            local found = {}
            for _, entry in ipairs(usable()) do
                local g = entry.g
                if #(coords - vector3(g.x, g.y, g.z)) < 40.0 then
                    found[#found + 1] = entry
                end
            end
            nearby = found
        end
        Wait(700)
    end
end)

CreateThread(function()
    while true do
        local sleep = 500
        if #nearby > 0 and not busy and not FrameOS.uiHidden then
            sleep = 0
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local vehicle = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or 0
            for _, entry in ipairs(nearby) do
                local g = entry.g
                local color = g.kind == 'depot' and { 255, 160, 60 } or (g.kind == 'place' and { 80, 220, 120 } or { 90, 160, 255 })
                DrawMarker(1, g.x, g.y, g.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 3.0, 0.6,
                    color[1], color[2], color[3], 120, false, false, 2, false, nil, nil, false)
                local dist = #(coords - vector3(g.x, g.y, g.z))
                if vehicle ~= 0 and dist < 4.0 and g.kind ~= 'depot' and GetPedInVehicleSeat(vehicle, -1) == ped then
                    local car = ownedCar(vehicle)
                    if car then
                        FrameOS.help('Press ~INPUT_CONTEXT~ to park the ' .. (car.name or car.model) .. ' at ' .. g.label)
                        if IsControlJustPressed(0, 38) then
                            CreateThread(function() park(entry.id, g, vehicle, car) end)
                        end
                    else
                        FrameOS.help('This is not one of your cars')
                    end
                elseif vehicle == 0 and dist < 2.0 then
                    FrameOS.help('Press ~INPUT_CONTEXT~ for ' .. g.label)
                    if IsControlJustPressed(0, 38) then
                        CreateThread(function() openMenu(entry.id, g) end)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- ---------------------------------------------------------------- somebody gives you a car

local offer = nil     -- { ends }
RegisterNetEvent('frameos:carOffer', function(name, car, plate)
    offer = { ends = GetGameTimer() + 30000 }
    FrameOS.notify(name .. ' wants to give you a ' .. car .. ' (' .. plate .. '). Press Y to accept')
end)

RegisterNetEvent('frameos:carGone', function(plate)
    FrameOS.forgetVehicle(nil, plate)
end)

CreateThread(function()
    while true do
        local sleep = 500
        if offer then
            if GetGameTimer() > offer.ends then
                offer = nil
            else
                sleep = 0
                if IsControlJustPressed(0, 246) then
                    offer = nil
                    local answer = FrameOS.request('carTransferAccept')
                    if answer then
                        FrameOS.notify('The ' .. tostring(answer.name) .. ' (' .. tostring(answer.plate) .. ') is yours')
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- ---------------------------------------------------------------- tools for the garage of a house

local saved = FrameOS.load('garagesaved', {})    -- place id -> { x, y, z, capacity, spawns = { { x, y, z, h } } }
local function placeOf(id)
    id = id and string.lower(id)
    if not id or not Config.places[id] then
        FrameOS.notify('Use the id of a place from data/places.lua, for example aunt')
        return nil
    end
    return id
end

FrameOS.testCommand('garagespot', 'measures the garage of a house, example: /garagespot aunt circle, spawn or clear', function(source, args)
    local id = placeOf(args[1])
    local what = args[2] and string.lower(args[2])
    if not id then return end
    if what ~= 'circle' and what ~= 'spawn' and what ~= 'clear' then
        FrameOS.notify('Usage: /garagespot <place> circle, spawn or clear')
        return
    end
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    local e = saved[id] or { spawns = {} }
    saved[id] = e
    if what == 'circle' then
        e.x, e.y, e.z = c.x, c.y, c.z
        FrameOS.notify(id .. ': garage circle saved')
    elseif what == 'spawn' then
        -- in a car it is the car's own spot, on foot it is where you stand
        local vehicle = GetVehiclePedIsIn(ped, false)
        local at = vehicle ~= 0 and GetEntityCoords(vehicle) or c
        local h = vehicle ~= 0 and GetEntityHeading(vehicle) or GetEntityHeading(ped)
        e.spawns[#e.spawns + 1] = { x = at.x, y = at.y, z = at.z, h = h }
        FrameOS.notify(id .. ': car spot ' .. #e.spawns .. ' saved')
    else
        saved[id] = nil
        FrameOS.notify(id .. ': garage forgotten')
    end
    FrameOS.save('garagesaved', saved)
end)

FrameOS.addExport(function()
    local lines = { '-- house garages: paste each line into Config.placeGarages in data/garages.lua (set capacity as you like)' }
    local ids = {}
    for id in pairs(saved) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local e = saved[id]
        if e.x then
            local spawns = {}
            for _, s in ipairs(e.spawns) do
                spawns[#spawns + 1] = string.format('{ x = %.2f, y = %.2f, z = %.2f, h = %.1f }', s.x, s.y, s.z, s.h)
            end
            table.insert(lines, string.format('%s = { x = %.2f, y = %.2f, z = %.2f, capacity = 2, spawns = { %s } },', id, e.x, e.y, e.z, table.concat(spawns, ', ')))
        else
            table.insert(lines, '-- ' .. id .. ': no circle yet (/garagespot ' .. id .. ' circle)')
        end
    end
    return lines
end)
