-- The three characters: who sits where, how they sit, how solid they are and where they look.
local World = require 'client.modules.world'
local People = {}
local PELVIS, KNEES, FEET, HEAD = 11816, { 63931, 36864 }, { 14201, 52301 }, 31086
local GESTURES = 'gestures@m@sitting@generic@casual'
local alpha = Config.alpha

---@class Seated
---@field ped integer
---@field character? Character
---@field now number how solid the ped is
---@field want number how solid it gets
---@field pose table see data/poses.lua
---@field fit table where the hips are in this pose
---@field held? integer the cup in the hand
---@field next integer when the next small animation starts
---@field idle? boolean a small animation runs
local seats = {}    ---@type table<integer, Seated>
local fits = {}     -- measured once for every body and pose
local chosen, solo = 1, false

local function bone(ped, id) return GetPedBoneCoords(ped, id, 0.0, 0.0, 0.0) end

local function setAlpha(entry, value)
    entry.now = value
    if entry.held then SetEntityAlpha(entry.held, math.floor(value), false) end
    if value >= 254 then ResetEntityAlpha(entry.ped) else SetEntityAlpha(entry.ped, math.floor(value), false) end
end

local function wanted(i)
    if solo then return i == chosen and alpha.chosen or 0 end
    if seats[i].character then return i == chosen and alpha.chosen or alpha.other end
    return i == chosen and alpha.emptyChosen or alpha.empty
end

local function play(entry, dict, clip, flag, blend)
    if not pcall(lib.requestAnimDict, dict, 4000) or not DoesEntityExist(entry.ped) then return false end
    TaskPlayAnim(entry.ped, dict, clip, blend, -blend, -1, flag, 0.0, false, false, false)
    return true
end

-- ---- Sitting ----

-- Every animation keeps the body somewhere else beside the middle of the ped. This finds out where the hips are and
-- where the knees point, so the hips can be put exactly on the seat
local function measure(entry)
    local ped, pose = entry.ped, entry.pose
    local start, last, still, middle, hips = GetGameTimer(), nil, 0, nil, nil
    repeat -- the body needs a moment to get there
        Wait(30)
        if not DoesEntityExist(ped) then return end
        middle, hips = GetEntityCoords(ped), bone(ped, PELVIS)
        local now = hips - middle
        still = last and IsEntityPlayingAnim(ped, pose.dict, pose.clip, 3) and #(now - last) < 0.006 and still + 1 or 0
        last = now
    until (still >= 3 and GetGameTimer() - start > 200) or GetGameTimer() - start > 1500
    local heading = GetEntityHeading(ped)
    local knees = (bone(ped, KNEES[1]) + bone(ped, KNEES[2])) * 0.5
    local x, y = World.turn(hips.x - middle.x, hips.y - middle.y, -heading)
    local feet = math.min(bone(ped, FEET[1]).z, bone(ped, FEET[2]).z)
    return { x = x, y = y, z = hips.z - middle.z, feet = feet - middle.z, turn = GetHeadingFromVector_2d(knees.x - hips.x, knees.y - hips.y) - heading }
end

local function seat(entry, slot)
    local fit, facing = entry.fit, World.scene.at.w + slot.turn
    local x, y = World.at(slot.x, slot.y)
    local bx, by = World.turn(0.0, -(entry.pose.back or 0.0), facing)
    x, y = x + bx, y + by
    local heading = facing - fit.turn
    local ox, oy = World.turn(fit.x, fit.y, heading)
    local z = World.surface(x, y, slot.ground) + (entry.pose.hip or 0.1) - fit.z
    z = math.max(z, slot.ground + 0.08 - fit.feet) -- shoes never go into the floor
    SetEntityCoordsNoOffset(entry.ped, x - ox, y - oy, z + (slot.z or 0.0), false, false, false)
    SetEntityHeading(entry.ped, heading % 360.0)
    FreezeEntityPosition(entry.ped, true)
end

local function drop(entry)
    if entry.held and DoesEntityExist(entry.held) then DeleteEntity(entry.held) end
    entry.held = nil
end

local function hold(entry)
    local item = entry.pose.hold
    if not item or not World.model(joaat(item.model)) then return end
    local at = GetEntityCoords(entry.ped)
    local object = CreateObjectNoOffset(joaat(item.model), at.x, at.y, at.z, false, false, false)
    SetEntityCollision(object, false, false)
    AttachEntityToEntity(object, entry.ped, GetPedBoneIndex(entry.ped, item.bone), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
    entry.held = object
end

-- Takes a ped to its seat in the scene that stands now
local function sit(entry, i)
    local slot = World.scene.slots[i]
    local pose = IsPedMale(entry.ped) and slot.him or slot.her
    drop(entry)
    entry.pose, entry.idle = pose, nil
    entry.next = GetGameTimer() + (i == chosen and 12000 or 1500 + i * 1700)
    play(entry, pose.dict, pose.clip, 1, 1000.0)
    local key = GetEntityModel(entry.ped) .. pose.dict .. pose.clip
    fits[key] = fits[key] or measure(entry)
    entry.fit = fits[key]
    if not entry.fit then return end
    local scene = World.scene
    if scene.interior then ForceRoomForEntity(entry.ped, scene.interior, scene.room) else ClearRoomForEntity(entry.ped) end
    seat(entry, slot)
    hold(entry)
end

local function remove(entry)
    drop(entry)
    if DoesEntityExist(entry.ped) then DeleteEntity(entry.ped) end
end

-- ---- Coming and going ----

---Puts a character on a seat. Without a character a see-through stranger sits there
---@param gender? integer of the stranger
function People.show(i, character, gender)
    local scene = World.scene
    local model, clothes = Clothes.of(character or { gender = gender or (i == 2 and 1 or 0) })
    if not World.model(model) then return end
    local x, y = World.at(scene.slots[i].x, scene.slots[i].y)
    local ped = CreatePed(4, model, x, y, scene.at.z, scene.at.w, false, false)
    SetModelAsNoLongerNeeded(model)
    SetEntityAlpha(ped, 0, false)
    SetEntityAsMissionEntity(ped, true, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityCollision(ped, false, false)
    FreezeEntityPosition(ped, true)
    SetPedCanRagdoll(ped, false)
    Clothes.put(ped, clothes)
    local entry = { ped = ped, character = character, now = 0, want = 0 }
    sit(entry, i)
    if World.scene ~= scene then return remove(entry) end -- the player went on in the meantime
    local old = seats[i]
    seats[i] = entry
    entry.want = wanted(i)
    setAlpha(entry, old and old.now or 0)
    if old then remove(old) end
end

---Brings the three characters to the scene that stands now. The same characters keep their bodies, that is much faster
---@param characters table<integer, Character>
function People.gather(characters, pick)
    chosen, solo = pick, false
    local left = 3
    for i = 1, 3 do
        CreateThread(function()
            local entry, character = seats[i], characters[i]
            local same = entry and DoesEntityExist(entry.ped) and (entry.character and entry.character.id) == (character and character.id)
            if entry and not same then
                remove(entry)
                seats[i] = nil
            end
            local ok, problem = pcall(function() if same then sit(entry, i) else People.show(i, character) end end)
            if not ok then lib.print.error(problem) end
            left = left - 1
        end)
    end
    World.wait(8000, function() return left == 0 end)
    for i, entry in pairs(seats) do
        entry.want = wanted(i)
        setAlpha(entry, entry.want)
    end
end

function People.refresh()
    for i, entry in pairs(seats) do seat(entry, World.scene.slots[i]) end
end

function People.clear()
    for _, entry in pairs(seats) do remove(entry) end
    seats = {}
end

-- ---- Being alive ----

---The chosen one looks at the camera, the others look at the chosen one
local function glance(eye)
    local star = seats[chosen]
    for i, entry in pairs(seats) do
        if i == chosen then TaskLookAtCoord(entry.ped, eye.x, eye.y, eye.z, 4000, 2048, 3)
        elseif star then TaskLookAtEntity(entry.ped, star.ped, 4000, 2048, 2) end
    end
end

---A short greeting on top of the way they sit
function People.greet()
    local entry = seats[chosen]
    if not entry or not entry.character then return end
    SetFacialIdleAnimOverride(entry.ped, 'mood_happy_1', 0)
    play(entry, GESTURES, math.random(2) == 1 and 'gesture_hello' or 'gesture_nod_yes_soft', 48, 3.0)
end

---@param alone? boolean the others disappear
function People.choose(i, alone)
    local other = i ~= chosen
    chosen, solo = i, alone or false
    for slot, entry in pairs(seats) do entry.want = wanted(slot) end
    local entry = seats[i]
    if not other or not entry then return end
    if entry.idle then play(entry, entry.pose.dict, entry.pose.clip, 1, 2.0) end
    entry.idle, entry.next = nil, GetGameTimer() + 9000 -- first a look at the player
    People.greet()
end

---Small animations now and then. Runs twice a second
function People.think(eye)
    local now = GetGameTimer()
    for i, entry in pairs(seats) do
        local idles = entry.pose.idles
        if idles and entry.fit and now > entry.next then
            if entry.idle then -- back to the quiet way to sit
                entry.idle, entry.next = nil, now + (i == chosen and math.random(9000, 16000) or math.random(4000, 9000))
                play(entry, entry.pose.dict, entry.pose.clip, 1, 2.0)
            else
                local pick = idles[math.random(#idles)]
                local time = play(entry, pick[1], pick[2], 2, 2.0) and GetAnimDuration(pick[1], pick[2]) or 0
                entry.idle, entry.next = true, now + math.max(500, math.floor(time * 1000) - 450)
            end
        end
    end
    glance(eye)
end

---Fades towards how solid everybody should be. Runs every frame
function People.fade(delta)
    local step = 520.0 * delta
    for _, entry in pairs(seats) do
        local gap = entry.want - entry.now
        if math.abs(gap) > 0.5 then setAlpha(entry, entry.now + math.max(-step, math.min(step, gap))) end
    end
end

---Where the heads are on the screen, for the name tags
function People.tags()
    local list = {}
    for i = 1, 3 do
        local entry = seats[i]
        list[i] = { on = false, x = 0.0, y = 0.0, low = 0.0 }
        if entry and DoesEntityExist(entry.ped) then
            local head = bone(entry.ped, HEAD)
            local on, x, y = GetScreenCoordFromWorldCoord(head.x, head.y, head.z + 0.3)
            local _, _, low = GetScreenCoordFromWorldCoord(head.x, head.y, head.z - 0.9)
            list[i] = { on = on, x = x, y = y, low = low }
        end
    end
    return list
end

return People
