-- The place that stands right now: from meters beside its anchor to the map, how high the ground is, loading models.
local World = { scene = nil }

---@return number x, number y on the map
function World.at(x, y)
    local at, r = World.scene.at, math.rad(World.scene.at.w)
    return at.x + x * math.cos(r) - y * math.sin(r), at.y + x * math.sin(r) + y * math.cos(r)
end

function World.turn(x, y, degrees)
    local r = math.rad(degrees)
    return x * math.cos(r) - y * math.sin(r), x * math.sin(r) + y * math.cos(r)
end

local function ray(x, y, from, to, flags)
    local _, hit, point = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(x, y, from, x, y, to, flags, PlayerPedId(), 4))
    return hit == 1 and point.z or nil
end

---The ground of the map. Things of the scene must not stand there while this runs
function World.ground(x, y)
    local scene = World.scene
    if scene.indoor then return scene.at.z + scene.floor end
    local z = ray(x, y, scene.at.z + 2.5, scene.at.z - 5.0, 1)
    if z then return z end
    local found, low = GetGroundZFor_3dCoord(x, y, scene.at.z + 1.0, false)
    return found and math.abs(low - scene.at.z) < 5.0 and low or scene.at.z - 1.0
end

---The top of whatever stands there: a cushion, a chair, a log, or the ground
function World.surface(x, y, floor)
    local z = ray(x, y, floor + 1.15, floor - 0.6, 17)
    return z and z > floor - 0.4 and z or floor
end

---Is the ground of the map there already
function World.isLoaded()
    local at = World.scene.at
    return World.scene.indoor or ray(at.x, at.y, at.z + 2.5, at.z - 5.0, 1) ~= nil
end

---Remembers how high the ground is under everything
function World.level()
    local scene = World.scene
    scene.base = World.ground(scene.at.x, scene.at.y)
    for _, list in ipairs({ scene.slots, scene.props or {}, scene.cars or {} }) do
        for _, item in ipairs(list) do
            local x, y = World.at(item.x, item.y)
            item.ground = World.ground(x, y)
            -- On a slope the middle is not enough: `settle` sinks a thing until no side of it is in the air
            for i = 0, item.settle and 3 or -1 do
                local ox, oy = World.turn(item.settle, 0.0, i * 90.0)
                item.ground = math.min(item.ground, World.ground(x + ox, y + oy))
            end
        end
    end
end

---Waits until `check` is true, not longer than `limit` milliseconds
function World.wait(limit, check)
    limit = GetGameTimer() + limit
    while not check() do
        if GetGameTimer() > limit then return false end
        Wait(0)
    end
    return true
end

---@param model integer
function World.model(model)
    if not IsModelInCdimage(model) then return false end
    RequestModel(model)
    return World.wait(5000, function() return HasModelLoaded(model) end)
end

---Asks for everything a scene needs without waiting, so it is there when the scene opens
---@param run fun(kind: 'model'|'dict', name: string|integer)
function World.needs(scene, run)
    for _, item in ipairs(scene.props or {}) do run('model', joaat(item[1])) end
    for _, item in ipairs(scene.cars or {}) do run('model', joaat(item[1])) end
    for _, slot in ipairs(scene.slots) do
        for _, pose in ipairs({ slot.him, slot.her }) do
            run('dict', pose.dict)
            for _, idle in ipairs(pose.idles or {}) do run('dict', idle[1]) end
            if pose.hold then run('model', joaat(pose.hold.model)) end
        end
    end
end

return World
