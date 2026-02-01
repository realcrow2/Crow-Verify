-- Discord Verification System - Server Side
-- Improved version with better error handling, rate limiting, and features

local verifiedCache = {} -- Cache to avoid repeated API calls
local rateLimitQueue = {} -- Queue for rate limiting
local isProcessingQueue = false

-- Utility Functions
function GetDiscordId(src)
    local identifiers = GetPlayerIdentifiers(src)
    for _, id in pairs(identifiers) do
        if string.match(id, "discord:") then
            return string.gsub(id, "discord:", "")
        end
    end
    return nil
end

function GetPlayerNameSafe(src)
    local name = GetPlayerName(src)
    return name or "Unknown"
end

function Log(message, level)
    level = level or "INFO"
    local prefix = "^2[Discord Verify]^0"
    if level == "ERROR" then
        prefix = "^1[Discord Verify - ERROR]^0"
    elseif level == "WARN" then
        prefix = "^3[Discord Verify - WARN]^0"
    elseif level == "DEBUG" then
        prefix = "^5[Discord Verify - DEBUG]^0"
    end
    print(string.format("%s %s", prefix, message))
end

-- Rate Limiting System
function ProcessRateLimitQueue()
    if isProcessingQueue or #rateLimitQueue == 0 then
        return
    end
    
    isProcessingQueue = true
    Citizen.CreateThread(function()
        while #rateLimitQueue > 0 do
            local request = table.remove(rateLimitQueue, 1)
            request.func()
            Wait(Config.RateLimitDelay or 100)
        end
        isProcessingQueue = false
    end)
end

function QueueDiscordRequest(func)
    table.insert(rateLimitQueue, {func = func})
    ProcessRateLimitQueue()
end

-- Discord API Functions
function DiscordRequest(method, endpoint, jsondata, callback)
    if not Config.BotToken or Config.BotToken == "YOUR_BOT_TOKEN_HERE" then
        Log("Bot token not configured!", "ERROR")
        if callback then callback(401, nil) end
        return
    end
    
    local url = "https://discord.com/api/v10" .. endpoint
    PerformHttpRequest(url, function(err, text, headers)
        if err == 429 then
            -- Rate limited - retry after delay
            local retryAfter = 1
            if headers and headers["retry-after"] then
                retryAfter = tonumber(headers["retry-after"]) or 1
            end
            Log(string.format("Rate limited! Retrying after %s seconds...", retryAfter), "WARN")
            Wait(retryAfter * 1000)
            DiscordRequest(method, endpoint, jsondata, callback)
            return
        elseif err ~= 200 and err ~= 204 then
            Log(string.format("API Error - Status: %s | Endpoint: %s", tostring(err), endpoint), "ERROR")
            if Config.Debug and text then
                Log("Response: " .. tostring(text), "DEBUG")
            end
        else
            if Config.Debug then
                Log(string.format("SUCCESS: %s %s", method, endpoint), "DEBUG")
            end
        end
        if callback then callback(err, text) end
    end, method, jsondata and json.encode(jsondata) or "", {
        ["Content-Type"] = "application/json",
        ["Authorization"] = "Bot " .. Config.BotToken
    })
end

function SendWebhookLog(playerName, discordId, action, adminName)
    if not Config.WebhookURL or Config.WebhookURL == "" then
        return
    end
    
    local color = 65280 -- Green
    local title = "✅ Player Verified"
    local description = string.format("**Player:** %s\n**Discord ID:** <@%s>\n**Time:** <t:%s:F>", playerName, discordId, os.time())
    
    if action == "unverified" then
        color = 16711680 -- Red
        title = "❌ Player Unverified"
        description = string.format("**Player:** %s\n**Discord ID:** <@%s>\n**Admin:** %s\n**Time:** <t:%s:F>", playerName, discordId, adminName or "System", os.time())
    elseif action == "manual" then
        title = "🔧 Manually Verified"
        description = string.format("**Player:** %s\n**Discord ID:** <@%s>\n**Admin:** %s\n**Time:** <t:%s:F>", playerName, discordId, adminName or "Console", os.time())
    end
    
    local embed = {
        {
            ["title"] = title,
            ["description"] = description,
            ["color"] = color,
            ["footer"] = {
                ["text"] = "Discord Verification System"
            },
            ["timestamp"] = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }
    }
    
    PerformHttpRequest(Config.WebhookURL, function(err, text, headers) 
        if err ~= 200 and err ~= 204 and Config.Debug then
            Log("Webhook error: " .. tostring(err), "WARN")
        end
    end, 'POST', json.encode({embeds = embed}), {
        ['Content-Type'] = 'application/json'
    })
end

function CheckIfUserHasRole(discordId, roleId, callback)
    -- Check cache first
    local cacheKey = discordId .. "_" .. roleId
    if verifiedCache[cacheKey] then
        if os.time() - verifiedCache[cacheKey].time < 300 then -- Cache for 5 minutes
            callback(verifiedCache[cacheKey].hasRole)
            return
        end
    end
    
    local endpoint = string.format("/guilds/%s/members/%s", Config.GuildId, discordId)
    QueueDiscordRequest(function()
        DiscordRequest("GET", endpoint, nil, function(err, text)
            if err == 200 and text then
                local data = json.decode(text)
                if data and data.roles then
                    local hasRole = false
                    for _, role in pairs(data.roles) do
                        if role == roleId then
                            hasRole = true
                            break
                        end
                    end
                    -- Update cache
                    verifiedCache[cacheKey] = {
                        hasRole = hasRole,
                        time = os.time()
                    }
                    callback(hasRole)
                    return
                end
            elseif err == 404 then
                Log(string.format("User %s not found in Discord server", discordId), "WARN")
            end
            callback(false)
        end)
    end)
end

function AddDiscordRole(discordId, roleId, callback)
    local endpoint = string.format("/guilds/%s/members/%s/roles/%s", Config.GuildId, discordId, roleId)
    QueueDiscordRequest(function()
        DiscordRequest("PUT", endpoint, nil, function(err, text)
            if Config.Debug then
                Log(string.format("Adding role %s to user %s (Status: %s)", roleId, discordId, tostring(err)), "DEBUG")
            end
            -- Clear cache
            local cacheKey = discordId .. "_" .. roleId
            verifiedCache[cacheKey] = nil
            if callback then callback(err == 200 or err == 204) end
        end)
    end)
end

function RemoveDiscordRole(discordId, roleId, callback)
    local endpoint = string.format("/guilds/%s/members/%s/roles/%s", Config.GuildId, discordId, roleId)
    QueueDiscordRequest(function()
        DiscordRequest("DELETE", endpoint, nil, function(err, text)
            if Config.Debug then
                Log(string.format("Removing role %s from user %s (Status: %s)", roleId, discordId, tostring(err)), "DEBUG")
            end
            -- Clear cache
            local cacheKey = discordId .. "_" .. roleId
            verifiedCache[cacheKey] = nil
            if callback then callback(err == 200 or err == 204) end
        end)
    end)
end

function VerifyPlayer(src, adminName)
    local playerName = GetPlayerNameSafe(src)
    local discordId = GetDiscordId(src)
    
    if not discordId then
        return false, "Player has no Discord linked"
    end
    
    CheckIfUserHasRole(discordId, Config.VerifiedRole, function(hasRole)
        if hasRole then
            TriggerClientEvent('discord-verify:notify', src, Config.Messages.alreadyVerified)
            if Config.Debug then
                Log(string.format("%s is already verified", playerName), "DEBUG")
            end
            return
        end
        
        AddDiscordRole(discordId, Config.VerifiedRole, function(success)
            if success then
                RemoveDiscordRole(discordId, Config.UnverifiedRole)
                TriggerClientEvent('discord-verify:notify', src, Config.Messages.verified)
                SendWebhookLog(playerName, discordId, adminName and "manual" or "auto", adminName)
                Log(string.format("%s verified successfully! (Discord: %s)", playerName, discordId), "INFO")
            else
                TriggerClientEvent('discord-verify:notify', src, "❌ Failed to verify. Please contact an administrator.")
                Log(string.format("Failed to verify %s", playerName), "ERROR")
            end
        end)
    end)
    
    return true
end

function UnverifyPlayer(src, adminName)
    local playerName = GetPlayerNameSafe(src)
    local discordId = GetDiscordId(src)
    
    if not discordId then
        return false, "Player has no Discord linked"
    end
    
    RemoveDiscordRole(discordId, Config.VerifiedRole, function(success)
        if success then
            AddDiscordRole(discordId, Config.UnverifiedRole)
            TriggerClientEvent('discord-verify:notify', src, Config.Messages.unverified)
            SendWebhookLog(playerName, discordId, "unverified", adminName)
            Log(string.format("%s unverified by %s", playerName, adminName or "System"), "INFO")
        else
            Log(string.format("Failed to unverify %s", playerName), "ERROR")
        end
    end)
    
    return true
end

-- Connection Handler
AddEventHandler("playerConnecting", function(name, setKickReason, deferrals)
    if not Config.RequireDiscord then
        return
    end
    
    local src = source
    deferrals.defer()
    Wait(100)
    deferrals.update(Config.Messages.checking)
    
    local discordId = GetDiscordId(src)
    if not discordId then
        deferrals.done(Config.Messages.noDiscord)
        Log(string.format("Blocked: %s (No Discord linked)", name), "WARN")
        return
    end
    
    if Config.Debug then
        Log(string.format("%s connecting (Discord: %s)", name, discordId), "DEBUG")
    end
    
    deferrals.done()
end)

-- Join Handler
AddEventHandler("playerJoining", function()
    if not Config.CheckOnJoin then
        return
    end
    
    local src = source
    local playerName = GetPlayerNameSafe(src)
    local discordId = GetDiscordId(src)
    
    if discordId then
        Wait(Config.VerificationDelay or 2000)
        VerifyPlayer(src)
    end
end)

-- Commands
RegisterCommand(Config.CommandName or "verify", function(source, args, rawCommand)
    local adminName = source == 0 and "Console" or GetPlayerNameSafe(source)
    
    if source ~= 0 and not IsPlayerAceAllowed(source, Config.VerifyPermission or "discord.verify") then
        TriggerClientEvent('discord-verify:notify', source, "❌ You don't have permission to use this command.")
        return
    end
    
    if args[1] then
        local targetId = tonumber(args[1])
        if targetId and GetPlayerName(targetId) then
            local targetName = GetPlayerNameSafe(targetId)
            local success, error = VerifyPlayer(targetId, adminName)
            if not success then
                if source == 0 then
                    Log(error, "ERROR")
                else
                    TriggerClientEvent('discord-verify:notify', source, "❌ " .. error)
                end
            end
        else
            local message = "❌ Player not found!"
            if source == 0 then
                Log(message, "ERROR")
            else
                TriggerClientEvent('discord-verify:notify', source, message)
            end
        end
    else
        -- Verify self
        if source == 0 then
            Log("Usage: verify [playerID]", "INFO")
        else
            VerifyPlayer(source, nil)
        end
    end
end, false)

RegisterCommand(Config.CheckCommandName or "checkverify", function(source, args, rawCommand)
    local src = source
    local targetId = tonumber(args[1]) or src
    
    if src ~= 0 and targetId ~= src and not IsPlayerAceAllowed(src, Config.VerifyPermission or "discord.verify") then
        TriggerClientEvent('discord-verify:notify', src, "❌ You don't have permission to check other players.")
        return
    end
    
    if not GetPlayerName(targetId) then
        TriggerClientEvent('discord-verify:notify', src, "❌ Player not found!")
        return
    end
    
    local playerName = GetPlayerNameSafe(targetId)
    local discordId = GetDiscordId(targetId)
    
    if not discordId then
        TriggerClientEvent('discord-verify:notify', src, "❌ Player has no Discord linked!")
        return
    end
    
    CheckIfUserHasRole(discordId, Config.VerifiedRole, function(hasRole)
        local message = string.format("ℹ️ %s is %sverified", playerName, hasRole and "" or "NOT ")
        TriggerClientEvent('discord-verify:notify', src, message)
        if src == 0 then
            Log(message, "INFO")
        end
    end)
end, false)

RegisterCommand(Config.UnverifyCommandName or "unverify", function(source, args, rawCommand)
    local adminName = source == 0 and "Console" or GetPlayerNameSafe(source)
    
    if source ~= 0 and not IsPlayerAceAllowed(source, Config.UnverifyPermission or "discord.unverify") then
        TriggerClientEvent('discord-verify:notify', source, "❌ You don't have permission to use this command.")
        return
    end
    
    if args[1] then
        local targetId = tonumber(args[1])
        if targetId and GetPlayerName(targetId) then
            UnverifyPlayer(targetId, adminName)
        else
            local message = "❌ Player not found!"
            if source == 0 then
                Log(message, "ERROR")
            else
                TriggerClientEvent('discord-verify:notify', source, message)
            end
        end
    else
        local message = string.format("Usage: %s [playerID]", Config.UnverifyCommandName or "unverify")
        if source == 0 then
            Log(message, "INFO")
        else
            TriggerClientEvent('discord-verify:notify', source, message)
        end
    end
end, false)

RegisterCommand(Config.RefreshCommandName or "refreshverify", function(source, args, rawCommand)
    if source ~= 0 and not IsPlayerAceAllowed(source, Config.VerifyPermission or "discord.verify") then
        TriggerClientEvent('discord-verify:notify', source, "❌ You don't have permission to use this command.")
        return
    end
    
    local targetId = tonumber(args[1]) or source
    
    if source ~= 0 and targetId ~= source and not IsPlayerAceAllowed(source, Config.VerifyPermission or "discord.verify") then
        TriggerClientEvent('discord-verify:notify', source, "❌ You don't have permission to refresh other players.")
        return
    end
    
    if not GetPlayerName(targetId) then
        TriggerClientEvent('discord-verify:notify', source, "❌ Player not found!")
        return
    end
    
    local playerName = GetPlayerNameSafe(targetId)
    local discordId = GetDiscordId(targetId)
    
    if not discordId then
        TriggerClientEvent('discord-verify:notify', source, "❌ Player has no Discord linked!")
        return
    end
    
    -- Clear cache
    local cacheKey = discordId .. "_" .. Config.VerifiedRole
    verifiedCache[cacheKey] = nil
    
    VerifyPlayer(targetId, source == 0 and "Console" or GetPlayerNameSafe(source))
    TriggerClientEvent('discord-verify:notify', source, string.format("🔄 Refreshing verification for %s...", playerName))
end, false)

-- Cleanup cache periodically
Citizen.CreateThread(function()
    while true do
        Wait(300000) -- Every 5 minutes
        local currentTime = os.time()
        for key, data in pairs(verifiedCache) do
            if currentTime - data.time > 300 then
                verifiedCache[key] = nil
            end
        end
    end
end)

-- Startup
Citizen.CreateThread(function()
    Wait(1000)
    print("^2========================================^0")
    print("^2  Discord Verification System v2.0    ^0")
    print("^2  Status: ^2✓^0 LOADED                  ^0")
    print("^2========================================^0")
    
    if Config.BotToken == "YOUR_BOT_TOKEN_HERE" or not Config.BotToken then
        Log("WARNING: Bot token not configured! Use convars or config_secret.lua", "WARN")
    end
    if Config.GuildId == "YOUR_GUILD_ID_HERE" or not Config.GuildId then
        Log("WARNING: Guild ID not configured!", "WARN")
    end
    
    Log("Commands loaded: verify, checkverify, unverify, refreshverify", "INFO")
end)
