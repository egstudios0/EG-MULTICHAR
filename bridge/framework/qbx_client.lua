-- Qbox: everything goes through the callbacks of qbx_core.
if Bridge.framework ~= 'qbx' then return end
local function core(name) return require('@qbx_core.config.' .. name) end

function Bridge.characters()
    local rows, amount = lib.callback.await('qbx_core:server:getCharacters', false)
    local list = {}
    for i, row in ipairs(rows or {}) do list[i] = Bridge.fromRow(row) end
    return list, amount or 1
end

function Bridge.look(id)
    local clothes, model = lib.callback.await('qbx_core:server:getPreviewPedData', false, id)
    return model, clothes and json.decode(clothes)
end

function Bridge.create(person)
    return lib.callback.await('qbx_core:server:createCharacter', false, { firstname = person.first, lastname = person.last,
        nationality = person.nation, birthdate = person.birth, gender = person.gender, backstory = person.story })
end

function Bridge.delete(id) return lib.callback.await('qbx_core:server:deleteCharacter', false, id) end

function Bridge.load(id)
    lib.callback.await('qbx_core:server:loadCharacter', false, id)
    local data = exports.qbx_core:GetPlayerData()
    return data ~= nil and data.citizenid == id
end

function Bridge.lastPlace(character)
    local data = exports.qbx_core:GetPlayerData()
    return data and data.position or character.at or Bridge.firstPlace()
end

function Bridge.firstPlace() return Config.spawn.new or core('shared').defaultSpawn end

function Bridge.hasMenu(isNew)
    if not isNew then return Config.spawn.existing == 'menu' and Bridge.runs('qbx_spawn') end
    return Config.spawn.apartment and core('client').characters.startingApartment and (Bridge.runs('qbx_apartments') or Bridge.runs('qbx_properties'))
end

function Bridge.openMenu(character, isNew)
    if isNew then return TriggerEvent('apartments:client:setupSpawnUI', character) end
    TriggerEvent('qb-spawn:client:setupSpawns', character.id)
    TriggerEvent('qb-spawn:client:openUI', true)
end

function Bridge.onLogout(open)
    RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
        if GetInvokingResource() then return end
        open()
    end)
    -- The apartment script calls this when a character starts without an apartment
    RegisterNetEvent('qbx_core:client:spawnNoApartments', function() Arrival.first() end)
end
