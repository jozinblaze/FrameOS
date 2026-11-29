-- loads modules/needs.lua with a pretend game and checks the regen and damage rules.
-- from the frameos folder:   lua tests/client_test.lua
local say = print
local fails = 0
local function check(c, m) if c then say('ok   ' .. m) else say('FAIL ' .. m); fails = fails + 1 end end

Config = {}
local function run(f) local fn, e = loadfile(f); if not fn then error(e) end; return fn() end
run('config.lua'); run('data/items.lua'); run('data/useanims.lua')
Config.testCommands = true

local multiplier, health, notes, commands = nil, 150, {}, {}
local threads = {}
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end
local waits = 0
function Wait() waits = waits + 1; coroutine.yield() end
function PlayerId() return 1 end
function PlayerPedId() return 1 end
function IsEntityDead() return false end
inCar = false
function IsPedInAnyVehicle() return inCar end
function SetPlayerHealthRechargeMultiplier(_, m) multiplier = m end
function GetEntityHealth() return health end
function SetEntityHealth(_, h) health = h end
FrameOS = { data = { needs = { hunger = 100, thirst = 100 }, bag = {} } }
function FrameOS.notify(t) notes[#notes + 1] = t end
function FrameOS.drawText() end
function FrameOS.corner() end
for _, n in ipairs({ 'SetTextFont','SetTextScale','SetTextColour','SetTextOutline','SetTextRightJustify','SetTextWrap','BeginTextCommandDisplayText','AddTextComponentSubstringPlayerName','EndTextCommandDisplayText' }) do _G[n] = function() end end
function FrameOS.command(n, h, f) commands[n] = f end
FrameOS.testCommand = FrameOS.command
function FrameOS.addExport() end
function FrameOS.request() end
local made, attached, anims, deleted = {}, {}, {}, {}
function FrameOS.loadModel() return true end
function joaat(s) return s end
function GetEntityCoords() return { x = 0, y = 0, z = 0 } end
function CreateObject(model) made[#made + 1] = model; return 500 + #made end
function SetModelAsNoLongerNeeded() end
function GetPedBoneIndex(_, b) return b end
function AttachEntityToEntity(e, _, bone) attached[#attached + 1] = { e = e, bone = bone } end
function DoesEntityExist() return true end
function DeleteEntity(e) deleted[#deleted + 1] = e end
function RequestAnimDict() end
function HasAnimDictLoaded() return true end
function TaskPlayAnim(_, dict, anim, _, _, _, flag) anims[#anims + 1] = { dict = dict, anim = anim, flag = flag } end
function StopAnimTask() end
function RemoveAnimDict() end
function ClearPedTasks() end
run('modules/needs.lua')

local function step(n)   -- runs every thread n times (each Wait is one pass)
    for _ = 1, n do
        for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end
    end
end
local function setNeeds(h, t) FrameOS.data.needs = { hunger = h, thirst = t } end

step(2); check(multiplier == Config.needs.regenFed, 'fed: normal regen')
setNeeds(40, 90); step(1); check(multiplier == Config.needs.regenSlow, 'getting low: slower regen')
setNeeds(90, 20); step(1); check(multiplier == 0.0, 'very low (either one): no regen')
check(health == 150, 'no damage while above 0')
setNeeds(0, 80); health = 150
step(1 + 3 * math.ceil(Config.needs.damageEvery / 2000)); check(health < 150, 'empty: you lose health')
health = Config.needs.floor; step(10); check(health == Config.needs.floor, 'empty: never below the floor (cannot kill)')
setNeeds(100, 100); step(1); check(multiplier == Config.needs.regenFed, 'eating brings regen back')

local n = #notes
setNeeds(20, 100); step(1); check(notes[#notes] == 'You are getting hungry', 'warns once when low')
local count = #notes; step(2); check(#notes == count, '... and not again every check')
setNeeds(0, 100); step(1); check(notes[#notes] == 'You are starving', 'warns when empty')
commands.needs(); check(notes[#notes]:find('Hunger 0%%'), '/needs prints the numbers')

-- eating and drinking: the prop in your hand, also inside a vehicle
inCar = true
FrameOS.playUseAnimation({ food = 40 }, 'burger'); step(3)
check(#anims == 1 and anims[1].flag == 49, 'eating in a car: the upper body animation plays')
check(made[1] == 'prop_cs_burger_01' and #attached == 1, '... with the burger in your hand')
step(Config.needs.useTime // 10 + 5)
check(#deleted == 1, '... and the prop is put away afterwards')
inCar = false
FrameOS.playUseAnimation({ drink = 25 }, 'ecola'); step(3)
check(made[2] == 'prop_ecola_can' and anims[2].dict == 'mp_player_intdrink', 'an item with its own entry uses it')
step(Config.needs.useTime // 10 + 5)
FrameOS.playUseAnimation({ drink = 25 }, 'unknown_drink'); step(3)
check(made[3] == 'prop_ld_flow_bottle', 'an item with no entry uses the default for its kind')

say(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
