-- instances: going inside a place that has a shell (data/shells.lua), the doorbell, and the private creator.
--
-- an instance is a routing bucket: the game keeps everybody in a different bucket apart, they cannot see or hear
-- each other, and each bucket has its own peds and cars. every place gets one bucket, so people inside room 5 are
-- together and alone, even though every room 5 is built at the same spot. what is built there is only a prop that
-- each player's own game spawns (modules/shells.lua), the server only decides who is in which bucket.
--
-- asks:
--   placeEnter(id)         you stand at the door and you are the owner or have a key: you go in
--   placeExit()            you are inside: you go back out (the answer says where the door is)
--   placeRing(id)          you stand at the door of a place that is not yours and ring the doorbell
--   placeLetIn(ringer)     the owner or a key holder who is inside lets that person in
--   creatorStart/creatorEnd   the character creator runs in a bucket of its own, so nobody sees you while you pick a face
-- other files use FrameOS.insidePlace(source) = the id of the place you are inside, or nil.

local no = function(why) return { ok = false, why = why } end

local inside = {}      -- source -> place id
local rung = {}        -- ringer source -> { id, time }

local BUCKET_BASE = 1000
local CREATOR_BASE = 20000

-- a bucket number for each place, the same every time
local bucketOf = {}
do
    local list = {}
    for id in pairs(Config.places) do list[#list + 1] = id end
    table.sort(list)
    for i, id in ipairs(list) do bucketOf[id] = BUCKET_BASE + i end
end

local function near(source, x, y, z, range)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - vector3(x, y, z)) <= range
end

function FrameOS.insidePlace(source)
    return inside[source]
end

local function setBucket(source, bucket)
    SetPlayerRoutingBucket(source, bucket)
    if bucket ~= 0 then
        SetRoutingBucketPopulationEnabled(bucket, false)   -- no street peds or cars in a private room
    end
end

-- what the client needs to build the room
local function shellFor(id, role)
    local shell = Config.shellOf(id)
    if not shell then return nil end
    -- role: 'owner', 'key' or 'guest' (let in by the doorbell). the screen only draws what you may use
    return { model = shell.model, enter = shell.enter, exit = shell.exit, stash = shell.stash, wardrobe = shell.wardrobe, rest = shell.rest,
        origin = Config.shellOrigin, role = role }
end

local function putInside(source, id)
    inside[source] = id
    setBucket(source, bucketOf[id])
end

local function bringOut(source)
    inside[source] = nil
    setBucket(source, 0)
end

AddEventHandler('playerDropped', function()
    inside[source] = nil
    rung[source] = nil
end)

FrameOS.onAsk('placeEnter', function(source, id)
    local d = FrameOS.getPlayer(source)
    local place = type(id) == 'string' and Config.places[id]
    if not place or not Config.shellOf(id) then
        return no('This place has no inside yet')
    end
    if inside[source] then
        return no('You are already inside')
    end
    if not near(source, place.x, place.y, place.z, 4.0) then
        return no('You are not at that door')
    end
    local role = FrameOS.placeAccess(source, d, id, 4.0)
    if not role then
        return no('The door is locked')
    end
    putInside(source, id)
    FrameOS.log('places', source, 'went inside ' .. id)
    return { ok = true, id = id, shell = shellFor(id, role) }
end, { every = 800 })

FrameOS.onAsk('placeExit', function(source)
    local id = inside[source]
    local place = id and Config.places[id]
    if not place then
        return no('You are not inside a place')
    end
    bringOut(source)
    FrameOS.log('places', source, 'left ' .. id)
    return { ok = true, door = { x = place.x, y = place.y, z = place.z, h = place.h or 0.0 } }
end, { every = 500 })

-- resting inside (the bed circle): only the owner, same as the door menu used to be
FrameOS.onAsk('placeRest', function(source, walkId)
    local id = inside[source]
    if not id and type(walkId) == 'string' and FrameOS.inWalkin(source, walkId) then
        id = walkId     -- the bed of a walk-in place (data/walkins.lua)
    end
    local d = FrameOS.getPlayer(source)
    if not id then
        return no('You are not inside a place')
    end
    if FrameOS.placeAccess(source, d, id, 9999.0) ~= 'owner' then
        return no('Only the owner can rest here')
    end
    return { ok = true }
end, { every = 500 })

-- the doorbell: the people inside who may open the door get a ring
FrameOS.onAsk('placeRing', function(source, id)
    local place = type(id) == 'string' and Config.places[id]
    if not place or not (Config.shellOf(id) or Config.walkinOf(id)) then
        return no('Nothing happens')
    end
    if inside[source] then
        return no('You are already inside')
    end
    if not near(source, place.x, place.y, place.z, 4.0) then
        return no('You are not at that door')
    end
    local name = FrameOS.characterName(source) or 'Someone'
    local heard = 0
    FrameOS.eachPlayer(function(other, od)
        if (inside[other] == id or FrameOS.inWalkin(other, id)) and other ~= source then
            local role = FrameOS.placeAccess(other, od, id, 9999.0)   -- anywhere: they are inside
            if role then
                heard = heard + 1
                TriggerClientEvent('frameos:doorbell', other, id, source, name)
            end
        end
    end)
    if heard == 0 then
        return no('Nobody answers')
    end
    rung[source] = { id = id, time = os.time() }
    return { ok = true }
end, { every = 5000 })

FrameOS.onAsk('placeLetIn', function(source, ringer)
    local id = inside[source]
    local d = FrameOS.getPlayer(source)
    if not id then
        return no('You are not inside')
    end
    if not FrameOS.placeAccess(source, d, id, 9999.0) then
        return no('You cannot open the door')
    end
    local ring = type(ringer) == 'number' and rung[ringer]
    if not ring or ring.id ~= id or os.time() - ring.time > 60 then
        return no('They are not at the door any more')
    end
    local place = Config.places[id]
    if inside[ringer] or not near(ringer, place.x, place.y, place.z, 6.0) then
        return no('They are not at the door any more')
    end
    rung[ringer] = nil
    putInside(ringer, id)
    FrameOS.log('places', ringer, 'was let into ' .. id .. ' by ' .. (FrameOS.characterName(source) or '?'))
    TriggerClientEvent('frameos:enterShell', ringer, id, shellFor(id, 'guest'))
    return { ok = true }
end, { every = 500 })

-- ---------------------------------------------------------------- the creator in a bucket of its own

FrameOS.onAsk('creatorStart', function(source)
    if not inside[source] then
        setBucket(source, CREATOR_BASE + source)
    end
    return { ok = true }
end, { every = 500 })

FrameOS.onAsk('creatorEnd', function(source)
    if not inside[source] then
        setBucket(source, 0)
    end
    return { ok = true }
end, { every = 500 })
