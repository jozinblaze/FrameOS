-- runs the real clothing store, barber and wardrobe menus (modules/clothes.lua) against a pretend game,
-- pressing keys one frame at a time. from the frameos folder:   lua tests/clothes_test.lua
local say = print
local fails = 0
local function check(c, m) if c then say('ok   ' .. m) else say('FAIL ' .. m); fails = fails + 1 end end

Config = {}
local function run(f) local fn, e = loadfile(f); if not fn then error(e) end; return fn() end
run('config.lua'); run('data/character.lua'); run('data/clothes.lua'); run('data/places.lua'); run('data/shellcatalog.lua'); run('data/shells.lua'); run('data/walkins.lua')
Config.testCommands = true

-- ---------------------------------------------------------- the pretend game
local calls, notes, sent = {}, {}, nil
local model = 1
local justPressed, heldDown = {}, {}
local function rec(name) return function(...) calls[#calls + 1] = { name = name, ... } end end
local function vec(x, y, z) return { x = x, y = y, z = z } end
for _, n in ipairs({ 'SetPedHeadBlendData', 'SetPedFaceFeature', 'SetPedHeadOverlay', 'SetPedHeadOverlayColor',
    'SetPedComponentVariation', 'SetPedPropIndex', 'ClearPedProp', 'SetPedHairColor', 'SetPedEyeColor',
    'SetPedDefaultComponentVariation', 'FreezeEntityPosition', 'SetEntityInvincible', 'SetEntityHeading',
    'SetCamCoord', 'PointCamAtCoord', 'SetCamFov', 'SetCamActive', 'RenderScriptCams', 'DestroyCam',
    'DoScreenFadeIn', 'AddTextEntry', 'DisplayOnscreenKeyboard', 'DisableAllControlActions' }) do _G[n] = rec(n) end
local at = { x = 0, y = 0, z = 0 }
function PlayerPedId() return 100 end
function GetEntityCoords() return vector3(at.x, at.y, at.z) end
function DrawMarker() end
function SetBlipColour() end
local animsPlayed = {}
function HasAnimDictLoaded() return true end
function RequestAnimDict() end
function IsEntityPlayingAnim() return false end
function TaskPlayAnim(_, dict, name) animsPlayed[#animsPlayed + 1] = dict .. '/' .. name end
function IsPedUsingScenario() return false end
function TaskStartScenarioInPlace(_, name) animsPlayed[#animsPlayed + 1] = 'scenario/' .. name end
function ClearPedTasks() animsPlayed.cleared = true end
function GetPedDrawableVariationX() end
function GetEntityModel() return model end
function GetEntityHeading() return 0.0 end
function GetFrameTime() return 0.016 end
function GetGameTimer() return 0 end
function IsScreenFadedOut() return true end
function IsScreenFadingOut() return false end
function GetOffsetFromEntityInWorldCoords(_, x, y, z) return vec(x, y, z) end
function CreateCam() return 7 end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, { __sub = function(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end, __len = function(a) return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end }) end
function joaat(s) return s end
local zeroFor = 0
function GetNumberOfPedDrawableVariations() if zeroFor > 0 then zeroFor = zeroFor - 1; return 0 end return 80 end
function GetNumberOfPedTextureVariations() return 4 end
function GetNumberOfPedPropDrawableVariations() return 20 end
function GetNumberOfPedPropTextureVariations() return 4 end
function GetPedDrawableVariation(_, id) return id end
function GetPedTextureVariation() return 0 end
function GetPedPropIndex() return -1 end
function GetPedPropTextureIndex() return 0 end
function IsControlJustPressed(_, c) return justPressed[c] == true end
function IsControlPressed(_, c) return heldDown[c] == true end
local keyboard = {}
function UpdateOnscreenKeyboard() return 1 end
function GetOnscreenKeyboardResult() return table.remove(keyboard, 1) end
local threads = {}
function Wait() coroutine.yield() end
function CreateThread(fn) threads[#threads + 1] = coroutine.create(fn) end

FrameOS = { data = {}, loaded = true, uiHidden = false }
function FrameOS.notify(t) notes[#notes + 1] = t end
function FrameOS.drawText() end
function FrameOS.addBlip() return 1 end
function FrameOS.help() end
local requests = {}
local shellSpec = { model = 'shell_test', origin = { x = 0.0, y = 0.0, z = -100.0 }, enter = { x = 1, y = 2, z = 1, h = 90.0 },
    exit = { x = 3, y = 4, z = 1, h = 0.0 }, stash = { x = 5, y = 6, z = 1, h = 0.0 }, wardrobe = { x = 7, y = 8, z = 1, h = 0.0 } }
function FrameOS.request(name, ...)
    requests[#requests + 1] = { name = name, ... }
    if name == 'placeEnter' then return { ok = true, shell = shellSpec } end
    if name == 'placeExit' then return { ok = true, door = { x = 10.0, y = 20.0, z = 30.0, h = 5.0 } } end
    return { ok = true }
end
function FrameOS.loadModel() return true end
function FrameOS.addExport() end
function FrameOS.onFoot() return true end
function FrameOS.load(_, default) return default end
function FrameOS.save() end
local objects, teleports = {}, {}
netEvents = {}
function RegisterNetEvent(name, fn) if fn then netEvents[name] = fn end end
function CreateObjectNoOffset(m) objects[#objects + 1] = m; return 55 end
function DeleteObject() objects.deleted = true end
function SetModelAsNoLongerNeeded() end
function RequestCollisionAtCoord() end
function HasCollisionLoadedAroundEntity() return true end
function SetEntityCoords(_, x, y, z) teleports[#teleports + 1] = { x, y, z } end
function DoScreenFadeOut() end
function GetEntityCoords_() end
function FrameOS.onSpawn() end
function FrameOS.command() end
function FrameOS.testCommand() end
function FrameOS.setModel(m) model = m; return true end
run('modules/menu.lua'); run('modules/character.lua')
FrameOS.data = { character = {
    name = { first = 'Jason', last = 'Blazze' }, sex = 'm',
    look = { mother = 21, father = 0, shapeMix = 0.5, skinMix = 0.5, features = {}, overlays = {}, hair = { style = 1, color = 2, highlight = 3 }, eyes = 0 },
    outfit = { parts = { { id = 11, drawable = 11, texture = 0 } }, props = {} } }, wardrobe = {} }
FrameOS.loaded = true
Config.shells.motelroom.model = ''
run('modules/clothes.lua'); run('modules/shells.lua'); run('modules/places.lua')

local function frames(n) for _ = 1, n do for _, co in ipairs(threads) do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end end end
local function tap(control) justPressed[control] = true; frames(1); justPressed[control] = nil; frames(4) end
local UP, DOWN, LEFT, RIGHT, ENTER, BACK, E = 172, 173, 174, 175, 191, 177, 38
local function last(name) for i = #calls, 1, -1 do if calls[i].name == name then return calls[i] end end end

-- far from everything: nothing opens, even with E pressed
at = { x = 0, y = 0, z = 0 }
frames(3); tap(E)
check(FrameOS.uiHidden == false and #requests == 0, 'far from every place, E does nothing')

-- at a clothing store
local store = Config.clothingStores[1]
at = { x = store.x, y = store.y, z = store.z }
frames(300); tap(E)
check(FrameOS.uiHidden == true, 'E at a clothing store opens the menu')
tap(RIGHT)   -- first row (Hat): None -> 0
check(animsPlayed[1] == 'clothingspecs/try_glasses_positive_a', 'changing the hat plays the glasses and hat animation')
check(last('SetPedPropIndex') ~= nil, 'changing a clothing row shows it on the ped')
heldDown[21] = true; tap(DOWN); heldDown[21] = nil
tap(UP); tap(UP)   -- wraps to Buy
tap(ENTER)
check(requests[#requests].name == 'buyClothes' and requests[#requests][1] == 1, 'Buy asks the server for this store')
local sentOutfit = requests[#requests][2]
check(sentOutfit and sentOutfit.props and sentOutfit.props[1] and sentOutfit.props[1].id == 0 and sentOutfit.props[1].drawable == 0, 'the changed hat is in what is sent')
frames(10)
check(FrameOS.uiHidden == false, 'the screen comes back after buying')

-- leave a store without buying
at = { x = store.x, y = store.y, z = store.z }
frames(5); tap(E); local count = #requests
tap(BACK)
frames(10)
check(#requests == count and FrameOS.uiHidden == false, 'Backspace leaves without buying')

-- at a barber
local barber = Config.barbers[1]
at = { x = barber.x, y = barber.y, z = barber.z }
frames(5); tap(E)
check(FrameOS.uiHidden == true, 'E at a barber opens the menu')
local sawIdle = false
for _, a in ipairs(animsPlayed) do if a == 'scenario/WORLD_HUMAN_STAND_IMPATIENT' then sawIdle = true end end
check(sawIdle, 'the barber plays the standing impatient idle')
tap(RIGHT)   -- hair style
tap(UP); tap(ENTER)   -- Pay
check(requests[#requests].name == 'buyBarber' and requests[#requests][2].hair.style == 2, 'Pay sends the new hair style')
frames(10)

check(animsPlayed.cleared == true, 'the animation is cleared when the menu closes')
local beforeBarber = #animsPlayed

-- at a wardrobe, save into slot 1
local w = Config.wardrobes[1]
at = { x = w.x, y = w.y, z = w.z }
frames(5); tap(E)
check(FrameOS.uiHidden == true, 'E at a wardrobe opens the menu')
tap(ENTER)           -- slot 1
keyboard = { 'Casual' }
tap(ENTER)           -- save what I am wearing
local r = requests[#requests]
check(r.name == 'wardrobe' and r[1] == 'spot' and r[2] == 1 and r[3] == 'save' and r[4] == 1 and r[5].name == 'Casual', 'saving sends the slot and the name')
tap(BACK); tap(BACK)
frames(10)
check(FrameOS.uiHidden == false, 'the wardrobe closes')

-- a place you do not own: E opens the menu with the price, Enter on the first row rents it
local door = Config.places.motel1
at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(60)
check(FrameOS.uiHidden == true, 'E at a place opens its menu')
tap(ENTER)
check(requests[#requests].name ~= 'placeBuy', 'the first row only opens the confirm page, nothing is paid yet')
tap(BACK); tap(ENTER)   -- back out, open it again
tap(ENTER)              -- Confirm
check(requests[#requests].name == 'placeBuy' and requests[#requests][1] == 'motel1', 'confirming rents it')
frames(10)
check(FrameOS.uiHidden == false, 'the place menu closes after the rent')
FrameOS.data.places = { motel1 = { kind = 'rent', paidUntil = 100 + 3 * 86400 } }
FrameOS.data.now = 100
FrameOS.data.placeInfo = { motel1 = { state = 'mine', owner = 'Jason', keys = { { license = 'license:x', name = 'Sam' } } } }
frames(600); at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(60)
tap(DOWN); tap(DOWN); tap(ENTER)   -- Wardrobe
frames(10)
check(FrameOS.uiHidden == true, 'an owned place opens the wardrobe from its menu')
tap(BACK); tap(BACK); frames(10)

-- keys: the Keys page gives one to the nearest person, and lists who has one
frames(600); at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(60)
tap(DOWN); tap(DOWN); tap(DOWN); tap(ENTER)   -- Keys
tap(ENTER)                                     -- give a key
check(requests[#requests].name == 'placeKey' and requests[#requests][2] == 'give', 'the Keys page gives a key')
tap(DOWN); tap(ENTER)                          -- Sam: take it back
check(requests[#requests][2] == 'take' and requests[#requests][3] == 'license:x', 'a listed key can be taken back')
tap(BACK); tap(BACK); frames(10)

-- give it up: shows what you get back, asks to confirm, nothing happens before
FrameOS.data.places = { motel1 = { kind = 'rent', paidUntil = 100 + 3 * 86400 } }
frames(600); at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(60)
local before = #requests
for _ = 1, 5 do tap(DOWN) end                  -- the last row: Give it up
tap(ENTER)
local leftBefore = false
for i = before + 1, #requests do if requests[i].name == 'placeLeave' then leftBefore = true end end
check(not leftBefore, 'give it up: the first press only opens the confirm page')
tap(ENTER)
check(requests[#requests].name == 'placeLeave', 'give it up: confirming gives the place up')
frames(10)

-- G at the door point of your own place is the menu too
FrameOS.data.places = { motel1 = { kind = 'rent', paidUntil = 100 + 3 * 86400 } }
FrameOS.uiHidden = false
frames(600); at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(47); frames(60)
check(FrameOS.uiHidden == true, 'G at your own door opens the options menu')
tap(BACK); tap(BACK); frames(10)

-- somebody else's place shows as locked, nothing to press
FrameOS.data.placeInfo = { motel1 = { state = 'taken', owner = 'Sam' } }
FrameOS.data.places = {}
local count = #requests
frames(600); at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(60); tap(ENTER); tap(BACK); frames(10)
check(#requests == count + 1 and requests[#requests].name == 'placeStatus', 'a place that belongs to somebody else offers nothing')

-- a place with a shell: Go inside, circles inside, leaving puts you at the door
Config.shells.motelroom.model = 'shell_test'
FrameOS.data.places = { motel1 = { kind = 'rent', paidUntil = 100 + 3 * 86400 } }
FrameOS.data.placeInfo = { motel1 = { state = 'mine', owner = 'Jason', keys = {} } }
at = { x = door.x, y = door.y, z = door.z }
frames(600); at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(60)
tap(ENTER)   -- Go inside is the first row
frames(40)
check(requests[#requests].name == 'placeEnter' and #objects == 1 and objects[1] == joaat('shell_test'), 'Go inside builds the shell')
check(FrameOS.insideShell and FrameOS.insideShell.id == 'motel1' and FrameOS.insideShell.door.x == door.x, 'inside: the saved position is the door')
check(teleports[#teleports][1] == 1 and teleports[#teleports][3] == -99, 'inside: you appear at the enter spot, measured from the origin')
at = { x = 3, y = 4, z = -99 }
frames(5); tap(E); frames(40)
check(requests[#requests].name == 'placeExit' and FrameOS.insideShell == nil and objects.deleted, 'E at the exit circle leaves and removes the shell')
check(teleports[#teleports][1] == 10.0, 'leaving puts you at the door')
Config.shells.motelroom.model = ''

-- the safehouse key
CreateThread(function() FrameOS.openSafehouseWardrobe('beach') end)
frames(5)
check(FrameOS.uiHidden == true, 'the safehouse wardrobe opens')
tap(BACK); frames(10)

-- v1.15.1: enter defaults to exit, exit defaults to the catalog, the shipped motel shell is on
Config.shells.motelroom.model = 'standardmotel_shell'
local sp = Config.shellOf('motel1')
check(sp and sp.enter == sp.exit and sp.exit.x == Config.shells.motelroom.exit.x, 'a shell with no enter arrives at its exit')
Config.shells.motelroom.exit = nil
Config.shells.motelroom.model = 'classicmotel_shell'
check(Config.shellOf('motel1').exit.y == -3.71, 'a shell with no exit takes the catalog door')
check(Config.shellDoor('shell_trailer').z == 3.30, 'the catalog knows qb-interior shells')
-- v1.15.3: with a shell, the door menu has no stash, wardrobe or rest; being let in closes it
Config.shells.motelroom.model = 'shell_test'
Config.shells.motelroom.rest = { x = 2, y = 2, z = 1, h = 0 }
FrameOS.data.placeInfo = { motel1 = { state = 'taken', owner = 'Somebody', keys = {} } }
at = { x = door.x, y = door.y, z = door.z }
frames(5); tap(E); frames(20)
check(FrameOS.uiHidden == true, 'the door menu of a place that is not yours opens')
netEvents['frameos:enterShell']('motel1', { model = 'shell_test', origin = { x = 0, y = 0, z = -100 },
    enter = { x = 0, y = 0, z = 1, h = 0 }, exit = { x = 0, y = 0, z = 1, h = 0 }, stash = { x = 1, y = 1, z = 1, h = 0 },
    wardrobe = { x = 1, y = 2, z = 1, h = 0 } })
frames(80)
check(FrameOS.insideShell and FrameOS.uiHidden == false, 'let in: the door menu closes and you are inside')
check(Config.shellOf('motel1').rest.x == 2, 'the shell can have a rest spot')
-- v1.17.1: a guest sees no stash circle (nothing to press), the owner does
local stashCalls = 0
FrameOS.openStorage = function() stashCalls = stashCalls + 1 end
at = { x = 1, y = 1, z = -99 }
frames(5); tap(47); frames(5)
check(stashCalls == 1, 'inside as the owner: G at the stash opens it')
at = { x = 0, y = 0, z = -99 }
frames(5); tap(E); frames(60)
check(FrameOS.insideShell == nil, 'left the room')
netEvents['frameos:enterShell']('motel1', { model = 'shell_test', origin = { x = 0, y = 0, z = -100 }, role = 'guest',
    enter = { x = 0, y = 0, z = 1, h = 0 }, exit = { x = 0, y = 0, z = 1, h = 0 }, stash = { x = 1, y = 1, z = 1, h = 0 },
    wardrobe = { x = 1, y = 2, z = 1, h = 0 } })
frames(80)
at = { x = 1, y = 1, z = -99 }
frames(5); tap(47); frames(5)
check(stashCalls == 1, 'inside as a guest: no stash circle, G does nothing')
at = { x = 0, y = 0, z = -99 }
frames(5); tap(E); frames(60)
check(FrameOS.insideShell == nil, 'a guest can always leave')
Config.shells.motelroom.rest = nil
Config.shells.motelroom.model = ''

-- the race that reset a shirt: right after a ped loads the game says 0 drawables for a moment. the saved top must still go on
do
    calls = {}
    zeroFor = 3
    local co = coroutine.create(function() FrameOS.applyOutfit(100, { parts = { { id = 11, drawable = 33, texture = 2 } }, props = {} }) end)
    for _ = 1, 20 do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end
    local top
    for _, c in ipairs(calls) do if c.name == 'SetPedComponentVariation' and c[2] == 11 then top = c end end
    check(top and top[3] == 33, 'outfit: a slot that reads 0 drawables for a moment still gets the saved top (33)')
    calls = {}
    zeroFor = 1000
    co = coroutine.create(function() FrameOS.applyOutfit(100, { parts = { { id = 11, drawable = 33, texture = 2 } }, props = {} }) end)
    for _ = 1, 40 do if coroutine.status(co) ~= 'dead' then assert(coroutine.resume(co)) end end
    top = nil
    for _, c in ipairs(calls) do if c.name == 'SetPedComponentVariation' and c[2] == 11 then top = c end end
    check(top and top[3] == 33, 'outfit: and when the number never comes it trusts the saved one')
    zeroFor = 0
end

say(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
