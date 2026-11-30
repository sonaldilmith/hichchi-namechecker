local function awaitDatabaseQuery(query, parameters)
    local resultPromise = promise.new()
    local settled = false
    local timeoutMs = math.max(1000, tonumber(Config.Database.queryTimeoutMs) or 15000)

    SetTimeout(timeoutMs, function()
        if settled then
            return
        end

        settled = true
        resultPromise:reject(('Database query timed out after %d ms'):format(timeoutMs))
    end)

    CreateThread(function()
        local ok, result = pcall(function()
            if MySQL.ready and MySQL.ready.await then
                MySQL.ready.await()
            end

            return MySQL.query.await(query, parameters)
        end)

        if settled then
            return
        end

        settled = true
        if ok then
            resultPromise:resolve(result)
        else
            resultPromise:reject(result)
        end
    end)

    return Citizen.Await(resultPromise)
end

local function quoteIdentifier(value, label)
    if type(value) ~= 'string' or not value:match('^[%a_][%w_]*$') then
        error(('Invalid SQL identifier configured for %s. Use letters, numbers, and underscores only.'):format(label or 'database schema'))
    end

    return ('`%s`'):format(value)
end

local function buildPlaceholders(count)
    local placeholders = {}
    for index = 1, count do
        placeholders[index] = '?'
    end
    return table.concat(placeholders, ', ')
end

local function fetchPlayersTable(identifiers)
    local settings = Config.Database.players or {}
    local licenseValues = HichchiNameChecker.GetUniqueLicenseValues(identifiers)

    if #licenseValues == 0 then
        error('No Rockstar license identifiers were supplied for the account lookup.')
    end

    local tableName = quoteIdentifier(settings.tableName, 'players.tableName')
    local licenseColumn = quoteIdentifier(settings.licenseColumn, 'players.licenseColumn')
    local characterInfoColumn = quoteIdentifier(settings.characterInfoColumn, 'players.characterInfoColumn')
    local citizenIdColumn = quoteIdentifier(settings.citizenIdColumn, 'players.citizenIdColumn')
    local characterSlotColumn = quoteIdentifier(settings.characterSlotColumn, 'players.characterSlotColumn')

    local query = ('SELECT %s AS `citizenid`, %s AS `charinfo` FROM %s WHERE %s IN (%s) ORDER BY %s ASC'):format(
        citizenIdColumn,
        characterInfoColumn,
        tableName,
        licenseColumn,
        buildPlaceholders(#licenseValues),
        characterSlotColumn
    )

    return awaitDatabaseQuery(query, licenseValues)
end

local function getLicenseHash(identifier)
    if type(identifier) ~= 'string' then
        return nil
    end

    local hash = identifier:match('^license:([%w]+)$') or identifier:match('^license2:([%w]+)$')
    return hash
end

local function fetchEsxUsers(identifiers)
    local settings = Config.Database.esx or {}
    local licenseValues = HichchiNameChecker.GetUniqueLicenseValues(identifiers)

    if #licenseValues == 0 then
        error('No Rockstar license identifiers were supplied for the ESX account lookup.')
    end

    local tableName = quoteIdentifier(settings.tableName, 'esx.tableName')
    local identifierColumn = quoteIdentifier(settings.identifierColumn, 'esx.identifierColumn')
    local firstNameColumn = quoteIdentifier(settings.firstNameColumn, 'esx.firstNameColumn')
    local lastNameColumn = quoteIdentifier(settings.lastNameColumn, 'esx.lastNameColumn')
    local prefix = settings.characterIdentifierPrefix

    if type(prefix) ~= 'string' or not prefix:match('^[%a][%w]*$') then
        error('Invalid ESX characterIdentifierPrefix. Use letters and numbers only.')
    end

    local exactValues = {}
    local exactSeen = {}
    local patterns = {}
    local patternSeen = {}

    local function addExact(value)
        if type(value) == 'string' and value ~= '' and not exactSeen[value] then
            exactValues[#exactValues + 1] = value
            exactSeen[value] = true
        end
    end

    local function addPattern(value)
        if type(value) == 'string' and value ~= '' and not patternSeen[value] then
            patterns[#patterns + 1] = value
            patternSeen[value] = true
        end
    end

    for _, identifier in ipairs(licenseValues) do
        addExact(identifier)

        local hash = getLicenseHash(identifier)
        if hash then
            addExact(hash)
            -- Supports current ESX Legacy charN:<license-hash> identifiers and
            -- older forks that store charN:license:<license-hash>.
            addPattern(prefix .. '%:' .. hash)
        end
    end

    local conditions = {}
    local parameters = {}

    if #exactValues > 0 then
        conditions[#conditions + 1] = identifierColumn .. ' IN (' .. buildPlaceholders(#exactValues) .. ')'
        for _, value in ipairs(exactValues) do
            parameters[#parameters + 1] = value
        end
    end

    for _, pattern in ipairs(patterns) do
        conditions[#conditions + 1] = identifierColumn .. ' LIKE ?'
        parameters[#parameters + 1] = pattern
    end

    if #conditions == 0 then
        error('No usable ESX license identifiers were generated for the account lookup.')
    end

    local query = ('SELECT %s AS `citizenid`, %s AS `firstname`, %s AS `lastname` FROM %s WHERE (%s) ORDER BY %s ASC'):format(
        identifierColumn,
        firstNameColumn,
        lastNameColumn,
        tableName,
        table.concat(conditions, ' OR '),
        identifierColumn
    )

    return awaitDatabaseQuery(query, parameters)
end

function HichchiNameChecker.FetchCharacters(identifiers)
    local framework = HichchiNameChecker.DetectFramework()

    if framework == 'qbox' or framework == 'qbcore' then
        return fetchPlayersTable(identifiers)
    end

    if framework == 'esx' then
        return fetchEsxUsers(identifiers)
    end

    error(('Unsupported or undetected framework: %s. Set Config.Framework to qbox, qbcore, or esx.'):format(tostring(framework)))
end
