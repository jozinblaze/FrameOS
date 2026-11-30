-- garages: where your cars are kept. every car you own is either OUT (somewhere in the world) or stored in a garage.
--
--   public garages and depots (Config.garages below, from your qb-garages list)
--     kind      'public' = park a car, take your own cars out again, free. a car is only taken out of the garage it was parked in
--               'depot'  = a car that is OUT (left somewhere, lost, blown up) can be bought back here for Config.depotFee
--     category  what it takes: 'car' (cars, bikes), 'air', 'sea' or 'rig' (trucks and buses)
--     x, y, z   the circle: drive in and press E to park, or walk up and press E for the menu
--     spawns    where cars appear when you take them out (a spot has to be free)
--     blip      { sprite, color } the map icon, leave it out for no icon
--   gang and job garages are not here yet, they come with proper jobs and gangs.
--
--   place garages (Config.placeGarages): the driveway of a house, for the owner and key holders. only their own cars.
--     capacity  how many cars each person can park there
--     label     (optional) the name the menu and the help line show, for example label = 'Floyd\'s Garage'. without it: the place's name and 'garage'
--   measure one with /garagespot <place> circle  (stand at the driveway circle),  /garagespot <place> spawn  (stand where
--   a car should appear, facing the way it should face, as many times as you like), /garagespot <place> clear,
--   then /exportpresets and paste the block here. a place garage with no circle or no spawns is off.
--
-- cars saved in the game keep working: a car with no garage is simply OUT.

Config.depotFee = 250            -- buying a car back from a depot
Config.garagePublicMax = 10      -- how many cars each person can park in one public garage
Config.garageBlips = true        -- false hides all the public garage icons
Config.mycar = true              -- /mycar brings a car out anywhere. set false when garages are the only way (it is a test helper now)

-- the vehicle class numbers (GetVehicleClass) each category takes, same as qb-garages
local categories = {
    car = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 13, 18, 22 },
    air = { 15, 16 },
    sea = { 14 },
    rig = { 10, 11, 17, 19, 20 },
}
local categoryOfClass = {}
for name, list in pairs(categories) do
    for _, class in ipairs(list) do categoryOfClass[class] = name end
end
function Config.vehicleCategory(class)
    return categoryOfClass[class] or 'car'
end

Config.garages = {
    motelgarage = { label = 'Motel Parking', kind = 'public', category = 'car', x = 274.29, y = -334.15, z = 44.92, blip = { sprite = 357, color = 3 },
        spawns = { { x = 265.96, y = -332.30, z = 44.51, h = 250.68 } } },
    casinogarage = { label = 'Casino Parking', kind = 'public', category = 'car', x = 883.96, y = -4.71, z = 78.76, blip = { sprite = 357, color = 3 },
        spawns = { { x = 895.39, y = -4.75, z = 78.35, h = 146.85 } } },
    sapcounsel = { label = 'San Andreas Parking', kind = 'public', category = 'car', x = -330.01, y = -780.33, z = 33.96, blip = { sprite = 357, color = 3 },
        spawns = { { x = -341.57, y = -767.45, z = 33.56, h = 92.61 } } },
    spanishave = { label = 'Spanish Ave Parking', kind = 'public', category = 'car', x = -1160.86, y = -741.41, z = 19.63, blip = { sprite = 357, color = 3 },
        spawns = { { x = -1145.20, y = -745.42, z = 19.26, h = 108.22 } } },
    caears24 = { label = 'Caears 24 Parking', kind = 'public', category = 'car', x = 69.84, y = 12.60, z = 68.96, blip = { sprite = 357, color = 3 },
        spawns = { { x = 60.80, y = 17.54, z = 68.82, h = 339.70 } } },
    caears242 = { label = 'Caears 24 Parking', kind = 'public', category = 'car', x = -453.70, y = -786.78, z = 30.56, blip = { sprite = 357, color = 3 },
        spawns = { { x = -472.39, y = -787.71, z = 30.14, h = 180.52 } } },
    lagunapi = { label = 'Laguna Parking', kind = 'public', category = 'car', x = 364.37, y = 297.83, z = 103.49, blip = { sprite = 357, color = 3 },
        spawns = { { x = 375.09, y = 294.66, z = 102.86, h = 164.04 } } },
    airportp = { label = 'Airport Parking', kind = 'public', category = 'car', x = -773.12, y = -2033.04, z = 8.88, blip = { sprite = 357, color = 3 },
        spawns = { { x = -779.77, y = -2040.18, z = 8.47, h = 315.34 } } },
    beachp = { label = 'Beach Parking', kind = 'public', category = 'car', x = -1185.32, y = -1500.64, z = 4.38, blip = { sprite = 357, color = 3 },
        spawns = { { x = -1188.14, y = -1487.95, z = 3.97, h = 124.06 } } },
    themotorhotel = { label = 'The Motor Hotel Parking', kind = 'public', category = 'car', x = 1137.77, y = 2663.54, z = 37.90, blip = { sprite = 357, color = 3 },
        spawns = { { x = 1127.70, y = 2647.84, z = 37.58, h = 1.41 } } },
    liqourparking = { label = 'Liqour Parking', kind = 'public', category = 'car', x = 883.99, y = 3649.67, z = 32.87, blip = { sprite = 357, color = 3 },
        spawns = { { x = 898.38, y = 3649.41, z = 32.36, h = 90.75 } } },
    shoreparking = { label = 'Shore Parking', kind = 'public', category = 'car', x = 1737.03, y = 3718.88, z = 34.05, blip = { sprite = 357, color = 3 },
        spawns = { { x = 1725.40, y = 3716.78, z = 34.15, h = 20.54 } } },
    haanparking = { label = 'Bell Farms Parking', kind = 'public', category = 'car', x = 76.88, y = 6397.30, z = 31.23, blip = { sprite = 357, color = 3 },
        spawns = { { x = 62.15, y = 6403.41, z = 30.81, h = 211.38 } } },
    dumbogarage = { label = 'Dumbo Private Parking', kind = 'public', category = 'car', x = 165.75, y = -3227.20, z = 5.89, blip = { sprite = 357, color = 3 },
        spawns = { { x = 168.34, y = -3236.10, z = 5.43, h = 272.05 } } },
    pillboxgarage = { label = 'Pillbox Garage Parking', kind = 'public', category = 'car', x = 213.20, y = -796.05, z = 30.86, blip = { sprite = 357, color = 3 },
        spawns = { { x = 222.02, y = -804.19, z = 30.26, h = 248.19 }, { x = 223.93, y = -799.11, z = 30.25, h = 248.53 }, { x = 226.46, y = -794.33, z = 30.24, h = 248.29 }, { x = 232.33, y = -807.97, z = 30.02, h = 69.17 }, { x = 234.42, y = -802.76, z = 30.04, h = 67.20 } } },
    grapeseedgarage = { label = 'Grapeseed Parking', kind = 'public', category = 'car', x = 2552.68, y = 4671.80, z = 33.95, blip = { sprite = 357, color = 3 },
        spawns = { { x = 2550.17, y = 4681.96, z = 33.81, h = 17.05 } } },
    depotLot = { label = 'Depot Lot', kind = 'depot', category = 'car', x = 401.76, y = -1632.57, z = 29.29, blip = { sprite = 68, color = 3 },
        spawns = { { x = 396.55, y = -1643.93, z = 28.88, h = 321.91 } } },
    intairport = { label = 'Airport Hangar', kind = 'public', category = 'air', x = -979.06, y = -2995.48, z = 13.95, blip = { sprite = 360, color = 3 },
        spawns = { { x = -998.37, y = -2985.01, z = 13.95, h = 61.09 } } },
    higginsheli = { label = 'Higgins Helitours', kind = 'public', category = 'air', x = -722.15, y = -1472.79, z = 5.00, blip = { sprite = 360, color = 3 },
        spawns = { { x = -745.22, y = -1468.72, z = 5.39, h = 319.84 }, { x = -724.36, y = -1443.61, z = 5.39, h = 135.78 } } },
    airsshores = { label = 'Sandy Shores Hangar', kind = 'public', category = 'air', x = 1737.89, y = 3288.13, z = 41.14, blip = { sprite = 360, color = 3 },
        spawns = { { x = 1742.83, y = 3266.83, z = 41.24, h = 102.64 } } },
    airzancudo = { label = 'Fort Zancudo Hangar', kind = 'public', category = 'air', x = -1828.25, y = 2975.44, z = 32.81, blip = { sprite = 360, color = 3 },
        spawns = { { x = -1828.25, y = 2975.44, z = 32.81, h = 57.24 } } },
    airdepot = { label = 'Air Depot', kind = 'depot', category = 'air', x = -1270.01, y = -3377.53, z = 14.33, blip = { sprite = 359, color = 3 },
        spawns = { { x = -1270.01, y = -3377.53, z = 14.33, h = 329.25 } } },
    lsymc = { label = 'LSYMC Boathouse', kind = 'public', category = 'sea', x = -785.95, y = -1497.84, z = -0.09, blip = { sprite = 356, color = 3 },
        spawns = { { x = -796.64, y = -1502.60, z = -0.09, h = 111.49 } } },
    paleto = { label = 'Paleto Boathouse', kind = 'public', category = 'sea', x = -278.21, y = 6638.13, z = 7.55, blip = { sprite = 356, color = 3 },
        spawns = { { x = -289.20, y = 6637.96, z = 1.01, h = 45.50 } } },
    millars = { label = 'Millars Boathouse', kind = 'public', category = 'sea', x = 1298.56, y = 4212.42, z = 33.25, blip = { sprite = 356, color = 3 },
        spawns = { { x = 1297.82, y = 4209.61, z = 30.12, h = 253.50 } } },
    seadepot = { label = 'LSYMC Depot', kind = 'depot', category = 'sea', x = -742.95, y = -1407.58, z = 5.50, blip = { sprite = 356, color = 3 },
        spawns = { { x = -729.77, y = -1355.49, z = 1.19, h = 142.50 } } },
    rigdepot = { label = 'Big Rig Depot', kind = 'depot', category = 'rig', x = 2334.42, y = 3118.62, z = 48.20, blip = { sprite = 68, color = 2 },
        spawns = { { x = 2324.57, y = 3117.79, z = 48.21, h = 4.05 } } },
    dumborigparking = { label = 'Dumbo Big Rig Parking', kind = 'public', category = 'rig', x = 161.23, y = -3188.73, z = 5.97, blip = { sprite = 357, color = 2 },
        spawns = { { x = 167.00, y = -3203.89, z = 5.94, h = 271.27 } } },
    popsrigparking = { label = 'Pop\'s Big Rig Parking', kind = 'public', category = 'rig', x = 137.67, y = 6632.99, z = 31.67, blip = { sprite = 357, color = 2 },
        spawns = { { x = 127.69, y = 6605.84, z = 31.93, h = 223.67 } } },
    ronsrigparking = { label = 'Ron\'s Big Rig Parking', kind = 'public', category = 'rig', x = -2529.37, y = 2342.67, z = 33.06, blip = { sprite = 357, color = 2 },
        spawns = { { x = -2521.61, y = 2326.45, z = 33.13, h = 88.70 } } },
    ronsrigparking2 = { label = 'Ron\'s Big Rig Parking', kind = 'public', category = 'rig', x = 2561.67, y = 476.68, z = 108.49, blip = { sprite = 357, color = 2 },
        spawns = { { x = 2561.67, y = 476.68, z = 108.49, h = 177.86 } } },
    ronsrigparking3 = { label = 'Ron\'s Big Rig Parking', kind = 'public', category = 'rig', x = -41.24, y = -2550.63, z = 6.01, blip = { sprite = 357, color = 2 },
        spawns = { { x = -39.39, y = -2527.81, z = 6.08, h = 326.18 } } },
}

Config.placeGarages = {
    apartment = { x = -1150.85, y = -1519.26, z = 4.36, capacity = 2, spawns = { { x = -1156.67, y = -1518.42, z = 4.36, h = 30.8 }, { x = -1161.97, y = -1515.80, z = 4.24, h = 303.7 } } },
    aunt = { x = -25.38, y = -1426.73, z = 30.66, capacity = 2, spawns = { { x = -25.29, y = -1434.89, z = 30.65, h = 182.6 }, { x = -25.47, y = -1445.17, z = 30.65, h = 180.4 }, { x = -22.52, y = -1437.38, z = 30.65, h = 179.3 } } },
    hills = { x = -811.25, y = 187.62, z = 72.48, capacity = 2, spawns = { { x = -830.97, y = 168.05, z = 69.65, h = 154.4 }, { x = -824.08, y = 181.44, z = 71.68, h = 148.7 }, { x = -816.75, y = 158.29, z = 70.95, h = 90.1 } } },
    trailer = { x = 1967.07, y = 3821.27, z = 32.40, capacity = 2, spawns = { { x = 1975.93, y = 3826.59, z = 32.36, h = 297.2 }, { x = 1984.78, y = 3831.09, z = 32.42, h = 298.0 }, { x = 1984.51, y = 3821.54, z = 32.36, h = 354.4 } } },
}

-- a garage by its id: a public one by its name, a place garage as 'place:aunt'. nil if there is none.
function Config.garageOf(id)
    if type(id) ~= 'string' then return nil end
    local g = Config.garages[id]
    if g then
        return g, id
    end
    local placeId = id:match('^place:(.+)$')
    local p = placeId and Config.placeGarages[placeId]
    if p and p.x and p.spawns and #p.spawns > 0 and Config.places[placeId] then
        return { label = p.label or (Config.places[placeId].name .. ' garage'), kind = 'place', category = 'car', place = placeId,
            x = p.x, y = p.y, z = p.z, spawns = p.spawns, capacity = p.capacity or 2 }, id
    end
    return nil
end

