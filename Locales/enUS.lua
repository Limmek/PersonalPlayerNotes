local L = LibStub("AceLocale-3.0"):NewLocale("PersonalPlayerNotes", "enUS", true)

-- White        |cffffffff
-- Red          |cffff0000
-- Light Blue   |c0000ffff
-- Yellow       |cffffd700
-- Orange       |cffff8c00
-- Black        |c00000000
-- GOLDENROD    |cFFDAA520
-- TAN          |cFFD2B48C

L["PPN"] = "Personal Player Notes"
L["PPN_DEBUG"] = "|cffff0000[Personal Player Notes]|cffffffff"
L["PPN_PRINT"] = "|cffffd700[Personal Player Notes]|cffffffff"

L["PPN_NA"] = "N/A"

L["PPN_DISABLE"] = "Unloading..."

L["PPN_MENU_TITLE"] = "Personal Player Notes"
L["PPN_MENU_SETTINGS"] = "Options"
L["PPN_MENU_REASONS"] = "Reasons"
L["PPN_MENU_LISTED_PLAYERS"] = "Listed Players"
L["PPN_MENU_PROFILES"] = "Profiles"
L["PPN_MENU_CHANGELOG"] = "Changelog"

L["PPN_CONFIG_VERSION"] = "Version:"
L["PPN_CONFIG_REASONS"] = "Reasons:"
L["PPN_CONFIG_LISTEDPLAYERS"] = "Players:"
L["PPN_CONFIG_REFRESH"] = "Reloading configuration..."
L["PPN_CONFIG_CHECK_OLD_DATA"] = "Checking for old player data..."
L["PPN_CONFIG_MIGRATE_OLD_DATA"] = "Migrating profiles from Shitlist."
L["PPN_CONFIG_ADDED_OLD_DATA"] = "Added old player:"
L["PPN_CONFIG_DUPLICATE_DATA"] = "Found duplicate:"
L["PPN_CONFIG_MIGRATE"] = "Do you want to migrate profiles from Shitlist?"
L["PPN_CONFIG_MIGRATE_YES"] = "Yes"
L["PPN_CONFIG_MIGRATE_NO"] = "No"
L["PPN_CONFIG_MIGRATE_DONE"] = "Profiles from Shitlist has been migrated."

L["PPN_INFO_COMMANDS_TITLE"] = "Commands"
L["PPN_INFO_COMMANDS_DESC"] = "All available slash commands."
L["PPN_INFO_COMMANDS_1"] = "|cFFD2B48C/ppn|cffffffff - Open Blizzard options."
L["PPN_INFO_COMMANDS_2"] = "|cFFD2B48C/ppno|cffffffff or |cFFD2B48C/ppnoptions|cffffffff - Change options."
L["PPN_INFO_COMMANDS_3"] = "|cFFD2B48C/ppnr|cffffffff or |cFFD2B48C/ppnreasons|cffffffff - Edit reasons."
L["PPN_INFO_COMMANDS_4"] = "|cFFD2B48C/ppnp|cffffffff or |cFFD2B48C/ppnplayers|cffffffff - Edit player information."
L["PPN_INFO_COMMANDS_5"] = "|cFFD2B48C/ppnm|cffffffff or |cFFD2B48C/ppnminimap|cffffffff - Toggle minimap icon."
L["PPN_INFO_ABOUT_TITLE"] = "About"
L["PPN_INFO_ABOUT_VERSION"] = "Version"
L["PPN_INFO_ABOUT_AUTHOR"] = "Author"
L["PPN_INFO_ABOUT_CATEGORY"] = "Category"
L["PPN_INFO_ABOUT_LOCALIZATION"] = "Localizations"
L["PPN_INFO_ABOUT_LICENSE"] = "License"
L["PPN_INFO_ABOUT_WEB"] = "Website"

L["PPN_SETTINGS"] = "Options"
L["PPN_SETTINGS_TITLE"] = "Personal Player Notes - Options"
L["PPN_SETTINGS_MINIMAP"] = "Minimap"
L["PPN_SETTINGS_MINIMAP_ICON"] = "Hide the icon."
L["PPN_SETTINGS_MINIMAP_ICON_DESC"] = "Show or hide the minimap icon."
L["PPN_SETTINGS_MINIMAP_POS"] = "Position"
L["PPN_SETTINGS_MINIMAP_POS_DESC"] = "Set the position of the minimap icon."

L["PPN_SETTINGS_CONTEXT_MENU"] = "Context Menu"
L["PPN_SETTINGS_CONTEXT_MENU_DESC"] =
    "Choose where right-clicking a player shows the Add/Edit Personal Player Notes menu entry."
L["PPN_SETTINGS_CONTEXT_MENU_PARTY"] = "Party & Raid members"
L["PPN_SETTINGS_CONTEXT_MENU_PARTY_DESC"] =
    "Show the menu entry when right-clicking a party or raid member, including the Target/Focus frame while it's showing one."
L["PPN_SETTINGS_CONTEXT_MENU_FRIENDS"] = "Friends list"
L["PPN_SETTINGS_CONTEXT_MENU_FRIENDS_DESC"] = "Show the menu entry when right-clicking an entry in your Friends list."
L["PPN_SETTINGS_CONTEXT_MENU_CHAT"] = "Chat"
L["PPN_SETTINGS_CONTEXT_MENU_CHAT_DESC"] =
    "Show the menu entry when right-clicking a player's name in a chat message, or in a channel/community/guild roster."

L["PPN_SETTINGS_GROUP_FINDER"] = "Group Finder"
L["PPN_SETTINGS_LFG_NOTES"] = "Show Group Finder notes"
L["PPN_SETTINGS_LFG_NOTES_DESC"] = "Show saved reasons and notes in supported Group Finder tooltips."
L["PPN_SETTINGS_LFG_CLASS_COLORS"] = "Class-colored player names"
L["PPN_SETTINGS_LFG_CLASS_COLORS_DESC"] =
    "Use class colors for player names in Group Finder notes. Names without readable class data use white text."

L["PPN_SETTINGS_ALERT"] = "Alert"
L["PPN_SETTINGS_ALERT_DESC"] = "Alert when a listed player is found."
L["PPN_SETTINGS_ALERT_ENABLED"] = "Enabled"
L["PPN_SETTINGS_ALERT_ENABLED_DESC"] = ""
L["PPN_SETTINGS_ALERT_MESSAGE"] = "Alert message"
L["PPN_SETTINGS_ALERT_MESSAGE_X"] = "Message X"
L["PPN_SETTINGS_ALERT_MESSAGE_X_DESC"] = "Horizontal offset from the default position. Positive values move right."
L["PPN_SETTINGS_ALERT_MESSAGE_Y"] = "Message Y"
L["PPN_SETTINGS_ALERT_MESSAGE_Y_DESC"] = "Vertical offset from the default position. Positive values move up."
L["PPN_SETTINGS_ALERT_MESSAGE_PREVIEW"] = "Preview"
L["PPN_SETTINGS_ALERT_FLASH"] = "Screen flash"
L["PPN_SETTINGS_ALERT_FADE_IN"] = "Fade in (s)"
L["PPN_SETTINGS_ALERT_HOLD"] = "Hold (s)"
L["PPN_SETTINGS_ALERT_FADE_OUT"] = "Fade out (s)"
L["PPN_SETTINGS_ALERT_SESSION_ONLY"] = "Once per session"
L["PPN_SETTINGS_ALERT_SESSION_ONLY_DESC"] =
    "Only alert once per listed player for the rest of this session, instead of repeating every Delay seconds. Reset on /reload or when you switch profiles."
L["PPN_SETTINGS_ALERT_SOUNDS"] = "Sounds"
L["PPN_SETTINGS_ALERT_SOUNDS_DESC"] =
    "Select the global sound to be played. Reasons and Listed Players can override this with their own sound."
L["PPN_SOUND_TEST"] = "Test"
L["PPN_SOUND_TEST_DESC"] = "Play a preview of the sound that would actually be used here."
L["PPN_SOUND_INHERIT"] = "Use default"
L["PPN_SETTINGS_ALERT_DELAY"] = "Delay"
L["PPN_SETTINGS_ALERT_DELAY_DESC"] = "How many seconds to sleep before a new alert for the same player is played."

L["PPN_SETTINGS_CUSTOM"] = "Custom"

L["PPN_SETTINGS_SOUNDS"] = "Sounds"
L["PPN_SETTINGS_SOUNDS_DESC"] =
    "Add your own alert sounds. Place an .mp3 or .ogg file in this addon's Sounds folder, restart the game, then type its filename below to make it selectable in every sound dropdown."
L["PPN_SETTINGS_SOUND_ADD"] = "Add Custom Sound"
L["PPN_SETTINGS_SOUND_ADD_DESC"] =
    "Filename (with .mp3 or .ogg extension) of a sound file you've placed in this addon's Sounds folder yourself. Confirm to make it selectable in every sound dropdown."
L["PPN_SETTINGS_SOUND_SELECT"] = "Your Custom Sounds"
L["PPN_SOUND_REMOVE_CUSTOM"] = "Remove"
L["PPN_SOUND_REMOVE_CUSTOM_DESC"] =
    "Remove the selected entry from your custom sounds list. Alerts using it go back to the default sound."

L["PPN_SETTINGS_ICONS"] = "Icons"
L["PPN_SETTINGS_ICONS_DESC"] =
    "Add your own icons for Reasons and Listed Players. Place an icon image file (.blp, .jpg/.jpeg, .png, or .tga, with power-of-two dimensions e.g. 32x32 or 64x64) in this addon's Images folder, restart the game, then type its filename below to make it selectable in the icon picker."
L["PPN_SETTINGS_ICON_ADD"] = "Add Custom Icon"
L["PPN_SETTINGS_ICON_ADD_DESC"] =
    "Filename (with extension) of an icon image file you've placed in this addon's Images folder yourself. Confirm to make it selectable in the icon picker."
L["PPN_SETTINGS_ICON_SELECT"] = "Your Custom Icons"
L["PPN_ICON_REMOVE_CUSTOM"] = "Remove"
L["PPN_ICON_REMOVE_CUSTOM_DESC"] = "Remove the selected entry from your custom icons list."

L["PPN_REASONS_TITLE"] = "Personal Player Notes - Reasons"
L["PPN_REASONS"] = "Reasons"
L["PPN_REASON"] = "Reason"
L["PPN_REASON_DESCRIPTION"] = "Here you can Edit, Add or Remove different reasons.\n"
L["PPN_REASON_REMOVE"] = "Remove Reason"
L["PPN_REASON_REMOVE_CONFIRMATION"] = "Do you really want to remove reason:\n|cffffd700"
L["PPN_REASON_COLOR"] = "Select a color"
L["PPN_REASON_ALERT_ENABLED"] = "Alert"
L["PPN_REASON_ALERT_ENABLED_DESC"] = "Toggle sound effect for all players with this reason."
L["PPN_REASON_SOUND"] = "Sound"
L["PPN_REASON_SOUND_DESC"] =
    'Override the alert sound for every player with this reason. Leave as "Use default" to use the global Alert sound.'
L["PPN_REASON_ICON"] = "Icon"
L["PPN_REASON_ICON_DESC"] =
    "Click to open the in-game icon picker. Use the None button there to clear the icon. This icon is used as fallback for listed players that have no icon set."
L["PPN_DEFAULT_REASON"] = "None"

L["PPN_LISTED_PLAYERS_TITLE"] = "Personal Player Notes - Listed Players"
L["PPN_LISTED_PLAYERS"] = "Listed Players"
L["PPN_LISTED_PLAYER"] = "Listed Player"
L["PPN_LISTED_PLAYER_REMOVE"] = "Remove Player"
L["PPN_LISTED_PLAYER_REMOVE_CONFIRMATION"] = "Do you really want to remove player:\n|cffffd700"
L["PPN_LISTED_PLAYER_NAME"] = "Player Name"
L["PPN_LISTED_PLAYER_REALM"] = "Realm"
L["PPN_LISTED_PLAYER_FIRST_NAME"] = "First Name"
L["PPN_LISTED_PLAYER_LAST_NAME"] = "Last Name"
L["PPN_LISTED_PLAYER_REASON"] = "Reason"
L["PPN_LISTED_PLAYER_DESCRIPTION"] = "Description"
L["PPN_LISTED_PLAYER_COLOR"] = "Color"
L["PPN_LISTED_PLAYER_ALERT_ENABLED"] = "Alert"
L["PPN_LISTED_PLAYER_ALERT_ENABLED_DESC"] =
    "Toggle sound effect for a specific player. Works independently of the reason's alert setting - if either one is enabled, the player alerts, and the player's alert (and sound) takes priority."
L["PPN_LISTED_PLAYER_CENTER_INHERIT"] = "Use global setting"
L["PPN_LISTED_PLAYER_CENTER_ON"] = "On"
L["PPN_LISTED_PLAYER_CENTER_OFF"] = "Off"
L["PPN_LISTED_PLAYER_SOUND"] = "Sound"
L["PPN_LISTED_PLAYER_SOUND_DESC"] =
    'Override the alert sound for this specific player. Leave as "Use default" to use the reason\'s (or global) sound. Takes priority over both.'
L["PPN_LISTED_PLAYER_ICON"] = "Icon"
L["PPN_LISTED_PLAYER_ICON_DESC"] = "Click to open the in-game icon picker. Use the None button there to clear the icon."
L["PPN_LISTED_PLAYERS_EXAMPLE_NAME"] = "Example"
L["PPN_LISTED_PLAYERS_EXAMPLE_REALM"] = "Silvermoon"
L["PPN_LISTED_PLAYERS_EXAMPLE_DESC"] = "None"

L["PPN_POPUP_ADD"] = "Add Player"
L["PPN_POPUP_EDIT"] = "Edit Player"
L["PPN_POPUP_NEW_ADDED"] = "Added"
L["PPN_ICON_PICKER_TITLE"] = "Choose an Icon"
L["PPN_ICON_PICKER_NONE"] = "None"

L["PPN_MINIMAP_TOOLTIP_TITLE"] = "Personal Player Notes"
L["PPN_MINIMAP_TOOLTIP_RIGHT_CLICK"] = "|cFFD2B48C Right-Click|cff00ff00 to open Blizzard options."
L["PPN_MINIMAP_TOOLTIP_LEFT_CLICK"] = "|cFFD2B48C Left-Click|cff00ff00 to open options."
L["PPN_MINIMAP_TOOLTIP_SHIFT_LEFT_CLICK"] = "|cFFD2B48C SHIFT + Left-Click|cff00ff00 to open reasons."
L["PPN_MINIMAP_TOOLTIP_CTRL_LEFT_CLICK"] = "|cFFD2B48C CTRL + Left-Click|cff00ff00 to open listed players."

L["PPN_SETTINGS_TOOLTIP_TEXT"] = "Tooltip Text"
L["PPN_SETTINGS_LFG_PLAYER_NAME_FONT"] = "LFG player name font"
L["PPN_SETTINGS_LFG_PLAYER_NAME_SIZE"] = "LFG player name size"
L["PPN_SETTINGS_LFG_REASON_FONT"] = "LFG reason font"
L["PPN_SETTINGS_LFG_REASON_SIZE"] = "LFG reason size"
L["PPN_SETTINGS_LFG_DESCRIPTION_FONT"] = "LFG description font"
L["PPN_SETTINGS_LFG_DESCRIPTION_SIZE"] = "LFG description size"
L["PPN_SETTINGS_TOOLTIP_REASON_FONT"] = "Tooltip reason font"
L["PPN_SETTINGS_TOOLTIP_REASON_SIZE"] = "Tooltip reason size"
L["PPN_SETTINGS_TOOLTIP_DESCRIPTION_FONT"] = "Tooltip description font"
L["PPN_SETTINGS_TOOLTIP_DESCRIPTION_SIZE"] = "Tooltip description size"
L["PPN_SETTINGS_FONT_SIZE_DESC"] = "Initially shows the default tooltip text size. Changing it sets a fixed size."
L["PPN_FONT_INHERIT"] = "Inherit existing font"
L["PPN_FONT_FRIZ"] = "Friz Quadrata"
L["PPN_FONT_INTER"] = "Inter Black"
L["PPN_FONT_MORPHEUS"] = "Morpheus"
L["PPN_FONT_NIMROD"] = "Nimrod MT"
L["PPN_FONT_SKURRI"] = "Skurri"
L["PPN_FONT_ARIAL"] = "Arial Narrow"
L["PPN_SETTINGS_FONTS"] = "Fonts"
L["PPN_SETTINGS_FONTS_DESC"] =
    "Add your own fonts. Place a .ttf or .otf file in this addon's Fonts folder, restart the game, then type its filename below to make it selectable in every font dropdown."
L["PPN_SETTINGS_FONT_ADD"] = "Add Custom Font"
L["PPN_SETTINGS_FONT_ADD_DESC"] =
    "Filename (with .ttf or .otf extension) of a font file you've placed in this addon's Fonts folder yourself. Confirm to make it selectable in every font dropdown."
L["PPN_SETTINGS_FONT_SELECT"] = "Your Custom Fonts"
L["PPN_FONT_REMOVE_CUSTOM"] = "Remove"
L["PPN_FONT_REMOVE_CUSTOM_DESC"] =
    "Remove the selected entry from your custom fonts list. Text using it goes back to the existing font."
L["PPN_FONT_INVALID_NAME"] = "Enter only the filename of a .ttf or .otf font."
L["PPN_FONT_NOT_LOADED"] =
    "The font %s could not be loaded. Check that the file is in this addon's Fonts folder, then restart the game."
