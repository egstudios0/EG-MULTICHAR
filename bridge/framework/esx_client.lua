-- es_extended (ESX Legacy 1.10 or newer), client side.
if Bridge.framework ~= 'esx' then return end
local data, skin        -- what the server sent with the loaded character
local waiting

Bridge.form = { nation = false, story = false, name = 16 } -- ESX has no place for a nationality or a story

RegisterNetEvent('esx:playerLoaded', function(player, _, clothes)
    data, skin = player, clothes
    if waiting then waiting:resolve(true) end
end)

-- The callback only starts the loading, ESX answers with esx:playerLoaded
local function loaded(name, value)
    waiting = promise.new()
    local mine = waiting
    SetTimeout(15000, function() mine:resolve(false) end)
    if not lib.callback.await('eg-multichar:' .. name, false, value) then mine:resolve(false) end
    local ok = Citizen.Await(mine)
    waiting = nil
    return ok
end
function Bridge.load(id) return loaded('load', id) end
function Bridge.create(person) return loaded('create', person) or nil end

function Bridge.lastPlace(character)
    local at = data and data.coords
    return at and { x = at.x, y = at.y, z = at.z, w = at.heading or at.w or 0.0 } or character.at or Bridge.firstPlace()
end

function Bridge.firstPlace()
    if Config.spawn.new then return Config.spawn.new end
    local spawns = exports.es_extended:getSharedObject().GetConfig().DefaultSpawns or {}
    local at = spawns[math.random(math.max(#spawns, 1))] or { x = -269.4, y = -955.3, z = 31.2, heading = 205.8 }
    return { x = at.x, y = at.y, z = at.z, w = at.heading or at.w or 0.0 }
end

local wear = Bridge.wear
function Bridge.wear(character)
    if not Bridge.runs('skinchanger') then return wear(character) end
    -- skinchanger remembers what the player wears, so it has to do it
    local clothes = character.id and skin and next(skin) and skin or { sex = character.gender }
    if not clothes.sex then clothes.sex = character.gender end
    local done = promise.new()
    SetTimeout(8000, function() done:resolve(false) end)
    TriggerEvent('skinchanger:loadSkin', clothes, function() done:resolve(true) end)
    Citizen.Await(done)
end

function Bridge.awake()
    TriggerServerEvent('esx:onPlayerSpawn')
    TriggerEvent('esx:onPlayerSpawn')
    TriggerEvent('esx:restoreLoadout')
    TriggerEvent('esx:loadingScreenOff')
end

function Bridge.landed(isNew)
    if not isNew then return end
    local function done() end
    TriggerEvent('esx_skin:openSaveableMenu', done, done)
end

function Bridge.onLogout(open)
    RegisterNetEvent('esx:onPlayerLogout', function()
        if GetInvokingResource() then return end
        data, skin = nil, nil
        TriggerEvent('esx_skin:resetFirstSpawn')
        open()
    end)
end
