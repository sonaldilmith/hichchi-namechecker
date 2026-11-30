Config = {}

-- General
Config.Debug = false

-- Framework detection. Supported: auto, qbox, qbcore, esx.
-- Auto-detection priority: Qbox, QBCore, then ESX.
Config.Framework = 'auto'

-- Allow accounts with no saved characters to join and create their first character.
Config.NewPlayers = {
    allowRegistration = true
}

-- Name comparison
Config.Matching = {
    caseSensitive = false,
    normalizeWhitespace = false   --If "true" Trims leading/trailing spaces and converts multiple consecutive spaces into a single space
}

-- Number of saved character names shown on the rejection card.
Config.Rejection = {
    maxNamesToDisplay = 12
}


Config.UI = {
    enabled = true,
    productName = 'HICHCHI NameChecker',
    discordButton = '💬 Discord',
    rulesButton = '📋 Rules',
    websiteButton = '🌐 Website'
}


Config.Messages = {
    checking = 'Checking your registered character names...',
    noLicense = 'We could not verify your Rockstar license. Restart FiveM and try again. If the problem continues, contact server staff.',
    noCharacters = 'No registered character was found for your account. Please reconnect and try character registration again, or contact server staff.',
    databaseError = 'Name verification is temporarily unavailable because the character database could not be checked. Please try again later.',
    noNamesFound = 'Your account has saved character records, but no usable character names could be read. Please contact server staff.',
    noMatchTitle = 'Your FiveM name must match one of your registered character names.',
    noMatchDescription = 'Your FiveM name must match one of the character names registered to your account.',
    copyInstruction = 'Copy one of these names and set it as your FiveM name:',
    reconnectInstruction = 'After changing your FiveM name, reconnect to the server.',
    supportMessage = 'If you believe this is a mistake, please contact the server staff.',
    moreNamesSuffix = '...and %s more.'
}

-- Add only the links you want displayed on the rejection card.
Config.Links = {
    discord = 'https://discord.gg/your-invite',
    rules = 'https://your-site.com/rules',
    website = 'https://your-site.com'
}

-- Optional ACE bypass. Disabled by default.
Config.Bypass = {
    enabled = false,
    acePermission = 'hichchi-namechecker.bypass'
}
