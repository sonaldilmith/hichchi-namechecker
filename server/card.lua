local function trimText(value, maxLength)
    if type(value) ~= 'string' then
        return ''
    end

    value = HichchiNameChecker.Trim(value)
    maxLength = tonumber(maxLength) or 500

    if #value > maxLength then
        value = value:sub(1, math.max(1, maxLength - 3)) .. '...'
    end

    return value
end

local function isWebUrl(value)
    return type(value) == 'string'
        and (value:match('^https://') ~= nil or value:match('^http://') ~= nil)
end

local function textBlock(text, options)
    options = options or {}

    local block = {
        type = 'TextBlock',
        text = tostring(text or ''),
        wrap = options.wrap ~= false
    }

    if options.size then block.size = options.size end
    if options.weight then block.weight = options.weight end
    if options.color then block.color = options.color end
    if options.spacing then block.spacing = options.spacing end
    if options.isSubtle ~= nil then block.isSubtle = options.isSubtle end
    if options.horizontalAlignment then block.horizontalAlignment = options.horizontalAlignment end
    if options.separator ~= nil then block.separator = options.separator end

    return block
end

local function inputField(id, value)
    return {
        type = 'Input.Text',
        id = id,
        value = value,
        maxLength = 80
    }
end

local function getRegisteredNames(data)
    local names = {}
    local seen = {}

    for _, entry in ipairs(data.registeredNames or {}) do
        local name = type(entry) == 'table' and entry.name or entry
        name = trimText(name, 80)

        local key = name:lower()
        if name ~= '' and not seen[key] then
            names[#names + 1] = name
            seen[key] = true
        end
    end

    return names
end

local function buildCenteredLinkRow(actions)
    local columns = {
        {
            type = 'Column',
            width = 'stretch',
            items = {
                textBlock(' ', {
                    size = 'Small',
                    spacing = 'None',
                    wrap = false,
                    isSubtle = true
                })
            }
        }
    }

    for index, action in ipairs(actions) do
        columns[#columns + 1] = {
            type = 'Column',
            width = 'auto',
            spacing = index == 1 and 'None' or 'Small',
            verticalContentAlignment = 'Center',
            items = {
                {
                    type = 'ActionSet',
                    spacing = 'None',
                    actions = { action }
                }
            }
        }
    end

    columns[#columns + 1] = {
        type = 'Column',
        width = 'stretch',
        items = {
            textBlock(' ', {
                size = 'Small',
                spacing = 'None',
                wrap = false,
                isSubtle = true
            })
        }
    }

    return {
        type = 'ColumnSet',
        spacing = 'Small',
        horizontalAlignment = 'Center',
        columns = columns
    }
end

function HichchiNameChecker.BuildRejectionCard(data)
    data = data or {}

    local ui = Config.UI or {}
    local messages = Config.Messages or {}
    local names = getRegisteredNames(data)
    local playerName = trimText(data.playerName, 80)
    local hasRegisteredNames = #names > 0
    local productName = trimText(ui.productName or 'HICHCHI NameChecker', 48)
    local resourceVersion = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or 'unknown'
    local cardBody = {}
    local cardActions = {}

    -- Minimal header: establish context without repeating the FiveM server branding.
    cardBody[#cardBody + 1] = textBlock('IDENTITY VERIFICATION', {
        size = 'Small',
        weight = 'Bolder',
        color = 'Accent',
        spacing = 'None'
    })

    cardBody[#cardBody + 1] = textBlock(
        hasRegisteredNames and 'Name verification required' or 'Connection could not be verified',
        {
            size = 'ExtraLarge',
            weight = 'Bolder',
            color = hasRegisteredNames and 'Attention' or 'Default',
            spacing = 'Small'
        }
    )

    if hasRegisteredNames then
        cardBody[#cardBody + 1] = textBlock(
            trimText(
                messages.noMatchDescription
                    or 'Your FiveM name must match one of the character names registered to your account.',
                400
            ),
            {
                size = 'Medium',
                spacing = 'Small'
            }
        )
    else
        cardBody[#cardBody + 1] = textBlock(
            trimText(data.message or messages.databaseError or 'Please try again later or contact server staff.', 500),
            {
                size = 'Medium',
                spacing = 'Small'
            }
        )
    end

    if playerName ~= '' then
        cardBody[#cardBody + 1] = {
            type = 'Container',
            style = 'emphasis',
            spacing = 'Medium',
            items = {
                textBlock('CURRENT FIVEM USERNAME', {
                    size = 'Small',
                    weight = 'Bolder',
                    isSubtle = true,
                    spacing = 'None'
                }),
                textBlock(playerName, {
                    size = 'Medium',
                    weight = 'Bolder',
                    spacing = 'Small'
                })
            }
        }
    end

    if hasRegisteredNames then
        cardBody[#cardBody + 1] = textBlock('REGISTERED CHARACTER NAMES', {
            size = 'Medium',
            weight = 'Bolder',
            spacing = 'Large',
            separator = true
        })

        cardBody[#cardBody + 1] = textBlock(
            trimText(
                messages.copyInstruction
                    or 'Copy one of these names and set it as your FiveM name:',
                240
            ),
            {
                size = 'Small',
                isSubtle = true,
                spacing = 'Small'
            }
        )

        local maxNames = math.max(1, tonumber(Config.Rejection.maxNamesToDisplay) or 12)
        local displayCount = math.min(#names, maxNames)

        for index = 1, displayCount do
            cardBody[#cardBody + 1] = inputField(('hichchi_character_name_%d'):format(index), names[index])
        end

        if #names > displayCount then
            local suffix = messages.moreNamesSuffix or '...and %s more.'
            local moreText = suffix:find('%%s') and suffix:format(#names - displayCount)
                or ('%s (%d)'):format(suffix, #names - displayCount)

            cardBody[#cardBody + 1] = textBlock(trimText(moreText, 160), {
                size = 'Small',
                isSubtle = true,
                horizontalAlignment = 'Center',
                spacing = 'Small'
            })
        end

        cardBody[#cardBody + 1] = textBlock(
            trimText(
                messages.reconnectInstruction or 'After changing your FiveM name, reconnect to the server.',
                240
            ),
            {
                size = 'Small',
                isSubtle = true,
                spacing = 'Medium'
            }
        )
    else
        cardBody[#cardBody + 1] = textBlock(
            trimText(
                messages.supportMessage or 'If you believe this is a mistake, please contact the server staff.',
                240
            ),
            {
                size = 'Small',
                isSubtle = true,
                spacing = 'Medium'
            }
        )
    end

    cardBody[#cardBody + 1] = textBlock(
        ('%s %s  |  %s'):format(
            productName,
            trimText(resourceVersion, 16),
            os.date('%Y-%m-%d')
        ),
        {
            size = 'Small',
            isSubtle = true,
            horizontalAlignment = 'Center',
            spacing = 'Large',
            separator = true
        }
    )

    local links = Config.Links or {}
    local linkDefinitions = {
        { key = 'discord', title = ui.discordButton or '💬 Discord' },
        { key = 'rules', title = ui.rulesButton or '📋 Rules' },
        { key = 'website', title = ui.websiteButton or '🌐 Website' }
    }

    for _, link in ipairs(linkDefinitions) do
        local url = links[link.key]
        if isWebUrl(url) then
            cardActions[#cardActions + 1] = {
                type = 'Action.OpenUrl',
                title = link.title,
                url = url
            }
        end
    end

    if #cardActions > 0 then
        cardBody[#cardBody + 1] = buildCenteredLinkRow(cardActions)
    end

    return {
        ['$schema'] = 'http://adaptivecards.io/schemas/adaptive-card.json',
        type = 'AdaptiveCard',
        version = '1.2',
        fallbackText = 'Your FiveM name must match a character name registered to your account. Please update your FiveM name and reconnect.',
        body = cardBody
    }
end
