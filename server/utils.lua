HichchiNameChecker = HichchiNameChecker or {}

local function isResourceStarted(resourceName)
    if type(resourceName) ~= 'string' or type(GetResourceState) ~= 'function' then
        return false
    end

    local ok, state = pcall(GetResourceState, resourceName)
    return ok and state == 'started'
end

function HichchiNameChecker.DetectFramework()
    local requested = type(Config.Framework) == 'string' and Config.Framework:lower() or 'auto'

    if requested == 'qbox' or requested == 'qbx' or requested == 'qbx_core' then
        return 'qbox', isResourceStarted('qbx_core'), 'qbx_core'
    end

    if requested == 'qbcore' or requested == 'qb-core' or requested == 'qb' then
        return 'qbcore', isResourceStarted('qb-core'), 'qb-core'
    end

    if requested == 'esx' or requested == 'es_extended' then
        return 'esx', isResourceStarted('es_extended'), 'es_extended'
    end

    if requested ~= 'auto' then
        HichchiNameChecker.Debug(('Unknown Config.Framework value "%s"; falling back to auto detection.'):format(requested))
    end

    -- Qbox is checked first in case a server also starts a qb-core compatibility resource.
    if isResourceStarted('qbx_core') then
        return 'qbox', true, 'qbx_core'
    end

    if isResourceStarted('qb-core') then
        return 'qbcore', true, 'qb-core'
    end

    if isResourceStarted('es_extended') then
        return 'esx', true, 'es_extended'
    end

    return 'unknown', false, nil
end

local function safeString(value, fallback)
    if type(value) ~= 'string' or value == '' then
        return fallback or 'Unknown'
    end

    return value
end

function HichchiNameChecker.Debug(message, ...)
    if not Config.Debug then
        return
    end

    local parts = {}
    for index = 1, select('#', ...) do
        parts[#parts + 1] = tostring(select(index, ...))
    end
    local suffix = #parts > 0 and (' ' .. table.concat(parts, ' ')) or ''
    print(('[hichchi-namechecker] %s%s'):format(tostring(message), suffix))
end

function HichchiNameChecker.GetIdentifiers(playerSource)
    local identifiers = {
        discord = nil,
        license = nil,
        license2 = nil,
        fivem = nil
    }

    local ok, playerIdentifiers = pcall(GetPlayerIdentifiers, playerSource)
    if ok and type(playerIdentifiers) == 'table' then
        for _, identifier in ipairs(playerIdentifiers) do
            if type(identifier) == 'string' then
                if identifier:sub(1, 8) == 'license:' then
                    identifiers.license = identifier
                elseif identifier:sub(1, 9) == 'license2:' then
                    identifiers.license2 = identifier
                elseif identifier:sub(1, 8) == 'discord:' then
                    identifiers.discord = identifier
                elseif identifier:sub(1, 6) == 'fivem:' then
                    identifiers.fivem = identifier
                end
            end
        end
    end

    if GetPlayerIdentifierByType then
        if not identifiers.discord then
            identifiers.discord = GetPlayerIdentifierByType(playerSource, 'discord')
        end

        if not identifiers.license then
            identifiers.license = GetPlayerIdentifierByType(playerSource, 'license')
        end

        if not identifiers.license2 then
            identifiers.license2 = GetPlayerIdentifierByType(playerSource, 'license2')
        end

        if not identifiers.fivem then
            identifiers.fivem = GetPlayerIdentifierByType(playerSource, 'fivem')
        end
    end

    return identifiers
end

function HichchiNameChecker.BuildConnectionLogInfo(playerSource, playerName, identifiers)
    identifiers = identifiers or {}

    local ipAddress = nil
    if type(GetPlayerEndpoint) == 'function' then
        local ok, endpoint = pcall(GetPlayerEndpoint, playerSource)
        if ok and type(endpoint) == 'string' and endpoint ~= '' then
            -- FiveM commonly returns IPv4 with a port. Keep IPv6 intact.
            ipAddress = endpoint:match('^(%d+%.%d+%.%d+%.%d+):%d+$') or endpoint
        end
    end

    return {
        playerName = playerName,
        license = identifiers.license,
        license2 = identifiers.license2,
        discordId = identifiers.discord,
        fivemId = identifiers.fivem,
        ipAddress = ipAddress
    }
end

function HichchiNameChecker.GetUniqueLicenseValues(identifiers)
    local values = {}
    local seen = {}

    for _, key in ipairs({ 'license', 'license2' }) do
        local value = identifiers and identifiers[key]

        if type(value) == 'string' and value ~= '' and not seen[value] then
            values[#values + 1] = value
            seen[value] = true
        end
    end

    return values
end

function HichchiNameChecker.Trim(value)
    if type(value) ~= 'string' then
        return ''
    end

    return value:gsub('^%s+', ''):gsub('%s+$', '')
end

function HichchiNameChecker.Truncate(value, maxLength)
    value = safeString(value)
    maxLength = tonumber(maxLength) or 1000

    if #value <= maxLength then
        return value
    end

    return value:sub(1, math.max(1, maxLength - 3)) .. '...'
end

local function finishDeferral(deferrals, failureReason)
    Wait(0)

    local ok, err = pcall(function()
        if failureReason and failureReason ~= '' then
            deferrals.done(failureReason)
        else
            deferrals.done()
        end
    end)

    if not ok then
        print(('[hichchi-namechecker] Failed to finish connection deferral: %s'):format(tostring(err)))
    end
end

function HichchiNameChecker.Finish(deferrals, failureReason, cardData)
    if not failureReason or failureReason == '' then
        finishDeferral(deferrals)
        return
    end

    if not Config.UI or not Config.UI.enabled then
        finishDeferral(deferrals, failureReason)
        return
    end

    local cardOk, card = pcall(HichchiNameChecker.BuildRejectionCard, cardData or {})
    if not cardOk or type(card) ~= 'table' then
        HichchiNameChecker.Debug('Could not build rejection Adaptive Card:', tostring(card))
        finishDeferral(deferrals, failureReason)
        return
    end

    Wait(0)

    local presented, presentError = pcall(function()
        deferrals.presentCard(card)
    end)

    if not presented then
        HichchiNameChecker.Debug('Adaptive Card presentation failed:', tostring(presentError))
        finishDeferral(deferrals, failureReason)
        return
    end

    HichchiNameChecker.Debug('Single rejection card displayed; connection remains deferred and cannot be admitted.')
end


-- Return a reason when this account is exempt from character-name matching.
-- Entries may be full identifiers (discord:, license:, license2:) or raw IDs/hashes.
local function matchesIdentifierEntry(configuredValue, actualIdentifier, allowedPrefixes)
    if type(configuredValue) ~= 'string' or type(actualIdentifier) ~= 'string' then
        return false
    end

    configuredValue = HichchiNameChecker.Trim(configuredValue):lower()
    actualIdentifier = HichchiNameChecker.Trim(actualIdentifier):lower()

    if configuredValue == '' or actualIdentifier == '' then
        return false
    end

    if configuredValue:find(':', 1, true) then
        return configuredValue == actualIdentifier
    end

    for _, prefix in ipairs(allowedPrefixes) do
        if actualIdentifier == (prefix .. ':' .. configuredValue) then
            return true
        end
    end

    return false
end

function HichchiNameChecker.GetNameMatchExemption(identifiers)
    -- whitelist.lua is loaded before this file by fxmanifest.lua.
    -- Keep the checker here so there is no separately loaded checker module.
    local settings = HichchiNameCheckerWhitelist or {}
    if settings.enabled ~= true then
        return nil
    end

    identifiers = identifiers or {}

    local discordIds = type(settings.discordIds) == 'table' and settings.discordIds or {}
    local rockstarLicenses = type(settings.rockstarLicenses) == 'table' and settings.rockstarLicenses or {}

    for _, configuredId in ipairs(discordIds) do
        if matchesIdentifierEntry(configuredId, identifiers.discord, { 'discord' }) then
            return 'Discord ID exemption'
        end
    end

    local actualLicenses = {
        identifiers.license,
        identifiers.license2
    }

    for _, configuredLicense in ipairs(rockstarLicenses) do
        for _, actualLicense in ipairs(actualLicenses) do
            if matchesIdentifierEntry(configuredLicense, actualLicense, { 'license', 'license2' }) then
                return 'Rockstar license exemption'
            end
        end
    end

    return nil
end
