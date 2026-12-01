-- the item shop screen (modules/shop.lua): shop on the left, your bag on the right, the amount in the middle
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end
Config = {}
local function run(f) local fn, e = loadfile(f); if not fn then error(e) end; return fn() end
run('config.lua'); run('data/items.lua'); run('data/storage.lua'); run('data/shops.lua')
Config.shops = { corner = { type = 'items', stock = 'testlist', label = 'Corner Store', x = 10, y = 10, z = 30 } }
Config.stock.testlist = { 'water', 'sandwich', 'weapon_pistol' }
Items.weapon_pistol = Items.weapon_pistol or { label = 'Pistol', price = 500, weight = 1.5, weapon = 'WEAPON_PISTOL' }
Items.weapon_pistol.weapon = Items.weapon_pistol.weapon or 'WEAPON_PISTOL'

local pressed, held, texts, requests, threads = {}, {}, {}, {}, {}
local cash = 100
local function vec(x, y, z) return { x = x, y = y, z = z } end
vector3 = function(x, y, z) return setmetatable({ x = x, y = y, z = z }, { __sub = function(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end, __len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end }) end
function PlayerPedId() return 1 end
function GetEntityCoords() return vector3(10, 10, 30) end
function IsPedInAnyVehicle() return false end
function IsControlJustPressed(_, k) return pressed[k] == true end
function IsControlPressed(_, k) return held[k] == true end
function IsEntityDead() return false end
function FreezeEntityPosition() end
function DrawMarker() end
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
function Wait() coroutine.yield() end
function GetGameTimer() return 0 end
FrameOS = {
    loaded = true, data = { bag = {}, bagLimit = 20 },
    load = function(_, d) return d end, save = function() end, testCommand = function() end, addExport = function() end,
    help = function() end, notify = function() end, removeBlips = function() end, addBlip = function() end,
    drawText = function(t) texts[#texts + 1] = t end, getCash = function() return cash end,
    formatMoney = function(n) return '$' .. n end, canGive = function() return true end, applyItem = function() end,
    bagLimit = function() return FrameOS.data.bagLimit end,
    request = function(name, ...) requests[#requests + 1] = { name = name, ... }; return { ok = true } end,
}
-- the real key-repeat helper from menu.lua
local menuFn = loadfile('modules/menu.lua')
Wait = function() coroutine.yield() end
FrameOS.drawText = function(t) texts[#texts + 1] = t end
GetPedDrawableVariation = function() return 0 end
FrameOS.bagWeight = function() local t = 0; for n, c in pairs(FrameOS.data.bag) do t = t + (Items[n] and Items[n].weight or 0) * c end return t end
menuFn()
run('modules/shop.lua')

local function frames(n) for _ = 1, n do for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end end end
local function tap(key) pressed[key] = true; frames(1); pressed[key] = nil; frames(3) end
local function seen(pattern) for _, t in ipairs(texts) do if tostring(t):find(pattern, 1, true) then return true end end return false end

tap(38)       -- E at the shop
frames(3)
check(seen('For sale') and seen('You') and seen('Water Bottle'), 'the shop screen has the shop on the left and you on the right')
texts = {}; frames(2)
check(seen('<  1  >'), 'the amount starts at 1')
tap(175); tap(175); tap(175)
texts = {}; frames(2)
check(seen('<  4  >'), 'Right raises the amount')
check(seen('$8'), 'the price follows the amount (4 water at $2)')
tap(38 + 153 * 0) -- nothing
pressed[191] = true; frames(1); pressed[191] = nil; frames(3)
check(requests[#requests].name == 'buyItem' and requests[#requests][2] == 'water' and requests[#requests][4] == 4, 'Enter takes the chosen amount (4)')
for _ = 1, 50 do tap(175) end
texts = {}; frames(2)
check(seen('<  40  >'), 'the amount stops at what you can take (20 kg bag, 0.5 kg bottles: 40)')
-- the cap says why
local cap
for _, t in ipairs(texts) do local n = tostring(t):match('up to (%d+)'); if n then cap = tonumber(n) end end
check(cap and cap <= 99, 'underneath it says how many you can take (' .. tostring(cap) .. ')')
check(cap == 40, 'the bag is what limits it here: 40')
-- cash is the limit
cash = 10
texts = {}; frames(3)
cap = nil
for _, t in ipairs(texts) do local n = tostring(t):match('pay for up to (%d+)'); if n then cap = tonumber(n) end end
check(cap == 5, 'with $10 and water at $2 the limit is 5, and it says you can pay for it')
cash = 100
-- the bag is the limit
FrameOS.data.bag = { burger = 38 }          -- 19 kg of 20 in the bag (burger weight in data/items.lua)
local burger = Items.burger and Items.burger.weight or 0.5
FrameOS.data.bagLimit = 20
FrameOS.data.bag = { burger = math.floor((20 - 2) / burger) }
texts = {}; frames(3)
cap = nil
for _, t in ipairs(texts) do local n = tostring(t):match('bag takes up to (%d+)'); if n then cap = tonumber(n) end end
check(cap ~= nil and cap <= 5, 'a nearly full bag lowers the limit and says it is the bag (' .. tostring(cap) .. ')')
-- changing the item resets the amount
tap(173)
texts = {}; frames(2)
check(seen('<  1  >'), 'another item starts at 1 again')
-- weapons are one at a time
tap(173)
texts = {}; frames(2)
check(seen('Weapons are one at a time') and seen('<  1  >'), 'a weapon is one at a time')
tap(175)
texts = {}; frames(2)
check(seen('<  1  >'), '... Right does not raise it')
-- leaving
tap(177); frames(3)
texts = {}; frames(3)
check(not seen('For sale'), 'Backspace leaves the shop')
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
