-- The server side of QBCore and ESX. Qbox has all of this in qbx_core, so nothing here runs on Qbox.
local person = require 'shared.person'
local busy = {} -- one request of a player at a time, so nobody gets two characters by clicking twice

---Answers the game of a player. What `run` returns is sent back
---@param run fun(source: integer, value: any): any, any
function Bridge.serve(name, run)
    lib.callback.register('eg-multichar:' .. name, function(source, value)
        if busy[source] then return end
        busy[source] = true
        local ok, first, second = pcall(run, source, value)
        busy[source] = nil
        if ok then return first, second end
        lib.print.error(('%s of player %s: %s'):format(name, source, first))
    end)
end
AddEventHandler('playerDropped', function() busy[source] = nil end)

---@return integer how many characters the player may have
function Bridge.amount(source)
    for _, id in ipairs(GetPlayerIdentifiers(source)) do if Config.amountFor[id] then return Config.amountFor[id] end end
    return Config.amount
end

---@param form table see Bridge.form in bridge/client.lua
function Bridge.check(data, form) return person(data, form) end

---Adds the command that brings a player back to the character screen
---@param out fun(source: integer) logs the character out
function Bridge.logoutCommand(out)
    local setting = Config.logout
    if not setting then return end
    lib.addCommand(setting.command, { help = locale('logout.help'), restricted = setting.group or nil }, function(source)
        if source > 0 then out(source) end
    end)
end
