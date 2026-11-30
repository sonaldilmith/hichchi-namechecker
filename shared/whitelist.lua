-- HICHCHI NameChecker - Name-match exemptions
-- Add one identifier per line. These players skip ONLY the FiveM-name/character-name comparison.
-- This file contains data only; the actual check runs in server/utils.lua.

HichchiNameCheckerWhitelist = {
    enabled = true,

    discordIds = {
        -- Full identifier (recommended):
        -- 'discord:908593484108292117',
        -- Raw Discord ID is also accepted:
        -- '908593484108292117',
    },

    rockstarLicenses = {
        -- Full Rockstar license identifier (license or license2):
        -- 'license:0123456789abcdef0123456789abcdef01234567',
        -- 'license2:0123456789abcdef0123456789abcdef01234567',
        -- Raw license hash is also accepted:
        -- '0123456789abcdef0123456789abcdef01234567',
    }
}
