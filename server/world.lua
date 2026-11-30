-- world (server): ONE clock and ONE weather for everybody, so nobody sees a sunset while somebody else has noon.
-- the server keeps the time and the weather and tells every player a few seconds apart (event frameos:world); a player
-- who joins asks for it first. each game still runs the clock smoothly in between (modules/world.lua).
-- the time continues where it left off after a restart (world/clock.json, Config.saveClock).
--   worldState()                    what the time and the weather are right now
--   worldSet('time', hour, minute)  admins, with Config.testCommands: /settime
--   worldSet('speed', ms)           admins: /timespeed (ms per game minute, 0 freezes it)
--   worldSet('weather', name)       admins: /setweather (the cycle goes on from there)

local no = function(why) return { ok = false, why = why } end

local state = { hour = Config.hour, minute = Config.minute, weather = Config.weather, msPerMinute = Config.msPerGameMinute }

if Config.saveClock then
    local saved = FrameOS.store.read('world', 'clock')
    if type(saved) == 'table' and tonumber(saved.hour) and tonumber(saved.minute)
        and saved.hour >= 0 and saved.hour <= 23 and saved.minute >= 0 and saved.minute <= 59 then
        state.hour, state.minute = math.floor(saved.hour), math.floor(saved.minute)
        if type(saved.weather) == 'string' then state.weather = saved.weather end
    end
end

local carry = 0      -- real milliseconds that did not turn into a game minute yet

local function send(target)
    TriggerClientEvent('frameos:world', target or -1, state)
end

local function save()
    if Config.saveClock then
        FrameOS.store.write('world', 'clock', { hour = state.hour, minute = state.minute, weather = state.weather })
    end
end

CreateThread(function()
    local last = GetGameTimer()
    local lastSave, lastWeather, lastSend = last, last, last
    while true do
        Wait(1000)
        local now = GetGameTimer()

        if state.msPerMinute > 0 then
            carry = carry + (now - last)
            while carry >= state.msPerMinute do
                carry = carry - state.msPerMinute
                state.minute = state.minute + 1
                if state.minute >= 60 then
                    state.minute = 0
                    state.hour = (state.hour + 1) % 24
                end
            end
        end
        last = now

        local changed = false
        if Config.weatherCycle and now - lastWeather > Config.weatherEvery then
            lastWeather = now
            local pick = Config.weatherPool[math.random(1, #Config.weatherPool)]
            if pick and pick ~= state.weather then
                state.weather = pick
                changed = true
            end
        end

        if now - lastSave > 15000 then
            lastSave = now
            save()
        end
        if changed or now - lastSend >= 5000 then
            lastSend = now
            send()
        end
    end
end)

FrameOS.onAsk('worldState', function()
    return { ok = true, world = state }
end, { every = 1000, noData = true })

FrameOS.onAsk('worldSet', function(source, what, a, b)
    if not (Config.testCommands and FrameOS.isAdmin(source)) then
        return no('Only admins can change the world')
    end
    if what == 'time' then
        local hour, minute = tonumber(a), tonumber(b) or 0
        if not hour or hour < 0 or hour > 23 or minute < 0 or minute > 59 then
            return no('Usage: /settime <hour 0-23> [minute]')
        end
        state.hour, state.minute, carry = math.floor(hour), math.floor(minute), 0
    elseif what == 'speed' then
        local speed = tonumber(a)
        if not speed or speed < 0 then
            return no('Usage: /timespeed <milliseconds>  (2000 normal, 0 frozen)')
        end
        state.msPerMinute, carry = speed, 0
    elseif what == 'weather' then
        if type(a) ~= 'string' or not a:match('^[%a]+$') or #a > 20 then
            return no('Usage: /setweather <name>, example: /setweather CLOUDS')
        end
        state.weather = string.upper(a)
    else
        return no('Unknown setting')
    end
    FrameOS.log('world', source, what .. ' ' .. tostring(a) .. ' ' .. tostring(b or ''))
    save()
    send()
    return { ok = true }
end, { every = 300 })
