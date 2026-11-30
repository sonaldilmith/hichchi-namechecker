-- HICHCHI NameChecker database configuration
-- This file contains schema settings only. SQL execution stays in server/database.lua.
-- Edit these values only when your server uses a customized schema.

Config.Database = {
    queryTimeoutMs = 15000,

    -- Qbox and QBCore use the standard players / charinfo layout.
    players = {
        tableName = 'players',
        licenseColumn = 'license',
        characterInfoColumn = 'charinfo',
        citizenIdColumn = 'citizenid',
        characterSlotColumn = 'cid'
    },

    -- ESX Legacy stores character identity fields directly in users.
    -- esx_multicharacter commonly stores identifiers as char1:<license-hash>;
    -- older forks may use char1:license:<license-hash>. Both formats are supported.
    esx = {
        tableName = 'users',
        identifierColumn = 'identifier',
        firstNameColumn = 'firstname',
        lastNameColumn = 'lastname',
        characterIdentifierPrefix = 'char'
    }
}
