--[[
    Script: djv_discord
    Description: Discord Name Fetcher - Dependency resource that provides exports to get Discord usernames
    Author: DJV SCRIPTS|Dejvøxツ
    Version: 1.1.0

    This is a standalone dependency resource designed to be used by other FiveM resources.
    It fetches Discord usernames from the Discord API using a bot token.

    Exports:
    - GetDiscordName(source) - Returns cached Discord username (may be nil if not cached)
    - GetDiscordNameAsync(source, callback) - Fetches Discord username with callback (recommended)
    - GetDiscordAvatar(source) - Returns cached Discord avatar URL (may be nil if not cached)
    - GetDiscordAvatarAsync(source, callback) - Fetches Discord avatar URL with callback (recommended)
    - GetDiscordId(source) - Returns Discord ID
    - ClearCache(source) - Clears cache for a player
    - ClearAllCache() - Clears all cached names and avatars
]]

-- Cache to store Discord names and avatars
local discordNameCache = {}
local discordAvatarCache = {}

-- Debug print function
local function debugPrint(message)
    if Config.Debug then
        print('[DJV_DISCORD] ' .. message)
    end
end

-- Get Discord ID from player identifiers
local function getDiscordId(source)
    local identifiers = GetPlayerIdentifiers(source)

    for _, identifier in pairs(identifiers) do
        if string.find(identifier, "discord:") then
            local discordId = string.gsub(identifier, "discord:", "")
            return discordId
        end
    end

    return nil
end

-- Fetch Discord username from Discord API (with callback)
local function fetchDiscordUsername(discordId, callback)
    if not Config.BotToken or Config.BotToken == 'YOUR_BOT_TOKEN_HERE' then
        debugPrint('Bot token not configured!')
        if callback then callback(nil) end
        return
    end

    local endpoint = 'https://discord.com/api/v10/users/' .. discordId

    PerformHttpRequest(endpoint, function(statusCode, response, headers)
        if statusCode == 200 then
            local data = json.decode(response)
            if data and data.username then
                local fullName = data.username

                -- Add discriminator if it exists (older Discord accounts)
                if data.discriminator and data.discriminator ~= "0" then
                    fullName = fullName .. '#' .. data.discriminator
                end

                -- Construct avatar URL
                local avatarUrl = nil
                if data.avatar then
                    avatarUrl = string.format('https://cdn.discordapp.com/avatars/%s/%s.png?size=128', discordId, data.avatar)
                else
                    -- Use default Discord avatar
                    local defaultAvatar = (tonumber(discordId) >> 22) % 6
                    avatarUrl = string.format('https://cdn.discordapp.com/embed/avatars/%d.png', defaultAvatar)
                end

                -- Cache the results
                if Config.CacheEnabled then
                    discordNameCache[discordId] = {
                        name = fullName,
                        timestamp = os.time() * 1000
                    }
                    discordAvatarCache[discordId] = {
                        url = avatarUrl,
                        timestamp = os.time() * 1000
                    }
                end

                debugPrint('Fetched Discord name: ' .. fullName .. ' for ID: ' .. discordId)
                if callback then callback(fullName) end
            else
                if callback then callback(nil) end
            end
        else
            debugPrint('Failed to fetch Discord name. Status: ' .. statusCode)
            if callback then callback(nil) end
        end
    end, 'GET', '', {
        ['Authorization'] = 'Bot ' .. Config.BotToken,
        ['Content-Type'] = 'application/json'
    })
end

-- Get Discord name from cache
local function getCachedDiscordName(discordId)
    if not Config.CacheEnabled then
        return nil
    end

    local cached = discordNameCache[discordId]
    if cached then
        local currentTime = os.time() * 1000
        local age = currentTime - cached.timestamp

        if age < Config.CacheExpiry then
            debugPrint('Using cached Discord name: ' .. cached.name)
            return cached.name
        else
            -- Cache expired
            discordNameCache[discordId] = nil
        end
    end

    return nil
end

-- Main function to get Discord name (with callback for async API calls)
local function getDiscordName(source, callback)
    local discordId = getDiscordId(source)

    if not discordId then
        debugPrint('No Discord ID found for player ' .. source)
        if callback then callback(nil) end
        return nil
    end

    -- Check cache first
    local cachedName = getCachedDiscordName(discordId)
    if cachedName then
        if callback then callback(cachedName) end
        return cachedName
    end

    -- Fetch from Discord API (async)
    if callback then
        fetchDiscordUsername(discordId, callback)
    else
        fetchDiscordUsername(discordId, function(name)
            -- Name will be cached, no callback needed
        end)
    end

    return nil -- Returns nil immediately, use callback for actual value
end

-- Export: Get Discord name (synchronous - returns cached or nil)
exports('GetDiscordName', function(source)
    local discordId = getDiscordId(source)
    if discordId then
        return getCachedDiscordName(discordId)
    end
    return nil
end)

-- Export: Get Discord name with callback (async - always fetches)
exports('GetDiscordNameAsync', function(source, callback)
    getDiscordName(source, callback)
end)

-- Export: Get Discord ID only
exports('GetDiscordId', function(source)
    return getDiscordId(source)
end)

-- Export: Clear cache for a specific player
exports('ClearCache', function(source)
    local discordId = getDiscordId(source)
    if discordId then
        local cleared = false
        if discordNameCache[discordId] then
            discordNameCache[discordId] = nil
            cleared = true
        end
        if discordAvatarCache[discordId] then
            discordAvatarCache[discordId] = nil
            cleared = true
        end
        if cleared then
            debugPrint('Cleared cache for Discord ID: ' .. discordId)
            return true
        end
    end
    return false
end)

-- Export: Clear all cache
exports('ClearAllCache', function()
    discordNameCache = {}
    discordAvatarCache = {}
    debugPrint('Cleared all Discord name and avatar cache')
    return true
end)

-- Get cached Discord avatar
local function getCachedDiscordAvatar(discordId)
    if not Config.CacheEnabled then
        return nil
    end

    local cached = discordAvatarCache[discordId]
    if cached then
        local currentTime = os.time() * 1000
        local age = currentTime - cached.timestamp

        if age < Config.CacheExpiry then
            debugPrint('Using cached Discord avatar for ID: ' .. discordId)
            return cached.url
        else
            -- Cache expired
            discordAvatarCache[discordId] = nil
        end
    end

    return nil
end

-- Export: Get Discord avatar URL (synchronous - returns cached or nil)
exports('GetDiscordAvatar', function(source)
    local discordId = getDiscordId(source)
    if discordId then
        local cachedAvatar = getCachedDiscordAvatar(discordId)
        if cachedAvatar then
            return cachedAvatar
        end

        -- Trigger fetch if not cached (will be available after fetch completes)
        getDiscordName(source, function() end)
    end
    return nil
end)

-- Main function to get Discord avatar (with callback for async API calls)
local function getDiscordAvatar(source, callback)
    local discordId = getDiscordId(source)

    if not discordId then
        debugPrint('No Discord ID found for player ' .. source)
        if callback then callback(nil) end
        return nil
    end

    -- Check cache first
    local cachedAvatar = getCachedDiscordAvatar(discordId)
    if cachedAvatar then
        if callback then callback(cachedAvatar) end
        return cachedAvatar
    end

    -- Fetch from Discord API (async) - this will cache both name and avatar
    fetchDiscordUsername(discordId, function(name)
        -- After fetching, get the cached avatar
        local avatarUrl = getCachedDiscordAvatar(discordId)
        if callback then callback(avatarUrl) end
    end)

    return nil -- Returns nil immediately, use callback for actual value
end

-- Export: Get Discord avatar with callback (async - always fetches if not cached)
exports('GetDiscordAvatarAsync', function(source, callback)
    getDiscordAvatar(source, callback)
end)

-- Server event: Request Discord name
RegisterServerEvent('djv_discord:requestName')
AddEventHandler('djv_discord:requestName', function()
    local _source = source
    getDiscordName(_source, function(name)
        TriggerClientEvent('djv_discord:receiveName', _source, name)
    end)
end)

-- Preload Discord names when players connect
AddEventHandler('playerConnecting', function()
    local _source = source

    -- Wait a bit for identifiers to load
    SetTimeout(2000, function()
        getDiscordName(_source, function(name)
            if name then
                debugPrint('Preloaded Discord name for player ' .. _source .. ': ' .. name)
            else
                debugPrint('Failed to preload Discord name for player ' .. _source)
            end
        end)
    end)
end)

-- Clear cache for disconnected players (optional cleanup)
AddEventHandler('playerDropped', function()
    local source = source
    local discordId = getDiscordId(source)

    if discordId and discordNameCache[discordId] then
        -- Optionally keep cache or clear it
        -- discordNameCache[discordId] = nil
    end
end)

-- Info message on resource start
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        print('^2[DJV_DISCORD]^7 Discord Name Fetcher started successfully!')

        if not Config.BotToken or Config.BotToken == 'YOUR_BOT_TOKEN_HERE' then
            print('^3[DJV_DISCORD]^7 WARNING: Bot token not configured! Please set it in config.lua')
            print('^3[DJV_DISCORD]^7 Get a bot token from: https://discord.com/developers/applications')
        else
            print('^2[DJV_DISCORD]^7 Bot token configured. Discord names will be fetched from API.')
        end

        if Config.CacheEnabled then
            print('^2[DJV_DISCORD]^7 Caching enabled. Cache expiry: ' .. (Config.CacheExpiry / 1000) .. ' seconds')
        end
    end
end)
