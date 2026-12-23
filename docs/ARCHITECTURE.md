# Architecture

Detailed technical reference. The mandatory rules are in [AGENTS.md](../AGENTS.md). Everything here was verified against the source on 2026-11-13; if code and this file disagree, the code is right and this file needs fixing.

## Overview

A single WoW addon, `PersonalPlayerNotes`, written in Lua 5.1 on top of Ace3. There is no server, network access, authentication, database or build step beyond packaging.

| Concern | Implementation |
|---------|----------------|
| Addon object | `LibStub("AceAddon-3.0"):NewAddon` with AceConsole, AceEvent, AceHook, AceTimer, AceSerializer |
| Storage | AceDB-3.0 on the SavedVariables `PersonalPlayerNotesDB`, using a shared default profile |
| Options UI | AceConfig-3.0 options tables, shown through the Blizzard Settings panel and through addon-owned AceGUI frames |
| Localization | AceLocale-3.0, `enUS` (default) and `zhCN` |
| Minimap button | LibDataBroker-1.1 and LibDBIcon-1.0 |

## Load order

[PersonalPlayerNotes.toc](../PersonalPlayerNotes.toc) is authoritative:

1. `embeds.xml` — Ace3 libraries (fetched by the packager into `Libs/`; `Libs/` is gitignored and empty in a fresh checkout).
2. `Locales\Locales.xml` — `enUS.lua`, `zhCN.lua`.
3. `PersonalPlayerNotes.lua` — creates the global `PersonalPlayerNotes` addon object; lifecycle, menus, tooltip.
4. `ChangelogManifest.lua` — generated; sets `PersonalPlayerNotes.Changelog`.
5. `PersonalPlayerNotesUtils.lua` — feature detection, metadata getters, migration, dialog helpers, `Print`.
6. `PersonalPlayerNotesConfig.lua` — `PersonalPlayerNotes.defaults`, `PersonalPlayerNotes.options`, accessors.

Each file starts with `local personalPlayerNotes = ...` (the addon folder name passed in by the client).

## Where functionality belongs

| File | Responsibility |
|------|----------------|
| [PersonalPlayerNotes.lua](../PersonalPlayerNotes.lua) | `OnInitialize`, `OnEnable`, `OnDisable`, `LoadConfig`; slash commands; Shitlist migration (`GetOldConfigData`); unit context menus (`DropDownMenuInitialize`, `UnitPopup_ShowMenu`); unit/LFG tooltip lines and alerts (`GameTooltip`, `AddPlayerNoteToTooltip`, `RegisterLFGTooltipHooks`, `AlertDelayTimer`); minimap button (`MiniMapIcon`); `IsRetail`, `IsWoWForever` |
| [PersonalPlayerNotesUtils.lua](../PersonalPlayerNotesUtils.lua) | `HasModern*API` feature detection, `IsSecretUnit`, `OpenBlizzardOptions`, `ParseLegacyPlayerKey`, `SCHEMA_VERSION` and `MigrateSavedVariablesSchema`, `.toc` metadata getters, dialog sizing and `OpenDialog`/`CloseAllDialogs`/`RefreshDialog`, `Print`/`PrintDebug` |
| [PersonalPlayerNotesConfig.lua](../PersonalPlayerNotesConfig.lua) | `defaults`, `options` (`Info`, `Settings`, `Reasons`, `ListedPlayers`), every `Get*`/`Set*` accessor, sound, icon and font management, the icon picker |
| [Locales/](../Locales/) | All user-visible strings as `L["PPN_..."]` |
| [ChangelogManifest.lua](../ChangelogManifest.lua) | Generated from [changelog.txt](../changelog.txt); do not edit |

## Lifecycle

- `OnInitialize` — create the AceDB, register DB callbacks (`OnNewProfile`, `OnProfileChanged`, `OnProfileCopied`, `OnProfileReset` call `LoadConfig`), run `MigrateSavedVariablesSchema`, register the options tables and Blizzard categories, create the minimap icon, register slash commands, try to load the old `Shitlist` addon and migrate its data, then `LoadConfig`.
- `OnEnable` — print the banner, then hook the unit menu and tooltip using feature detection:
  - modern menus (`Menu.ModifyMenu`) → `DropDownMenuInitialize`; otherwise, if `UnitPopup_ShowMenu` exists, `SecureHook` it; otherwise print a debug message;
  - modern tooltips (`TooltipDataProcessor.AddTooltipPostCall`) → unit post call; otherwise `GameTooltip:HookScript("OnTooltipSetUnit")`.
- `LoadConfig` — clears `alert.last` and shows or hides the minimap icon. Called on profile events and when a minimap setting changes.

`OnEnable` also calls `RegisterLFGTooltipHooks` and registers it for `ADDON_LOADED`, because the group finder can load after this addon. Hook registration is feature-detected and idempotent. `OnDisable` hides the addon-owned LFG notes panel; AceHook and AceEvent remove their registered hooks/events when the addon is disabled.

## Slash commands

Registered in `OnInitialize`:

| Command | Effect |
|---------|--------|
| `/ppn`, `/ppnc`, `/ppnchangelog` | `OpenBlizzardOptions()` (the changelog is an inline panel on the Info page) |
| `/ppno`, `/ppnoptions` | Options window (registered through `AceConfig:RegisterOptionsTable`) |
| `/ppnr`, `/ppnreasons` | Reasons window |
| `/ppnp`, `/ppnplayers` | Listed players window |
| `/ppnm`, `/ppnminimap` | `ToggleMiniMapIcon` |
| `/ppndebug` | `ToggleDebug` |

## Data model

Defaults are `PersonalPlayerNotes.defaults.profile` in `PersonalPlayerNotesConfig.lua`:

| Field | Meaning |
|-------|---------|
| `schemaVersion` | Stored schema version (`PersonalPlayerNotes.SCHEMA_VERSION`, currently `3`) |
| `icon`, `minimap` | Minimap button icon path and `{ hide, minimapPos }` |
| `debug` | Debug output on or off |
| `contextMenu` | `{ party, friends, chat }` — where the Add/Edit menu entry appears |
| `lfgNotes` | Whether Group Finder notes are displayed on the active client; defaults to `true` |
| `lfgClassColors` | Whether displayed Group Finder player names use class colors; defaults to `true` |
| `alert` | `{ enabled, delay, sessionOnly, sound, customSounds, newCustomSound, customSoundSelected, last, centerScreen, fadeIn, hold, fadeOut, screenFlash, messageOffsetX, messageOffsetY }` |
| `customIcons`, `newCustomIcon`, `customIconSelected` | User-added icon filenames and their input/selection state |
| `customFonts`, `newCustomFont`, `customFontSelected` | User-added font filenames in `Fonts/` and their input/selection state |
| `reasons` | Array of `{ id, reason, color, alert, sound?, icon? }`; entry 1 is the protected default "None" |
| `listedPlayers` | Array of `{ id, name, realm, reason, description, color, alert, sound?, icon?, centerScreen?, screenFlash? }` |
| `reason`, `listedPlayer` | Scratch "mirror" objects holding the entry currently selected in the options UI |
| `tooltip*Font/Size` | Global unit-tooltip font type and size for reasons and descriptions; `0` stores inherited size while the slider displays the default tooltip text size; Blizzard controls the player name |
| `lfg*Font/Size` | Global LFG-view font type and size for player names, reasons, and descriptions; `0` stores inherited size while the slider displays the default tooltip text size |

Notes that are easy to get wrong:

- The `reason` and `listedPlayer` mirrors are copied onto the stored entry by the setters. `SetListedPlayerRealm`/`SetListedPlayerName` copy every mirror field, so a test or caller must populate the whole mirror first.
- `alert.last` and `alert.newCustomSound`-style fields are runtime or input state stored in the profile.
- A `*Font` value is `"inherit"`, a key from the client language's list in `PersonalPlayerNotesConfig.lua` (`LATIN_FONTS` or `FONTS_BY_LOCALE`, chosen by `GetLocale()`), or a filename from `customFonts`. A key the current client does not offer is shown and rendered as inherited but stays saved. `Fonts/Inter-Black.ttf` ships with the addon as `inter`; the copyright and license link its license requires are in the font's own metadata, so do not strip it.
- A player is identified by the exact `name` and `realm` strings. On WoW: Forever the two input fields are labelled First Name and Last Name instead of Player Name and Realm (`IsWoWForever`); the stored fields stay `name` and `realm`.

### Alert behavior

`GameTooltip` can alert when `alert.enabled` and (`reason.alert` or `listedPlayer.alert`). `alert.last` tracks separate sound and visual cooldowns keyed by name and realm (first and last name on WoW: Forever). A tooltip that plays sound without showing a visual alert does not consume the visual cooldown. With `sessionOnly` each effect can trigger once until `LoadConfig` clears `alert.last`; otherwise `AlertDelayTimer` clears each effect's cooldown after `alert.delay` seconds. A player added from a context menu does not trigger alerts while their editor is opening or open, and no cooldown is consumed. Sound priority: `listedPlayer.sound` > `reason.sound` > `alert.sound`; if the player's own alert is off, the player's sound is ignored. A sound value is a filename in `Sounds/`, `"__inherit__"` is the dropdown placeholder for `nil`, and shipped sounds are listed in `PersonalPlayerNotes.SoundManifest` (currently only `default.mp3`).

When the tooltip unit is the mouseover unit, the same alert can show the player's name with configurable fade-in, hold, and fade-out durations and an independent screen flash. A listed player's `centerScreen` and `screenFlash` each store `true` or `false` for an explicit override; `nil` inherits the matching global option under `alert`.

The alert label uses the top of the Blizzard raid-warning frame when available, with an upper-screen fallback, and applies the profile's `messageOffsetX` and `messageOffsetY` to that anchor. If Edit Mode moves the raid-warning frame, the relative anchor follows it. Preview reuses the label without playing a sound or flashing. On WoW: Forever, the label combines the matched player's stored first and last names; the fields used for matching are unchanged.

### Schema migration

`MigrateSavedVariablesSchema` runs once per login after the DB is created. Version 2 replaced the numeric `alert.sound` with a filename. Version 3 removes the obsolete `alert.raidMarker` setting, including when AceDB already supplied the current schema version as a default. See [ppn-schema-migration](../.github/skills/ppn-schema-migration/SKILL.md) before changing the stored shape. The migration code must not reference `PersonalPlayerNotes.defaults`, because `Tests/test_utils.lua` loads the Utils file alone.

## Options and windows

`PersonalPlayerNotes.options` holds four AceConfig tables: `Info` (commands, about, changelog), `Settings` (Minimap, Context Menu, Group Finder, Tooltip Text, Alert, and Custom tabs), `Reasons` and `ListedPlayers`. The Custom tab is the only place that adds or removes the user's own fonts, icons and sounds; `CustomFilesSection` builds its three sections. Settings uses `childGroups = "tab"` with non-inline top-level groups; nested control rows retain their inline layout. Option `get`/`set` handlers are method names on the addon; generic handlers such as `GetAlert`, `GetContextMenu` use `info[#info]` (the option's key) as the profile field name, so a new option needs a defaults entry and an option table entry with the same key.

The addon opens `Settings`, `Reasons` and `Listed_Players` in its own AceGUI frames (`AceGUIDefaults`, `OpenDialog`) instead of letting AceConfigDialog create bare frames. Window widths come from `DIALOG_WIDTH_UNITS`. `ResizeDialogToContent` fits ScrollFrame-backed windows to their content; tabbed Options retain the available frame height and use AceConfig's internal scrolling without calling ScrollFrame-only methods on the TabGroup. The size constants were tuned in game; do not change them without testing in a client.

AceGUI's raw Frame is anonymous. `AceGUIDefaults(escapeName)` exposes it through an addon-owned global binding and deduplicates that name in Blizzard's `UISpecialFrames`, so Escape runs the frame's existing `OnHide`/`OnClose` path. `OpenDialog` uses the application name; the icon picker uses its own stable name. Close callbacks clear the global binding before releasing the widget, so a pooled frame reused elsewhere is no longer reachable through that binding. Registry names remain stable across reopening and are not removed while Blizzard iterates the registry.

## Client compatibility

Capabilities are detected, not inferred from the flavor: `HasModernMenuAPI`, `HasModernTooltipAPI`, `HasModernSettingsAPI`, `HasModernAddOnAPI`, `HasModernUIReloadAPI`. `IsSecretUnit` detects secret values when the client provides `issecretvalue`. Both menu paths skip secret unit tokens before calling unit APIs and secret names/realms before comparing or parsing them, without offering Add/Edit actions. `GetListedPlayer` also returns `nil` for secret names/realms before string conversion or comparison. The tooltip skips secret unit tokens. The modern menu path registers the tags `MENU_UNIT_PLAYER`, `MENU_UNIT_ENEMY_PLAYER`, `MENU_UNIT_PARTY`, `MENU_UNIT_RAID_PLAYER`, `MENU_UNIT_FRIEND`, `MENU_UNIT_FRIEND_OFFLINE` and `MENU_UNIT_CHAT_ROSTER`; the legacy path hooks `UnitPopup_ShowMenu` and treats the friends and chat toggles as one.

Supported interface numbers are in the TOC (`## Interface: 120105, 16001`, plus Vanilla, TBC and Mists lines). `16001` is WoW: Forever and is preserved by the interface-version workflow.

### Group Finder integration

`FindLFGListedPlayer` rejects secret/missing names before parsing. It uses `NameUtil.SplitPlayerNameIntoParts` when available; the fallback splits at the first hyphen and preserves the complete realm suffix. Realm-based clients' local names use `GetRealmName`. Cross-realm comparisons ignore spaces, hyphens, and periods without rewriting saved names or removing apostrophes. The legacy migration parser is unchanged. Forever strips an optional realm suffix before using the client's surname parser and never supplies a guessed surname.

`GetLFGListedPlayers` reads `C_LFGList.GetSearchResultInfo`, optional `GetSearchResultLeaderInfo`, and optional `GetSearchResultPlayerInfo`. It checks every reported member index without imposing the browser UI's ten-member display limit, deduplicates saved player records, and retains only records with an actual reason or description. `GetLFGNote` ignores empty fields and both the English and current localized default reason. Missing or secret IDs, tables, counts, and names are skipped; no hidden or anonymous queue identities are inferred. The function also returns the matched leader, allowing a lone leader note to omit a redundant name row while a non-leader remains identified.

The premade-group UI used by Retail and Mists Classic provides `LFGListApplicantMember_OnEnter`; its post-hook reads the hovered member through `GetApplicantMemberInfo` only when `GameTooltip` is owned by that member. The `LFGListUtil_SetSearchEntryTooltip` post-hook appends notes for identified listing players. Both use `AddLFGNotesToTooltip`, which adds one gold brand heading, identifies noted members as needed, and places reason and description on separate wrapped rows without empty placeholders. Existing icons and colors are preserved. Unit tooltips continue using `AddPlayerNoteToTooltip` without changing their alert behavior.

The Vanilla-style browser used by Classic Era, TBC Anniversary, and Forever provides `LFGBrowseSearchEntryTooltip_UpdateAndShow`. Its post-hook reuses an addon-owned `GameTooltipTemplate` panel below the browser tooltip, matching the owner's width and effective scale. Forced minimum width plus wrapped rows prevent content from expanding the panel; zero additional padding retains the standard tooltip insets without a leading blank row. Unreadable geometry is skipped. An `OnHide` hook and unmatched-row refreshes hide stale notes. It does not modify Blizzard's custom tooltip or AOTC's separate panel. LFG rendering does not start unit-hover alerts, cooldowns, invitations, or declines. Hooks are selected by availability, not client flavor; unavailable Group Finder modes cannot provide notes.

The default-on `profile.lfgNotes` setting gates all three display callbacks before LFG API lookups. Its Options toggle sits inside the `Group Finder` tab and uses `GetLFGNotes`/`SetLFGNotes`; disabling it immediately hides an open browser notes panel. Hooks stay registered so the setting can be re-enabled without reloading.

The same tab exposes the default-on `profile.lfgClassColors` setting through `GetLFGClassColors`/`SetLFGClassColors`. `GetLFGListedPlayers` returns a third, transient table keyed by saved player records, populated from readable `classFilename` fields in leader/member info. The applicant path uses the second return from `GetApplicantMemberInfo`. `AddLFGNotesToTooltip` uses that table and `RAID_CLASS_COLORS` for name rows only; missing, unknown, or secret classes fall back to white. The gold heading and saved reason/description colors remain unchanged. Changing the option hides stale panel rendering, and the next hover uses the new preference. Class data is never written to SavedVariables.

Research references: Blizzard's [Retail LFG UI](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_GroupFinder/Mainline/LFGList.lua), [Forever browser](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Browse.lua), [Forever name utilities](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua), and [LFG API contracts](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/LFGListInfoDocumentation.lua). The installed [AOTC](https://www.curseforge.com/wow/addons/aotc) version `1.1.0-20261222` (interface `16001`) was also inspected read-only to confirm its hook, name handling, and right-hand panel placement. Real client rendering and coexistence still require in-game verification.

Classic compatibility was checked against the [Era browser](https://github.com/Gethe/wow-ui-source/blob/classic_era/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Browse.lua), [TBC Anniversary browser](https://github.com/Gethe/wow-ui-source/blob/classic_anniversary/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Browse.lua), [Mists premade-group UI](https://github.com/Gethe/wow-ui-source/blob/classic/Interface/AddOns/Blizzard_GroupFinder/Classic/LFGList.lua), their TOC load rules, and each branch's `LFGListInfoDocumentation.lua` contracts. The five-client tests use the interface numbers from this addon's TOC and exercise the available hooks, name matching, deferred loading, toggle behavior, and full reported-roster enumeration. Additional tests cover four noted players among twenty, note-only/reason-only entries, blank-record filtering, panel dimensions, and preserved icons/colors. These are source-contract tests, not in-game rendering tests.

## Test architecture

Tests are plain Lua 5.1 run from the repository root; there is no framework and no WoW client.

| File | Covers |
|------|--------|
| [Tests/test_utils.lua](../Tests/test_utils.lua) | `PersonalPlayerNotesUtils.lua` loaded on its own (feature detection, metadata getters, schema migration, `OpenBlizzardOptions`, `Print`) |
| [Tests/test_config.lua](../Tests/test_config.lua) | Defaults shape and all reasons, listed players, alert, sound and icon accessors; WoW: Forever labels |
| [Tests/test_main.lua](../Tests/test_main.lua) | `GetOldConfigData`, unit/LFG tooltip rendering and lifecycle, LFG identity matching, minimap clicks, both unit-menu handlers, `IsRetail` |
| [Tests/support/bootstrap.lua](../Tests/support/bootstrap.lua) | Not a test: `loadAddon()` loads the three addon files in TOC order against stubbed `LibStub`, `C_AddOns`, `tinsert`, `tremove` |

The handlers `GameTooltip`, `MiniMapIcon`, `DropDownMenuInitialize` and `UnitPopup_ShowMenu` are exercised with small fake UI objects, because the client calls them with the real UI object as `self`. The real Blizzard rendering and real AceGUI widget creation (`AceGUIDefaults`, stubbed in the tests) are not tested. Add tests only for isolable logic.

`.luacheckrc` scopes the globals the tests mutate to `files["Tests/"]`; add test-only globals there, not to the project-wide lists.

## Tooling

| Tool | Role |
|------|------|
| [Tools/dev.ps1](../Tools/dev.ps1) | Windows pipeline: StyLua (writes), Luacheck, tests, TOC validation, changelog check, packager dry run. Refuses to run outside `master`. |
| [Tools/validate-toc.lua](../Tools/validate-toc.lua) | Required TOC fields, `@project-version@` placeholder, plausible interface numbers, referenced files exist, no duplicates |
| [Tools/generate-changelog-manifest.lua](../Tools/generate-changelog-manifest.lua) | Writes or (`--check`) verifies `ChangelogManifest.lua` |
| [Tools/Install-LocalAddon.ps1](../Tools/Install-LocalAddon.ps1) | Links the checkout into WoW AddOns folders and fetches `Libs/` (uses `git svn`/`git clone`) |
| [Makefile](../Makefile) | Same checks for environments with `make`; not available on the verified Windows machine |

## Packaging

[.pkgmeta](../.pkgmeta) sets `package-as: PersonalPlayerNotes`, uses `changelog.txt` as a plain-text manual changelog, lists the Ace3 externals and excludes dev files (`.github`, `.vscode`, `Tests`, `Tools`, `Makefile`, `docs`, `AGENTS.md`, screenshots). The packager substitutes the git tag for `@project-version@`. For publishing, see [RELEASING.md](RELEASING.md).
