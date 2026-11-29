-- pvp: modules/basics.lua turns friendly fire on (and off with Config.pvp = false)
local fails = 0
local function say(m) print(m) end
local function check(c, m) if c then say('ok   ' .. m) else say('FAIL ' .. m); fails = fails + 1 end end
local threads, friendly, canAttack = {}, nil, nil
Config = {}
FrameOS = { testCommand = function() end, onSpawn = function(fn) FrameOS.spawn = fn end, notify = function() end }
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
function Wait() coroutine.yield() end
function PlayerPedId() return 1 end
function PlayerId() return 1 end
function NetworkSetFriendlyFireOption(on) friendly = on end
function SetCanAttackFriendly(_, on) canAttack = on end
function SetEntityHealth() end
function GetEntityMaxHealth() return 200 end
function SetPedArmour() end
function SetPlayerInvincible() end
function joaat() return 0 end
Config.loadout = {}
local f = assert(loadfile('modules/basics.lua')); f()
for _, t in ipairs(threads) do coroutine.resume(t) end
check(friendly == true and canAttack == true, 'players can hurt each other by default')
Config.pvp = false
friendly, canAttack = nil, nil
FrameOS.spawn()
check(friendly == false and canAttack == false, 'Config.pvp = false makes everybody friendly')
Config.pvp = true
FrameOS.spawn()
check(friendly == true, 'spawning sets it again')
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
