-- Loads the language chosen in config.lua and finds out which framework the server uses.
Config = require 'config'
lib.locale(Config.language)
Bridge = {}

---@return boolean runs, or is about to
function Bridge.runs(name)
    local state = GetResourceState(name)
    return state == 'started' or state == 'starting'
end

local CORES = { { 'qbx_core', 'qbx' }, { 'qb-core', 'qb' }, { 'es_extended', 'esx' } }

local function find()
    if Config.framework ~= 'auto' then return Config.framework end
    for _, core in ipairs(CORES) do if Bridge.runs(core[1]) then return core[2] end end
    for _, core in ipairs(CORES) do if GetResourceState(core[1]) ~= 'missing' then return core[2] end end
    return 'none'
end
Bridge.framework = find()

local OLD = { qb = 'qb-multicharacter', esx = 'esx_multicharacter' }

---Two character screens open on top of each other, so this one waits until the old one is off
---@return string? problem what the owner of the server has to do
function Bridge.problem()
    local old = OLD[Bridge.framework]
    if old and Bridge.runs(old) then return ('%s is still running. Remove its line from server.cfg and restart the server.'):format(old) end
    if Bridge.framework == 'qbx' then
        local text = LoadResourceFile('qbx_core', 'config/client.lua')
        if text and text:find('useExternalCharacters%s*=%s*true') then return end
        return 'Set useExternalCharacters = true in qbx_core/config/client.lua and restart the server.'
    elseif Bridge.framework == 'esx' then
        local ok, config = pcall(function() return exports.es_extended:getSharedObject().GetConfig() end)
        if ok and config and not config.Multichar then
            return 'Set Config.Multichar = true in es_extended (shared/config/main.lua, older versions config.lua) and restart the server.'
        end
    elseif Bridge.framework ~= 'qb' then
        return 'No framework was found. This script needs qbx_core, qb-core or es_extended, started before it.'
    end
end
