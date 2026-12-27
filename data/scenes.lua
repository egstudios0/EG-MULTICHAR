-- The places. Every scene has an anchor (x, y, z, heading) and everything else is measured from it, in meters:
--   x is to the right, y is forward, turn is added to the direction of the anchor (counter-clockwise).
-- indoor: the anchor stands inside a house of the game. floor: how far the floor is below the anchor
-- slots:  the three seats, from left to right on the screen. x, y is where the hips are, turn where the knees point.
--         The height of the seat is found in the game, z moves the character up or down.
-- intro:  where the camera starts when the place opens, then it travels to the chosen character in `time` milliseconds
-- shots:  one for every seat. angle: 0 is straight in front of the character, above 0 is on his left hand side.
--         distance, height above the floor, look: the height the camera looks at, side: moves the character to the right
-- sway:   how many degrees the camera wanders around the character. arc: how wide it swings from one character to the next
-- props:  things that stand around. Models the game does not have are left out on their own. rise: height of its centre,
--         settle: on a slope, sinks until nothing within this many meters is in the air, burns: nobody can touch it
-- fire:   the light of a campfire. light: a soft lamp beside the camera (r, g, b, strength)
local pose = require 'data.poses'

-- him: the way a man sits, her: the way a woman sits
local function slot(x, y, turn, him, her, z)
    return { x = x, y = y, turn = turn, him = him, her = her or him, z = z or 0.0 }
end

return {
    {   -- the living room of the villa in Rockford Hills
        name = 'villa', accent = '#ffd3a1', at = vec4(-802.3, 175.0, 72.84, 0.0), indoor = true, floor = -1.0, time = { 21, 10 }, weather = 'CLEAR',
        intro = { from = { 0.6, 3.1, 1.75 }, look = { -1.4, -2.6, 0.75 }, fov = 58.0, time = 5200 }, sway = 4.0, arc = 0.35,
        light = { 255, 214, 170, 1.5 },
        slots = { slot(-0.95, -4.22, -69.0, pose.stretched), slot(-1.62, -3.22, -69.0, pose.lounge, pose.crossed), slot(-2.08, -2.2, -69.0, pose.relaxed, pose.curled) },
        shots = {
            { angle = 14.0, distance = 3.0, height = 1.15, look = 0.95, fov = 40.0, side = 0.45 },
            { angle = 38.0, distance = 2.7, height = 1.25, look = 1.05, fov = 42.0, side = 0.45 },
            { angle = -32.0, distance = 2.7, height = 0.95, look = 1.05, fov = 40.0, side = 0.42 },
        },
    },
    {   -- a clearing in the forest of Paleto
        name = 'camp', accent = '#ff9a4a', at = vec4(-725.0, 5407.0, 49.5, 225.0), time = { 21, 20 }, weather = 'CLEAR',
        intro = { from = { -5.2, 3.6, 3.4 }, look = { 0.0, -0.4, 0.6 }, fov = 55.0, time = 6500 }, sway = 9.0, arc = 0.6,
        fire = { x = 0.0, y = -0.15 }, light = { 255, 170, 110, 0.35 },
        slots = { slot(1.75, -0.55, 66.0, pose.coffee, pose.crossed), slot(0.35, -1.75, 4.0, pose.chair, pose.legs), slot(-1.65, -0.6, -62.0, pose.picnic, pose.knees) },
        shots = {
            { angle = -30.0, distance = 3.1, height = 0.95, look = 0.85, fov = 40.0, side = 0.45 },
            { angle = 24.0, distance = 3.4, height = 1.25, look = 0.75, fov = 42.0, side = 0.45 },
            { angle = 34.0, distance = 3.0, height = 1.15, look = 0.45, fov = 42.0, side = 0.45 },
        },
        props = {
            { 'prop_beach_fire', x = 0.0, y = -0.15, settle = 0.35, z = -0.06, burns = true },
            { 'prop_tree_log_02', x = 0.2, y = -1.85, turn = 0.0, settle = 0.5 },
            { 'prop_skid_chair_01', x = 1.75, y = -0.55, turn = 246.0 },
            { 'prop_skid_tent_01b', x = 3.0, y = -3.6, turn = 215.0, rise = 0.6 },
            { 'prop_skid_tent_03', x = -2.9, y = -3.7, turn = 150.0, rise = 0.6 },
            { 'prop_coolbox_01', x = 2.55, y = -1.0, turn = 30.0 },
            { 'prop_michael_backpack', x = -2.35, y = -1.2, turn = 40.0 },
            { 'prop_acc_guitar_01', x = -0.75, y = -1.55, turn = 185.0, tilt = 12.0 },
            { 'prop_skid_sleepbag_1', x = -1.62, y = -0.62, turn = 28.0 },
        },
    },
    {   -- the glass house in Vinewood Hills
        name = 'hills', accent = '#ff8f8f', at = vec4(1.0, 527.0, 174.63, 0.0), indoor = true, floor = -1.01, time = { 20, 5 }, weather = 'EXTRASUNNY',
        intro = { from = { 4.2, 0.9, 1.95 }, look = { -0.4, 0.2, 0.75 }, fov = 60.0, time = 5200 }, sway = 5.0, arc = 0.25,
        light = { 255, 206, 190, 1.3 },
        slots = { slot(0.9, -0.86, -30.5, pose.lounge, pose.crossed), slot(-0.17, -0.3, -30.5, pose.relaxed, pose.curled), slot(-0.5, 1.78, -119.5, pose.coffee, pose.legs) },
        shots = {
            { angle = 58.0, distance = 2.7, height = 1.2, look = 1.0, fov = 44.0, side = 0.5 },
            { angle = 2.0, distance = 2.9, height = 1.05, look = 0.95, fov = 40.0, side = 0.45 },
            { angle = 14.0, distance = 2.8, height = 1.3, look = 1.0, fov = 42.0, side = 0.45 },
        },
    },
    {   -- an old couch at the end of the street
        name = 'grove', accent = '#ffb067', at = vec4(105.0, -1940.0, 20.8, 45.0), time = { 18, 50 }, weather = 'EXTRASUNNY', light = { 255, 200, 150, 1.4 },
        intro = { from = { 3.6, 6.5, 0.35 }, look = { 0.0, 0.0, 0.9 }, fov = 48.0, time = 4800 }, sway = 4.0, arc = 0.3,
        slots = { slot(0.45, 0.08, 0.0, pose.relaxed, pose.crossed), slot(-0.42, 0.08, 0.0, pose.chair, pose.legs), slot(-2.1, 0.55, -30.0, pose.lounge, pose.crossed) },
        shots = {
            { angle = -24.0, distance = 3.2, height = 0.65, look = 0.85, fov = 40.0, side = 0.45 },
            { angle = 18.0, distance = 3.1, height = 1.2, look = 0.85, fov = 40.0, side = 0.45 },
            { angle = 34.0, distance = 3.2, height = 0.8, look = 0.9, fov = 40.0, side = 0.45 },
        },
        props = {
            { 'prop_couch_01', x = 0.0, y = 0.0, turn = 180.0 },
            { 'prop_skid_chair_03', x = -2.1, y = 0.55, turn = 150.0 },
            { 'prop_crate_11a', x = -1.35, y = 0.55, turn = 12.0 },
            { 'prop_ghettoblast_02', x = -1.35, y = 0.55, turn = 170.0, z = 0.4 },
            { 'prop_bbq_5', x = 2.6, y = -0.7, turn = 205.0 },
            { 'prop_bskball_01', x = 0.95, y = 1.05 },
        },
        cars = { { 'voodoo', x = -0.6, y = -3.6, turn = 78.0, color = 64 } },
    },
    {   -- the end of the pier, the sun goes down behind them
        name = 'pier', accent = '#ff9d86', at = vec4(-1850.1, -1231.8, 13.0, 270.0), time = { 19, 45 }, weather = 'EXTRASUNNY',
        intro = { from = { -7.0, 9.0, 4.5 }, look = { 0.0, 0.0, 0.9 }, fov = 50.0, time = 6000 }, sway = 5.0, arc = 0.4,
        light = { 255, 196, 160, 2.6 },
        slots = { slot(1.7, 0.35, 22.0, pose.coffee, pose.legs), slot(0.0, 0.0, 0.0, pose.chair, pose.crossed), slot(-1.7, 0.35, -22.0, pose.deck, pose.legs) },
        shots = {
            { angle = -38.0, distance = 3.1, height = 1.3, look = 0.95, fov = 40.0, side = 0.45 },
            { angle = 12.0, distance = 3.3, height = 0.7, look = 0.9, fov = 40.0, side = 0.45 },
            { angle = 40.0, distance = 3.1, height = 1.05, look = 0.9, fov = 40.0, side = 0.45 },
        },
        props = {
            { 'prop_skid_chair_02', x = 1.7, y = 0.35, turn = 202.0 },
            { 'prop_skid_chair_01', x = 0.0, y = 0.0, turn = 180.0 },
            { 'prop_old_deck_chair', x = -1.7, y = 0.35, turn = 158.0 },
            { 'prop_coolbox_01', x = 0.85, y = 0.15, turn = 80.0 },
            { 'prop_boombox_01', x = -0.85, y = 0.1, turn = 190.0 },
            { 'prop_fishing_rod_01', x = 0.55, y = -0.75, turn = 200.0 },
        },
    },
}
