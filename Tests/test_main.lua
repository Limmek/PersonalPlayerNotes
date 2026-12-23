--[[
    Unit tests for PersonalPlayerNotes:GetOldConfigData(), the legacy
    Shitlist -> Personal Player Notes data migration logic in
    PersonalPlayerNotes.lua. This is the one piece of non-trivial pure(ish)
    business logic in that file - the rest (menu/tooltip hooks, AceGUI
    widgets, minimap icon) is too tightly coupled to the real WoW client to
    usefully unit test, see docs/ARCHITECTURE.md.

    Run with: lua5.1 Tests/test_main.lua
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

local function freshDb()
    return { profile = bootstrap.freshProfile(PersonalPlayerNotes), profiles = {} }
end

local function resetGlobals()
    _G.ShitlistDB = nil
    _G.StaticPopupDialogs = {}
    _G.StaticPopup_Show = function() end
end

-- No Shitlist data installed at all: must not error, must not touch the db.
do
    PersonalPlayerNotes.db = freshDb()
    resetGlobals()
    local reasonsBefore = #PersonalPlayerNotes:GetReasons()
    local playersBefore = #PersonalPlayerNotes:GetListedPlayers()

    PersonalPlayerNotes:GetOldConfigData()

    check("GetOldConfigData is a no-op without a ShitlistDB global", #PersonalPlayerNotes:GetReasons(), reasonsBefore)
    check(
        "GetOldConfigData leaves listedPlayers untouched without ShitlistDB",
        #PersonalPlayerNotes:GetListedPlayers(),
        playersBefore
    )
end

-- ShitlistDB exists but has neither pre-2.0 Reasons/ListedPlayers nor
-- profiles to migrate: must still be a no-op.
do
    PersonalPlayerNotes.db = freshDb()
    resetGlobals()
    _G.ShitlistDB = {}
    local reasonsBefore = #PersonalPlayerNotes:GetReasons()

    PersonalPlayerNotes:GetOldConfigData()

    check("GetOldConfigData is a no-op for an empty ShitlistDB", #PersonalPlayerNotes:GetReasons(), reasonsBefore)
end

-- Pre-2.0 legacy data: a new reason and a new listed player should both be
-- migrated in, and the legacy tables cleared afterwards.
do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasons({ { id = 1, reason = "AFK", color = { r = 1, g = 1, b = 1 }, alert = false } })
    PersonalPlayerNotes.db.profile.listedPlayers = {}
    resetGlobals()
    _G.ShitlistDB = {
        Reasons = { "unused, only presence is checked" },
        ListedPlayers = {
            ["Thrall-Frostmourne"] = { "Ninja looter", "Stole the raid loot" },
        },
    }

    PersonalPlayerNotes:GetOldConfigData()

    check("GetOldConfigData migrates a new legacy reason", #PersonalPlayerNotes:GetReasons(), 2)
    check("GetOldConfigData migrates a new legacy listed player", #PersonalPlayerNotes:GetListedPlayers(), 1)

    local migrated = PersonalPlayerNotes:GetListedPlayer("Thrall", "Frostmourne")
    check("GetOldConfigData migrates the legacy player's name/realm", migrated ~= nil, true)
    check("GetOldConfigData migrates the legacy player's description", migrated.description, "Stole the raid loot")
    check(
        "GetOldConfigData assigns the newly created reason's id",
        migrated.reason,
        PersonalPlayerNotes:GetReasons()[2].id
    )
    check(
        "GetOldConfigData's migrated reason keeps the legacy reason text",
        PersonalPlayerNotes:GetReasons()[2].reason,
        "Ninja looter"
    )
    check("GetOldConfigData clears the legacy ListedPlayers table", ShitlistDB.ListedPlayers, nil)
    check("GetOldConfigData clears the legacy Reasons table", ShitlistDB.Reasons, nil)
end

-- Pre-2.0 legacy data that reuses an existing reason's text: no duplicate
-- reason should be created, the existing reason id should be reused.
do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasons({ { id = 1, reason = "AFK", color = { r = 1, g = 1, b = 1 }, alert = false } })
    PersonalPlayerNotes.db.profile.listedPlayers = {}
    resetGlobals()
    _G.ShitlistDB = {
        Reasons = { "unused" },
        ListedPlayers = {
            ["Jaina-Theramore"] = { "AFK", "" },
        },
    }

    PersonalPlayerNotes:GetOldConfigData()

    check("GetOldConfigData does not duplicate an existing reason", #PersonalPlayerNotes:GetReasons(), 1)
    local migrated = PersonalPlayerNotes:GetListedPlayer("Jaina", "Theramore")
    check("GetOldConfigData reuses the existing reason's id", migrated.reason, 1)
end

-- Pre-2.0 legacy data for a player that's already listed: should be skipped
-- (not duplicated).
do
    PersonalPlayerNotes.db = freshDb()
    PersonalPlayerNotes:SetReasons({ { id = 1, reason = "AFK", color = { r = 1, g = 1, b = 1 }, alert = false } })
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
    resetGlobals()
    _G.ShitlistDB = {
        Reasons = { "unused" },
        ListedPlayers = {
            ["Thrall-Frostmourne"] = { "AFK", "Already listed" },
        },
    }

    PersonalPlayerNotes:GetOldConfigData()

    check("GetOldConfigData skips a legacy player that's already listed", #PersonalPlayerNotes:GetListedPlayers(), 1)
end

-- ShitlistDB.profiles present: should prompt a migration popup, without
-- actually running its OnAccept side effects (disabling Shitlist, reloading
-- the UI, etc. - those aren't invoked unless a real user confirms the popup).
do
    PersonalPlayerNotes.db = freshDb()
    resetGlobals()
    local shownKey
    _G.StaticPopup_Show = function(key)
        shownKey = key
    end
    _G.ShitlistDB = {
        profiles = { Default = { reasons = {}, listedPlayers = {} } },
    }

    PersonalPlayerNotes:GetOldConfigData()

    check(
        "GetOldConfigData registers a MIGRATE_PROFILES popup when ShitlistDB.profiles exists",
        type(StaticPopupDialogs["MIGRATE_PROFILES"]),
        "table"
    )
    check("GetOldConfigData shows the MIGRATE_PROFILES popup", shownKey, "MIGRATE_PROFILES")
end

--[[
    GameTooltip, MiniMapIcon, DropDownMenuInitialize and UnitPopup_ShowMenu
    are normally excluded from unit testing here as "WoW-API-coupled" (see
    the module docstring above and docs/ARCHITECTURE.md), since they're
    registered as hooks/callbacks into real Blizzard UI objects (tooltips,
    Menu descriptions, dropdown menus, LibDataBroker data objects).

    However, each of these is written with colon-method sugar
    (`function PersonalPlayerNotes:GameTooltip()`, etc.), which the WoW
    client always invokes with the *real UI object* as `self`/the callback
    args - not with the addon table. That's what makes the pure decision
    logic inside them (which button/line to show, which options panel to
    open, whether to create/edit a listed player, whether to fire an alert)
    directly callable here with small fake doubles standing in for the real
    tooltip/rootDescription/dropdown-button objects, instead of a real WoW
    client. The one genuine boundary that still can't be usefully faked is
    AceGUIDefaults() (real AceGUI-3.0 widget creation), so it's stubbed out
    exactly like LibStub()-returned libraries are elsewhere in these tests -
    the actual Blizzard rendering behind all four hooks remains untested.
]]

-- GameTooltip
local function newFakeTooltip(name, unit)
    local calls = {}
    return {
        calls = calls,
        GetUnit = function()
            return name, unit
        end,
        AddLine = function(_, text, r, g, b, wrap)
            table.insert(calls, { kind = "AddLine", text = text, r = r, g = g, b = b, wrap = wrap })
        end,
        SetText = function(_, text, r, g, b, alpha, wrap)
            for index = #calls, 1, -1 do
                calls[index] = nil
            end
            table.insert(calls, { kind = "SetText", text = text, r = r, g = g, b = b, wrap = wrap })
        end,
        SetWidth = function(frame, width)
            frame.width = width
        end,
        SetMinimumWidth = function(frame, width, force)
            frame.minimumWidth, frame.forceWidth = width, force
        end,
        SetPadding = function(frame, right, bottom, left, top)
            frame.padding = { right, bottom, left or 0, top or 0 }
        end,
        SetScale = function(frame, scale)
            frame.scale = scale
        end,
        AddDoubleLine = function(_, left, right, r, g, b)
            table.insert(calls, { kind = "AddDoubleLine", left = left, right = right, r = r, g = g, b = b })
        end,
    }
end

local function freshGameTooltipAddon()
    local addon = bootstrap.loadAddon()
    addon.db = {
        profile = {
            lfgNotes = true,
            lfgClassColors = true,
            customFonts = {},
            icon = "Interface\\AddOns\\PersonalPlayerNotes\\Images\\icon.png",
            listedPlayer = {},
            reasons = { { id = 1, reason = "Ninja looter", color = { r = 1, g = 0, b = 0 }, alert = true } },
            listedPlayers = {
                {
                    id = 1,
                    name = "Thrall",
                    realm = "Frostmourne",
                    reason = 1,
                    description = "Stole the raid loot",
                    color = { r = 0, g = 1, b = 0 },
                    alert = true,
                },
            },
            alert = { enabled = true, delay = 10, last = {} },
        },
    }
    addon.ScheduleTimer = function() end
    addon.PlayAlertSoundEffect = function() end
    return addon
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.tooltipReasonFont = "arial"
    addon.db.profile.tooltipReasonSize = 17
    addon.db.profile.tooltipDescriptionSize = 14
    local lines = {}
    local unrelated = {
        GetObjectType = function()
            return "FontString"
        end,
        SetFont = function() end,
    }
    local tooltip = {
        GetName = function()
            return "PPNFontTestTooltip"
        end,
        NumLines = function()
            return #lines
        end,
        GetRegions = function()
            return unrelated
        end,
        AddLine = function(_, text)
            local line = {
                text = text,
                GetFont = function()
                    return "existing.ttf", 12, ""
                end,
                SetFont = function(self, path, size)
                    self.fontPath, self.fontSize = path, size
                end,
            }
            lines[#lines + 1] = line
            _G["PPNFontTestTooltipTextLeft" .. #lines] = line
        end,
    }
    addon:AddPlayerNoteToTooltip(tooltip, addon.db.profile.listedPlayers[1])
    check("Tooltip reason font uses the selected type", lines[2].fontPath, "Fonts\\ARIALN.TTF")
    check("Tooltip reason size applies to the reason line", lines[2].fontSize, 17)
    check("Tooltip description keeps its existing font type", lines[3].fontPath, "existing.ttf")
    check("Tooltip description size applies to the description line", lines[3].fontSize, 14)
    for index = 1, #lines do
        _G["PPNFontTestTooltipTextLeft" .. index] = nil
    end
end

do
    local addon = freshGameTooltipAddon()
    local profile = addon.db.profile
    profile.tooltipReasonFont, profile.tooltipDescriptionSize = "arial", 18
    local family, lines, count, onCleared = {}, {}, 0, nil
    local tooltip = {
        NumLines = function()
            return count
        end,
        GetLeftLine = function(_, index)
            return lines[index]
        end,
        HookScript = function(_, _, callback)
            onCleared = callback
        end,
        AddLine = function()
            count = count + 1
            lines[count] = lines[count]
                or {
                    fontObject = family,
                    path = "existing.ttf",
                    GetFont = function(self)
                        return self.path, 12, ""
                    end,
                    GetFontObject = function(self)
                        return self.fontObject
                    end,
                    SetFont = function(self, path)
                        self.path, self.fontObject = path, nil
                    end,
                    SetFontObject = function(self, fontObject)
                        self.path, self.fontObject = "existing.ttf", fontObject
                    end,
                }
        end,
    }
    for round = 1, 2 do
        count = 0
        addon:AddPlayerNoteToTooltip(tooltip, profile.listedPlayers[1])
        check("Round " .. round .. " overrides the reason font", lines[2].path, "Fonts\\ARIALN.TTF")
        onCleared(tooltip)
        check("Round " .. round .. " restores the reason line's font family", lines[2].fontObject, family)
        check("Round " .. round .. " restores the description line's font family", lines[3].fontObject, family)
    end
end

do
    local addon = freshGameTooltipAddon()
    local profile = addon.db.profile
    profile.customFonts = { "good.ttf", "missing.ttf", "broken.ttf" }
    local fontFolder = "Interface\\AddOns\\PersonalPlayerNotes\\Fonts\\"
    for font, expectedPath in pairs({
        ["good.ttf"] = fontFolder .. "good.ttf",
        ["missing.ttf"] = "existing.ttf",
        ["broken.ttf"] = "existing.ttf",
        ["removed.ttf"] = "existing.ttf",
    }) do
        local lines = {}
        profile.tooltipReasonFont, profile.tooltipReasonSize = font, 17
        addon:AddPlayerNoteToTooltip({
            NumLines = function()
                return #lines
            end,
            GetLeftLine = function(_, index)
                return lines[index]
            end,
            AddLine = function()
                lines[#lines + 1] = {
                    GetFont = function()
                        return "existing.ttf", 12, ""
                    end,
                    SetFont = function(self, path, size)
                        assert(path ~= fontFolder .. "broken.ttf", "invalid font asset")
                        if path == fontFolder .. "missing.ttf" then
                            self.path = nil
                            return false
                        end
                        self.path, self.size = path, size
                        return true
                    end,
                }
            end,
        }, profile.listedPlayers[1])
        check(font .. " renders with a usable font", lines[2].path, expectedPath)
        check(font .. " keeps the chosen size", lines[2].size, 17)
    end
end

do
    local addon = freshGameTooltipAddon()
    local profile = addon.db.profile
    profile.lfgPlayerNameFont, profile.lfgPlayerNameSize = "morpheus", 18
    profile.lfgReasonFont, profile.lfgReasonSize = "arial", 17
    profile.lfgDescriptionFont, profile.lfgDescriptionSize = "skurri", 15
    local lines, count, hooks = {}, 0, {}
    local tooltip = {
        GetName = function()
            return nil
        end,
        NumLines = function()
            return count
        end,
        GetLeftLine = function(_, index)
            return lines[index]
        end,
        HookScript = function(_, script, callback)
            hooks[script] = callback
        end,
        AddLine = function(_, text)
            count = count + 1
            if not lines[count] then
                lines[count] = {
                    path = "existing.ttf",
                    size = 12,
                    flags = "OUTLINE",
                    GetFont = function(self)
                        return self.path, self.size, self.flags
                    end,
                    SetFont = function(self, path, size, flags)
                        self.path, self.size, self.flags = path, size, flags
                    end,
                }
            end
            lines[count].text = text
        end,
        SetText = function(self, text)
            self:AddLine(text)
        end,
    }
    local player = profile.listedPlayers[1]
    addon:AddLFGNotesToTooltip(tooltip, { player }, nil, true)
    check("Unnamed LFG tooltip applies player name font", lines[2].path, "Fonts\\MORPHEUS.TTF")
    check("LFG player name size is independent", lines[2].size, 18)
    check("LFG reason uses its selected font", lines[3].path, "Fonts\\ARIALN.TTF")
    check("LFG reason uses its selected size", lines[3].size, 17)
    check("LFG description uses its selected font", lines[4].path, "Fonts\\skurri.ttf")
    check("LFG description uses its selected size", lines[4].size, 15)
    check("LFG font changes preserve existing flags", lines[4].flags, "OUTLINE")
    check("Changed tooltip lines are restored when cleared", type(hooks.OnTooltipCleared), "function")
    if hooks.OnTooltipCleared then
        hooks.OnTooltipCleared(tooltip)
        check("Clearing restores the previous name font", lines[2].path, "existing.ttf")
        check("Clearing restores the previous reason size", lines[3].size, 12)
        check("Clearing restores the previous description flags", lines[4].flags, "OUTLINE")
        count = 0
        profile.lfgPlayerNameFont, profile.lfgPlayerNameSize = "inherit", 0
        profile.lfgReasonFont, profile.lfgReasonSize = "inherit", 0
        profile.lfgDescriptionFont, profile.lfgDescriptionSize = "inherit", 0
        addon:AddLFGNotesToTooltip(tooltip, { player }, nil, true)
        check("Inherited font does not retain a previous override", lines[2].path, "existing.ttf")
        check("Inherited size does not retain a previous override", lines[3].size, 12)

        hooks.OnTooltipCleared(tooltip)
        count = 0
        tooltip:AddLine("Blizzard player name")
        profile.lfgPlayerNameFont, profile.lfgPlayerNameSize = "friz", 20
        profile.lfgReasonFont, profile.lfgReasonSize = "inherit", 19
        profile.lfgDescriptionFont, profile.lfgDescriptionSize = "arial", 0
        addon:AddLFGNotesToTooltip(tooltip, { player }, nil, false)
        check("Attached LFG notes leave the Blizzard name font unchanged", lines[1].path, "existing.ttf")
        check("Attached LFG notes leave the Blizzard name size unchanged", lines[1].size, 12)
        check("Attached LFG notes use the LFG name font", lines[4].path, "Fonts\\FRIZQT__.TTF")
        check("Attached LFG notes use the LFG name size", lines[4].size, 20)
        check("An inherited LFG reason font keeps the original type", lines[5].path, "existing.ttf")
        check("An inherited LFG reason font can still change size", lines[5].size, 19)
        check("An LFG description font can change independently", lines[6].path, "Fonts\\ARIALN.TTF")
        check("An inherited LFG description size remains unchanged", lines[6].size, 12)
        hooks.OnTooltipCleared(tooltip)
        check("Clearing attached LFG notes restores their name font", lines[4].path, "existing.ttf")
        check("Clearing attached LFG notes restores their reason size", lines[5].size, 12)

        count = 0
        tooltip:AddLine("Blizzard player name")
        profile.tooltipReasonFont, profile.tooltipReasonSize = "skurri", 16
        profile.tooltipDescriptionFont, profile.tooltipDescriptionSize = "morpheus", 14
        addon:AddPlayerNoteToTooltip(tooltip, player)
        check("GameTooltip preserves Blizzard's name font", lines[1].path, "existing.ttf")
        check("GameTooltip preserves Blizzard's name size", lines[1].size, 12)
        check("GameTooltip uses its own reason font", lines[3].path, "Fonts\\skurri.ttf")
        check("GameTooltip uses its own reason size", lines[3].size, 16)
        check("GameTooltip uses its own description font", lines[4].path, "Fonts\\MORPHEUS.TTF")
        check("GameTooltip uses its own description size", lines[4].size, 14)
        hooks.OnTooltipCleared(tooltip)
        check("Clearing GameTooltip restores its reason font", lines[3].path, "existing.ttf")
        check("Clearing GameTooltip restores its description size", lines[4].size, 12)

        count = 0
        local other = bootstrap.freshProfile(addon).listedPlayers[1]
        other.name, other.realm, other.description = "Jaina", "Theramore", "Another note"
        addon:AddLFGNotesToTooltip(tooltip, { player, other }, player, true)
        check("Global LFG name font applies to the first player", lines[2].path, "Fonts\\FRIZQT__.TTF")
        check("Global LFG name font applies to the second player", lines[6].path, "Fonts\\FRIZQT__.TTF")
        check("Global LFG reason size applies to the first player", lines[3].size, 19)
        check("Global LFG reason size applies to the second player", lines[7].size, 19)
        check("Global LFG description font applies to the first player", lines[4].path, "Fonts\\ARIALN.TTF")
        check("Global LFG description font applies to the second player", lines[8].path, "Fonts\\ARIALN.TTF")
        hooks.OnTooltipCleared(tooltip)
    end
end

do
    local addon = freshGameTooltipAddon()
    _G.GetRealmName = function()
        return "Frostmourne"
    end
    check(
        "LFG matches a full cross-realm player name",
        addon:FindLFGListedPlayer("Thrall-Frostmourne"),
        addon.db.profile.listedPlayers[1]
    )
    check(
        "LFG resolves an unqualified local player name",
        addon:FindLFGListedPlayer("Thrall"),
        addon.db.profile.listedPlayers[1]
    )
    check("LFG does not match the same name on another realm", addon:FindLFGListedPlayer("Thrall-Theramore"), nil)
    addon.db.profile.listedPlayers[1].realm = "Argent Dawn"
    check(
        "LFG matches compact realm names against saved spaced realm names",
        addon:FindLFGListedPlayer("Thrall-ArgentDawn"),
        addon.db.profile.listedPlayers[1]
    )

    addon.db.profile.listedPlayers[1].realm = "Azjol-Nerub"
    check(
        "LFG matches normalized names against saved hyphenated realm names",
        addon:FindLFGListedPlayer("Thrall-AzjolNerub"),
        addon.db.profile.listedPlayers[1]
    )
    check(
        "LFG fallback preserves the complete hyphenated realm",
        addon:FindLFGListedPlayer("Thrall-Azjol-Nerub"),
        addon.db.profile.listedPlayers[1]
    )
    addon.db.profile.listedPlayers[1].realm = "AzjolNerub"
    check(
        "LFG also matches display-form realms against normalized saved realms",
        addon:FindLFGListedPlayer("Thrall-Azjol-Nerub"),
        addon.db.profile.listedPlayers[1]
    )
    addon.db.profile.listedPlayers[1].realm = "Example.Realm"
    check(
        "LFG removes periods as well as spaces and hyphens when comparing realms",
        addon:FindLFGListedPlayer("Thrall-ExampleRealm"),
        addon.db.profile.listedPlayers[1]
    )
    check("LFG matching does not rewrite saved realm names", addon.db.profile.listedPlayers[1].realm, "Example.Realm")
    addon.db.profile.listedPlayers[1].realm = "Ahn'Qiraj"
    check("LFG realm normalization preserves meaningful apostrophes", addon:FindLFGListedPlayer("Thrall-AhnQiraj"), nil)

    addon.IsWoWForever = true
    addon.db.profile.listedPlayers[1].realm = "Smith"
    _G.NameUtil = {
        SplitPlayerNameIntoParts = function(fullName)
            return fullName:match("^(%S+) (.+)$")
        end,
    }
    check(
        "LFG uses the client's surname parser on Forever",
        addon:FindLFGListedPlayer("Thrall Smith"),
        addon.db.profile.listedPlayers[1]
    )
    check(
        "LFG ignores a realm suffix after a Forever surname",
        addon:FindLFGListedPlayer("Thrall Smith-Silvermoon"),
        addon.db.profile.listedPlayers[1]
    )
    check("LFG never guesses a Forever surname", addon:FindLFGListedPlayer("Thrall"), nil)
    check("LFG does not match a different Forever surname", addon:FindLFGListedPlayer("Thrall Jones"), nil)

    _G.issecretvalue = function(value)
        return value == "Restricted Smith"
    end
    check("LFG skips secret full names before parsing", addon:FindLFGListedPlayer("Restricted Smith"), nil)
    check("LFG skips missing names", addon:FindLFGListedPlayer(nil), nil)
    check("LFG skips empty names", addon:FindLFGListedPlayer(""), nil)
    _G.issecretvalue = nil
    _G.NameUtil = nil
    _G.GetRealmName = nil
end

do
    local addon = freshGameTooltipAddon()
    local leader = addon.db.profile.listedPlayers[1]
    local member = bootstrap.freshProfile(addon).listedPlayers[1]
    member.name, member.realm = "Jaina", "Theramore"
    member.description = "Helpful healer"
    member.id = 2
    addon.db.profile.listedPlayers[2] = member
    local info = { leaderName = "Thrall-Frostmourne", numMembers = 4 }
    local memberCalls = 0
    local lfgAPI = {
        GetSearchResultInfo = function()
            return info
        end,
        GetSearchResultLeaderInfo = function()
            return { name = "Thrall-Frostmourne" }
        end,
        GetSearchResultPlayerInfo = function(_, memberIndex)
            memberCalls = memberCalls + 1
            return ({ { name = "Thrall-Frostmourne" }, { name = "Jaina-Theramore" }, {}, { name = "Unknown-Realm" } })[memberIndex]
        end,
    }
    _G.C_LFGList = lfgAPI
    local players = addon:GetLFGListedPlayers(42)
    check("LFG collects listed players only and deduplicates the leader", #players, 2)
    check("LFG keeps the leader first", players[1], leader)
    check("LFG includes another identified listed member", players[2], member)
    info.leaderName = nil
    local getPlayerInfo = lfgAPI.GetSearchResultPlayerInfo
    lfgAPI.GetSearchResultPlayerInfo = nil
    check("LFG reads the leader from the dedicated player-info API", addon:GetLFGListedPlayers(42)[1], leader)
    lfgAPI.GetSearchResultPlayerInfo = getPlayerInfo

    info.numMembers = 11
    memberCalls = 0
    lfgAPI.GetSearchResultPlayerInfo = function(_, memberIndex)
        memberCalls = memberCalls + 1
        if memberIndex == 11 then
            return { name = "Jaina-Theramore" }
        end
        return { name = "Thrall-Frostmourne" }
    end
    local raidPlayers = addon:GetLFGListedPlayers(42)
    check("LFG checks every reported raid member instead of stopping at ten", memberCalls, 11)
    check("LFG finds a noted raid member after the tenth position", raidPlayers[2], member)
    lfgAPI.GetSearchResultPlayerInfo = getPlayerInfo
    info.numMembers = 4
    _G.issecretvalue = function(value)
        return value == info or value == 99
    end
    check("LFG skips restricted search result tables", #addon:GetLFGListedPlayers(42), 0)
    check("LFG skips restricted result identifiers", #addon:GetLFGListedPlayers(99), 0)
    _G.issecretvalue = nil
    info = nil
    check("LFG skips results removed while hovering", #addon:GetLFGListedPlayers(42), 0)
    _G.C_LFGList = nil
end

do
    local addon = freshGameTooltipAddon()
    local player = addon.db.profile.listedPlayers[1]
    local other = bootstrap.freshProfile(addon).listedPlayers[1]
    other.id, other.name, other.realm = 2, "Jaina", "Theramore"
    other.description = "Helpful healer"
    addon.db.profile.listedPlayers[2] = other
    local previousColors, previousSecretValue = _G.RAID_CLASS_COLORS, _G.issecretvalue
    local secretClass = "RESTRICTED_CLASS"
    _G.RAID_CLASS_COLORS = setmetatable({
        WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
        MAGE = { r = 0.25, g = 0.78, b = 0.92 },
    }, {
        __index = function(_, key)
            assert(key ~= secretClass, "A secret class must never index the class-color table")
        end,
    })
    local leaderClass, memberClass = "WARRIOR", "MAGE"
    local hideMemberClass = false
    _G.C_LFGList = {
        GetSearchResultInfo = function()
            return { leaderName = "Thrall-Frostmourne", numMembers = 2 }
        end,
        GetSearchResultLeaderInfo = function()
            return { name = "Thrall-Frostmourne", classFilename = leaderClass }
        end,
        GetSearchResultPlayerInfo = function(_, memberIndex)
            if memberIndex == 1 then
                return { name = "Thrall-Frostmourne" }
            end
            return { name = "Jaina-Theramore", classFilename = not hideMemberClass and memberClass or nil }
        end,
    }
    local players, leader, classes = addon:GetLFGListedPlayers(42)
    check("LFG exposes transient class data separately from saved players", type(classes), "table")
    if classes then
        check("LFG collects the leader's class from leader info", classes[player], "WARRIOR")
        check("LFG collects another member's class from member info", classes[other], "MAGE")
    end
    local tooltip = newFakeTooltip()
    local function Render(classData)
        addon:AddLFGNotesToTooltip(tooltip, players, leader, true, classData)
    end
    local knownClasses = { [player] = "WARRIOR", [other] = "MAGE" }
    Render(knownClasses)
    check("Class colors apply to the first player's name", tooltip.calls[2].g, 0.61)
    check("Class colors apply to the other player's name", tooltip.calls[6].b, 0.92)
    check("Class colors leave the gold panel title unchanged", tooltip.calls[1].g, 0.82)
    check("Class colors leave the reason color unchanged", tooltip.calls[3].g, 0)
    check("Class colors leave the description color unchanged", tooltip.calls[4].g, 1)
    local search = newFakeTooltip()
    search.Show = function() end
    addon:AddLFGSearchTooltipNotes(search, 42)
    check("The listing callback forwards class colors to the leader name", search.calls[3].g, 0.61)
    check("The listing callback forwards class colors to another member name", search.calls[7].b, 0.92)

    local previousUIParent = _G.UIParent
    _G.UIParent = {
        GetEffectiveScale = function()
            return 1
        end,
    }
    local panel = newFakeTooltip()
    panel.Hide = function() end
    panel.Show = function() end
    panel.ClearLines = function() end
    panel.SetOwner = function() end
    panel.ClearAllPoints = function() end
    panel.SetPoint = function() end
    addon.lfgNotesTooltip = panel
    addon.IsHooked = function()
        return true
    end
    addon:ShowLFGBrowseNotes({
        GetWidth = function()
            return 240
        end,
        GetEffectiveScale = function()
            return 1
        end,
    }, 42)
    check("The standalone browser panel uses the leader's class color", panel.calls[2].g, 0.61)
    check("The standalone browser panel uses another member's class color", panel.calls[6].b, 0.92)
    addon.lfgNotesTooltip = nil
    _G.UIParent = previousUIParent

    addon.db.profile.lfgClassColors = false
    Render(knownClasses)
    check("Disabling class colors restores white names", tooltip.calls[2].g, 1)
    check("Disabling class colors keeps all noted players visible", #tooltip.calls, 8)
    addon.db.profile.lfgClassColors = true
    Render({ [player] = "UNKNOWN_CLASS" })
    check("Unknown classes use white names", tooltip.calls[2].g, 1)
    check("Missing classes use white names", tooltip.calls[6].b, 1)
    _G.issecretvalue = function(value)
        return value == secretClass
    end
    Render({ [player] = secretClass })
    check("Secret classes are not used for name-color lookups", tooltip.calls[2].g, 1)
    leaderClass = secretClass
    hideMemberClass = true
    local _, _, hiddenClasses = addon:GetLFGListedPlayers(42)
    if hiddenClasses then
        check("Secret leader classes are excluded from transient data", hiddenClasses[player], nil)
        check("Unavailable member classes are excluded from transient data", hiddenClasses[other], nil)
    end
    _G.RAID_CLASS_COLORS = nil
    Render(knownClasses)
    check("A missing class-color table safely falls back to white", tooltip.calls[2].g, 1)
    check("LFG class colors do not add fields to saved player records", player.classFilename, nil)
    _G.RAID_CLASS_COLORS, _G.issecretvalue = previousColors, previousSecretValue
    _G.C_LFGList = nil
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.reasons = {
        { id = 1, reason = "None", color = { r = 1, g = 1, b = 1 } },
        { id = 2, reason = "Avoid", color = { r = 1, g = 0, b = 0 } },
    }
    addon.db.profile.listedPlayers = {}
    local positions = { 2, 11, 15, 20 }
    local names = { "Thrall", "Jaina", "Voljin", "Anduin" }
    local members = {}
    for index, position in ipairs(positions) do
        local player = bootstrap.freshProfile(addon).listedPlayers[1]
        player.id, player.name, player.realm = index, names[index], "Frostmourne"
        player.reason = (index == 1 or index == 3) and 2 or 1
        player.description = index == 1 and "" or "Saved note"
        addon.db.profile.listedPlayers[index] = player
        members[position] = player.name .. "-Frostmourne"
    end
    local empty = bootstrap.freshProfile(addon).listedPlayers[1]
    empty.id, empty.name, empty.realm = 5, "Empty", "Frostmourne"
    empty.reason, empty.description = 1, ""
    addon.db.profile.listedPlayers[5] = empty
    members[3] = "Empty-Frostmourne"
    local checked = 0
    _G.C_LFGList = {
        GetSearchResultInfo = function()
            return { leaderName = "UnlistedLeader-Frostmourne", numMembers = 20 }
        end,
        GetSearchResultPlayerInfo = function(_, memberIndex)
            checked = checked + 1
            return { name = members[memberIndex] or ("Unlisted" .. memberIndex .. "-Frostmourne") }
        end,
    }
    local players = addon:GetLFGListedPlayers(42)
    check("A twenty-player group checks all twenty reported identities", checked, 20)
    check("A twenty-player group displays only the four players with actual notes", #players, 4)
    for index, name in ipairs(names) do
        check(
            "The noted group subset contains " .. name .. " in roster order",
            players[index],
            addon.db.profile.listedPlayers[index]
        )
    end
    local render = addon.AddLFGNotesToTooltip
    check("LFG has a shared clean note renderer", type(render), "function")
    if render then
        local tooltip = newFakeTooltip()
        render(addon, tooltip, players, nil, true)
        check("The group panel has one brand title at the top", tooltip.calls[1].text, "PPN")
        local titleCount, nameCount = 0, 0
        for _, line in ipairs(tooltip.calls) do
            if line.text == "PPN" then
                titleCount = titleCount + 1
            end
            for _, name in ipairs(names) do
                if line.text == name .. "-Frostmourne" then
                    nameCount = nameCount + 1
                end
            end
            check("The group panel never displays the empty default reason", line.text == "None", false)
        end
        check("The group panel repeats the brand title only once", titleCount, 1)
        check("The group panel identifies exactly the four noted players", nameCount, 4)
        check("Reason-only and description-only group notes have no empty text rows", #tooltip.calls, 13)
        local leader = players[3]
        render(addon, tooltip, { leader }, leader, true)
        check("A lone noted leader uses title, reason and description rows", #tooltip.calls, 3)
        check("The standalone title uses gold red", tooltip.calls[1].r, 1)
        check("The standalone title uses gold green", tooltip.calls[1].g, 0.82)
        check("The standalone title uses gold blue", tooltip.calls[1].b, 0)
        check("The reason is on its own row", tooltip.calls[2].text, "Avoid")
        check("The description is on its own row", tooltip.calls[3].text, "Saved note")
        check("Long reason rows wrap instead of stretching the panel", tooltip.calls[2].wrap, true)
        check("Long description rows wrap instead of stretching the panel", tooltip.calls[3].wrap, true)
        addon.db.profile.reasons[2].icon = "123"
        leader.icon = "456"
        leader.color = { r = 0.1, g = 0.8, b = 0.4 }
        render(addon, tooltip, { leader }, leader, true)
        check("The clean LFG reason row preserves its icon", tooltip.calls[2].text, "|T123:0|t Avoid")
        check("The clean LFG reason row preserves its color", tooltip.calls[2].g, 0)
        check("The clean LFG description row preserves its icon", tooltip.calls[3].text, "|T456:0|t Saved note")
        check("The clean LFG description row preserves its color", tooltip.calls[3].g, 0.8)
        render(addon, tooltip, { players[2] }, nil, true)
        check(
            "A lone non-leader note still identifies the matching group member",
            tooltip.calls[2].text,
            "Jaina-Frostmourne"
        )
        local untouched = newFakeTooltip()
        untouched:AddLine("Existing game tooltip")
        check("An empty listed record adds no notes panel", render(addon, untouched, { empty }, nil, true), false)
        check("Empty notes leave existing tooltips untouched", #untouched.calls, 1)
        addon.db.profile.reasons[1].reason = "PPN_DEFAULT_REASON"
        check(
            "A localized default reason alone is not an actual player note",
            render(addon, untouched, { empty }, nil, true),
            false
        )
    end
    _G.C_LFGList = nil
end

do
    local addon = freshGameTooltipAddon()
    local hooks, scriptHooks = {}, {}
    local hookCount, createCount, shownCount = 0, 0, 0
    local searchQueries, applicantQueries = 0, 0
    local result = { leaderName = "Thrall-Frostmourne", numMembers = 1 }
    addon.ScheduleTimer = function()
        error("LFG must not start world-hover alert cooldowns")
    end
    addon.PlayAlertSoundEffect = function()
        error("LFG must not trigger world-hover sounds")
    end
    addon.IsHooked = function(_, owner, script)
        if script then
            return scriptHooks[owner] ~= nil
        end
        return hooks[owner] ~= nil
    end
    addon.SecureHook = function(_, name, callback)
        hookCount = hookCount + 1
        hooks[name] = callback
    end
    addon.SecureHookScript = function(_, owner, script, callback)
        check("Forever hooks the browser tooltip's hide script", script, "OnHide")
        scriptHooks[owner] = callback
    end
    _G.C_LFGList = {
        GetSearchResultInfo = function()
            searchQueries = searchQueries + 1
            return result
        end,
        GetApplicantMemberInfo = function(applicantID, memberIndex)
            applicantQueries = applicantQueries + 1
            check("LFG applicant lookup uses the parent applicant ID", applicantID, 42)
            check("LFG applicant lookup uses the hovered member index", memberIndex, 2)
            return "Thrall-Frostmourne"
        end,
    }
    addon:RegisterLFGTooltipHooks()
    check("LFG waits while Blizzard tooltip functions are not loaded", hookCount, 0)
    _G.LFGListApplicantMember_OnEnter = function() end
    _G.LFGListUtil_SetSearchEntryTooltip = function() end
    _G.LFGBrowseSearchEntryTooltip_UpdateAndShow = function() end
    addon:RegisterLFGTooltipHooks()
    addon:RegisterLFGTooltipHooks()
    check("LFG installs each available post-hook exactly once after loading", hookCount, 3)

    local tooltip = newFakeTooltip()
    tooltip.Show = function()
        shownCount = shownCount + 1
    end
    hooks.LFGListUtil_SetSearchEntryTooltip(tooltip, 42)
    check("LFG search hover adds identity, reason and note lines", #tooltip.calls, 4)
    check("LFG search notes use the gold brand heading", tooltip.calls[2].text, "PPN")
    check("LFG search notes preserve the reason color", tooltip.calls[3].r, 1)
    check("LFG search notes wrap long player descriptions", tooltip.calls[4].wrap, true)
    check("LFG search hover refreshes the tooltip after adding notes", shownCount, 1)

    local member = {
        memberIdx = 2,
        GetParent = function()
            return { applicantID = 42 }
        end,
    }
    for index = #tooltip.calls, 1, -1 do
        tooltip.calls[index] = nil
    end
    tooltip.IsOwned = function(_, owner)
        return owner == member
    end
    _G.GameTooltip = tooltip
    hooks.LFGListApplicantMember_OnEnter(member)
    check("LFG applicant hover adds the saved note", tooltip.calls[4].text, "Stole the raid loot")
    for index = #tooltip.calls, 1, -1 do
        tooltip.calls[index] = nil
    end
    tooltip.IsOwned = function()
        return false
    end
    hooks.LFGListApplicantMember_OnEnter(member)
    check("LFG leaves an unrelated or stale applicant tooltip untouched", #tooltip.calls, 0)

    local panel = newFakeTooltip()
    panel.SetClampedToScreen = function(_, clamped)
        check("Forever keeps the notes panel inside the screen", clamped, true)
    end
    panel.SetOwner = function(panelSelf, owner)
        panelSelf.owner = owner
    end
    panel.ClearLines = function(panelSelf)
        for index = #panelSelf.calls, 1, -1 do
            panelSelf.calls[index] = nil
        end
    end
    panel.ClearAllPoints = function() end
    panel.SetPoint = function(panelSelf, point, owner, relativePoint)
        panelSelf.anchor = { point, owner, relativePoint }
    end
    panel.Show = function(panelSelf)
        panelSelf.shown = true
    end
    panel.Hide = function(panelSelf)
        panelSelf.shown = false
    end
    local previousCreateFrame, previousUIParent = _G.CreateFrame, _G.UIParent
    _G.UIParent = {
        GetEffectiveScale = function()
            return 1
        end,
    }
    _G.CreateFrame = function(frameType, name, parent, template)
        createCount = createCount + 1
        check(
            "Forever creates a separate tooltip rather than replacing AOTC's panel",
            name,
            "PersonalPlayerNotesLFGTooltip"
        )
        check("Forever uses the standard tooltip frame type", frameType, "GameTooltip")
        check("Forever parents the notes panel to UIParent", parent, UIParent)
        check("Forever uses Blizzard's existing tooltip template", template, "GameTooltipTemplate")
        return panel
    end
    local owner = {
        GetWidth = function()
            return 240
        end,
        GetEffectiveScale = function()
            return 0.8
        end,
    }
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    check("Forever shows a notes panel for a listed player", panel.shown, true)
    check("Forever owns its notes panel from the browser tooltip", panel.owner, owner)
    check("Forever places notes below Blizzard's tooltip, away from AOTC on the right", panel.anchor[3], "BOTTOMRIGHT")
    check("The notes panel matches the original tooltip width", panel.width, 240)
    check("The notes panel forces its text layout to the original width", panel.minimumWidth, 240)
    check("The notes panel uses fixed rather than content-expanded width", panel.forceWidth, true)
    check("The notes panel follows the original tooltip's scale", panel.scale, 0.8)
    local padding = panel.padding or {}
    for side = 1, 4 do
        check("The notes panel uses the same standard padding on side " .. side, padding[side], 0)
    end
    check("The standalone notes panel starts with its brand title", panel.calls[1].text, "PPN")
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    check("Forever reuses its existing notes panel", createCount, 1)
    check("Forever rebuilds rather than duplicating note lines", #panel.calls, 3)
    scriptHooks[owner]()
    check("Forever hides the notes panel when the browser tooltip hides", panel.shown, false)
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    result = { leaderName = "Unknown-Realm", numMembers = 1 }
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 43)
    check("Forever removes stale notes when the next row is not listed", panel.shown, false)
    result = { leaderName = "Thrall-Frostmourne", numMembers = 1 }
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    addon:SetLFGNotes(nil, false)
    check("Disabling LFG notes immediately hides the open Forever panel", panel.shown, false)
    local previousSearchQueries, previousApplicantQueries = searchQueries, applicantQueries
    local previousLines = #tooltip.calls
    tooltip.IsOwned = function()
        return true
    end
    hooks.LFGListUtil_SetSearchEntryTooltip(tooltip, 42)
    hooks.LFGListApplicantMember_OnEnter(member)
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    check("Disabled LFG notes do not add Retail listing or applicant lines", #tooltip.calls, previousLines)
    check("Disabled LFG notes do not query listings on either client", searchQueries, previousSearchQueries)
    check("Disabled LFG notes do not query applicant names", applicantQueries, previousApplicantQueries)
    check("Disabled LFG notes do not reopen the Forever panel", panel.shown, false)
    addon:SetLFGNotes(nil, true)
    hooks.LFGListUtil_SetSearchEntryTooltip(tooltip, 42)
    hooks.LFGListApplicantMember_OnEnter(member)
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    check("Re-enabling LFG notes restores both Retail tooltips without reloading", #tooltip.calls, previousLines + 8)
    check("Re-enabling LFG notes restores the Forever panel without reloading", panel.shown, true)
    addon.db.profile.reasons[1].reason = "None"
    addon.db.profile.listedPlayers[1].description = ""
    hooks.LFGBrowseSearchEntryTooltip_UpdateAndShow(owner, 42)
    check("Forever does not show an empty notes panel", panel.shown, false)

    _G.CreateFrame, _G.UIParent = previousCreateFrame, previousUIParent
    _G.GameTooltip = nil
    _G.C_LFGList = nil
    _G.LFGListApplicantMember_OnEnter = nil
    _G.LFGListUtil_SetSearchEntryTooltip = nil
    _G.LFGBrowseSearchEntryTooltip_UpdateAndShow = nil
    addon:RegisterLFGTooltipHooks()
    check("LFG is a no-op on clients without the LFG API", hookCount, 3)
end

do
    local previousBuildInfo, previousNameUtil, previousRealmName = _G.GetBuildInfo, _G.NameUtil, _G.GetRealmName
    local previousProjectID, previousMainlineID = _G.WOW_PROJECT_ID, _G.WOW_PROJECT_MAINLINE
    local previousCreateFrame, previousUIParent, previousTooltip = _G.CreateFrame, _G.UIParent, _G.GameTooltip
    local previousIsSecretValue = _G.issecretvalue
    local clients = {
        { name = "Retail", interface = 120107, premade = true, retail = true },
        { name = "Forever", interface = 16001, forever = true },
        { name = "Classic Era", interface = 11509 },
        { name = "TBC Anniversary", interface = 20506 },
        { name = "Mists Classic", interface = 50504, premade = true },
    }

    for _, client in ipairs(clients) do
        _G.GetBuildInfo = function()
            return "", "", "", client.interface
        end
        _G.WOW_PROJECT_MAINLINE = 1
        _G.WOW_PROJECT_ID = client.retail and 1 or 2
        _G.NameUtil = nil
        _G.issecretvalue = nil
        _G.GetRealmName = function()
            return "Frostmourne"
        end
        if client.forever then
            _G.NameUtil = {
                SplitPlayerNameIntoParts = function(fullName)
                    return fullName:match("^(%S+) (.+)$")
                end,
            }
        end

        local addon = freshGameTooltipAddon()
        local fullName = "Thrall"
        if client.forever then
            fullName = "Thrall Smith"
            addon.db.profile.listedPlayers[1].realm = "Smith"
        end
        local tooltip = newFakeTooltip()
        tooltip.Show = function(frame)
            frame.shown = true
        end
        tooltip.Hide = function(frame)
            frame.shown = false
        end
        tooltip.ClearLines = function(frame)
            for index = #frame.calls, 1, -1 do
                frame.calls[index] = nil
            end
        end
        tooltip.SetClampedToScreen = function() end
        tooltip.SetOwner = function() end
        tooltip.ClearAllPoints = function() end
        tooltip.SetPoint = function() end
        tooltip.IsOwned = function()
            return true
        end
        _G.GameTooltip = tooltip
        _G.UIParent = {
            GetEffectiveScale = function()
                return 1
            end,
        }
        _G.CreateFrame = function()
            return tooltip
        end

        local hooks, scripts = {}, {}
        addon.IsHooked = function(_, owner, script)
            return (script and scripts[owner] or hooks[owner]) ~= nil
        end
        addon.SecureHook = function(_, name, callback)
            hooks[name] = callback
        end
        addon.SecureHookScript = function(_, owner, script, callback)
            scripts[owner] = callback
        end
        local queryCount, memberQueries, numMembers = 0, 0, 2
        local api = {
            GetSearchResultInfo = function()
                queryCount = queryCount + 1
                return { leaderName = client.premade and fullName or nil, numMembers = numMembers }
            end,
            GetSearchResultLeaderInfo = function()
                return { name = fullName }
            end,
            GetSearchResultPlayerInfo = function()
                memberQueries = memberQueries + 1
                return { name = fullName }
            end,
        }
        if client.premade then
            api.GetApplicantMemberInfo = function()
                queryCount = queryCount + 1
                return fullName
            end
        end
        _G.C_LFGList = api
        _G.LFGListApplicantMember_OnEnter = nil
        _G.LFGListUtil_SetSearchEntryTooltip = nil
        _G.LFGBrowseSearchEntryTooltip_UpdateAndShow = nil
        addon:RegisterLFGTooltipHooks()
        check(client.name .. " waits for its group finder to load", next(hooks), nil)
        local functionName = "LFGBrowseSearchEntryTooltip_UpdateAndShow"
        if client.premade then
            functionName = "LFGListUtil_SetSearchEntryTooltip"
            _G.LFGListApplicantMember_OnEnter = function() end
        end
        _G[functionName] = function() end
        addon:RegisterLFGTooltipHooks()
        local owner = {
            GetWidth = function()
                return 240
            end,
            GetEffectiveScale = function()
                return 1
            end,
        }
        local function Hover()
            if client.premade then
                hooks[functionName](tooltip, 42)
            else
                hooks[functionName](owner, 42)
            end
        end
        Hover()
        local expectedLines = client.premade and 4 or 3
        check(client.name .. " renders saved notes through its actual tooltip hook", #tooltip.calls, expectedLines)
        check(client.name .. " renders the shared note heading", tooltip.calls[client.premade and 2 or 1].text, "PPN")
        local member = {
            memberIdx = 1,
            GetParent = function()
                return { applicantID = 42 }
            end,
        }
        if client.premade then
            tooltip:ClearLines()
            hooks.LFGListApplicantMember_OnEnter(member)
            check(client.name .. " also renders individual applicant notes", #tooltip.calls, 4)
        end
        local previousQueries = queryCount
        addon:SetLFGNotes(nil, false)
        tooltip:ClearLines()
        Hover()
        if client.premade then
            hooks.LFGListApplicantMember_OnEnter(member)
        end
        check(client.name .. " respects the disabled notes option", #tooltip.calls, 0)
        check(client.name .. " skips lookups when notes are disabled", queryCount, previousQueries)
        addon:SetLFGNotes(nil, true)
        Hover()
        check(client.name .. " can enable notes without reloading", #tooltip.calls, expectedLines)
        numMembers, memberQueries = 11, 0
        Hover()
        check(client.name .. " checks every reported group member", memberQueries, 11)
    end

    _G.GetBuildInfo, _G.NameUtil, _G.GetRealmName = previousBuildInfo, previousNameUtil, previousRealmName
    _G.WOW_PROJECT_ID, _G.WOW_PROJECT_MAINLINE = previousProjectID, previousMainlineID
    _G.CreateFrame, _G.UIParent, _G.GameTooltip = previousCreateFrame, previousUIParent, previousTooltip
    _G.issecretvalue = previousIsSecretValue
    _G.C_LFGList = nil
    _G.LFGListApplicantMember_OnEnter = nil
    _G.LFGListUtil_SetSearchEntryTooltip = nil
    _G.LFGBrowseSearchEntryTooltip_UpdateAndShow = nil
end

_G.time = function()
    return 1000
end
_G.PlaySoundFile = function() end

do
    local addon = freshGameTooltipAddon()
    local alert = addon.db.profile.alert
    alert.centerScreen = true
    alert.sessionOnly = true
    local shown, showLabel, showFlash
    local soundCount = 0
    addon.PlayAlertSoundEffect = function()
        soundCount = soundCount + 1
    end
    addon.ShowMouseoverAlert = function(_, name, centerScreen, screenFlash)
        shown, showLabel, showFlash = name, centerScreen, screenFlash
    end
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.UnitIsUnit = function(unit, other)
        return unit == "target" and other == "mouseover"
    end

    local tooltip = newFakeTooltip("Thrall", "mouseover")
    addon.GameTooltip(tooltip)
    check("A listed mouseover dispatches the center alert with the player name", shown, "Thrall")
    shown = nil
    addon.GameTooltip(tooltip)
    check("The alert cooldown suppresses the center alert", shown, nil)

    alert.last = {}
    addon.GameTooltip(newFakeTooltip("Thrall", "party1"))
    check("A non-mouseover tooltip does not dispatch the visual alert", shown, nil)
    local soundsBeforeHover = soundCount
    addon.GameTooltip(tooltip)
    check("A sound-only tooltip does not consume the visual alert", shown, "Thrall")
    check("Mouseover does not repeat sound already played by a tooltip", soundCount, soundsBeforeHover)

    alert.last = {}
    addon.GameTooltip(newFakeTooltip("Thrall", "target"))
    check("A different token for the mouseover unit still dispatches the visual alert", shown, "Thrall")

    alert.last, addon.IsWoWForever = {}, true
    addon.GameTooltip(tooltip)
    check("WoW Forever alerts show both components of the player name", shown, "Thrall Frostmourne")
    local secondPlayer = addon:NewListedPlayer("Thrall", "Stormwind", 1, "Another player")
    _G.UnitFullName = function()
        return secondPlayer.name, secondPlayer.realm
    end
    local soundsBeforeSecondPlayer = soundCount
    addon.GameTooltip(tooltip)
    check("Players sharing a first name have independent visual cooldowns", shown, "Thrall Stormwind")
    check("Players sharing a first name have independent sound cooldowns", soundCount, soundsBeforeSecondPlayer + 1)
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    addon.IsWoWForever = false

    local player = addon.db.profile.listedPlayers[1]
    alert.last, alert.centerScreen, shown = {}, false, nil
    addon.GameTooltip(tooltip)
    check("A player with no override follows the global Off setting", shown, nil)

    alert.last, player.centerScreen = {}, true
    addon.GameTooltip(tooltip)
    check("Player On overrides global Off", showLabel, true)

    alert.last, alert.centerScreen, player.centerScreen, shown = {}, true, false, nil
    addon.GameTooltip(tooltip)
    check("Player Off overrides global On", shown, nil)

    alert.last, alert.screenFlash = {}, true
    addon.GameTooltip(tooltip)
    check(
        "Player Off still dispatches the screen flash without a center label",
        shown == "Thrall" and not showLabel and showFlash,
        true
    )

    alert.last, player.centerScreen, player.screenFlash = {}, true, false
    addon.GameTooltip(tooltip)
    check("Player Flash Off overrides global On without hiding the message", showLabel and showFlash == false, true)

    alert.last, alert.screenFlash, player.centerScreen, player.screenFlash = {}, false, false, true
    addon.GameTooltip(tooltip)
    check("Player Flash On overrides global Off without displaying a message", not showLabel and showFlash, true)
    _G.UnitIsUnit = nil
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.alert.centerScreen = true
    local sounds, visuals, close = 0, 0, nil
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Jaina", "Theramore"
    end
    local tooltip = newFakeTooltip("Jaina", "mouseover")
    addon.PlayAlertSoundEffect = function()
        sounds = sounds + 1
    end
    addon.ShowMouseoverAlert = function()
        visuals = visuals + 1
    end
    local widget = {
        SetCallback = function(_, _, callback)
            close = callback
        end,
        Show = function()
            addon.GameTooltip(tooltip)
        end,
        Release = function() end,
    }
    addon.AceGUIDefaults = function()
        return widget
    end
    addon.EnforceDialogWidth = function() end
    addon.ResizeDialogToContent = function() end

    addon:SelectListedPlayerAndOpenDialog(addon:NewListedPlayer("Jaina", "Theramore"), true)
    check("Opening the editor for a new player does not play an alert sound", sounds, 0)
    check("Opening the editor for a new player does not show a visual alert", visuals, 0)
    check("Opening the editor does not consume either alert cooldown", next(addon.db.profile.alert.last), nil)
    close(widget)
    addon.GameTooltip(tooltip)
    check("The next hover after closing the editor plays sound", sounds, 1)
    check("The next hover after closing the editor shows the visual alert", visuals, 1)
end

do
    local addon = freshGameTooltipAddon()
    local labelAlpha, flashAlpha, labelShown, flashShown, labelText, update, visible
    local anchor
    local frame = {
        label = {
            ClearAllPoints = function() end,
            SetPoint = function(_, ...)
                anchor = { ... }
            end,
            SetAlpha = function(_, value)
                labelAlpha = value
            end,
            SetShown = function(_, value)
                labelShown = value
            end,
            SetText = function(_, value)
                labelText = value
            end,
        },
        flash = {
            SetAllPoints = function() end,
            SetColorTexture = function() end,
            SetAlpha = function(_, value)
                flashAlpha = value
            end,
            SetShown = function(_, value)
                flashShown = value
            end,
        },
        SetScript = function(_, _, callback)
            update = callback
        end,
        Show = function()
            visible = true
        end,
        Hide = function()
            visible = false
        end,
    }
    local oldCreateFrame, oldRaidWarningFrame, oldUIParent = _G.CreateFrame, _G.RaidWarningFrame, _G.UIParent
    _G.RaidWarningFrame, _G.UIParent = {}, {}
    _G.CreateFrame = function()
        frame.SetAllPoints = function() end
        frame.SetFrameStrata = function() end
        frame.CreateTexture = function()
            return frame.flash
        end
        frame.CreateFontString = function()
            return frame.label
        end
        return frame
    end
    local alert = addon.db.profile.alert
    alert.centerScreen, alert.screenFlash = true, true
    alert.fadeIn, alert.hold, alert.fadeOut = 1, 2, 1
    addon:ShowMouseoverAlert("Thrall", true, true)
    check("The alert aligns with the top of the raid warning frame", anchor[2], _G.RaidWarningFrame)
    check("The raid warning anchor starts at its first message", anchor[1] .. anchor[3], "TOPTOP")
    check("The default offsets leave the message at the raid warning position", anchor[4] == 0 and anchor[5] == 0, true)
    check(
        "The center alert starts transparent with the player's name",
        labelShown and labelAlpha == 0 and labelText,
        "Thrall"
    )
    check("The optional flash starts immediately", flashShown and flashAlpha, 0.2)
    update(frame, 0.5)
    check("The label fades in independently of the flash", labelAlpha, 0.5)
    check("The flash ends before the label hold", flashAlpha, 0)
    update(frame, 1.5)
    check("The label stays fully visible during the hold", labelAlpha, 1)
    update(frame, 1.5)
    check("The label fades out after the hold", labelAlpha, 0.5)
    update(frame, 0.5)
    check("The completed alert hides and clears its update handler", not visible and update == nil, true)

    alert.centerScreen, alert.screenFlash = false, false
    alert.fadeIn, alert.fadeOut = 0, 0
    alert.messageOffsetX, alert.messageOffsetY = 60, -35
    addon:ShowMouseoverAlert("Thrall", true)
    check("The next alert applies both saved offsets", anchor[4] == 60 and anchor[5] == -35, true)
    check("The alert message displays the player name without a flash", labelShown and not flashShown and labelAlpha, 1)
    check("The repositioned message still displays the player name", labelText, "Thrall")
    update(frame, 2)
    check("Zero fade durations still hide the alert after the hold", visible, false)

    _G.RaidWarningFrame, addon.mouseoverAlertFrame = nil, nil
    addon:ShowMouseoverAlert("Thrall", true)
    check("Without a raid warning frame the alert anchors to the UI", anchor[2], _G.UIParent)
    check("The upper-screen fallback also applies both offsets", anchor[4] == 60 and anchor[5] == -215, true)

    alert.screenFlash = true
    addon:ShowMouseoverAlert("Preview", true, true, true)
    check("Preview shows the message immediately without a screen flash", labelAlpha == 1 and not flashShown, true)
    _G.CreateFrame, _G.RaidWarningFrame, _G.UIParent = oldCreateFrame, oldRaidWarningFrame, oldUIParent
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end
    _G.issecretvalue = nil

    local tooltip = newFakeTooltip(nil, nil)
    addon.GameTooltip(tooltip)
    check("GameTooltip is a no-op without a unit token", #tooltip.calls, 0)
end

do
    local addon = freshGameTooltipAddon()
    _G.issecretvalue = function()
        return true
    end
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip is a no-op for a secret unit", #tooltip.calls, 0)
    _G.issecretvalue = nil
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return false
    end

    local tooltip = newFakeTooltip("Grunt", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip is a no-op for a non-player unit", #tooltip.calls, 0)
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    -- UnitFullName's name disagrees with GetUnit()'s name: stale tooltip data.
    _G.UnitFullName = function()
        return "SomeoneElse", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip is a no-op when UnitFullName disagrees with GetUnit's name", #tooltip.calls, 0)
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.listedPlayers = {}
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Jaina", "Theramore"
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    local tooltip = newFakeTooltip("Jaina", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip is a no-op for an unlisted player", #tooltip.calls, 0)
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.reasons = { { id = 1, reason = "None", color = { r = 1, g = 1, b = 1 }, alert = false } }
    addon.db.profile.listedPlayers[1].reason = 1
    addon.db.profile.listedPlayers[1].description = ""
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip adds no extra lines for the default 'None'/empty-description entry", #tooltip.calls, 0)
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip adds the reason/description lines for a listed player", #tooltip.calls, 3)
    check("GameTooltip's first added line is a blank separator", tooltip.calls[1].kind, "AddLine")
    check("GameTooltip's reason line shows the reason text", tooltip.calls[2].text, "Ninja looter")
    check("GameTooltip's last line shows the player's description", tooltip.calls[3].text, "Stole the raid loot")
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.reasons[1].icon = "Interface\\Icons\\INV_Misc_QuestionMark"
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check(
        "GameTooltip prefixes the reason line with the reason icon",
        tooltip.calls[2].text,
        "|TInterface\\Icons\\INV_Misc_QuestionMark:0|t Ninja looter"
    )
    check(
        "GameTooltip does not show a note icon when player icon is unset",
        tooltip.calls[3].text,
        "Stole the raid loot"
    )
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.reasons[1].icon = "Interface\\Icons\\INV_Misc_QuestionMark"
    addon.db.profile.listedPlayers[1].icon = "Interface\\Icons\\INV_Sword_04"
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check(
        "GameTooltip shows the player's icon on the note line when set",
        tooltip.calls[3].text,
        "|TInterface\\Icons\\INV_Sword_04:0|t Stole the raid loot"
    )
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local scheduled
    addon.ScheduleTimer = function(_, callbackName, delay, cooldown, effect)
        scheduled = { callbackName = callbackName, delay = delay, cooldown = cooldown, effect = effect }
    end
    local played, playedSound
    addon.PlayAlertSoundEffect = function(_, sound)
        played = true
        playedSound = sound
    end
    addon.db.profile.alert.sound = "default.mp3"

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip schedules an alert for a first-time listed-player sighting", scheduled ~= nil, true)
    check("GameTooltip's alert timer targets AlertDelayTimer", scheduled.callbackName, "AlertDelayTimer")
    check("GameTooltip's alert timer uses the profile's alert delay", scheduled.delay, 10)
    check("GameTooltip plays the alert sound effect", played, true)
    check("GameTooltip falls back to the global sound when reason/player have none", playedSound, "default.mp3")
    check(
        "The timer belongs to the same full player identity",
        scheduled.cooldown,
        addon.db.profile.alert.last["Thrall:Frostmourne"]
    )
    check(
        "GameTooltip records and schedules the sound cooldown",
        scheduled.effect == "sound" and scheduled.cooldown.sound,
        true
    )
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local playedSound
    addon.PlayAlertSoundEffect = function(_, sound)
        playedSound = sound
    end
    addon.db.profile.alert.sound = "default.mp3"
    addon.db.profile.reasons[1].sound = "alarmbuzz.ogg"

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip prefers the reason's sound over the global default", playedSound, "alarmbuzz.ogg")
end

do
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local playedSound
    addon.PlayAlertSoundEffect = function(_, sound)
        playedSound = sound
    end
    addon.db.profile.alert.sound = "default.mp3"
    addon.db.profile.reasons[1].sound = "alarmbuzz.ogg"
    addon.db.profile.listedPlayers[1].sound = "alarmdouble.ogg"

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip prefers the player's sound over the reason's and global default", playedSound, "alarmdouble.ogg")
end

do
    -- Regression test: a player must be alertable even when their reason
    -- has alerts disabled (e.g. the default "None" reason, which always
    -- starts with alert = false).
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local played, playedSound
    addon.PlayAlertSoundEffect = function(_, sound)
        played = true
        playedSound = sound
    end
    addon.db.profile.alert.sound = "default.mp3"
    addon.db.profile.reasons[1].alert = false
    addon.db.profile.reasons[1].sound = "alarmbuzz.ogg"
    addon.db.profile.listedPlayers[1].alert = true

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip alerts on the player even when its reason has alerts disabled", played, true)
    check(
        "GameTooltip still inherits the reason's sound when the player has none of its own",
        playedSound,
        "alarmbuzz.ogg"
    )
end

do
    -- The reason can alert on its own even when the specific player's alert
    -- is off; a leftover player-specific sound must not be used since the
    -- player didn't opt into it.
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local played, playedSound
    addon.PlayAlertSoundEffect = function(_, sound)
        played = true
        playedSound = sound
    end
    addon.db.profile.alert.sound = "default.mp3"
    addon.db.profile.reasons[1].alert = true
    addon.db.profile.listedPlayers[1].alert = false
    addon.db.profile.listedPlayers[1].sound = "alarmdouble.ogg"

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip alerts on the reason even when the player's own alert is off", played, true)
    check("GameTooltip ignores the player's leftover sound when its own alert is off", playedSound, "default.mp3")
end

do
    -- Neither the reason nor the player wants alerts: no sound should play.
    local addon = freshGameTooltipAddon()
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local played = false
    addon.PlayAlertSoundEffect = function()
        played = true
    end
    addon.db.profile.reasons[1].alert = false
    addon.db.profile.listedPlayers[1].alert = false

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip does not alert when both the reason and the player have alerts disabled", played, false)
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.alert.last["Thrall:Frostmourne"] = { sound = true }
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local scheduled = false
    addon.ScheduleTimer = function()
        scheduled = true
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip does not re-trigger the alert within its cooldown", scheduled, false)
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.alert.sessionOnly = true
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local scheduled = false
    addon.ScheduleTimer = function()
        scheduled = true
    end
    local played = false
    addon.PlayAlertSoundEffect = function()
        played = true
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip's sessionOnly alert does not schedule an AlertDelayTimer", scheduled, false)
    check("GameTooltip's sessionOnly alert still plays the sound the first time", played, true)
    check(
        "GameTooltip's sessionOnly alert records the sound cooldown",
        addon.db.profile.alert.last["Thrall:Frostmourne"].sound,
        true
    )

    played = false
    addon.GameTooltip(tooltip)
    check("GameTooltip's sessionOnly alert does not repeat for the same player", played, false)
end

do
    local addon = freshGameTooltipAddon()
    addon.db.profile.alert.enabled = false
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitFullName = function()
        return "Thrall", "Frostmourne"
    end
    _G.GetRealmName = function()
        return "Frostmourne"
    end

    local scheduled = false
    addon.ScheduleTimer = function()
        scheduled = true
    end

    local tooltip = newFakeTooltip("Thrall", "target")
    addon.GameTooltip(tooltip)
    check("GameTooltip does not alert when alerts are globally disabled", scheduled, false)
end

_G.UnitIsPlayer = nil
_G.UnitFullName = nil
_G.GetRealmName = nil
_G.issecretvalue = nil
_G.time = nil
_G.PlaySoundFile = nil

-- MiniMapIcon: OnClick left/right/modifier-click routing, OnTooltipShow.
-- LibDataBroker is captured as a module-level upvalue at load time, so a
-- custom LibStub override that echoes the data object straight back
-- (instead of the generic no-op stub) is needed to get a handle on its
-- OnClick/OnTooltipShow closures at all.
local minimapDialogState = { openedKey = nil }
local function libStubForMiniMapIcon()
    local defaultStub = bootstrap.defaultLibStub()
    return function(major)
        if major == "LibDataBroker-1.1" then
            return {
                NewDataObject = function(_, _, dataObject)
                    return dataObject
                end,
            }
        end
        if major == "AceConfigDialog-3.0" then
            return {
                CloseAll = function() end,
                SetDefaultSize = function() end,
                Open = function(_, key)
                    minimapDialogState.openedKey = key
                end,
                GetStatusTable = function()
                    return {}
                end,
            }
        end
        return defaultStub(major)
    end
end

local function freshMiniMapIconAddon()
    local addon = bootstrap.loadAddon(libStubForMiniMapIcon())
    addon.db = { profile = { icon = "Interface\\AddOns\\PersonalPlayerNotes\\Images\\icon.png" } }
    -- AceGUIDefaults() creates a real AceGUI-3.0 Frame widget - the one
    -- genuine boundary that can't be usefully faked, so it's stubbed here
    -- exactly like LibStub()-returned libraries are stubbed elsewhere.
    -- OpenDialog() (in PersonalPlayerNotesUtils.lua) additionally calls
    -- SetCallback()/Show() on the returned frame, so the stub needs those
    -- too, not just SetTitle(). EnforceDialogWidth() also calls
    -- ApplyStatus() since the AceConfigDialog-3.0 stub above returns a real
    -- (empty) status table from GetStatusTable(), unlike the generic
    -- catch-all LibStub fallback used elsewhere that silently no-ops.
    addon.AceGUIDefaults = function()
        return {
            SetTitle = function() end,
            SetCallback = function() end,
            Show = function() end,
            ApplyStatus = function() end,
        }
    end
    return addon
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()
    minimapDialogState.openedKey = nil

    dataObject.OnClick(nil, "RightButton")
    check(
        "MiniMapIcon's right-click opens the Blizzard options fallback",
        minimapDialogState.openedKey,
        "PersonalPlayerNotesSettings Info"
    )
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()
    minimapDialogState.openedKey = nil
    _G.IsShiftKeyDown = function()
        return false
    end
    _G.IsControlKeyDown = function()
        return false
    end

    dataObject.OnClick(nil, "LeftButton")
    check(
        "MiniMapIcon's plain left-click opens the Settings panel",
        minimapDialogState.openedKey,
        "PersonalPlayerNotesSettings Options"
    )
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()
    minimapDialogState.openedKey = nil
    _G.IsShiftKeyDown = function()
        return true
    end
    _G.IsControlKeyDown = function()
        return false
    end

    dataObject.OnClick(nil, "LeftButton")
    check(
        "MiniMapIcon's shift-left-click opens the Reasons panel",
        minimapDialogState.openedKey,
        "PersonalPlayerNotesSettings Reasons"
    )
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()
    minimapDialogState.openedKey = nil
    _G.IsShiftKeyDown = function()
        return false
    end
    _G.IsControlKeyDown = function()
        return true
    end

    dataObject.OnClick(nil, "LeftButton")
    check(
        "MiniMapIcon's ctrl-left-click opens the Listed Players panel",
        minimapDialogState.openedKey,
        "PersonalPlayerNotesSettings Listed_Players"
    )
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()
    minimapDialogState.openedKey = nil

    dataObject.OnClick(nil, "MiddleButton")
    check("MiniMapIcon ignores unrecognized mouse buttons", minimapDialogState.openedKey, nil)
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()

    local hidden = {}
    _G.SettingsPanel = { name = "SettingsPanel" }
    _G.GameMenuFrame = { name = "GameMenuFrame" }
    _G.HideUIPanel = function(frame)
        table.insert(hidden, frame)
    end

    dataObject.OnClick(nil, "MiddleButton")
    check("MiniMapIcon's OnClick hides the Settings panel if present", hidden[1], _G.SettingsPanel)
    check("MiniMapIcon's OnClick hides the game menu if present", hidden[2], _G.GameMenuFrame)

    _G.SettingsPanel = nil
    _G.GameMenuFrame = nil
end

do
    local addon = freshMiniMapIconAddon()
    local dataObject = addon:MiniMapIcon()

    local tooltipCalls = {}
    local fakeTooltip = {
        AddDoubleLine = function()
            table.insert(tooltipCalls, "AddDoubleLine")
        end,
        AddLine = function()
            table.insert(tooltipCalls, "AddLine")
        end,
    }
    dataObject.OnTooltipShow(fakeTooltip)
    check("MiniMapIcon's OnTooltipShow renders the expected number of lines", #tooltipCalls, 6)
    check("MiniMapIcon's OnTooltipShow starts with the title/version double line", tooltipCalls[1], "AddDoubleLine")
end

_G.IsShiftKeyDown = nil
_G.IsControlKeyDown = nil

-- UnitPopup_ShowMenu: the legacy (pre-Menu-API) Classic dropdown fallback.
local function freshDropdownAddon()
    local addon = bootstrap.loadAddon()
    addon.db = {
        profile = {
            icon = "Interface\\AddOns\\PersonalPlayerNotes\\Images\\icon.png",
            listedPlayers = {},
            listedPlayer = { id = 1, name = "", realm = "", reason = 1, description = "", color = {}, alert = true },
            contextMenu = { party = true, friends = true, chat = true },
        },
    }
    return addon
end

do
    local addon = freshDropdownAddon()
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil

    addon:UnitPopup_ShowMenu("SELF", "target", nil)
    check("UnitPopup_ShowMenu ignores the SELF target", #buttons, 0)
end

do
    local addon = freshDropdownAddon()
    addon.db.profile.contextMenu.friends = false
    addon.db.profile.contextMenu.chat = false
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil

    addon:UnitPopup_ShowMenu("FRIEND", "target", nil)
    check("UnitPopup_ShowMenu ignores the FRIEND target when friends and chat are both disabled", #buttons, 0)
end

do
    local addon = freshDropdownAddon()
    addon.db.profile.contextMenu.party = false
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    addon:UnitPopup_ShowMenu("PARTY", "target", nil)
    check("UnitPopup_ShowMenu ignores the PARTY target when the party toggle is disabled", #buttons, 0)

    addon:UnitPopup_ShowMenu("RAID_PLAYER", "target", nil)
    check("UnitPopup_ShowMenu ignores the RAID_PLAYER target when the party toggle is disabled", #buttons, 0)

    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
end

do
    local addon = freshDropdownAddon()
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    addon:UnitPopup_ShowMenu("PARTY", "target", nil)
    check("UnitPopup_ShowMenu allows the PARTY target when the party toggle is enabled", #buttons, 1)
    check("UnitPopup_ShowMenu (PARTY) offers the Add option", buttons[1].info.text, "PPN_POPUP_ADD")

    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
end

do
    local addon = freshDropdownAddon()
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    addon:UnitPopup_ShowMenu("FRIEND", "target", nil)
    check("UnitPopup_ShowMenu allows the FRIEND target when friends or chat is enabled", #buttons, 1)

    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
end

do
    local addon = freshDropdownAddon()
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil
    _G.UnitIsPlayer = function()
        return false
    end

    addon:UnitPopup_ShowMenu("PLAYER", "target", nil)
    check("UnitPopup_ShowMenu ignores a non-player unit", #buttons, 0)
end

do
    local addon = freshDropdownAddon()
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    addon:UnitPopup_ShowMenu("PLAYER", "target", nil)
    check("UnitPopup_ShowMenu (root level, unlisted) adds exactly one button", #buttons, 1)
    check("UnitPopup_ShowMenu (root level, unlisted) offers the Add option", buttons[1].info.text, "PPN_POPUP_ADD")
    check("UnitPopup_ShowMenu (root level, unlisted) is not checkable", buttons[1].info.notCheckable, true)
end

do
    local addon = freshDropdownAddon()
    addon.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Jaina",
            realm = "Theramore",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = true,
        },
    }
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 1
    _G.UIDROPDOWNMENU_MENU_VALUE = nil
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    addon:UnitPopup_ShowMenu("PLAYER", "target", nil)
    check("UnitPopup_ShowMenu (root level, listed) adds exactly one button", #buttons, 1)
    check("UnitPopup_ShowMenu (root level, listed) shows a submenu arrow", buttons[1].info.hasArrow, true)
end

do
    local addon = freshDropdownAddon()
    addon.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Jaina",
            realm = "Theramore",
            reason = 1,
            description = "",
            color = { r = 1, g = 1, b = 1 },
            alert = true,
        },
    }
    local buttons = {}
    _G.UIDropDownMenu_AddButton = function(info, level)
        table.insert(buttons, { info = info, level = level })
    end
    _G.UIDropDownMenu_CreateInfo = function()
        return {}
    end
    _G.UIDROPDOWNMENU_MENU_LEVEL = 2
    _G.UIDROPDOWNMENU_MENU_VALUE = "PersonalPlayerNotes"
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    addon:UnitPopup_ShowMenu("PLAYER", "target", nil)
    check("UnitPopup_ShowMenu (submenu level) adds a title and an Edit button", #buttons, 2)
    check("UnitPopup_ShowMenu (submenu level) offers the Edit option", buttons[2].info.text, "PPN_POPUP_EDIT")
end

_G.UIDropDownMenu_AddButton = nil
_G.UIDropDownMenu_CreateInfo = nil
_G.UIDROPDOWNMENU_MENU_LEVEL = nil
_G.UIDROPDOWNMENU_MENU_VALUE = nil
_G.UnitIsPlayer = nil
_G.UnitName = nil
_G.GetRealmName = nil

-- DropDownMenuInitialize: the modern Menu API dropdown. It registers a
-- per-unit-menu-tag handler via Menu.ModifyMenu(); capturing that handler
-- with a Menu stub makes the actual add/edit decision logic directly
-- callable, using fake rootDescription/contextData doubles instead of a
-- real Blizzard Menu description object.
local function freshModernMenuAddon()
    local addon = bootstrap.loadAddon()
    addon.db = {
        profile = {
            listedPlayers = {},
            listedPlayer = { id = 1, name = "", realm = "", reason = 1, description = "", color = {}, alert = true },
            contextMenu = { party = true, friends = true, chat = true },
        },
    }
    addon.AceGUIDefaults = function()
        return {
            SetTitle = function() end,
            SetCallback = function() end,
            Show = function() end,
        }
    end
    return addon
end

local function newFakeRootDescription()
    local calls = {}
    local rootDescription = {
        CreateDivider = function()
            table.insert(calls, { kind = "CreateDivider" })
        end,
        CreateTitle = function(_, text)
            table.insert(calls, { kind = "CreateTitle", text = text })
        end,
        CreateButton = function(_, text, func)
            table.insert(calls, { kind = "CreateButton", text = text, func = func })
        end,
    }
    return rootDescription, calls
end

local function captureModernMenuHandlers(addon)
    local handlers = {}
    _G.Menu = {
        ModifyMenu = function(menuTag, handler)
            handlers[menuTag] = handler
        end,
    }
    addon:DropDownMenuInitialize()
    _G.Menu = nil
    return handlers
end

do
    local secret = "Restricted-Theramore"
    local cases = {
        { label = "unit", context = { unit = secret }, name = "Jaina", realm = "Theramore" },
        { label = "name", context = { unit = "target" }, name = secret, realm = "Theramore" },
        { label = "realm", context = { unit = "target" }, name = "Jaina", realm = secret },
        { label = "name and realm", context = { unit = "target" }, name = secret, realm = secret },
        { label = "chat name", context = { name = secret } },
    }
    _G.issecretvalue = function(value)
        return value == secret
    end
    _G.UnitIsPlayer = function(unit)
        assert(unit ~= secret, "Secret unit must not reach a unit API")
        return true
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    for _, case in ipairs(cases) do
        local addon = freshModernMenuAddon()
        local handlers = captureModernMenuHandlers(addon)
        _G.UnitName = function()
            return case.name, case.realm
        end
        local rootDescription, calls = newFakeRootDescription()
        local ok = pcall(handlers["MENU_UNIT_PLAYER"], nil, rootDescription, case.context)
        check("Modern menu handles a secret " .. case.label .. " without errors", ok, true)
        check("Modern menu adds no entries for a secret " .. case.label, #calls, 0)

        if case.context.unit then
            local buttons = {}
            _G.UIDROPDOWNMENU_MENU_LEVEL = 1
            _G.UIDropDownMenu_AddButton = function(info)
                table.insert(buttons, info)
            end
            local legacyOk = pcall(addon.UnitPopup_ShowMenu, addon, "PLAYER", case.context.unit, nil)
            check("Legacy menu handles a secret " .. case.label .. " without errors", legacyOk, true)
            check("Legacy menu adds no entries for a secret " .. case.label, #buttons, 0)
        end
    end

    _G.issecretvalue = nil
    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
    _G.UIDROPDOWNMENU_MENU_LEVEL = nil
    _G.UIDropDownMenu_AddButton = nil
end

do
    local addon = freshModernMenuAddon()
    local handlers = captureModernMenuHandlers(addon)
    check("DropDownMenuInitialize registers the player unit menu", type(handlers["MENU_UNIT_PLAYER"]), "function")
    check(
        "DropDownMenuInitialize registers the enemy player unit menu",
        type(handlers["MENU_UNIT_ENEMY_PLAYER"]),
        "function"
    )
    check("DropDownMenuInitialize registers the party unit menu", type(handlers["MENU_UNIT_PARTY"]), "function")
    check(
        "DropDownMenuInitialize registers the raid player unit menu",
        type(handlers["MENU_UNIT_RAID_PLAYER"]),
        "function"
    )
    check("DropDownMenuInitialize registers the friend unit menu", type(handlers["MENU_UNIT_FRIEND"]), "function")
    check(
        "DropDownMenuInitialize registers the offline friend unit menu",
        type(handlers["MENU_UNIT_FRIEND_OFFLINE"]),
        "function"
    )
    check(
        "DropDownMenuInitialize registers the chat roster unit menu",
        type(handlers["MENU_UNIT_CHAT_ROSTER"]),
        "function"
    )

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_PLAYER"](nil, rootDescription, { unit = nil })
    check("The registered handler is a no-op without a unit token", #calls, 0)
end

do
    local addon = freshModernMenuAddon()
    local handlers = captureModernMenuHandlers(addon)
    _G.UnitIsPlayer = function()
        return false
    end

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_PLAYER"](nil, rootDescription, { unit = "target" })
    check("The registered handler is a no-op for a non-player unit", #calls, 0)
end

do
    local addon = freshModernMenuAddon()
    local handlers = captureModernMenuHandlers(addon)
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_PLAYER"](nil, rootDescription, { unit = "target" })
    check("The unlisted-player menu adds a divider, title and Add button", #calls, 3)
    check("The unlisted-player menu's button offers the Add option", calls[3].text, "PPN_POPUP_ADD")

    calls[3].func()
    check("Clicking Add creates a new listed player", #addon:GetListedPlayers(), 1)
    check("Clicking Add stores the target's name", addon:GetListedPlayers()[1].name, "Jaina")
    check("Clicking Add syncs the listedPlayer mirror's name", addon.db.profile.listedPlayer.name, "Jaina")
end

do
    local addon = freshModernMenuAddon()
    addon.db.profile.listedPlayers = {
        {
            id = 1,
            name = "Jaina",
            realm = "Theramore",
            reason = 1,
            description = "Ninja looter",
            color = { r = 1, g = 1, b = 1 },
            alert = true,
        },
    }
    local handlers = captureModernMenuHandlers(addon)
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_PLAYER"](nil, rootDescription, { unit = "target" })
    check("The listed-player menu adds a divider, title and Edit button", #calls, 3)
    check("The listed-player menu's button offers the Edit option", calls[3].text, "PPN_POPUP_EDIT")

    calls[3].func()
    check(
        "Clicking Edit syncs the listedPlayer mirror's description",
        addon.db.profile.listedPlayer.description,
        "Ninja looter"
    )
end

_G.UnitIsPlayer = nil
_G.UnitName = nil
_G.GetRealmName = nil

-- MENU_UNIT_PARTY / MENU_UNIT_RAID_PLAYER: gated by contextMenu.party -
-- this is also what covers the Target/Focus frame while it's showing a
-- group member, since Blizzard tags that the same way as the Party/Raid
-- frames themselves (see the DropDownMenuInitialize() doc comment).
do
    local addon = freshModernMenuAddon()
    addon.db.profile.contextMenu.party = false
    local handlers = captureModernMenuHandlers(addon)
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_PARTY"](nil, rootDescription, { unit = "party1" })
    check("MENU_UNIT_PARTY is a no-op when contextMenu.party is disabled", #calls, 0)

    handlers["MENU_UNIT_RAID_PLAYER"](nil, rootDescription, { unit = "raid1" })
    check("MENU_UNIT_RAID_PLAYER is a no-op when contextMenu.party is disabled", #calls, 0)

    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
end

do
    local addon = freshModernMenuAddon()
    local handlers = captureModernMenuHandlers(addon)
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_PARTY"](nil, rootDescription, { unit = "party1" })
    check("MENU_UNIT_PARTY adds the Add button when contextMenu.party is enabled", #calls, 3)
    check("MENU_UNIT_PARTY's button offers the Add option", calls[3].text, "PPN_POPUP_ADD")

    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
end

-- MENU_UNIT_FRIEND / MENU_UNIT_FRIEND_OFFLINE: chat player-name clicks and
-- real Friends list entries share these tags, told apart only via
-- contextData's chat-specific fields (chatType/chatFrame/lineID).
do
    local addon = freshModernMenuAddon()
    addon.db.profile.contextMenu.friends = false
    local handlers = captureModernMenuHandlers(addon)
    _G.UnitIsPlayer = function()
        return true
    end
    _G.UnitName = function()
        return "Jaina", nil
    end
    _G.GetRealmName = function()
        return "Theramore"
    end

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_FRIEND"](nil, rootDescription, { unit = "target" })
    check("MENU_UNIT_FRIEND is a no-op when contextMenu.friends is disabled and it's not a chat click", #calls, 0)

    _G.UnitIsPlayer = nil
    _G.UnitName = nil
    _G.GetRealmName = nil
end

do
    local addon = freshModernMenuAddon()
    addon.db.profile.contextMenu.friends = false
    addon.db.profile.contextMenu.chat = true
    local handlers = captureModernMenuHandlers(addon)

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_FRIEND"](nil, rootDescription, { name = "Jaina-Theramore", chatType = "SAY" })
    check(
        "MENU_UNIT_FRIEND is allowed for a chat click gated by contextMenu.chat, even with contextMenu.friends disabled",
        #calls,
        3
    )
    check("The chat-click menu resolves the cross-realm name from contextData.name", calls[3].text, "PPN_POPUP_ADD")
end

do
    local addon = freshModernMenuAddon()
    addon.db.profile.contextMenu.chat = false
    local handlers = captureModernMenuHandlers(addon)

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_FRIEND_OFFLINE"](nil, rootDescription, { name = "Jaina-Theramore", chatType = "SAY" })
    check("MENU_UNIT_FRIEND_OFFLINE is a no-op for a chat click when contextMenu.chat is disabled", #calls, 0)
end

do
    local addon = freshModernMenuAddon()
    addon.db.profile.contextMenu.chat = false
    local handlers = captureModernMenuHandlers(addon)

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_FRIEND_OFFLINE"](nil, rootDescription, { name = "Jaina-Theramore", friendsList = true })
    check(
        "MENU_UNIT_FRIEND_OFFLINE is still allowed for a real Friends list entry when only contextMenu.chat is disabled",
        #calls,
        3
    )
end

-- MENU_UNIT_CHAT_ROSTER: channel/community/guild roster right-clicks, gated
-- by contextMenu.chat.
do
    local addon = freshModernMenuAddon()
    addon.db.profile.contextMenu.chat = false
    local handlers = captureModernMenuHandlers(addon)

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_CHAT_ROSTER"](nil, rootDescription, { name = "Jaina-Theramore" })
    check("MENU_UNIT_CHAT_ROSTER is a no-op when contextMenu.chat is disabled", #calls, 0)
end

do
    local addon = freshModernMenuAddon()
    local handlers = captureModernMenuHandlers(addon)

    local rootDescription, calls = newFakeRootDescription()
    handlers["MENU_UNIT_CHAT_ROSTER"](nil, rootDescription, { name = "Jaina-Theramore" })
    check("MENU_UNIT_CHAT_ROSTER adds the Add button when contextMenu.chat is enabled", #calls, 3)
end

-- ToggleMiniMapIcon / ToggleDebug
do
    local addon = bootstrap.loadAddon()
    addon.db = { profile = { minimap = { hide = false }, debug = false } }
    local loadConfigCalls = 0
    addon.LoadConfig = function()
        loadConfigCalls = loadConfigCalls + 1
    end

    addon:ToggleMiniMapIcon()
    check("ToggleMiniMapIcon flips minimap.hide", addon.db.profile.minimap.hide, true)
    check("ToggleMiniMapIcon calls LoadConfig", loadConfigCalls, 1)

    addon:ToggleDebug()
    check("ToggleDebug flips debug", addon.db.profile.debug, true)
    check("ToggleDebug calls LoadConfig", loadConfigCalls, 2)
end

-- AlertDelayTimer
do
    local addon = bootstrap.loadAddon()
    local cooldown = { sound = true, visual = true }
    addon:AlertDelayTimer(cooldown, "sound")
    check("AlertDelayTimer clears the effect that expired", cooldown.sound, nil)
    check("AlertDelayTimer leaves the independent visual cooldown intact", cooldown.visual, true)
end

-- Client flavor detection: PersonalPlayerNotes.IsRetail is computed once, at
-- module load time, from `WOW_PROJECT_ID == WOW_PROJECT_MAINLINE`. A real
-- WoW client always defines both as numbers (Retail sets them equal, every
-- Classic flavor sets WOW_PROJECT_ID to a different constant), so reload
-- the addon under each combination to exercise this module-level logic.
do
    _G.WOW_PROJECT_MAINLINE = 1
    _G.WOW_PROJECT_ID = 1
    local retailAddon = bootstrap.loadAddon()
    check("IsRetail is true when WOW_PROJECT_ID matches WOW_PROJECT_MAINLINE", retailAddon.IsRetail, true)
end

do
    _G.WOW_PROJECT_MAINLINE = 1
    _G.WOW_PROJECT_ID = 2 -- e.g. WOW_PROJECT_CLASSIC on a Classic client
    local classicAddon = bootstrap.loadAddon()
    check("IsRetail is false on a Classic client (different WOW_PROJECT_ID)", classicAddon.IsRetail, false)
end

do
    -- Neither global defined: `nil == nil` evaluates to true in Lua, so this
    -- documents that IS_RETAIL would default to true (not false) if a client
    -- ever failed to define these - which doesn't happen in practice, but is
    -- the opposite of what a "safe" default would be.
    _G.WOW_PROJECT_MAINLINE = nil
    _G.WOW_PROJECT_ID = nil
    local undefinedAddon = bootstrap.loadAddon()
    check("IsRetail is true (not false) when both globals are undefined", undefinedAddon.IsRetail, true)
end

if failures > 0 then
    print(string.format("\n%d test(s) failed.", failures))
    os.exit(1)
end

print("\nAll tests passed.")
