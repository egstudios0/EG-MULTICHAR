-- Dresses a ped. illenium-appearance, fivem-appearance, qb-clothing and skinchanger save clothes in their own way.
Clothes = {}
local MODELS = { [0] = `mp_m_freemode_01`, [1] = `mp_f_freemode_01` }
local looks = {} -- a character is only asked once while the screen is open

---@param character { id?: string, gender?: integer }?
---@return integer model, table? clothes
function Clothes.of(character)
    local usual = MODELS[character and character.gender or 0]
    if not character or not character.id then return usual end
    local look = looks[character.id]
    if not look then
        local model, clothes = Bridge.look(character.id)
        if type(model) == 'string' then model = tonumber(model) or joaat(model) end
        look = { model = model and IsModelInCdimage(model) and model or usual, clothes = clothes }
        looks[character.id] = look
    end
    return look.model, look.clothes
end

function Clothes.forget() looks = {} end

-- ---- skinchanger: the clothes of ESX ----

local FACE = { 'nose_1', 'nose_2', 'nose_3', 'nose_4', 'nose_5', 'nose_6', 'eyebrows_5', 'eyebrows_6', 'cheeks_1', 'cheeks_2', 'cheeks_3',
    'eye_squint', 'lip_thickness', 'jaw_1', 'jaw_2', 'chin_1', 'chin_2', 'chin_3', 'chin_4', 'neck_thickness' }
local PARTS = { [1] = 'mask', [4] = 'pants', [5] = 'bags', [6] = 'shoes', [7] = 'chain', [8] = 'tshirt', [9] = 'bproof', [10] = 'decals', [11] = 'torso' }
local PROPS = { [0] = 'helmet', [1] = 'glasses', [2] = 'ears', [6] = 'watches', [7] = 'bracelets' }
local LAYERS = { [0] = 'blemishes', [1] = 'beard', [2] = 'eyebrows', [3] = 'age', [4] = 'makeup', [5] = 'blush', [6] = 'complexion', [7] = 'sun', [8] = 'lipstick', [9] = 'moles', [10] = 'chest' }
local COLOURED = { [1] = 1, [2] = 1, [4] = 1, [5] = 2, [8] = 2, [10] = 1 } -- which palette the colour comes from

local function skinchanger(ped, skin)
    local function of(key) return tonumber(skin[key]) or 0 end
    SetPedHeadBlendData(ped, of('mom'), of('dad'), 0, of('mom'), of('dad'), 0, of('face_md_weight') / 100.0, of('skin_md_weight') / 100.0, 0.0, false)
    for i, key in ipairs(FACE) do SetPedFaceFeature(ped, i - 1, of(key) / 10.0) end
    SetPedEyeColor(ped, of('eye_color'))
    SetPedComponentVariation(ped, 2, of('hair_1'), of('hair_2'), 2)
    SetPedHairColor(ped, of('hair_color_1'), of('hair_color_2'))
    for i, key in pairs(LAYERS) do
        SetPedHeadOverlay(ped, i, of(key .. '_1'), of(key .. '_2') / 10.0)
        if COLOURED[i] then SetPedHeadOverlayColor(ped, i, COLOURED[i], of(key .. '_3'), of(key .. '_4')) end
    end
    SetPedComponentVariation(ped, 3, of('arms'), of('arms_2'), 2)
    for i, key in pairs(PARTS) do SetPedComponentVariation(ped, i, of(key .. '_1'), of(key .. '_2'), 2) end
    for i, key in pairs(PROPS) do
        local prop = tonumber(skin[key .. '_1']) or -1
        if prop < 0 then ClearPedProp(ped, i) else SetPedPropIndex(ped, i, prop, of(key .. '_2'), true) end
    end
end

---@param clothes table? in the way the clothing script saved them
function Clothes.put(ped, clothes)
    SetPedDefaultComponentVariation(ped)
    if not clothes or not next(clothes) then return end
    pcall(function()
        if clothes.components or clothes.headBlend then
            for _, name in ipairs({ 'illenium-appearance', 'fivem-appearance' }) do
                if Bridge.runs(name) then return exports[name]:setPedAppearance(ped, clothes) end
            end
        elseif clothes.sex ~= nil then skinchanger(ped, clothes)
        elseif Bridge.runs('qb-clothing') then TriggerEvent('qb-clothing:client:loadPlayerClothing', clothes, ped) end
    end)
end
