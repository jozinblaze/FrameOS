-- needs: shows and applies hunger and thirst. the server owns the numbers (server/needs.lua),
-- this only reads FrameOS.data.needs.
--   well fed      health comes back at the normal speed
--   getting low   health comes back slower
--   very low      health does not come back by itself
--   empty         you slowly lose health, but never enough to kill you (Config.needs.floor)
-- nothing is drawn while you are fine. only a small line appears when one is low.
-- /needs shows the numbers. food and drink items have a food = or drink = number (data/items.lua).

local settings = Config.needs
local warned = { hunger = false, thirst = false }

local function level()
    local needs = FrameOS.data.needs or { hunger = 100, thirst = 100 }
    return needs.hunger, needs.thirst
end

-- the line shown while low, or nil
local function statusLine()
    local hunger, thirst = level()
    local parts = {}
    if hunger <= 0 then
        table.insert(parts, 'Starving')
    elseif hunger <= settings.warnAt then
        table.insert(parts, 'Hungry')
    end
    if thirst <= 0 then
        table.insert(parts, 'Dehydrated')
    elseif thirst <= settings.warnAt then
        table.insert(parts, 'Thirsty')
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, ', ')
end

-- tells you once when you cross the line, and again once you have eaten and dropped back
local function warn(name, value, low, empty)
    if value <= 0 then
        if warned[name] ~= 'empty' then
            warned[name] = 'empty'
            FrameOS.notify(empty)
        end
    elseif value <= settings.warnAt then
        if warned[name] == false then
            warned[name] = 'low'
            FrameOS.notify(low)
        end
    elseif value > settings.warnAt + 5 then
        warned[name] = false
    end
end

-- health regen speed and the damage from being empty. checked every 2 seconds.
CreateThread(function()
    local sinceDamage = 0
    while true do
        Wait(2000)
        local hunger, thirst = level()
        local worst = math.min(hunger, thirst)

        warn('hunger', hunger, 'You are getting hungry', 'You are starving')
        warn('thirst', thirst, 'You are getting thirsty', 'You are dehydrated')

        local multiplier = settings.regenFed
        if worst <= settings.regenStopAt then
            multiplier = 0.0
        elseif worst <= settings.regenSlowAt then
            multiplier = settings.regenSlow
        end
        SetPlayerHealthRechargeMultiplier(PlayerId(), multiplier)

        local ped = PlayerPedId()
        if worst <= 0 and not IsEntityDead(ped) then
            sinceDamage = sinceDamage + 2000
            if sinceDamage >= settings.damageEvery then
                sinceDamage = 0
                local health = GetEntityHealth(ped)
                if health > settings.floor then
                    SetEntityHealth(ped, health - settings.damage)
                end
            end
        else
            sinceDamage = 0
        end
    end
end)

-- the small line under the job text, only while something is low (FrameOS.corner draws it)
FrameOS.corner(function()
    local line = statusLine()
    if line then
        return line, { 255, 150, 60 }, 0.4
    end
end)

-- eating and drinking: an upper-body animation (flag 49), so it works while walking AND in a vehicle, with the item
-- in your hand. what you hold and how is in data/useanims.lua. the prop is put away when it ends.
local held = nil     -- the prop in your hand while an animation runs

local function dropProp()
    if held and DoesEntityExist(held) then
        DeleteEntity(held)
    end
    held = nil
end

-- puts a prop in the hand with the numbers of an entry. the tool and the animation both use it.
local function attachProp(entry)
    dropProp()
    if not entry.prop then return end
    local model = joaat(entry.prop)
    if not FrameOS.loadModel(model, 3000) then return end
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    held = CreateObject(model, c.x, c.y, c.z + 0.2, true, true, false)
    SetModelAsNoLongerNeeded(model)
    local pos, rot = entry.pos or { 0.0, 0.0, 0.0 }, entry.rot or { 0.0, 0.0, 0.0 }
    AttachEntityToEntity(held, ped, GetPedBoneIndex(ped, entry.bone or 28422),
        pos[1], pos[2], pos[3], rot[1], rot[2], rot[3], true, true, false, true, 1, true)
end

local function animFor(name, kind)
    return Config.useAnims[name] or Config.useAnims['default_' .. kind]
end

local playing = false

local function playUse(name, kind)
    local ped = PlayerPedId()
    if IsEntityDead(ped) or playing then
        return
    end
    local entry = animFor(name, kind)
    if not entry then return end
    playing = true
    RequestAnimDict(entry.dict)
    local waited = 0
    while not HasAnimDictLoaded(entry.dict) and waited < 2000 do
        Wait(10)
        waited = waited + 10
    end
    if HasAnimDictLoaded(entry.dict) then
        local time = entry.time or settings.useTime
        attachProp(entry)
        TaskPlayAnim(ped, entry.dict, entry.anim, 4.0, -4.0, time, 49, 0, false, false, false)
        Wait(time)
        StopAnimTask(ped, entry.dict, entry.anim, 2.0)
        RemoveAnimDict(entry.dict)
    end
    dropProp()
    playing = false
end

-- the item module calls this after the server took the item and said what it fed (name is the item)
function FrameOS.playUseAnimation(answer, name)
    if answer.food or answer.drink then
        CreateThread(function()
            playUse(name, answer.food and 'eat' or 'drink')
        end)
    end
end

-- live fitting of a prop (admin test tool, see data/useanims.lua)
local fitted = {}     -- item -> { pos, rot } what you ended up with
FrameOS.testCommand('propfit', 'holds the prop of an item so you can fit it, example: /propfit burger  or  /propfit burger 0.1 0 0 0 0 90  (/propfit stop)', function(source, args)
    local name = args[1] and string.lower(args[1])
    if name == 'stop' then
        dropProp()
        ClearPedTasks(PlayerPedId())
        FrameOS.notify('Prop put away')
        return
    end
    local item = name and Items[name]
    if not item or not (item.food or item.drink) then
        FrameOS.notify('Usage: /propfit <food or drink item> [x y z rx ry rz]  or  /propfit stop')
        return
    end
    local entry = {}
    for k, v in pairs(animFor(name, item.food and 'eat' or 'drink')) do entry[k] = v end
    if args[7] then
        entry.pos = { tonumber(args[2]) or 0.0, tonumber(args[3]) or 0.0, tonumber(args[4]) or 0.0 }
        entry.rot = { tonumber(args[5]) or 0.0, tonumber(args[6]) or 0.0, tonumber(args[7]) or 0.0 }
    elseif fitted[name] then
        entry.pos, entry.rot = fitted[name].pos, fitted[name].rot
    end
    fitted[name] = { pos = entry.pos, rot = entry.rot }
    CreateThread(function()
        RequestAnimDict(entry.dict)
        local waited = 0
        while not HasAnimDictLoaded(entry.dict) and waited < 2000 do Wait(10); waited = waited + 10 end
        attachProp(entry)
        TaskPlayAnim(PlayerPedId(), entry.dict, entry.anim, 4.0, -4.0, -1, 49, 0, false, false, false)
        FrameOS.notify(string.format('%s: pos { %.3f, %.3f, %.3f } rot { %.1f, %.1f, %.1f }  (/propfit stop when done)',
            name, entry.pos[1], entry.pos[2], entry.pos[3], entry.rot[1], entry.rot[2], entry.rot[3]))
    end)
end)

FrameOS.addExport(function()
    local lines = { '-- use animation numbers, replace pos and rot of these items in data/useanims.lua' }
    local names = {}
    for name in pairs(fitted) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local f = fitted[name]
        table.insert(lines, string.format('%s: pos = { %.3f, %.3f, %.3f }, rot = { %.1f, %.1f, %.1f },', name,
            f.pos[1], f.pos[2], f.pos[3], f.rot[1], f.rot[2], f.rot[3]))
    end
    return lines
end)

-- uses the first food or drink in your bag that would help right now.
-- kind is 'food' or 'drink'. the best fit is the one that fills the most.
local function useBest(kind)
    local best, bestAmount = nil, 0
    for name, count in pairs(FrameOS.data.bag) do
        local item = Items[name]
        local amount = item and item[kind]
        if amount and count > 0 and amount > bestAmount then
            best, bestAmount = name, amount
        end
    end
    if not best then
        FrameOS.notify(kind == 'food' and 'You have nothing to eat' or 'You have nothing to drink')
        return
    end
    FrameOS.useItem(best)
end

FrameOS.command('eat', 'eats the food in your bag that fills you most', function()
    useBest('food')
end)

FrameOS.command('drink', 'drinks the drink in your bag that quenches you most', function()
    useBest('drink')
end)

FrameOS.command('needs', 'shows how hungry and thirsty you are', function()
    local hunger, thirst = level()
    FrameOS.notify(string.format('Hunger %d%%, thirst %d%%', math.floor(hunger + 0.5), math.floor(thirst + 0.5)))
end)

FrameOS.testCommand('setneeds', 'sets hunger and thirst (admins), example: /setneeds 20 5', function(source, args)
    local hunger, thirst = tonumber(args[1]), tonumber(args[2] or args[1])
    if hunger and thirst then
        FrameOS.request('admin', 'setneeds', hunger, thirst)
    else
        FrameOS.notify('Usage: /setneeds <hunger 0-100> [thirst 0-100]')
    end
end)
