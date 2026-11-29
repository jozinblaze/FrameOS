-- shells: interiors that are not part of the map. a shell is a prop (a model from a shell resource, like the
-- k4mb1 ones) that the game spawns far away from the map; the place's door is only a prompt, and pressing E at
-- it takes you into the shell. every player who goes in is in their own private copy (a routing bucket), so two
-- people with room 5 never see each other, and nobody walks in without the door letting them in.
--
--   Config.shellOrigin   where shells are spawned (x, y, z). pick somewhere empty, shells are placed here one at a time.
--                        if you fall through the floor or see the ocean, change this.
--   Config.shells        each shell type: the prop model and four spots INSIDE it, measured from the shell's origin:
--                          enter     where you appear when you come in
--                          exit      the circle you press E at to leave
--                          stash     the circle you press G at for the stash
--                          wardrobe  the circle you press H at for the wardrobe
--                        each spot is { x, y, z, h } (h = which way you face when you come in).
--   a place uses a shell with  shell = 'name'  in data/places.lua (the motel rooms use 'motelroom').
--
-- A SHELL WITH NO model IS OFF: its places stay door only (stash and wardrobe at the door, like before).
--
-- HOW TO FILL ONE IN (the k4mb1 shell model names are in the shell resource you have):
--   1. /shellview <model>   spawns that shell and puts you inside it (admin test command)
--   2. walk to where you want to arrive and use  /shellsave enter ; do the same at the door  /shellsave exit ;
--      next to where the stash should be  /shellsave stash ; and  /shellsave wardrobe
--   3. /shellleave takes you back out
--   4. /exportpresets writes exported_presets.lua in the FrameOS folder with the four spots, paste them in below
-- the numbers are measured from the shell's origin, so they work wherever Config.shellOrigin is.

Config.shellOrigin = { x = 0.0, y = 0.0, z = -100.0 }

Config.shells = {
    motelroom = {
        model = '',        -- <- put the shell's model name here, for example 'shell_motel' (see the k4mb1 resource)
        enter    = { x = 0.0, y = 0.0, z = 1.0, h = 0.0 },
        exit     = { x = 0.0, y = 0.0, z = 1.0, h = 0.0 },
        stash    = { x = 0.0, y = 0.0, z = 1.0, h = 0.0 },
        wardrobe = { x = 0.0, y = 0.0, z = 1.0, h = 0.0 },
    },
}

-- the shell a place uses, or nil if it has none (or the shell has no model yet). both sides use this.
function Config.shellOf(placeId)
    local place = Config.places[placeId]
    local shell = place and place.shell and Config.shells[place.shell]
    if shell and shell.model and shell.model ~= '' then
        return shell
    end
    return nil
end
