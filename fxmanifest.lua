fx_version 'cerulean'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

game 'rdr3'
lua54 'yes'

author 'DB Scripts'
description 'Boat Docks for RedM: buy, sell, park and pull out boats. Based on bcc-boats.'
version '1.3.0'

shared_script 'shared/config.lua'

client_scripts {
    'client/utils.lua',
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/database.lua',
    'server/main.lua',
    'server/version.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/css/style.css',
    'ui/js/app.js',
    'ui/fonts/*.ttf',
    'ui/fonts/*-OFL.txt'
}

dependencies {
    'vorp_core',
    'vorp_inventory',
    'oxmysql'
}