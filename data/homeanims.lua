-- houses: the door prompt and the animations at your own place (modules/walkins.lua, modules/homeanims.lua).
-- every animation name here is a first guess: a wrong one is skipped, nothing breaks. swap them as you like.

-- ---------------------------------------------------------------- the door itself
-- walk up to one of the REAL doors of your walk-in (the ones in data/walkins.lua under doors) and a line shows
-- "Locked, press E to unlock". only the owner and key holders see it. the server checks that you are really there.
Config.doorReach = 1.6            -- how close you must be to the door, in meters (the server allows a little more)
Config.doorAnim = { 'anim@heists@keycard@', 'exit', 550 }   -- played when you lock or unlock (dict, anim, ms). false = none
Config.doorSound = { 'Remote_Control_Close', 'PI_Menu_Sounds' }   -- played when you lock or unlock (name, set). false = none

-- ---------------------------------------------------------------- at your place
-- wardrobe: a random try-on from Config.clothesAnims (data/clothes.lua) each time you open it
Config.homeWardrobe = { 'top', 'legs', 'shoes', 'glasses' }

-- stash: bent over looking in. the first one that plays is used, { dict, anim } or { scenario = 'NAME' }
Config.homeStash = {
    { 'amb@prop_human_bum_bin@idle_b', 'idle_d' },
    { 'mini@repair', 'fixing_a_ped' },
}

-- rest: you sit on the floor (until there are real beds), the game is saved, then you stand up again
Config.homeRest = {
    sit = {
        { scenario = 'WORLD_HUMAN_PICNIC' },
        { 'amb@world_human_picnic@male@base', 'base' },
    },
    sitMs = 3500,       -- how long you sit before it saves
    getUpMs = 1500,     -- how long the standing up is given before you can move
}

-- ---------------------------------------------------------------- the door point
-- a place has no circle any more: you walk up to its door and a line says what you can do (rent or buy it with the price and
-- a confirm, ring the bell, go in, lock or unlock, options). the point is where the place sits in data/places.lua (/placedoor).
-- true draws a ring at every door point, only useful while you measure them.
Config.placeMarkers = false
