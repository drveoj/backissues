# Lattice handover

The plan for Lattice's IFEC and Back Issues, agreed with Joe on 9 December
2026. **Done, 9 December 2026** (Joe: "lattice fixes are done, go ahead"),
in all three repos, committed and not yet released. What was done differs
from the table below in three places:

- **No `SetHost`.** Back Issues' windows ignore UIParent's alpha (for
  Lattice's zen, `B.AboveFades`), so they already show over the interface
  IFEC hides in flight. Hosting them under IFEC's holder would add nothing.
- **Reading counts as being at the keyboard.** Lattice's fader asks
  `BackIssues.IsOpen()` (new), so zen does not come up behind a page.
- **The tooltip guard** in flight lets a frame that ignores its parent's
  alpha raise a tooltip, so the rack's hover cards still speak.

Lattice-Packs could not be rebuilt here (no ffmpeg on PATH): `pack.json`
lost its magazines and the generated `Content.lua`, `.toc` and
`CREDITS.txt` were edited to match what `Tools/content.py` now writes.

## The goal

Lattice stops publishing and reading magazines, and the Gossip feature goes
entirely. In its place IFEC has **one simple button that opens Back Issues**
(the rack). It is not an integration: no tab, no listing, no catalogue in
IFEC (Joe: "A simple button to backissues is best, don't try and
'integrate' as a gossip tab"). Without Back Issues installed, the button is
not shown.

One coordinated release: Lattice (drops Gossip, adds the button), Lattice-
Packs (season packs lose their gossip items), Back Issues 1.1.

## Decided

- **A button, not a tab.** It calls `BackIssues.Toggle()`.
- **No Back Issues, no button.**
- **The reader keeps the waiting-room look.** Lattice does not call
  `BackIssues.SetSkin`.
- **Lattice's four old magazines go** (Gear & Grimoire, Hey There!, The
  Lion's Tongue, The Orgrimmar Ogler): "ugly and defunct" (Joe). No
  bookmarks to migrate.
- **Flights stay IFEC's.** Back Issues never watches flight paths, with or
  without Lattice (Joe, 6 December). IFEC puts the magazine away on landing.

## What Lattice does

| Where | Change |
|---|---|
| `Lattice.toc` | `BackIssues` in `## OptionalDeps` |
| The IFEC console header | A button (the chrome's hit target, like the library control) shown when `BackIssues` exists; click: `BackIssues.Toggle()` |
| IFEC start-up | `BackIssues.SetHost(frame)` with the frame IFEC keeps outside `UIParent`, so the rack and reader show with the interface hidden in flight |
| IFEC landing | `local title, page = BackIssues.Close()`; if a title came back, IFEC may say "Place kept: <title>, page <page>" in its own style |
| `Modules/IFEC/Reader.lua` | Deleted, with its line in the .toc |
| `Modules/IFEC/Library.lua` | The Gossip tab, its row colour and the click that opened the reader: removed |
| `Modules/IFEC/Registry.lua` | `itemOk` no longer accepts `kind == "gossip"`; such items are ignored |
| `Modules/IFEC/Content.lua` | The rules keeping gossip out of the queue, picks and resume: removed |
| `Core/Config.lua` | `readerScale` removed (Back Issues has its own) |
| `Locale/enUS.lua` | `L.reader.*` removed |
| `Tools/content.py` | `collect_magazines`, `sync_magazines` and the gossip block in `write_content` removed |

Lattice-Packs: the season packs drop their `type = "gossip"` items and the
page textures behind them.

## What Back Issues offers (done, in 1.1)

See `CONTRACT.md`, "For a host UI": `Toggle()`, `SetHost(frame)`, and, added
for landing, `Close()` (returns the title and page it put away) and
`Place()`. `Core/Legacy.lua`, which copied Lattice's magazines onto the
rack, is already gone.
