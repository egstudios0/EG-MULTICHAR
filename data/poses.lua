-- The ways to sit. clip: the quiet way, idles: small animations now and then, hold: something in the hand,
-- hip: how high the hips are above the seat, back: moves this one deeper into the seat
local TALK = 'timetable@reunited@ig_10'
local TV = 'timetable@jimmy@mics3_ig_15@'
local CHAIR = 'amb@prop_human_seat_chair@'

return {
    -- on a sofa
    lounge = { dict = 'anim@heists@heist_safehouse_intro@variations@male@tv', clip = 'tv_part_one_loop' },
    crossed = { dict = TALK, clip = 'base_amanda', idles = { { TALK, 'isthisthebest_amanda' }, { TALK, 'shouldntyouguys_amanda' } } },
    relaxed = { dict = TALK, clip = 'base_jimmy', idles = { { TALK, 'isthisthebest_jimmy' }, { TALK, 'shouldntyouguys_jimmy' } } },
    curled = { dict = TALK, clip = 'base_tracy', idles = { { TALK, 'isthisthebest_tracy' }, { TALK, 'shouldntyouguys_tracy' } }, back = 0.18 },
    stretched = { dict = TV, clip = 'mics3_15_base_jimmy', idles = { { TV, 'idle_a_jimmy' } }, hip = 0.15 },
    -- on a chair, a bench, a log
    chair = { dict = 'timetable@ron@ig_5_p3', clip = 'ig_5_p3_base', idles = { { 'timetable@ron@ig_5_p3', 'ig_5_p3_idle_a' } } },
    legs = { dict = CHAIR .. 'female@legs_crossed@base', clip = 'base', idles = { { CHAIR .. 'female@legs_crossed@idle_a', 'idle_a' } } },
    deck = { dict = 'amb@prop_human_seat_deckchair@male@base', clip = 'base', idles = { { 'amb@prop_human_seat_deckchair@male@idle_a', 'idle_a' } } },
    coffee = { dict = 'amb@prop_human_seat_chair_drink@male@generic@base', clip = 'base', hold = { model = 'p_amb_coffeecup_01', bone = 28422 },
        idles = { { 'amb@prop_human_seat_chair_drink@male@generic@idle_a', 'idle_a' }, { 'amb@prop_human_seat_chair_drink@male@generic@idle_a', 'idle_b' } } },
    -- on the ground
    picnic = { dict = 'amb@world_human_picnic@male@base', clip = 'base', idles = { { 'amb@world_human_picnic@male@idle_a', 'idle_a' }, { 'amb@world_human_picnic@male@idle_a', 'idle_b' } }, hip = 0.12 },
    knees = { dict = 'anim@heists@fleeca_bank@ig_7_jetski_owner', clip = 'owner_idle', hip = 0.13 },
}
