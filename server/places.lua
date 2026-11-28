-- places: motel rooms, apartments and houses you rent or buy (the list is in data/places.lua).
--   d.places[id] = { kind = 'rent' or 'own', paidUntil = unix time (rents), locked = true when rent could not be paid }
-- asks (all checked here, you must stand at the door):
--   placeStatus()        your places and their state, rent is settled first
--   placeBuy(id)         rent (first week in cash) or buy
--   placePay(id)         pay a locked rent and get back in
--   placeLeave(id)       give a place up. the stash must be empty. bought places pay back part of the price
-- other files ask FrameOS.canUsePlace(source, d, id, range) before they let you use a stash or a wardrobe there.
-- rent is settled when the server looks at your places (when you join and whenever you use one), never by a timer,
-- so it works while you are offline. a rent that cannot be paid from your bank locks the place:
-- your things stay in the stash, nothing is deleted, you pay and it opens again.

local function no(why)
    return { ok = false, why = why }
end

local function near(source, x, y, z, range)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then
        return false
    end
    return #(GetEntityCoords(ped) - vector3(x, y, z)) <= range
end

local function week()
    return math.floor(Config.placeRentDays * 86400)
end

local function stashEmpty(d, id)
    local items = d.storage and d.storage['stash:' .. id]
    return items == nil or next(items) == nil
end

-- takes any rent that is due from the bank. a rent that cannot be paid locks the place.
local function settle(d)
    local changed = false
    local now = os.time()
    for id, mine in pairs(d.places) do
        local place = Config.places[id]
        if place and mine.kind == 'rent' and not mine.locked then
            local rounds = 0
            while mine.paidUntil <= now and rounds < 60 do
                rounds = rounds + 1
                if d.bank >= place.rent then
                    d.bank = d.bank - place.rent
                    mine.paidUntil = mine.paidUntil + week()
                else
                    mine.locked = true
                    break
                end
                changed = true
            end
            if mine.locked then
                changed = true
            end
        end
    end
    return changed
end

-- true when you rent or own this place, the rent is paid and you stand within range of its door
function FrameOS.canUsePlace(source, d, id, range)
    local place = type(id) == 'string' and Config.places[id]
    if not place or not d.places then
        return false
    end
    if settle(d) then
        FrameOS.markDirty(source)
        FrameOS.push(source)
    end
    local mine = d.places[id]
    if not mine or mine.locked then
        return false
    end
    return near(source, place.x, place.y, place.z, range or 6.0)
end

local function count(list)
    local n = 0
    for _ in pairs(list) do n = n + 1 end
    return n
end

FrameOS.onAsk('placeStatus', function(source)
    local d = FrameOS.getPlayer(source)
    if settle(d) then
        FrameOS.markDirty(source)
        FrameOS.push(source)
    end
    return { ok = true }
end, { every = 1000 })

FrameOS.onAsk('placeBuy', function(source, id)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    if not place then
        return no('No such place')
    end
    if not near(source, place.x, place.y, place.z, 4.0) then
        return no('You are not at that door')
    end
    settle(d)
    if d.places[id] then
        return no('You already have this place')
    end
    if count(d.places) >= Config.placesMax then
        return no('You can only have ' .. Config.placesMax .. ' places')
    end
    local cost = place.kind == 'rent' and place.rent or place.price
    if not FrameOS.takeCash(source, cost, (place.kind == 'rent' and 'first rent ' or 'bought ') .. id) then
        return no('You need ' .. cost .. ' in cash')
    end
    d.places[id] = { kind = place.kind }
    if place.kind == 'rent' then
        d.places[id].paidUntil = os.time() + week()
    end
    FrameOS.markDirty(source)
    FrameOS.log('places', source, (place.kind == 'rent' and 'rented ' or 'bought ') .. id .. ' for ' .. cost)
    FrameOS.push(source)
    return { ok = true }
end, { every = 800 })

FrameOS.onAsk('placePay', function(source, id)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    local mine = place and d.places[id]
    if not mine or mine.kind ~= 'rent' then
        return no('You do not rent that')
    end
    if not near(source, place.x, place.y, place.z, 4.0) then
        return no('You are not at that door')
    end
    if not mine.locked then
        return no('The rent is paid')
    end
    -- bank first, then cash
    if d.bank >= place.rent then
        d.bank = d.bank - place.rent
    elseif not FrameOS.takeCash(source, place.rent, 'overdue rent ' .. id) then
        return no('You need ' .. place.rent .. ' to pay the rent')
    end
    mine.locked = nil
    mine.paidUntil = os.time() + week()
    FrameOS.markDirty(source)
    FrameOS.log('places', source, 'paid the rent for ' .. id)
    FrameOS.push(source)
    return { ok = true }
end, { every = 800 })

FrameOS.onAsk('placeLeave', function(source, id)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    local mine = place and d.places[id]
    if not mine then
        return no('That is not your place')
    end
    if not near(source, place.x, place.y, place.z, 4.0) then
        return no('You are not at that door')
    end
    if not stashEmpty(d, id) then
        return no('Empty the stash first')
    end
    d.places[id] = nil
    d.storage['stash:' .. id] = nil
    if mine.kind == 'own' then
        local refund = math.floor((place.price or 0) * Config.placeRefund)
        if refund > 0 then
            FrameOS.addCash(source, refund, 'gave up ' .. id)
        end
    end
    FrameOS.markDirty(source)
    FrameOS.log('places', source, 'gave up ' .. id)
    FrameOS.push(source)
    return { ok = true }
end, { every = 800 })
