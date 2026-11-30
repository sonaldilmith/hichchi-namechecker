fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hichchi-namechecker'
author 'Sonal Dilmith / Harry Development'
description 'Flexible namecheker script for fivem servers'
version '2.6.8'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'shared/config.lua',
    'shared/whitelist.lua',
    'shared/database.lua',
    'shared/webhook.lua',
    'server/utils.lua',
    'server/validator.lua',
    'server/database.lua',
    'server/logger.lua',
    'server/card.lua',
    'server/main.lua'
}

dependency 'oxmysql'
