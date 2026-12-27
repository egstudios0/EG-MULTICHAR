-- The way into the world. The camera rises from the place of the character screen into the clouds, crosses the map
-- and comes down on the character, like changing the character in the story of the game.
-- 'fade' in config.lua replaces it with a short black screen.
Arrival = {}
local SKY = 5                   -- the state of the switch when the camera waits above the clouds
local busy = false

local function fade(out, time)
    if out then DoScreenFadeOut(time) else DoScreenFadeIn(time) end
    local limit = GetGameTimer() + time + 1500
    while GetGameTimer() < limit and not (out and IsScreenFadedOut() or not out and IsScreenFadedIn()) do Wait(0) end
end
Arrival.fade = fade

-- Nothing of the game is on the screen and the body stays where it is until the camera is down
local function hold()
    busy = true
    CreateThread(function()
        while busy do
            HideHudAndRadarThisFrame()
            DisableAllControlActions(0)
            Wait(0)
        end
    end)
end

---The camera goes up. The screen has to be black, the character can be loaded in the meantime
function Arrival.rise()
    hold()
    Stage.hidePlayer()
    if Config.spawn.arrival ~= 'sky' then return end
    SwitchToMultiFirstpart(PlayerPedId(), 1, 1)
    Wait(100)
    fade(false, 500)
end

---Something went wrong while the camera was up
function Arrival.cancel()
    busy = false
    fade(true, 200)
    if IsPlayerSwitchInProgress() then StopPlayerSwitch() end
end

local function stand(at)
    local ped = Stage.hidePlayer()
    SetEntityCoordsNoOffset(ped, at.x, at.y, at.z, false, false, false)
    SetEntityHeading(ped, at.w or 0.0)
    return ped
end

---Puts the player into the world and brings the camera down
---@param at { x: number, y: number, z: number, w: number }
---@param character Character shown on the way down
---@param isNew boolean
function Arrival.fall(at, character, isNew)
    local sky = Config.spawn.arrival == 'sky' and IsPlayerSwitchInProgress()
    if sky then
        local limit = GetGameTimer() + 9000
        while GetPlayerSwitchState() ~= SKY and GetGameTimer() < limit do Wait(0) end
    end
    if NetworkIsInTutorialSession() then NetworkEndTutorialSession() end
    NetworkResurrectLocalPlayer(at.x, at.y, at.z, at.w or 0.0, 0, false)
    stand(at)
    RequestCollisionAtCoord(at.x, at.y, at.z)
    TriggerEvent('playerSpawned', { x = at.x, y = at.y, z = at.z, heading = at.w or 0.0 })
    Bridge.awake(isNew)
    Wait(600)       -- other scripts dress the player again or move him, that stays behind the clouds
    local ped = stand(at)

    UIEvent('arrive', { first = character.first, last = character.last, zone = Arrival.zone(at) })
    SetEntityVisible(ped, true, false)
    if sky then
        SwitchToMultiSecondpart(ped)
        local limit = GetGameTimer() + 15000
        while IsPlayerSwitchInProgress() and GetGameTimer() < limit do Wait(0) end
        if IsPlayerSwitchInProgress() then StopPlayerSwitch() end
    end
    local limit = GetGameTimer() + 5000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < limit do Wait(0) end
    Stage.freePlayer()
    busy = false
    if not IsScreenFadedIn() then fade(false, 600) end
    LocalPlayer.state:set('laMenu', nil, false)
    DisplayRadar(true)
    Bridge.landed(isNew)
end

---@return string? name of the area
function Arrival.zone(at)
    if not at then return end
    local label = GetLabelText(GetNameOfZone(at.x, at.y, at.z))
    return label ~= 'NULL' and label or nil
end

---The first day of a new character, also called by apartment scripts when no apartment was chosen
function Arrival.first(character)
    if not IsScreenFadedOut() then fade(true, 300) end
    Arrival.rise()
    Arrival.fall(Bridge.firstPlace(), character or {}, true)
end
