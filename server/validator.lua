local function normalizeName(value)
    value = HichchiNameChecker.Trim(value)

    if value == '' then
        return ''
    end

    if Config.Matching.normalizeWhitespace then
        value = value:gsub('%s+', ' ')
    end

    if not Config.Matching.caseSensitive then
        value = value:lower()
    end

    return value
end

local function decodeCharacterInfo(rawCharacterInfo)
    if type(rawCharacterInfo) == 'table' then
        return rawCharacterInfo
    end

    if type(rawCharacterInfo) ~= 'string' or rawCharacterInfo == '' then
        return nil
    end

    local ok, decoded = pcall(json.decode, rawCharacterInfo)
    if not ok or type(decoded) ~= 'table' then
        return nil
    end

    return decoded
end

function HichchiNameChecker.BuildCharacterNameList(rows)
    local names = {}
    local seen = {}

    for _, row in ipairs(rows or {}) do
        local charinfo = decodeCharacterInfo(row.charinfo) or row
        local firstname = HichchiNameChecker.Trim(charinfo.firstname)
        local lastname = HichchiNameChecker.Trim(charinfo.lastname)

        if firstname ~= '' and lastname ~= '' then
            local displayName = firstname .. ' ' .. lastname
            local normalized = normalizeName(displayName)

            if normalized ~= '' and not seen[normalized] then
                names[#names + 1] = {
                    name = displayName,
                    normalized = normalized,
                    citizenid = row.citizenid
                }
                seen[normalized] = true
            end
        end
    end

    return names
end

function HichchiNameChecker.FindMatchingCharacter(playerName, characterNames)
    local normalizedPlayerName = normalizeName(playerName)

    if normalizedPlayerName == '' then
        return nil
    end

    for _, character in ipairs(characterNames or {}) do
        if character.normalized == normalizedPlayerName then
            return character
        end
    end

    return nil
end

function HichchiNameChecker.BuildRejectionMessage(playerName, characterNames)
    local lines = {
        Config.Messages.noMatchTitle,
        '',
        ('Your current FiveM name: %s'):format(HichchiNameChecker.Truncate(playerName, 80)),
        '',
        Config.Messages.copyInstruction
    }

    local maxNames = math.max(1, tonumber(Config.Rejection.maxNamesToDisplay) or 12)
    local displayed = math.min(#characterNames, maxNames)

    for index = 1, displayed do
        lines[#lines + 1] = characterNames[index].name
    end

    if #characterNames > displayed then
        lines[#lines + 1] = Config.Messages.moreNamesSuffix:format(#characterNames - displayed)
    end

    lines[#lines + 1] = ''
    lines[#lines + 1] = Config.Messages.reconnectInstruction
    lines[#lines + 1] = Config.Messages.supportMessage

    return table.concat(lines, '\n')
end
