-- Furniture, cars, the campfire and the lamps of a scene.
local World = require 'client.modules.world'
local Things = {}
local list = {} -- { entity, item, rise, car }

local function put(thing)
    local item, at = thing.item, World.scene.at
    local x, y = World.at(item.x, item.y)
    SetEntityCoordsNoOffset(thing.entity, x, y, item.ground + (item.rise or thing.rise) + (item.z or 0.0), false, false, false)
    SetEntityRotation(thing.entity, item.tilt or 0.0, 0.0, at.w + (item.turn or 0.0), 2, true)
    if thing.car then
        FreezeEntityPosition(thing.entity, false)
        SetVehicleOnGroundProperly(thing.entity)
    end
    FreezeEntityPosition(thing.entity, true)
end

local function add(entity, item, rise, car)
    local thing = { entity = entity, item = item, rise = rise, car = car }
    list[#list + 1] = thing
    put(thing)
end

function Things.build()
    local scene = World.scene
    local at = scene.at
    for _, item in ipairs(scene.props or {}) do
        local model = joaat(item[1])
        if World.model(model) then
            local object = CreateObjectNoOffset(model, at.x, at.y, at.z, false, false, false)
            SetEntityInvincible(object, true)
            SetDisableFragDamage(object, true)
            if item.burns then SetEntityCollision(object, false, false) end -- nothing can touch it, so nothing catches fire
            add(object, item, -GetModelDimensions(model).z)
        end
    end
    for _, item in ipairs(scene.cars or {}) do
        local model = joaat(item[1])
        if World.model(model) then
            local car = CreateVehicle(model, at.x, at.y, at.z, at.w, false, false)
            if item.color then SetVehicleColours(car, item.color, item.color) end
            SetVehicleDirtLevel(car, 0.0)
            SetVehicleDoorsLocked(car, 2)
            add(car, item, 0.6, true)
        end
    end
end

---The lamp beside the camera and the glow of the fire. Runs every frame
function Things.light(from)
    local scene = World.scene
    local lamp, fire = scene.light, scene.fire
    if lamp then DrawLightWithRange(from.x, from.y, from.z + 0.7, lamp[1], lamp[2], lamp[3], 6.5, lamp[4]) end
    if fire then
        local x, y = World.at(fire.x, fire.y)
        local time = GetGameTimer()
        local flicker = 1.0 + math.sin(time / 90.0) * 0.12 + math.sin(time / 37.0) * 0.08
        DrawLightWithRange(x, y, scene.base + 0.55, 255, 132, 48, 11.0, 3.0 * flicker)
    end
end

---A campfire must never set the forest on fire
function Things.guard()
    local at = World.scene.at
    if World.scene.fire then StopFireInRange(at.x, at.y, at.z, 25.0) end
end

---Puts everything where it belongs after something was moved in the editor
function Things.refresh()
    for _, thing in ipairs(list) do SetEntityCollision(thing.entity, false, false) end
    Wait(0)
    World.level()
    for _, thing in ipairs(list) do
        if not thing.item.burns then SetEntityCollision(thing.entity, true, true) end
        put(thing)
    end
    Wait(0)
end

function Things.clear()
    for _, thing in ipairs(list) do if DoesEntityExist(thing.entity) then DeleteEntity(thing.entity) end end
    list = {}
end

return Things
