-- places: motel rooms, apartments and houses you can rent or buy. each one is yours alone: your own stash
-- (press the stash key at its door), your own wardrobe, and a place to rest. the server keeps who owns what.
--
-- every place:  name   what the menu shows
--               kind   'rent' = a weekly rent, taken from your bank by itself (first week paid in cash)
--                      'own'  = bought once
--               x, y, z   the door spot (a circle on the ground)
--               rent / price   the weekly rent, or the price to buy
--               stash  how many kg its stash holds
--
-- THE PLACES BELOW ARE PLACEHOLDERS. replace the coordinates with your real doors and change the prices.
-- ids are the names on the left (keep them short, no spaces). do not rename one that players already own.
-- there are no interiors yet: the door spot is the whole place.

Config.placeRentDays = 7        -- how long a rent payment lasts (real days, also while you are offline)
Config.placeRefund = 0.5        -- giving up a bought place pays back this share of the price (rents get nothing back)
Config.placesMax = 4            -- the most places one player can have

Config.places = {
    motel1 = { name = 'Motel room 1', kind = 'rent', x = 327.56,  y = -205.08, z = 53.08, rent = 500,  stash = 30 },
    motel2 = { name = 'Motel room 2', kind = 'rent', x = 331.50,  y = -206.50, z = 53.08, rent = 500,  stash = 30 },
    motel3 = { name = 'Motel room 3', kind = 'rent', x = 335.40,  y = -208.00, z = 53.08, rent = 500,  stash = 30 },
    aunt    = { name = 'Strawberry house', kind = 'own', x = -14.20,  y = -1441.70, z = 31.10, price = 25000,  stash = 60 },
    eclipse = { name = 'Eclipse apartment', kind = 'own', x = -773.90, y = 311.70,   z = 85.70, price = 40000,  stash = 80 },
    hills   = { name = 'Hills house',       kind = 'own', x = -813.00, y = 179.50,   z = 72.20, price = 150000, stash = 150 },
    trailer = { name = 'Sandy trailer',     kind = 'own', x = 1973.00, y = 3816.00,  z = 33.40, price = 12000,  stash = 50 },
}

-- map icons (40 is the house)
Config.placeBlip = { sprite = 40, free = 5, mine = 2 }   -- yellow for free places, green for yours
