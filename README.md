# Back Issues

*Dr. Veoj will see you shortly.*

An addon for **WoW: Forever**. Every waiting room has a table of magazines
nobody admits to reading; this one is in Dr. Veoj's surgery. Something
trashy to read while you wait for a battleground, a resurrection, or a group
that is "just getting one more".

## What it does

- **The rack.** `/bi`, or the minimap button, opens a pile of dog-eared
  magazines with the one you read last on top. Pick one up, turn the pages,
  put it back; it keeps your place. "Carry on where I left off" opens it at
  that page.
- **Brainda, the receptionist.** She notices when you're kept waiting (a
  battleground queue, dying, waiting for a group, stepping away) and offers
  you something to read. When you're called she takes it off you and keeps
  your page. Which waits she notices is up to you.
- **Seven issues in the starter pile:** Take a Hearth, Rez Me Up!, What
  Mount?, the Questionable Journal, Puzzle Corner, Hearsay! and Highborne.
- **They know who's reading.** Your name, class and home town turn up in the
  stories.
- **With Lattice** (optional): its in-flight console has a button that opens
  the rack and folds down out of the way while you read, the magazine is put
  away on landing, and the rack stays on screen over Lattice's Zen.

## Commands

| Command | What it does |
|---|---|
| `/bi` | Open or close the rack |
| `/bi options` | Settings (or right-click the minimap button) |
| `/bi notes` | What's new |
| `/bi greet` | The line in chat at login, on or off |
| `/bi minimap` | Show or hide the minimap button |
| `/bi seat`, `/bi called` | Show Brainda's two notices without a real wait |

`/bi help` lists the rest.

Help, bugs and suggestions: **discord.gg/drveoj**.

## For developers

### Where things are

| Path | What it is |
|---|---|
| `Core/Core.lua` | Addon table, saved variables, events, the hooks for a host UI |
| `Core/Registry.lua` | Where packs register; the page contract is checked here |
| `Core/Tokens.lua` | The reader's own character, dropped into the copy |
| `Core/Skin.lua` | The surgery's chrome and fonts |
| `Core/Commands.lua` | `/bi` and `/backissues` |
| `Core/Changelog.lua` | Release notes; the in-game What's new and `CHANGELOG.md` come from it |
| `UI/Rack.lua` | The rack (see `docs/RACK.md`) |
| `UI/Reader.lua` | A magazine, opened: the page as a texture, the words as live text |
| `UI/Grid.lua` | Crossword grids you write in |
| `UI/Receptionist.lua` | Brainda: notices a wait starting and ending |
| `UI/Welcome.lua` | The first-run welcome and the What's new notice |
| `UI/Options.lua` | Settings |
| `UI/Launcher.lua` | The minimap button (and a LibDataBroker launcher, if one is loaded) |
| `Starter/` | The bundled issues. **Generated** by the press; do not edit |
| `Tools/smoke/` | Runs the addon outside the game against a mock |
| `docs/` | The plan, the pack contract, the rack's rules, the Lattice handover |

### Testing

    python Tools/smoke/run.py

Loads the whole addon against a mock of the game's API and walks it through
the rack, the reader, Brainda and the Lattice hooks. It has to end with
`ALL CHECKS PASSED` and `ERRORS 0`. The mock has no real layout, so how
things look is only checked in the game.

### Where the magazines come from

Not from here. Pages are written and laid out in a separate repo,
`BackIssues-Press`, and built into `Starter/` by its press. What a pack has
to provide, and the API a host UI can call (`BackIssues.Toggle`, `Close`,
`IsOpen`, `Reserve` and the rest), is in `docs/CONTRACT.md`.
