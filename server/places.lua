-- places: motel rooms, apartments and houses you rent or buy (the list is in data/places.lua).
--
-- WHO OWNS WHAT is kept in one shared file for everybody, world/places.json (through FrameOS.store), because a
-- place has one owner, keys are for other people, and a stash has to work while its owner is offline:
--   registry[id] = { owner = license, ownerName, kind, paidUntil, locked, keys = { [license] = name }, stash = { item = count } }
-- the owner's own save keeps a copy of their places in d.places (the client shows it): { kind, paidUntil, locked }.
-- the registry decides, the copy is rebuilt from it when the owner joins.
--
-- asks (all checked here, you must stand at the door):
--   placeStatus()            settles your rent and sorts out your places; the client calls it at spawn and at every door
--   placeBuy(id)             rent (first week in cash) or buy. only if nobody owns it
--   placePay(id)             pay a locked rent and get back in
--   placeLeave(id)           give a place up. the stash must be empty. bought places pay back part of the price
--   placeKey(id, 'give')     give a key to the nearest player (within 5 m)
--   placeKey(id, 'take', license)   take a key back
-- other files ask FrameOS.placeAccess(source, d, id, range) which says 'owner', 'key' or nil.
--   the owner can do everything, a key holder can open the stash (and in the next versions come in through the door).
-- rent is settled when the server looks at a place (never by a timer), so it works while you are offline.
-- a rent that cannot be paid from the bank locks the place: nothing in the stash is deleted, you pay and it opens.

local no = function(why) return { ok = false, why = why } end

local registry = {}
do
    local data, raw = FrameOS.store.read('world', 'places')
    if data then
        registry = data
    elseif raw then
        FrameOS.store.setAside('world', 'places', raw)   -- unreadable: keep it, start fresh
        print('[FrameOS] world/places.json could not be read, kept as a .broken copy')
    end
end

local function saveRegistry()
    if not FrameOS.store.write('world', 'places', registry) then
        print('[FrameOS] could not save world/places.json')
    end
end
FrameOS.savePlaces = saveRegistry

-- the stash of a place, shared by everybody who may open it (storage.lua uses this)
function FrameOS.placeStash(id)
    if registry[id] then
        registry[id].stash = registry[id].stash or {}
        return registry[id].stash
    end
    return nil
end

local function near(source, x, y, z, range)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then
        return false
    end
    return #(GetEntityCoords(ped) - vector3(x, y, z)) <= range
end

-- at a place: inside it (shell or walk-in zone), at its door point, or at one of its real doors. there is no circle
-- any more, so a request from inside the house counts. measured from where the server sees the player.
local function atPlace(source, id, place)
    if (FrameOS.insidePlace and FrameOS.insidePlace(source) == id) or (FrameOS.inWalkin and FrameOS.inWalkin(source, id)) then
        return true
    end
    if near(source, place.x, place.y, place.z, 6.0) then return true end
    local w = Config.walkins and Config.walkins[id]
    for _, door in ipairs(w and w.doors or {}) do
        if near(source, door.x, door.y, door.z, (Config.doorReach or 1.6) + 3.0) then return true end
    end
    return false
end

local function week()
    return math.floor(Config.placeRentDays * 86400)
end

local function isEmpty(items)
    return items == nil or next(items) == nil
end

local function count(list)
    local n = 0
    for _ in pairs(list) do n = n + 1 end
    return n
end

-- a registry entry that can be used right now (rent paid, not locked)
local function active(entry)
    if entry.locked then return false end
    if entry.kind == 'rent' and (entry.paidUntil or 0) <= os.time() then return false end
    return true
end

-- copies the owner's d.places[id] into the registry
local function publish(id, d)
    local mine, entry = d.places[id], registry[id]
    if mine and entry then
        entry.kind, entry.paidUntil, entry.locked = mine.kind, mine.paidUntil, mine.locked
    end
end

local reconciled = {}    -- source -> license, once sorted out this session
AddEventHandler('playerDropped', function()
    reconciled[source] = nil    -- server ids are reused, the next player with this id starts fresh
end)

-- makes the owner's save and the registry agree. the registry wins.
local function reconcile(source, d)
    local license = FrameOS.idOf(source)
    if not license or reconciled[source] == license then
        return false
    end
    reconciled[source] = license
    local changed = false
    -- places in the save that the registry does not agree with
    for id, mine in pairs(d.places) do
        local entry = registry[id]
        if not Config.places[id] then
            -- a place that was removed from data/places.lua stays in the save, nothing is deleted
        elseif entry == nil then
            -- from before the shared file (1.13): this player becomes the owner, the stash comes along
            registry[id] = { owner = license, ownerName = FrameOS.characterName(source) or ('Player'), kind = mine.kind,
                paidUntil = mine.paidUntil, locked = mine.locked, keys = {}, stash = d.storage and d.storage['stash:' .. id] or {} }
            if d.storage then d.storage['stash:' .. id] = nil end
            changed = true
        elseif entry.owner ~= license then
            d.places[id] = nil      -- somebody else owns it now
            changed = true
        end
    end
    -- places the registry says are yours but the save lost
    for id, entry in pairs(registry) do
        if entry.owner == license and not d.places[id] then
            d.places[id] = { kind = entry.kind, paidUntil = entry.paidUntil, locked = entry.locked }
            changed = true
        end
    end
    return changed
end

-- takes any rent that is due from the bank. a rent that cannot be paid locks the place.
local function settle(d)
    local changed = false
    local now = os.time()
    for id, mine in pairs(d.places) do
        local place = Config.places[id]
        if place and mine.kind == 'rent' and not mine.locked then
            local rounds = 0
            while (mine.paidUntil or 0) <= now and rounds < 60 do
                rounds = rounds + 1
                if d.bank >= place.rent then
                    d.bank = d.bank - place.rent
                    mine.paidUntil = (mine.paidUntil or now) + week()
                    changed = true
                else
                    mine.locked = true
                    changed = true
                    break
                end
            end
            publish(id, d)
        end
    end
    return changed
end

-- sorts out one player's places (and pushes when something changed)
local function refresh(source, d)
    local a = reconcile(source, d)
    local b = settle(d)
    if a or b then
        saveRegistry()
        FrameOS.markDirty(source)
    end
    return a or b
end

-- what the client needs: for each place that is not free, whose it is
-- placeInfo[id] = { state = 'mine' | 'key' | 'taken', owner = name, keys = { {license, name} } (yours only) }
function FrameOS.placeInfo(source)
    local license = FrameOS.idOf(source)
    local info = {}
    for id, entry in pairs(registry) do
        if entry.owner == license then
            local keys = {}
            for who, name in pairs(entry.keys or {}) do
                table.insert(keys, { license = who, name = name })
            end
            table.sort(keys, function(a, b) return a.name < b.name end)
            info[id] = { state = 'mine', owner = entry.ownerName, keys = keys }
        elseif entry.keys and entry.keys[license] then
            info[id] = { state = 'key', owner = entry.ownerName, open = active(entry) }
        else
            info[id] = { state = 'taken', owner = entry.ownerName }
        end
    end
    return info
end

-- standing inside a walk-in's zone (data/walkins.lua)
function FrameOS.inWalkin(source, id)
    local w = Config.walkinOf(id)
    if not w then return false end
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return false end
    local c = GetEntityCoords(ped)
    return Config.inZone(w.zone, c.x, c.y, c.z)
end

-- 'owner', 'key' or nil: what you may do here. you must be within range of the door.
function FrameOS.placeAccess(source, d, id, range)
    local place = type(id) == 'string' and Config.places[id]
    if not place or not d.places then
        return nil
    end
    -- the owner's rent comes first, whether the owner is this player or somebody else who is online
    local license = FrameOS.idOf(source)
    refresh(source, d)
    local entry = registry[id]
    if not entry then
        return nil
    end
    if entry.owner ~= license then
        FrameOS.eachPlayer(function(other, od)
            if FrameOS.idOf(other) == entry.owner then
                refresh(other, od)
            end
        end)
    end
    local here = (FrameOS.insidePlace and FrameOS.insidePlace(source) == id) or FrameOS.inWalkin(source, id)   -- inside counts as being there
    if not (here or near(source, place.x, place.y, place.z, range or 6.0)) or not active(entry) then
        return nil
    end
    if entry.owner == license then
        return 'owner'
    elseif entry.keys and entry.keys[license] then
        return 'key'
    end
    return nil
end

-- 'owner', 'key' or nil for a license, wherever the person is (no distance check). the garages use it.
function FrameOS.placeRoleOf(license, id)
    local entry = registry[id]
    if not entry or not active(entry) then
        return nil
    end
    if entry.owner == license then
        return 'owner'
    elseif entry.keys and entry.keys[license] then
        return 'key'
    end
    return nil
end

-- true when you are the owner (and the place is usable). allowKey = a key holder counts too.
function FrameOS.canUsePlace(source, d, id, range, allowKey)
    local role = FrameOS.placeAccess(source, d, id, range)
    return role == 'owner' or (allowKey == true and role == 'key')
end

FrameOS.onAsk('placeStatus', function(source)
    local d = FrameOS.getPlayer(source)
    refresh(source, d)
    FrameOS.push(source)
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
    refresh(source, d)
    if registry[id] then
        return no(registry[id].owner == FrameOS.idOf(source) and 'You already have this place' or 'Somebody else has this place')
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
    registry[id] = { owner = FrameOS.idOf(source), ownerName = FrameOS.characterName(source) or 'Someone', keys = {}, stash = {} }
    publish(id, d)
    saveRegistry()
    FrameOS.markDirty(source)
    FrameOS.log('places', source, (place.kind == 'rent' and 'rented ' or 'bought ') .. id .. ' for ' .. cost)
    FrameOS.push(source)
    return { ok = true }
end, { every = 800 })

FrameOS.onAsk('placePay', function(source, id)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    refresh(source, d)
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
    if d.bank >= place.rent then
        d.bank = d.bank - place.rent
    elseif not FrameOS.takeCash(source, place.rent, 'overdue rent ' .. id) then
        return no('You need ' .. place.rent .. ' to pay the rent')
    end
    mine.locked = nil
    mine.paidUntil = os.time() + week()
    publish(id, d)
    saveRegistry()
    FrameOS.markDirty(source)
    FrameOS.log('places', source, 'paid the rent for ' .. id)
    FrameOS.push(source)
    return { ok = true }
end, { every = 800 })

FrameOS.onAsk('placeLeave', function(source, id)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    refresh(source, d)
    local mine = place and d.places[id]
    if not mine then
        return no('That is not your place')
    end
    if not atPlace(source, id, place) then
        return no('You are not at that door')
    end
    if not isEmpty(registry[id] and registry[id].stash) then
        return no('Empty the stash first')
    end
    d.places[id] = nil
    registry[id] = nil          -- the keys go with it
    saveRegistry()
    if FrameOS.closeDoorsOf then FrameOS.closeDoorsOf(id) end
    if FrameOS.carsLeaveGarage then FrameOS.carsLeaveGarage(d, 'place:' .. id) end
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

FrameOS.onAsk('placeKey', function(source, id, action, who)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    refresh(source, d)
    local entry = place and registry[id]
    if not entry or entry.owner ~= FrameOS.idOf(source) then
        return no('That is not your place')
    end
    if not atPlace(source, id, place) then
        return no('You are not at that door')
    end
    entry.keys = entry.keys or {}

    if action == 'give' then
        if count(entry.keys) >= (Config.placeKeysMax or 5) then
            return no('You have given out the most keys allowed')
        end
        -- who: a player id (/givekeys <id>, must be within 8 m of you), or nothing for the nearest player within 5 m
        local mine = GetEntityCoords(GetPlayerPed(source))
        local best, bestDist = nil, 5.0
        if who ~= nil then
            local target = tonumber(who)
            if not target or target == source or not GetPlayerPed(target) or GetPlayerPed(target) == 0 or not FrameOS.idOf(target) then
                return no('There is nobody with that id')
            end
            if #(GetEntityCoords(GetPlayerPed(target)) - mine) > 8.0 then
                return no('They are too far away')
            end
            best = target
        else
            FrameOS.eachPlayer(function(other)
                if other ~= source and GetPlayerPed(other) and GetPlayerPed(other) ~= 0 then
                    local dist = #(GetEntityCoords(GetPlayerPed(other)) - mine)
                    if dist <= bestDist and FrameOS.idOf(other) then
                        best, bestDist = other, dist
                    end
                end
            end)
        end
        if not best then
            return no('Nobody is close enough')
        end
        local license = FrameOS.idOf(best)
        if entry.keys[license] then
            return no('They already have a key')
        end
        local name = FrameOS.characterName(best) or 'Someone'
        entry.keys[license] = name
        saveRegistry()
        FrameOS.log('places', source, 'gave a key to ' .. id .. ' to ' .. name)
        FrameOS.push(source)
        FrameOS.push(best)
        TriggerClientEvent('frameos:tell', best, (FrameOS.characterName(source) or 'Someone') .. ' gave you a key to ' .. place.name)
        return { ok = true, name = name }
    elseif action == 'take' then
        if type(who) == 'number' then      -- /takekeys <player id>: the license of that player
            who = FrameOS.idOf(who)
        end
        if type(who) ~= 'string' or not entry.keys[who] then
            return no('They have no key')
        end
        local name = entry.keys[who]
        entry.keys[who] = nil
        saveRegistry()
        FrameOS.log('places', source, 'took back the key to ' .. id .. ' from ' .. name)
        FrameOS.push(source)
        FrameOS.eachPlayer(function(other)
            if FrameOS.idOf(other) == who then FrameOS.push(other) end
        end)
        return { ok = true, name = name }
    end
    return no('Bad request')
end, { every = 600 })

-- ---------------------------------------------------------------- the locks of walk-in places
-- every door is locked until the owner or a key holder opens it. nothing is saved: after a restart everything is locked.

local doorsOpen = {}      -- place id -> true while open
local openToken = {}      -- place id -> number, for doors opened for a few seconds (the doorbell)

local function pushDoors()
    TriggerClientEvent('frameos:doors', -1, doorsOpen)
end

local function setDoor(id, open)
    doorsOpen[id] = open or nil
    openToken[id] = nil
    pushDoors()
end

-- the owner gave the place up: lock it
function FrameOS.closeDoorsOf(id)
    if doorsOpen[id] then setDoor(id, false) end
end

FrameOS.onAsk('doorStates', function()
    return { ok = true, open = doorsOpen }
end, { every = 1000 })

FrameOS.onAsk('placeDoor', function(source, id, want)
    local d = FrameOS.getPlayer(source)
    if not Config.walkinOf(id) then
        return no('This place has no walk-in door')
    end
    local role = FrameOS.placeAccess(source, d, id, 99999.0)   -- who you are; where you stand is checked below
    if not role then
        return no('You have no key')
    end
    -- you must be at one of its real doors (what the client says about where the door is never counts) or its circle
    local place = Config.places[id]
    local close = near(source, place.x, place.y, place.z, 4.0)
    for _, door in ipairs(Config.walkinOf(id).doors or {}) do
        if near(source, door.x, door.y, door.z, (Config.doorReach or 1.6) + 2.0) then close = true end
    end
    if not close then
        return no('You are not at the door')
    end
    if type(want) == 'boolean' then
        setDoor(id, want)     -- the prompt says which state it wants, so two quick presses cannot flip it back
    else
        setDoor(id, not doorsOpen[id])
    end
    FrameOS.log('places', source, (doorsOpen[id] and 'unlocked ' or 'locked ') .. id)
    return { ok = true, open = doorsOpen[id] == true }
end, { every = 500 })

-- Y on the doorbell: open the door for a few seconds
FrameOS.onAsk('placeDoorOpen', function(source, id)
    local d = FrameOS.getPlayer(source)
    if not Config.walkinOf(id) then
        return no('This place has no walk-in door')
    end
    if not FrameOS.placeAccess(source, d, id, 9999.0) then
        return no('You cannot open the door')
    end
    setDoor(id, true)
    local token = (openToken[id] or 0) + 1
    openToken[id] = token
    SetTimeout(Config.placeDoorOpenSeconds * 1000, function()
        if openToken[id] == token then setDoor(id, false) end
    end)
    return { ok = true }
end, { every = 500 })
