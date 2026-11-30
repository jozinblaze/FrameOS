-- runs the REAL server files (server/core.lua, economy.lua, storage.lua) against a fake FiveM.
-- from the frameos folder:   lua tests/server_test.lua      (any Lua 5.3 works)
local fails = 0
local say = print
local function check(cond, msg)
    if cond then say('ok   ' .. msg) else say('FAIL ' .. msg); fails = fails + 1 end
end

-- ---------------------------------------------------------- fake FiveM
local files, handlers, events = {}, {}, {}
local saveWorks = true
local now = 0
local pos = { x = 0, y = 0, z = 0 }
local ids = { [1] = 'license:aaa', [2] = 'license:bbb', [3] = 'license:aaa' }

local function vec(x, y, z)
    return setmetatable({ x = x, y = y, z = z }, {
        __sub = function(a, b) return vec(a.x - b.x, a.y - b.y, a.z - b.z) end,
        __len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end,
    })
end
vector3 = vec

-- tiny JSON that round-trips tables (good enough to test saving and loading)
local function ser(v)
    local t = type(v)
    if t == 'table' then
        local out = {}
        for k, x in pairs(v) do out[#out + 1] = string.format('[%q]=%s', tostring(k), ser(x)) end
        return '{' .. table.concat(out, ',') .. '}'
    elseif t == 'string' then return string.format('%q', v) end
    return tostring(v)
end
json = {
    encode = function(v) return 'T' .. ser(v) end,
    decode = function(s)
        if s:sub(1, 1) ~= 'T' then
            if s == '5' then return 5 end
            return nil
        end
        local env = {}
        local fn = load('return ' .. s:sub(2):gsub('%[%"([^"]-)%"%]=', function(k) return '["' .. k .. '"]=' end), 'j', 't', env)
        local data = fn()
        -- keys were saved as strings; turn numeric ones back into numbers
        local function fix(t)
            local r = {}
            for k, v in pairs(t) do
                if type(v) == 'table' then v = fix(v) end
                r[tonumber(k) or k] = v
            end
            return r
        end
        return fix(data)
    end,
}

function GetCurrentResourceName() return 'frameos' end
function LoadResourceFile(_, p) return files[p] end
function SaveResourceFile(_, p, c) if saveWorks or p:find('backups') or p:find('broken') then files[p] = c; return true end return false end
function GetGameTimer() return now end
timers = {}
function SetTimeout(ms, fn) timers[#timers + 1] = fn end
function CreateThread() end
function Wait() end
function RegisterNetEvent(name, fn) handlers[name] = fn end
function AddEventHandler(name, fn) handlers[name] = handlers[name] or {}; if type(handlers[name]) == 'function' then handlers[name] = { handlers[name] } end table.insert(handlers[name], fn) end
function TriggerClientEvent(name, src, ...) events[#events + 1] = { name = name, src = src } end
local buckets = {}
function SetPlayerRoutingBucket(s, b) buckets[s] = b end
function SetRoutingBucketPopulationEnabled() end
local dropped = {}
function DropPlayer(s, why) dropped[#dropped + 1] = s end
function GetPlayerName(s) return 'P' .. s end
function GetPlayerIdentifierByType(s) return ids[s] end
function GetPlayerIdentifiers(s) return { ids[s] } end
function IsPlayerAceAllowed() return false end
local spots = {}   -- a player id -> where they stand, when it is not the shared pos
function GetPlayerPed(s) return s end
function GetEntityCoords(e) local p = spots[e] or pos; return vec(p.x, p.y, p.z) end
function print() end
os.date = os.date

local function fire(name, src, ...)
    local h = handlers[name]
    if type(h) == 'function' then _G.source = src; h(...) else for _, f in ipairs(h or {}) do _G.source = src; f(...) end end
end

-- the real config and data
local function run(f) local fn, e = loadfile(f); if not fn then error(e) end; return fn() end
Config = {}
run('config.lua')
for _, f in ipairs({ 'data/items.lua', 'data/vehicles.lua', 'data/shops.lua', 'data/jobs.lua', 'data/banks.lua', 'data/storage.lua', 'data/character.lua', 'data/clothes.lua', 'data/places.lua', 'data/shells.lua', 'data/walkins.lua' }) do run(f) end
files['local.lua'] = "Config.admins = { 'license:bbb', 'license:ccc' }\nConfig.somethingElse = 5\nos.exit(1)\n"   -- the last line must not be able to run
Config.testCommands = true

run('server/core.lua'); run('server/store.lua'); run('server/needs.lua'); run('server/character.lua'); run('server/places.lua'); run('server/instances.lua'); run('server/clothes.lua'); run('server/economy.lua'); run('server/storage.lua')
local ask = function(src, name, ...)
    -- go through the real frameos:ask event and catch the answer
    local got
    local old = TriggerClientEvent
    TriggerClientEvent = function(n, s, id, ok, result) if n == 'frameos:answer' then got = { ok = ok, result = result } else old(n, s, id, ok, result) end end
    now = now + 8100   -- just past the longest rate limit (8 s), so requests are not "too fast"
    _G.source = src
    handlers['frameos:ask'](1, name, ...)
    TriggerClientEvent = old
    return got
end

-- ---------------------------------------------------------- tests
fire('frameos:join', 1)
local d = FrameOS.getPlayer(1)
check(d and d.cash == (Config.startCash or 0), 'a new player loads with the starting cash')
check(Config.loadout and #Config.loadout == 0, 'new players start with no spawn weapons')

-- saving: a failed write must not count as saved
d.cash = 777; FrameOS.markDirty(1)
saveWorks = false
fire('onResourceStop', 1, 'frameos')     -- tries to save everyone, the write fails
check(files['playerdata/license_aaa.json'] == nil, 'a failed write leaves no file')
saveWorks = true
fire('onResourceStop', 1, 'frameos')     -- the record stayed dirty, so the next save writes it
check(files['playerdata/license_aaa.json'] and json.decode(files['playerdata/license_aaa.json']).cash == 777,
    'after a failed write the data is still saved on the next try')
fire('playerDropped', 1)

-- unreadable file is kept, not overwritten
files['playerdata/license_bbb.json'] = 'garbage{{'
fire('frameos:join', 2)
local broken = false
for name in pairs(files) do if name:find('license_bbb.json.broken') then broken = true end end
check(broken, 'an unreadable player file is copied to .broken before starting fresh')
-- a file that parses but is not a table
fire('playerDropped', 2)
files['playerdata/license_bbb.json'] = '5'
fire('frameos:join', 2)
check(type(FrameOS.getPlayer(2)) == 'table', 'a file that is not a table does not crash the load')
check(FrameOS.getPlayer(2).cash == (Config.startCash or 0), '... and starts fresh')

-- bank
pos = { x = Config.banks[1].x, y = Config.banks[1].y, z = Config.banks[1].z }
d = FrameOS.getPlayer(2); d.cash = 1000; d.bank = 0
local r = ask(2, 'bank', 'deposit', 400, 'bank')
check(r.ok and r.result.ok and d.cash == 600 and d.bank == 400, 'deposit at a bank moves money')
r = ask(2, 'bank', 'deposit', 999999, 'bank')
check(r.result.ok == false and d.cash == 600, 'cannot deposit more than you carry')
pos = { x = 9999, y = 9999, z = 0 }
r = ask(2, 'bank', 'deposit', 100, 'bank')
check(r.result.ok == false, 'a bank deposit away from a bank is refused')
d.bank = 20000
r = ask(2, 'bank', 'withdraw', Config.atmDailyLimit + 1, 'atm')
check(r.result.ok == false, 'ATM refuses above the daily limit')
r = ask(2, 'bank', 'withdraw', Config.atmDailyLimit, 'atm')
check(r.result.ok == true, 'ATM gives up to the daily limit')
r = ask(2, 'bank', 'withdraw', 1, 'atm')
check(r.result.ok == false, 'ATM limit is used up')
r = ask(2, 'bank', 'withdraw', -5, 'atm')
check(r.result.ok == false, 'negative amounts are refused')

-- job cap is per license, not per server id
local names = {}
for id in pairs(Jobs) do names[#names + 1] = id end
table.sort(names, function(a, b) return Jobs[a].pay.max > Jobs[b].pay.max end)   -- the best paying job reaches the cap fastest
local jobId = names[1]
local job = Jobs[jobId]
local pay = job.pay.max
d.jobrep = d.jobrep or {}
local total, tries = 0, 0
while tries < 400 do   -- 400 requests at 8.1 s is still inside one hour
    r = ask(2, 'jobPay', jobId, pay, 0)
    if not (r.result and r.result.ok) then break end
    total = total + pay; tries = tries + 1
end
check(total <= Config.jobHourlyCap and total > Config.jobHourlyCap - pay * 2, 'job pay stops right at the hourly cap (' .. total .. ')')
fire('playerDropped', 2)
ids[2] = 'license:bbb'
fire('frameos:join', 2)
r = ask(2, 'jobPay', jobId, pay, 0)
check(r.result.ok == false, 'leaving and rejoining does not reset the hourly job cap')

-- storage: trunk and sellVehicle
d = FrameOS.getPlayer(2)
d.owned = { { id = 1, model = 'futo', name = 'Futo', price = 1000, plate = 'FRTEST1' } }
d.bag = { burger = 3 }
r = ask(2, 'storageMove', 'trunk', 'FRTEST1', 'in', 'burger', 2)
check(r.result and r.result.ok and d.bag.burger == 1 and d.storage['trunk:FRTEST1'].burger == 2, 'moving into a trunk works')
r = ask(2, 'storageMove', 'trunk', 'FRTEST1', 'in', 'burger', 5)
check(r.result.ok == false, 'cannot put in more than you have')
r = ask(2, 'storageMove', 'trunk', 'NOTMINE', 'in', 'burger', 1)
check(r.result.ok == false, 'cannot use a trunk you do not own')
r = ask(2, 'sellVehicle', 1)
check(r.result.ok == false, 'cannot sell a car with things in the trunk')
ask(2, 'storageMove', 'trunk', 'FRTEST1', 'out', 'burger', 2)
r = ask(2, 'sellVehicle', 1)
check(r.result.ok == true, 'an emptied car can be sold')

-- storage depends on the vehicle
d.owned = { { id = 2, model = 'faggio', name = 'Faggio', price = 4000, plate = 'BIKE1' }, { id = 3, model = 'futo', name = 'Futo', price = 1000, plate = 'CAR1' } }
d.bag = { burger = 2 }
r = ask(2, 'storageMove', 'trunk', 'BIKE1', 'in', 'burger', 1)
check(r.result.ok == false and r.result.why == 'This vehicle has no trunk', 'a bike has no trunk')
r = ask(2, 'storageMove', 'glove', 'BIKE1', 'in', 'burger', 1)
check(r.result.ok == false and r.result.why == 'This vehicle has no glovebox', 'a bike has no glovebox')
r = ask(2, 'storageMove', 'glove', 'CAR1', 'in', 'burger', 1)
check(r.result.ok, 'a car has a glovebox')
check(Config.trunkCapacity('rumpo') ~= nil and Config.trunkWeights.Commercial > Config.trunkWeights.Sedans, 'work vehicle categories carry more than a sedan')
Config.trunkByModel.futo = 500
check(Config.trunkCapacity('futo') == 500, 'a model override beats its category')
Config.trunkByModel.futo = nil
Config.gloveboxByModel.futo = 0
check(Config.gloveboxCapacity('futo') == 0, 'a glovebox override of 0 removes it')
Config.gloveboxByModel.futo = nil

-- hunger and thirst
d = FrameOS.getPlayer(2)
check(d.needs.hunger == 100 and d.needs.thirst == 100, 'a new player starts fed and watered')
FrameOS.needsTick()
check(math.abs(d.needs.hunger - (100 - Config.needs.hungerPerMinute)) < 1e-9, 'one minute lowers hunger')
check(math.abs(d.needs.thirst - (100 - Config.needs.thirstPerMinute)) < 1e-9, 'one minute lowers thirst (faster than hunger)')
d.needs.hunger = 10; d.needs.thirst = 10
d.bag = { burger = 1, water = 1, bandage = 1 }
r = ask(2, 'useItem', 'burger')
check(r.result.ok and d.needs.hunger == 10 + Items.burger.food and d.bag.burger == nil, 'a burger raises hunger and is used up')
check(r.result.food == Items.burger.food, 'the answer says what it fed (so the screen can animate)')
r = ask(2, 'useItem', 'water')
check(r.result.ok and d.needs.thirst == 10 + Items.water.drink, 'water raises thirst')
d.needs.hunger = 100; d.needs.thirst = 100
d.bag = { burger = 1, water = 1 }
r = ask(2, 'useItem', 'burger')
check(r.result.ok == false and d.bag.burger == 1, 'food is refused (and kept) when you are not hungry')
r = ask(2, 'useItem', 'water')
check(r.result.ok == false and d.bag.water == 1, 'a drink is refused (and kept) when you are not thirsty')
d.needs.hunger = 99.0; d.bag = { burger = 1 }
r = ask(2, 'useItem', 'burger')
check(r.result.ok == false, 'almost full also counts as not hungry')
d.needs.hunger = 90; d.needs.thirst = 90
r = ask(2, 'useItem', 'burger')
check(r.result.ok and d.needs.hunger == 100, 'needs never go above 100')
for i = 1, 200 do FrameOS.needsTick() end
check(d.needs.hunger == 0 and d.needs.thirst == 0, 'needs never go below 0')
check(not (d.needs.hunger < 0), '... (clamped)')
r = ask(2, 'hospitalBill')
check(d.needs.hunger == Config.needs.afterDeath and d.needs.thirst == Config.needs.afterDeath, 'waking up at the hospital lifts needs to the set level')
d.needs.hunger = 90
ask(2, 'hospitalBill')
check(d.needs.hunger == 90, 'waking up never lowers needs')
r = ask(2, 'admin', 'setneeds', 20, 5)
check(r.result.ok and d.needs.hunger == 20 and d.needs.thirst == 5, 'admin /setneeds works')
r = ask(2, 'admin', 'setneeds', 500, -3)
check(d.needs.hunger == 100 and d.needs.thirst == 0, 'admin /setneeds is clamped to 0-100')

-- a half-written needs table in an old file does not break the load
fire('playerDropped', 2)
files['playerdata/license_bbb.json'] = json.encode({ cash = 10, needs = { hunger = 'x' } })
fire('frameos:join', 2)
check(FrameOS.getPlayer(2).needs.hunger == 100 and FrameOS.getPlayer(2).needs.thirst == 100, 'a damaged needs table is repaired on load')

-- the character
local function sample()
    local f = {}
    for i = 1, 20 do f[i] = 0.5 end
    return {
        name = { first = '  jASON ', last = "o'neil-smith" }, sex = 'm',
        look = { mother = 30, father = 5, shapeMix = 0.3, skinMix = 0.7, features = f,
            overlays = { { id = 2, style = 5, opacity = 0.8, color = 4 }, { id = 4, style = 99, opacity = 1, color = 0 }, { id = 77, style = 1 } },
            hair = { style = 12, color = 3, highlight = 9 }, eyes = 6 },
        outfit = { parts = { { id = 11, drawable = 0, texture = 1 }, { id = 0, drawable = 5, texture = 0 }, { id = 2, drawable = 5, texture = 0 } }, props = { { id = 0, drawable = -1, texture = 0 } } },
    }
end
local c, why = FrameOS.cleanCharacter(sample())
check(c and c.name.first == 'Jason' and c.name.last == "O'neil-Smith", 'names are trimmed and capitalised')
check(c.look.mother == 30 and c.look.father == 5 and c.look.eyes == 6, 'valid numbers are kept')
check(#c.look.overlays == 1 and c.look.overlays[1].id == 2, 'an overlay style that does not exist, and an unknown overlay, are dropped')
check(#c.outfit.parts == 1 and c.outfit.parts[1].id == 11, 'head (0) and hair (2) are not outfit slots')
local bad = sample(); bad.look.mother = 9999; bad.look.father = -5; bad.look.shapeMix = 5; bad.look.features[3] = 0/0; bad.look.features[4] = 'x'; bad.look.hair.color = 1e9
c = FrameOS.cleanCharacter(bad)
check(c.look.mother == 21 and c.look.father == 0 and c.look.shapeMix == 1, 'a parent that is not in the list becomes the first in the list, mixes are clamped')
bad = sample(); bad.look.mother = 45; bad.look.father = 44; local c2 = FrameOS.cleanCharacter(bad)
check(c2.look.mother == 45 and c2.look.father == 44, 'the special parents (mother 45, fathers 42 to 44) are allowed')
bad = sample(); bad.look.mother = 16; bad.look.father = 25; c2 = FrameOS.cleanCharacter(bad)
check(c2.look.mother == 21 and c2.look.father == 0, 'a father number used as a mother (and the reverse) is not allowed')
bad = sample(); bad.look.mother = 31; bad.look.father = 16; c2 = FrameOS.cleanCharacter(bad)
check(c2.look.mother == 31 and c2.look.father == 16, 'mother 31 with father 16 is allowed')
check(c.look.features[3] == 0 and c.look.features[4] == 0 and #c.look.features == 20, 'NaN and text in a slider become 0, always 20 sliders')
check(c.look.hair.color == 63, 'hair color is clamped')
bad = sample(); bad.sex = 'x'; check(FrameOS.cleanCharacter(bad) == nil, 'bad sex is refused')
bad = sample(); bad.name.first = 'A'; check(FrameOS.cleanCharacter(bad) == nil, 'a one letter name is refused')
bad = sample(); bad.name.last = 'Bob<script>'; check(FrameOS.cleanCharacter(bad) == nil, 'symbols in a name are refused')
bad = sample(); bad.name.first = string.rep('a', 40); check(FrameOS.cleanCharacter(bad) == nil, 'a long name is refused')
check(FrameOS.cleanCharacter('x') == nil and FrameOS.cleanCharacter({}) == nil, 'junk is refused')

fire('frameos:join', 3)   -- a normal (non admin) player
d = FrameOS.getPlayer(3)
check(d.character == nil, 'a new player has no character')
r = ask(3, 'saveCharacter', sample())
check(r.result.ok and d.character and d.character.name.first == 'Jason', 'a player with no character can save one')
check(FrameOS.characterName(3) == "Jason O'neil-Smith", 'FrameOS.characterName gives the full name')
r = ask(3, 'saveCharacter', sample())
check(r.result.ok == false, 'a normal player cannot change an existing character')
r = ask(2, 'saveCharacter', sample())
check(r.result.ok and FrameOS.getPlayer(2).character, 'an admin can (the /creator test command)')
Config.testCommands = false
r = ask(2, 'saveCharacter', sample())
check(r.result.ok == false, 'even an admin cannot once test commands are off')
Config.testCommands = true

-- local.lua
check(Config.admins[1] == 'license:bbb' and Config.admins[2] == 'license:ccc', 'local.lua sets the admins')
check(Config.somethingElse == nil, 'local.lua can only change admins, importEnabled and importCashMax')

-- /saveclothes
r = ask(3, 'saveClothes', { parts = { { id = 11, drawable = 4, texture = 1 } }, props = {} })
check(r.result.ok == false, 'a normal player cannot use saveClothes')
r = ask(2, 'saveClothes', { parts = { { id = 11, drawable = 4, texture = 1 }, { id = 0, drawable = 9, texture = 0 } }, props = { { id = 6, drawable = 2, texture = 0 } } })
check(r.result.ok and #FrameOS.getPlayer(2).character.outfit.parts == 1 and FrameOS.getPlayer(2).character.outfit.parts[1].drawable == 4, 'an admin can save what they wear (head slot dropped)')
check(FrameOS.getPlayer(2).character.name.first == 'Jason', '... and the rest of the character is untouched')

-- clothing stores, barbers, wardrobes
local store, barber, wspot = Config.clothingStores[1], Config.barbers[1], Config.wardrobes[1]
local pc = FrameOS.getPlayer(3)
local function put(spot) pos.x, pos.y, pos.z = spot.x, spot.y, spot.z end
local function newOutfit(top, hat)
    return { parts = { { id = 11, drawable = top, texture = 0 }, { id = 4, drawable = 3, texture = 0 }, { id = 2, drawable = 99, texture = 0 } },
             props = { { id = 0, drawable = hat, texture = 0 } } }
end
pc.cash = 1000
put({ x = 0, y = 0, z = 0 })
r = ask(3, 'buyClothes', 1, newOutfit(7, 3))
check(r.result.ok == false and pc.cash == 1000, 'clothing store: refused when you are not there')
put(store)
r = ask(3, 'buyClothes', 1, newOutfit(7, 3))
check(r.result.ok and pc.cash == 1000 - Config.clothesPrice, 'clothing store: bought, flat price taken')
local function find(list, id) for _, e in ipairs(list) do if e.id == id then return e end end end
check(find(pc.character.outfit.parts, 11).drawable == 7 and find(pc.character.outfit.props, 0).drawable == 3, '... and the new clothes are saved')
check(find(pc.character.outfit.parts, 2) == nil, '... a slot that is not for sale (hair) is not taken from the client')
r = ask(3, 'buyClothes', 1, newOutfit(7, 3))
check(r.result.ok == false and r.result.why == 'Nothing changed' and pc.cash == 1000 - Config.clothesPrice, 'clothing store: no charge when nothing changed')
pc.cash = 10
r = ask(3, 'buyClothes', 1, newOutfit(8, 3))
check(r.result.ok == false and find(pc.character.outfit.parts, 11).drawable == 7, 'clothing store: too poor, nothing changes')
pc.cash = 1000
r = ask(3, 'buyClothes', 99, newOutfit(8, 3))
check(r.result.ok == false, 'clothing store: a store number that does not exist is refused')
r = ask(3, 'buyClothes', 1, 'junk')
check(r.result.ok == false, 'clothing store: junk is refused')

local oldLook = FrameOS.cleanLook(pc.character.look)
put(barber)
local newLook = FrameOS.cleanLook(pc.character.look)
newLook.hair.style = 5; newLook.eyes = 4
newLook.overlays = { { id = 1, style = 2, opacity = 0.5, color = 3 }, { id = 0, style = 9, opacity = 1.0, color = 0 } }
newLook.mother = 30; newLook.features[1] = 0.9
local cashBefore = pc.cash
r = ask(3, 'buyBarber', 1, newLook)
check(r.result.ok and pc.cash == cashBefore - Config.barberPrice, 'barber: paid')
check(pc.character.look.hair.style == 5 and pc.character.look.eyes == 4, 'barber: hair and eyes changed')
local beard = nil
for _, o in ipairs(pc.character.look.overlays) do if o.id == 1 then beard = o end end
check(beard and beard.style == 2, 'barber: facial hair changed')
local blemish = nil
for _, o in ipairs(pc.character.look.overlays) do if o.id == 0 then blemish = o end end
check(blemish == nil, 'barber: skin overlays are not taken from the client')
check(pc.character.look.mother == oldLook.mother and pc.character.look.features[1] == oldLook.features[1], 'barber: parents and face shape stay the same')
cashBefore = pc.cash
r = ask(3, 'buyBarber', 1, newLook)
check(r.result.ok == false and pc.cash == cashBefore, 'barber: no charge when nothing changed')
put(store)
newLook.hair.style = 6
r = ask(3, 'buyBarber', 1, newLook)
check(r.result.ok == false, 'barber: refused when you are at a clothing store instead')

put(wspot)
r = ask(3, 'wardrobe', 'spot', 1, 'save', 2, { name = 'Night out', outfit = newOutfit(12, -1) })
check(r.result.ok and #pc.wardrobe == 1 and pc.wardrobe[1].slot == 2 and pc.wardrobe[1].name == 'Night out', 'wardrobe: saved into a slot')
r = ask(3, 'wardrobe', 'spot', 1, 'save', 2, { name = '<b>x</b>', outfit = newOutfit(13, -1) })
check(#pc.wardrobe == 1 and pc.wardrobe[1].name == 'Outfit 2', 'wardrobe: saving over a slot replaces it, a bad name becomes Outfit 2')
r = ask(3, 'wardrobe', 'spot', 1, 'rename', 2, 'Date night')
check(pc.wardrobe[1].name == 'Date night', 'wardrobe: rename')
r = ask(3, 'wardrobe', 'spot', 1, 'wear', 2)
check(r.result.ok and find(pc.character.outfit.parts, 11).drawable == 13, 'wardrobe: wearing a saved outfit changes your character outfit')
r = ask(3, 'wardrobe', 'spot', 1, 'wear', 4)
check(r.result.ok == false, 'wardrobe: an empty slot cannot be worn')
r = ask(3, 'wardrobe', 'spot', 1, 'save', Config.wardrobeSlots + 1, { outfit = newOutfit(1, -1) })
check(r.result.ok == false, 'wardrobe: a slot past the limit is refused')
put({ x = 0, y = 0, z = 0 })
r = ask(3, 'wardrobe', 'spot', 1, 'delete', 2)
check(r.result.ok == false and #pc.wardrobe == 1, 'wardrobe: refused when you are not there')
local house = next(Config.safehouses)
if house then
    put(Config.safehouses[house])
    r = ask(3, 'wardrobe', 'safehouse', house, 'delete', 2)
    check(r.result.ok and #pc.wardrobe == 0, 'wardrobe: works at a safehouse, delete')
end
r = ask(3, 'wardrobe', 'safehouse', 'nosuchplace', 'delete', 2)
check(r.result.ok == false, 'wardrobe: a safehouse that does not exist is refused')

-- bags
put(store); pc.cash = 5000
r = ask(3, 'buyClothes', 1, { parts = { { id = 5, drawable = 44, texture = 0 } }, props = {} })
check(r.result.ok and pc.cash == 5000 - Config.clothesPrice - Config.bags[44].price, 'bag: a capacity bag costs its extra price')
check(FrameOS.bagLimit(pc) == Config.bagWeight + Config.bags[44].extra, 'bag: the limit goes up by the bag extra')
r = ask(3, 'buyClothes', 1, { parts = { { id = 5, drawable = 3, texture = 0 } }, props = {} })
check(r.result.ok and FrameOS.bagLimit(pc) == Config.bagWeight, 'bag: a bag that is not in the table is only for looks, base limit')
pc.character.outfit.parts = { { id = 5, drawable = 45, texture = 0 } }
pc.bag = { burger = 1 }
check(FrameOS.bagLimit(pc) == Config.bagWeight + Config.bags[45].extra, 'bag: the limit comes from the saved outfit')
pc.character.outfit.parts = {}
check(FrameOS.bagLimit(pc) == Config.bagWeight and pc.bag.burger == 1, 'bag: taking it off keeps your items, limit drops back')
pc.bag = {}; pc.cash = 5000

-- places: motel rooms, apartments, houses (the shared owner file, keys, rent)
local rooms, house = Config.places.motel1, Config.places.aunt
ids[5] = 'license:eee'; ids[6] = 'license:fff'
fire('frameos:join', 5); fire('frameos:join', 6)
local p5, p6 = FrameOS.getPlayer(5), FrameOS.getPlayer(6)
p5.cash = 100000; p5.bank = 5000; p6.cash = 100000
p5.character = FrameOS.cleanCharacter(sample()); p6.character = FrameOS.cleanCharacter(sample())
for _, far in ipairs({ 1, 2, 3, 4 }) do spots[far] = { x = 9999, y = 9999, z = 0 } end
local at5 = {}
local function standAt(spot, who) pos.x, pos.y, pos.z = spot.x, spot.y, spot.z end
standAt({ x = 0, y = 0, z = 0 })
r = ask(5, 'placeBuy', 'motel1')
check(r.result.ok == false and next(p5.places) == nil, 'places: refused when you are not at the door')
standAt(rooms)
r = ask(5, 'placeBuy', 'motel1')
check(r.result.ok and p5.places.motel1 and p5.places.motel1.kind == 'rent' and p5.cash == 100000 - rooms.rent, 'places: a room is rented, first week in cash')
check(p5.places.motel1.paidUntil > os.time(), '... and it is paid up for a week')
r = ask(5, 'placeBuy', 'motel1')
check(r.result.ok == false, 'places: cannot rent the same one twice')
r = ask(6, 'placeBuy', 'motel1')
check(r.result.ok == false and r.result.why == 'Somebody else has this place', 'places: one owner only, somebody else cannot take it')
check(FrameOS.placeInfo(6).motel1.state == 'taken' and FrameOS.placeInfo(5).motel1.state == 'mine', 'places: the client is told whose it is')
check(files['world/places.json'] and files['world/places.json']:find('motel1'), 'places: ownership is saved in world/places.json')

p5.bag = { burger = 2 }
r = ask(5, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok and FrameOS.placeStash('motel1').burger == 1, 'places: your own stash works (it is kept with the place)')
standAt({ x = 0, y = 0, z = 0 })
r = ask(5, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok == false, 'places: the stash does not work away from the door')
standAt(rooms)
r = ask(6, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok == false, 'places: somebody else cannot use your stash')
r = ask(5, 'wardrobe', 'place', 'motel1', 'save', 1, { name = 'Home', outfit = newOutfit(2, -1) })
check(r.result.ok, 'places: your wardrobe works at your place')
r = ask(6, 'wardrobe', 'place', 'motel1', 'save', 1, { name = 'Mine', outfit = newOutfit(2, -1) })
check(r.result.ok == false, 'places: somebody else cannot use your wardrobe')

-- keys
r = ask(6, 'placeKey', 'motel1', 'give')
check(r.result.ok == false, 'keys: only the owner can give a key')
r = ask(5, 'placeKey', 'motel1', 'give')
check(r.result.ok, 'keys: the owner gives a key to the nearest person')
check(FrameOS.placeInfo(6).motel1.state == 'key', '... and they are told they have one')
r = ask(5, 'placeKey', 'motel1', 'give')
check(r.result.ok == false, 'keys: they already have one')
p6.bag = { burger = 3 }
r = ask(6, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok and FrameOS.placeStash('motel1').burger == 2, 'keys: a key holder can use the stash')
r = ask(6, 'wardrobe', 'place', 'motel1', 'save', 1, { name = 'Mine', outfit = newOutfit(2, -1) })
check(r.result.ok == false, 'keys: ... but not the wardrobe')
r = ask(6, 'placeLeave', 'motel1')
check(r.result.ok == false, 'keys: a key holder cannot give the place up')
-- the owner goes offline, the key holder still gets to the stash
fire('playerDropped', 5)
r = ask(6, 'storageMove', 'stash', 'motel1', 'out', 'burger', 2)
check(r.result.ok and FrameOS.placeStash('motel1').burger == nil or FrameOS.placeStash('motel1').burger == 0, 'keys: the stash works while the owner is offline')
ids[5] = 'license:eee'; fire('frameos:join', 5); p5 = FrameOS.getPlayer(5)
check(p5.places.motel1 ~= nil and p5.places.motel1.kind == 'rent', 'places: the owner gets the place back from the shared file after relogging')
standAt(rooms)
r = ask(5, 'placeKey', 'motel1', 'take', 'license:fff')
check(r.result.ok and FrameOS.placeInfo(6).motel1.state == 'taken', 'keys: the owner takes the key back')
r = ask(6, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok == false, 'keys: ... and the stash is closed to them again')
-- /givekeys <id> and /takekeys <id>
r = ask(5, 'placeKey', 'motel1', 'give', 6)
check(r.result.ok and FrameOS.placeInfo(6).motel1.state == 'key', 'keys: /givekeys with a player id')
r = ask(5, 'placeKey', 'motel1', 'give', 99)
check(r.result.ok == false, 'keys: an id with nobody behind it is refused')
r = ask(5, 'placeKey', 'motel1', 'take', 6)
check(r.result.ok and FrameOS.placeInfo(6).motel1.state == 'taken', 'keys: /takekeys with a player id')
spots[6] = { x = rooms.x + 50, y = rooms.y, z = rooms.z }
r = ask(5, 'placeKey', 'motel1', 'give', 6)
check(r.result.ok == false, 'keys: a player far away cannot be given a key')
spots[6] = nil
standAt({ x = rooms.x + 500, y = rooms.y, z = rooms.z })
r = ask(5, 'placeKey', 'motel1', 'give', 6)
check(r.result.ok == false, 'keys: you must be at the place to give a key')
standAt(rooms)

-- rent comes out of the bank by itself, a week at a time
p5.places.motel1.paidUntil = os.time() - 10
p5.bank = 5000
ask(5, 'placeStatus')
check(p5.bank == 5000 - rooms.rent and p5.places.motel1.paidUntil > os.time() and not p5.places.motel1.locked, 'places: rent is taken from the bank when it is due')
-- three weeks missed, bank has money for two: two weeks are taken, then it locks
p5.places.motel1.paidUntil = os.time() - 21 * 86400 + 100
p5.bank = rooms.rent * 2
FrameOS.placeStash('motel1').burger = 1
ask(5, 'placeStatus')
check(p5.places.motel1.locked == true, 'places: rent that cannot be paid locks the place')
check(FrameOS.placeStash('motel1').burger == 1, '... and the stash is kept')
r = ask(5, 'storageMove', 'stash', 'motel1', 'out', 'burger', 1)
check(r.result.ok == false, 'places: a locked stash cannot be opened')
r = ask(5, 'wardrobe', 'place', 'motel1', 'save', 2, { outfit = newOutfit(2, -1) })
check(r.result.ok == false, 'places: a locked wardrobe cannot be used')
p5.bank = 0; p5.cash = 10
r = ask(5, 'placePay', 'motel1')
check(r.result.ok == false and p5.places.motel1.locked, 'places: cannot pay the rent without the money')
p5.cash = 5000
r = ask(5, 'placePay', 'motel1')
check(r.result.ok and not p5.places.motel1.locked and p5.places.motel1.paidUntil > os.time(), 'places: paying gets you back in')
r = ask(5, 'storageMove', 'stash', 'motel1', 'out', 'burger', 1)
check(r.result.ok, '... and the stash opens again')

-- giving up
r = ask(5, 'placeLeave', 'motel1')
check(r.result.ok and p5.places.motel1 == nil and FrameOS.placeStash('motel1') == nil, 'places: giving up a room (stash was emptied), the place is free again')
r = ask(6, 'placeBuy', 'motel1')
check(r.result.ok, 'places: somebody else can take it now')
ask(6, 'placeLeave', 'motel1')
p5.cash = 100000
standAt(house)
r = ask(5, 'placeBuy', 'aunt')
check(r.result.ok and p5.places.aunt.kind == 'own' and p5.cash == 100000 - house.price, 'places: a house is bought')
p5.bag = { burger = 1 }
ask(5, 'storageMove', 'stash', 'aunt', 'in', 'burger', 1)
r = ask(5, 'placeLeave', 'aunt')
check(r.result.ok == false and p5.places.aunt, 'places: cannot give up a place with things in the stash')
ask(5, 'storageMove', 'stash', 'aunt', 'out', 'burger', 1)
p5.cash = 0
r = ask(5, 'placeLeave', 'aunt')
check(r.result.ok and p5.cash == math.floor(house.price * Config.placeRefund), 'places: giving up a bought place pays back part of the price')
Config.placesMax = 1
p5.places = {}; p5.cash = 100000
standAt(rooms); ask(5, 'placeBuy', 'motel1'); standAt(house)
r = ask(5, 'placeBuy', 'aunt')
check(r.result.ok == false, 'places: the most places limit')
Config.placesMax = 4
ask(5, 'placeLeave', 'motel1')

-- a place saved in a player file from before the shared file (1.13) is claimed by that player, stash included
p5.places = { trailer = { kind = 'own' } }
p5.storage = { ['stash:trailer'] = { burger = 4 } }
fire('playerDropped', 5)
ids[5] = 'license:eee'
-- (the registry has no trailer, so joining again claims it)
fire('frameos:join', 5); p5 = FrameOS.getPlayer(5)
p5.places = { trailer = { kind = 'own' } }; p5.storage = { ['stash:trailer'] = { burger = 4 } }
standAt(Config.places.trailer)
ask(5, 'placeStatus')
check(FrameOS.placeInfo(5).trailer and FrameOS.placeInfo(5).trailer.state == 'mine' and FrameOS.placeStash('trailer').burger == 4, 'places: an old save is claimed once, with its stash')

for _, far in ipairs({ 1, 2, 3, 4 }) do spots[far] = nil end

-- the same license twice (two game windows)
ids[7] = 'license:bbb'      -- the same license as player 2 (an admin), who is connected
local droppedBefore = #dropped
fire('frameos:join', 7)
check(#dropped == droppedBefore + 1 and FrameOS.getPlayer(7) == nil, 'a second connection with the same license is refused')
Config.devSecondProfile = true
fire('frameos:join', 7)
local second = FrameOS.getPlayer(7)
check(second ~= nil and second ~= FrameOS.getPlayer(2) and FrameOS.idOf(7) == 'license:bbb#2', 'devSecondProfile: the second window gets its own profile (license#2)')
second.cash = 12345; FrameOS.markDirty(7)
check(FrameOS.getPlayer(2).cash ~= 12345, '... with its own data')
check(FrameOS.isAdmin(7) == true, '... and it is an admin too')
check(second.imported == true and FrameOS.profileOf(7) == '2' and FrameOS.profileOf(2) == nil, '... it never imports the old saves, and the client is told it is profile 2')
fire('playerDropped', 7)
check(files['playerdata/license_bbb_2.json'] and files['playerdata/license_bbb_2.json']:find('12345'), '... saved in its own file')
Config.testCommands = false
fire('frameos:join', 7)
check(FrameOS.getPlayer(7) == nil, 'devSecondProfile does nothing when testCommands is off')
Config.testCommands = true
Config.devSecondProfile = false

-- shell interiors, doorbell, private creator
local sent = {}
local oldTrigger = TriggerClientEvent
TriggerClientEvent = function(n, s, ...) sent[#sent + 1] = { name = n, src = s, args = { ... } }; return oldTrigger(n, s, ...) end
Config.shells.motelroom.model = 'shell_test'
ids[5] = 'license:eee'; ids[6] = 'license:fff'
p5 = FrameOS.getPlayer(5)
for _, far in ipairs({ 1, 2, 3, 4, 7 }) do spots[far] = { x = 9999, y = 9999, z = 0 } end
p5.cash = 100000; p5.bank = 5000
standAt(rooms)
ask(5, 'placeBuy', 'motel1')
r = ask(6, 'placeEnter', 'motel1')
check(r.result.ok == false, 'inside: somebody without a key cannot go in')
r = ask(5, 'placeEnter', 'motel1')
check(r.result.ok and r.result.shell and r.result.shell.model == 'shell_test' and buckets[5] and buckets[5] >= 1000, 'inside: the owner goes in, in a bucket of the room')
check(FrameOS.insidePlace(5) == 'motel1', '... and is marked as inside')
r = ask(5, 'placeEnter', 'motel1')
check(r.result.ok == false, 'inside: cannot go in twice')
-- inside counts as being there: stash and wardrobe work from inside, far from the door
spots[5] = { x = 0, y = 0, z = -100 }
p5.bag = { burger = 1 }
r = ask(5, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok, 'inside: the stash works from inside the room')
r = ask(5, 'wardrobe', 'place', 'motel1', 'save', 1, { name = 'In', outfit = newOutfit(2, -1) })
check(r.result.ok, 'inside: the wardrobe works from inside the room')
-- the doorbell
standAt(rooms)
spots[6] = nil
sent = {}
r = ask(6, 'placeRing', 'motel1')
check(r.result.ok and sent[#sent].name == 'frameos:doorbell' and sent[#sent].src == 5, 'doorbell: the person inside hears it')
r = ask(6, 'placeLetIn', 5)
check(r.result.ok == false, 'doorbell: somebody who is not inside cannot let people in')
r = ask(5, 'placeLetIn', 6)
check(r.result.ok and buckets[6] == buckets[5] and FrameOS.insidePlace(6) == 'motel1', 'doorbell: the owner lets them in, same bucket')
check(sent[#sent].name == 'frameos:enterShell' and sent[#sent].src == 6, '... and the guest is sent into the room')
r = ask(6, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok == false, 'doorbell: a guest cannot use the stash')
r = ask(6, 'placeRest')
check(r.result.ok == false, 'doorbell: a guest cannot rest in somebody else\'s room')
r = ask(5, 'placeRest')
check(r.result.ok, 'inside: the owner can rest at the bed')
r = ask(6, 'placeExit')
check(r.result.ok and r.result.door.x == rooms.x and buckets[6] == 0 and FrameOS.insidePlace(6) == nil, 'inside: leaving puts you back in the world at the door')
r = ask(6, 'placeLetIn', 6)
check(r.result.ok == false, 'doorbell: nobody can let themselves in')
r = ask(5, 'placeExit')
check(r.result.ok and buckets[5] == 0, 'inside: the owner leaves')
r = ask(6, 'placeRing', 'motel1')
check(r.result.ok == false and r.result.why == 'Nobody answers', 'doorbell: nobody inside, nobody answers')
-- a place with no shell model stays door only
Config.shells.motelroom.model = ''
r = ask(5, 'placeEnter', 'motel1')
check(r.result.ok == false and r.result.why == 'This place has no inside yet', 'inside: a shell with no model is off')
-- the creator
r = ask(5, 'creatorStart')
check(buckets[5] == 20005, 'creator: a bucket of its own')
r = ask(5, 'creatorEnd')
check(buckets[5] == 0, 'creator: back in the world afterwards')
-- walk-in places: a zone, real doors locked until the owner opens them
Config.walkins.motel1 = { zone = { points = { { x = rooms.x + 1.5, y = rooms.y - 5 }, { x = rooms.x + 8, y = rooms.y - 5 },
    { x = rooms.x + 8, y = rooms.y + 5 }, { x = rooms.x + 1.5, y = rooms.y + 5 } }, minZ = rooms.z - 3, maxZ = rooms.z + 6 },
    doors = { { model = 1, x = rooms.x, y = rooms.y, z = rooms.z } } }
check(Config.inZone(Config.walkins.motel1.zone, rooms.x + 4, rooms.y, rooms.z), 'zone: the middle is inside')
check(not Config.inZone(Config.walkins.motel1.zone, rooms.x + 9, rooms.y, rooms.z), 'zone: beside it is outside')
check(not Config.inZone(Config.walkins.motel1.zone, rooms.x + 4, rooms.y, rooms.z + 50), 'zone: above the ceiling is outside')
check(Config.walkinOf('motel1') and not Config.walkinOf('motel2'), 'a walk-in without a zone is off')
standAt(rooms)
spots[5] = { x = rooms.x, y = rooms.y, z = rooms.z }
r = ask(6, 'placeDoor', 'motel1')
check(r.result.ok == false, 'doors: somebody without a key cannot unlock')
r = ask(5, 'placeDoor', 'motel1')
check(r.result.ok and r.result.open == true and sent[#sent].name == 'frameos:doors' and sent[#sent].args[1].motel1, 'doors: the owner unlocks, everybody is told')
r = ask(5, 'placeDoor', 'motel1')
check(r.result.ok and r.result.open == false and not sent[#sent].args[1].motel1, 'doors: ... and locks again')
-- the door prompt: you must be at a real door (or the circle), and the prompt says which state it wants
Config.walkins.motel1.doors = { { model = 1, x = rooms.x + 3, y = rooms.y + 3, z = rooms.z } }
spots[5] = { x = rooms.x + 3.5, y = rooms.y + 3, z = rooms.z }
r = ask(5, 'placeDoor', 'motel1', true)
check(r.result.ok and r.result.open == true, 'door prompt: at the real door the owner unlocks (wanted state true)')
r = ask(5, 'placeDoor', 'motel1', true)
check(r.result.ok and r.result.open == true, 'door prompt: pressing twice does not flip it back')
r = ask(5, 'placeDoor', 'motel1', false)
check(r.result.ok and r.result.open == false, 'door prompt: wanted state false locks it')
spots[5] = { x = rooms.x + 30, y = rooms.y + 30, z = rooms.z }
r = ask(5, 'placeDoor', 'motel1', true)
check(r.result.ok == false, 'door prompt: far from every door and the circle is refused, even for the owner')
spots[5] = { x = rooms.x, y = rooms.y, z = rooms.z }
r = ask(6, 'doorStates')
check(r.result.ok and r.result.open.motel1 == nil, 'doors: a new player gets the states')
-- being inside the zone is being at the place, far from the door circle
spots[5] = { x = rooms.x + 4, y = rooms.y + 4, z = rooms.z }
p5.bag = { burger = 1 }
now = now + 10000
r = ask(5, 'storageMove', 'stash', 'motel1', 'in', 'burger', 1)
check(r.result.ok, 'walk-in: the stash works from inside the zone')
r = ask(5, 'placeRest', 'motel1')
check(r.result.ok, 'walk-in: the owner can rest inside the zone')
spots[5] = { x = rooms.x + 40, y = rooms.y, z = rooms.z }
r = ask(5, 'placeRest', 'motel1')
check(r.result.ok == false, 'walk-in: not outside the zone')
-- the doorbell reaches the owner inside, Y opens for a few seconds
spots[5] = { x = rooms.x + 3, y = rooms.y + 3, z = rooms.z }
standAt(rooms)
spots[6] = nil
sent = {}
now = now + 10000
r = ask(6, 'placeRing', 'motel1')
check(r.result.ok and sent[#sent].name == 'frameos:doorbell' and sent[#sent].src == 5, 'walk-in doorbell: the owner inside hears it')
now = now + 10000
spots[6] = { x = rooms.x + 4, y = rooms.y, z = rooms.z }    -- a door circle inside the zone still rings
r = ask(6, 'placeRing', 'motel1')
check(r.result.ok, 'walk-in doorbell: ringing works even when the door circle is inside the zone')
spots[6] = nil
r = ask(6, 'placeDoorOpen', 'motel1')
check(r.result.ok == false, 'walk-in doorbell: a stranger cannot open the door')
r = ask(5, 'placeDoorOpen', 'motel1')
check(r.result.ok and sent[#sent].name == 'frameos:doors' and sent[#sent].args[1].motel1, 'walk-in doorbell: the owner opens it for a moment')
for _, fn in ipairs(timers) do fn() end
check(not sent[#sent].args[1].motel1, 'walk-in doorbell: ... and it locks again by itself')
Config.walkins.motel1 = nil

TriggerClientEvent = oldTrigger
ask(5, 'placeLeave', 'motel1')
for _, far in ipairs({ 1, 2, 3, 4, 5, 7 }) do spots[far] = nil end

-- the store
check(FrameOS.store.path('playerdata', 'license:ab/c.d') == 'playerdata/license_ab_c_d.json', 'store makes ids file-safe')
local data, raw = FrameOS.store.read('playerdata', 'license:nobody')
check(data == nil and raw == nil, 'store: a missing file reads as nothing')
check(FrameOS.store.write('playerdata', 'license:zzz', { a = 1 }), 'store: write works')
data, raw = FrameOS.store.read('playerdata', 'license:zzz')
check(data and data.a == 1 and raw, 'store: what was written reads back')
files['playerdata/license_zzz.json'] = 'garbage'
data, raw = FrameOS.store.read('playerdata', 'license:zzz')
check(data == nil and raw == 'garbage', 'store: an unreadable file gives raw text and no data')
FrameOS.store.copy('playerdata', 'license:zzz', '20260101', 'x')
check(files['playerdata/backups/license_zzz-20260101.json'] == 'x', 'store: copies go to backups/')
saveWorks = false
check(FrameOS.store.write('playerdata', 'license:zzz', { a = 2 }) == false, 'store: a failed write says so')
saveWorks = true

-- buying
d.cash = 5
r = ask(2, 'buyItem', 'nosuchshop', 'burger')
check(r.result.ok == false, 'unknown shop is refused')

-- buying an amount (Shift + Enter in the shop)
do
    local d = FrameOS.getPlayer(2)
    local shopId, shop
    for id, sh in pairs(Config.shops) do
        if sh.type == 'items' and (sh.stock or 'normal') == 'normal' then shopId, shop = id, sh break end
    end
    spots[2] = { x = shop.x, y = shop.y, z = shop.z }
    d.cash = 1000
    d.bag = {}
    local water = Config.stock.normal and 'water'
    local price
    for _, entry in ipairs(Config.stock[shop.stock or 'normal']) do
        if entry == 'water' then price = Items.water.price elseif type(entry) == 'table' and entry.name == 'water' then price = entry.price end
    end
    r = ask(2, 'buyItem', shopId, 'water', nil, 5)
    check(r.result.ok and d.bag.water == 5 and d.cash == 1000 - 5 * price, 'shop: five at once costs five times the price')
    now = now + 1000
    r = ask(2, 'buyItem', shopId, 'water')
    check(r.result.ok and d.bag.water == 6, 'shop: no amount buys one')
    for _, bad in ipairs({ 0, 100, 2.5, -1 }) do
        now = now + 1000
        r = ask(2, 'buyItem', shopId, 'water', nil, bad)
        check(r.result.ok == false, 'shop: amount ' .. bad .. ' is refused')
    end
    now = now + 1000
    local cash = d.cash
    r = ask(2, 'buyItem', shopId, 'water', nil, 99)
    check(r.result.ok == false and d.cash == cash, 'shop: too heavy for the bag, nothing is charged')
    spots[2] = nil
end

say(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
