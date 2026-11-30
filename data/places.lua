-- places: motel rooms, apartments and houses you can rent or buy. each one is yours alone: your own stash
-- (press the stash key at its door), your own wardrobe, and a place to rest. the server keeps who owns what.
--
-- every place:  name   what the menu shows
--               group  (optional) a name from Config.placeGroups: the place shares that map icon
--               kind   'rent' = a weekly rent, taken from your bank by itself (first week paid in cash)
--                      'own'  = bought once
--               x, y, z   the door spot (a circle on the ground)
--               rent / price   the weekly rent, or the price to buy
--               stash  how many kg its stash holds
--
-- the motel rooms below are your real doors. the houses further down are still placeholders: replace their
-- coordinates with your real doors and change the prices.
-- ids are the names on the left (keep them short, no spaces). do not rename one that players already own.
-- there are no interiors yet: the door spot is the whole place.

Config.placeRentDays = 7        -- how long a rent payment lasts (real days, also while you are offline)
Config.placeRefund = 0.5        -- giving up a bought place pays back this share of the price (rents get nothing back)
Config.placesMax = 4            -- the most places one player can have
Config.placeKeysMax = 5         -- the most keys the owner can give out for one place

Config.places = {
    -- the motel: rooms 1 to 10 and 21 to 29 (the first floor). 11 to 20 are upstairs and still to do.
    -- h is the way the door faces. the z values came from txAdmin, adjust them if a circle floats or sinks.
    motel1 = { name = 'Motel room 1', kind = 'rent', group = 'motel', x = 312.9297, y = -218.7788, z = 54.2218, h = 169.91, rent = 500, stash = 30 },
    motel2 = { name = 'Motel room 2', kind = 'rent', group = 'motel', x = 311.0543, y = -218.0746, z = 54.2218, h = 163.16, rent = 500, stash = 30 },
    motel3 = { name = 'Motel room 3', kind = 'rent', group = 'motel', x = 307.3497, y = -216.7448, z = 54.2218, h = 156.02, rent = 500, stash = 30 },
    motel4 = { name = 'Motel room 4', kind = 'rent', group = 'motel', x = 307.4556, y = -213.2995, z = 54.2218, h = 56.36, rent = 500, stash = 30 },
    motel5 = { name = 'Motel room 5', kind = 'rent', group = 'motel', x = 309.5367, y = -208.0765, z = 54.2218, h = 72.62, rent = 500, stash = 30 },
    motel6 = { name = 'Motel room 6', kind = 'rent', group = 'motel', x = 311.3529, y = -203.3966, z = 54.2218, h = 73.97, rent = 500, stash = 30 },
    motel7 = { name = 'Motel room 7', kind = 'rent', group = 'motel', x = 313.3197, y = -198.1867, z = 54.2218, h = 71.73, rent = 500, stash = 30 },
    motel8 = { name = 'Motel room 8', kind = 'rent', group = 'motel', x = 315.8464, y = -194.9348, z = 54.2264, h = 350.33, rent = 500, stash = 30 },
    motel9 = { name = 'Motel room 9', kind = 'rent', group = 'motel', x = 319.1861, y = -196.2171, z = 54.2264, h = 1.15, rent = 500, stash = 30 },
    motel10 = { name = 'Motel room 10', kind = 'rent', group = 'motel', x = 321.2628, y = -197.0154, z = 54.2264, h = 347.04, rent = 500, stash = 30 },
    motel21 = { name = 'Motel room 21', kind = 'rent', group = 'motel', x = 329.4306, y = -225.1920, z = 54.2218, h = 161.22, rent = 500, stash = 30 },
    motel22 = { name = 'Motel room 22', kind = 'rent', group = 'motel', x = 331.4254, y = -226.0001, z = 54.2218, h = 147.96, rent = 500, stash = 30 },
    motel23 = { name = 'Motel room 23', kind = 'rent', group = 'motel', x = 334.9809, y = -227.3875, z = 54.2218, h = 162.91, rent = 500, stash = 30 },
    motel24 = { name = 'Motel room 24', kind = 'rent', group = 'motel', x = 337.1465, y = -224.7867, z = 54.2218, h = 257.81, rent = 500, stash = 30 },
    motel25 = { name = 'Motel room 25', kind = 'rent', group = 'motel', x = 339.1459, y = -219.4979, z = 54.2218, h = 249.33, rent = 500, stash = 30 },
    motel26 = { name = 'Motel room 26', kind = 'rent', group = 'motel', x = 340.9738, y = -214.8474, z = 54.2218, h = 247.37, rent = 500, stash = 30 },
    motel27 = { name = 'Motel room 27', kind = 'rent', group = 'motel', x = 343.0226, y = -209.5353, z = 54.2218, h = 247.05, rent = 500, stash = 30 },
    motel28 = { name = 'Motel room 28', kind = 'rent', group = 'motel', x = 344.7505, y = -204.8958, z = 54.2218, h = 245.09, rent = 500, stash = 30 },
    motel29 = { name = 'Motel room 29', kind = 'rent', group = 'motel', x = 346.8413, y = -199.6283, z = 54.2218, h = 254.26, rent = 500, stash = 30 },

    -- Floyd's apartment (upstairs, the circle is at the real door for now, move it outside with /placedoor apartment)
    apartment = { name = "Floyd's Apartment", kind = 'own', x = -1149.71, y = -1521.09, z = 10.78, price = 20000, stash = 40 },
    aunt    = { name = 'Clinton Residence', kind = 'own', x = -14.20,  y = -1441.70, z = 31.10, price = 25000,  stash = 60 },
    eclipse = { name = 'Eclipse apartment', kind = 'own', x = -773.90, y = 311.70,   z = 85.70, price = 40000,  stash = 80 },
    hills   = { name = 'De Santa Residence',       kind = 'own', x = -813.00, y = 179.50,   z = 72.20, price = 150000, stash = 150 },
    trailer = { name = "Trevor's Trailer",     kind = 'own', x = 1973.00, y = 3816.00,  z = 33.40, price = 12000,  stash = 50 },
}

-- the motel rooms use the 'motelroom' shell (data/shells.lua). it does nothing until that shell has a model.
for _, place in pairs(Config.places) do
    if place.group == 'motel' then
        place.shell = 'motelroom'
    end
end

-- places that share one map icon: rooms of the same motel, so the map shows one icon instead of eighteen.
-- a place with group = 'motel' uses the icon below instead of its own. the icon is green if you have a room there.
Config.placeGroups = {
    motel = { name = 'Motel rooms', x = 327.56, y = -205.08, z = 53.08 },
}

-- map icons (40 is the house)
Config.placeBlip = { sprite = 40, free = 5, mine = 2 }   -- yellow for free places, green for yours
