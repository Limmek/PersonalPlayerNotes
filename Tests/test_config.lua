--[[
    Unit tests for the pure data-manipulation logic in
    PersonalPlayerNotesConfig.lua (AceDB defaults shape, reasons CRUD,
    listed players CRUD, alert getters/setters). No WoW client or Ace3
    libraries are required - see Tests/support/bootstrap.lua.

    Run with: lua5.1 Tests/test_config.lua
]]

local bootstrap = dofile("Tests/support/bootstrap.lua")

local failures = 0

local function check(description, actual, expected)
    if actual ~= expected then
        failures = failures + 1
        print(string.format("FAIL: %s (expected %s, got %s)", description, tostring(expected), tostring(actual)))
    else
        print(string.format("PASS: %s", description))
    end
end

local PersonalPlayerNotes = bootstrap.loadAddon()

-- Give the addon a fresh, real-shaped profile without depending on AceDB-3.0.
local function freshDb()
    return { profile = bootstrap.freshProfile(PersonalPlayerNotes), profiles = {} }
end

--#region defaults shape

do
    PersonalPlayerNotes.db = freshDb()
    local profile = PersonalPlayerNotes.db.profile

    check("defaults.schemaVersion matches SCHEMA_VERSION", profile.schemaVersion, PersonalPlayerNotes.SCHEMA_VERSION)
    check("defaults.debug starts false", profile.debug, false)
    check("defaults.minimap.hide starts false", profile.minimap.hide, false)
    check("defaults.minimap.minimapPos starts at 240", profile.minimap.minimapPos, 240)
    check("Group Finder notes are enabled by default", profile.lfgNotes, true)
    check("Group Finder class-colored names are enabled by default", profile.lfgClassColors, true)
    check("defaults.alert.delay starts at 10", profile.alert.delay, 10)
    check("defaults.alert.enabled starts true", profile.alert.enabled, true)
    check("defaults.alert.sessionOnly starts false", profile.alert.sessionOnly, false)
    check("defaults.alert.centerScreen starts true", profile.alert.centerScreen, true)
    check("The message has no horizontal offset by default", profile.alert.messageOffsetX, 0)
    check("The message has no vertical offset by default", profile.alert.messageOffsetY, 0)
    check("defaults.alert.fadeIn starts at 0.2 seconds", profile.alert.fadeIn, 0.2)
    check("defaults.alert.hold starts at 1.5 seconds", profile.alert.hold, 1.5)
    check("defaults.alert.fadeOut starts at 0.4 seconds", profile.alert.fadeOut, 0.4)
    check("defaults.alert.screenFlash is opt-in", profile.alert.screenFlash, false)
    check("defaults.alert.sound starts at default.mp3", profile.alert.sound, "default.mp3")
    check("defaults.alert.customSounds starts empty", #profile.alert.customSounds, 0)
    check("defaults.alert.newCustomSound starts empty", profile.alert.newCustomSound, "")
    check("defaults.alert.customSoundSelected starts empty", profile.alert.customSoundSelected, "")
    check("SoundManifest has 1 entry", #PersonalPlayerNotes.SoundManifest, 1)
    check("SoundManifest lists default.mp3 first", PersonalPlayerNotes.SoundManifest[1], "default.mp3")
    check("defaults.customIcons starts empty", #profile.customIcons, 0)
    check("defaults.newCustomIcon starts empty", profile.newCustomIcon, "")
    check("defaults.customIconSelected starts empty", profile.customIconSelected, "")
    check("defaults.reasons has exactly 1 entry", #profile.reasons, 1)
    check("defaults.reasons[1].id is 1", profile.reasons[1].id, 1)
    check("defaults.reasons[1].icon starts nil", profile.reasons[1].icon, nil)
    check("defaults.reason.icon starts nil", profile.reason.icon, nil)
    check("defaults.listedPlayers has exactly 1 entry", #profile.listedPlayers, 1)
    check("defaults.listedPlayer.id is 1", profile.listedPlayer.id, 1)
    check("defaults.listedPlayer.icon starts nil", profile.listedPlayer.icon, nil)
    check("defaults.listedPlayers[1].icon starts nil", profile.listedPlayers[1].icon, nil)
end

--#endregion

do
    local rows = PersonalPlayerNotes.options.Settings.args.lfgNotes.args
    for _, entry in ipairs({
        { "row1", "lfgPlayerNameFont", "lfgPlayerNameSize" },
        { "row2", "lfgReasonFont", "lfgReasonSize" },
        { "row3", "lfgDescriptionFont", "lfgDescriptionSize" },
    }) do
        local row = rows[entry[1]]
        check("Group Finder " .. entry[1] .. " is an inline row", row and row.inline, true)
        check("Group Finder " .. entry[1] .. " has no title", row and row.name, "")
        check("Group Finder " .. entry[1] .. " contains its font selector", row and row.args[entry[2]] ~= nil, true)
        check("Group Finder " .. entry[1] .. " contains its size slider", row and row.args[entry[3]] ~= nil, true)
        if row and row.args[entry[2]] and row.args[entry[3]] then
            check(
                "Group Finder " .. entry[1] .. " places font before size",
                row.args[entry[2]].order < row.args[entry[3]].order,
                true
            )
        end
    end
    check("Group Finder shows the name row before the reason row", rows.row1.order < rows.row2.order, true)
    check("Group Finder shows the reason row before the description row", rows.row2.order < rows.row3.order, true)
end

do
    local rows = PersonalPlayerNotes.options.Settings.args.tooltipText.args
    for _, entry in ipairs({
        { "row1", "tooltipReasonFont", "tooltipReasonSize" },
        { "row2", "tooltipDescriptionFont", "tooltipDescriptionSize" },
    }) do
        local row = rows[entry[1]]
        check(entry[1] .. " is an inline row", row and row.inline, true)
        check(entry[1] .. " has no visible group title", row and row.name, "")
        check(entry[1] .. " contains its font selector", row and row.args[entry[2]] ~= nil, true)
        check(entry[1] .. " contains its size slider", row and row.args[entry[3]] ~= nil, true)
        if row then
            check(entry[1] .. " places font before size", row.args[entry[2]].order < row.args[entry[3]].order, true)
        end
    end
end

do
    PersonalPlayerNotes.db = freshDb()
    local originalFont = _G.GameTooltipText
    local defaultSize = 13
    _G.GameTooltipText = {
        GetFont = function()
            return "default.ttf", defaultSize, ""
        end,
    }
    local settings = PersonalPlayerNotes.options.Settings.args
    for _, entry in ipairs({
        { settings.tooltipText.args.row1, "tooltipText", "row1" },
        { settings.tooltipText.args.row2, "tooltipText", "row2" },
        { settings.lfgNotes.args.row1, "lfgNotes", "row1" },
        { settings.lfgNotes.args.row2, "lfgNotes", "row2" },
        { settings.lfgNotes.args.row3, "lfgNotes", "row3" },
    }) do
        local group = entry[1]
        for key, option in pairs(group.args) do
            if key:match("Font$") then
                local values, sorting = option.values(), option.sorting()
                check(key .. " sorts inherited font first", sorting[1], "inherit")
                local ordered = {}
                for _, font in ipairs(sorting) do
                    check(key .. " sorting references an available font", type(values[font]), "string")
                    check(key .. " sorting has no duplicate " .. font, ordered[font], nil)
                    ordered[font] = true
                end
                for font in pairs(values) do
                    check(key .. " sorting includes " .. font, ordered[font], true)
                end
            elseif key:match("Size$") then
                local info = { "Settings", entry[2], entry[3], key }
                check(
                    key .. " displays the real default font size",
                    PersonalPlayerNotes[option.get](PersonalPlayerNotes, info),
                    13
                )
                check(key .. " does not offer zero as a font size", option.min, 1)
                check(key .. " keeps inheritance in the profile", PersonalPlayerNotes.db.profile[key], 0)
                defaultSize = 15
                check(
                    key .. " follows changes to the default font",
                    PersonalPlayerNotes[option.get](PersonalPlayerNotes, info),
                    15
                )
                PersonalPlayerNotes[option.set](PersonalPlayerNotes, info, 18)
                check(
                    key .. " keeps a chosen size when the default changes",
                    PersonalPlayerNotes[option.get](PersonalPlayerNotes, info),
                    18
                )
                defaultSize = 13
            end
        end
    end
    _G.GameTooltipText = originalFont
end

do
    PersonalPlayerNotes.db = freshDb()
    local originalFont = _G.GameTooltipText
    _G.GameTooltipText = {
        GetFont = function()
            return "default.ttf", 13
        end,
    }
    local settings = PersonalPlayerNotes.options.Settings.args
    local tooltip = settings.tooltipText.args
    local reason = tooltip.row1.args
    local description = tooltip.row2.args
    local lfg = settings.lfgNotes.args
    local lfgName, lfgReason, lfgDescription = lfg.row1.args, lfg.row2.args, lfg.row3.args
    check("GameTooltip has no player name font option", tooltip.tooltipPlayerNameFont, nil)
    check("GameTooltip has no player name size option", tooltip.tooltipPlayerNameSize, nil)
    for _, entry in ipairs({
        { reason, "tooltipReasonFont", "select", "inherit", "arial" },
        { reason, "tooltipReasonSize", "range", 13, 17 },
        { description, "tooltipDescriptionFont", "select", "inherit", "skurri" },
        { description, "tooltipDescriptionSize", "range", 13, 14 },
        { lfgName, "lfgPlayerNameFont", "select", "inherit", "morpheus", "lfgNotes", "row1" },
        { lfgName, "lfgPlayerNameSize", "range", 13, 18, "lfgNotes", "row1" },
        { lfgReason, "lfgReasonFont", "select", "inherit", "friz", "lfgNotes", "row2" },
        { lfgReason, "lfgReasonSize", "range", 13, 16, "lfgNotes", "row2" },
        { lfgDescription, "lfgDescriptionFont", "select", "inherit", "arial", "lfgNotes", "row3" },
        { lfgDescription, "lfgDescriptionSize", "range", 13, 15, "lfgNotes", "row3" },
    }) do
        local option, key = entry[1][entry[2]], entry[2]
        check(key .. " has the expected control", option and option.type, entry[3])
        if option then
            local info =
                { "Settings", entry[6] or "tooltipText", entry[7] or (entry[1] == reason and "row1" or "row2"), key }
            check(key .. " reads its default", PersonalPlayerNotes[option.get](PersonalPlayerNotes, info), entry[4])
            if entry[3] == "select" then
                for _, font in ipairs({ "inherit", "friz", "inter", "morpheus", "nimrod", "skurri", "arial" }) do
                    check(key .. " offers " .. font, type(option.values()[font]), "string")
                end
            else
                check(key .. " has a positive minimum size", option.min, 1)
                check(key .. " has the expected maximum", option.max, 30)
                check(key .. " uses whole sizes", option.step, 1)
            end
            PersonalPlayerNotes[option.set](PersonalPlayerNotes, info, entry[5])
            check(key .. " saves its value", PersonalPlayerNotes.db.profile[key], entry[5])
            check(key .. " reads its saved value", PersonalPlayerNotes[option.get](PersonalPlayerNotes, info), entry[5])
        end
    end
    _G.GameTooltipText = originalFont
end

do
    PersonalPlayerNotes.db = freshDb()
    local hidden = 0
    PersonalPlayerNotes.lfgNotesTooltip = {
        Hide = function()
            hidden = hidden + 1
        end,
    }
    PersonalPlayerNotes:SetFontSetting({ "lfgNotes", "lfgReasonSize" }, 20)
    check("Changing an LFG font setting hides stale notes", hidden, 1)
    PersonalPlayerNotes:SetFontSetting({ "tooltipText", "tooltipReasonSize" }, 20)
    check("Changing a GameTooltip font setting does not hide LFG notes", hidden, 1)
    PersonalPlayerNotes.lfgNotesTooltip = nil
end

do
    local settings = PersonalPlayerNotes.options.Settings
    check("Options use AceConfig's existing tab navigation", settings.childGroups, "tab")
    local sectionCount = 0
    for _, section in pairs(settings.args) do
        sectionCount = sectionCount + 1
    end
    check("Options retain all six existing and text settings sections", sectionCount, 6)
    for _, key in ipairs({ "minimap", "contextMenu", "lfgNotes", "tooltipText", "alert", "custom" }) do
        local section = settings.args[key]
        check("The " .. key .. " section remains an options group", section.type, "group")
        check("The " .. key .. " section is shown as a separate tab", section.inline, false)
    end
    check("Context menu controls retain their existing row layout", settings.args.contextMenu.args.row1.inline, true)
    check("Alert controls retain their existing row layout", settings.args.alert.args.row1.inline, true)
end

do
    local previousAddon = _G.PersonalPlayerNotes
    local addon = bootstrap.loadAddon()
    addon.db = { profile = bootstrap.freshProfile(addon), profiles = {} }
    local options = addon.options
    local custom = options.Settings.args.custom
    check("The Custom tab has its own name", custom.name, "PPN_SETTINGS_CUSTOM")

    local locales = {}
    for _, file in ipairs({ "enUS", "zhCN" }) do
        local handle = assert(io.open("Locales/" .. file .. ".lua", "rb"))
        locales[file] = handle:read("*a")
        handle:close()
    end

    local function CheckTexts(option, path)
        for _, field in ipairs({ "name", "desc" }) do
            local text = option[field]
            if type(text) == "string" and text ~= "" then
                for file, content in pairs(locales) do
                    check(
                        path .. " " .. field .. " is translated in " .. file,
                        content:find('L["' .. text .. '"]', 1, true) ~= nil,
                        true
                    )
                end
            end
        end
        for key, child in pairs(option.args or {}) do
            CheckTexts(child, path .. "." .. key)
        end
    end
    CheckTexts(custom, "custom")

    local function FindCustomControls(option, path)
        for key, child in pairs(option.args or {}) do
            if child ~= custom then
                check(path .. "." .. key .. " does not manage custom files", key:find("[cC]ustom"), nil)
                FindCustomControls(child, path .. "." .. key)
            end
        end
    end
    for name, group in pairs(options) do
        FindCustomControls(group, name)
    end

    local previousUIParent = _G.UIParent
    addon.Print = function() end
    _G.UIParent = {
        CreateFontString = function()
            return { SetFont = function() end }
        end,
    }
    local profile = addon.db.profile
    local previousOrder = 0
    for _, entry in ipairs({
        { "fonts", "Font", profile, "mine.ttf" },
        { "icons", "Icon", profile, "mine.png" },
        { "sounds", "Sound", profile.alert, "mine.ogg" },
    }) do
        local section, kind, store, file = custom.args[entry[1]], entry[2], entry[3], entry[4]
        check(kind .. " section is shown inside the Custom tab", section.inline, true)
        check(kind .. " section follows the previous one", section.order > previousOrder, true)
        previousOrder = section.order
        local input = section.args.row1.args["newCustom" .. kind]
        local list = section.args.row2.args["custom" .. kind .. "Selected"]
        local remove = section.args.row2.args["removeCustom" .. kind]
        check(kind .. " list is disabled while empty", list.disabled(), true)
        check(kind .. " cannot be removed while nothing is selected", remove.disabled(), true)
        input.set({}, file)
        check(kind .. " input adds the file", store["custom" .. kind .. "s"][1], file)
        check(kind .. " input is cleared", input.get({}), "")
        check(kind .. " list offers the file", list.values()[file], file)
        check(kind .. " list selects the new file", list.get({}), file)
        check(kind .. " list is enabled", list.disabled(), false)
        check(kind .. " can be removed", remove.disabled(), false)
        addon[remove.func](addon)
        check(kind .. " is removed", #store["custom" .. kind .. "s"], 0)
        check(kind .. " selection is cleared", list.get({}), "")
    end
    _G.UIParent, _G.PersonalPlayerNotes = previousUIParent, previousAddon
end

do
    PersonalPlayerNotes.db = freshDb()
    local profile = PersonalPlayerNotes.db.profile
    profile.alert.customSounds = { "first.ogg", "second.ogg" }
    profile.alert.sound = "second.ogg"
    profile.reasons[1].sound, profile.reason.sound = "first.ogg", "first.ogg"
    profile.listedPlayers[1].sound, profile.listedPlayer.sound = "first.ogg", "first.ogg"
    profile.reasons[2] = { id = 2, sound = "second.ogg" }
    profile.alert.customSoundSelected = "first.ogg"
    PersonalPlayerNotes:RemoveCustomSound()
    check("Removing another custom sound keeps the global sound", profile.alert.sound, "second.ogg")
    check("Removing a custom sound selects the remaining one", profile.alert.customSoundSelected, "second.ogg")
    check("Reasons using the removed sound inherit again", profile.reasons[1].sound, nil)
    check("The selected reason inherits again", profile.reason.sound, nil)
    check("Players using the removed sound inherit again", profile.listedPlayers[1].sound, nil)
    check("The selected player inherits again", profile.listedPlayer.sound, nil)
    check("Reasons using another sound are unchanged", profile.reasons[2].sound, "second.ogg")
end

do
    local heights = {}
    local frame = {
        children = { { type = "TabGroup", content = {} } },
        SetHeight = function(_, height)
            heights[#heights + 1] = height
        end,
    }
    local ok = pcall(
        PersonalPlayerNotes.ResizeDialogToContent,
        PersonalPlayerNotes,
        "PersonalPlayerNotesSettings Options",
        frame
    )
    check("Tabbed Options do not call ScrollFrame-only sizing methods", ok, true)
    check("Tabbed Options retain their available window height", #heights, 0)

    heights = {}
    local scrollUpdates = 0
    frame.children[1] = {
        content = {
            GetHeight = function()
                return 0
            end,
        },
        FixScroll = function()
            scrollUpdates = scrollUpdates + 1
        end,
    }
    PersonalPlayerNotes:ResizeDialogToContent("PersonalPlayerNotesSettings Reasons", frame)
    check("Non-tabbed dialogs still measure at maximum height", heights[1], PersonalPlayerNotes.MAX_DIALOG_HEIGHT)
    check("Non-tabbed dialogs still respect their minimum height", heights[2], PersonalPlayerNotes.MIN_DIALOG_HEIGHT)
    check("Non-tabbed dialogs still update scrolling before and after sizing", scrollUpdates, 2)
end

do
    PersonalPlayerNotes.db = freshDb()
    local group = PersonalPlayerNotes.options.Settings.args.lfgNotes
    check("Settings includes a Group Finder notes group", type(group), "table")
    check("Group Finder notes have their own settings group", group.type, "group")
    check("Group Finder notes are contained in their own tab", group.inline, false)
    check("The Group Finder settings group has a localized title", group.name, "PPN_SETTINGS_GROUP_FINDER")
    local option = group.args and group.args.enabled
    check("The Group Finder group contains the existing display toggle", type(option), "table")
    if option then
        check("Group Finder notes use the existing toggle control", option.type, "toggle")
        check("Group Finder notes toggle leaves room for the class-color toggle", option.width, 1.5)
        check(
            "The Group Finder notes option reads the default",
            PersonalPlayerNotes[option.get](PersonalPlayerNotes),
            true
        )
        local hidden = 0
        PersonalPlayerNotes.lfgNotesTooltip = {
            Hide = function()
                hidden = hidden + 1
            end,
        }
        PersonalPlayerNotes[option.set](PersonalPlayerNotes, { "lfgNotes", "enabled" }, false)
        check("The Group Finder notes option saves Off", PersonalPlayerNotes.db.profile.lfgNotes, false)
        check("The Group Finder notes getter reads Off", PersonalPlayerNotes[option.get](PersonalPlayerNotes), false)
        check("Turning Group Finder notes off hides the open notes panel", hidden, 1)
        PersonalPlayerNotes[option.set](PersonalPlayerNotes, { "lfgNotes", "enabled" }, true)
        check("The Group Finder notes option saves On", PersonalPlayerNotes.db.profile.lfgNotes, true)
        check("Enabling Group Finder notes does not hide the panel", hidden, 1)
        PersonalPlayerNotes.lfgNotesTooltip = nil
    end
    local classOption = group.args.classColors
    check("The Group Finder tab includes a class-colored names toggle", type(classOption), "table")
    if classOption then
        check("Class-colored names use the existing toggle control", classOption.type, "toggle")
        check("Class-color toggle fits beside the Group Finder notes toggle", classOption.width, 1.5)
        check(
            "The class-color toggle reads the default",
            PersonalPlayerNotes[classOption.get](PersonalPlayerNotes),
            true
        )
        local hidden = 0
        PersonalPlayerNotes.lfgNotesTooltip = {
            Hide = function()
                hidden = hidden + 1
            end,
        }
        PersonalPlayerNotes[classOption.set](PersonalPlayerNotes, { "lfgNotes", "classColors" }, false)
        check("The class-color option saves Off", PersonalPlayerNotes.db.profile.lfgClassColors, false)
        check("The class-color getter reads Off", PersonalPlayerNotes[classOption.get](PersonalPlayerNotes), false)
        check("Changing name colors hides stale rendered notes", hidden, 1)
        check(
            "Turning name colors off leaves Group Finder notes enabled",
            PersonalPlayerNotes.db.profile.lfgNotes,
            true
        )
        PersonalPlayerNotes[classOption.set](PersonalPlayerNotes, { "lfgNotes", "classColors" }, true)
        check("The class-color option saves On", PersonalPlayerNotes.db.profile.lfgClassColors, true)
        PersonalPlayerNotes.lfgNotesTooltip = nil
    end
end

--#region Alert

do
    PersonalPlayerNotes.db = freshDb()

    -- SetAlertSoundEffect/PlayAlertSoundEffect call the global PlaySoundFile,
    -- so it must be stubbed before either is invoked.
    local playedPath, playedChannel
    _G.PlaySoundFile = function(path, channel)
        playedPath, playedChannel = path, channel
    end

    check("GetAlert reads the requested alert field", PersonalPlayerNotes:GetAlert({ "delay" }), 10)
    PersonalPlayerNotes:SetAlert({ "delay" }, 25)
    check("SetAlert writes the requested alert field", PersonalPlayerNotes:GetAlert({ "delay" }), 25)
    PersonalPlayerNotes:SetAlert({ "alert", "row6", "fadeIn" }, 0.5)
    check("Alert timing is set through its option path", PersonalPlayerNotes:GetAlert({ "fadeIn" }), 0.5)
    PersonalPlayerNotes:SetAlert({ "alert", "row7", "messageOffsetX" }, 100)
    PersonalPlayerNotes:SetAlert({ "alert", "row7", "messageOffsetY" }, -75)
    check(
        "The horizontal offset is saved through its option path",
        PersonalPlayerNotes:GetAlert({ "messageOffsetX" }),
        100
    )
    check(
        "The vertical offset is saved through its option path",
        PersonalPlayerNotes:GetAlert({ "messageOffsetY" }),
        -75
    )

    check(
        "GetAlertSoundEffect reads the current sound filename",
        PersonalPlayerNotes:GetAlertSoundEffect(),
        "default.mp3"
    )

    PersonalPlayerNotes:PlayAlertSoundEffect()
    check(
        "PlayAlertSoundEffect plays the currently selected sound file",
        playedPath,
        "Interface\\AddOns\\PersonalPlayerNotes\\Sounds\\default.mp3"
    )
    check("PlayAlertSoundEffect defaults to the master channel", playedChannel, "master")

    PersonalPlayerNotes:PlayAlertSoundEffect("alarmbuzz.ogg", "sfx")
    check(
        "PlayAlertSoundEffect accepts an explicit effect filename",
        playedPath,
        "Interface\\AddOns\\PersonalPlayerNotes\\Sounds\\alarmbuzz.ogg"
    )
    check("PlayAlertSoundEffect accepts an explicit channel", playedChannel, "sfx")

    PersonalPlayerNotes:SetAlertSoundEffect({ "sound" }, "alarmbuzzer.ogg")
    check(
        "SetAlertSoundEffect writes the sound filename",
        PersonalPlayerNotes.db.profile.alert.sound,
        "alarmbuzzer.ogg"
    )
    check(
        "SetAlertSoundEffect does not auto-play the newly selected sound",
        playedPath,
        "Interface\\AddOns\\PersonalPlayerNotes\\Sounds\\alarmbuzz.ogg"
    )

    PersonalPlayerNotes.db.profile.alert.newCustomSound = "  mine.mp3  "
    PersonalPlayerNotes:AddCustomSound()
    check(
        "AddCustomSound trims and adds the typed filename",
        PersonalPlayerNotes.db.profile.alert.customSounds[1],
        "mine.mp3"
    )
    check("AddCustomSound clears the input field", PersonalPlayerNotes.db.profile.alert.newCustomSound, "")
    check("IsCustomSound recognizes an added custom sound", PersonalPlayerNotes:IsCustomSound("mine.mp3"), true)
    check("IsCustomSound is false for a shipped sound", PersonalPlayerNotes:IsCustomSound("default.mp3"), false)

    PersonalPlayerNotes.db.profile.alert.newCustomSound = "mine.mp3"
    PersonalPlayerNotes:AddCustomSound()
    check("AddCustomSound does not add a duplicate", #PersonalPlayerNotes.db.profile.alert.customSounds, 1)

    PersonalPlayerNotes.db.profile.alert.newCustomSound = "default.mp3"
    PersonalPlayerNotes:AddCustomSound()
    check(
        "AddCustomSound does not add a name already in the shipped manifest",
        #PersonalPlayerNotes.db.profile.alert.customSounds,
        1
    )

    PersonalPlayerNotes.db.profile.alert.newCustomSound = "   "
    PersonalPlayerNotes:AddCustomSound()
    check("AddCustomSound ignores a blank/whitespace-only name", #PersonalPlayerNotes.db.profile.alert.customSounds, 1)

    PersonalPlayerNotes:SetAlertSoundEffect({ "sound" }, "mine.mp3")
    check(
        "SetAlertSoundEffect stores a custom-added sound without auto-playing it",
        PersonalPlayerNotes.db.profile.alert.sound,
        "mine.mp3"
    )
    check(
        "SetAlertSoundEffect leaves the last played sound unchanged",
        playedPath,
        "Interface\\AddOns\\PersonalPlayerNotes\\Sounds\\alarmbuzz.ogg"
    )

    PersonalPlayerNotes:RemoveCustomSound()
    check(
        "RemoveCustomSound removes the currently selected custom sound",
        #PersonalPlayerNotes.db.profile.alert.customSounds,
        0
    )
    check(
        "RemoveCustomSound resets the global selection back to the default sound",
        PersonalPlayerNotes.db.profile.alert.sound,
        "default.mp3"
    )

    PersonalPlayerNotes.db.profile.alert.sound = "default.mp3"
    PersonalPlayerNotes:RemoveCustomSound()
    check(
        "RemoveCustomSound is a no-op when the current selection isn't a custom sound",
        PersonalPlayerNotes.db.profile.alert.sound,
        "default.mp3"
    )

    _G.PlaySoundFile = nil
end

--#endregion

--#region Custom Icons

do
    PersonalPlayerNotes.db = freshDb()

    PersonalPlayerNotes.db.profile.newCustomIcon = "  mine.png  "
    PersonalPlayerNotes:AddCustomIcon()
    check("AddCustomIcon trims and adds the typed filename", PersonalPlayerNotes.db.profile.customIcons[1], "mine.png")
    check("AddCustomIcon clears the input field", PersonalPlayerNotes.db.profile.newCustomIcon, "")
    check("AddCustomIcon selects the newly added icon", PersonalPlayerNotes.db.profile.customIconSelected, "mine.png")
    check("IsCustomIcon recognizes an added custom icon", PersonalPlayerNotes:IsCustomIcon("mine.png"), true)
    check("IsCustomIcon is false for an unadded filename", PersonalPlayerNotes:IsCustomIcon("other.png"), false)

    PersonalPlayerNotes.db.profile.newCustomIcon = "mine.png"
    PersonalPlayerNotes:AddCustomIcon()
    check("AddCustomIcon does not add a duplicate", #PersonalPlayerNotes.db.profile.customIcons, 1)

    PersonalPlayerNotes.db.profile.newCustomIcon = "   "
    PersonalPlayerNotes:AddCustomIcon()
    check("AddCustomIcon ignores a blank/whitespace-only name", #PersonalPlayerNotes.db.profile.customIcons, 1)

    PersonalPlayerNotes.db.profile.newCustomIcon = "second.png"
    PersonalPlayerNotes:AddCustomIcon()
    check("AddCustomIcon appends a second entry", #PersonalPlayerNotes.db.profile.customIcons, 2)

    PersonalPlayerNotes.db.profile.customIconSelected = "mine.png"
    PersonalPlayerNotes:RemoveCustomIcon()
    check("RemoveCustomIcon removes the selected custom icon", #PersonalPlayerNotes.db.profile.customIcons, 1)
    check(
        "RemoveCustomIcon re-selects the remaining icon",
        PersonalPlayerNotes.db.profile.customIconSelected,
        "second.png"
    )

    PersonalPlayerNotes:RemoveCustomIcon()
    check("RemoveCustomIcon can empty the custom icons list", #PersonalPlayerNotes.db.profile.customIcons, 0)
    check(
        "RemoveCustomIcon resets the selection to blank when empty",
        PersonalPlayerNotes.db.profile.customIconSelected,
        ""
    )

    PersonalPlayerNotes:RemoveCustomIcon()
    check("RemoveCustomIcon is a no-op when nothing is selected", #PersonalPlayerNotes.db.profile.customIcons, 0)
end

--#endregion

--#region Fonts

do
    local previousLocale, previousAddon = _G.GetLocale, _G.PersonalPlayerNotes
    local latin = "inherit,arial,friz,inter,morpheus,nimrod,skurri"
    for locale, expected in pairs({
        enUS = latin,
        enGB = latin,
        deDE = latin,
        ruRU = "inherit,arial,friz,inter,morpheus,skurri",
        koKR = "inherit,2002,2002b,k_damage,k_pagetext",
        zhCN = "inherit,arhei,arkai_c,arkai_t",
        zhTW = "inherit,bhei00m,bhei01b,bkai00m,blei00d",
    }) do
        _G.GetLocale = function()
            return locale
        end
        local addon = bootstrap.loadAddon()
        addon.db = { profile = bootstrap.freshProfile(addon), profiles = {} }
        local option = addon.options.Settings.args.tooltipText.args.row1.args.tooltipReasonFont
        check(locale .. " clients only offer their own fonts", table.concat(option.sorting(), ","), expected)
        for _, font in ipairs(option.sorting()) do
            check(locale .. " names " .. font, type(option.values()[font]), "string")
            check(locale .. " resolves " .. font, addon:GetFontPath(font) ~= nil, font ~= "inherit")
        end
        addon.db.profile.tooltipReasonFont = "friz"
        local hasFriz = addon:GetFontPath("friz") ~= nil
        check(
            locale .. " shows inherit when the saved font belongs to another language",
            addon:GetFontSetting({ "tooltipReasonFont" }),
            hasFriz and "friz" or "inherit"
        )
        check(locale .. " keeps the saved font", addon.db.profile.tooltipReasonFont, "friz")
        if locale == "ruRU" then
            check("Russian clients use the Cyrillic font file", addon:GetFontPath("friz"), "Fonts\\FRIZQT___CYR.TTF")
        end
    end
    _G.GetLocale, _G.PersonalPlayerNotes = previousLocale, previousAddon
end

do
    PersonalPlayerNotes.db = freshDb()
    local profile = PersonalPlayerNotes.db.profile
    local previousUIParent, previousPrint = _G.UIParent, PersonalPlayerNotes.Print
    local messages, loadable, probedPath = {}, true, nil
    PersonalPlayerNotes.Print = function(_, message)
        messages[#messages + 1] = message
    end
    _G.UIParent = {
        CreateFontString = function()
            return {
                SetFont = function(_, path)
                    probedPath = path
                    return loadable
                end,
            }
        end,
    }
    local function Add(name)
        profile.newCustomFont = name
        PersonalPlayerNotes:AddCustomFont()
    end

    check("defaults.customFonts starts empty", #profile.customFonts, 0)
    Add("  Mine.TTF  ")
    check("AddCustomFont trims and adds the typed filename", profile.customFonts[1], "Mine.TTF")
    check("AddCustomFont clears the input field", profile.newCustomFont, "")
    check("AddCustomFont selects the new font", profile.customFontSelected, "Mine.TTF")
    check(
        "Custom fonts load from the addon's Fonts folder",
        probedPath,
        "Interface\\AddOns\\PersonalPlayerNotes\\Fonts\\Mine.TTF"
    )
    check("A loadable font gives no warning", #messages, 0)
    Add("Mine.TTF")
    Add("   ")
    check("Duplicate and blank names are ignored", #profile.customFonts, 1)
    check("Duplicate and blank names give no warning", #messages, 0)
    for _, invalid in ipairs({ "font", "font.png", "..\\font.ttf", "sub/font.ttf", "a|b.ttf" }) do
        Add(invalid)
        check("AddCustomFont rejects " .. invalid, PersonalPlayerNotes:IsCustomFont(invalid), false)
    end
    check("Every rejected name is explained", #messages, 5)
    Add("inter-black.ttf")
    check("The included font is not added a second time", #profile.customFonts, 1)
    local interPath = PersonalPlayerNotes:GetFontPath("inter")
    check(
        "The included font loads from the addon's Fonts folder",
        interPath,
        "Interface\\AddOns\\PersonalPlayerNotes\\Fonts\\Inter-Black.ttf"
    )
    local fontFile = io.open("Fonts/" .. interPath:match("[^\\]+$"), "rb")
    check("The included font file exists", fontFile ~= nil, true)
    if fontFile then
        fontFile:close()
    end
    loadable = false
    Add("later.otf")
    check("A font that needs a restart is still added", PersonalPlayerNotes:IsCustomFont("later.otf"), true)
    check("A font that needs a restart is explained", #messages, 6)

    local settings = PersonalPlayerNotes.options.Settings.args
    for _, option in ipairs({
        settings.tooltipText.args.row1.args.tooltipReasonFont,
        settings.tooltipText.args.row2.args.tooltipDescriptionFont,
        settings.lfgNotes.args.row1.args.lfgPlayerNameFont,
        settings.lfgNotes.args.row2.args.lfgReasonFont,
        settings.lfgNotes.args.row3.args.lfgDescriptionFont,
    }) do
        check(option.name .. " offers the custom font", option.values()["Mine.TTF"], "Mine.TTF")
        check(option.name .. " keeps inherit first", option.sorting()[1], "inherit")
        check(option.name .. " lists custom fonts last", option.sorting()[#option.sorting()], "later.otf")
    end

    profile.tooltipReasonFont, profile.lfgReasonFont, profile.lfgDescriptionFont = "Mine.TTF", "Mine.TTF", "arial"
    check("A selected custom font is shown", PersonalPlayerNotes:GetFontSetting({ "tooltipReasonFont" }), "Mine.TTF")
    profile.customFontSelected = "Mine.TTF"
    PersonalPlayerNotes:RemoveCustomFont()
    check("RemoveCustomFont removes the selected font", PersonalPlayerNotes:IsCustomFont("Mine.TTF"), false)
    check("RemoveCustomFont selects the remaining font", profile.customFontSelected, "later.otf")
    check("RemoveCustomFont resets the tooltip setting using it", profile.tooltipReasonFont, "inherit")
    check("RemoveCustomFont resets the LFG setting using it", profile.lfgReasonFont, "inherit")
    check("RemoveCustomFont leaves other settings alone", profile.lfgDescriptionFont, "arial")
    PersonalPlayerNotes:RemoveCustomFont()
    PersonalPlayerNotes:RemoveCustomFont()
    check("RemoveCustomFont can empty the list", #profile.customFonts, 0)
    check("RemoveCustomFont blanks the selection when empty", profile.customFontSelected, "")

    _G.UIParent, PersonalPlayerNotes.Print = previousUIParent, previousPrint
end

--#endregion

--#region Reasons

do
    PersonalPlayerNotes.db = freshDb()

    check(
        "GetReasons returns the profile's reasons table",
        PersonalPlayerNotes:GetReasons(),
        PersonalPlayerNotes.db.profile.reasons
    )

    local newReasons = { { id = 1, reason = "Custom", color = { r = 1, g = 1, b = 1 }, alert = true } }
    PersonalPlayerNotes:SetReasons(newReasons)
    check("SetReasons replaces the profile's reasons table", PersonalPlayerNotes.db.profile.reasons, newReasons)
end

do
    PersonalPlayerNotes.db = freshDb()
    local originalReasonText = PersonalPlayerNotes.db.profile.reason.reason
    local reasonOptions = PersonalPlayerNotes.options.Reasons.args
    check("The default reason does not disable the create-reason input", not reasonOptions.reason.disabled, true)
    check("The default reason still cannot be removed", reasonOptions.remove.disabled(), true)

    check("GetReason reads the current reason field", PersonalPlayerNotes:GetReason({ "reason" }), originalReasonText)

    -- Re-submitting the same text is a no-op: no new reason is added.
    PersonalPlayerNotes:SetReason({ "reason" }, originalReasonText)
    check("SetReason with the same text does not add a new reason", #PersonalPlayerNotes:GetReasons(), 1)

    -- Submitting different text adds a *new* reason and selects it, leaving
    -- the original reason entry untouched (this is the actual behavior of
    -- SetReason: it never edits reasons[reason.id] in place).
    PersonalPlayerNotes:SetReason({ "reason" }, "Ninja looter")
    check("SetReason with new text adds a new reason", #PersonalPlayerNotes:GetReasons(), 2)
    check("SetReason selects the newly added reason", PersonalPlayerNotes.db.profile.reason.id, 2)
    check("SetReason's new reason has the submitted text", PersonalPlayerNotes.db.profile.reason.reason, "Ninja looter")
    check(
        "SetReason leaves the original reason entry untouched",
        PersonalPlayerNotes:GetReasons()[1].reason,
        originalReasonText
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasons({
        { id = 1, reason = "First", color = { r = 1, g = 1, b = 1 }, alert = false },
        { id = 2, reason = "Second", color = { r = 0, g = 0, b = 0 }, alert = true },
    })

    PersonalPlayerNotes:SelectedReason({ "id" }, 2)
    check(
        "SelectedReason syncs reason.reason from the chosen entry",
        PersonalPlayerNotes.db.profile.reason.reason,
        "Second"
    )
    check("SelectedReason syncs reason.alert from the chosen entry", PersonalPlayerNotes.db.profile.reason.alert, true)

    local idBeforeInvalidSelection = PersonalPlayerNotes.db.profile.reason.id
    PersonalPlayerNotes:SelectedReason({ "id" }, 99)
    check(
        "SelectedReason with an out-of-range id leaves the current selection untouched",
        PersonalPlayerNotes.db.profile.reason.id,
        idBeforeInvalidSelection
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasons({
        { id = 1, reason = "First", color = { r = 1, g = 1, b = 1 }, alert = false },
        { id = 2, reason = "Second", color = { r = 0, g = 0, b = 0 }, alert = true },
    })
    PersonalPlayerNotes.db.profile.reason.id = 2

    PersonalPlayerNotes:RemoveReason()
    check("RemoveReason removes the selected reason", #PersonalPlayerNotes:GetReasons(), 1)
    check("RemoveReason re-selects the new last reason", PersonalPlayerNotes.db.profile.reason.id, 1)
    check(
        "RemoveReason syncs reason.reason to the new last reason",
        PersonalPlayerNotes.db.profile.reason.reason,
        "First"
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasonColor({ "color" }, 0.25, 0.5, 0.75)
    local r, g, b = PersonalPlayerNotes:GetReasonColor({ "color" })
    check("SetReasonColor/GetReasonColor round-trip (r)", r, 0.25)
    check("SetReasonColor/GetReasonColor round-trip (g)", g, 0.5)
    check("SetReasonColor/GetReasonColor round-trip (b)", b, 0.75)

    PersonalPlayerNotes.db.profile.reason.color = {}
    local dr, dg, db = PersonalPlayerNotes:GetReasonColor({ "color" })
    check("GetReasonColor defaults a missing r to 1", dr, 1)
    check("GetReasonColor defaults a missing g to 1", dg, 1)
    check("GetReasonColor defaults a missing b to 1", db, 1)
end

do
    PersonalPlayerNotes.db = freshDb()
    check("GetReasonAlert reads the current alert flag", PersonalPlayerNotes:GetReasonAlert({ "alert" }), false)
    PersonalPlayerNotes:SetReasonAlert({ "alert" }, true)
    check("SetReasonAlert writes the alert flag on reason", PersonalPlayerNotes.db.profile.reason.alert, true)
    check(
        "SetReasonAlert also updates the matching entry in reasons[]",
        PersonalPlayerNotes:GetReasons()[PersonalPlayerNotes.db.profile.reason.id].alert,
        true
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    check(
        "GetReasonSound defaults to __inherit__ when unset",
        PersonalPlayerNotes:GetReasonSound({ "sound" }),
        "__inherit__"
    )

    PersonalPlayerNotes:SetReasonSound({ "sound" }, "alarmbuzz.ogg")
    check("SetReasonSound writes the sound on reason", PersonalPlayerNotes.db.profile.reason.sound, "alarmbuzz.ogg")
    check(
        "SetReasonSound also updates the matching entry in reasons[]",
        PersonalPlayerNotes:GetReasons()[PersonalPlayerNotes.db.profile.reason.id].sound,
        "alarmbuzz.ogg"
    )
    check("GetReasonSound reads the overridden sound", PersonalPlayerNotes:GetReasonSound({ "sound" }), "alarmbuzz.ogg")

    PersonalPlayerNotes:SetReasonSound({ "sound" }, "__inherit__")
    check("SetReasonSound(__inherit__) stores nil", PersonalPlayerNotes.db.profile.reason.sound, nil)
    check(
        "GetReasonSound reports __inherit__ again after clearing",
        PersonalPlayerNotes:GetReasonSound({ "sound" }),
        "__inherit__"
    )

    check("GetReasonIcon defaults to blank input when unset", PersonalPlayerNotes:GetReasonIcon({ "icon" }), "")

    PersonalPlayerNotes:SetReasonIcon({ "icon" }, "Interface\\Icons\\INV_Misc_QuestionMark")
    check(
        "SetReasonIcon writes the icon on reason",
        PersonalPlayerNotes.db.profile.reason.icon,
        "Interface\\Icons\\INV_Misc_QuestionMark"
    )
    check(
        "SetReasonIcon also updates the matching entry in reasons[]",
        PersonalPlayerNotes:GetReasons()[PersonalPlayerNotes.db.profile.reason.id].icon,
        "Interface\\Icons\\INV_Misc_QuestionMark"
    )

    PersonalPlayerNotes:SetReasonIcon({ "icon" }, "")
    check("SetReasonIcon(blank) stores nil", PersonalPlayerNotes.db.profile.reason.icon, nil)

    PersonalPlayerNotes:SetReasonIcon({ "icon" }, "12345")
    check("SetReasonIcon accepts numeric fileIDs", PersonalPlayerNotes.db.profile.reason.icon, "12345")

    PersonalPlayerNotes:SetReasonIcon({ "icon" }, "|Tbad|t")
    check("SetReasonIcon rejects unsafe texture tags", PersonalPlayerNotes.db.profile.reason.icon, nil)
end

--#endregion

--#region Listed players

do
    PersonalPlayerNotes.db = freshDb()
    check(
        "GetListedPlayers returns the profile's listedPlayers table",
        PersonalPlayerNotes:GetListedPlayers(),
        PersonalPlayerNotes.db.profile.listedPlayers
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    local player = PersonalPlayerNotes.db.profile.listedPlayers[1]
    local secret = setmetatable({}, {
        __tostring = function()
            error("Secret identity must not be converted to a string")
        end,
    })
    local previousIsSecretValue = _G.issecretvalue
    _G.issecretvalue = function(value)
        return value == secret
    end

    local nameOk, nameResult = pcall(PersonalPlayerNotes.GetListedPlayer, PersonalPlayerNotes, secret, player.realm)
    local realmOk, realmResult = pcall(PersonalPlayerNotes.GetListedPlayer, PersonalPlayerNotes, player.name, secret)
    _G.issecretvalue = previousIsSecretValue

    check("GetListedPlayer does not convert a secret name", nameOk, true)
    check("GetListedPlayer does not convert a secret realm", realmOk, true)
    if nameOk then
        check("GetListedPlayer skips a secret name", nameResult, nil)
    end
    if realmOk then
        check("GetListedPlayer skips a secret realm", realmResult, nil)
    end
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasons({ { id = 1, reason = "AFK", color = { r = 1, g = 1, b = 1 }, alert = false } })
    PersonalPlayerNotes.db.profile.listedPlayers = {}
    PersonalPlayerNotes.db.profile.listedPlayer.id = 0

    local created = PersonalPlayerNotes:NewListedPlayer("Thrall", "Frostmourne")
    check("NewListedPlayer assigns the first id", created.id, 1)
    check("NewListedPlayer stores the given name", created.name, "Thrall")
    check("NewListedPlayer stores the given realm", created.realm, "Frostmourne")
    check("NewListedPlayer defaults reason to 1", created.reason, 1)
    check("NewListedPlayer defaults description to an empty string", created.description, "")
    check("NewListedPlayer appends to listedPlayers", #PersonalPlayerNotes:GetListedPlayers(), 1)

    local found = PersonalPlayerNotes:GetListedPlayer("Thrall", "Frostmourne")
    check("GetListedPlayer finds a player by name/realm", found, created)

    local notFound = PersonalPlayerNotes:GetListedPlayer("Jaina", "Frostmourne")
    check("GetListedPlayer returns nil for an unlisted player", notFound, nil)

    check(
        "GetListedPlayerIcon defaults to blank input when unset",
        PersonalPlayerNotes:GetListedPlayerIcon({ "icon" }),
        ""
    )

    PersonalPlayerNotes:SetListedPlayerIcon({ "icon" }, "Interface\\Icons\\INV_Sword_04")
    check(
        "SetListedPlayerIcon writes the icon on listedPlayer",
        PersonalPlayerNotes.db.profile.listedPlayer.icon,
        "Interface\\Icons\\INV_Sword_04"
    )
    check(
        "SetListedPlayerIcon also updates the backing listedPlayers[] entry",
        PersonalPlayerNotes.db.profile.listedPlayers[1].icon,
        "Interface\\Icons\\INV_Sword_04"
    )

    PersonalPlayerNotes:SetListedPlayerIcon({ "icon" }, "")
    check("SetListedPlayerIcon(blank) stores nil", PersonalPlayerNotes.db.profile.listedPlayer.icon, nil)
end

-- SetListedPlayerRealm/SetListedPlayerName sync ALL fields from the
-- `listedPlayer` scratch/mirror object onto the stored player entry (not
-- just the field being edited), so the mirror must be fully populated to
-- match the player being edited first - exactly like the real options UI
-- would do via SetListedPlayerSelected before editing a sub-field.
local function selectPlayerForEditing(player)
    local listedPlayer = PersonalPlayerNotes.db.profile.listedPlayer
    listedPlayer.id = player.id
    listedPlayer.name = player.name
    listedPlayer.realm = player.realm
    listedPlayer.reason = player.reason
    listedPlayer.description = player.description
    listedPlayer.color = player.color
    listedPlayer.alert = player.alert
end

do
    PersonalPlayerNotes.db = freshDb()
    local player = {
        id = 1,
        name = "Thrall",
        realm = "Frostmourne",
        reason = 1,
        description = "",
        color = { r = 1, g = 1, b = 1 },
        alert = true,
    }
    PersonalPlayerNotes.db.profile.listedPlayers = { player }
    selectPlayerForEditing(player)

    check(
        "GetListedPlayerRealm reads the selected-player mirror",
        PersonalPlayerNotes:GetListedPlayerRealm({ "realm" }),
        "Frostmourne"
    )

    PersonalPlayerNotes:SetListedPlayerRealm({ "realm" }, "Stormrage")
    check(
        "SetListedPlayerRealm updates the stored player's realm",
        PersonalPlayerNotes:GetListedPlayers()[1].realm,
        "Stormrage"
    )
    check(
        "SetListedPlayerRealm keeps the stored player's name intact",
        PersonalPlayerNotes:GetListedPlayers()[1].name,
        "Thrall"
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    local player = {
        id = 1,
        name = "Thrall",
        realm = "Frostmourne",
        reason = 1,
        description = "",
        color = { r = 1, g = 1, b = 1 },
        alert = true,
    }
    PersonalPlayerNotes.db.profile.listedPlayers = { player }
    selectPlayerForEditing(player)

    check(
        "GetListedPlayerName reads the selected-player mirror",
        PersonalPlayerNotes:GetListedPlayerName({ "name" }),
        "Thrall"
    )

    -- Renaming to a name that already exists at the same realm should sync
    -- fields onto the existing entry instead of creating a duplicate.
    PersonalPlayerNotes:SetListedPlayerName({ "name" }, "Thrall")
    check("SetListedPlayerName on an unchanged name keeps a single entry", #PersonalPlayerNotes:GetListedPlayers(), 1)

    -- Renaming to a name/realm combination that doesn't exist yet creates a
    -- brand new listed player instead.
    PersonalPlayerNotes:SetListedPlayerName({ "name" }, "Jaina")
    check("SetListedPlayerName with an unknown name creates a new entry", #PersonalPlayerNotes:GetListedPlayers(), 2)
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Thrall",
            realm = "Frostmourne",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = true,
        },
        {
            id = 2,
            name = "Jaina",
            realm = "Theramore",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = false,
        },
    }
    PersonalPlayerNotes.db.profile.listedPlayer.id = 2

    PersonalPlayerNotes:RemoveListedPlayer()
    check("RemoveListedPlayer removes the selected player", #PersonalPlayerNotes:GetListedPlayers(), 1)
    check("RemoveListedPlayer re-selects the new last player", PersonalPlayerNotes.db.profile.listedPlayer.id, 1)
    check(
        "RemoveListedPlayer syncs listedPlayer.name to the new last player",
        PersonalPlayerNotes.db.profile.listedPlayer.name,
        "Thrall"
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    -- Removing the very last listed player must not crash (listedPlayers[0]
    -- used to be indexed here, erroring "attempt to index a nil value").
    PersonalPlayerNotes.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Thrall",
            realm = "Frostmourne",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = true,
        },
    }
    PersonalPlayerNotes.db.profile.listedPlayer.id = 1

    local ok = PersonalPlayerNotes:RemoveListedPlayer()
    check("RemoveListedPlayer does not error when removing the last player", ok, true)
    check("RemoveListedPlayer allows listedPlayers to become empty", #PersonalPlayerNotes:GetListedPlayers(), 0)
    check(
        "RemoveListedPlayer resets the mirror's id to 0 when the list is empty",
        PersonalPlayerNotes.db.profile.listedPlayer.id,
        0
    )
    check(
        "RemoveListedPlayer resets the mirror's name to blank when the list is empty",
        PersonalPlayerNotes.db.profile.listedPlayer.name,
        ""
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Thrall",
            realm = "Frostmourne",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = false,
        },
    }
    PersonalPlayerNotes.db.profile.listedPlayer.id = 1

    PersonalPlayerNotes:SetListedPlayerSelectedReason({ "reason" }, 2)
    check(
        "SetListedPlayerSelectedReason writes reason on the stored player",
        PersonalPlayerNotes:GetListedPlayers()[1].reason,
        2
    )
    check(
        "GetListedPlayerSelectedReason reads back the selected-player mirror",
        PersonalPlayerNotes:GetListedPlayerSelectedReason({ "reason" }),
        2
    )

    PersonalPlayerNotes:SetListedPlayerSelectedDescription({ "description" }, "Ninja looted raid gear")
    check(
        "SetListedPlayerSelectedDescription writes description on the stored player",
        PersonalPlayerNotes:GetListedPlayers()[1].description,
        "Ninja looted raid gear"
    )
    check(
        "GetListedPlayerSelectedDescription reads back the selected-player mirror",
        PersonalPlayerNotes:GetListedPlayerSelectedDescription({ "description" }),
        "Ninja looted raid gear"
    )

    PersonalPlayerNotes:SetListedPlayerColor({ "color" }, 0.1, 0.2, 0.3)
    local r, g, b = PersonalPlayerNotes:GetListedPlayerColor({ "color" })
    check("SetListedPlayerColor/GetListedPlayerColor round-trip (r)", r, 0.1)
    check("SetListedPlayerColor/GetListedPlayerColor round-trip (g)", g, 0.2)
    check("SetListedPlayerColor/GetListedPlayerColor round-trip (b)", b, 0.3)

    PersonalPlayerNotes:SetListedPlayerAlert({ "alert" }, true)
    check(
        "SetListedPlayerAlert writes the stored player's alert flag",
        PersonalPlayerNotes:GetListedPlayers()[1].alert,
        true
    )
    check(
        "GetListedPlayerAlert reads back the selected-player mirror",
        PersonalPlayerNotes:GetListedPlayerAlert({ "alert" }),
        true
    )

    check(
        "GetListedPlayerSound defaults to __inherit__ when unset",
        PersonalPlayerNotes:GetListedPlayerSound({ "sound" }),
        "__inherit__"
    )
    PersonalPlayerNotes:SetListedPlayerSound({ "sound" }, "alarmdouble.ogg")
    check(
        "SetListedPlayerSound writes the stored player's sound",
        PersonalPlayerNotes:GetListedPlayers()[1].sound,
        "alarmdouble.ogg"
    )
    check(
        "GetListedPlayerSound reads back the selected-player mirror",
        PersonalPlayerNotes:GetListedPlayerSound({ "sound" }),
        "alarmdouble.ogg"
    )
    PersonalPlayerNotes:SetListedPlayerSound({ "sound" }, "__inherit__")
    check("SetListedPlayerSound(__inherit__) stores nil", PersonalPlayerNotes:GetListedPlayers()[1].sound, nil)
end

do
    PersonalPlayerNotes.db = freshDb()
    local options = PersonalPlayerNotes.options.ListedPlayers.args.visualAlerts
    local get, set = PersonalPlayerNotes[options.get], PersonalPlayerNotes[options.set]
    local player = PersonalPlayerNotes:GetListedPlayers()[1]
    for _, field in ipairs({ "centerScreen", "screenFlash" }) do
        local path = { "visualAlerts", field }
        check(field .. " exposes all three override choices", #options.args[field].values, 3)
        check(field .. " follows the global setting by default", get(PersonalPlayerNotes, path), 1)
        set(PersonalPlayerNotes, path, 2)
        check(field .. " On stores a true override", player[field], true)
        set(PersonalPlayerNotes, path, 3)
        check(field .. " Off round-trips as an explicit override", get(PersonalPlayerNotes, path), 3)
        set(PersonalPlayerNotes, path, 1)
        check(field .. " inheritance removes the override", player[field], nil)
    end
    set(PersonalPlayerNotes, { "centerScreen" }, 2)
    set(PersonalPlayerNotes, { "screenFlash" }, 3)
    check("Saving per-player flash does not change the message override", player.centerScreen, true)
    check(
        "Saving per-player flash does not change the global flash setting",
        PersonalPlayerNotes.db.profile.alert.screenFlash,
        false
    )
end

do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Thrall",
            realm = "Frostmourne",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = true,
        },
        {
            id = 2,
            name = "Jaina",
            realm = "Theramore",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = false,
        },
    }
    PersonalPlayerNotes.db.profile.listedPlayer.id = 1

    PersonalPlayerNotes:SetListedPlayerSelected({ "id" }, 2)
    check(
        "SetListedPlayerSelected switches to the requested player's id",
        PersonalPlayerNotes.db.profile.listedPlayer.id,
        2
    )
    check(
        "SetListedPlayerSelected syncs the selected player's name",
        PersonalPlayerNotes.db.profile.listedPlayer.name,
        "Jaina"
    )
    check(
        "GetListedPlayerSelected reads back the requested field",
        PersonalPlayerNotes:GetListedPlayerSelected({ "name" }),
        "Jaina"
    )
end

--#endregion

do
    local originalGetBuildInfo = _G.GetBuildInfo
    _G.GetBuildInfo = function()
        return "1.16.1", "build", "date", 16001
    end

    local foreverAddon = bootstrap.loadAddon()
    check("WoW Forever is detected from interface version 16001", foreverAddon.IsWoWForever, true)
    check(
        "WoW Forever player name field is labeled First Name",
        foreverAddon.options.ListedPlayers.args.name.name,
        "PPN_LISTED_PLAYER_FIRST_NAME"
    )
    check(
        "WoW Forever realm field is labeled Last Name",
        foreverAddon.options.ListedPlayers.args.realm.name,
        "PPN_LISTED_PLAYER_LAST_NAME"
    )

    _G.GetBuildInfo = function()
        return "12.0.1", "build", "date", 120105
    end
    local otherAddon = bootstrap.loadAddon()
    check("non-Forever interface versions are not detected as WoW Forever", otherAddon.IsWoWForever, false)
    check(
        "other client player name field keeps its existing label",
        otherAddon.options.ListedPlayers.args.name.name,
        "PPN_LISTED_PLAYER_NAME"
    )
    check(
        "other client realm field keeps its existing label",
        otherAddon.options.ListedPlayers.args.realm.name,
        "PPN_LISTED_PLAYER_REALM"
    )

    _G.GetBuildInfo = originalGetBuildInfo
end

if failures > 0 then
    print(string.format("\n%d test(s) failed.", failures))
    os.exit(1)
end

print("\nAll tests passed.")
