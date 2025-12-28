# DJV Discord Name Fetcher

A FiveM dependency resource that fetches Discord usernames from player sources using the Discord API. This resource provides exports that can be used by other resources to get player Discord information.

## Features

- Fetches actual Discord usernames (not just IDs)
- Caching system to reduce API calls
- Multiple export functions for easy integration
- Automatic preloading on player connect
- Debug mode for troubleshooting
- Standalone dependency - no framework required
- Works with any FiveM resource that needs Discord information

## Installation

1. Copy the `djv_discord` folder to your server's resources directory
2. Add `ensure djv_discord` to your `server.cfg` **BEFORE** any scripts that depend on it
3. Configure your Discord Bot Token (see setup below)

## Discord Bot Setup

1. Go to [Discord Developer Portal](https://discord.com/developers/applications)
2. Click "New Application" and give it a name
3. Go to the "Bot" section
4. Click "Add Bot"
5. Under "TOKEN", click "Reset Token" and copy it
6. Enable these Privileged Gateway Intents:
   - SERVER MEMBERS INTENT
   - MESSAGE CONTENT INTENT (optional)
7. Paste the token in `config.lua`:
   ```lua
   Config.BotToken = 'YOUR_BOT_TOKEN_HERE'
   ```

## Configuration

Edit `config.lua`:

```lua
Config.BotToken = 'YOUR_BOT_TOKEN_HERE'  -- Your Discord bot token
Config.CacheEnabled = true                -- Enable/disable caching
Config.CacheExpiry = 300000               -- Cache duration (5 minutes)
Config.Debug = false                      -- Enable debug messages
```

## Exports

### GetDiscordName (Cached Only)
Gets the Discord username for a player from cache. Returns immediately but may return `nil` if not cached yet.

```lua
-- Server-side usage - Returns cached name or nil
local discordName = exports['djv_discord']:GetDiscordName(source)
if discordName then
    print('Discord name: ' .. discordName)
else
    print('Not in cache yet')
end
```

### GetDiscordNameAsync (Recommended)
Gets the Discord username for a player with a callback. Always fetches from cache or API.

```lua
-- Server-side usage - Use callback for reliable results
exports['djv_discord']:GetDiscordNameAsync(source, function(discordName)
    if discordName then
        print('Discord name: ' .. discordName)
        -- Use the name here (send to client, store in DB, etc.)
    else
        print('Discord not linked or API error')
    end
end)
```

### GetDiscordId
Gets the Discord ID for a player.

```lua
local discordId = exports['djv_discord']:GetDiscordId(source)
print('Discord ID: ' .. (discordId or 'Not found'))
```

### ClearCache
Clears the cache for a specific player.

```lua
exports['djv_discord']:ClearCache(source)
```

### ClearAllCache
Clears all cached Discord names.

```lua
exports['djv_discord']:ClearAllCache()
```

## Integration with Other Scripts

This resource is designed to be used as a dependency by other scripts. Simply check if the resource is running and call the exports.

### Example 1: Basic Discord Name Retrieval (Async - Recommended)
```lua
-- In your server-side script - Best for reliability
-- Use this in commands, events, or when you need the name immediately
if GetResourceState('djv_discord') == 'started' then
    exports['djv_discord']:GetDiscordNameAsync(source, function(discordName)
        if discordName then
            print('Player Discord name: ' .. discordName)
            -- Use the name here
        else
            -- Fallback to FiveM name
            local fivemName = GetPlayerName(source)
            print('Using FiveM name: ' .. fivemName)
        end
    end)
end
```

### Example 2: Using Cached Names (Fast but may be nil)
```lua
-- Good for scripts that already preloaded names (like kill feeds)
-- Names are preloaded on player connect after 2 seconds
local function getPlayerDisplayName(source)
    if GetResourceState('djv_discord') == 'started' then
        local discordName = exports['djv_discord']:GetDiscordName(source)
        if discordName then
            return discordName
        end
    end

    -- Fallback to FiveM name
    return GetPlayerName(source)
end
```

### Example 3: Get Discord ID for Database Storage
```lua
-- Store Discord ID in database
local discordId = exports['djv_discord']:GetDiscordId(source)
if discordId then
    MySQL.Async.execute('UPDATE users SET discord_id = @discord WHERE identifier = @identifier', {
        ['@discord'] = discordId,
        ['@identifier'] = identifier
    })
end
```

### Example 4: Conditional Logic Based on Discord
```lua
-- Check if player has Discord linked
local discordId = exports['djv_discord']:GetDiscordId(source)
if not discordId then
    TriggerClientEvent('chat:addMessage', source, {
        args = {"System", "You need Discord linked to use this feature!"}
    })
    return
end
```

### Example 4: Use in fxmanifest.lua
```lua
-- Add djv_discord as a dependency in your resource
fx_version 'cerulean'
game 'gta5'

author 'Your Name'
description 'Your Resource'

dependencies {
    'djv_discord'  -- This ensures djv_discord starts before your resource
}

server_scripts {
    'server.lua'
}
```

## Notes

- The bot doesn't need to be in your Discord server
- The bot token is kept private on your server
- Caching reduces API calls and improves performance
- Discord must be linked to the player's FiveM account

## Support

For issues or questions, contact DJV SCRIPTS|Dejvøxツ

## Version

1.1.0 - Added async export for reliable Discord name fetching
