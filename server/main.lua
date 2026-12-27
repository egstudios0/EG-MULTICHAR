-- Keeps where the places were moved to, and tells the owner of the server when the old character screen is still on.
local FILE = 'data/placed.json'
local RESOURCE = GetCurrentResourceName()
local placed = json.decode(LoadResourceFile(RESOURCE, FILE) or '{}') or {}

local names = {}
for _, scene in ipairs(require 'data.scenes') do names[scene.name] = true end

---@return number? value when it is a number between low and high
local function number(value, low, high)
    value = tonumber(value)
    return value and value == value and value >= low and value <= high and value or nil
end

-- Reads the numbers named in `limits`, nil when one of them is missing or wrong
local function numbers(data, limits)
    if type(data) ~= 'table' then return end
    local clean = {}
    for key, limit in pairs(limits) do
        clean[key] = number(data[key], -limit, limit)
        if not clean[key] then return end
    end
    return clean
end

local function read(data)
    local clean = numbers(data, { x = 10000, y = 10000, z = 3000, h = 720 })
    if not clean or type(data.slots) ~= 'table' then return end
    clean.slots = {}
    for i = 1, 3 do
        clean.slots[i] = numbers(data.slots[i], { x = 20, y = 20, z = 5, turn = 720 })
        if not clean.slots[i] then return end
    end
    return clean
end

lib.callback.register('eg-multichar:placed', function() return placed end)

---@param data table? nil puts the place back where the script had it
lib.callback.register('eg-multichar:place', function(source, name, data)
    if not IsPlayerAceAllowed(source, 'command.' .. Config.editor.command) or not names[name] then return false end
    local clean = data ~= nil and read(data) or nil
    if data ~= nil and not clean then return false end
    placed[name] = clean
    SaveResourceFile(RESOURCE, FILE, json.encode(placed, { indent = true }), -1)
    return true
end)

lib.addCommand(Config.editor.command, { help = locale('editor.help'), restricted = Config.editor.group }, function(source)
    if source > 0 then TriggerClientEvent('eg-multichar:edit', source) end
end)

CreateThread(function()
    lib.print.info(('framework %s | language %s'):format(Bridge.framework, Config.language))
    Wait(3000) -- the other scripts are up
    local problem = Bridge.problem()
    if problem then lib.print.warn('The character screen stays closed. ' .. problem) end
end)
