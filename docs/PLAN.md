# Plan

Agreed 5 December 2026.

## What this is

The gossip magazines from Lattice's IFEC, taken out and made their own addon.
The fiction: the waiting room of Dr. Veoj's surgery, where you read something
trashy because pain is coming and you cannot hurry it. IFEC owns one wait, the
flight path. Back Issues owns the others.

## Decisions

- **Name:** Back Issues. Tagline: "Dr. Veoj will see you shortly."
- **Standalone**, with Lattice as an optional dependency, never the reverse.
- **No flight paths, even without Lattice** (Joe, 6 December). IFEC keeps
  the flight with its music and podcasts; only the magazines move here.
- **Pages are baked art plus live text.** Layout is done at build time in a
  browser; the game only places lines. See `CONTRACT.md`.
- **English only.** So any story may use the reader's character.
- **One pack addon per month** (a "pile").
- **Art:** Midjourney for generated art, in-game screenshots for reader photos.
- **Formats persist, titles are disposable.** A format (rag, consumer test,
  geographic, enthusiast, homes and lifestyle, trade journal, wildcards) is a
  reusable kit. A title is one joke on top and usually gets one issue. The rag
  is the exception that recurs.
- **Donors.** Every issue is tagged with who left it in the waiting room. The
  staff are Dr. Veoj's undead assistants. The receptionist is Brainda.
- **The monthly pile:** two rags, one consumer test, one highbrow, one wildcard.

## Phases

1. **Probes.** In the game, on Forever (Era later, if ever). Done for text
   fidelity and rotation (see Known gaps). Wait events are settled from
   evidence, not a fresh event run:
   - All 16 events the probe watches register on Forever (its
     `unknownEvents` list came back empty), and `GROUP_ROSTER_UPDATE` fired
     in the log. A death raised Brainda's notice.
   - Tintean (`E:\src\joev\tintean\addon`, Forever-only) registers
     `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`, `RESURRECT_REQUEST`,
     `GROUP_ROSTER_UPDATE`, `ENCOUNTER_*` and `PVP_MATCH_COMPLETE`, and has
     recorded real party moments on Forever. Its notes: `PLAYER_ALIVE` also
     fires on becoming a ghost, and `ALIVE`/`UNGHOST` come in either order on
     a corpse run (`Moments/Events.lua`). Brainda's detector re-reads
     `UnitIsDeadOrGhost`, so it is not fooled by either.
   - Skald (Interface 16001) uses `UPDATE_BATTLEFIELD_STATUS` for the queue.
     The battleground queue is the one path not yet seen firing; it will
     show the first time someone queues, no special run needed.
2. **Walking skeleton.** One hand-written page through the whole path. Done:
   built by the press and seen in the game on Forever.
3. **Addon MVP.** Rack to the mockups (`docs/RACK.md`), a launcher,
   options. Release standalone. The rack is built and seen in the game with
   its painted backdrop (6 December). The launcher and the options form
   are built, not yet seen in the game.
4. **Receptionist.** Detectors rebuilt on whatever phase 1 proved. Done in
   code, 6 December: a resurrection offer or a summons puts the magazine
   away without ending the wait, and a login or `/reload` picks up a queue
   or a death already under way. Awaiting play: a battleground queue and a
   summons have not been seen firing on Forever.
5. **Lattice integration.** See `LATTICE-HANDOVER.md`. Done by the Lattice
   session, from instructions written once this addon's API is fixed.
6. **Factory.** In `BackIssues-Press`. Bible and two format kits first, then
   the deterministic half as code, then the agent roles.

## Known gaps in the scaffold

- Nothing has been run in the game. Expect the vertical position of live text
  to need a per-font correction: the browser reports a line box taller than
  the font size (Anton at 80 px reports 120 px), and the game may not.
- **Live text always draws over the art.** Anything meant to sit on top of a
  headline (a sticker, a tag, a torn corner) is baked into the background and
  so ends up behind the words: on the test page, "SHOCK CONFESSION" and "DO
  NOT REMOVE FROM SURGERY". The contract needs a foreground layer: art above
  the live text, e.g. a page `fg` texture with transparency, or a list of
  placed overlay textures. The press would split the page into under and over.
- **Live text sat high; fixed in the press.** The browser's `y` is the top of
  the font's content area; the game puts the baseline ascent / (ascent +
  descent) of the size below a string's top. The press now moves every line
  down by the difference from the font file's own metrics (Anton 0.395 x
  size, Libre Franklin 0.169), confirmed by eye on Forever.
- **Live text is 4 to 8% wider in the game, and the rule is known.**
  Measured on Forever, December 2026 (3840x1600, UI scale 0.64, reader 0.7,
  so 0.933 screen pixels per page pixel). The game rounds the font size to
  whole screen pixels, takes each glyph's unhinted advance from the font,
  and rounds it UP to a whole pixel. With that, 30 of 33 lines are predicted
  within 1% (mean 0.5%). Kerning is not it: shaping reproduces the browser
  to within 1%. The excess is about half a screen pixel per character, so
  it is worst for small type on a small reader.
- Lattice's own magazines (the IFEC "gossip" items) are no longer adopted
  onto the rack (Joe, 9 December 2026: "ugly and defunct"); `Core/Legacy.lua`
  is gone. Taking them out of Lattice's IFEC is phase 5's.
- No licence file yet.
