# Changelog

## 0.1.0 (unreleased)

Scaffold. Not tested in the game yet.

- Registry with the page contract: a page is a texture, or a texture with live text lines on it.
- Reader, lifted from Lattice's IFEC reader, with a live-text layer and character tokens.
- Rack: the waiting room from `docs/RACK.md`: a hero cover and four scattered at angles, hover lift, the LED board, Brianz's scrap, and a ticker of headlines with what you are waiting for. Chrome in drveoj.com's colours and fonts (`Media/Fonts`).
- Probe: `/bi probe rack` puts six stand-in issues on the table until `/reload`.
- Receptionist: battleground queue, death, group forming and AFK detectors, all unproven.
- Probe: text fidelity (width and, per font, height), client API and wait-event logging. The event log stays on across `/reload` and logins.
- `{home}` token: the capital of the reader's race. Forever has no realms, so copy says where the reader is from with a place name; `{realm}` takes a fallback like `{guild}`.
- Probe overlay (`/bi probe overlay`) and per-font vertical nudge (`/bi probe nudge`) for finding the live-text correction by eye.
- Pages are portrait, 788 by 1024, the shape of a magazine. A contract 2 page gives its own `w` and `h`; one that does not, and every contract 1 page, is the old 1024 square. Page one is the rack's cover.
- One generated test page as the bundled starter issue.
- The rack's backdrop: painted planks in slime green and purple (`docs/art/waiting-room-table.png`), a 2048 texture so it stays sharp at 4K.
- Logo: a bitten magazine that bites back (`docs/art/logo.png`). It is the addon list icon and the launcher's.
- Launcher: a minimap button. Click for the rack, right-click for options, drag it round the rim; `/bi minimap` hides it. Offered to LibDataBroker bars too when that library is loaded.
- Receptionist: when someone offers to raise you, or a summons arrives, the magazine is put away and the notice says why; the wait itself goes on. A queue or a death already under way at login or `/reload` is picked up.
- Options ("the paperwork"): page size, rack size, the offer of a seat, which waits the receptionist notices, moving the notice, and the minimap button. Right-click the launcher, `/bi options`, or the button on the game's AddOns settings page.
