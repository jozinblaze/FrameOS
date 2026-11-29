-- shells: interiors that are not part of the map. a shell is a prop (a model from a shell resource, like the
-- k4mb1 ones) that the game spawns far away from the map; the place's door is only a prompt, and pressing E at
-- it takes you into the shell. every player who goes in is in their own private copy (a routing bucket), so two
-- people with room 5 never see each other, and nobody walks in without the door letting them in.
--
--   Config.shellOrigin   where shells are spawned (x, y, z). pick somewhere empty, shells are placed here one at a time.
--                        if you fall through the floor or see the ocean, change this.
--   Config.shells        each shell type: the prop model and four spots INSIDE it, measured from the shell's origin:
--                          enter     where you appear when you come in (leave it out: you arrive at exit)
--                          exit      the circle you press E at to leave
--                          stash     the circle you press G at for the stash
--                          wardrobe  the circle you press H at for the wardrobe
--                          rest      the circle you press E at to rest and save (the bed). optional: with no rest spot,
--                                    Rest and save stays in the door menu. with one, it moves inside and leaves the door menu
--                        each spot is { x, y, z, h } (h = which way you face when you come in).
--   a place uses a shell with  shell = 'name'  in data/places.lua (the motel rooms use 'motelroom').
--
-- A SHELL WITH NO model IS OFF: its places stay door only (stash and wardrobe at the door, like before).
--
-- HOW TO FILL ONE IN (the k4mb1 shell model names are in the shell resource you have):
--   1. /shellview <model>   spawns that shell and puts you at its door inside it (admin test command). data/shellcatalog.lua
--      knows the door of the k4mb1 and qb-interior shells; for any other model you are put in the middle of it
--   2. at the door use  /shellsave exit  (enter is optional, it defaults to exit) ; at the bed  /shellsave rest ;
--      next to where the stash should be  /shellsave stash ; and  /shellsave wardrobe
--   3. /shellleave takes you back out
--   4. /exportpresets writes exported_presets.lua in the FrameOS folder with the four spots, paste them in below
-- the numbers are measured from the shell's origin, so they work wherever Config.shellOrigin is.

Config.shellOrigin = { x = 0.0, y = 0.0, z = -100.0 }

Config.shells = {
    motelroom = {
        model = 'standardmotel_shell',
        -- enter is left out on purpose: a single door shell arrives at the same spot it leaves from (exit).
        -- put enter = { x, y, z, h } here only if you want to arrive somewhere else than the door.
        exit = { x = -0.47, y = -2.45, z = -0.57, h = 94.5 },
        stash = { x = 1.49, y = -2.64, z = -0.57, h = 178.5 },
        wardrobe = { x = 1.26, y = 2.55, z = -0.57, h = 358.3 },
        rest = { x = -0.47, y = 1.23, z = -0.57, h = 173.6 },   -- <- stand at the bed, /shellsave rest, paste it here
    },
}

-- the door spot of a shell model: your own saved one first (/shellsave exit), then data/shellcatalog.lua, else nil.
function Config.shellDoor(model)
    local c = Config.shellCatalog and Config.shellCatalog[model]
    return c
end

-- the shell a place uses, or nil if it has none (or the shell has no model yet). both sides use this.
-- enter defaults to exit, and exit defaults to the catalog spot for that model.
function Config.shellOf(placeId)
    local place = Config.places[placeId]
    local shell = place and place.shell and Config.shells[place.shell]
    if shell and shell.model and shell.model ~= '' then
        local exit = shell.exit or Config.shellDoor(shell.model) or { x = 0.0, y = 0.0, z = 2.0, h = 0.0 }
        return {
            model = shell.model, exit = exit, enter = shell.enter or exit,
            stash = shell.stash or exit, wardrobe = shell.wardrobe or exit, rest = shell.rest,
        }
    end
    return nil
end
