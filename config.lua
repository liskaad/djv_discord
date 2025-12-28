--[[
    DJV Discord Name Fetcher - Configuration

    This is a dependency resource that provides Discord information exports
    for use by other FiveM resources. Configure your Discord bot token below
    and ensure this resource starts BEFORE any scripts that depend on it.
]]

Config = {}

-- Discord Bot Token (Get from https://discord.com/developers/applications)
-- Create a bot, enable required intents, and copy the token here
-- This token is kept private on your server and never shared
Config.BotToken = 'YOUR_BOT_TOKEN_HERE'

-- Cache Settings
Config.CacheEnabled = true -- Enable caching to reduce API calls
Config.CacheExpiry = 300000 -- Cache expiry time in milliseconds (5 minutes)

-- Debug Mode
Config.Debug = false -- Enable debug messages in console
