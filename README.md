# LootBoard

[![CI](https://github.com/Kdcargill/LootBoard/actions/workflows/ci.yml/badge.svg)](https://github.com/Kdcargill/LootBoard/actions/workflows/ci.yml)
[![CurseForge](https://img.shields.io/badge/CurseForge-LootBoard-F16436?logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/lootboard)

A loot roll addon for **World of Warcraft: Forever**. One small window shows every item your group is rolling on, lets you roll, and shows who rolled what.

<p align="center">
  <img src="screenshots/windows.png" alt="Left: the roll window with Need, Greed and Pass under each item. Right: the list of rolls." width="610">
</p>

*Preview drawn from the addon's own code, with made-up rolls.*

## What it does
- **One window for all rolls.** Every item your group can roll on, with a bar for the time left. It keeps its size and scrolls, or fits its height to the items if you switch that on. Click an item to make it small or expand it, or use the + and - buttons at the top for all of them.
- **Roll right there.** Need, Greed and Pass sit under each item, in place of the game's own roll windows. A button is gray when you can't pick it, and pointing at it says why. Once you choose, the item goes to the bottom, so what still needs a choice stays at the top. Or switch on **Oldest item at the top**, and every item keeps its place. If the item binds to you, a small box above the window asks if you are sure. LootBoard never rolls by itself.
- **Everyone's roll.** Name in class color, class icon, what they chose, and their number. The game gives the numbers when the roll ends. The winner gets a check mark. Point at an item to see who is still choosing, or at its icon for its stats.
- **List of rolls.** `/lootboard` opens every roll of this session, with who won.
- **Options.** Which items and places count, size, how long items stay, sounds, a chat line with the winner, whether everyone's roll shows only while your mouse is on an item, and whether things move smoothly.
- **Test mode.** Made-up rolls, to place the window without a group.

It uses EllesmereUI's accent color and font if you have it, and works without it. EllesmereUI's own loot roll list should stay off, or you'll see two windows.

## Commands
| Type | What it does |
|---|---|
| `/lootboard` | Opens or closes the list of this session's rolls |
| `/lootboard options` | The options, same as a left-click on the dice at the minimap |
| `/lootboard test` | Test mode on or off |
| `/lootboard time 10` | Seconds a finished roll stays |
| `/lootboard size 100` | Window size in percent |
| `/lootboard reset` | Back to the first position and size |

## Options
<img src="screenshots/options.png" alt="The three pages of the options" width="560">

**To get the game's own roll windows back,** switch off **Roll in this window** and type `/reload`.

## Install
**Easiest:** install LootBoard from [CurseForge](https://www.curseforge.com/wow/addons/lootboard) with the CurseForge app, which also keeps it up to date.

**By hand:**
1. Click **Code > Download ZIP** and unzip it.
2. Rename the folder to `LootBoard` and put it in `World of Warcraft\_forever_\Interface\AddOns\`, so you have `AddOns\LootBoard\LootBoard.toc`.
3. Restart the game.

## Known limitations
- Built for WoW: Forever (Interface 16001). Other clients are untested.
- The game forgets its loot history when you log out, so the list has only this session's rolls.
- Rolling from the window and the animations are new and have only been tested against a pretend game so far.

## Bugs and ideas
Open an [issue](https://github.com/Kdcargill/LootBoard/issues/new/choose). For a Lua error, include the text from BugSack.

## License
Copyright (c) 2026 Kdcargill. All rights reserved. See [LICENSE](LICENSE).
