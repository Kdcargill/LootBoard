# Contributing to LootBoard

Bug reports and ideas are welcome as issues. LootBoard is not open source (see `LICENSE`), so please open an issue before you put work into a pull request.

## Checks
Every push and pull request runs these on GitHub:

```
luacheck .
pip install lupa
python -I tests/test_lootboard.py
```

`tests/test_lootboard.py` runs the real addon under Lua 5.1 against a pretend game. Add a test there for new behaviour. `python -I tests/preview.py <folder>` draws the windows as web pages; put a font (`font.ttf`) and the roll icons (`rolls.png`) in that folder first.

## Style
- Plain Lua 5.1, one feature per file, four-space indent (see `.editorconfig`).
- Every file gets the addon's private table with `local _, ns = ...`. Don't add globals: saved settings live in `LootBoardDB`.
- Words people see are plain English.

## Files
| File | What |
|---|---|
| `LootBoard.toc` | Load file for WoW Forever (`## Interface: 16001`) |
| `Style.lua` | The look: colors, fonts, borders, item lines, roll rows, and the steps of the animations |
| `Rolls.lua` | Reads the game's loot history, matches it with the rolls you can take part in, and keeps the settings |
| `Window.lua` | The roll window |
| `History.lua` | The list of this session's rolls |
| `Options.lua` | The options |
| `Minimap.lua` | The dice at the minimap and in the addon menu |
| `Commands.lua` | Slash commands and the test mode |

## Releases
A tag like `v0.11.0` or `v0.12.0-beta.1` makes a GitHub release with the zip. First set the same version in `LootBoard.toc` and fill in its section in `CHANGELOG.md`; the release stops otherwise. Nothing is uploaded to CurseForge.
