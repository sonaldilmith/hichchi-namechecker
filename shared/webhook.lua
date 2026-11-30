-- HICHCHI NameChecker Discord webhook configuration
-- Configure separate webhooks for accepted and rejected connections.
-- Keep these URLs private. Logs may contain player identifiers and IP addresses.

HichchiNameCheckerWebhook = {
    enabled = true,

    acceptedWebhook = '',
    rejectedWebhook = '',

    botName = 'HICHCHI NameChecker',
    avatarUrl = '',
    footerText = 'Harry Development',

    acceptedColor = 5763719,
    rejectedColor = 15548997,

    includeLicense = true,
    includeLicense2 = true,
    includeDiscordId = true,
    includeFiveMId = true,
    includeIP = false,
    includeCharacterIdentifiers = true,
    maxCharacterEntries = 12
}
