-- The way of the player: choose, create, delete, play.
local person = require 'shared.person'
local MEMORY = 'eg_multichar_scene'     -- the place the player chose last

local list, amount = {}, 1              -- the characters and how many the player may have
local page, pick = 0, 1                 -- three seats are shown at once
local place                             -- name of the scene
local open, busy, ready = false, false, false
local cursor = { x = 0.5, y = 0.5 }

local function UI(action, data) SendNUIMessage({ action = action, data = data }) end
UIEvent = UI

RegisterNUICallback('ready', function(_, done)
    ready = true
    done(lib.getLocales())
end)

-- ---- What the page shows ----

local function index() return page * 3 + pick end
local function pages() return math.ceil(math.max(amount, #list, 1) / 3) end

local function onSeats()
    local result = {}
    for i = 1, 3 do result[i] = list[page * 3 + i] end
    return result
end

local function send()
    local slots, scenes = {}, {}
    for i = 1, 3 do
        local number = page * 3 + i
        local character = list[number]
        if character then
            slots[i] = {}
            for key, value in pairs(character) do if key ~= 'at' then slots[i][key] = value end end
            slots[i].zone = Arrival.zone(character.at)
        else
            slots[i] = { empty = true, locked = number > amount }
        end
    end
    for i, scene in ipairs(Stage.scenes) do scenes[i] = { name = scene.name, accent = scene.accent } end
    UI('open', { slots = slots, pick = pick, page = page, pages = pages(), scene = place, scenes = scenes, server = Config.server,
        delete = Config.delete, birth = Config.birth, form = Bridge.form, nations = Bridge.form.nation and require 'data.nationalities' or {}, now = GetCloudTimeAsInt() })
end

-- The cursor of the game can get lost while a place is loaded. Giving the page the focus anew brings it back
local function focus()
    SetNuiFocus(false, false)
    Wait(0)
    if not open then return end
    SetNuiFocus(true, true)
    SetCursorLocation(cursor.x, cursor.y)
end

local function moveTags(mine)
    CreateThread(function()
        while open == mine do
            UI('tags', Stage.tags())
            Wait(33)
        end
    end)
end

-- ---- Opening and closing ----

local function firstPlace()
    if Config.first == 'random' then return Stage.scenes[math.random(#Stage.scenes)].name end
    local name = Config.first == 'last' and GetResourceKvpString(MEMORY) or Config.first
    return Stage.find(name) and name or Stage.scenes[1].name
end

local function load()
    Clothes.forget()
    list, amount = Bridge.characters()
    amount = math.max(amount, #list)
end

-- Black screen, the next place, picture
local function change(out, back)
    Stage.prepare(place)
    Arrival.fade(true, out)
    Stage.open(place, onSeats(), pick)
    if back then back() end
    focus()
    Stage.intro()
    Arrival.fade(false, 450)
end

function OpenSelection()
    if open or Bridge.problem() then return end
    local mine = {}
    open, busy, page, pick = mine, true, 0, 1
    DoScreenFadeOut(0)
    Bridge.weather(false)
    LocalPlayer.state:set('laMenu', true, false)
    DisplayRadar(false)
    place = firstPlace()
    Stage.prepare(place)
    NetworkStartSoloTutorialSession()
    local limit = GetGameTimer() + 5000
    while not NetworkIsInTutorialSession() and GetGameTimer() < limit do Wait(0) end
    for name, data in pairs(lib.callback.await('eg-multichar:placed', false) or {}) do Stage.place(name, data) end
    load()
    local ok, problem = pcall(Stage.open, place, onSeats(), pick)
    if not ok then lib.print.error(problem) end
    limit = GetGameTimer() + 15000
    while not ready and GetGameTimer() < limit do Wait(50) end
    send()
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    CreateThread(function() -- nobody dies while choosing
        while open == mine do SetEntityInvincible(PlayerPedId(), true) Wait(250) end
    end)
    moveTags(mine)
    focus()
    Stage.intro()
    Arrival.fade(false, 1000)
    busy = false
end

-- The screen is over, the picture is black
local function leave()
    open = false
    SetNuiFocus(false, false)
    UI('close')
    Arrival.fade(true, 350)
    Stage.close()
    Bridge.weather(true)
end

local function comeBack(problem)
    Arrival.cancel()
    OpenSelection()
    UI('failed', problem)
end

local function play()
    local character = list[index()]
    UI('leaving')
    Stage.choose(pick, true)
    Wait(700)
    leave()
    if Bridge.hasMenu(false) then
        if not Bridge.load(character.id) then return comeBack(locale('error.general')) end
        Bridge.wear(character)
        LocalPlayer.state:set('laMenu', nil, false)
        return Bridge.openMenu(character, false)
    end
    Arrival.rise() -- the character loads while the camera goes up
    if not Bridge.load(character.id) then return comeBack(locale('error.general')) end
    Bridge.wear(character)
    Stage.hidePlayer()
    Arrival.fall(Bridge.lastPlace(character), character, false)
end

local function create(new)
    UI('leaving')
    Arrival.fade(true, 500)
    local made = Bridge.create(new)
    if not made then
        UI('failed', locale('error.create'))
        focus()
        return Arrival.fade(false, 500)
    end
    leave()
    Bridge.wear({ gender = new.gender })
    if Bridge.hasMenu(true) then
        LocalPlayer.state:set('laMenu', nil, false)
        return Bridge.openMenu(made, true)
    end
    Arrival.first(new)
end

-- ---- Buttons ----

---Every button waits until the last one is done. The page gets { ok, error }
---@param run fun(data: table): table?
local function button(name, run)
    RegisterNUICallback(name, function(data, done)
        if busy or not open then return done({ ok = false }) end
        busy = true
        local ok, result = pcall(run, data)
        busy = false
        if not ok then
            lib.print.error(result)
            result = { ok = false, error = locale('error.general') }
        end
        done(result or { ok = true })
    end)
end

---The page gets its answer at once, because it is closed when `run` is done
local function start(run)
    busy = true
    CreateThread(function() -- a thread gets no arguments of its own
        local ok, problem = pcall(run)
        busy = false
        if ok then return end
        lib.print.error(problem)
        Arrival.cancel()
        if open then -- still on the screen: show it again
            UI('failed', locale('error.general'))
            focus()
        else
            Stage.freePlayer()
        end
        DoScreenFadeIn(500)
    end)
end

button('choose', function(data)
    local seat = math.floor(tonumber(data.slot) or 0)
    if seat < 1 or seat > 3 then return end
    pick = seat
    Stage.choose(pick, false)
end)

button('page', function(data)
    page = (page + (data.step == -1 and -1 or 1)) % pages()
    pick = 1
    change(200, send)
end)

button('scene', function(data)
    if not Stage.find(data.name) or data.name == place then return end
    place = data.name
    SetResourceKvp(MEMORY, place)
    change(200, function() UI('scene', place) end)
end)

-- The form is open: the others leave and the stranger changes with the choice
button('draft', function(data)
    if not data.open then return Stage.choose(pick, false) end
    if list[index()] or index() > amount then return { ok = false } end
    if data.gender ~= nil then Stage.show(pick, nil, data.gender == 1 and 1 or 0) end
    Stage.choose(pick, true)
end)

button('delete', function(data)
    local character = list[index()]
    if not Config.delete or not character or character.id ~= data.id then return { ok = false } end
    if not Bridge.delete(character.id) then return { ok = false, error = locale('error.delete') } end
    load()
    page, pick = math.min(page, pages() - 1), 1
    change(250, send)
end)

RegisterNUICallback('create', function(data, done)
    if busy or not open or list[index()] or index() > amount then return done({ ok = false }) end
    local new, problem = person(data, Bridge.form)
    if not new then return done({ ok = false, error = locale(problem) }) end
    done({ ok = true })
    start(function() create(new) end)
end)

RegisterNUICallback('play', function(_, done)
    done({ ok = true })
    if not busy and open and list[index()] then start(play) end
end)

RegisterNUICallback('mouse', function(data, done)
    cursor.x, cursor.y = tonumber(data.x) or 0.5, tonumber(data.y) or 0.5
    Stage.look(cursor.x * 2.0 - 1.0, cursor.y * 2.0 - 1.0)
    done({})
end)

-- ---- When the screen opens ----

Bridge.onLogout(function() OpenSelection() end)

CreateThread(function()
    if Bridge.problem() then return end
    while not NetworkIsSessionStarted() do Wait(0) end
    pcall(function() exports.spawnmanager:setAutoSpawn(false) end)
    if LocalPlayer.state.isLoggedIn then return end -- the script was restarted while playing
    if Bridge.framework == 'esx' and exports.es_extended:getSharedObject().PlayerLoaded then return end
    Wait(250)
    OpenSelection()
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= cache.resource or not Stage.isOpen() then return end
    Stage.close()
    Stage.freePlayer()
    Bridge.weather(true)
    LocalPlayer.state:set('laMenu', nil, false)
    DoScreenFadeIn(0)
end)
