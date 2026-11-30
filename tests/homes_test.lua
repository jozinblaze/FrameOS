-- modules/homeanims.lua: wardrobe try-on, stash looking in, rest = sit, save, stand up, the door feedback
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end
Config = {}
dofile('data/homeanims.lua')
Config.clothesAnims = { top = { 'clothingshirt', 'try_shirt_positive_a' }, legs = { 'clothingtrousers', 'try_trousers_positive_a' } }
Config.homeWardrobe = { 'top', 'legs' }
local log, threads, playing, inCar = {}, {}, {}, false
FrameOS = { data = { character = { sex = 'm' } }, rest = function() log[#log + 1] = 'rest' end }
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
function Wait() coroutine.yield() end
function PlayerPedId() return 1 end
function IsPedInAnyVehicle() return inCar end
function RequestAnimDict() end
function HasAnimDictLoaded() return true end
function TaskPlayAnim(_, d, a) playing[d .. '/' .. a] = true; log[#log + 1] = 'play ' .. d end
function IsEntityPlayingAnim(_, d, a) return playing[d .. '/' .. a] == true end
function TaskStartScenarioInPlace(_, name) log[#log + 1] = 'scenario ' .. name end
function IsPedUsingScenario() return false end
function ClearPedTasks() playing = {}; log[#log + 1] = 'clear' end
function StopAnimTask() log[#log + 1] = 'stopanim' end
function PlaySoundFrontend(_, n) log[#log + 1] = 'sound ' .. n end
dofile('modules/homeanims.lua')
local function run(n) for _ = 1, n do for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end end end

FrameOS.homeAnim('wardrobe'); run(4)
check(log[1] and (log[1] == 'play clothingshirt' or log[1] == 'play clothingtrousers'), 'wardrobe: a try-on from the list plays')
log = {}
FrameOS.homeAnim('stash'); run(4)
check(log[1] == 'play amb@prop_human_bum_bin@idle_b', 'stash: the first animation that plays is used')
log = {}
FrameOS.homeAnimStop()
check(log[1] == 'clear', 'stopping clears the ped')
log = {}
inCar = true
FrameOS.homeAnim('stash'); run(4)
check(#log == 0, 'nothing plays in a vehicle')
inCar = false

-- rest: sit (the scenario does not run here, so the second sit entry plays), rest, stand up
log, threads = {}, {}
CreateThread(function() FrameOS.homeRest() end)
run(30)
local order = table.concat(log, ',')
check(order:find('scenario WORLD_HUMAN_PICNIC') and order:find('play amb@world_human_picnic@male@base') and order:find('rest') and order:find('clear'), 'rest: sits, rests and stands up')
check(order:find('play amb@world_human_picnic') < order:find('rest') and order:match('.*()clear') > order:find('rest'), 'rest: in that order (the last clear is the standing up)')
log, threads = {}, {}
inCar = true
CreateThread(function() FrameOS.homeRest() end)
run(30)
check(table.concat(log, ','):find('rest') and not table.concat(log, ','):find('picnic'), 'rest in a vehicle: just rests, no sitting')
inCar = false
log, threads = {}, {}
FrameOS.doorFeedback(); run(6)
check(table.concat(log, ','):find('sound Remote_Control_Close') and table.concat(log, ','):find('play anim@heists@keycard@'), 'door: the animation and the sound play')
Config.doorAnim, Config.doorSound = false, false
log = {}
FrameOS.doorFeedback(); run(3)
check(#log == 0, 'door: both can be switched off')
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
