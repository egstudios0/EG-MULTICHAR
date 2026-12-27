-- What the script needs to know from the framework, client side.
-- QBCore and ESX ask the server side of this script (bridge/framework/*_server.lua), Qbox has its own callbacks.
-- To connect another framework, write these functions for it.
local function ask(name, ...) return lib.callback.await('eg-multichar:' .. name, false, ...) end

-- What the form asks for
Bridge.form = { nation = true, story = true, name = 24 }

---@class Character
---@field id string
---@field first string
---@field last string
---@field gender integer 0 man, 1 woman
---@field birth string YYYY-MM-DD
---@field at? { x: number, y: number, z: number, w: number } where the character went to sleep

---@return Character[] characters, integer amount how many the player may have
function Bridge.characters()
    local list, amount = ask('characters')
    return list or {}, amount or 1
end

---@return integer|string|nil model, table? clothes nil when the character never had any
function Bridge.look(id) return ask('look', id) end

---@return any made nil when it did not work
function Bridge.create(person) return ask('create', person) end

---@return boolean
function Bridge.delete(id) return ask('delete', id) end

---Loads the character on the server
---@return boolean
function Bridge.load(id) return ask('load', id) end

---@return { x: number, y: number, z: number, w: number }
function Bridge.lastPlace(character) return character.at or Bridge.firstPlace() end

---Where a new character wakes up
function Bridge.firstPlace() return Config.spawn.new or vec4(-1037.7, -2737.8, 20.17, 329.4) end

---Dresses the player like the character, `character` has at least a gender
function Bridge.wear(character)
    local model, clothes = Clothes.of(character)
    if not pcall(lib.requestModel, model, 10000) then return end
    SetPlayerModel(PlayerId(), model)
    SetModelAsNoLongerNeeded(model)
    Clothes.put(PlayerPedId(), clothes)
end

---The player is in the world, behind the clouds. Other scripts start now
function Bridge.awake(isNew) end

---The camera is back on the ground
function Bridge.landed(isNew) end

---Another script takes over: the spawn menu, or the choice of an apartment for a new character
---@return boolean
function Bridge.hasMenu(isNew) return false end
function Bridge.openMenu(character, isNew) end

---@param open fun() has to run when the player logs out
function Bridge.onLogout(open) end
