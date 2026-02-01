# CrowVerify - Discord Verification System

A comprehensive Discord verification system for FiveM servers that automatically assigns verified roles to players when they join.

## Features

- ✅ **Automatic Verification** - Players are automatically verified when they join
- 🔒 **Discord Requirement** - Optionally require Discord to join the server
- 🎯 **Manual Commands** - Admin commands to verify/unverify players
- 📊 **Webhook Logging** - Log all verification actions to Discord
- ⚡ **Rate Limiting** - Built-in rate limiting to prevent API abuse
- 💾 **Caching System** - Caches verification status to reduce API calls
- 🔍 **Check Command** - Check if a player is verified
- 🔄 **Refresh Command** - Force refresh a player's verification status

## Installation

1. Download and place the resource in your `resources` folder
2. Add `ensure CrowVerify` to your `server.cfg`
3. Configure the resource (see Configuration below)

## Configuration

### Method 1: Using Server Convars (Recommended)

Add these to your `server.cfg`:
```cfg
set discord_bot_token "YOUR_BOT_TOKEN"
set discord_guild_id "YOUR_GUILD_ID"
set discord_webhook_url "YOUR_WEBHOOK_URL"
```

### Method 2: Using config_secret.lua

1. Copy `config_secret.lua.example` to `config_secret.lua`
2. Fill in your Discord bot token, guild ID, and webhook URL
3. **IMPORTANT**: Add `config_secret.lua` to your `.gitignore` to keep it secure

## Getting Your Discord Bot Token

1. Go to [Discord Developer Portal](https://discord.com/developers/applications)
2. Create a new application or select an existing one
3. Go to the "Bot" section
4. Click "Reset Token" or copy your existing token
5. Make sure the bot has the following permissions:
   - Manage Roles
   - View Channels
   - Read Members

## Getting Your Guild ID

1. Enable Developer Mode in Discord (Settings > Advanced > Developer Mode)
2. Right-click your Discord server
3. Click "Copy Server ID"

## Getting Your Role IDs

1. Enable Developer Mode in Discord
2. Right-click the role you want to use
3. Click "Copy Role ID"

## Commands

### Player Commands

- `/verify` - Verify yourself (if you have permission)
- `/checkverify [playerID]` - Check if you or another player is verified

### Admin Commands

- `/verify [playerID]` - Manually verify a player
- `/unverify [playerID]` - Remove verification from a player
- `/refreshverify [playerID]` - Force refresh a player's verification status

## Permissions

Add these to your server.cfg or use your permission system:

```
add_ace group.admin discord.verify allow
add_ace group.admin discord.unverify allow
```

## Configuration Options

Edit `config.lua` to customize:

- `Config.CheckOnJoin` - Automatically verify players on join (default: true)
- `Config.RequireDiscord` - Kick players without Discord (default: true)
- `Config.VerificationDelay` - Delay before checking verification (ms)
- `Config.RateLimitDelay` - Delay between API calls (ms)
- `Config.Debug` - Enable debug logging
- Customize command names and messages

## Troubleshooting

### Bot not working?
- Make sure your bot token is correct
- Ensure the bot is in your Discord server
- Check that the bot has the required permissions

### Players not getting verified?
- Check the server console for errors
- Enable `Config.Debug = true` for detailed logging
- Verify your role IDs are correct

### Rate limit errors?
- Increase `Config.RateLimitDelay` in config.lua
- The system automatically handles rate limits, but you may need to wait

## Support

For issues or questions, please check the server console logs with debug mode enabled.

## License

This resource is provided as-is. Feel free to modify it for your needs.

