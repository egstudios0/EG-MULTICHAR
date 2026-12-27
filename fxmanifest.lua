fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'eg-multichar'
author 'EG Studios'
description 'EG-MULTICHAR. Character selection for Qbox, QBCore and ESX: three characters sit together in five places, then the camera flies across the map to the chosen one'
version '1.2.0'

shared_scripts {
    '@ox_lib/init.lua',
    'bridge/init.lua',                  -- language and framework
}

client_scripts {
    'bridge/client.lua',                -- what QBCore and ESX have in common
    'bridge/framework/qbx_client.lua',
    'bridge/framework/qb_client.lua',
    'bridge/framework/esx_client.lua',
    'bridge/clothes.lua',
    'bridge/weather.lua',
    'client/stage.lua',
    'client/arrival.lua',
    'client/main.lua',
    'client/editor.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'bridge/framework/qb_server.lua',
    'bridge/framework/esx_server.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'config.lua',
    'client/modules/*.lua',
    'shared/*.lua',
    'data/*.lua',
    'locales/*.json',
    'html/**/*',
}

dependencies {
    '/onesync',
    'ox_lib',
    'oxmysql',
}

-- Files that stay open when the script is sold with asset escrow
escrow_ignore {
    'config.lua',
    'bridge/*.lua',
    'bridge/framework/*.lua',
    'data/*.lua',
    'locales/*.json',
}
