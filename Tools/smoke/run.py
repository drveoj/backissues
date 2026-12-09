"""Load Back Issues outside the game against a permissive mock and drive it.

    pip install lupa
    python Tools/smoke/run.py

Catches what reading cannot: nil field access, files loading in the wrong
order, a handler that errors. It proves nothing about how anything LOOKS, and
the mock's text widths are invented, so any width it prints means nothing.
"""
import os, sys
try:
    from lupa import luajit21 as lua_mod; flavour='LuaJIT 2.1'
except Exception:
    try:
        from lupa import lua51 as lua_mod; flavour='Lua 5.1'
    except Exception:
        import lupa as lua_mod; flavour='default'
HERE = os.path.dirname(os.path.abspath(__file__))
addon = os.path.dirname(os.path.dirname(HERE))
L = lua_mod.LuaRuntime(unpack_returned_tuples=True)
print('runtime', flavour)
L.execute(open(os.path.join(HERE, 'mock.lua')).read())
L.execute('ADDON_TABLE = {}')
load = L.eval('function(src, name) local f, e = loadstring(src, name); if not f then error(e) end; return f("BackIssues", ADDON_TABLE) end')
for line in open(addon + '/BackIssues.toc'):
    line = line.strip()
    if not line or line.startswith('#'): continue
    load(open(addon + '/' + line.replace('\\', '/'), encoding='utf-8').read(), '@' + line)
    print('loaded', line)
L.execute(r'''
local B = ADDON_TABLE
FIRE("ADDON_LOADED", "BackIssues"); FIRE("PLAYER_LOGIN")
-- Going away before the notice has ever been built (Joe, 9 December 2026:
-- it only appeared once the options' MOVE THE NOTICE had shown it).
do
  BackIssuesDB.waits.afk = true; BackIssuesDB.prompt = true
  if BackIssuesToast then BackIssuesToast:Hide() end
  local was = UnitIsAFK; UnitIsAFK = function() return true end
  FIRE("PLAYER_FLAGS_CHANGED", "player")
  print("first away: active", B.Receptionist.active.afk, "toast", BackIssuesToast and BackIssuesToast:IsShown(), "errors", ERRORS)
  assert(BackIssuesToast and BackIssuesToast:IsShown(), "the notice shows the first time, unbuilt")
  assert(BackIssuesToast:GetNumPoints() > 0, "and it is anchored, or the game never draws it")
  UnitIsAFK = was; FIRE("PLAYER_FLAGS_CHANGED", "player"); BackIssuesToast:Hide()
  BackIssuesDB.waits.afk = false
end
local items = BackIssues.Items()
print("items", #items, items[1] and items[1].key)
assert(#items == 7, "the starter pile: Take a Hearth 14, Rez Me Up! 9, What Mount? 1, the Journal 3.2, Puzzle Corner 31, Hearsay! 1 and Highborne 1")
print("TOKENS", B.Tokens:Fill("{name}, {level}, {a class} from {realm}; {home}; {A race}; {CLASS}; {Class}; {guild|nobody}; {unknown}; {a b c}"))
GUILD = nil
print("NOGUILD", B.Tokens:Fill("The girls from {guild|the sewing circle} / [{guild}]"))
GUILD = "Cold Tea Society"
SlashCmdList.BACKISSUES("")            -- rack
assert(B.Rack:IsOpen())
assert(B.Reader:Open(items[1])); assert(B.Reader:IsOpen() and not B.Rack:IsOpen())
local sw, sh = B.Reader.frame.sheet:GetWidth(), B.Reader.frame.sheet:GetHeight()
assert(math.abs(sw / sh - 788 / 1024) < 0.001, "portrait sheet " .. sw .. "x" .. sh)
local shown = 0 for _, fs in ipairs(B.Reader.pool) do if fs:IsShown() then shown = shown + 1 end end
print("live lines painted", shown, "| first:", B.Reader.pool[1]:GetText(), "| wrap:", B.Reader.pool[6]:GetText())
local view = B.Reader.frame.view
local p0 = B.Reader.page
view:GetScript("OnMouseDown")(view, "LeftButton"); view:GetScript("OnMouseUp")(view, "LeftButton")
assert(B.Reader.page == p0 + 1, "left click turns forward")
view:GetScript("OnMouseDown")(view, "RightButton"); view:GetScript("OnMouseUp")(view, "RightButton")
assert(B.Reader.page == p0, "right click turns back")
view:GetScript("OnMouseWheel")(view, -1); assert(B.Reader.page == p0 + 1, "the wheel still turns")
view:GetScript("OnMouseWheel")(view, 1)
B.Reader:SetZoomed(true); B.Reader:Turn(1); B.Reader:Turn(-1)
print("progress", BackIssuesDB.progress[items[1].key].page, BackIssuesDB.progress[items[1].key].done)
SlashCmdList.BACKISSUES("scale 0.8"); SlashCmdList.BACKISSUES("packs")
assert(BackIssuesDB.probe == nil, "old probe data cleared")
-- escape in a magazine goes back to the rack
B.Reader.frame:GetScript("OnKeyDown")(B.Reader.frame, "ESCAPE")
assert(not B.Reader:IsOpen() and B.Rack:IsOpen(), "escape: reader to rack")
B.Reader:Open(items[1]); B.Reader.frame.close:GetScript("OnClick")(B.Reader.frame.close)
assert(not B.Reader:IsOpen() and B.Rack:IsOpen(), "the X: reader to rack")
-- carry on where I left off: the issue read last, at its page, not the first unfinished one
B.Reader:Open(items[1]); B.Reader:Back()
B.Reader:Open(items[3]); B.Reader:Turn(1); B.Reader:Back()
B.Rack:Resume()
assert(B.Reader.item == items[3] and B.Reader.page == 2, "carry on: last read issue, at its page")
print("carry on", B.Reader.item.key, B.Reader.page)
B.Reader:Back()
-- Joe's case: the puzzle book started, then Highborne read to its last page
-- and put back. Highborne is on top, and carrying on opens it where he left it.
B.Reader:Open(items[5]); B.Reader:Turn(1); B.Reader:Back()
B.Reader:Open(items[7]); for _ = 1, #items[7].pages do B.Reader:Turn(1) end; B.Reader:Back()
B.Rack:Close(); SlashCmdList.BACKISSUES("")
assert(B.Rack.hero == items[7], "the issue read last is on top, finished or not: " .. tostring(B.Rack.hero.key))
B.Rack:Resume()
assert(B.Reader.item == items[7] and B.Reader.page == #items[7].pages, "carry on: where he left it, its last page")
B.Reader:Back()
B.Rack:Close()
B.Rack:Close()
-- rack: hero choice, ticker, hover, paging with six stand-ins
SlashCmdList.BACKISSUES("")
local heroOk = false
for _, it in ipairs(items) do if B.Rack.hero == it then heroOk = true end end
assert(B.Rack:IsOpen() and heroOk, "hero is a starter issue")
print("hero", B.Rack.hero.key, "| rest", #B.Rack.rest)
print("ticker", B.Rack.frame.news:GetText())
local standins = {}
for _, s in ipairs({
	{ "rez_me_up", "Rez Me Up!", "GHOST WALK OF SHAME", "Brainda" },
	{ "what_mount", "What Mount?", "42 SADDLES TESTED", "the 2 o'clock" },
	{ "explorers", "Explorers' League Quarterly", "THE LONG WALK OF THE MURLOC", "the householder" },
	{ "questionable", "The Azeroth Journal of Questionable Experiment", "INFORMED CONSENT: IS IT NECESSARY?", "Dr. Veoj" },
	{ "my_imp", "Take a Hearth, No. 15", "MY IMP TOLD EVERYONE", "the cleaner" },
	{ "win_gold", "Puzzle Corner", "WIN 500 GOLD", "the cleaner" },
}) do
	standins[#standins + 1] = { id = s[1], title = s[2], headline = s[3], donor = s[4],
		cover = items[1].cover, pages = items[1].pages }
end
-- The id sorts before the starter's, so the starter comes last on the table.
B.Registry:Register({ packId = "BackIssues_StandIns", apiVersion = 2, displayName = "Stand-ins",
	pile = "standins", fonts = items[1].fonts, items = standins })
assert(#B.Rack.rest == 12, "six stand-ins and the other six starter issues beside the hero")
print("hero now", B.Rack.hero.key, "| slot 1", B.Rack.slots[1].item.title, "|", B.Rack.frame.dig.text:GetText())
assert(B.Rack.frame.dig.text:GetText() == "6 MORE UNDERNEATH", "six on the table, six underneath")
assert(B.Rack.slots[6]:IsShown() and B.Rack.under[3]:IsShown(), "the pile and what peeks out under it")
local card = B.Rack.slots[1]
card:GetScript("OnEnter")(card); card:GetScript("OnUpdate")(card, 0.1); card:GetScript("OnUpdate")(card, 0.1)
assert(card.t == 1, "hover finishes"); card:GetScript("OnLeave")(card); card:GetScript("OnUpdate")(card, 1)
assert(card.t == 0)
B.Rack:Page(1); print("dug: slot 1", B.Rack.slots[1].item.title, "|", B.Rack.frame.dig.text:GetText())
assert(B.Rack.slots[6]:IsShown(), "six left at the bottom")
assert(B.Rack.frame.dig.text:GetText() == "THAT'S THE BOTTOM")
local dealt = B.Rack.slots[2]
assert(dealt.deal < 0, "the second card waits its turn in the deal")
for _ = 1, 20 do local up = dealt:GetScript("OnUpdate"); if up then up(dealt, 0.05) end end
assert(dealt.deal == 1, "and lands")
B.Rack.frame.dig.btn:GetScript("OnClick")(B.Rack.frame.dig.btn)
assert(B.Rack.first == 1, "digging at the bottom goes back to the top")
B.Rack:Page(-1); assert(B.Rack.first == 1, "and backing up at the top stays put")
local peek = B.Rack.under[1]; peek:GetScript("OnClick")(peek)
assert(B.Rack.first == 7, "a peeking cover digs too"); B.Rack:Page(1)
-- the bell on the placard brings the paperwork
local bell = B.Rack.frame.bell
bell:GetScript("OnEnter")(bell); bell:GetScript("OnLeave")(bell)
bell:GetScript("OnClick")(bell); assert(B.Options:IsOpen(), "the bell opens options")
bell:GetScript("OnClick")(bell); assert(not B.Options:IsOpen())
B.Skin.Retext(B.Rack.frame)
B.Rack.frame.clip:GetScript("OnUpdate")(B.Rack.frame.clip, 0.5)
card:GetScript("OnClick")(card); assert(B.Reader:IsOpen())
B.Reader:Close()
-- launcher: built at login, clicks open the rack, hides and comes back
local mb = BackIssuesMinimapButton
assert(mb and mb:IsShown(), "minimap button")
mb:GetScript("OnClick")(mb, "LeftButton"); assert(B.Rack:IsOpen(), "launcher opens the rack")
mb:GetScript("OnClick")(mb, "LeftButton"); assert(not B.Rack:IsOpen(), "launcher closes the rack")
mb:GetScript("OnClick")(mb, "RightButton"); assert(B.Options:IsOpen(), "right-click opens options")
-- options: every control writes the saved variables
local O = B.Options
local reader, rack = O.controls[1], O.controls[2]
reader.slider:GetScript("OnValueChanged")(reader.slider, 0.5501)
assert(math.abs(BackIssuesDB.readerScale - 0.55) < 1e-6, "reader scale " .. BackIssuesDB.readerScale)
assert(reader.value:GetText() == "55%")
rack.slider:GetScript("OnValueChanged")(rack.slider, 0.8); assert(BackIssuesDB.rackScale == 0.8)
rack.slider:GetScript("OnMouseWheel")(rack.slider, 1)
local offer, afk, mini = O.controls[3], O.controls[7], O.controls[8]
offer:GetScript("OnClick")(offer); assert(BackIssuesDB.prompt == false)
offer:GetScript("OnClick")(offer); assert(BackIssuesDB.prompt == true)
afk:GetScript("OnClick")(afk); assert(BackIssuesDB.waits.afk == true)
afk:GetScript("OnClick")(afk); assert(BackIssuesDB.waits.afk == false)
mini:GetScript("OnClick")(mini); assert(BackIssuesDB.minimap.hide and not mb:IsShown())
mini:GetScript("OnClick")(mini); assert(not BackIssuesDB.minimap.hide and mb:IsShown())
BackIssuesDB.rackScale = nil; BackIssuesDB.readerScale = 0.7
SlashCmdList.BACKISSUES("options"); assert(not O:IsOpen())
SlashCmdList.BACKISSUES("options"); assert(O:IsOpen()); O:Close()
-- Lattice's zen fades UIParent: our windows ignore that alpha, and options
-- says so only while Lattice has zen on stepping away.
for _, n in ipairs({ "BackIssuesToast", "BackIssuesReader", "BackIssuesRack", "BackIssuesOptions" }) do
	assert(_G[n] and _G[n]:IsIgnoringParentAlpha(), n .. " stays drawn over zen")
end
O:Open(); assert(not O.zenNote:IsShown(), "no Lattice, no zen note"); O:Close()
Lattice = { db = { profile = { fader = { enabled = true }, modules = { zen = { enabled = true, onAFK = true } } } } }
O:Open(); assert(O.zenNote:IsShown(), "Lattice with zen on AFK: the note"); O:Close()
Lattice.db.profile.modules.zen.onAFK = false
O:Open(); assert(not O.zenNote:IsShown(), "zen not on AFK: no note"); O:Close()
Lattice = nil
mb:GetScript("OnEnter")(mb); mb:GetScript("OnLeave")(mb)
mb:GetScript("OnDragStart")(mb); mb:GetScript("OnUpdate")(mb, 0.1); mb:GetScript("OnDragStop")(mb)
SlashCmdList.BACKISSUES("minimap"); assert(not mb:IsShown() and BackIssuesDB.minimap.hide)
SlashCmdList.BACKISSUES("minimap"); assert(mb:IsShown() and not BackIssuesDB.minimap.hide)
-- receptionist: a real queue, with the magazine open
B.Reader:Close()
BG[1] = "queued"; FIRE("UPDATE_BATTLEFIELD_STATUS")
print("toast after queue:", BackIssuesToast and BackIssuesToast:IsShown(), B.Receptionist:Describe())
B.Reader:Open(items[1])
BG[1] = "confirm"; FIRE("UPDATE_BATTLEFIELD_STATUS")
print("after pop: reader open", B.Reader:IsOpen(), "| toast", BackIssuesToast.head:GetText(), "|", BackIssuesToast.body:GetText())
BG[1] = nil; FIRE("UPDATE_BATTLEFIELD_STATUS")
B.Reader:Open(items[1]); FIRE("PLAYER_REGEN_DISABLED"); print("after combat: reader open", B.Reader:IsOpen())
-- death: a resurrection offered closes the magazine but the wait goes on
DEAD = true; FIRE("PLAYER_DEAD"); assert(B.Receptionist.active.dead, "dead wait")
B.Reader:Open(items[1]); FIRE("RESURRECT_REQUEST", "Thrazzik")
assert(not B.Reader:IsOpen() and B.Receptionist.active.dead, "nudged, still dead")
assert(BackIssuesToast.body:GetText():find("Thrazzik is offering to raise you"), BackIssuesToast.body:GetText())
assert(BackIssuesToast.say:GetText():find("Thrazzik"), "Brainda names the rezzer: " .. BackIssuesToast.say:GetText())
FIRE("RESURRECT_REQUEST", "Thrazzik")   -- nothing open: nothing to say
DEAD = false; FIRE("PLAYER_ALIVE"); assert(not B.Receptionist.active.dead, "alive again")
-- a summons, and a death carried over a /reload
B.Rack:Open(); FIRE("CONFIRM_SUMMON"); assert(not B.Rack:IsOpen(), "summons closes the rack")
B.Receptionist.active = {}; DEAD = true; FIRE("PLAYER_ENTERING_WORLD")
assert(B.Receptionist.active.dead, "death picked up after a reload")
DEAD = false; FIRE("PLAYER_ENTERING_WORLD"); assert(not B.Receptionist.active.dead)
BG[1] = "queued"; FIRE("PLAYER_ENTERING_WORLD"); assert(B.Receptionist.active.battleground, "queue picked up")
BG[1] = nil; FIRE("PLAYER_ENTERING_WORLD"); assert(not B.Receptionist.active.battleground)
SlashCmdList.BACKISSUES("seat"); SlashCmdList.BACKISSUES("called"); SlashCmdList.BACKISSUES("toast"); SlashCmdList.BACKISSUES("toast reset")
-- away while grouped: every wait is offered, not only the first
BackIssuesDB.waits.group = true; BackIssuesDB.waits.afk = true
B.Rack:Close(); B.Reader:Close(); BackIssuesToast:Hide(); B.Receptionist.active = {}
IsInGroup = function() return true end; IsInInstance = function() return false end
FIRE("GROUP_ROSTER_UPDATE"); assert(B.Receptionist.active.group, "group wait")
assert(BackIssuesToast:IsShown(), "group offered"); BackIssuesToast:Hide()
UnitIsAFK = function() return true end; FIRE("PLAYER_FLAGS_CHANGED", "player")
assert(B.Receptionist.active.afk and BackIssuesToast:IsShown(), "away offered, though already grouped")
assert(BackIssuesToast.say:GetText() ~= "", "Brainda says something")
print("brainda:", BackIssuesToast.say:GetText(), "|", BackIssuesToast.body:GetText())
UnitIsAFK = function() return false end; FIRE("PLAYER_FLAGS_CHANGED", "player")
IsInGroup = function() return false end; FIRE("GROUP_ROSTER_UPDATE")
assert(not next(B.Receptionist.active), "no waits left")
for i = 1, 25 do SlashCmdList.BACKISSUES("brainda") end
print("parade:", BackIssuesToast.body:GetText())
for _, occ in pairs(B.Receptionist.LINES) do for _, pool in pairs(occ) do for _, l in ipairs(pool) do
  assert(#l <= 150, "a line too long for the notice: " .. l)
  for _, w in ipairs({ "AFK", "keyboard", "player", "server", "game" }) do assert(not l:lower():find(w:lower()), "barred word in: " .. l) end
end end end
-- Lattice's IFEC packs are no longer read: their old magazines stay out
AetherUI_IFEC = { Register = function(m) LATTICE_SAW = m.packId end }
FIRE("ADDON_LOADED", "Lattice")
local before = #BackIssues.Items()
AetherUI_IFEC.Register({ packId = "Lattice_IFEC_Vanilla", apiVersion = 1, items = {
  { id = "ogler_037", type = "gossip", title = "The Orgrimmar Ogler", pages = { "a\\page-01", "a\\page-02" } } } })
assert(LATTICE_SAW == "Lattice_IFEC_Vanilla" and #BackIssues.Items() == before, "Lattice's magazines are not adopted")
-- a bad pack is refused, not fatal
print("bad pack:", BackIssues.Register({ packId = "x", apiVersion = 9, items = {} }))
-- a quarterly volume: each issue names its month, else the pack's pile
assert(BackIssues.Register({ packId = "BackIssues_2027_Q1", apiVersion = 2, pile = "2027-02", items = {
	{ id = "jan", title = "January's", pile = "2027-01", pages = { "v\\page-01" } },
	{ id = "feb", title = "February's", pages = { "v\\page-01" } } } }))
assert(B.Registry.byKey["BackIssues_2027_Q1:jan"].pile == "2027-01", "an issue's own pile")
assert(B.Registry.byKey["BackIssues_2027_Q1:feb"].pile == "2027-02", "else the pack's")
-- a crossword: click a square, write, turn, rub out, check, and it is kept
BackIssues.Register({ packId = "BackIssues_Proof", apiVersion = 2, displayName = "Proof", pile = "proof",
	fonts = items[1].fonts, items = { { id = "xw", title = "Crossword proof", pages = { {
		bg = "x\\page-01", w = 788, h = 1024, lines = {},
		grids = { { id = "xw", x = 100, y = 200, cell = 40, size = 24, font = "head", color = { 0, 0, 1 },
			rows = { "CAT#", "A#OX", "BAT#" } },
			{ id = "bad", x = 0, y = 0, cell = 10, rows = { "AB", "C" } } } } } } } })
assert(B.Reader:Open("BackIssues_Proof:xw"))
local G = B.Grid
assert(#G.grids == 1, "the good grid only: a broken one is ignored")
local g = G.grids[1]
assert(G.check:IsShown(), "Check shows on a page with a grid")
local c11 = g.cells[1][1]; c11:GetScript("OnClick")(c11, "LeftButton")
assert(G.sel and G.sel.dir == "A", "selected, across")
local e = G.input
for _, ch in ipairs({ "c", "a", "x" }) do e:GetScript("OnChar")(e, ch) end
assert(g.ans[1][1] == "C" and g.ans[1][2] == "A" and g.ans[1][3] == "X", "typed along the answer")
assert(G.sel.c == 3, "stops at the end of the answer")
e:GetScript("OnKeyDown")(e, "BACKSPACE"); assert(g.ans[1][3] == "", "rubbed out")
e:GetScript("OnChar")(e, "t")
c11:GetScript("OnClick")(c11, "LeftButton")
-- In the game the click takes the box's focus first, then the square hears it.
e:GetScript("OnEditFocusLost")(e); assert(not G.sel, "focus gone, pen down")
c11:GetScript("OnClick")(c11, "LeftButton")
assert(G.sel and G.sel.dir == "D", "a second click turns it down, though the focus went first")
G:Deselect(); local c13 = g.cells[1][3]; c13:GetScript("OnClick")(c13, "RightButton")
assert(G.sel.dir == "D", "right-click goes down")
c11:GetScript("OnClick")(c11, "LeftButton")
assert(G.sel.r == 1 and G.sel.c == 1 and G.sel.dir == "A", "left-click on another square writes across")
c11:GetScript("OnClick")(c11, "LeftButton"); assert(G.sel.dir == "D", "and again, down")
for _, ch in ipairs({ "c", "a", "b" }) do e:GetScript("OnChar")(e, ch) end
e:GetScript("OnTabPressed")(e)
assert(G.sel.r == 1 and G.sel.c == 3 and G.sel.dir == "D", "tab: 1 down to 2 down (" .. G.sel.r .. "," .. G.sel.c .. G.sel.dir .. ")")
for _, ch in ipairs({ "t", "o", "x" }) do e:GetScript("OnChar")(e, ch) end
G:Check(); assert(g.wrong[303] and not g.solved, "the wrong letter is marked")
e:GetScript("OnTabPressed")(e); assert(G.sel.dir == "A" and G.sel.r == 1, "tab wraps round to 1 across")
e:GetScript("OnTabPressed")(e); assert(G.sel.dir == "A" and G.sel.r == 3, "then 3 across")
e:GetScript("OnArrowPressed")(e, "RIGHT"); assert(G.sel.c == 2, "an arrow along the answer moves")
e:GetScript("OnChar")(e, "a"); e:GetScript("OnChar")(e, "t")
assert(not g.wrong[303], "writing over a wrong letter clears its mark")
G:Check(); assert(g.solved and G.check.label:GetText() == "Solved!", "solved")
print("grid saved:", BackIssuesDB.grids["BackIssues_Proof:xw/xw"])
assert(BackIssuesDB.grids["BackIssues_Proof:xw/xw"] == "CAT#A#O.BAT#", "kept: " .. tostring(BackIssuesDB.grids["BackIssues_Proof:xw/xw"]))
e:GetScript("OnEscapePressed")(e); assert(not G.sel, "escape puts the pen down")
B.Reader:Back(); B.Reader:Open("BackIssues_Proof:xw")
assert(B.Grid.grids[1].ans[3][3] == "T", "answers come back")
B.Reader:Close()
-- for a host UI: the button toggles the rack; Close on landing keeps the place
do
  BackIssues.Toggle(); assert(B.Rack:IsOpen() and BackIssues.IsOpen(), "the rack open counts as open")
  -- a host keeps the bottom band clear (Lattice's console, docked in flight)
  local rack = B.Rack.frame
  -- (the mock has no frame scale, so this checks the centring, not the fit)
  BackIssues.Reserve(UIParent:GetHeight() / 2)
  local _, _, _, _, ry = rack:GetPoint(1)
  assert(ry > 0, "reserved: the rack sits above the band " .. tostring(ry))
  BackIssues.Reserve(0)
  _, _, _, _, ry = rack:GetPoint(1)
  assert(ry == 0, "and given back, it is centred on the screen again")
  BackIssues.Toggle(); assert(not B.Rack:IsOpen() and BackIssues.IsOpen() == false)
  -- and the reader, opened into a reserved band, sits above it
  BackIssues.Reserve(UIParent:GetHeight() / 2)
  assert(BackIssues.Open(items[1].key))
  local _, _, _, _, gy = B.Reader.frame:GetPoint(1)
  assert(gy > 0, "the reader opens above the band " .. tostring(gy))
  B.Reader:Close(); BackIssues.Reserve(0)
  assert(BackIssues.Open(items[2].key)); B.Reader:Turn(1)
  assert(BackIssues.IsOpen(), "the reader open counts as open")
  local title, page = BackIssues.Place(); assert(title == items[2].title and page == 2, "place " .. tostring(page))
  local t2, p2 = BackIssues.Close(); assert(t2 == title and p2 == 2 and not B.Reader:IsOpen() and not B.Rack:IsOpen())
  assert(BackIssues.Place() == nil and BackIssues.Close() == nil, "nothing open")
  assert(BackIssues.Open(items[2].key) and B.Reader.page == 2, "and reopens at the kept page"); B.Reader:Close()
end
-- the welcome: once on first install, what's new once after an update, then quiet
local W = B.Welcome
BackIssuesDB.seenVersion = nil; BackIssuesToast:Hide(); W:Check()
assert(BackIssuesToast:IsShown() and BackIssuesToast.head:GetText() == "WELCOME TO THE WAITING ROOM", "welcome on first install")
assert(BackIssuesDB.seenVersion == B.version)
BackIssuesToast:Hide(); W:Check(); assert(not BackIssuesToast:IsShown(), "quiet once seen")
local saved = B.CHANGELOG
B.CHANGELOG = { { version = "0.3.0", date = "x", lines = { "New: three." } },
  { version = "0.2.0", date = "x", lines = { "New: two.", "Fixed: two." } },
  { version = "0.1.0", date = "x", lines = { "New: one." } } }
local got = W:Lines("0.1.0", 4); assert(#got == 3 and got[1] == "New: three.", "lines since 0.1.0")
assert(#W:Lines("0.1.0", 2) == 2 and #W:Lines("0.3.0", 4) == 0)
BackIssuesDB.seenVersion = "0.0.9"; W:Check()
assert(BackIssuesToast.head:GetText() == "WHAT'S NEW" and BackIssuesToast.body:GetText():find("New: three."), "what's new after an update")
SlashCmdList.BACKISSUES("notes")
B.CHANGELOG = saved; BackIssuesToast:Hide()
print("ERRORS", ERRORS or 0)
''')

# The notes: newest first, and the newest is the .toc's version (once there is one).
import re
toc_version = re.search(r'^## Version:\s*(\S+)', open(addon + '/BackIssues.toc').read(), re.M).group(1)
notes = L.eval('ADDON_TABLE.CHANGELOG')
first = notes[1] if notes is not None else None
failed = L.eval('ERRORS or 0') != 0
if first is not None and first['version'] != toc_version:
    print('CHANGELOG: the newest entry is %s, the .toc says %s' % (first['version'], toc_version))
    failed = True
if not failed:
    print('ALL CHECKS PASSED')
sys.exit(1 if failed else 0)
