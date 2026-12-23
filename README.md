[![CI](https://github.com/Limmek/PersonalPlayerNotes/actions/workflows/ci.yml/badge.svg)](https://github.com/Limmek/PersonalPlayerNotes/actions/workflows/ci.yml)
[![Interface versions](https://github.com/Limmek/PersonalPlayerNotes/actions/workflows/interface-version.yml/badge.svg)](https://github.com/Limmek/PersonalPlayerNotes/actions/workflows/interface-version.yml)
[![Release](https://github.com/Limmek/PersonalPlayerNotes/actions/workflows/release.yml/badge.svg)](https://github.com/Limmek/PersonalPlayerNotes/actions/workflows/release.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

# Personal Player Notes

**Remember who they are.**

Keep private reminders about players you meet. Add an optional note or color-coded reason for your own reference, then see it in their tooltip the next time you meet. Your information remains local to your computer and is never shared.

![Tooltip preview](Images/tooltip.png)

**Download**: [CurseForge](https://www.curseforge.com/wow/addons/personal-player-notes) · [GitHub Releases](https://github.com/Limmek/PersonalPlayerNotes/releases)

## Features

- **Remember players** — save a personal note, choose a reason, or use both; each is optional.
- **See it at a glance** — your notes and color-coded reasons appear when you hover over a player.
- **Check Group Finder players** — see saved notes for identified applicants, group leaders, and members while browsing supported Group Finder tooltips across all supported WoW clients.
- **Organize your list** — create your own reasons, such as "Met in a dungeon", "Helpful player", "Crafter", or "Alchemy".
- **Add an icon** — pick an icon for a reason or an individual player from a searchable picker, shown next to it in the tooltip; you can also add your own icon image files, which always appear first in the picker.
- **Know when they are nearby** — show a message, play a sound, or flash the screen when you hover over a listed player.
- **Choose how alerts repeat** — get an alert once per session, or let it repeat after a delay.
- **Make alerts recognisable** — choose different sounds for your whole list, a reason, or an individual player; you can also add your own sound files.
- **Add players quickly** — right-click players from unit frames, chat links, and other supported places to add or edit them.
- **Easy access** — use the minimap button or slash commands to open your settings, reasons, and player list.
- **Use separate lists if you want** — keep different lists for different characters, or share one across them.
- **Keep your data private** — your notes and settings stay on your computer; nothing is sent anywhere.

## Supported WoW clients

| Client | Version |
|--------|---------|
| Retail | <img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/Limmek/PersonalPlayerNotes/master/.github/badges/retail.json" alt="Retail"> |
| WoW: Forever | <img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/Limmek/PersonalPlayerNotes/master/.github/badges/forever.json" alt="WoW Forever"> |
| Classic Era (incl. Hardcore, SoM, SoD) | <img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/Limmek/PersonalPlayerNotes/master/.github/badges/vanilla.json" alt="Classic Era"> |
| Burning Crusade Classic (Anniversary) | <img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/Limmek/PersonalPlayerNotes/master/.github/badges/tbc.json" alt="TBC Anniversary"> |
| Mists of Pandaria Classic | <img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/Limmek/PersonalPlayerNotes/master/.github/badges/mists.json" alt="Mists Classic"> |
| Cataclysm Classic | Retired by Blizzard — all realms moved to Mists of Pandaria Classic on 2025-07-01 |

## Installation

### Via addon manager (recommended)

Install through the [CurseForge App](https://www.curseforge.com/download/app) or [WowUp](https://wowup.io/) (or any other addon manager that supports CurseForge). Search for **Personal Player Notes** and click Install.

### Manual installation

1. Download the latest zip from [GitHub Releases](https://github.com/Limmek/PersonalPlayerNotes/releases) or [CurseForge](https://www.curseforge.com/wow/addons/personal-player-notes).
2. Extract the zip into your WoW `Interface/AddOns/` folder. The zip already contains the `PersonalPlayerNotes/` folder — for WoW: Forever, use `World of Warcraft/<flavor>/Interface/AddOns/PersonalPlayerNotes/`.
3. Start or reload the game (`/reload`) and enable the addon on the character-select AddOns screen.

> **Migrating from the old Shitlist addon?** Keep Shitlist installed for one login after installing Personal Player Notes — it will offer to migrate your reasons and players automatically, after which Shitlist can safely be removed.

## Commands

| Command | Effect |
|---------|--------|
| `/ppn` | Open the Blizzard AddOns options page for this addon |
| `/ppno` or `/ppnoptions` | Open the general settings |
| `/ppnr` or `/ppnreasons` | Manage reasons (categories) |
| `/ppnp` or `/ppnplayers` | Manage listed players |
| `/ppnm` or `/ppnminimap` | Toggle the minimap button |
| `/ppndebug` | Toggle debug output |

## Options

The Options window (`/ppno`) groups settings into six tabs: **Minimap**, **Context Menu**, **Group Finder**, **Tooltip Text**, **Alert**, and **Custom**. Existing settings and saved values are unchanged.

Under **Options > Tooltip Text**, choose font types and sizes for reasons and descriptions in the unit tooltip. **Options > Group Finder** has separate font settings for player names, reasons, and descriptions in the LFG view. The unit tooltip's player name remains controlled by Blizzard. Size sliders initially show the default tooltip text size; changing a slider sets a fixed size. These settings apply globally, not per reason or listed player.

The font lists contain the game's own fonts for your client language, plus the included Inter Black (not on Korean and Chinese clients, because it lacks those characters). To use your own, place a `.ttf` or `.otf` file in this addon's `Fonts/` folder, restart the game, and add its filename under **Options > Custom**. It then appears in every font list, including Group Finder. If a font file cannot be loaded, the text keeps its existing font. Keep a copy of your font files, because an addon manager may remove them when it updates the addon.

Press **Esc** to close the addon's separate windows, including the icon picker.

## Minimap shortcuts

The minimap button also responds directly to clicks (hover it in-game for the same list):

| Click | Effect |
|-------|--------|
| Left-click | Open the general settings |
| Right-click | Open the Blizzard AddOns options page |
| Shift + Left-click | Manage reasons (categories) |
| Ctrl + Left-click | Manage listed players |

## Group Finder notes

Group Finder notes are enabled by default. Use **Show Group Finder notes** in **Options > Group Finder** (`/ppno`) to turn them on or off on any supported client. Changes take effect without reloading; turning them off also hides an open notes panel.

**Class-colored player names**, in the same tab, is enabled by default and colors displayed player names using their class. Turn it off for white names. Missing or restricted class information also falls back to white; reason and description colors are unchanged.

On Retail and Mists of Pandaria Classic, saved reasons and notes appear in the existing tooltip when you hover over a premade-group applicant or listing. This includes Mythic+ groups on Retail and raid groups where the client exposes them. A listing shows notes for its leader and any members whose names the client makes available. Applicants are checked individually, including members applying together.

In the Vanilla-style browser used by Classic Era, TBC Anniversary, and WoW: Forever, notes appear in a separate panel below the Group Finder's group tooltip. It matches the original tooltip's width and scale, with a gold **Personal Player Notes** heading and separate reason and description rows. Multiple noted players have individual name blocks; empty fields are omitted. This leaves Blizzard's tooltip unchanged and keeps the normal right-hand position available for addons such as AOTC. Matching uses the player's name and realm, or first name and surname on Forever.

All reported members are checked in both dungeon and raid groups, including positions after the first ten. Only players with an actual saved reason or description are shown: if four members of a twenty-player group have notes, only those four appear. A listed player with just the default reason and an empty description is omitted. Available Group Finder modes and readable member names depend on the client and game mode; missing or restricted names are skipped, not guessed. This does not reveal the identities of people waiting in automatic Dungeon Finder or Raid Finder queues, does not automatically reject anyone, and does not trigger the nearby-player sound or visual alerts.

## Player alerts

Alerts trigger when you hover over a listed player with alerts enabled on the player or their reason. The message shows their name in the raid-warning area, including both first and last names on WoW: Forever. In **Options > Alert** (`/ppno`), set the global defaults for **Alert message** and **Screen flash**, adjust the message's fade-in, hold, and fade-out times, and choose whether alerts repeat after a cooldown or fire once per session.

Use **Message X**, **Message Y**, and **Preview** to adjust the position without moving Blizzard's raid warnings. Both values default to `0`. Where Blizzard Edit Mode can move the Raid Warning frame, the addon message follows it, plus any offsets you set.

In **Listed Players**, select a player and set **Alert message** and **Screen flash** independently to **Use global setting**, **On**, or **Off**. An explicit choice overrides only that setting for the selected player. Sound and the main alert and cooldown rules are unchanged.

Alert sounds resolve in priority order:

```
Player's own sound override
        ↓ (falls back to)
Player's reason's sound override
        ↓ (falls back to)
Global alert sound
```

Any of the three levels can use one of the built-in sounds, or your own custom `.mp3`/`.ogg` file: place it in this addon's `Sounds/` folder, restart the game, and add its filename under **Options > Custom**. Removing a custom sound there returns every alert that used it to the default sound.

Built-in sounds are intentionally hardcoded in the addon (starting with `default.mp3`) so standard entries cannot disappear from settings. If more built-in sounds are added in a future release, they are added in code as additional hardcoded entries.

## Reasons

Reasons are reusable categories (e.g. "Met in a dungeon", "Helpful player", "Crafter", or "Alchemy"). To create one, type a new name in the **Reason** field and confirm it. This works even when **None** is selected and does not change the **None** entry. Each reason has its own:

- Name and tooltip color (optional)
- Icon, shown next to the reason in the tooltip (optional)
- Alert on/off toggle
- Alert sound override (optional)

Listed players can also set their own icon and override the sound of their reason (or the global default) individually — color, icon, and sound are all optional for both reasons and listed players.

You can add your own icons under **Options > Custom** by dropping an image file (`.blp`, `.jpg`/`.jpeg`, `.png`, or `.tga`, with power-of-two dimensions e.g. 32x32 or 64x64) into this addon's `Images/` folder, restarting the game, and registering its filename — custom icons always appear first in the icon picker, ahead of the game's own icons.

A reason is entirely optional — a listed player with no reason assigned just shows their note, with no color or alert sound override.

## Profiles

Settings, reasons, and listed players are all stored per-profile via Ace3's standard profile system — use a separate profile per character, or share one profile across every character on your account. Profiles can be copied, reset, or deleted from the general settings.

## Data storage

All data is stored locally in the `PersonalPlayerNotesDB` SavedVariables file, which contains your reasons, player notes, and settings. The addon has no sharing, publishing, or communication feature, and nothing is sent externally.

## License

[MIT](LICENSE). The included [Inter](https://github.com/rsms/inter) font is copyright The Inter Project Authors and licensed under the [SIL Open Font License 1.1](https://openfontlicense.org).

---

Contributing? See [.github/CONTRIBUTING.md](.github/CONTRIBUTING.md).

<p align="center"><strong>Personal Player Notes</strong> — Remember who they are.</p>
