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
--   4. /exportpresets writes exported_presets.lua in the FrameOS folder with a full block for each place.
--      paste the blocks below, replacing the empty one, and restart the resource.
--   <place> is the id in data/places.lua (aunt, trailer, ...).

Config.placeDoorOpenSeconds = 30     -- how long a door stays open after the owner lets somebody in with Y

Config.walkins = {
    -- aunt = {
    --     zone = { points = { { x = 0.0, y = 0.0 }, { x = 5.0, y = 0.0 }, { x = 5.0, y = 5.0 } }, minZ = 30.0, maxZ = 36.0 },
    --     stash    = { x = 0.0, y = 0.0, z = 31.0 },
    --     wardrobe = { x = 0.0, y = 0.0, z = 31.0 },
    --     rest     = { x = 0.0, y = 0.0, z = 31.0 },
    --     doors = { { model = 123456789, x = 0.0, y = 0.0, z = 31.0 } },
    -- },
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
