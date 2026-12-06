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
-- the two notices
-- ---------------------------------------------------------------------------

function Receptionist:BuildToast()
	if self.toast then return self.toast end

	local f = Skin.Panel(B.host or UIParent, "BackIssuesToast")
	f:SetFrameStrata("DIALOG")
	f:SetSize(300, 128)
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
	self:Place()

	f.ticket = Skin.Ticket(f, "047")
	f.ticket:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)

	f.small = Skin.Text(f, 10, Skin.c.dim)
	f.small:SetPoint("LEFT", f.ticket, "RIGHT", 8, 0)

	f.head = Skin.Text(f, 16, Skin.c.text)
	f.head:SetPoint("TOPLEFT", f.ticket, "BOTTOMLEFT", 0, -8)
	f.head:SetWidth(276)

	f.body = Skin.Text(f, 11, Skin.c.dim)
	f.body:SetPoint("TOPLEFT", f.head, "BOTTOMLEFT", 0, -4)
	f.body:SetWidth(276)

	f.yes = Skin.Button(f, "Browse the rack", 150, 24)
	f.yes:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, 12)
	f.yes:SetScript("OnClick", function()
		f:Hide()
		B.Rack:Open()
	end)

	f.no = Skin.Button(f, "Not now", 80, 24)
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

function Receptionist:Seat(label)
	local f = self:BuildToast()
	f.ticket.text:SetText(string.format("%03d", self.ticketNumber or 47))
	f.small:SetText("Your ticket")
	f.head:SetText("PLEASE TAKE A SEAT")
	f.body:SetText((label or "You are waiting") .. ". Dr. Veoj is running slightly behind.")
	f.yes:Show()
	f.no:Show()
	f:Show()
end

function Receptionist:Call(reason, title, page)
	local f = self:BuildToast()
	f.ticket.text:SetText(string.format("%03d", self.ticketNumber or 47))
	f.small:SetText("Now serving")
	f.head:SetText("THE DOCTOR WILL SEE YOU NOW")
	local kept = title and ("Place kept: " .. title .. ", page " .. page .. ".") or ""
	f.body:SetText((reason or "You have been called") .. ". " .. kept)
	f.yes:Hide()
	f.no:Hide()
	f:Show()
	if C_Timer and C_Timer.After then
		C_Timer.After(6, function()
			if f.head:GetText() == "THE DOCTOR WILL SEE YOU NOW" then f:Hide() end
		end)
	end
end

-- ---------------------------------------------------------------------------
-- waits
-- ---------------------------------------------------------------------------

--- A wait has started. Offers the rack once, when the first wait begins.
function Receptionist:Begin(kind, label)
	if not enabled(kind) or self.active[kind] then return end
	local first = not anyActive()
	self.active[kind] = true
	self.labels[kind] = label
	B:Fire("WAIT")
	if not first then return end

	self.ticketNumber = math.random(12, 480)
	if B.db.prompt and not B.Reader:IsOpen() and not B.Rack:IsOpen()
		and not UnitAffectingCombat("player") then
		self:Seat(label)
	end
end

--- A wait is over. `called` is true when the thing you were waiting for has
--  arrived (the queue popped, you were resurrected) and false when it merely
--  went away (you left the queue).
function Receptionist:End(kind, called, reason)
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
		self:Call(reason, title, page)
	end
end

--- You are wanted, but the wait goes on: a resurrection offered, a summons.
--  If the magazine or the rack is open, put it away and say why; the game's
--  own popup asks the question. Whatever waits are switched on, because a
--  popup hidden behind a magazine is missed.
function Receptionist:Nudge(reason)
	if not (B.Reader:IsOpen() or B.Rack:IsOpen()) then return end
	local title, page = B.Reader:Place()
	B.Reader:Close()
	B.Rack:Close()
	self:Call(reason, title, page)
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
	Receptionist:Nudge((name and name ~= "" and name or "Someone") .. " is offering to raise you")
end)

-- A warlock's summons, or a meeting stone's. Not yet seen firing on Forever.
B:On("CONFIRM_SUMMON", function()
	Receptionist:Nudge("A summons is waiting")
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
	Receptionist:End("group", true, "Ready check")
end)

-- Away from keyboard.
B:On("PLAYER_FLAGS_CHANGED", function(unit)
	if unit ~= "player" then return end
	if UnitIsAFK and UnitIsAFK("player") then
		Receptionist:Begin("afk", "Away")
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
