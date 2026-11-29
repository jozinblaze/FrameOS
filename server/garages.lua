-- garages (server): where each owned car is. a car record has  garage = nil (it is OUT in the world)  or a garage id
-- (a public garage name from data/garages.lua, or 'place:aunt' for the garage of a house). the car also remembers its
-- category (car, air, sea, rig) once the game has seen it, so depots and garages can tell what fits.
--   garageList(id)               what you can park, take out or buy back here
--   garageStore(id, carId, class) park the car you drove in
--   garageTake(id, carId)        take a car out (a depot charges Config.depotFee for a car that is OUT)
--   carOut(carId)                /mycar: bring a car out anywhere (only while Config.mycar is true)
--   carClass(carId, class)       the client says what kind of vehicle it is, once, after spawning it
--   carTransfer(carId) / carTransferAccept(from)   give a car you own to the nearest person, they press Y
-- a car in a house garage you no longer have a key for counts as OUT again (the depot gets it), nothing is lost.

local no = function(why) return { ok = false, why = why } end

local function near(source, g, range)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then
        return false
    end
    return #(GetEntityCoords(ped) - vector3(g.x, g.y, g.z)) <= range
end

local function findCar(d, id)
    for _, car in ipairs(d.owned) do
        if car.id == id then
            return car
        end
    end
    return nil
end

-- the garage id the car is really in for this person, or nil when it is out
local function whereIs(license, car)
    local g = car.garage and Config.garageOf(car.garage)
    if not g then
        return nil
    end
    if g.place and not FrameOS.placeRoleOf(license, g.place) then
        return nil
    end
    return car.garage
end
FrameOS.carLocation = whereIs

local function allowed(source, g)
    if g.place then
        return FrameOS.placeRoleOf(FrameOS.idOf(source), g.place) ~= nil
    end
    return true
end

local function count(d, license, id)
    local n = 0
    for _, car in ipairs(d.owned) do
        if whereIs(license, car) == id then n = n + 1 end
    end
    return n
end

local function short(car)
    return { id = car.id, name = car.name or car.model, plate = car.plate, model = car.model }
end

-- the owner gave a house up: their cars parked there are out again
function FrameOS.carsLeaveGarage(d, garageId)
    for _, car in ipairs(d.owned) do
        if car.garage == garageId then car.garage = nil end
    end
end

local function open(source, id)
    local g, gid = Config.garageOf(id)
    if not g then
        return nil, no('No such garage')
    end
    if not near(source, g, 25.0) then
        return nil, no('You are not at that garage')
    end
    if not allowed(source, g) then
        return nil, no('You have no key to this garage')
    end
    return g, gid
end

FrameOS.onAsk('garageList', function(source, id)
    local d = FrameOS.getPlayer(source)
    local g, gid = open(source, id)
    if not g then return gid end
    local license = FrameOS.idOf(source)
    local list = {}
    for _, car in ipairs(d.owned) do
        local at = whereIs(license, car)
        if g.kind == 'depot' then
            if not at and (car.category or 'car') == g.category then table.insert(list, short(car)) end
        elseif at == gid then
            table.insert(list, short(car))
        end
    end
    return { ok = true, label = g.label, kind = g.kind, fee = g.kind == 'depot' and Config.depotFee or 0, cars = list,
        limit = g.kind == 'place' and g.capacity or Config.garagePublicMax, used = count(d, license, gid) }
end, { every = 400 })

FrameOS.onAsk('garageStore', function(source, id, carId, class)
    local d = FrameOS.getPlayer(source)
    local g, gid = open(source, id)
    if not g then return gid end
    if g.kind == 'depot' then
        return no('A depot does not keep cars, it gives back lost ones')
    end
    local license = FrameOS.idOf(source)
    local car = findCar(d, carId)
    if not car then
        return no('That is not your car')
    end
    if whereIs(license, car) then
        return no('That car is already parked')
    end
    local category = Config.vehicleCategory(tonumber(class) or 0)
    if category ~= g.category then
        return no('This garage does not take that kind of vehicle')
    end
    local limit = g.kind == 'place' and g.capacity or Config.garagePublicMax
    if count(d, license, gid) >= limit then
        return no('This garage is full for you (' .. limit .. ')')
    end
    car.garage = gid
    car.category = category
    FrameOS.markDirty(source)
    FrameOS.log('car', source, 'parked ' .. car.plate .. ' at ' .. gid)
    FrameOS.push(source)
    return { ok = true, name = car.name or car.model }
end, { every = 800 })

FrameOS.onAsk('garageTake', function(source, id, carId)
    local d = FrameOS.getPlayer(source)
    local g, gid = open(source, id)
    if not g then return gid end
    local license = FrameOS.idOf(source)
    local car = findCar(d, carId)
    if not car then
        return no('That is not your car')
    end
    local at = whereIs(license, car)
    if g.kind == 'depot' then
        if at or (car.category or 'car') ~= g.category then
            return no('That car is not at the depot')
        end
        if Config.depotFee > 0 and not FrameOS.takeCash(source, Config.depotFee, 'depot ' .. car.plate) then
            return no('The depot wants ' .. '$' .. Config.depotFee .. ' in cash')
        end
    elseif at ~= gid then
        return no('That car is not parked here')
    end
    car.garage = nil
    FrameOS.markDirty(source)
    FrameOS.log('car', source, 'took ' .. car.plate .. ' out of ' .. gid)
    FrameOS.push(source)
    return { ok = true, car = car }
end, { every = 800 })

FrameOS.onAsk('carOut', function(source, carId)
    if Config.mycar == false then
        return no('Use a garage or the depot to get your car')
    end
    local d = FrameOS.getPlayer(source)
    local car = findCar(d, carId)
    if not car then
        return no('That is not your car')
    end
    if car.garage then
        car.garage = nil
        FrameOS.markDirty(source)
        FrameOS.push(source)
    end
    return { ok = true }
end, { every = 500 })

FrameOS.onAsk('carClass', function(source, carId, class)
    local d = FrameOS.getPlayer(source)
    local car = findCar(d, carId)
    if car and type(class) == 'number' then
        local category = Config.vehicleCategory(class)
        if car.category ~= category then
            car.category = category
            FrameOS.markDirty(source)
        end
    end
    return { ok = true }
end, { every = 200 })

-- ---------------------------------------------------------------- giving a car to somebody

local offers = {}      -- receiver source -> { from, carId, time }

FrameOS.onAsk('carTransfer', function(source, carId)
    local d = FrameOS.getPlayer(source)
    local car = findCar(d, carId)
    if not car then
        return no('That is not your car')
    end
    if whereIs(FrameOS.idOf(source), car) then
        return no('Take it out of the garage first')
    end
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then
        return no('Nobody is close enough')
    end
    local mine = GetEntityCoords(ped)
    local best, bestDist = nil, 5.0
    FrameOS.eachPlayer(function(other)
        local op = GetPlayerPed(other)
        if other ~= source and op and op ~= 0 and FrameOS.idOf(other) and FrameOS.getPlayer(other) then
            local dist = #(GetEntityCoords(op) - mine)
            if dist <= bestDist then best, bestDist = other, dist end
        end
    end)
    if not best then
        return no('Nobody is close enough')
    end
    offers[best] = { from = source, carId = car.id, time = os.time() }
    TriggerClientEvent('frameos:carOffer', best, FrameOS.characterName(source) or 'Someone', car.name or car.model, car.plate)
    return { ok = true, name = FrameOS.characterName(best) or 'them' }
end, { every = 3000 })

AddEventHandler('playerDropped', function()
    offers[source] = nil
end)

FrameOS.onAsk('carTransferAccept', function(source)
    local offer = offers[source]
    if not offer or os.time() - offer.time > 30 then
        return no('Nobody is offering you a car')
    end
    offers[source] = nil
    local from = offer.from
    local fd, td = FrameOS.getPlayer(from), FrameOS.getPlayer(source)
    if not fd or not td or FrameOS.idOf(from) == nil then
        return no('They are gone')
    end
    local car, index = nil, nil
    for i, c in ipairs(fd.owned) do
        if c.id == offer.carId then car, index = c, i break end
    end
    if not car then
        return no('They no longer have that car')
    end
    if whereIs(FrameOS.idOf(from), car) then
        return no('The car was parked')
    end
    local a, b = GetPlayerPed(from), GetPlayerPed(source)
    if not a or a == 0 or not b or b == 0 or #(GetEntityCoords(a) - GetEntityCoords(b)) > 10.0 then
        return no('You are too far from them')
    end
    -- the car, with what is in its trunk and glovebox, changes hands
    table.remove(fd.owned, index)
    car.id = td.nextCarId
    td.nextCarId = td.nextCarId + 1
    car.garage = nil
    table.insert(td.owned, car)
    fd.storage, td.storage = fd.storage or {}, td.storage or {}
    for _, kind in ipairs({ 'trunk:', 'glove:' }) do
        local key = kind .. car.plate
        if fd.storage[key] then
            td.storage[key] = fd.storage[key]
            fd.storage[key] = nil
        end
    end
    FrameOS.markDirty(from)
    FrameOS.markDirty(source)
    FrameOS.log('car', from, 'gave ' .. car.plate .. ' to ' .. tostring(FrameOS.idOf(source)))
    FrameOS.log('car', source, 'got ' .. car.plate .. ' from ' .. tostring(FrameOS.idOf(from)))
    FrameOS.push(from)
    FrameOS.push(source)
    TriggerClientEvent('frameos:carGone', from, car.plate)
    TriggerClientEvent('frameos:tell', from, 'You gave the ' .. (car.name or car.model) .. ' (' .. car.plate .. ') to ' .. (FrameOS.characterName(source) or 'them'))
    return { ok = true, name = car.name or car.model, plate = car.plate }
end, { every = 800 })
