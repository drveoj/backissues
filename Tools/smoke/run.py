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
local items = BackIssues.Items()
print("items", #items, items[1] and items[1].key)
assert(#items == 6, "the starter pile: Take a Hearth 14, Rez Me Up! 9, What Mount? 1, the Journal 3.2, Puzzle Corner 31 and Hearsay! 1")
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
assert(#B.Rack.rest == 11, "six stand-ins and the other five starter issues beside the hero")
print("hero now", B.Rack.hero.key, "| slot 1", B.Rack.slots[1].item.title, "|", B.Rack.frame.dig.text:GetText())
assert(B.Rack.frame.dig.text:GetText() == "5 MORE UNDERNEATH", "six on the table, five underneath")
assert(B.Rack.slots[6]:IsShown() and B.Rack.under[3]:IsShown(), "the pile and what peeks out under it")
local card = B.Rack.slots[1]
card:GetScript("OnEnter")(card); card:GetScript("OnUpdate")(card, 0.1); card:GetScript("OnUpdate")(card, 0.1)
assert(card.t == 1, "hover finishes"); card:GetScript("OnLeave")(card); card:GetScript("OnUpdate")(card, 1)
assert(card.t == 0)
B.Rack:Page(1); print("dug: slot 1", B.Rack.slots[1].item.title, "|", B.Rack.frame.dig.text:GetText())
assert(B.Rack.slots[5]:IsShown() and not B.Rack.slots[6]:IsShown(), "five left at the bottom")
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
-- legacy: a Lattice-style pack registering after us
AetherUI_IFEC = { Register = function(m) LATTICE_SAW = m.packId end }
FIRE("ADDON_LOADED", "Lattice")
AetherUI_IFEC.Register({ packId = "Lattice_IFEC_Vanilla", apiVersion = 1, items = {
  { id = "song", type = "music", title = "Song", segments = {} },
  { id = "ogler_037", type = "gossip", title = "The Orgrimmar Ogler", pages = { "a\\page-01", "a\\page-02" } } } })
print("legacy:", LATTICE_SAW, #BackIssues.Items(), BackIssues.Items()[2] and BackIssues.Items()[2].key)
assert(B.Reader:Open("legacy:Lattice_IFEC_Vanilla:ogler_037"))
B.Reader:Close(); B.Rack:Open()
print("hero with legacy:", B.Rack.hero.key)
assert(not B.Rack.hero.packId:match("^legacy:"), "Lattice's old issues never take the top of the pile from ours")
B.Rack:Close()
-- a bad pack is refused, not fatal
print("bad pack:", BackIssues.Register({ packId = "x", apiVersion = 9, items = {} }))
print("ERRORS", ERRORS or 0)
''')
