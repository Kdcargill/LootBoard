# RollCall

[![CI](https://github.com/Kdcargill/RollCall/actions/workflows/ci.yml/badge.svg)](https://github.com/Kdcargill/RollCall/actions/workflows/ci.yml)

A loot roll addon for **World of Warcraft: Forever**. One small window shows every item your group is rolling on, lets you roll, and shows who rolled what.

<p align="center">
  <img src="screenshots/windows.png" alt="Left: the roll window with Need, Greed and Pass under each item. Right: the list of rolls." width="610">
</p>

*Preview drawn from the addon's own code, with made-up rolls.*

## What it does
- **One window for all rolls.** Every item your group can roll on, with a bar for the time left. It keeps its size and scrolls. Click an item to make it small or expand it.
- **Roll right there.** Need, Greed and Pass sit under each item, in place of the game's own roll windows. A button is gray when you can't pick it, and pointing at it says why. RollCall never rolls by itself.
- **Everyone's roll.** Name in class color, class icon, what they chose, and their number. The game gives the numbers when the roll ends. The winner gets a check mark. Point at an item to see who is still choosing, or at its icon for its stats.
- **List of rolls.** `/rollcall` opens every roll of this session, with who won.
- **Options.** Which items and places count, size, how long items stay, sounds, a chat line with the winner, and whether things move smoothly.
- **Test mode.** Made-up rolls, to place the window without a group.

It uses EllesmereUI's accent color and font if you have it, and works without it. EllesmereUI's own loot roll list should stay off, or you'll see two windows.

## Commands
| Type | What it does |
|---|---|
| `/rollcall` | Opens or closes the list of this session's rolls |
| `/rollcall options` | The options, same as a left-click on the dice at the minimap |
| `/rollcall test` | Test mode on or off |
| `/rollcall time 10` | Seconds a finished roll stays |
| `/rollcall size 100` | Window size in percent |
| `/rollcall reset` | Back to the first position and size |

## Options
<img src="screenshots/options.png" alt="The three pages of the options" width="560">

**To get the game's own roll windows back,** switch off **Roll in this window** and type `/reload`.

## Install
1. Click **Code > Download ZIP** and unzip it.
2. Rename the folder to `RollCall` and put it in `World of Warcraft\_forever_\Interface\AddOns\`, so you have `AddOns\RollCall\RollCall.toc`.
3. Restart the game.

## Known limitations
- Built for WoW: Forever (Interface 16001). Other clients are untested.
- The game forgets its loot history when you log out, so the list has only this session's rolls.
- Rolling from the window and the animations are new and have only been tested against a pretend game so far.

## Bugs and ideas
Open an [issue](https://github.com/Kdcargill/RollCall/issues/new/choose). For a Lua error, include the text from BugSack.

## License
Copyright (c) 2026 Kdcargill. All rights reserved. See [LICENSE](LICENSE).
