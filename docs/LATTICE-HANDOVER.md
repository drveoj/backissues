# Lattice handover (DRAFT)

**Not ready to act on.** This becomes the instruction set for the Lattice
session once Back Issues has been run in the game and its API (`CONTRACT.md`)
is fixed. Until then it is a list of where the work is.

## The goal

Lattice stops reading magazines itself. When Back Issues is installed, IFEC's
Gossip tab lists the Back Issues catalogue and opens the Back Issues reader.
When it is not installed, the Gossip tab says where to get it.

## Where the gossip lives in Lattice today

Repo: `drveoj/Lattice` (`E:\src\veoj\Lattice`).

| File | What is there | What happens to it |
|---|---|---|
| `Modules/IFEC/Reader.lua` | The whole magazine reader | Removed, with its line in `Lattice.toc` |
| `Modules/IFEC/Registry.lua` | `itemOk`: the `kind == "gossip"` branch requiring `pages` | Gossip items are forwarded to `BackIssues.Register` and not kept |
| `Modules/IFEC/Library.lua` | The "Gossip" tab, the gossip row colour, the click that opens the reader | Lists `BackIssues.Items()`, opens with `BackIssues.Open(key)` |
| `Modules/IFEC/Content.lua` | Rules keeping gossip out of the queue, the picks and resume | Removed once no gossip item reaches the catalogue |
| `Core/Config.lua` | `readerScale`, the page-size setting | Removed, or forwarded to `BackIssuesDB.readerScale` |
| `Locale/enUS.lua` | `L.reader.*` strings | Removed |
| `Tools/content.py` | `collect_magazines`, `sync_magazines`, the gossip block in `write_content` | Removed; the press builds magazines now |

## Things Lattice should do for Back Issues

- Call `BackIssues.SetHost(frame)` with the frame IFEC keeps outside
  `UIParent`, so the reader works at altitude with the interface hidden.
- Call `BackIssues.SetSkin({...})` to give the reader glass panels.
- Add `BackIssues` to `## OptionalDeps` in `Lattice.toc`.

## Open questions to settle first

- **Bookmarks.** IFEC stores the page reached through `Content:Remember`,
  keyed `packId:itemId`. Back Issues keys legacy issues
  `legacy:packId:itemId`. Decide whether to migrate once or let them reset.
- **The four existing issues** in `Lattice_IFEC_Vanilla` (Gear & Grimoire,
  Hey There!, The Lion's Tongue, The Orgrimmar Ogler). Either they stay in the
  season pack and are forwarded, or they move to a Back Issues pack and the
  season pack drops them.
- **When this lands,** `Core/Legacy.lua` in Back Issues is deleted.
