-- Config Loader - Safely loads optional config_secret.lua
-- This file ensures config_secret.lua is loaded if it exists

local function LoadSecretConfig()
    local file = LoadResourceFile(GetCurrentResourceName(), "config_secret.lua")
    if file then
        local func, err = load(file, "@config_secret.lua")
        if func then
            func()
            print("^2[Discord Verify]^0 Loaded config_secret.lua")
        else
            print("^1[Discord Verify]^0 Error loading config_secret.lua: " .. tostring(err))
        end
    end
end

LoadSecretConfig()

