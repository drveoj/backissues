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
    packId      = "BackIssues_2026_12",   -- the addon folder name; must be unique
    apiVersion  = 2,                      -- 1 or 2 accepted
    displayName = "December pile",
    pile        = "2026-12",
    fonts = { head = [[Interface\AddOns\...\Fonts\Anton-Regular.ttf]], ... },
    items = {
        {
            id       = "take_a_hearth_014",
            title    = "Take a Hearth, No. 14",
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
| `BackIssues.Toggle()` | Opens or closes the rack |
| `BackIssues.SetHost(frame)` | Parents our windows to `frame` instead of `UIParent` |
| `BackIssues.SetSkin(table)` | Replaces `Panel`, `Button`, `Text`, `Ticket`, colours |
| `BackIssues.apiVersion` | Highest manifest version accepted |
