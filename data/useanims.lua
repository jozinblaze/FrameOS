-- use animations: what you hold and how you hold it when you eat or drink (modules/needs.lua).
-- every food or drink uses the entry for its item name if there is one, else the default for its kind ('eat' or 'drink').
-- you can eat and drink in a vehicle too: the animation only moves the upper body (flag 49), so you can still drive.
--
--   dict, anim   the animation (several items can share one)
--   prop         the model you hold (nothing if you leave it out)
--   bone         the bone it is attached to: 18905 the left hand (what these numbers use), 28422 the right hand
--   pos          { x, y, z }   how far from the bone, in meters
--   rot          { x, y, z }   how it is turned, in degrees
--   time         how long it takes in ms (default Config.needs.useTime)
--
-- THE NUMBERS BELOW ARE FIRST GUESSES. fit a prop in game, live:
--   /propfit <item>                          puts the prop in your hand with the numbers you have now
--   /propfit <item> x y z rx ry rz           same with new numbers (try again until it looks right)
--   /propfit stop                            puts it away
-- /exportpresets writes the numbers you ended up with, paste them over the entry here.

Config.useAnims = {
    default_eat   = { dict = 'mp_player_inteat@burger', anim = 'mp_player_int_eat_burger',
                      prop = 'prop_cs_burger_01', bone = 18905, pos = {0.13, 0.05, 0.02}, rot = {-50.0, 16.0, 60.0} },
    default_drink = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                      prop = 'prop_ld_flow_bottle', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },

    burger       = { dict = 'mp_player_inteat@burger', anim = 'mp_player_int_eat_burger',
                     prop = 'prop_cs_burger_01', bone = 18905, pos = {0.13, 0.05, 0.02}, rot = {-50.0, 16.0, 60.0} },
    cluckin_meal = { dict = 'mp_player_inteat@burger', anim = 'mp_player_int_eat_burger',
                     prop = 'prop_cs_burger_01', bone = 18905, pos = {0.13, 0.05, 0.02}, rot = {-50.0, 16.0, 60.0} },
    sandwich     = { dict = 'mp_player_inteat@burger', anim = 'mp_player_int_eat_burger',
                     prop = 'prop_sandwich_01', bone = 18905, pos = {0.13, 0.05, 0.02}, rot = {-50.0, 16.0, 60.0} },
    candy_bar    = { dict = 'mp_player_inteat@burger', anim = 'mp_player_int_eat_burger',
                     prop = 'prop_choc_ego', bone = 18905, pos = {0.13, 0.05, 0.02}, rot = {-50.0, 16.0, 60.0} },

    water        = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'prop_ld_flow_bottle', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },
    ecola        = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'prop_ecola_can', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },
    sprunk       = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'prop_ld_can_01', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },
    coffee       = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'p_amb_coffeecup_01', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },
    pisswasser   = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'prop_amb_beer_bottle', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },

    -- whiskey and vodka are the same as the pisswasser for now (the bottle shapes did not sit right yet).
    -- what was tried, to pick up later:
    --   whiskey: dict 'amb@world_human_drinking@coffee@male@idle_a', anim 'idle_c', prop 'prop_drink_whisky', bone 28422, pos {0.01, -0.01, -0.06}, rot {0, 0, 0}
    --   vodka:   prop 'prop_vodka_bottle', bone 18905, pos {0.00, -0.26, 0.10}, rot {240.0, -60.0, 0.0}
    whiskey      = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'prop_amb_beer_bottle', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },
    vodka        = { dict = 'mp_player_intdrink', anim = 'loop_bottle',
                     prop = 'prop_amb_beer_bottle', bone = 18905, pos = {0.12, 0.008, 0.03}, rot = {240.0, -60.0, 0.0} },
}
