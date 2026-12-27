-- START HERE. This is the only file you have to look at to run the script.
-- The places are in data/scenes.lua, move them inside the game with /charscene
return {
    -- Language: a file name of the locales folder without .json. Ready: en, tr, de, es, fr, pt
    -- Your own language: copy locales/en.json, translate it and write its name here
    language = 'en',

    -- What your server uses: 'auto', 'qbx' (qbx_core), 'qb' (qb-core) or 'esx' (es_extended, ESX Legacy)
    framework = 'auto',

    server = 'Los Angeles',     -- the name in the top left corner

    -- ---- The screen ----

    -- Which place opens first: 'last' (the one the player chose last), 'random', or a name from data/scenes.lua
    first = 'last',

    -- How solid the characters are, 0 (gone) to 255 (solid)
    alpha = {
        chosen = 255,
        other = 90,             -- the characters that are not chosen
        empty = 55,             -- an empty place that is not chosen
        emptyChosen = 150,      -- an empty place that is chosen
    },

    -- ---- The characters ----

    -- How many characters a player may have. Qbox has its own setting for this in qbx_core/config/server.lua
    amount = 3,
    amountFor = {
        -- ['license:0123456789abcdef'] = 5,
    },

    delete = true,              -- players may delete their own characters

    birth = { oldest = 1930, youngest = 2006 }, -- years a new character can be born in

    badWords = {},              -- not allowed in a name, in lower case

    -- ---- Waking up ----

    spawn = {
        -- 'last': straight to the place where the character went to sleep. 'menu': the spawn menu of the framework
        existing = 'last',
        -- 'sky': the camera rises into the clouds, crosses the map and comes down on the character. 'fade': a short black screen
        arrival = 'sky',
        -- Where a new character wakes up: vec4(x, y, z, heading), or false for the place of the framework
        new = false,
        -- New characters choose an apartment first, when an apartment script runs (Qbox and QBCore)
        apartment = true,
    },

    -- ---- Commands ----

    editor = { command = 'charscene', group = 'group.admin' },  -- moves the places inside the game
    -- Back to the character screen. Only for QBCore and ESX, Qbox has /logout. group = false: everyone may use it
    logout = { command = 'relog', group = 'group.admin' },

    -- ---- Only for ESX ----

    esx = {
        prefix = 'char',            -- the same as Config.Prefix of esx_multicharacter, so characters you already have stay
        dateFormat = 'DD/MM/YYYY',  -- the same as in esx_identity: 'DD/MM/YYYY', 'MM/DD/YYYY' or 'YYYY/MM/DD'
        height = 180,               -- ESX saves a height, the screen does not ask for it
    },
}
