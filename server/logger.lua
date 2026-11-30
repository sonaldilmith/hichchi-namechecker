local function getWebhook(status, settings)
    if status == 'accepted' then
        return settings.acceptedWebhook
    end

    return settings.rejectedWebhook
end

local function cleanLine(value, fallback, maxLength)
    if value == nil then
        value = fallback or 'Not available'
    end

    value = tostring(value)
    value = value:gsub('[\r\n]+', ' ')
        :gsub('[%z\1-\8\11\12\14-\31]', '')
        :gsub('`', "'")

    if value == '' then
        value = fallback or 'Not available'
    end

    maxLength = tonumber(maxLength) or 240
    return HichchiNameChecker.Truncate(value, maxLength)
end

local function appendCodePanels(fields, fieldName, lines, maxLinesPerPanel)
    if type(lines) ~= 'table' or #lines == 0 then
        lines = { 'Not available' }
    end

    local panelIndex = 0
    local currentLines = {}
    local currentLength = 0
    local maxBodyLength = 950
    maxLinesPerPanel = math.max(1, tonumber(maxLinesPerPanel) or 12)

    local function flush()
        if #currentLines == 0 then
            return
        end

        panelIndex = panelIndex + 1
        local name = fieldName
        if panelIndex > 1 then
            name = ('%s (continued %d)'):format(fieldName, panelIndex)
        end

        local body = table.concat(currentLines, '\n')
        local value = ('```text\n%s\n```'):format(body)
        fields[#fields + 1] = {
            name = HichchiNameChecker.Truncate(name, 256),
            value = HichchiNameChecker.Truncate(value, 1024),
            inline = false
        }

        currentLines = {}
        currentLength = 0
    end

    for _, line in ipairs(lines) do
        -- Preserve intentional blank separators without converting them
        -- into placeholder text.
        if line == '' then
            if #currentLines > 0 and currentLines[#currentLines] ~= '' then
                currentLines[#currentLines + 1] = ''
                currentLength = currentLength + 1
            end
        else
            line = cleanLine(line, 'Not available', 280)
            local nextLength = #line + (#currentLines > 0 and 1 or 0)

            if #currentLines >= maxLinesPerPanel or currentLength + nextLength > maxBodyLength then
                flush()
            end

            if #line > maxBodyLength then
                line = HichchiNameChecker.Truncate(line, maxBodyLength)
            end

            currentLines[#currentLines + 1] = line
            currentLength = currentLength + #line + (#currentLines > 1 and 1 or 0)
        end
    end

    flush()
end

local function formatCharacterLines(characters, includeIdentifiers, maxEntries)
    if type(characters) ~= 'table' or #characters == 0 then
        return { 'No registered character records were loaded.' }
    end

    maxEntries = math.max(1, tonumber(maxEntries) or 12)
    local lines = {}
    local displayed = math.min(#characters, maxEntries)

    for index = 1, displayed do
        local character = characters[index]
        local name = type(character) == 'table' and character.name or character
        lines[#lines + 1] = ('%02d. %s'):format(index, cleanLine(name, 'Unnamed character', 180))

        if includeIdentifiers and type(character) == 'table' and character.citizenid then
            lines[#lines + 1] = ('    Character ID: %s'):format(cleanLine(character.citizenid, 'Not available', 100))
        end
    end

    if #characters > displayed then
        lines[#lines + 1] = ('...and %d more character(s).'):format(#characters - displayed)
    end

    return lines
end

local function buildIdentifierLines(status, details, settings)
    local accepted = status == 'accepted'
    local lines = {
        'Name: ' .. cleanLine(details.playerName),
        'Result: ' .. (accepted and 'Accepted' or 'Rejected')
    }

    if settings.includeLicense ~= false then
        lines[#lines + 1] = 'License: ' .. cleanLine(details.license)
    end
    if settings.includeLicense2 ~= false then
        lines[#lines + 1] = 'License2: ' .. cleanLine(details.license2)
    end
    if settings.includeDiscordId ~= false then
        lines[#lines + 1] = 'Discord ID: ' .. cleanLine(details.discordId)
    end
    if settings.includeFiveMId ~= false then
        lines[#lines + 1] = 'FiveM ID: ' .. cleanLine(details.fivemId)
    end
    if settings.includeIP == true then
        lines[#lines + 1] = 'IP: ' .. cleanLine(details.ipAddress)
    end
    return lines
end

local function buildVerificationLines(status, details)
    local lines = {
        'Result: ' .. (status == 'accepted' and 'Accepted' or 'Rejected'),
        'Reason: ' .. cleanLine(details.reason, 'No additional reason was supplied.', 260)
    }

    if details.matchedName then
        lines[#lines + 1] = 'Matched Character: ' .. cleanLine(details.matchedName, nil, 180)
    end
    if details.citizenid then
        lines[#lines + 1] = 'Character ID: ' .. cleanLine(details.citizenid, nil, 100)
    end
    if details.exemption then
        lines[#lines + 1] = 'Name-Match Exemption: ' .. cleanLine(details.exemption, nil, 180)
    end
    if details.characterCount ~= nil then
        lines[#lines + 1] = 'Character Count: ' .. cleanLine(details.characterCount)
    end

    return lines
end

local function addDiscordProfileField(fields, identifier)
    if type(identifier) ~= 'string' or identifier == '' then
        return
    end

    local snowflake = identifier:match('^discord:(%d+)$')
    local value
    if snowflake then
        value = ('<@%s> • [Discord Profile](https://discord.com/users/%s)'):format(snowflake, snowflake)
    else
        value = cleanLine(identifier)
    end

    fields[#fields + 1] = {
        name = 'Player Discord',
        value = HichchiNameChecker.Truncate(value, 1024),
        inline = false
    }
end

function HichchiNameChecker.Log(status, details)
    local settings = HichchiNameCheckerWebhook or {}
    if settings.enabled ~= true then
        return
    end

    local webhook = getWebhook(status, settings)
    if type(webhook) ~= 'string' or webhook == '' then
        return
    end

    details = details or {}
    local accepted = status == 'accepted'
    local fields = {}

    -- Match the reference audit style: section labels with inset monospace panels.
    appendCodePanels(fields, 'Player - Player Identifier Info', buildIdentifierLines(status, details, settings), 14)

    local characterLines = formatCharacterLines(
        details.registeredCharacters,
        settings.includeCharacterIdentifiers ~= false,
        settings.maxCharacterEntries
    )
    appendCodePanels(fields, 'Player - Character Info', characterLines, 12)

    appendCodePanels(fields, 'Verification', buildVerificationLines(status, details), 10)

    if settings.includeDiscordId ~= false then
        addDiscordProfileField(fields, details.discordId)
    end

    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or 'unknown'
    local footerText = cleanLine(settings.footerText or 'HICHCHI NameChecker', 'HICHCHI NameChecker', 180)
    local color = accepted and (tonumber(settings.acceptedColor) or 5763719) or (tonumber(settings.rejectedColor) or 15548997)

    local embed = {
        title = accepted and 'Connection Accepted' or 'Connection Rejected',
        color = color,
        fields = fields,
        footer = { text = ('%s • v%s'):format(footerText, version) },
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ')
    }

    local payload = {
        username = tostring(settings.botName or 'HICHCHI NameChecker'),
        allowed_mentions = { parse = {} },
        embeds = { embed }
    }

    local avatarUrl = settings.avatarUrl
    if type(avatarUrl) == 'string' and avatarUrl:match('^https://') then
        payload.avatar_url = avatarUrl
    end

    local ok, err = pcall(function()
        PerformHttpRequest(webhook, function(statusCode, responseBody)
            local responseCode = tonumber(statusCode) or 0
            if responseCode < 200 or responseCode >= 300 then
                HichchiNameChecker.Debug(('Discord webhook returned HTTP %s: %s'):format(tostring(statusCode), tostring(responseBody)))
            end
        end, 'POST', json.encode(payload), {
            ['Content-Type'] = 'application/json'
        })
    end)

    if not ok then
        HichchiNameChecker.Debug('Discord webhook request failed:', tostring(err))
    end
end
