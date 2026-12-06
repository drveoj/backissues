# Back Issues

*Dr. Veoj will see you shortly.*

A WoW addon for Classic Era and WoW: Forever. It is the magazine table in the
waiting room of Dr. Veoj's surgery: something trashy to read while you wait
for a battleground queue, a resurrection, or a group that is "just getting one
more".

Status: **scaffold, not yet run in the game.** It loads and runs end to end
against a mock (`Tools/smoke/run.py`), which proves the wiring and nothing
about how it looks.

## What is here

| Path | What it is |
|---|---|
| `Core/Core.lua` | Addon table, saved variables, event dispatcher |
| `Core/Registry.lua` | Where packs register; the page contract |
| `Core/Tokens.lua` | The reader's own character dropped into the copy |
| `Core/Skin.lua` | The surgery's own chrome; replaceable by a host UI |
| `UI/Reader.lua` | The magazine, opened: texture plus live text lines |
| `UI/Rack.lua` | Every issue installed, eight to a screen |
| `UI/Receptionist.lua` | Notices a wait starting and ending |
| `Core/Legacy.lua` | Interim: adopts magazines from Lattice's IFEC packs |
| `Core/Commands.lua` | `/bi` and `/backissues` |
| `Starter/` | The bundled issue. **Generated** by the press; do not edit |
| `Tools/smoke/` | Loads the addon outside the game against a mock |
| `docs/` | The plan, the contract, and the Lattice handover draft |

## Trying it

1. Copy or symlink this folder into the game's `Interface\AddOns\` as `BackIssues`.
2. Log in and type `/bi`. The rack opens with one issue, "Take a Hearth (press test page)".
3. Open it. The art is a texture; the words are live text with your character's name in the standfirst.
4. `/bi seat` then `/bi called` shows the two receptionist notices without needing a queue.
5. `/bi options`, or right-click the minimap button, for the settings.

The development probe that measured live text in the game was removed in
December 2026, its work done; it is in the git history (`Probe/Probe.lua`)
if it is ever needed again.

## Where content comes from

Not from here. Pages are authored as HTML in the sibling repo
`BackIssues-Press` and built into `Starter/` (and later into monthly pack
addons) by `tools/press.py`. See `docs/CONTRACT.md` for what a pack must
provide.
