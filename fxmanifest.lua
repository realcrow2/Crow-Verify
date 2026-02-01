fx_version 'cerulean'
game 'gta5'

author 'Crow'
description 'Discord Verification System - Auto assigns verified role on join with advanced features'
version '2.0.0'

-- Load order matters
server_scripts {
    'config.lua',
    'config_loader.lua', -- Safely loads optional config_secret.lua
    'server.lua'
}

client_scripts {
    'config.lua',
    'client.lua'
}

-- Optional dependencies
dependencies {
    -- Add any dependencies here if needed
}
