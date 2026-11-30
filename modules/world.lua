-- world (screen): time and weather. the server keeps ONE clock and ONE weather for everybody (server/world.lua) and
-- sends it every few seconds, so all players see the same sky. in between, this keeps the clock running smoothly
-- here and sets the game's clock to it a few times a second (the game would otherwise fight us over it).
-- before the server has answered (or if it never does) it runs from Config.hour and Config.weather on its own.
-- /settime, /timespeed and /setweather change the SERVER'S clock, so everybody gets the change.

local hour = Config.hour
local minute = Config.minute
local weather = Config.weather
local msPerMinute = Config.msPerGameMinute
local carry = 0     -- real milliseconds that haven't turned into a game minute yet

-- what the server says the world is right now
local function apply(world)
    if type(world) ~= 'table' then return end
    hour, minute = world.hour or hour, world.minute or minute
    weather = world.weather or weather
    msPerMinute = world.msPerMinute or msPerMinute
    carry = 0
end

RegisterNetEvent('frameos:world', apply)

-- asks once when you join (the server also tells everybody every few seconds)
CreateThread(function()
    while not FrameOS.loaded do Wait(500) end
    local answer = FrameOS.request('worldState')
    if answer then apply(answer.world) end
end)

CreateThread(function()
    local last = GetGameTimer()
    while true do
        Wait(250)
        local now = GetGameTimer()

        -- move our clock forward by however much real time passed
        if msPerMinute > 0 then
            carry = carry + (now - last)
            while carry >= msPerMinute do
                carry = carry - msPerMinute
                minute = minute + 1
                if minute >= 60 then
                    minute = 0
                    hour = (hour + 1) % 24
                end
            end
        end
        last = now

        -- set the game's time and weather to ours
        NetworkOverrideClockTime(hour, minute, 0)
        SetOverrideWeather(weather)
        SetWeatherTypeNowPersist(weather)
    end
end)

FrameOS.testCommand('settime', 'set the time for everybody, example: /settime 22 or /settime 22 30', function(source, args)
    if not tonumber(args[1]) then
        FrameOS.notify('Usage: /settime <hour 0-23> [minute]')
        return
    end
    FrameOS.request('worldSet', 'time', tonumber(args[1]), tonumber(args[2]) or 0)
end)

FrameOS.testCommand('timespeed', 'milliseconds per game minute for everybody, 2000 is normal, 0 freezes time', function(source, args)
    if not tonumber(args[1]) then
        FrameOS.notify('Usage: /timespeed <milliseconds>  (2000 normal, 0 frozen)')
        return
    end
    FrameOS.request('worldSet', 'speed', tonumber(args[1]))
end)

FrameOS.testCommand('setweather', 'set the weather for everybody, example: /setweather CLOUDS', function(source, args)
    if not args[1] then
        FrameOS.notify('Usage: /setweather <name>, example: /setweather CLOUDS')
        return
    end
    FrameOS.request('worldSet', 'weather', args[1])
end)
