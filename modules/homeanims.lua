-- homeanims (screen): what your ped does at your own place, set in data/homeanims.lua.
--   FrameOS.homeAnim('wardrobe')   a random try-on while the wardrobe is open (clothes.lua)
--   FrameOS.homeAnim('stash')      bent over looking in while the stash is open (storage.lua)
--   FrameOS.homeAnimStop()         ends it
--   FrameOS.homeRest()             sits on the floor, rests (saves), stands up (walk-ins, shells, the door menu)
--   FrameOS.doorFeedback()         the little animation and sound when you lock or unlock a door
-- an animation that does not exist is skipped. nothing here moves you: you stay exactly where you stand.

local function loadDict(dict)
    RequestAnimDict(dict)
    local waited = 0
    while not HasAnimDictLoaded(dict) and waited < 1000 do
        Wait(50)
        waited = waited + 50
    end
    return HasAnimDictLoaded(dict)
end

-- tries each entry of a list until one plays. an entry is { dict, anim } or { scenario = 'NAME' }
local function playFirst(list, loop)
    for _, anim in ipairs(list) do
        local ped = PlayerPedId()
        if anim.scenario then
            ClearPedTasks(ped)
            TaskStartScenarioInPlace(ped, anim.scenario, 0, true)
            Wait(500)
            if IsPedUsingScenario(PlayerPedId(), anim.scenario) then return true end
        elseif loadDict(anim[1]) then
            TaskPlayAnim(ped, anim[1], anim[2], 4.0, -4.0, -1, loop and 1 or 0, 0.0, false, false, false)
            Wait(400)
            if IsEntityPlayingAnim(PlayerPedId(), anim[1], anim[2], 3) then return true end
        end
    end
    return false
end

function FrameOS.homeAnimStop()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then ClearPedTasks(ped) end
end

function FrameOS.homeAnim(kind)
    if IsPedInAnyVehicle(PlayerPedId(), false) then return end
    CreateThread(function()
        if kind == 'wardrobe' then
            local keys = Config.homeWardrobe or {}
            local key = keys[math.random(1, math.max(1, #keys))]
            local female = FrameOS.data.character and FrameOS.data.character.sex == 'f'
            local anim = key and ((female and Config.clothesAnims[key .. 'F']) or Config.clothesAnims[key])
            if anim then playFirst({ anim }, true) end
        elseif kind == 'stash' then
            playFirst(Config.homeStash or {}, true)
        end
    end)
end

-- sit, rest, stand up. the rest itself (fade, health, save) is FrameOS.rest from safehouses.lua
local resting = false
function FrameOS.homeRest()
    if resting or not FrameOS.rest then return end
    resting = true
    local settings = Config.homeRest or {}
    local ped = PlayerPedId()
    local sat = not IsPedInAnyVehicle(ped, false) and settings.sit and playFirst(settings.sit, true)
    if sat then Wait(settings.sitMs or 3500) end
    FrameOS.rest()
    if sat then
        FrameOS.homeAnimStop()
        Wait(settings.getUpMs or 1500)
    end
    resting = false
end

-- feedback for the door prompt (walkins.lua)
function FrameOS.doorFeedback()
    if Config.doorAnim and not IsPedInAnyVehicle(PlayerPedId(), false) then
        CreateThread(function()
            local anim = Config.doorAnim
            if loadDict(anim[1]) then
                TaskPlayAnim(PlayerPedId(), anim[1], anim[2], 8.0, 1.0, -1, 48, 0, false, false, false)   -- 48: upper body, you can still walk
                Wait(anim[3] or 550)
                StopAnimTask(PlayerPedId(), anim[1], anim[2], 1.0)
            end
        end)
    end
    if Config.doorSound then
        PlaySoundFrontend(-1, Config.doorSound[1], Config.doorSound[2], true)
    end
end
