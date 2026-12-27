-- The weather script stops while the screen is open, every place has its own sky. Add yours here.
---@param on boolean
function Bridge.weather(on)
    if Bridge.runs('Renewed-Weathersync') then LocalPlayer.state:set('syncWeather', on, false)
    elseif Bridge.runs('qb-weathersync') then TriggerEvent(on and 'qb-weathersync:client:EnableSync' or 'qb-weathersync:client:DisableSync')
    elseif Bridge.runs('cd_easytime') then TriggerEvent('cd_easytime:PauseSync', not on)
    elseif Bridge.runs('vSync') then TriggerEvent('vSync:toggle', on) end
end
