-- es_extended (ESX Legacy 1.10 or newer), server side: what esx_multicharacter did.
-- A character is a row of `users`, its identifier is prefix, number and the license of the player: char1:abc123
if Bridge.framework ~= 'esx' then return end
local ESX = exports.es_extended:getSharedObject()
local FORM = { nation = false, story = false, name = 16 }
local setting = Config.esx

local function identifier(source, number) return ('%s%d:%s'):format(setting.prefix, number, ESX.GetIdentifier(source)) end

---@return integer? number of the character, only when it belongs to the player
local function numberOf(source, id)
    if type(id) ~= 'string' then return end
    local number = tonumber(id:match('^' .. setting.prefix .. '(%d+):'))
    return number and identifier(source, number) == id and number or nil
end

---@return integer amount, set in the game with /setslots of ESX or in config.lua
local function amount(source)
    local ok, slots = pcall(MySQL.scalar.await, 'SELECT slots FROM multicharacter_slots WHERE identifier = ?', { ESX.GetIdentifier(source) })
    return ok and tonumber(slots) or Bridge.amount(source)
end

local function rows(source)
    local list = {}
    for number = 1, math.max(amount(source), 10) do list[number] = identifier(source, number) end
    return MySQL.query.await('SELECT * FROM users WHERE identifier IN (?)', { list }) or {}
end

-- ESX saves dates the way the server likes them, the screen wants YYYY-MM-DD
local ORDER = { ['DD/MM/YYYY'] = { 3, 2, 1 }, ['MM/DD/YYYY'] = { 3, 1, 2 }, ['YYYY/MM/DD'] = { 1, 2, 3 } }
local order = ORDER[setting.dateFormat] or ORDER['DD/MM/YYYY']
local function fromESX(text)
    local parts = { tostring(text or ''):match('^(%d+)%D(%d+)%D(%d+)') }
    if #parts < 3 then return text end
    if #parts[1] == 4 then return ('%04d-%02d-%02d'):format(parts[1], parts[2], parts[3]) end
    return ('%04d-%02d-%02d'):format(parts[order[1]], parts[order[2]], parts[order[3]])
end
local function toESX(birth)
    local y, m, d = birth:match('^(%d+)-(%d+)-(%d+)$')
    return (setting.dateFormat:gsub('YYYY', y):gsub('MM', m):gsub('DD', d))
end

Bridge.serve('characters', function(source)
    local jobs, list, blocked = ESX.GetJobs() or {}, {}, 0
    for _, row in ipairs(rows(source)) do
        if row.disabled == true or tonumber(row.disabled) == 1 then
            blocked = blocked + 1
        elseif row.firstname then
            local job, money, at = jobs[row.job], json.decode(row.accounts or '{}') or {}, row.position and json.decode(row.position)
            local grade = job and job.grades and job.grades[tostring(row.job_grade)]
            list[#list + 1] = {
                id = row.identifier, first = row.firstname, last = row.lastname, gender = row.sex == 'f' and 1 or 0, birth = fromESX(row.dateofbirth), phone = row.phone_number,
                job = row.job ~= 'unemployed' and (job and job.label or row.job) or nil, grade = row.job ~= 'unemployed' and grade and grade.label or nil,
                cash = money.money or 0, bank = money.bank or 0, seen = type(row.last_seen) == 'number' and row.last_seen // 1000 or nil,
                at = at and at.x and { x = at.x, y = at.y, z = at.z, w = at.heading or 0.0 } or nil,
            }
        end
    end
    table.sort(list, function(a, b) return numberOf(source, a.id) < numberOf(source, b.id) end)
    return list, math.max(amount(source) - blocked, #list)
end)

Bridge.serve('look', function(source, id)
    if not numberOf(source, id) then return end
    local row = MySQL.single.await('SELECT skin, sex FROM users WHERE identifier = ?', { id })
    local skin = row and row.skin and json.decode(row.skin)
    if not skin or not next(skin) then return end
    return skin.model or (row.sex == 'f' and 'mp_f_freemode_01' or 'mp_m_freemode_01'), skin
end)

local function join(source, number, person)
    if ESX.GetPlayerFromId(source) or ESX.GetPlayerFromIdentifier(identifier(source, number)) then return false end
    TriggerEvent('esx:onPlayerJoined', source, setting.prefix .. number, person)
    return true
end

Bridge.serve('load', function(source, id)
    local number = numberOf(source, id)
    if not number then return false end
    local row = MySQL.single.await('SELECT * FROM users WHERE identifier = ?', { id })
    if not row or row.disabled == true or tonumber(row.disabled) == 1 then return false end
    return join(source, number)
end)

Bridge.serve('create', function(source, data)
    local person = Bridge.check(data, FORM)
    if not person then return false end
    local used, count = {}, 0
    for _, row in ipairs(rows(source)) do
        used[numberOf(source, row.identifier) or 0] = true
        count = count + 1
    end
    if count >= amount(source) then return false end
    local number = 1
    while used[number] do number = number + 1 end
    return join(source, number, { firstname = person.first, lastname = person.last, dateofbirth = toESX(person.birth), sex = person.gender == 1 and 'f' or 'm', height = setting.height })
end)

-- Everything a character owns is found by its identifier, in every table that has one
local function tables()
    return MySQL.query.await([[
        SELECT c.TABLE_NAME AS name, c.COLUMN_NAME AS field FROM information_schema.COLUMNS c
        JOIN information_schema.TABLES t ON t.TABLE_SCHEMA = c.TABLE_SCHEMA AND t.TABLE_NAME = c.TABLE_NAME
        WHERE c.TABLE_SCHEMA = DATABASE() AND t.TABLE_TYPE = 'BASE TABLE' AND c.DATA_TYPE = 'varchar' AND c.COLUMN_NAME IN ('identifier', 'owner')
        ORDER BY c.TABLE_NAME = 'users'
    ]]) or {}
end

Bridge.serve('delete', function(source, id)
    if not Config.delete or not numberOf(source, id) or ESX.GetPlayerFromId(source) then return false end
    local queries = {}
    for i, entry in ipairs(tables()) do
        queries[i] = { query = ('DELETE FROM `%s` WHERE `%s` = ?'):format((entry.name:gsub('`', '')), entry.field), values = { id } }
    end
    return #queries > 0 and MySQL.transaction.await(queries) == true
end)

Bridge.logoutCommand(function(source)
    if ESX.GetPlayerFromId(source) then TriggerEvent('esx:playerLogout', source) end
end)
