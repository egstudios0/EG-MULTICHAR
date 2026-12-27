-- Opens, changes and closes the places. The parts of it are in client/modules.
local World = require 'client.modules.world'
local Things = require 'client.modules.things'
local People = require 'client.modules.people'
local Camera = require 'client.modules.camera'
Stage = { scenes = require 'data.scenes', tags = People.tags, look = Camera.mouse, isOpen = Camera.isOpen, show = People.show }

local running = 0       -- grows with every place, so the loops of the last one stop
local chosen = 1
local pinned = {}       -- houses that stay loaded while the screen is open
local warm = false

---@return table? scene, integer? index
function Stage.find(name)
    for i, scene in ipairs(Stage.scenes) do if scene.name == name then return scene, i end end
end

function Stage.current() return World.scene end

---Moves a place to where the admin put it. Without data it goes back to where the script had it
function Stage.place(name, data)
    local scene = Stage.find(name)
    if not scene then return end
    if not scene.original then
        scene.original = { at = scene.at, slots = {} }
        for i, slot in ipairs(scene.slots) do scene.original.slots[i] = { x = slot.x, y = slot.y, z = slot.z, turn = slot.turn } end
    end
    local from = data and data.slots or scene.original.slots
    scene.at = data and vec4(data.x, data.y, data.z, data.h) or scene.original.at
    for i, slot in ipairs(scene.slots) do
        for key, value in pairs(from[i] or {}) do slot[key] = value + 0.0 end
    end
end

-- ---- Being fast: everything is asked for before it is needed ----

local function request(kind, name)
    if kind == 'dict' then
        if DoesAnimDictExist(name) then RequestAnimDict(name) end
    elseif IsModelInCdimage(name) then RequestModel(name) end
end
local function release(kind, name)
    if kind == 'dict' then RemoveAnimDict(name) else SetModelAsNoLongerNeeded(name) end
end

---Call it while the last place is still on the screen
function Stage.prepare(name)
    local scene = Stage.find(name)
    if scene then World.needs(scene, request) end
end

-- The other places load in the background while the player looks at the first one
local function warmUp()
    if warm then return end
    warm = true
    CreateThread(function()
        Wait(2500)
        for _, scene in ipairs(Stage.scenes) do
            if not warm then return end
            World.needs(scene, request)
            Wait(400)
        end
    end)
end

local function coolDown()
    warm = false
    for _, scene in ipairs(Stage.scenes) do World.needs(scene, release) end
    for interior in pairs(pinned) do UnpinInterior(interior) end
    pinned = {}
end

-- ---- Loading the map ----

-- The player stands still and unseen in the same place, so the game loads the map there
function Stage.hidePlayer()
    local ped = PlayerPedId()
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    return ped
end

function Stage.freePlayer()
    local ped = PlayerPedId()
    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    SetEntityInvincible(ped, false)
    FreezeEntityPosition(ped, false)
end

local function loadHouse(scene, ped)
    local at = scene.at
    local interior = GetInteriorAtCoords(at.x, at.y, at.z)
    if interior == 0 then return end
    PinInteriorInMemory(interior)
    World.wait(5000, function() return IsInteriorReady(interior) and GetRoomKeyFromEntity(ped) ~= 0 end)
    scene.interior, scene.room = interior, GetRoomKeyFromEntity(ped)
    -- The furniture comes last: wait until something stands under all three characters
    World.wait(pinned[interior] and 600 or 2500, function()
        for _, slot in ipairs(scene.slots) do
            local x, y = World.at(slot.x, slot.y)
            local floor = World.ground(x, y)
            if World.surface(x, y, floor) - floor < 0.25 then return false end
        end
        return true
    end)
    if not pinned[interior] then Wait(250) end
    pinned[interior] = true
end

local function loadMap(scene)
    local at, ped = scene.at, Stage.hidePlayer()
    local x, y = World.at(0.0, scene.indoor and 0.0 or 9.0)
    SetEntityCoordsNoOffset(ped, x, y, at.z + (scene.indoor and 0.0 or 1.0), false, false, false)
    Camera.open() -- first, because the game loads the furniture of a house only where the camera looks
    SetFocusPosAndVel(at.x, at.y, at.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(at.x, at.y, at.z)
    if scene.indoor then return loadHouse(scene, ped) end
    NewLoadSceneStartSphere(at.x, at.y, at.z, 45.0, 0)
    World.wait(5000, World.isLoaded)
    World.wait(900, IsNewLoadSceneLoaded)
    NewLoadSceneStop()
end

local function setSky(scene)
    local at = scene.at
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    SetWeatherTypeNowPersist(scene.weather)
    ClearAreaOfPeds(at.x, at.y, at.z, 30.0, 0)
    ClearAreaOfVehicles(at.x, at.y, at.z, 12.0, false, false, false, false, false)
end

-- ---- While a place is open ----

local function quietFrame(scene)
    HideHudAndRadarThisFrame()
    DisableAllControlActions(0)
    SetVehicleDensityMultiplierThisFrame(0.0)
    SetPedDensityMultiplierThisFrame(0.0)
    SetScenarioPedDensityMultiplierThisFrame(0.0, 0.0)
    SetRandomVehicleDensityMultiplierThisFrame(0.0)
    SetParkedVehicleDensityMultiplierThisFrame(0.0)
    NetworkOverrideClockTime(scene.time[1], scene.time[2], 0)
end

local function loops(mine, scene)
    CreateThread(function()
        while running == mine do
            local delta = math.min(GetFrameTime(), 0.1)
            quietFrame(scene)
            People.fade(delta)
            Camera.frame(delta)
            Things.light(Camera.eye())
            Wait(0)
        end
    end)
    CreateThread(function()
        while running == mine do
            People.think(Camera.eye())
            Things.guard()
            Wait(500)
        end
    end)
end

---Opens a place. The screen has to be black
---@param characters table<integer, Character> three seats, empty ones are nil
---@param pick integer
function Stage.open(name, characters, pick)
    running = running + 1
    Things.clear()
    local scene = Stage.find(name) or Stage.scenes[1]
    World.scene, chosen = scene, pick or 1
    scene.interior, scene.base = nil, nil
    loadMap(scene)
    setSky(scene)
    World.level()
    Things.build()
    People.gather(characters, chosen)
    Camera.aim(chosen)
    loops(running, scene)
    warmUp()
end

---The opening move. Call it when the picture comes back
function Stage.intro()
    local scene, mine = World.scene, running
    Camera.open()
    Camera.aim(chosen, false, scene.intro.time)
    SetTimeout(math.floor(scene.intro.time * 0.7), function() if running == mine then People.greet() end end)
end

---@param alone? boolean only this character stays and the camera comes closer
function Stage.choose(i, alone)
    local other = i ~= chosen
    chosen = i
    People.choose(i, alone)
    Camera.aim(i, alone, other and 1500 or 1100)
end

---Puts everything where it belongs after something was moved in the editor
function Stage.refresh()
    Things.refresh()
    People.refresh()
    Camera.aim(chosen)
end

function Stage.close()
    running = running + 1
    Things.clear()
    People.clear()
    Camera.close()
    World.scene = nil
    coolDown()
    ClearFocus()
    ClearWeatherTypePersist()
end
