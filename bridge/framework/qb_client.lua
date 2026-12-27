-- QBCore. The first half is also right for Qbox, both save a character the same way.
if Bridge.framework ~= 'qb' and Bridge.framework ~= 'qbx' then return end

---@return Character
function Bridge.fromRow(row)
    local info, job, gang, money = row.charinfo or {}, row.job or {}, row.gang or {}, row.money or {}
    return {
        id = row.citizenid,
        first = info.firstname, last = info.lastname,
        gender = tonumber(info.gender) == 1 and 1 or 0,
        birth = info.birthdate, nation = info.nationality, phone = info.phone,
        job = job.name ~= 'unemployed' and job.label or nil, grade = job.grade and job.grade.name,
        gang = gang.name and gang.name ~= 'none' and gang.label or nil,
        cash = money.cash or 0, bank = money.bank or 0,
        seen = row.lastLoggedOut, at = row.position,
    }
end

function Bridge.awake()
    TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
    TriggerServerEvent('qb-houses:server:SetInsideMeta', 0, false)
    TriggerServerEvent('qb-apartments:server:SetInsideMeta', 0, 0, false)
end

function Bridge.landed(isNew)
    if isNew then TriggerEvent('qb-clothes:client:CreateFirstCharacter') end
end

if Bridge.framework ~= 'qb' then return end

local function player()
    local ok, data = pcall(function() return exports['qb-core']:GetPlayerData() end)
    if ok and data then return data end
    return exports['qb-core']:GetCoreObject().Functions.GetPlayerData()
end

function Bridge.characters()
    local rows, amount = lib.callback.await('eg-multichar:characters', false)
    local list = {}
    for i, row in ipairs(rows or {}) do list[i] = Bridge.fromRow(row) end
    return list, amount or 1
end

function Bridge.lastPlace(character) return player().position or character.at or Bridge.firstPlace() end

local inside -- the house or apartment where the character went to sleep
local awake = Bridge.awake
function Bridge.awake(isNew)
    local metadata = player().metadata
    inside = not isNew and metadata and metadata.inside or nil
    awake(isNew)
end

local landed = Bridge.landed
function Bridge.landed(isNew)
    landed(isNew)
    if not inside then return end
    local flat = inside.apartment
    if inside.house then TriggerEvent('qb-houses:client:LastLocationHouse', inside.house)
    elseif flat and flat.apartmentType and flat.apartmentId then TriggerEvent('qb-apartments:client:LastLocationHouse', flat.apartmentType, flat.apartmentId) end
    inside = nil
end

function Bridge.hasMenu(isNew)
    if isNew then return Config.spawn.apartment and Bridge.runs('qb-apartments') end
    return Config.spawn.existing == 'menu' and Bridge.runs('qb-spawn')
end

function Bridge.openMenu(character, isNew)
    if isNew then return TriggerEvent('apartments:client:setupSpawnUI', character) end
    TriggerEvent('qb-spawn:client:setupSpawns', { citizenid = character.id }, false, nil)
    TriggerEvent('qb-spawn:client:openUI', true)
end

-- Other scripts open the old screen with this event after a logout
function Bridge.onLogout(open)
    RegisterNetEvent('qb-multicharacter:client:chooseChar', open)
end
