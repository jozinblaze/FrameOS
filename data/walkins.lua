-- walk-ins: places where you walk through a real door of the map (Auntie's house, Trevor's trailer, a house MLO)
-- instead of being moved into a shell. the interior is the game's own, so there is no private copy: everybody
-- can be inside at once. what makes it yours is the door lock and the zone.
--
--   the door    each place in data/places.lua has its door circle (the menu: rent, keys, lock). the REAL door objects
--               are listed here under doors. they are locked for everybody until the owner or a key holder unlocks
--               them from the circle. the owner and key holders can also open them for a few seconds with the doorbell (Y).
--   the zone    the floor plan seen from above (a polygon of corners) plus a floor and a ceiling. being inside the zone
--               counts as being at the place, so the stash, the wardrobe and the bed work from anywhere inside it.
--   the spots   stash (G), wardrobe (H) and rest (E): circles in the world, measured at the spot, no offsets.
--
-- A WALK-IN WITH NO ZONE IS OFF: the place stays door only, like before.
--
-- HOW TO FILL ONE IN (all of these are admin test commands, they need Config.testCommands):
--   1. stand at each corner of the inside and use  /zoneadd <place>   (the corners are drawn while you place them)
--      /zoneundo <place> removes the last corner, /zoneclear <place> starts over
--   2. stand at the stash, the wardrobe and the bed:  /walkspot <place> stash   (or wardrobe, or rest)
--   3. aim at a door (the crosshair on it) and use  /doorinfo  to see what it is, then  /doorsave <place>  to keep it.
--      a double door is two saves, one for each side. /doorclear <place> forgets them
--   if a circle does not show, stand there and use  /zoneinfo <place>: it says if it is the floor plan or the height
--   3b. outside the front door, /placedoor <place> saves where the door circle (the menu) should be, as x, y, z, h
--   4. /exportpresets writes exported_presets.lua in the FrameOS folder with a full block for each place.
--      paste the blocks below, replacing the empty one, and restart the resource.
--   <place> is the id in data/places.lua (aunt, trailer, ...).

Config.placeDoorOpenSeconds = 30     -- how long a door stays open after the owner lets somebody in with Y

Config.walkins = {
    apartment = {
        zone = { points = { { x = -1140.99, y = -1514.94 }, { x = -1146.13, y = -1508.51 }, { x = -1164.43, y = -1521.20 }, { x = -1159.22, y = -1528.56 } }, minZ = 2.7, maxZ = 14.1 },
        stash = { x = -1152.75, y = -1521.89, z = 10.64 },
        wardrobe = { x = -1153.12, y = -1516.49, z = 10.63 },
        rest = { x = -1144.82, y = -1514.86, z = 10.63 },
        doors = {
            { model = -607040053, x = -1149.71, y = -1521.09, z = 10.78 },
        },
    },
    aunt = {
        zone = { points = { { x = -7.73, y = -1443.31 }, { x = -20.46, y = -1443.08 }, { x = -19.70, y = -1428.78 }, { x = -15.74, y = -1426.56 }, { x = -8.81, y = -1426.48 }, { x = -7.75, y = -1430.65 } }, minZ = 29.1, maxZ = 34.2 },
        stash = { x = -17.06, y = -1430.36, z = 31.10 },
        wardrobe = { x = -18.45, y = -1438.90, z = 31.10 },
        rest = { x = -18.01, y = -1440.72, z = 31.10 },
        doors = { { model = 520341586, x = -14.87, y = -1441.18, z = 31.19 } },
    },
    hills = {
        -- maxZ is 82 on purpose: the wardrobe and the bed are upstairs (ped height 76.75). /zoneinfo hills shows your height and the limits
        zone = { points = { { x = -816.90, y = 189.37 }, { x = -814.86, y = 183.15 }, { x = -818.83, y = 181.39 }, { x = -819.17, y = 179.56 }, { x = -817.68, y = 175.63 }, { x = -814.04, y = 169.07 }, { x = -811.68, y = 162.76 }, { x = -809.45, y = 157.33 }, { x = -800.09, y = 161.07 }, { x = -802.38, y = 167.18 }, { x = -790.85, y = 170.99 }, { x = -792.09, y = 178.31 }, { x = -796.53, y = 190.13 }, { x = -805.81, y = 186.54 }, { x = -808.22, y = 192.71 } }, minZ = 70.0, maxZ = 82.0 },
        stash = { x = -804.81, y = 177.38, z = 72.83 },
        wardrobe = { x = -811.64, y = 175.17, z = 76.75 },
        rest = { x = -813.76, y = 179.81, z = 76.75 },
        doors = {
            { model = -1686014385, x = -816.11, y = 177.51, z = 72.83 },    -- the front double door
            { model = 159994461, x = -816.72, y = 179.10, z = 72.83 },
            { model = -1563640173, x = -806.28, y = 186.02, z = 72.62 },    -- from the garage into the house
            { model = 1245831483, x = -794.19, y = 182.57, z = 73.04 },     -- the back double doors
            { model = -1454760130, x = -793.39, y = 180.51, z = 73.04 },
            { model = 1245831483, x = -794.51, y = 178.01, z = 73.04 },
            { model = -1454760130, x = -796.57, y = 177.22, z = 73.04 },
        },
    },
    trailer = {
        zone = { points = { { x = 1964.61, y = 3810.25 }, { x = 1970.28, y = 3813.36 }, { x = 1972.22, y = 3810.58 }, { x = 1979.99, y = 3815.32 }, { x = 1978.24, y = 3817.96 }, { x = 1980.04, y = 3819.19 }, { x = 1977.33, y = 3824.00 }, { x = 1974.67, y = 3822.64 }, { x = 1971.73, y = 3827.07 }, { x = 1958.44, y = 3819.69 }, { x = 1961.72, y = 3815.06 } }, minZ = 30.9, maxZ = 36.6 },
        stash = { x = 1978.33, y = 3819.76, z = 33.54 },
        wardrobe = { x = 1969.30, y = 3814.53, z = 33.43 },
        rest = { x = 1974.38, y = 3820.39, z = 33.43 },
        doors = {
            { model = 132154435, x = 1972.77, y = 3815.37, z = 33.66 },
            { model = 67910261, x = 1972.22, y = 3824.23, z = 33.79 },
        },
    },
}

-- is the point inside a zone? points is a polygon seen from above, minZ and maxZ are the floor and the ceiling.
function Config.inZone(zone, x, y, z)
    if not zone or not zone.points or #zone.points < 3 then
        return false
    end
    if z and ((zone.minZ and z < zone.minZ) or (zone.maxZ and z > zone.maxZ)) then
        return false
    end
    local inside = false
    local pts = zone.points
    local j = #pts
    for i = 1, #pts do
        local a, b = pts[i], pts[j]
        if (a.y > y) ~= (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x then
            inside = not inside
        end
        j = i
    end
    return inside
end

-- the walk-in of a place, or nil if it has none (or no zone yet). both sides use this.
function Config.walkinOf(placeId)
    local w = Config.walkins[placeId]
    if w and w.zone and w.zone.points and #w.zone.points >= 3 and Config.places[placeId] then
        return w
    end
    return nil
end
