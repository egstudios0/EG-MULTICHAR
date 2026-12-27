-- QBCore, server side: what qb-multicharacter did.
if Bridge.framework ~= 'qb' then return end
local QBCore = exports['qb-core']:GetCoreObject()
local FORM = { nation = true, story = true, name = 24 }
local ready = {} -- the other scripts know the character

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    Wait(1000)
    ready[player.PlayerData.source] = true
end)
AddEventHandler('QBCore:Server:OnPlayerUnload', function(source) ready[source] = nil end)
AddEventHandler('playerDropped', function() ready[source] = nil end)

local function license(source) return QBCore.Functions.GetIdentifier(source, 'license') end
local function owns(source, id)
    return type(id) == 'string' and MySQL.scalar.await('SELECT 1 FROM players WHERE citizenid = ? AND license = ?', { id, license(source) }) ~= nil
end

Bridge.serve('characters', function(source)
    local rows = MySQL.query.await('SELECT * FROM players WHERE license = ? ORDER BY cid', { license(source) }) or {}
    local list = {}
    for i, row in ipairs(rows) do
        list[i] = { citizenid = row.citizenid }
        for _, key in ipairs({ 'charinfo', 'money', 'job', 'gang', 'position' }) do list[i][key] = row[key] and json.decode(row[key]) end
    end
    return list, Bridge.amount(source)
end)

Bridge.serve('look', function(source, id)
    if not owns(source, id) then return end
    local ok, row = pcall(MySQL.single.await, 'SELECT model, skin FROM playerskins WHERE citizenid = ? AND active = 1', { id })
    if ok and row then return row.model, json.decode(row.skin) end
end)

-- The houses of qb-houses are only sent to a player by the character screen
local function sendHouses(source)
    if not Bridge.runs('qb-houses') then return end
    local houses, garages = {}, {}
    for _, row in ipairs(MySQL.query.await('SELECT * FROM houselocations') or {}) do
        local garage = row.garage and json.decode(row.garage) or {}
        houses[row.name] = { coords = json.decode(row.coords), owned = tonumber(row.owned) == 1, price = row.price, locked = true, adress = row.label, tier = row.tier, garage = garage, decorations = {} }
        garages[row.name] = { label = row.label, takeVehicle = garage }
    end
    TriggerClientEvent('qb-garages:client:houseGarageConfig', source, garages)
    TriggerClientEvent('qb-houses:client:setHouseConfig', source, houses)
end

local function login(source, id, new)
    if QBCore.Functions.GetPlayer(source) or not QBCore.Player.Login(source, id, new) then return false end
    local limit = GetGameTimer() + 10000
    while not ready[source] and GetGameTimer() < limit do Wait(50) end
    QBCore.Commands.Refresh(source)
    sendHouses(source)
    return true
end

Bridge.serve('load', function(source, id) return owns(source, id) and login(source, id) end)

local function starterItems(source)
    local ok, items = pcall(function() return exports['qb-core']:GetShared('StarterItems') end)
    items = ok and items or QBCore.Shared and QBCore.Shared.StarterItems or {}
    local data = QBCore.Functions.GetPlayer(source).PlayerData
    local info = data.charinfo
    for _, item in pairs(items) do
        local card = {}
        if item.item == 'id_card' then
            card = { citizenid = data.citizenid, firstname = info.firstname, lastname = info.lastname, birthdate = info.birthdate, gender = info.gender, nationality = info.nationality }
        elseif item.item == 'driver_license' then
            card = { firstname = info.firstname, lastname = info.lastname, birthdate = info.birthdate, type = 'Class C Driver License' }
        end
        if Bridge.runs('ox_inventory') then exports.ox_inventory:AddItem(source, item.item, item.amount, card)
        else exports['qb-inventory']:AddItem(source, item.item, item.amount, false, card, 'eg-multichar: starter items') end
    end
end

Bridge.serve('create', function(source, data)
    local person = Bridge.check(data, FORM)
    if not person then return end
    local used = {}
    for i, row in ipairs(MySQL.query.await('SELECT cid FROM players WHERE license = ?', { license(source) }) or {}) do
        used[tonumber(row.cid) or i] = true
        used.count = i
    end
    if (used.count or 0) >= Bridge.amount(source) then return end
    local cid = 1
    while used[cid] do cid = cid + 1 end
    local info = { firstname = person.first, lastname = person.last, birthdate = person.birth, gender = person.gender, nationality = person.nation, backstory = person.story, cid = cid }
    if not login(source, false, { cid = cid, charinfo = info }) then return end
    local ok, problem = pcall(starterItems, source)
    if not ok then lib.print.error('starter items: ' .. tostring(problem)) end
    return { cid = cid, charinfo = info, citizenid = QBCore.Functions.GetPlayer(source).PlayerData.citizenid }
end)

Bridge.serve('delete', function(source, id)
    if not Config.delete or QBCore.Functions.GetPlayer(source) or not owns(source, id) then return false end
    QBCore.Player.DeleteCharacter(source, id)
    for _ = 1, 40 do -- the core does not say when it is done
        if not owns(source, id) then return true end
        Wait(50)
    end
    return false
end)

Bridge.logoutCommand(function(source)
    if not QBCore.Functions.GetPlayer(source) then return end
    QBCore.Player.Logout(source)
    TriggerClientEvent('qb-multicharacter:client:chooseChar', source)
end)
