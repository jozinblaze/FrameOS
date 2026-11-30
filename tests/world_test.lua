-- server/world.lua: one clock and one weather for everybody
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end
Config = { hour = 18, minute = 30, weather = 'EXTRASUNNY', saveClock = true, msPerGameMinute = 2000, weatherCycle = true,
    weatherEvery = 600000, weatherPool = { 'RAIN' }, testCommands = true }
local now, threads, sent, asks, files, admin = 0, {}, {}, {}, {}, { [1] = true }
function GetGameTimer() return now end
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
function Wait() coroutine.yield() end
function TriggerClientEvent(name, target, payload) sent[#sent + 1] = { name = name, target = target, payload = payload } end
FrameOS = { store = { read = function(_, n) return files[n] end, write = function(_, n, d) files[n] = d; return true end },
    onAsk = function(name, fn) asks[name] = fn end, log = function() end, isAdmin = function(s) return admin[s] == true end }
local fn = assert(loadfile('server/world.lua')); fn()
local function run(ms) for _ = 1, ms // 1000 do now = now + 1000; for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end end end
local r = asks.worldState()
check(r.ok and r.world.hour == 18 and r.world.minute == 30, 'a joining player gets the start time')
run(61000)
r = asks.worldState()
check(r.world.hour == 19 and r.world.minute == 0, 'the clock runs on the server (60 s is 30 game minutes)')
check(#sent >= 10 and sent[#sent].name == 'frameos:world' and sent[#sent].target == -1, 'everybody is told every few seconds')
check(asks.worldSet(2, 'time', 5, 0).ok == false, 'a player who is not an admin cannot change it')
r = asks.worldSet(1, 'time', 5, 15)
check(r.ok and asks.worldState().world.hour == 5 and asks.worldState().world.minute == 15, 'an admin sets the time for everybody')
check(sent[#sent].payload.hour == 5, '... and everybody is told at once')
check(asks.worldSet(1, 'time', 25, 0).ok == false, 'a bad hour is refused')
asks.worldSet(1, 'weather', 'clouds')
check(asks.worldState().world.weather == 'CLOUDS', 'an admin sets the weather, in capitals')
check(asks.worldSet(1, 'weather', 'x; drop').ok == false, 'a strange weather name is refused')
asks.worldSet(1, 'speed', 0)
local before = asks.worldState().world.minute
run(10000)
check(asks.worldState().world.minute == before, 'speed 0 freezes the clock')
asks.worldSet(1, 'speed', 2000)
run(600000)
check(asks.worldState().world.weather == 'RAIN', 'the weather cycles on the server')
check(files.clock and files.clock.weather == 'RAIN', 'the clock is saved (world/clock.json)')
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
