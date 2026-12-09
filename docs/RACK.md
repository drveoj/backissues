# The rack: build target

Written 5 December 2026 from the design chat, for whoever builds `UI/Rack.lua`.

The plain grid in the scaffold was a wireframe. **This is the rack to build.**
Joe's verdict on the grid: "humdrum and boring". The rack has to look like
somewhere you would want to poke about: it is the waiting room of Dr. Veoj's
surgery, in the same visual language as drveoj.com.

## The reference

| File | What it is |
|---|---|
| `docs/mockups/rack.png` | The rack at rest |
| `docs/mockups/rack-hover.png` | The same, with one magazine hovered (What Mount?, top right) |
| `docs/mockups/rack.html` | The mockup itself. Open it in a browser and hover the magazines |
| `Media/Fonts/` | The three chrome fonts as `.ttf`, with their licences |

The mockup is 1120 by 880 design pixels. Every position below is in those
pixels, measured from the top-left, and is the inline `left`/`top`/`width`/
`height` in `rack.html`. Scale the whole thing to the screen the way the
reader scales a page.

**Rotation sign:** the angles below are CSS (positive is clockwise).
`Texture:SetRotation` takes radians and positive is anticlockwise, so negate.

## Layers, back to front

### 1. The room

One painted backdrop texture, 1120 by 880, the same trick as the lair image
on drveoj.com. **Joe supplies this from Midjourney; it does not exist yet.**
Until it does, draw the three flat bands the mockup shows:

| Band | y | Colour |
|---|---|---|
| Header | 0 to 150 | `#0b1216` |
| Table | 150 to 800 | `#121d23`, 1 px `#24363e` line top and bottom |
| Ticker | 800 to 880 | `#05090b`, 1 px `#24363e` line on top |

### 2. Header

| Element | Position | Style |
|---|---|---|
| Kicker: `THE SURGERY OF DR. VEOJ. WAITING ROOM.` | 60, 30 | Special Elite 13, `#a8f04a` |
| Title: `Back Issues.` then `Take one.` | 60, 50 | Grenze Gotisch Black 76; first part `#e9e4d0`, second `#a8f04a` |
| Tagline (below) | 60, 126 | Special Elite 12, `#b9c4bb` |
| LED board | right edge 60 from the right, top 34, 236 wide | `#05090b`, 2 px `#24363e` border, soft `#ff6b4a` glow |

The tagline is Joe's wording and must not be edited:

> Please put it back when you're called for your experiment...sorry...we mean treatment...

The LED board has two rows, label left and number right: `NOW SERVING 041`
and `YOU ARE 047`. Labels Special Elite 11 `#b9c4bb`, numbers Special Elite 30
`#ff6b4a`. "You are" is the receptionist's ticket number; "now serving" is any
lower number.

### 3. Top of the pile (the hero)

| Element | Position | Size | Rotation |
|---|---|---|---|
| Hero cover | 70, 176 | 300 by 390 | -4 |
| Tab: `TOP OF THE PILE` | 70, 152 | text | -4 |
| Scrap of paper | 330, 540 | 214 wide | +4 |
| Button: `READ IT` | 70, 612 | 46 high | 0 |
| Button: `CARRY ON WHERE I LEFT OFF` | 70, 672 | 44 high | 0 |
| Placard | 318, 664 | 190 wide | 0 |

- The hero always wears the slime outline and glow that other covers only get
  on hover: 3 px `#a8f04a` outline, soft `#a8f04a` glow.
- The tab is `#a8f04a` with `#0b1216` Special Elite 11.
- The scrap is `#e9e4d0` paper. `HRRNNGH!` in Permanent Marker 27 `#3b5a12`,
  then in Special Elite 11 `#1a1a12`: "Brianz recommends this one. Or wants to
  eat it. We have never established which."
- `READ IT` is `#a8f04a` with `#0b1216` Special Elite 14 and a slime glow.
  The second button is an outline: 1 px `#b9c4bb`, text `#e9e4d0`.
- The placard is `#e9e4d0`: `RING FOR ATTENTION` in Special Elite 12, and
  under it `do NOT ring` in Permanent Marker 20 `#7a1408`, rotated -5.

### 4. The pile

Changed by Joe, 8 December 2026: six covers, overlapping, as a pile (the
old four separate covers and the `MORE ON THE PILE` arrows were "not good
UX"). Each cover 200 by 260, each drawn over the one before:

| Slot | Position | Rotation |
|---|---|---|
| 1 | 556, 176 | -7 |
| 2 | 722, 168 | +4 |
| 3 | 880, 186 | -3 |
| 4 | 584, 432 | +5 |
| 5 | 748, 420 | -4 |
| 6 | 878, 446 | +7 |

Under the six, up to three more covers (the next issues down) peek out at
556, 512 (-15), 714, 536 (+9) and 532, 300 (-12). On the corner of the
pile, a paper note at 852, 712 (214 by 70, -3): `4 MORE UNDERNEATH` in
Permanent Marker, and under it `Rummage. Everyone does.` (on hover `Dig
deeper`); at the bottom, `THAT'S THE BOTTOM` (on hover `Back to the top`).
It lights in slime on hover, as the placard does.

### 5. Ticker

In the bottom band, padded 60 either side:

- Left: `TODAY IN THE RAGS`, Special Elite 12, `#ff9a3d`.
- Middle: the headlines of the issues on the table joined with ` /// `,
  Special Elite 14, `#e9e4d0`, one line, clipped. Scrolling it is a bonus.
- Right, two lines, right-aligned: `WAITING FOR` (Special Elite 11 `#b9c4bb`)
  and what `Receptionist:Describe()` returns (Special Elite 14 `#a8f04a`).
  Hidden when there is no wait.

## Behaviour

- **Hover a cover:** it lifts 14 px, straightens to 0 degrees, grows to 1.05,
  comes to the front, and gets the slime outline and glow. About 0.18 s.
  It goes back when the pointer leaves.
- **Click a cover:** open it in the reader.
- **`READ IT`:** opens the hero.
- **`CARRY ON WHERE I LEFT OFF`:** the issue read last, at the page it was
  put down on, even its last page (`Rack:Resume()`). Nothing read yet: the
  hero.
- **Which issue is the hero:** the issue read last, finished or not (Joe,
  9 December 2026). A pile newer than that issue's puts its newest
  unfinished issue on top instead, until one from it is opened. With
  nothing read: the newest issue in the newest pile that is not finished;
  if all are finished, the newest issue.
- **Slots 1 to 6:** the next six issues in rack order.
- **Dig:** click the note or a peeking cover, or roll the wheel down: the
  next six are dealt out of the heap, one after another (0.26 s each, 0.16 s
  apart). At the bottom, a dig goes back to the top. Wheel up backs up the
  pile; at the top it stays put.

## Covers are textures

In the mockup the covers are HTML. In the game each must be a baked texture,
sticky notes and donor labels included. The manifest already has an optional
`cover` field per issue (see `CONTRACT.md`).

## Colours and fonts

| Name | Hex | Used for |
|---|---|---|
| ground | `#0b1216` | header |
| panel | `#121d23` | table |
| shadow | `#05090b` | ticker, LED board |
| line | `#24363e` | rules, borders |
| slime | `#a8f04a` | highlights, hover, primary button |
| ember | `#ff9a3d` | ticker label |
| alarm | `#ff6b4a` | LED numbers |
| bone | `#e9e4d0` | text, paper scraps |
| ink | `#1a1a12` | text on paper |
| moss | `#3b5a12` | marker scrawl |
| rust | `#7a1408` | marker scrawl, warnings |
| muted | `#b9c4bb` | secondary text |

These are drveoj.com's own tokens (`drveojcom/src/styles/global.css`). They
replace the surgery-green palette in `Core/Skin.lua`; the reader and the
receptionist notices should move to them too.

| Font | File in `Media/Fonts/` | Licence | Used for |
|---|---|---|---|
| Grenze Gotisch Black | `GrenzeGotisch-Black.ttf` | OFL | the title |
| Special Elite | `SpecialElite-Regular.ttf` | Apache 2.0 | labels, buttons, ticker |
| Permanent Marker | `PermanentMarker-Regular.ttf` | Apache 2.0 | scrawl |

The font files are Latin subsets. Moved from `docs/mockups/fonts/` to
`Media/Fonts/` (which ships), with their licence files.

## Not decided (defaults built, 6 December 2026)

Each has a working default in `UI/Rack.lua`, which can be changed later.

1. **More than seven issues.** Decided by Joe, 8 December 2026: the pile
   (section 4). The hero stays; the six dig.
2. **Cover shape.** Decided by Joe, 6 December: magazines are portrait, not
   square. Pages are now 788 by 1024 (the card's shape, near US letter);
   page one is the cover. The press bakes it, headlines included, into a
   512 square texture and the rack's cards stretch it back to shape.
3. **The backdrop art.** Made, 6 December: flat, top-down planks in slime
   green and purple, from Midjourney (`docs/art/waiting-room-table.png`,
   2048 by 1608, already 14:11). It is a 2048 square texture so it stays
   sharp at 4K; that costs about 16 MB of video memory while the rack is
   loaded. Its slime splats land in the gaps between the covers.
4. **Rotated text.** Settled in the game, 6 December. The tab, the scrap and
   the placard are live text, turned with `FontString:SetRotation`, and
   `Texture:SetRotation` turns the whole quad.

## What making it work in the game taught (6 December)

- **Smooth turned edges** take three things together:
  - pixel snapping off on every turned region (`SetSnapToPixelGrid(false)`,
    `SetTexelSnappingBias(0)`), since the default snap undoes the filtering;
  - shapes drawn from white textures whose alpha fades over about two texels,
    sized near how big they are drawn (the client builds no mipmaps);
  - a cover texture whose clear border carries the page's own edge colours,
    not black.

  Flat colour quads stair-step at any angle.
- **Custom fonts** are loaded as the addon starts (`Core/Skin.lua`). A text
  set in the moment its font first loads can stay blank while the client
  reports it drawn.
