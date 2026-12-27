-- /charscene: an admin looks at every place and moves it. What is saved counts for everybody at once.
local editing = false
local STEP, TURN = 0.05, 1.5

local function pressed(control) return IsDisabledControlPressed(0, control) end
local function hit(control) return IsDisabledControlJustPressed(0, control) end

RegisterNetEvent('eg-multichar:edit', function()
    if editing or Stage.isOpen() then return end
    editing = true
    local ped = PlayerPedId()
    local back, heading = GetEntityCoords(ped), GetEntityHeading(ped)
    DoScreenFadeOut(250)
    Wait(300)
    Bridge.weather(false)
    LocalPlayer.state:set('laMenu', true, false)
    for name, data in pairs(lib.callback.await('eg-multichar:placed', false) or {}) do Stage.place(name, data) end
    local index, part, changed = 1, 0, false
    local seats = { { id = false, gender = 0 }, { id = false, gender = 1 }, { id = false, gender = 0 } }

    local function show()
        Stage.open(Stage.scenes[index].name, seats, math.max(part, 1))
        DoScreenFadeIn(300)
    end
    local function text(message)
        local scene = Stage.scenes[index]
        UIEvent('editor', { scene = scene.name, part = part, x = scene.at.x, y = scene.at.y, z = scene.at.z, h = scene.at.w % 360, changed = changed, message = message })
    end
    show()
    text()
    while editing do
        Wait(0)
        local scene = Stage.current()
        local slow = pressed(21) and 0.2 or 1.0 -- Shift
        local dx = (pressed(35) and 1 or 0) - (pressed(34) and 1 or 0)
        local dy = (pressed(33) and 1 or 0) - (pressed(32) and 1 or 0)
        local dz = (pressed(172) and 1 or 0) - (pressed(173) and 1 or 0)
        local dh = (pressed(44) and 1 or 0) - (pressed(38) and 1 or 0)
        if dx ~= 0 or dy ~= 0 or dz ~= 0 or dh ~= 0 then
            local move = STEP * slow
            if part == 0 then
                -- Seen from the camera: D goes right, W goes away from it
                local turn = math.rad(scene.at.w)
                local x, y = -dx * move, dy * move
                scene.at = vec4(scene.at.x + x * math.cos(turn) - y * math.sin(turn), scene.at.y + x * math.sin(turn) + y * math.cos(turn),
                    scene.at.z + dz * move, scene.at.w + dh * TURN * slow)
            else
                local slot = scene.slots[part]
                slot.x, slot.y = slot.x - dx * move * 0.4, slot.y + dy * move * 0.4
                slot.z, slot.turn = (slot.z or 0.0) + dz * move * 0.3, (slot.turn or 0.0) + dh * TURN * slow
            end
            changed = true
            Stage.refresh()
            text()
        end
        if hit(37) then part = (part + 1) % 4 Stage.choose(math.max(part, 1), false) text() end -- Tab
        local step = (hit(175) and 1 or 0) - (hit(174) and 1 or 0)
        if step ~= 0 then
            DoScreenFadeOut(200)
            Wait(220)
            index = (index - 1 + step) % #Stage.scenes + 1
            part, changed = 0, false
            show()
            text()
        end
        if hit(191) then -- Enter
            local data = { x = scene.at.x, y = scene.at.y, z = scene.at.z, h = scene.at.w % 360, slots = {} }
            for i, slot in ipairs(scene.slots) do data.slots[i] = { x = slot.x, y = slot.y, z = slot.z or 0.0, turn = slot.turn or 0.0 } end
            local ok = lib.callback.await('eg-multichar:place', false, scene.name, data)
            if ok then changed = false end
            text(ok and locale('editor.saved') or locale('error.general'))
        end
        if hit(178) and lib.callback.await('eg-multichar:place', false, scene.name, nil) then -- Delete
            Stage.place(scene.name, nil)
            changed = false
            Stage.refresh()
            text(locale('editor.reset'))
        end
        if hit(177) then editing = false end -- Backspace
    end
    UIEvent('editor')
    DoScreenFadeOut(250)
    Wait(300)
    Stage.close()
    Stage.freePlayer()
    SetEntityCoordsNoOffset(ped, back.x, back.y, back.z, false, false, false)
    SetEntityHeading(ped, heading)
    Bridge.weather(true)
    LocalPlayer.state:set('laMenu', nil, false)
    DisplayRadar(true)
    Wait(500)
    DoScreenFadeIn(400)
end)
