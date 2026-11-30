# HICHCHI NameChecker

## Requirements

- FiveM server
- [oxmysql](https://github.com/overextended/oxmysql)
- One supported framework: Qbox, QBCore, or ESX Legacy

Start `oxmysql` and your framework before `hichchi-namechecker`.

## Installation

1. Extract the `hichchi-namechecker` folder into your server's resources directory.
2. Add the correct startup lines to `server.cfg`.

**Qbox**

```cfg
ensure oxmysql
ensure qbx_core
ensure hichchi-namechecker
```

**QBCore**

```cfg
ensure oxmysql
ensure qb-core
ensure hichchi-namechecker
```

**ESX Legacy**

```cfg
ensure oxmysql
ensure es_extended
ensure hichchi-namechecker
```

3. Start or restart the server.
4. Continue with the settings below.

No SQL import or database migration is required. The resource reads existing character records and does not modify them.

## Basic setup

### 1. Framework

Open `shared/config.lua`. Automatic detection is enabled by default:

```lua
Config.Framework = 'auto'
```

Normally, leave this setting as `auto`. To select a framework manually, use one of these values:

```lua
Config.Framework = 'qbox'
-- Config.Framework = 'qbcore'
-- Config.Framework = 'esx'
```

### 2. First-time players

New accounts with no saved characters are allowed to connect by default so they can create their first character:

```lua
Config.NewPlayers = {
    allowRegistration = true
}
```

Set `allowRegistration = false` to reject accounts that do not have a saved character.

### 3. Name matching

The default settings ignore letter case and repeated spaces:

```lua
Config.Matching = {
    caseSensitive = false,
    normalizeWhitespace = true
}
```

For example, `John Smith` matches `john  smith`. Spelling differences, extra words, and different punctuation are not automatically ignored.

### 4. Discord, Rules, and Website buttons

Open `shared/config.lua` and add your URLs:

```lua
Config.Links = {
    discord = 'https://discord.gg/your-invite',
    rules = 'https://your-site.com/rules',
    website = 'https://your-site.com'
}
```

Only buttons with a configured URL are displayed on the rejection card. Leave a value as `''` to hide that button.

## Name-match exemptions

Open `shared/whitelist.lua` to exempt specific players from the FiveM-name/character-name comparison:

```lua
HichchiNameCheckerWhitelist = {
    enabled = true,

    discordIds = {
        'discord:908593484108292117'
    },

    rockstarLicenses = {
        'license:0123456789abcdef0123456789abcdef01234567'
    }
}
```

Add one identifier per entry. You can add multiple Discord IDs and Rockstar licenses.

**Important:** These are name-match exemptions, not a server access whitelist. An exempt player skips only HICHCHI NameChecker's name comparison. They do not receive admin permissions or bypass other server resources. A Discord exemption works only when FiveM supplies that player's Discord identifier.

After editing the file, restart the resource:

```cfg
restart hichchi-namechecker
```

## Optional features

### Discord logs

Open `shared/webhook.lua` and add your accepted and rejected Discord webhook URLs. All Discord logging options are kept in this file, separate from the main resource settings:

```lua
HichchiNameCheckerWebhook = {
    enabled = true,
    acceptedWebhook = 'YOUR_ACCEPTED_WEBHOOK_URL',
    rejectedWebhook = 'YOUR_REJECTED_WEBHOOK_URL',

    botName = 'HICHCHI NameChecker',
    avatarUrl = '',
    footerText = 'HICHCHI NameChecker',
    acceptedColor = 5763719,
    rejectedColor = 15548997,
    includeLicense = true,
    includeLicense2 = true,
    includeDiscordId = true,
    includeFiveMId = true,
    includeIP = true,
    includeCharacterIdentifiers = true,
    maxCharacterEntries = 12
}
```

Accepted and rejected connections are sent to their respective webhook channels using formatted audit embeds. The logs can include the player's FiveM name, Rockstar license, license2, Discord ID, FiveM ID, optional IP address, registered character names and IDs, matched character, and verification reason.

You can customize the bot name, avatar, footer, embed colors, included identifier fields, and maximum number of character entries in the same `shared/webhook.lua` file. Set `includeIP = false` to hide IP addresses. Leave either webhook URL empty to disable that type of log, or set `enabled = false` to disable all webhook logging.

**Privacy:** Use private staff-only Discord channels. Connection logs may contain player identifiers and IP addresses.

### Admin bypass

The ACE bypass is disabled by default. To enable it, set `Config.Bypass.enabled = true` in `shared/config.lua`, then add this permission to `server.cfg`:

```cfg
add_ace group.admin hichchi-namechecker.bypass allow
```

### Database settings

Most servers do not need to change the database settings. If your database uses different table or column names, edit `shared/database.lua`.

| Framework | Default character data |
|---|---|
| Qbox | `players` table: `license`, `charinfo`, `citizenid`, `cid` |
| QBCore | `players` table: `license`, `charinfo`, `citizenid`, `cid` |
| ESX Legacy | `users` table: `identifier`, `firstname`, `lastname` |

For ESX, the `users` table must contain the identity columns shown above. The default multicharacter identifier prefix is `char`.

## Troubleshooting

**The resource reports a database error**

- Make sure `oxmysql` is running and connected.
- Make sure your framework starts before `hichchi-namechecker`.
- Check that your database has the required columns listed above.

**A saved character is not found**

- Confirm the player's Rockstar license is stored with their character records.
- For ESX, check the format of `users.identifier` and the configured character prefix in `shared/database.lua`.
- For Qbox/QBCore, confirm `players.charinfo` contains both `firstname` and `lastname`.

**A Discord exemption does not apply**

- Confirm the ID is entered as `discord:123456789012345678`.
- Make sure the player has Discord linked so FiveM supplies the Discord identifier.
- A Rockstar license entry can be used instead.

**Need more detail?** Set `Config.Debug = true` in `shared/config.lua`, reproduce the issue, and check your server console.

---
