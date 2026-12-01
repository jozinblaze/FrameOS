-- modules/jobs/pimp.lua against a pretend game with a fake clock: names, a problem that cannot fail in a second,
-- the warnings, timers that stand still while you carry another girl, the street spots
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end

-- ---------------------------------------------------------------- the pretend game
local T = 0
local at, dead, health, inVeh, models, calls = {}, {}, {}, {}, {}, { flee = 0 }
local nextId = 1000
local threads = {}
local vmeta = {}
vmeta.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, vmeta) end
vmeta.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, vmeta) end
local PLAYER, CAR = 1, 500
at[PLAYER] = { x = 0, y = 0, z = 30 }; at[CAR] = { x = 0, y = 0, z = 30 }
local carSpeed, playerInCar = 0, true
local function put(e, p) at[e] = { x = p.x, y = p.y, z = p.z } end
local function park(p) put(CAR, p); put(PLAYER, p) end     -- the car and you move together

function GetGameTimer() return T end
function CreateThread(fn) threads[#threads + 1] = { co = coroutine.create(fn), wake = T } end
function Wait(ms) coroutine.yield(ms or 0) end
local function advance(ms)
    local stop = T + ms
    while T < stop do
        T = T + 50
        for _, th in ipairs(threads) do
            if coroutine.status(th.co) ~= 'dead' and th.wake <= T then
                local ok, wait = coroutine.resume(th.co)
                assert(ok, wait)
                th.wake = T + (wait or 0)
            end
        end
    end
end
local function advanceUntil(cond, ms) local stop = T + ms; while T < stop and not cond() do advance(50) end return cond() end

function joaat(s) return s end
function PlayerPedId() return PLAYER end
function GetEntityCoords(e) local p = at[e] or { x = 0, y = 0, z = 0 }; return vector3(p.x, p.y, p.z) end
function IsModelInCdimage() return true end
function RequestModel() end
function HasModelLoaded() return true end
function SetModelAsNoLongerNeeded() end
function CreatePed(_, model, x, y, z) nextId = nextId + 1; at[nextId] = { x = x, y = y, z = z }; models[nextId] = model; health[nextId] = 200; return nextId end
function DoesEntityExist(e) return at[e] ~= nil end
function IsEntityDead(e) return dead[e] == true end
function GetEntityHealth(e) return health[e] or 200 end
function GetSafeCoordForPed(x, y, z) return true, vector3(x, y, z) end
function AddBlipForEntity() return 1 end
function DoesBlipExist() return true end
function GetEntitySpeed() return carSpeed end
function IsPedInAnyVehicle() return playerInCar end
function GetVehiclePedIsIn() return playerInCar and CAR or 0 end
function GetPedInVehicleSeat(_, seat) return seat == -1 and PLAYER or 0 end
function IsVehicleSeatFree() return true end
function IsPedInVehicle(ped) return inVeh[ped] == true end
function TaskEnterVehicle(ped) inVeh[ped] = true; calls.enter = (calls.enter or 0) + 1 end
function TaskLeaveVehicle(ped) inVeh[ped] = false end
function TaskWarpPedIntoVehicle(ped) inVeh[ped] = true end
function TaskSmartFleePed() calls.flee = calls.flee + 1 end
for _, name in ipairs({ 'SetBlipColour', 'SetBlipSprite', 'SetBlipScale', 'SetPedCanBeDraggedOut', 'BeginTextCommandSetBlipName', 'AddTextComponentSubstringPlayerName', 'EndTextCommandSetBlipName',
    'RemoveBlip', 'SetBlipAlpha', 'SetEntityAsMissionEntity', 'SetBlockingOfNonTemporaryEvents', 'SetEntityMaxHealth', 'SetEntityHealth',
    'TaskWanderStandard', 'SetPedAsNoLongerNeeded', 'ClearPedTasks', 'TaskStartScenarioInPlace', 'TaskGoToCoordAnyMeans',
    'SetPedRelationshipGroupHash', 'GiveWeaponToPed', 'SetPedAccuracy', 'SetPedDropsWeaponsWhenDead', 'TaskCombatPed', 'SetEntityHeading' }) do
    _G[name] = function() end
end

Config = {}
dofile('data/jobs.lua')
local job = Jobs.pimp
job.problemChance, job.rivalChance = 100, 0
local messages, pays, notes, saved = {}, {}, {}, {}
local registered
FrameOS = {
    load = function(_, d) return d end, save = function(k, v) saved[k] = v end,
    testCommand = function() end, addExport = function() end, formatMoney = function(n) return '$' .. n end,
    message = function(sender, subject, text, ped) messages[#messages + 1] = { sender = sender, text = text, ped = ped, t = T } end,
    notify = function(t) notes[#notes + 1] = t end,
    jobRank = function() return { bonus = 1.0, girls = 2 } end,
    jobPay = function(_, amount, rep) pays[#pays + 1] = { amount = amount, rep = rep } end,
    registerJob = function(name, def) registered = def end,
}
dofile('modules/jobs/pimp.lua')

local function girlPeds() local list = {}; for id, m in pairs(models) do if m:find('hooker') then list[#list + 1] = id end end table.sort(list) return list end
local function lastPeds(prefix) local list = {}; for id, m in pairs(models) do if m:find(prefix) then list[#list + 1] = id end end table.sort(list) return list end
local function spoke(text) for _, m in ipairs(messages) do if m.text == text then return true end end return false end
local function spokeAny(list) for _, line in ipairs(list) do if spoke(line) then return true end end return false end
local function count(fn) local n = 0; for _, m in ipairs(messages) do if fn(m) then n = n + 1 end end return n end

-- ---------------------------------------------------------------- names
local seen = {}
local unique = true
for round = 1, 30 do
    registered.onStart()
    advance(20000)
    local names = {}
    for _, m in ipairs(messages) do names[m.sender] = true end
    registered.onStop()
    messages = {}
end
-- one start, look at the two girls
messages = {}
registered.onStart()
advance(20000)
local senders = {}
for _, m in ipairs(messages) do senders[m.sender] = true end
local n = 0; for _ in pairs(senders) do n = n + 1 end
check(n == 2, 'names: the two girls have two different names (' .. n .. ')')
check(#job.names >= 24, 'names: the pool is big enough for a long session')
local face = false
for _, m in ipairs(messages) do if m.ped then face = true end end
check(face, 'faces: a girl\'s text is sent with her ped (for the face)')

-- ---------------------------------------------------------------- a problem
-- fresh start so the peds left over from the names rounds are not counted
registered.onStop(); for id in pairs(models) do models[id] = nil; at[id] = nil end; messages = {}
registered.onStart(); advance(20000)
-- pick up the first girl
local g = girlPeds()
check(#g == 2, 'two girls are out')
local girl1 = g[1]
park(at[girl1])
carSpeed = 0
check(advanceUntil(function() return inVeh[girl1] and #lastPeds('business') + #lastPeds('hipster') + #lastPeds('eastsa') + #lastPeds('skater') + #lastPeds('afriamer') + #lastPeds('bevhills') + #lastPeds('salton') > 0 end, 30000), 'she gets in and a customer is found')
local customer
for id, m in pairs(models) do if m:find('^a_m') then customer = id end end
park(at[customer])
check(advanceUntil(function() return inVeh[girl1] == false end, 5000), 'at the customer she gets out and walks to him')
-- you drive far away while they work
park({ x = at[customer].x + 600, y = at[customer].y, z = at[customer].z })
local before = #pays
check(advanceUntil(function() return spokeAny(job.text.problemWarn) end, 120000), 'a warning text comes first')
local warnedAt = T
advance(3000)
check(not spokeAny(job.text.problem), 'the problem itself does not start before the warning time is over')
check(advanceUntil(function() return spokeAny(job.text.problem) end, 20000), 'then it starts')
advance(60000)
check(#pays == before, 'you are far away for a minute: nothing is lost, the customer waits (no fail within a second, or a minute)')
check(calls.flee == 0, 'he does not run while you are far away')
-- you arrive
park({ x = at[customer].x + 20, y = at[customer].y, z = at[customer].z })
advance(500)
check(calls.flee == 1, 'he runs once you are close')
-- he is not "escaped" in the first seconds even if you are far
park({ x = at[customer].x + 400, y = at[customer].y, z = at[customer].z })
advance(4000)
check(#pays == before, 'the first seconds of the chase never count as escaped')
advance(6000)
check(#pays == before + 1 and pays[#pays].rep == -job.repFail, 'later, far away, he has escaped and it counts')

-- ---------------------------------------------------------------- a win
registered.onStop(); messages = {}; pays = {}
for id in pairs(models) do models[id] = nil; at[id] = nil; inVeh[id] = nil end
registered.onStart()
advance(20000)
local gs = girlPeds()
local firstNew = gs[1]
park(at[firstNew]); carSpeed = 0
advanceUntil(function() return inVeh[firstNew] end, 30000)
local function findCust() for id, m in pairs(models) do if m:find('^a_m') then return id end end end
advanceUntil(findCust, 30000)
local customer2
for id, m in pairs(models) do if m:find('^a_m') then customer2 = id end end
park(at[customer2])
advanceUntil(function() return inVeh[firstNew] == false end, 5000)
advanceUntil(function() return spokeAny(job.text.problemWarn) end, 120000)
park({ x = at[customer2].x + 10, y = at[customer2].y, z = at[customer2].z })
advanceUntil(function() return spokeAny(job.text.problem) end, 30000)
advance(1000)
health[customer2] = 100
advance(1000)
check(#pays >= 1 and pays[#pays].rep >= 0 or (pays[#pays - 1] and pays[#pays - 1].rep == job.repProblem), 'hurting him wins it')

-- ---------------------------------------------------------------- the clock stands still while you carry another girl
registered.onStop(); messages = {}; pays = {}
job.problemChance = 0
for id in pairs(models) do models[id] = nil; at[id] = nil end
registered.onStart()
advance(20000)
local pair = girlPeds()
local A, B = pair[1], pair[2]
park(at[B]); carSpeed = 0
advanceUntil(function() return inVeh[B] end, 30000)
advanceUntil(function() for id, m in pairs(models) do if m:find('^a_m') then return true end end end, 30000)
local custB
for id, m in pairs(models) do if m:find('^a_m') then custB = id end end
park(at[custB])
advanceUntil(function() return inVeh[B] == false end, 5000)
-- B is working. now pick up A and keep her in the car for longer than B's whole working time
park(at[A]); carSpeed = 0
advanceUntil(function() return inVeh[A] end, 30000)
advanceUntil(function() for id, m in pairs(models) do if m:find('^a_m') and id ~= custB then return true end end end, 30000)
local custA
for id, m in pairs(models) do if m:find('^a_m') and id ~= custB then custA = id end end
-- drive around with A (the customer is far) for 200 seconds
park({ x = at[A].x + 50, y = at[A].y, z = at[A].z })
carSpeed = 20
local readyBefore = count(function(m) return job.text.ready and (function() for _, l in ipairs(job.text.ready) do if l == m.text then return true end end end)() end)
advance(200000)
local readyDuring = count(function(m) for _, l in ipairs(job.text.ready) do if l == m.text then return true end end return false end)
check(readyDuring == readyBefore, 'while A rides, B\'s work does not finish (her clock stands still)')
check(spokeAny(job.text.wait), 'B says she will wait')
-- drop A at her customer: now B's clock runs again
park(at[custA]); carSpeed = 0
advanceUntil(function() return inVeh[A] == false end, 5000)
check(advanceUntil(function() for _, m in ipairs(messages) do for _, l in ipairs(job.text.ready) do if l == m.text and m.t > T - 120000 then return true end end end return false end, 150000), 'then B finishes and calls for a pickup')

-- ---------------------------------------------------------------- street spots
registered.onStop(); messages = {}
for id in pairs(models) do models[id] = nil; at[id] = nil end
job.spots = { { x = 100, y = 100, z = 30, h = 90 }, { x = -150, y = 40, z = 30, h = 10 }, { x = 5000, y = 5000, z = 30, h = 0 } }
park({ x = 0, y = 0, z = 30 })
registered.onStart()
advance(20000)
local ok1 = true
for _, id in ipairs(girlPeds()) do
    local p = at[id]
    local onSpot = (p.x == 100 and p.y == 100) or (p.x == -150 and p.y == 40)
    ok1 = ok1 and onSpot
end
check(#girlPeds() == 2 and ok1, 'spots: girls wait at the street spots near you, not at random places')
local p1, p2 = at[girlPeds()[1]], at[girlPeds()[2]]
check(not (p1.x == p2.x and p1.y == p2.y), 'spots: two girls never share a spot')
registered.onStop()

-- spots that are close together are never both in use
registered.onStop(); messages = {}
for id in pairs(models) do models[id] = nil; at[id] = nil end
job.spots = { { x = 100, y = 100, z = 30 }, { x = 105, y = 100, z = 30 }, { x = -150, y = 40, z = 30 } }
park({ x = 0, y = 0, z = 30 })
registered.onStart()
advance(20000)
local q = girlPeds()
local gap = #(vector3(at[q[1]].x, at[q[1]].y, 0) - vector3(at[q[2]].x, at[q[2]].y, 0))
check(#q == 2 and gap >= job.spotGap, 'spots: two girls are never on spots closer than the gap (' .. math.floor(gap) .. ' m)')
registered.onStop()

-- two girls at the same car: only one gets in
messages = {}
for id in pairs(models) do models[id] = nil; at[id] = nil end
job.spots = {}
registered.onStart()
advance(20000)
local w = girlPeds()
put(w[2], at[w[1]])
park(at[w[1]]); carSpeed = 0
calls.enter = 0
advance(3000)
check(calls.enter == 1, 'one girl at a time gets in, the other waits (' .. calls.enter .. ' went for the seat)')
registered.onStop()

print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
