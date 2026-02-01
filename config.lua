Config = {}

-- Discord Configuration
-- Priority: config_secret.lua > server.cfg convars > defaults
Config.BotToken = GetConvar("discord_bot_token", "YOUR_BOT_TOKEN")
Config.GuildId = GetConvar("discord_guild_id", "YOUR_Guild_ID")
Config.WebhookURL = GetConvar("discord_webhook_url", "YOUR_WEBHOOK")

-- Override with config_secret.lua if it exists (loaded after this file)
-- config_secret.lua will set Config.BotToken, Config.GuildId, Config.WebhookURL

-- Role IDs
Config.VerifiedRole = "ROLE_ID"
Config.UnverifiedRole = "ROLE_ID"

-- Messages
Config.Messages = {
    checking = "🔍 Checking Discord connection...",
    noDiscord = "❌ You must have Discord running and linked to FiveM to join this server.",
    verified = "✅ You have been verified! Check your Discord roles.",
    alreadyVerified = "ℹ️ You are already verified.",
    unverified = "⚠️ Your verification has been removed.",
    verifiedColor = {0, 255, 0},
    errorColor = {255, 0, 0},
    infoColor = {0, 150, 255}
}

-- Settings
Config.Debug = false
Config.CheckOnJoin = true -- Automatically verify players on join
Config.RequireDiscord = true -- Kick players without Discord
Config.VerificationDelay = 2000 -- Delay before checking verification (ms)
Config.RateLimitDelay = 100 -- Delay between API calls to avoid rate limits (ms)

-- Command Settings
Config.CommandName = "verify"
Config.CheckCommandName = "checkverify"
Config.UnverifyCommandName = "unverify"
Config.RefreshCommandName = "refreshverify"

-- Permissions (ace permissions)
Config.VerifyPermission = "discord.verify" -- Permission to use verify commands
Config.UnverifyPermission = "discord.unverify" -- Permission to unverify players