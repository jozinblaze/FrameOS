-- walkins.lua on the client: real doors start locked, the server opens them, the circles ask for the stash
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end
Config = { testCommands = true, places = { aunt = { name = 'Aunt', x = 0, y = 0, z = 30 } } }
dofile('data/walkins.lua')
Config.walkins.aunt = {
    zone = { points = { { x = -5, y = -5 }, { x = 5, y = -5 }, { x = 5, y = 5 }, { x = -5, y = 5 } }, minZ = 28, maxZ = 36 },
    stash = { x = 1, y = 1, z = 30 }, rest = { x = 2, y = 2, z = 30 },
    doors = { { model = 77, x = 0, y = -5, z = 30 }, { model = 78, x = 1, y = -5, z = 30 } },
}
local events, threads, requests, states, added = {}, {}, {}, {}, {}
local coords, pressed, opened = vector3 and nil, {}, {}
vector3 = function(x, y, z) return setmetatable({ x = x, y = y, z = z }, { __sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, getmetatable(a)) end, __len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end }) end
coords = vector3(3, 3, 30)
FrameOS = { loaded = true, data = { placeInfo = { aunt = { state = 'mine' } } }, uiHidden = false,
    load = function(_, d) return d end, save = function() end, testCommand = function() end, addExport = function() end,
    help = function() end, onFoot = function() return true end, notify = function() end,
    request = function(name, ...) requests[#requests + 1] = { name = name, ... }; if name == 'doorStates' then return { ok = true, open = {} } end return { ok = true } end,
    openStorage = function(kind, id) opened[#opened + 1] = kind .. id end }
function RegisterNetEvent(name, fn) events[name] = fn end
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
function Wait() coroutine.yield() end
function joaat(s) return s end
function AddDoorToSystem(hash, model) added[hash] = model end
function DoorSystemSetDoorState(hash, state) states[hash] = state end
function PlayerPedId() return 1 end
function GetEntityCoords() return coords end
function GetGameTimer() return 0 end
function DrawMarker() end
function IsControlJustPressed(_, k) return pressed[k] end
dofile('modules/walkins.lua')
local function frames(n) for _ = 1, n do for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end end end
frames(3)
check(added.frameos_aunt_1 == 77 and added.frameos_aunt_2 == 78, 'both real doors are registered')
check(states.frameos_aunt_1 == 1 and states.frameos_aunt_2 == 1, 'they start locked')
events['frameos:doors']({ aunt = true })
check(states.frameos_aunt_1 == 0 and states.frameos_aunt_2 == 0 and FrameOS.doorsOpen.aunt, 'the server opens them')
events['frameos:doors']({})
check(states.frameos_aunt_1 == 1, 'and locks them again')
coords = vector3(1, 1, 30)
pressed[47] = true
frames(3)
check(#opened > 0 and opened[1] == 'stashaunt', 'inside the zone at the stash circle, G opens the stash')
pressed[47] = nil
coords = vector3(1, 1, 30)
FrameOS.data.placeInfo.aunt = { state = 'taken' }
opened = {}; pressed[47] = true; frames(3)
check(#opened == 0, 'no key, no circles')
-- the door prompt: E at a real door asks the server to lock or unlock it, nothing happens away from it
FrameOS.data.placeInfo.aunt = { state = 'mine' }
requests = {}
coords = vector3(0, -5.5, 30)
pressed[38] = true
frames(3)
local asked
for _, r in ipairs(requests) do if r.name == 'placeDoor' then asked = r end end
check(asked and asked[1] == 'aunt' and asked[2] == true, 'door prompt: E at the door asks to unlock it (wanted state true)')
requests = {}
coords = vector3(0, -9, 30)
frames(3)
asked = nil
for _, r in ipairs(requests) do if r.name == 'placeDoor' then asked = r end end
check(asked == nil, 'door prompt: nothing when you are away from the door')
requests = {}
FrameOS.data.placeInfo.aunt = { state = 'taken' }
coords = vector3(0, -5.5, 30)
frames(3)
asked = nil
for _, r in ipairs(requests) do if r.name == 'placeDoor' then asked = r end end
check(asked == nil, 'door prompt: nothing for somebody without a key')
pressed[38] = nil
-- the place's door point right at the door (Floyd's apartment): the owner still gets the door prompt there
Config.places.aunt.x, Config.places.aunt.y, Config.places.aunt.z = 0, -5, 30
FrameOS.data.placeInfo.aunt = { state = 'mine' }
requests = {}
coords = vector3(0, -5, 30)
pressed[38] = true
frames(3)
asked = nil
for _, r in ipairs(requests) do if r.name == 'placeDoor' then asked = r end end
check(asked and asked[1] == 'aunt', 'door prompt: still there when the place point sits on the door')
pressed[38] = nil
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
