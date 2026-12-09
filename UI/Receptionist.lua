--[[--------------------------------------------------------------------------
	Back Issues :: receptionist

	Notices when you start waiting for something unpleasant, offers the rack,
	and puts the magazine away when you are called.

	Each wait is a named detector that calls Begin and End. Which ones are on
	is B.db.waits. Flight paths are not here: those are IFEC's.

	WHAT IS KNOWN ON FOREVER (December 2026; see docs/PLAN.md, phase 1):
	    seen firing     PLAYER_DEAD, PLAYER_ALIVE, PLAYER_UNGHOST,
	                    RESURRECT_REQUEST (Tintean), GROUP_ROSTER_UPDATE
	    registers       every event below; UPDATE_BATTLEFIELD_STATUS is used
	                    by Skald on 16001 but not yet seen here
	    unseen          CONFIRM_SUMMON
	Tintean (E:\src\joev\tintean) records what fires. A detector whose
	event the client lacks never fires; nothing breaks.

	Two kinds of being called: End(kind, true) when the wait is over (the
	queue popped, you are alive), and Nudge() when you are wanted but the
	wait goes on (a resurrection offered, a summons).

	COMBAT ALWAYS CLOSES THE MAGAZINE, whatever is switched on.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Skin = B.Skin

local Receptionist = { active = {}, labels = {} }
B.Receptionist = Receptionist

local function enabled(kind)
	return B.db and B.db.waits and B.db.waits[kind]
end

local function anyActive()
	return next(Receptionist.active) ~= nil
end

--- What you are waiting for, bare: "Alterac Valley queue". Nil when not.
function Receptionist:Label()
	local kind = next(self.active)
	if not kind then return nil end
	return self.labels[kind] or kind
end

--- "Waiting: Alterac Valley queue", for the strip under the page.
function Receptionist:Describe()
	local label = self:Label()
	return label and ("Waiting: " .. label) or nil
end

-- ---------------------------------------------------------------------------
-- Brainda's lines. The copy is the press's house/receptionist/copy.md,
-- reviewed there; change it there first. One is picked at random each time.
-- {ticket} is the reader's ticket number, {who} whoever offers a rez.
-- ---------------------------------------------------------------------------

local LINES = {
	seat = {
		battleground = {
			"You're number {ticket}. We're on four.",
			"We'll call you. The last gentleman from that queue is in the corner. Don't wake him, he's sixty now.",
			"I'll put you down. Miss your name when they call it and it's the back of the queue. Their rules, not mine.",
		},
		dead = {
			"Take a ticket. The spirit healer is quicker, but she charges by the item.",
			"There's a box on the form for whose fault it was. Most people tick \"the healer\".",
			"Your body's still there. Do try to reach it before the patrol comes back round.",
		},
		group = {
			"Four of five? The fifth is two minutes away. He was two minutes away when I was alive.",
			"No healer yet? Somebody will shortly say bandages will do. I'll fetch the forms.",
			"One's gone to the bank, one's gone to train, and one's just been told he's the tank.",
		},
		afk = {
			"Go on. I'll put a sheet over you. It stops people challenging you to duels.",
			"Anyone who whispers, I'll say you're with the doctor. They'll stop whispering.",
		},
	},
	called = {
		battleground = {
			"Number {ticket}! The gates are open. The graveyard is just beside them, for convenience.",
			"Number {ticket}! Quickly, before they give your place away.",
		},
		dead = {
			"Alive again. See a blacksmith before that armour becomes purely decorative.",
			"Up you get. Mind whatever killed you. It's still standing exactly there.",
		},
		group = { "Your group's gone in. With you, for once. Off you go." },
		ready = { "Ready check. Say you're ready. Nobody is." },
	},
	wanted = {
		rez = { "{who} is offering to raise you. Say yes, dear. Your body is blocking the aisle." },
		summon = { "A summons. Go, before the warlock remembers what a soul shard costs." },
	},
}
LINES.seat.test, LINES.called.test = LINES.seat.battleground, LINES.called.battleground
Receptionist.LINES = LINES

--- One of Brainda's lines for `occasion` and `kind`, tokens filled; nil if
--  she has nothing to say about it.
function Receptionist:Line(occasion, kind, who)
	local pool = LINES[occasion] and LINES[occasion][kind]
	if not pool or #pool == 0 then return nil end
	local line = pool[math.random(#pool)]
	line = line:gsub("{ticket}", string.format("%03d", self.ticketNumber or 47))
	return (line:gsub("{who}", function() return who or "Someone" end))
end

-- ---------------------------------------------------------------------------
-- the notice: Brainda at her desk
-- ---------------------------------------------------------------------------

local PORTRAIT = [[Interface\AddOns\BackIssues\Media\Textures\brainda]]
local W, H, PIC = 400, 150, 126
local TEXT_W = W - PIC - 36

function Receptionist:BuildToast()
	if self.toast then return self.toast end

	local f = Skin.Panel(B.host or UIParent, "BackIssuesToast")
	B.AboveFades(f)
	f:SetFrameStrata("DIALOG")
	f:SetSize(W, H)
	f:SetClampedToScreen(true)
	f:Hide()

	-- MOVABLE, AND REMEMBERED. Its first home was top centre, which is where
	-- the game's own popups (Release Spirit, the battleground call) appear.
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint()
		B.db.toastAt = { point = point, rel = rel, x = x, y = y }
	end)
	-- Stored before it is placed: Place works on self.toast, and a frame with
	-- no anchor is never drawn. (It was placed while still nil, so the notice
	-- stayed invisible until the options' MOVE THE NOTICE placed it again.)
	self.toast = f
	self:Place()

	-- Brainda, behind her paperwork, in a 1 px frame.
	local pic = CreateFrame("Frame", nil, f)
	pic:SetSize(PIC, PIC)
	pic:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
	f.portrait = pic:CreateTexture(nil, "ARTWORK")
	f.portrait:SetAllPoints(pic)
	f.portrait:SetTexture(PORTRAIT)
	Skin.Edge(pic, Skin.c.line, 1, "OVERLAY")
	local name = Skin.Text(pic, 10, Skin.c.bone, "CENTER")
	name:SetPoint("BOTTOM", pic, "BOTTOM", 0, 4)
	name:SetText("BRAINDA, RECEPTION")
	local band = pic:CreateTexture(nil, "ARTWORK", nil, 1)
	band:SetColorTexture(0, 0, 0, 0.6)
	band:SetPoint("BOTTOMLEFT", pic, "BOTTOMLEFT", 1, 1)
	band:SetPoint("BOTTOMRIGHT", pic, "BOTTOMRIGHT", -1, 1)
	band:SetHeight(17)

	local x = PIC + 24
	f.ticket = Skin.Ticket(f, "047")
	f.ticket:SetPoint("TOPLEFT", f, "TOPLEFT", x, -12)

	f.small = Skin.Text(f, 10, Skin.c.dim)
	f.small:SetPoint("LEFT", f.ticket, "RIGHT", 8, 0)

	f.head = Skin.Text(f, 14, Skin.c.slime)
	f.head:SetPoint("TOPLEFT", f.ticket, "BOTTOMLEFT", 0, -7)
	f.head:SetWidth(TEXT_W)

	-- What she says.
	f.say = Skin.Text(f, 12, Skin.c.text)
	f.say:SetPoint("TOPLEFT", f.head, "BOTTOMLEFT", 0, -5)
	f.say:SetWidth(TEXT_W)
	f.say:SetSpacing(2)

	-- The plain facts: what you are waiting for, where your place is kept.
	f.body = Skin.Text(f, 10, Skin.c.dim)
	f.body:SetPoint("TOPLEFT", f.say, "BOTTOMLEFT", 0, -5)
	f.body:SetWidth(TEXT_W)

	f.yes = Skin.Button(f, "Browse the rack", 136, 22)
	f.yes:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", x, 12)
	f.yes:SetScript("OnClick", function()
		f:Hide()
		B.Rack:Open()
	end)

	f.no = Skin.Button(f, "Not now", 76, 22)
	f.no:SetPoint("LEFT", f.yes, "RIGHT", 8, 0)
	f.no:SetScript("OnClick", function() f:Hide() end)

	self.toast = f
	return f
end

-- Right of the screen, a little above the middle: clear of the popups at
-- top centre and of the action bars.
local TOAST_HOME = { point = "RIGHT", rel = "RIGHT", x = -60, y = 120 }

function Receptionist:Place(reset)
	local f = self.toast
	if not f then return end
	if reset then B.db.toastAt = nil end
	local at = B.db.toastAt or TOAST_HOME
	f:ClearAllPoints()
	f:SetPoint(at.point, UIParent, at.rel, at.x, at.y)
end

--- Fill the notice and size it to what it says.
function Receptionist:Show(small, head, say, facts, buttons)
	local f = self:BuildToast()
	f.ticket.text:SetText(string.format("%03d", self.ticketNumber or 47))
	f.small:SetText(small)
	f.head:SetText(head)
	f.say:SetText(say or "")
	f.body:SetText(facts or "")
	if buttons then f.yes:Show() f.no:Show() else f.yes:Hide() f.no:Hide() end
	local function h(fs) return (fs:GetText() or "") ~= "" and (fs:GetStringHeight() or 0) or 0 end
	local need = 12 + 22 + 7 + h(f.head) + 5 + h(f.say) + 5 + h(f.body)
		+ (buttons and (10 + 22) or 0) + 12
	f:SetHeight(math.max(H, math.ceil(need)))
	f:Show()
	return f
end

function Receptionist:Seat(label, kind)
	local say = self:Line("seat", kind)
	self:Show("Your ticket", "PLEASE TAKE A SEAT",
		say or ((label or "You are waiting") .. "."),
		say and label and ("Waiting: " .. label) or "Dr. Veoj is running slightly behind.",
		true)
end

local CALLED = "THE DOCTOR WILL SEE YOU NOW"

--- `occasion` is "called" (the wait is over) or "wanted" (someone wants you
--  while it goes on); `kind` picks Brainda's line; `who` names a rezzer.
function Receptionist:Call(reason, title, page, occasion, kind, who)
	local say = self:Line(occasion or "called", kind, who)
	local kept = title and ("Place kept: " .. title .. ", page " .. page .. ".") or nil
	local facts = (reason or "You have been called") .. "." .. (kept and (" " .. kept) or "")
	local head = occasion == "wanted" and "YOU'RE WANTED" or CALLED
	local f = self:Show("Now serving", head, say or "", facts, false)
	if C_Timer and C_Timer.After then
		local shown = f.say:GetText()
		C_Timer.After(8, function()
			if f.yes:IsShown() == false and f.say:GetText() == shown then f:Hide() end
		end)
	end
end

-- ---------------------------------------------------------------------------
-- waits
-- ---------------------------------------------------------------------------

--- A wait has started. Offers the rack, unless it is already in hand or
--  already offered. Every wait is offered, not only the first: "grouped"
--  can stay on for an hour of questing, and an AFK inside it must still be
--  seen.
function Receptionist:Begin(kind, label)
	if not enabled(kind) or self.active[kind] then return end
	if not anyActive() then self.ticketNumber = math.random(12, 480) end
	self.active[kind] = true
	self.labels[kind] = label
	B:Fire("WAIT")

	if B.db.prompt and not B.Reader:IsOpen() and not B.Rack:IsOpen()
		and not (self.toast and self.toast:IsShown())
		and not UnitAffectingCombat("player") then
		self:Seat(label, kind)
	end
end

--- A wait is over. `called` is true when the thing you were waiting for has
--  arrived (the queue popped, you were resurrected) and false when it merely
--  went away (you left the queue). `say` picks Brainda's line, if not `kind`.
function Receptionist:End(kind, called, reason, say)
	if not self.active[kind] then return end
	self.active[kind] = nil
	self.labels[kind] = nil
	B:Fire("WAIT")

	if not called then
		if not anyActive() and self.toast then self.toast:Hide() end
		return
	end

	local title, page = B.Reader:Place()
	local wasOpen = B.Reader:IsOpen() or B.Rack:IsOpen()
	B.Reader:Close()
	B.Rack:Close()
	if wasOpen or (self.toast and self.toast:IsShown()) then
		self:Call(reason, title, page, "called", say or kind)
	end
end

--- You are wanted, but the wait goes on: a resurrection offered, a summons.
--  If the magazine or the rack is open, put it away and say why; the game's
--  own popup asks the question. Whatever waits are switched on, because a
--  popup hidden behind a magazine is missed.
function Receptionist:Nudge(reason, say, who)
	if not (B.Reader:IsOpen() or B.Rack:IsOpen()) then return end
	local title, page = B.Reader:Place()
	B.Reader:Close()
	B.Rack:Close()
	self:Call(reason, title, page, "wanted", say, who)
end

-- Battleground queue.
local function battlefield()
	if not GetBattlefieldStatus then return end
	local queued, confirm, name
	local max = (GetMaxBattlefieldID and GetMaxBattlefieldID()) or 3
	for i = 1, max do
		local status, map = GetBattlefieldStatus(i)
		if status == "queued" then queued, name = true, name or map end
		if status == "confirm" then confirm, name = true, map end
	end
	if confirm then
		Receptionist:End("battleground", true, "Your battleground is ready")
	elseif queued then
		Receptionist:Begin("battleground", (name or "Battleground") .. " queue")
	else
		Receptionist:End("battleground", false)
	end
end
B:On("UPDATE_BATTLEFIELD_STATUS", battlefield)

-- Dead, waiting on a resurrection or the walk back.
local function dead()
	if UnitIsDeadOrGhost("player") then
		Receptionist:Begin("dead", "Dead, awaiting resurrection")
	else
		Receptionist:End("dead", true, "You are alive again")
	end
end
B:On("PLAYER_DEAD", dead)
B:On("PLAYER_ALIVE", dead)
B:On("PLAYER_UNGHOST", dead)

-- Someone offers to raise you. Seen firing on Forever by Tintean, with the
-- offerer's name. Declining keeps you dead, so the wait is not over.
B:On("RESURRECT_REQUEST", function(name)
	local who = name and name ~= "" and name or "Someone"
	Receptionist:Nudge(who .. " is offering to raise you", "rez", who)
end)

-- A warlock's summons, or a meeting stone's. Not yet seen firing on Forever.
B:On("CONFIRM_SUMMON", function()
	Receptionist:Nudge("A summons is waiting", "summon")
end)

-- In a group that has not gone anywhere yet. Loose on purpose and off by
-- default: "grouped, outside an instance" is also just questing with a friend.
local function group()
	local grouped = IsInGroup and IsInGroup()
	local inside = IsInInstance and IsInInstance()
	if grouped and not inside then
		Receptionist:Begin("group", "Group forming")
	else
		Receptionist:End("group", grouped and inside, "Your group has gone in")
	end
end
B:On("GROUP_ROSTER_UPDATE", group)

-- After a login, a /reload or a loading screen, ask afresh: a queue or a
-- death from before it is still a wait, and nothing else will say so.
B:On("PLAYER_ENTERING_WORLD", function()
	battlefield()
	dead()
	group()
end)
B:On("READY_CHECK", function()
	Receptionist:End("group", true, "Ready check", "ready")
end)

-- Away from keyboard.
B:On("PLAYER_FLAGS_CHANGED", function(unit)
	if unit ~= "player" then return end
	if UnitIsAFK and UnitIsAFK("player") then
		Receptionist:Begin("afk", "Stepped away")
	else
		Receptionist:End("afk", false)
	end
end)

-- Combat closes everything, enabled or not, and says nothing about it.
B:On("PLAYER_REGEN_DISABLED", function()
	B.Reader:Close()
	B.Rack:Close()
	if Receptionist.toast then Receptionist.toast:Hide() end
end)

-- ---------------------------------------------------------------------------
-- for testing without a queue: /bi seat and /bi called
-- ---------------------------------------------------------------------------

--- /bi brainda: every line of hers in turn, on the notice it belongs to.
local PARADE = {
	{ "seat", "battleground" }, { "seat", "dead" }, { "seat", "group" }, { "seat", "afk" },
	{ "called", "battleground" }, { "called", "dead" }, { "called", "group" }, { "called", "ready" },
	{ "wanted", "rez" }, { "wanted", "summon" },
}
function Receptionist:Parade()
	local all = {}
	for _, p in ipairs(PARADE) do
		for i, line in ipairs(LINES[p[1]][p[2]]) do all[#all + 1] = { p[1], p[2], line } end
	end
	self.paraded = (self.paraded or 0) % #all + 1
	local occasion, kind, line = unpack(all[self.paraded])
	self.ticketNumber = self.ticketNumber or math.random(12, 480)
	line = line:gsub("{ticket}", string.format("%03d", self.ticketNumber)):gsub("{who}", "Mortis")
	local tag = string.format("%d of %d: %s, %s", self.paraded, #all, occasion, kind)
	if occasion == "seat" then
		self:Show("Your ticket", "PLEASE TAKE A SEAT", line, tag, true)
	else
		self:Show("Now serving", occasion == "wanted" and "YOU'RE WANTED" or CALLED, line, tag, false)
	end
end

function Receptionist:Pretend(begin)
	if begin then
		self.active.test = nil
		local was = B.db.waits.test
		B.db.waits.test = true
		self:Begin("test", "Alterac Valley queue")
		B.db.waits.test = was
	else
		if not self.active.test then self.active.test = true end
		self:End("test", true, "Your battleground is ready")
	end
end
