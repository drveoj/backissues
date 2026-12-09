# The contract

What a content pack gives Back Issues, and what Back Issues offers a host UI.

## Registering a pack

A pack is an addon whose only code is a generated `Content.lua` ending in the
handshake:

```lua
if BackIssues and BackIssues.Register then
    BackIssues.Register(manifest)
else
    BackIssues_Pending = BackIssues_Pending or {}
    BackIssues_Pending[#BackIssues_Pending + 1] = manifest
end
```

Load order does not matter: a pack that loads first leaves its manifest in
`BackIssues_Pending`, which is drained at start-up.

## The manifest

```lua
{
    packId      = "BackIssues_2027_Q1",   -- the addon folder name; must be unique
    apiVersion  = 2,                      -- 1 or 2 accepted
    displayName = "Winter 2027",
    pile        = "2027-03",              -- the newest month in the pack
    fonts = { head = [[Interface\AddOns\...\Fonts\Anton-Regular.ttf]], ... },
    items = {
        {
            id       = "take_a_hearth_014",
            title    = "Take a Hearth, No. 14",
            pile     = "2027-01",         -- optional: the month this issue came
                                          -- in. A quarterly volume gains a pile
                                          -- a month; the rack puts the newest
                                          -- on top. Else the pack's pile
            masthead = "take_a_hearth",
            format   = "rag",             -- rag, consumer, geographic, ...
            donor    = "the cleaner",     -- who left it in the waiting room
            cover    = [[...texture...]], -- optional: page 1 with its headlines,
                                          -- squeezed into a square texture; the
                                          -- rack's cards are the page's shape
                                          -- and stretch it back. Without it,
                                          -- page 1's background
            headline = "42 SADDLES TESTED", -- optional; else page 1's largest
                                          -- type. The rack's ticker uses it
            pages    = { ... },
        },
    },
}
```

An item with a `type` other than `"gossip"` is ignored, so a Lattice IFEC
manifest can be passed through unchanged and only its magazines are kept.

## A page

Either form, mixed freely within an issue:

```lua
-- Contract 1: the whole page baked. A 1024x1024 texture path, drawn square.
[[Interface\AddOns\Pack\Pages\issue\page-01]]

-- Contract 2: baked art plus live text.
{
    bg = [[Interface\AddOns\Pack\Pages\issue\page-01]],   -- optional
    w = 788, h = 1024,  -- the page's own size, in page pixels: portrait, the
                        -- shape of a magazine. The texture is 1024 square with
                        -- the page in its top-left. Left out: a 1024 square.
                        -- An issue is one shape throughout; page 1 decides.
    lines = {
        -- A line the press already broke. x and y are its top-left corner.
        { x = 30, y = 99, w = 852.4, h = 120, size = 80, font = "head",
          color = { 0.09, 0.075, 0.059 }, text = "MY HUSBAND FAKED HIS OWN" },

        -- A box the game wraps itself, for text containing tokens.
        { x = 30, y = 315, w = 964, size = 21, leading = 28, font = "bold",
          wrap = true, align = "LEFT",
          text = "{name}, {level}, {a class} from {realm}, thought ..." },
    },
}
```

A contract 2 page may also carry `grids`, crosswords the reader writes in
(`UI/Grid.lua`). The page bakes the empty grid; the game puts a square over
each open cell and writes the reader's letters in the grid's own font:

```lua
grids = {
    { id = "xw",                 -- unique on its issue: answers are kept
                                 -- under "<item key>/<id>"
      x = 106, y = 176,          -- the top-left of the first cell
      cell = 64,                 -- a cell's side, page pixels
      size = 34, font = "phand", color = { 0.11, 0.24, 0.67 },
      rows = { "DEBIT#INN", ... } },  -- the solution: letters, "#" a block
}
```

An answer is a run of three or more open cells, across or down; clue order
for Tab is every across, then every down. Check marks wrong letters and
says when the grid is solved. A grid that does not parse is ignored, not
fatal. The press makes these from `tools/crossword.py`.

All coordinates and sizes are in page pixels, from the page's top-left. The reader
scales them. `w` and `h` on a pre-broken line are what the browser measured;
the game does not use them for layout, the development probe (since removed) used them to check fidelity.

## Tokens

Only ever the reader's own character.

| Token | Gives |
|---|---|
| `{name}` `{level}` | as they are |
| `{home}` | the capital of the reader's race: Stormwind, Ironforge, Darnassus, Orgrimmar, Thunder Bluff, the Undercity |
| `{realm}` | the realm. Empty on Forever, which has no realms: write `{home}` instead |
| `{class}` `{Class}` `{CLASS}` | warlock, Warlock, WARLOCK (same for `race`, `faction`) |
| `{guild}` | the guild name, or nothing |
| `{guild\|the sewing circle}` | the guild name, or the fallback |
| `{realm\|Azeroth}` | the realm, or the fallback if the client gives none |
| `{a class}` `{A race}` | a warlock, An orc |

Anything else in braces is left exactly as written.

## For a host UI (Lattice)

| Call | Does |
|---|---|
| `BackIssues.Register(manifest)` | Registers a pack. Returns `true`, or `false, reason` |
| `BackIssues.Items()` | Every issue, in a stable order |
| `BackIssues.Open(key)` | Opens an issue (`"packId:itemId"`) where it was left |
| `BackIssues.Close()` | Puts the magazine and the rack away, keeping the place. Returns the title and page that were open, or nothing |
| `BackIssues.Place()` | The title and page being read, or nil |
| `BackIssues.IsOpen()` | Whether the reader or the rack is on screen (Lattice's fader holds zen while it is, and its console docks) |
| `BackIssues.Reserve(px)` | Keep the bottom `px` of the screen (UIParent units) clear: the open rack and reader fit above it. `0` or `nil` gives it back. Lattice's console docks there in flight while you read |
| `BackIssues.Toggle()` | Opens or closes the rack |
| `BackIssues.SetHost(frame)` | Parents our windows to `frame` instead of `UIParent` |
| `BackIssues.SetSkin(table)` | Replaces `Panel`, `Button`, `Text`, `Ticket`, colours |
| `BackIssues.apiVersion` | Highest manifest version accepted |
