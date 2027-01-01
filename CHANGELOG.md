# Changelog

All notable changes to LootBoard. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.17.0] - 2027-01-01

The same addon files as 0.17.0-beta.1, so the game shows that version.

### Added
- **Oldest item at the top**, a new option on the page Roll Window, off at the start. Items stay in the order they dropped: new ones come in below, and an item you chose for keeps its place instead of going to the bottom.

## [0.16.0] - 2026-12-28

### Added
- **Only as tall as the items**, a new option on the page Roll Window, off at the start. The roll window grows and shrinks with what is in it, so there is no empty space. **Height** is then the most it gets, and what doesn't fit scrolls. It goes well with **Rolls only under the mouse**.

## [0.15.0] - 2026-12-28

The same addon files as 0.15.0-beta.1, so the game shows that version.

### Added
- **Rolls only under the mouse**, a new option on the page Roll Window, off at the start. Every item stays small and shows everyone's roll only while your mouse is on it. Click an item to keep it open. Need, Greed and Pass always stay in view.

## [0.14.0] - 2026-12-27

The same addon files as 0.14.0-beta.3, so the game shows that version.

### Added
- Expand all (+) and Collapse all (-) buttons next to the close button, in the roll window and in the list of rolls.

### Changed
- When you choose Need or Greed for an item that binds, the game's question comes in a small box right above the LootBoard window instead of the middle of the screen. Without room above, it comes under the window. In test mode an epic asks too, so you can see it.
- Items you still have to choose for stand at the top of the roll window. Once you pick Need, Greed or Pass, the item goes to the bottom. A new drop goes above the items you already chose for.
- In test mode the roll window's title says only "Test mode", to make room for the buttons. A window narrower than 230 leaves out the number of items.

## [0.13.0] - 2026-12-26

The first full version, and the first on CurseForge. The same addon files as 0.13.0-beta.1. LootBoard takes the place of the game's own roll windows. To get those back, switch off **Roll in this window** in the options and type `/reload`.

### Changed
- The addon is called LootBoard now, because CurseForge already has an addon named Roll Call. The command is `/lootboard`.

## [0.12.4] - 2026-12-26

### Changed
- The close buttons have a thin box like the Need, Greed and Pass buttons. It turns red under the mouse.

## [0.12.0] - 2026-12-26

### Changed
- The winner has a check mark behind their name, instead of a line under the item's name.
- Items take up less room: each one is a single line now. A small item shows the winner's name at its right end.

## [0.11.0] - 2026-12-26

The first version on GitHub.

### Added
- One window with every item your group rolls on: the time left, and everyone's roll with their class, their choice and their number.
- Need, Greed and Pass buttons in that window, in place of the game's own roll windows.
- A list of this session's rolls (`/lootboard`).
- Options, a dice at the minimap, and a test mode with made-up rolls.
- Smooth animations: items open up, slide, fade and scroll instead of jumping. They can be switched off.
