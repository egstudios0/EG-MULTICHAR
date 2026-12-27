-- The camera: where it stands for every character, the way it travels, and the small movements that keep it alive.
local World = require 'client.modules.world'
local Camera = {}
local camera
local view              -- { from, at, fov } without the small movements on top
local travel            -- the way it goes right now: { a, bend, b, start, time, wide }
local mouse = { x = 0.0, y = 0.0, sx = 0.0, sy = 0.0 }

function Camera.isOpen() return camera ~= nil end
function Camera.eye() return view and view.from end
function Camera.mouse(x, y) mouse.x, mouse.y = x, y end

-- Where the camera has to be for a character
local function shot(i, near)
    local scene = World.scene
    local s, slot = scene.shots[i], scene.slots[i]
    local x, y = World.at(slot.x, slot.y)
    local floor, distance = slot.ground, s.distance * (near and 0.74 or 1.0)
    local r = math.rad(scene.at.w + slot.turn + s.angle)
    local away = vec3(-math.sin(r), math.cos(r), 0.0)       -- from the character to the camera
    local left = vec3(math.cos(r), math.sin(r), 0.0)        -- the left side of the picture
    local face = vec3(x, y, floor + s.look + (near and 0.05 or 0.0))
    local from = vec3(x + away.x * distance, y + away.y * distance, floor + s.height)
    -- A wall stands in the way: the camera stays in front of it
    local _, hit, point = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(face.x, face.y, face.z, from.x, from.y, from.z, 1, PlayerPedId(), 4))
    if hit == 1 and #(point - face) > 1.2 then from = face + (point - face) * 0.9 end
    return { at = face + left * (s.side * (near and 0.8 or 1.0)), from = from, fov = s.fov }
end

---The camera travels to a character on a curve. Without a time it is there at once
---@param near? boolean
---@param time? integer milliseconds
function Camera.aim(i, near, time)
    local scene, b = World.scene, shot(i, near)
    if not time or not view then
        view, travel = b, nil
        return
    end
    -- The curve swings out to the side the camera comes from, away from the characters
    local cx, cy = World.at(scene.slots[2].x, scene.slots[2].y)
    local middle = (view.from + b.from) * 0.5
    local out = vec3(middle.x - cx, middle.y - cy, 0.0)
    local far, swing = #out, math.min(#(b.from - view.from), 4.0) * (scene.arc or 0.3)
    local bend = middle + vec3(0.0, 0.0, swing * 0.35)
    if far > 0.1 then bend = bend + out * (swing / far) end
    if scene.indoor then bend = vec3(bend.x, bend.y, math.min(bend.z, scene.at.z + scene.floor + 1.9)) end
    travel = { a = view, b = b, bend = bend, start = GetGameTimer(), time = time, wide = math.min(swing * 5.0, 6.0) }
end

---Stands where the opening move of the scene begins
function Camera.open()
    if not camera then
        camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        SetCamUseShallowDofMode(camera, true)
        SetCamDofStrength(camera, 0.75)
        RenderScriptCams(true, false, 0, true, true)
    end
    local scene = World.scene
    local intro, low = scene.intro, scene.base or scene.at.z + (scene.floor or -1.0)
    local function point(p)
        local x, y = World.at(p[1], p[2])
        return vec3(x, y, low + p[3])
    end
    view, travel = { from = point(intro.from), at = point(intro.look), fov = intro.fov }, nil
    SetCamCoord(camera, view.from.x, view.from.y, view.from.z)
    PointCamAtCoord(camera, view.at.x, view.at.y, view.at.z)
    SetCamFov(camera, view.fov)
end

local function move()
    local k = math.min((GetGameTimer() - travel.start) / travel.time, 1.0)
    local e = k * k * k * (k * (k * 6.0 - 15.0) + 10.0) -- starts and stops softly
    local a, b, n = travel.a, travel.b, 1.0 - e
    view = {
        from = a.from * (n * n) + travel.bend * (2.0 * n * e) + b.from * (e * e),
        at = a.at + (b.at - a.at) * e,
        fov = a.fov + (b.fov - a.fov) * e + math.sin(math.pi * e) * travel.wide,
    }
    if k >= 1.0 then travel = nil end
end

---Runs every frame
function Camera.frame(delta)
    local glide = 1.0 - math.exp(-4.2 * delta)
    mouse.sx = mouse.sx + (mouse.x - mouse.sx) * glide
    mouse.sy = mouse.sy + (mouse.y - mouse.sy) * glide
    if travel then move() end
    -- A slow walk around the character, a hand that holds the camera, the mouse
    local scene, time = World.scene, GetGameTimer() / 1000.0
    local around = math.sin(time * 0.21) * (scene.sway or 4.0) * 0.5 - mouse.sx * 3.2
    local x, y = World.turn(view.from.x - view.at.x, view.from.y - view.at.y, around)
    SetCamCoord(camera, view.at.x + x, view.at.y + y, view.from.z + math.sin(time * 0.33) * 0.05 - mouse.sy * 0.09)
    PointCamAtCoord(camera, view.at.x + math.sin(time * 0.9) * 0.006 + math.sin(time * 1.7) * 0.003, view.at.y, view.at.z + math.sin(time * 1.1) * 0.006)
    SetCamFov(camera, view.fov)
    SetCamNearDof(camera, 0.2)
    SetCamFarDof(camera, #(view.at - view.from) + (scene.indoor and 3.5 or 7.0))
    SetUseHiDof()
end

function Camera.close()
    if camera then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(camera, false)
    end
    camera, view, travel = nil, nil, nil
end

return Camera
