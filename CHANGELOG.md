# Changelog

## 0.1.0 (unreleased)

Scaffold. Not tested in the game yet.

- Registry with the page contract: a page is a texture, or a texture with live text lines on it.
- Reader, lifted from Lattice's IFEC reader, with a live-text layer and character tokens.
- Rack: a plain grid of every issue installed.
- Receptionist: battleground queue, death, group forming and AFK detectors, all unproven.
- Probe: text fidelity (width and, per font, height), client API and wait-event logging. The event log stays on across `/reload` and logins.
- `{home}` token: the capital of the reader's race. Forever has no realms, so copy says where the reader is from with a place name; `{realm}` takes a fallback like `{guild}`.
- Probe overlay (`/bi probe overlay`) and per-font vertical nudge (`/bi probe nudge`) for finding the live-text correction by eye.
- One generated test page as the bundled starter issue.
