fx_version 'cerulean'
game 'gta5'

-- load order matters. to add a client module, put a file in modules/ and add a line here.
-- (outfit comes before basics on purpose, see the spawn note in core.lua)

-- these load on BOTH sides, so the server can check real prices and settings
shared_scripts {
    'config.lua',
    'data/items.lua',
    'data/vehicles.lua',
    'data/shops.lua',
    'data/jobs.lua',
    'data/banks.lua',
    'data/storage.lua',
    'data/character.lua',
    'data/clothes.lua',
    'data/places.lua',
    'data/shellcatalog.lua',
    'data/shells.lua',
    'data/walkins.lua',
    'data/garages.lua',
    'data/useanims.lua',
    'data/homeanims.lua',
}

-- the server side. server/core.lua must come first.
server_scripts {
    'server/core.lua',
    'server/store.lua',        -- how saved data is read and written, right after core
    'server/needs.lua',
    'server/character.lua',
    'server/world.lua',        -- one clock and one weather for everybody
    'server/places.lua',
    'server/garages.lua',      -- where your cars are, the depot, giving a car away (needs places and economy)
    'server/instances.lua',   -- shell interiors, private instances and the doorbell (needs places)
    'server/clothes.lua',
    'server/economy.lua',
    'server/storage.lua',
    'server.lua',
}

client_scripts {
    'core.lua',
    'modules/link.lua',        -- talking to the server, right after core
    'modules/world.lua',
    'modules/hud.lua',
    'modules/outfit.lua',
    'modules/spots.lua',
    'modules/garage.lua',
    'modules/basics.lua',
    'modules/cash.lua',        -- cash must load before pickups and safehouses
    'modules/pickups.lua',
    'modules/safehouses.lua',
    'modules/vehicles.lua',
    'modules/bank.lua',
    'modules/inventory.lua',   -- inventory must load before the shop
    'modules/storage.lua',     -- trunks, gloveboxes and stashes (uses the bag)
    'modules/homeanims.lua',   -- the door prompt help, wardrobe, stash and rest animations at your place
    'modules/needs.lua',       -- hunger and thirst (uses the bag, so it comes after it)
    'modules/character.lua',   -- puts your saved character on you at spawn (before state.lua)
    'modules/menu.lua',        -- the shared on-screen menu, before the creator and the clothes
    'modules/creator.lua',     -- the creator menu, opened by character.lua when you have no character
    'modules/shells.lua',      -- going inside a shell (before places: the door menu uses it)
    'modules/walkins.lua',     -- walk-in places: real doors, the zone, the circles inside (before places: the door menu uses it)
    'modules/garages.lua',     -- parking, the depot, house garages (uses the menu, and the place keys)
    'modules/places.lua',      -- rent or buy places (after the clothes: it opens the wardrobe)
    'modules/clothes.lua',     -- clothing stores, barbers and wardrobes (uses the menu and the character)
    'modules/jobs.lua',        -- the job engine, job files come right after it
    'modules/jobs/courier.lua',
    'modules/jobs/pimp.lua',
    'modules/shop.lua',
    'modules/trunk.lua',
    'modules/death.lua',
    'modules/ipl.lua',
    'modules/state.lua',       -- state must stay last, it restores everything on spawn
}
