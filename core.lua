-- core: the shared parts every module uses.
-- everything lives inside one table called FrameOS.

FrameOS = {}
FrameOS.commandList = {}   -- every command, so /frameos can list them
FrameOS.spawnTasks = {}    -- things to do each time you spawn in
FrameOS.uiHidden = false   -- true while something (the creator) takes over the screen: the HUD text hides

-- shows a message in the corner of the screen and in the F8 console
function FrameOS.notify(text)
    print('[FrameOS] ' .. text)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandThefeedPostTicker(false, false)
end

-- a text-message style notification with a sender name, for jobs and contacts.
-- call it from a thread or event (it may wait a moment for the icon to load).
function FrameOS.message(sender, subject, text)
    RequestStreamedTextureDict('CHAR_DEFAULT', false)
    local waited = 0
    while not HasStreamedTextureDictLoaded('CHAR_DEFAULT') and waited < 1000 do
        Wait(10)
        waited = waited + 10
    end
    print('[FrameOS] ' .. sender .. ': ' .. text)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandThefeedPostMessagetext('CHAR_DEFAULT', 'CHAR_DEFAULT', false, 4, sender, subject)
    PlaySoundFrontend(-1, 'Text_Arrive_Tone', 'Phone_SoundSet_Default', true)
end

-- the saved state of your character (where you are, health, weapons) is kept per profile, so the second
-- test window (Config.devSecondProfile, see server/core.lua) does not share it with the first. FrameOS.profileTag
-- is '' for everyone else, and '_2' and so on for a second test profile (link.lua sets it when the data arrives).
FrameOS.profileTag = ''
local perProfile = { state = true }
local function kvpName(key)
    return 'frameos_' .. key .. (perProfile[key] and FrameOS.profileTag or '')
end

-- saves any table or value under a name (survives restarts)
function FrameOS.save(key, value)
    SetResourceKvp(kvpName(key), json.encode(value))
end

-- reads it back. if nothing was saved yet, you get the default
function FrameOS.load(key, default)
    local saved = GetResourceKvpString(kvpName(key))
    if saved then
        return json.decode(saved)
    end
    return default
end

-- draws one line of text at a screen position (0.0 to 1.0 across and down).
-- call it every frame while you want it visible.
-- centered and color are optional, color looks like { 255, 220, 80 }
function FrameOS.drawText(text, x, y, scale, centered, color)
    color = color or { 255, 255, 255 }
    SetTextFont(4)
    SetTextScale(scale, scale)
    SetTextColour(color[1], color[2], color[3], 230)
    SetTextOutline()
    if centered then
        SetTextCentre(true)
    end
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

-- the top right corner: one thread draws every line modules registered, stacked under each other.
-- a module calls FrameOS.corner(fn) once. fn() runs every frame and returns what to show:
--   text, color, scale     (color like { 255, 220, 80 }, scale defaults to 0.4)
-- or nothing when it has nothing to show right now. the cash counter, the job line and the
-- hunger/thirst line all use this, so they stack without overlapping and cost one thread.
local cornerLines = {}

function FrameOS.corner(fn)
    table.insert(cornerLines, fn)
end

CreateThread(function()
    while true do
        Wait(0)
        local y = 0.03
        for _, fn in ipairs(cornerLines) do
            local text, color, scale = nil, nil, nil
            if not FrameOS.uiHidden then
                text, color, scale = fn()
            end
            if text then
                scale = scale or 0.4
                color = color or { 255, 255, 255 }
                SetTextFont(4)
                SetTextScale(scale, scale)
                SetTextColour(color[1], color[2], color[3], 230)
                SetTextOutline()
                SetTextRightJustify(true)
                SetTextWrap(0.0, 0.985)
                BeginTextCommandDisplayText('STRING')
                AddTextComponentSubstringPlayerName(text)
                EndTextCommandDisplayText(0.0, y)
                y = y + ((scale >= 0.5) and 0.05 or 0.03)
            end
        end
    end
end)

-- finds the ground under a position (the game needs the area loaded first).
-- it only looks from just above the height you give it. looking from higher
-- up finds rooftops, which is what used to drop you on top of buildings.
-- if the ground it finds isn't close to your height, you get your height back.
function FrameOS.groundZ(x, y, z)
    local found, groundZ = GetGroundZFor_3dCoord(x, y, z + 1.0, false)
    if found and math.abs(groundZ - z) < 3.0 then
        return groundZ
    end
    return z
end

-- asks for a model and waits until it is loaded, but never forever.
-- returns true if it loaded, false if the model doesn't exist or took too long.
-- (a model that never loads used to freeze a shop or garage menu for good)
-- on foot and alive. circles and their help lines use this: no "Press E" while you sit in a car or lie dead
function FrameOS.onFoot()
    local ped = PlayerPedId()
    return not IsPedInAnyVehicle(ped, false) and not IsEntityDead(ped)
end

function FrameOS.loadModel(model, timeout)
    if not IsModelInCdimage(model) then
        return false
    end
    RequestModel(model)
    local waited = 0
    while not HasModelLoaded(model) and waited < (timeout or 5000) do
        Wait(10)
        waited = waited + 10
    end
    return HasModelLoaded(model)
end

-- map icons (blips). Config.showBlips = false turns all of them off.
-- sprite is the icon number and color is the icon color, from the game's blip lists.
local function nameBlip(blip, label)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(blip)
end

-- a blip at a spot on the map. returns the blip (or nil when blips are off)
function FrameOS.addBlip(x, y, z, sprite, color, label)
    if not Config.showBlips then
        return nil
    end
    local blip = AddBlipForCoord(x, y, z)
    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, color or 0)
    SetBlipScale(blip, 0.8)
    SetBlipAsShortRange(blip, true)   -- only shows up on the minimap when you're close
    nameBlip(blip, label)
    return blip
end

-- a blip that follows a vehicle or ped around
function FrameOS.addEntityBlip(entity, sprite, color, label)
    if not Config.showBlips then
        return nil
    end
    local blip = AddBlipForEntity(entity)
    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, color or 0)
    nameBlip(blip, label)
    return blip
end

-- removes every blip in a list
function FrameOS.removeBlips(list)
    for _, blip in ipairs(list) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
end

-- forgets a saved value completely
function FrameOS.forget(key)
    DeleteResourceKvp(kvpName(key))
end

-- shows the little help text in the top left of the screen
-- shows the help text for this one frame only, so it disappears the moment you
-- step out of range (the old way left it on screen for a few seconds).
-- call it every frame while you want it visible.
function FrameOS.help(text)
    AddTextEntry('FRAMEOS_HELP', text)
    DisplayHelpTextThisFrame('FRAMEOS_HELP', false)
end

-- puts the player at a spot once the ground there has loaded, so you can't fall
-- through the map. it only trusts ground close to the height you give it.
function FrameOS.placePed(x, y, z, heading)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    SetEntityCoords(ped, x, y, z, false, false, false, false)
    RequestCollisionAtCoord(x, y, z)
    local waited = 0
    while not HasCollisionLoadedAroundEntity(ped) and waited < 3000 do
        Wait(100)
        waited = waited + 100
    end
    SetEntityCoords(ped, x, y, FrameOS.groundZ(x, y, z), false, false, false, false)
    if heading then
        SetEntityHeading(ped, heading)
    end
    FreezeEntityPosition(ped, false)
end

-- the heavy weapons (trunk = true in Config.testLoadout), for quick lookup
FrameOS.trunkSet = {}
for _, gun in ipairs(Config.testLoadout) do
    if gun.trunk and Config.trunkWeapons then
        FrameOS.trunkSet[gun.name] = true
    end
end

-- remembers your health, armor and weapons.
-- changing ped wipes all of them, so anything that changes ped takes a
-- snapshot first and restores it after.
-- skipTrunk = true leaves the trunk weapons out of the snapshot.
function FrameOS.snapshot(skipTrunk)
    local ped = PlayerPedId()
    local snap = {
        health = GetEntityHealth(ped),
        armor = GetPedArmour(ped),
        weapons = {},
    }
    for _, name in ipairs(Config.allWeapons) do
        local hash = joaat(name)
        if HasPedGotWeapon(ped, hash, false) then
            if not (skipTrunk and FrameOS.trunkSet[name]) then
                table.insert(snap.weapons, { name = name, ammo = GetAmmoInPedWeapon(ped, hash) })
            end
        end
    end
    return snap
end

-- puts a snapshot back on your ped
function FrameOS.restore(snap)
    local ped = PlayerPedId()
    -- start clean so ammo isn't added on top of what you already have
    RemoveAllPedWeapons(ped, true)
    -- never restore to near-dead health
    SetEntityHealth(ped, math.max(snap.health, 120))
    SetPedArmour(ped, snap.armor)
    for _, weapon in ipairs(snap.weapons) do
        GiveWeaponToPed(ped, joaat(weapon.name), weapon.ammo, false, false)
    end
end

-- makes a command and remembers it for the /frameos list
function FrameOS.command(name, help, fn)
    RegisterCommand(name, fn)
    table.insert(FrameOS.commandList, '/' .. name .. ' - ' .. help)
end

-- same as command, but only exists while Config.testCommands is true.
-- use it for anything that is a cheat, a teleport, a debug print or a build tool.
function FrameOS.testCommand(name, help, fn)
    if Config.testCommands then
        FrameOS.command(name, help, fn)
    end
end

-- modules use this to say "do this when I spawn in".
-- they run in the order the modules load. outfit must come before
-- basics, because changing ped model wipes your weapons.
function FrameOS.onSpawn(fn)
    table.insert(FrameOS.spawnTasks, fn)
end

-- the one spawn handler for everything
-- (this event comes from FiveM's spawnmanager)
AddEventHandler('playerSpawned', function()
    for _, task in ipairs(FrameOS.spawnTasks) do
        task()
    end
end)

FrameOS.command('frameos', 'lists every command', function()
    for _, line in ipairs(FrameOS.commandList) do
        print(line)
    end
    FrameOS.notify('Command list printed in the F8 console')
end)

-- presets: modules that save things you place (spots, safehouses, shops,
-- pickups) register a function here that returns lines of Lua for config.lua.
FrameOS.exporters = {}

function FrameOS.addExport(fn)
    table.insert(FrameOS.exporters, fn)
end

FrameOS.testCommand('exportpresets', 'turns what you placed into config lines (saved to exported_presets.lua)', function()
    local lines = { '-- paste these at the bottom of config.lua (the shop lines go in data/shops.lua instead)', '' }
    for _, fn in ipairs(FrameOS.exporters) do
        for _, line in ipairs(fn()) do
            table.insert(lines, line)
        end
        table.insert(lines, '')
    end
    local text = table.concat(lines, '\n')
    print(text)
    -- the server writes the file (see server.lua)
    TriggerServerEvent('frameos:savePresets', text)
    FrameOS.notify('Exported. Printed in F8 and saved as exported_presets.lua in the frameos folder')
end)
