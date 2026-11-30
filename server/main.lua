local function mergeDetails(details, connectionInfo)
    local merged = {}

    for key, value in pairs(connectionInfo or {}) do
        merged[key] = value
    end

    for key, value in pairs(details or {}) do
        merged[key] = value
    end

    return merged
end

local function reject(deferrals, playerName, reason, logReason, details, connectionInfo)
    details = mergeDetails(details, connectionInfo)
    details.playerName = playerName
    details.reason = logReason

    HichchiNameChecker.Log('rejected', details)
    HichchiNameChecker.Debug(('Rejected %s: %s'):format(playerName, logReason or 'Unknown reason'))
    HichchiNameChecker.Finish(deferrals, reason, {
        playerName = playerName,
        message = reason,
        registeredNames = details.registeredCharacters
    })
end

local function accept(deferrals, playerName, reason, details, connectionInfo)
    details = mergeDetails(details, connectionInfo)
    details.playerName = playerName
    details.reason = reason

    HichchiNameChecker.Log('accepted', details)
    HichchiNameChecker.Debug(('Accepted %s: %s'):format(playerName, reason or 'Verified'))
    HichchiNameChecker.Finish(deferrals)
end

AddEventHandler('playerConnecting', function(playerName, _, deferrals)
    local playerSource = source
    local connectingName = type(playerName) == 'string' and playerName or 'Unknown'
    local identifiers = HichchiNameChecker.GetIdentifiers(playerSource)
    local connectionInfo = HichchiNameChecker.BuildConnectionLogInfo(playerSource, connectingName, identifiers)

    local function rejectConnection(reason, logReason, details)
        reject(deferrals, connectingName, reason, logReason, details, connectionInfo)
    end

    local function acceptConnection(reason, details)
        accept(deferrals, connectingName, reason, details, connectionInfo)
    end

    deferrals.defer()
    Wait(0)
    deferrals.update(Config.Messages.checking)

    if Config.Bypass.enabled
        and type(Config.Bypass.acePermission) == 'string'
        and Config.Bypass.acePermission ~= ''
        and IsPlayerAceAllowed(playerSource, Config.Bypass.acePermission) then
        acceptConnection('ACE bypass', {
            exemption = 'ACE bypass',
            characterLookupStatus = 'Skipped: ACE bypass'
        })
        return
    end

    local exemptionReason = HichchiNameChecker.GetNameMatchExemption(identifiers)
    if exemptionReason then
        acceptConnection(exemptionReason, {
            exemption = exemptionReason,
            characterLookupStatus = 'Skipped: name-match exemption'
        })
        return
    end

    local licenseValues = HichchiNameChecker.GetUniqueLicenseValues(identifiers)
    if #licenseValues == 0 then
        rejectConnection(Config.Messages.noLicense, 'Missing Rockstar license', { characterLookupStatus = 'Skipped: no Rockstar license identifier' })
        return
    end

    local queryOk, rows = pcall(HichchiNameChecker.FetchCharacters, identifiers)
    if not queryOk or type(rows) ~= 'table' then
        HichchiNameChecker.Debug('Character database query failed:', tostring(rows))
        rejectConnection(Config.Messages.databaseError, 'Database verification error', { characterLookupStatus = 'Failed: database query error' })
        return
    end

    if #rows == 0 then
        if Config.NewPlayers.allowRegistration then
            acceptConnection('No saved characters; first-time registration allowed', {
                characterCount = 0,
                registeredCharacters = {},
                characterLookupStatus = 'No saved records found; first-time registration allowed'
            })
        else
            rejectConnection(Config.Messages.noCharacters, 'No registered character records', {
                characterCount = 0,
                registeredCharacters = {},
                characterLookupStatus = 'No saved records found'
            })
        end
        return
    end

    local characterNames = HichchiNameChecker.BuildCharacterNameList(rows)
    if #characterNames == 0 then
        rejectConnection(Config.Messages.noNamesFound, 'Saved characters have no readable names', {
            characterCount = #rows,
            registeredCharacters = {},
            characterLookupStatus = 'Rows found, but no readable character names'
        })
        return
    end

    local matchedCharacter = HichchiNameChecker.FindMatchingCharacter(connectingName, characterNames)
    if not matchedCharacter then
        rejectConnection(
            HichchiNameChecker.BuildRejectionMessage(connectingName, characterNames),
            'FiveM name did not match a registered character',
            {
                characterCount = #characterNames,
                registeredCharacters = characterNames,
                characterLookupStatus = 'Complete: registered names loaded'
            }
        )
        return
    end

    acceptConnection('Matched registered character name', {
        matchedName = matchedCharacter.name,
        citizenid = matchedCharacter.citizenid,
        characterCount = #characterNames,
        registeredCharacters = characterNames,
        characterLookupStatus = 'Complete: registered names loaded'
    })
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or 'unknown'
    local framework, frameworkStarted, frameworkResource = HichchiNameChecker.DetectFramework()

    print(('^2[hichchi-namechecker] v%s started.^0'):format(version))

    if framework == 'qbox' or framework == 'qbcore' or framework == 'esx' then
        print(('^2[hichchi-namechecker] Framework detected: %s (%s).^0'):format(framework, frameworkResource or 'manual selection'))
        if not frameworkStarted then
            print(('^3[hichchi-namechecker] WARNING: %s is not started. Ensure the framework starts before hichchi-namechecker.^0'):format(frameworkResource or framework))
        end
    else
        print('^3[hichchi-namechecker] WARNING: No supported framework detected. Auto mode checks qbx_core, qb-core, and es_extended. Set Config.Framework manually if needed.^0')
    end

    if framework == 'esx' then
        print('^2[hichchi-namechecker] ESX character verification uses users.identifier, firstname, and lastname.^0')
    else
        print('^2[hichchi-namechecker] Qbox/QBCore character verification uses players.license and players.charinfo.^0')
    end
    print(('^2[hichchi-namechecker] Single-card rejection UI: %s.^0'):format(Config.UI and Config.UI.enabled and 'enabled' or 'disabled'))
    print(('^2[hichchi-namechecker] First-time registration: %s.^0'):format(Config.NewPlayers.allowRegistration and 'allowed' or 'blocked'))
    print(('^2[hichchi-namechecker] Name-match exemptions: %s.^0'):format(HichchiNameCheckerWhitelist and HichchiNameCheckerWhitelist.enabled and 'enabled' or 'disabled'))
end)
