-- garages on the client: the blips, parking an owned car, the menu on foot, taking a car out, accepting a gift
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end
local V; V = function(x, y, z) return setmetatable({ x = x, y = y, z = z }, { __sub = function(a, b) return V(a.x - b.x, a.y - b.y, a.z - b.z) end, __len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end }) end
vector3 = V
Config = { places = { aunt = { name = 'Aunt' } } }
dofile('data/garages.lua')
local pill = Config.garages.pillboxgarage
local threads, requests, blips, spawned, menus, events, deleted = {}, {}, {}, {}, {}, {}, {}
local coords, inCar, pressed = V(pill.x, pill.y, pill.z), false, {}
FrameOS = { loaded = true, uiHidden = false, data = { owned = { { id = 5, model = 'panto', name = 'Panto', plate = 'AAA111' } }, placeInfo = {} },
    menu = { run = function(def) menus[#menus + 1] = def; local page = def.pages.main; page.build(); local rows = page.build(); if rows[1] and rows[1].enter then rows[1].enter() end end },
    load = function(_, d) return d end, save = function() end, testCommand = function() end, addExport = function() end,
    help = function() end, notify = function() end, forgetVehicle = function() end,
    addBlip = function(x, y, z, sprite) blips[#blips + 1] = sprite end,
    request = function(name, ...)
        requests[#requests + 1] = { name = name, ... }
        if name == 'garageList' then return { ok = true, label = 'Pillbox', kind = 'public', fee = 0, used = 1, limit = 10, cars = { { id = 5, name = 'Panto', plate = 'AAA111', model = 'panto' } } } end
        if name == 'garageTake' then return { ok = true, car = { id = 5, model = 'panto', plate = 'AAA111' } } end
        if name == 'garageStore' then return { ok = true, name = 'Panto' } end
        return { ok = true, name = 'Panto', plate = 'AAA111' }
    end,
    spawnVehicle = function(model, spot, car, keep) spawned[#spawned + 1] = { model, spot, keep } end }
function RegisterNetEvent(name, fn) events[name] = fn end
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
function Wait() coroutine.yield() end
function PlayerPedId() return 1 end
function GetEntityCoords() return coords end
function GetGameTimer() return 0 end
function IsPedInAnyVehicle() return inCar end
function GetVehiclePedIsIn() return 77 end
function GetPedInVehicleSeat() return 1 end
function GetVehicleNumberPlateText() return ' AAA111 ' end
function GetVehicleClass() return 0 end
function DrawMarker() end
function IsControlJustPressed(_, k) return pressed[k] end
function IsAnyVehicleNearPoint() return false end
function FreezeEntityPosition() end
function TaskLeaveVehicle() inCar = false end
function SetEntityAsMissionEntity() end
function DeleteVehicle(v) deleted[#deleted + 1] = v end
dofile('modules/garages.lua')
local function frames(n) for _ = 1, n do for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end end end
local count = 0
for _, g in pairs(Config.garages) do if g.blip then count = count + 1 end end
check(#blips == count and count > 20, 'the public garages get map icons')
frames(4)
-- on foot at the circle: E opens the menu, the first car comes out at a free spot and the others stay
pressed[38] = true
frames(30)
pressed[38] = nil
check(requests[1] and requests[1].name == 'garageList', 'on foot E asks what is parked here')
frames(20)
local took = false
for _, r in ipairs(requests) do if r.name == 'garageTake' then took = true end end
check(took and spawned[1] and spawned[1][1] == 'panto' and spawned[1][3] == true, 'taking a car out spawns it and keeps the other cars')
-- in the owned car: E parks it
requests, inCar = {}, true
pressed[38] = true
frames(10)
pressed[38] = nil
frames(40)
check(requests[1] and requests[1].name == 'garageStore' and requests[1][2] == 5 and deleted[1] == 77, 'driving in and pressing E parks the owned car and removes it')
-- a gift
events['frameos:carOffer']('Sam', 'Panto', 'AAA111')
requests = {}
pressed[246] = true
frames(5)
pressed[246] = nil
check(requests[1] and requests[1].name == 'carTransferAccept', 'Y accepts a car somebody gives you')
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
