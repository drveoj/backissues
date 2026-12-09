--[[--------------------------------------------------------------------------
	Back Issues :: options

	"The paperwork": one form in the rack's colours and fonts. Every control
	writes B.db at once; nothing waits for an OK. Opened by right-clicking
	the launcher, /bi options, or the button on the game's own AddOns page.

	    The magazine     how big the page is drawn (db.readerScale)
	                     how big the rack is (db.rackScale)
	    The receptionist the offer of a seat (db.prompt), which waits she
	                     notices (db.waits), moving the notice (db.toastAt)
	    The launcher     the minimap button (db.minimap.hide)
----------------------------------------------------------------------------]]

local ADDON, B = ...
local Skin = B.Skin

local Options = { controls = {} }
B.Options = Options

local W, H = 520, 646
local PAD = 36
local INNER = W - 2 * PAD

local ICON = "Interface\\AddOns\\BackIssues\\Media\\Textures\\icon"

local function rgb(c) return c[1], c[2], c[3] end

-- ---------------------------------------------------------------------------
-- controls
-- ---------------------------------------------------------------------------

--- A tick box with a label. get() and set(v) own the value.
local function Check(parent, label, get, set)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(INNER, 22)

	local box = CreateFrame("Frame", nil, b)
	box:SetSize(18, 18)
	box:SetPoint("LEFT")
	Skin.Fill(box, Skin.c.shadow)
	Skin.Edge(box, Skin.c.muted)
	b.tick = box:CreateTexture(nil, "ARTWORK")
	b.tick:SetPoint("TOPLEFT", 4, -4)
	b.tick:SetPoint("BOTTOMRIGHT", -4, 4)
	b.tick:SetColorTexture(rgb(Skin.c.slime))

	b.label = Skin.Text(b, 13, Skin.c.bone)
	b.label:SetPoint("LEFT", box, "RIGHT", 10, 0)
	b.label:SetText(label)

	function b:Sync() self.tick:SetShown(get() and true or false) end
	b:SetScript("OnClick", function(self)
		set(not get())
		self:Sync()
	end)
	b:SetScript("OnEnter", function(self) self.label:SetTextColor(rgb(Skin.c.slime)) end)
	b:SetScript("OnLeave", function(self) self.label:SetTextColor(rgb(Skin.c.bone)) end)
	return b
end

--- A labelled slider from lo to hi in steps; show(v) is the value's words.
local function Slide(parent, label, lo, hi, step, get, set, show)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(INNER, 46)

	f.label = Skin.Text(f, 13, Skin.c.bone)
	f.label:SetPoint("TOPLEFT")
	f.label:SetText(label)
	f.value = Skin.Text(f, 13, Skin.c.slime, "RIGHT")
	f.value:SetPoint("TOPRIGHT")

	local s = CreateFrame("Slider", nil, f)
	s:SetOrientation("HORIZONTAL")
	s:SetPoint("BOTTOMLEFT", 0, 2)
	s:SetPoint("BOTTOMRIGHT", 0, 2)
	s:SetHeight(20)
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(step)
	if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
	s:EnableMouseWheel(true)

	local track = s:CreateTexture(nil, "BACKGROUND")
	track:SetHeight(4)
	track:SetPoint("LEFT")
	track:SetPoint("RIGHT")
	track:SetColorTexture(rgb(Skin.c.line))
	local thumb = s:CreateTexture(nil, "OVERLAY")
	thumb:SetSize(10, 20)
	thumb:SetColorTexture(rgb(Skin.c.slime))
	s:SetThumbTexture(thumb)

	-- Scripts after the range: setting the range moves the value, and that
	-- must not be taken for the reader's choice.
	s:SetScript("OnValueChanged", function(_, v)
		v = math.floor(v / step + 0.5) * step
		set(v)
		f.value:SetText(show(v))
	end)
	s:SetScript("OnMouseWheel", function(self, delta)
		self:SetValue(math.max(lo, math.min(hi, get() + delta * step)))
	end)

	function f:Sync()
		local v = get()
		s:SetValue(v)
		self.value:SetText(show(v))
	end
	f.slider = s
	return f
end

local function percent(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end

-- ---------------------------------------------------------------------------
-- the form
-- ---------------------------------------------------------------------------

function Options:Build()
	if self.frame then return self.frame end
	local db = B.db

	local f = Skin.Panel(B.host or UIParent, "BackIssuesOptions")
	B.AboveFades(f)
	f:SetSize(W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	f:Hide()
	tinsert(UISpecialFrames, "BackIssuesOptions")
	self.frame = f

	-- Header band, as on the rack.
	local head = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	head:SetPoint("TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", -1, -1)
	head:SetHeight(112)
	head:SetColorTexture(rgb(Skin.c.shadow))
	local rule = f:CreateTexture(nil, "BORDER")
	rule:SetPoint("TOPLEFT", 0, -112)
	rule:SetPoint("TOPRIGHT", 0, -112)
	rule:SetHeight(1)
	rule:SetColorTexture(rgb(Skin.c.line))

	local logo = f:CreateTexture(nil, "ARTWORK")
	logo:SetSize(64, 64)
	logo:SetPoint("TOPLEFT", PAD - 8, -24)
	logo:SetTexture(ICON)

	local kicker = Skin.Text(f, 11, Skin.c.slime)
	kicker:SetPoint("TOPLEFT", PAD + 68, -30)
	kicker:SetText("BACK ISSUES. OPTIONS.")
	local title = Skin.Text(f, 44, Skin.c.bone, "LEFT", Skin.TITLE)
	title:SetPoint("TOPLEFT", PAD + 66, -42)
	title:SetText("The |cffa8f04apaperwork.|r")

	local close = Skin.Button(f, "x", 22, 22)
	close:SetPoint("TOPRIGHT", -10, -10)
	close:SetScript("OnClick", function() Options:Close() end)

	-- Stacks rows down the form from y.
	local y = 134
	local function section(text)
		local s = Skin.Text(f, 12, Skin.c.ember)
		s:SetPoint("TOPLEFT", PAD, -y)
		s:SetText(text)
		y = y + 26
	end
	local function row(control, h, indent)
		control:SetPoint("TOPLEFT", PAD + (indent or 0), -y)
		self.controls[#self.controls + 1] = control
		y = y + h
	end

	section("THE MAGAZINE")
	row(Slide(f, "How big the page is drawn", 0.4, 1.0, 0.05,
		function() return db.readerScale end,
		function(v)
			db.readerScale = v
			B.Reader:Size()
			if B.Reader:IsOpen() then B.Reader:Paint() end
		end, percent), 56)
	row(Slide(f, "How big the rack is", 0.6, 1.0, 0.05,
		function() return tonumber(db.rackScale) or 1 end,
		function(v)
			db.rackScale = v
			B.Rack:Rescale()
		end, percent), 62)

	section("THE RECEPTIONIST")
	row(Check(f, "Offer the rack when a wait starts",
		function() return db.prompt end,
		function(v) db.prompt = v end), 32)

	local notices = Skin.Text(f, 12, Skin.c.muted)
	notices:SetPoint("TOPLEFT", PAD, -y)
	notices:SetText("Keep an eye out when you're:")
	y = y + 24
	for _, w in ipairs({
		{ "battleground", "in a battleground queue" },
		{ "dead", "dead, and on your way back" },
		{ "group", "waiting for a group to fill" },
		{ "afk", "away from the keyboard" },
	}) do
		local kind = w[1]
		row(Check(f, w[2],
			function() return db.waits[kind] end,
			function(v) db.waits[kind] = v end), 26, 20)
	end

	-- Lattice's zen also answers stepping away, by fading the whole interface
	-- (B.ZenOnAway). Say what happens, so the two are not thought to fight.
	-- Shown only while Lattice has zen on AFK; Open re-checks it each time.
	local zen = Skin.Text(f, 11, Skin.c.slime)
	zen:SetPoint("TOPLEFT", PAD + 20, -y)
	zen:SetWidth(W - PAD * 2 - 20)
	zen:SetJustifyH("LEFT")
	zen:SetText("Lattice's Zen comes up when you step away. Brainda's notice, and anything you read, shows over it.")
	self.zenNote = zen
	y = y + 34

	y = y + 10
	local move = Skin.Button(f, "MOVE THE NOTICE", 180, 30, "outline")
	move:SetPoint("TOPLEFT", PAD, -y)
	move:SetScript("OnClick", function()
		B.Receptionist:BuildToast()
		B.Receptionist:Place()
		B.Receptionist:Seat("Drag this where you want it")
	end)
	local home = Skin.Button(f, "PUT IT BACK", 130, 30, "outline")
	home:SetPoint("LEFT", move, "RIGHT", 12, 0)
	home:SetScript("OnClick", function()
		B.Receptionist:BuildToast()
		B.Receptionist:Place(true)
	end)
	y = y + 52

	section("THE LAUNCHER")
	row(Check(f, "Show the button on the minimap",
		function() return not db.minimap.hide end,
		function(v) B.Launcher:SetHidden(not v) end), 32)

	return f
end

function Options:Sync()
	for _, c in ipairs(self.controls) do c:Sync() end
	if self.zenNote then self.zenNote:SetShown(B.ZenOnAway()) end
end

function Options:Open()
	local f = self:Build()
	self:Sync()
	f:Show()
	f:Raise()
	if not self.retexted and C_Timer and C_Timer.After then
		self.retexted = true
		C_Timer.After(0.2, function() Skin.Retext(f) end)
	end
end

function Options:Close()
	if self.frame then self.frame:Hide() end
end

function Options:IsOpen()
	return self.frame ~= nil and self.frame:IsShown()
end

function Options:Toggle()
	if self:IsOpen() then self:Close() else self:Open() end
end

-- ---------------------------------------------------------------------------
-- a page in the game's own AddOns settings, pointing here
-- ---------------------------------------------------------------------------

local function register()
	local stub = CreateFrame("Frame")
	stub.name = "Back Issues"

	local logo = stub:CreateTexture(nil, "ARTWORK")
	logo:SetSize(64, 64)
	logo:SetPoint("TOPLEFT", 16, -16)
	logo:SetTexture(ICON)
	local text = Skin.Text(stub, 14, Skin.c.bone)
	text:SetPoint("TOPLEFT", logo, "TOPRIGHT", 14, -6)
	text:SetText("Back Issues keeps its paperwork on its own form.")
	local open = Skin.Button(stub, "OPEN THE PAPERWORK", 220, 32, "primary")
	open:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -14)
	open:SetScript("OnClick", function()
		if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
		if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
			HideUIPanel(InterfaceOptionsFrame)
		end
		Options:Open()
	end)

	if Settings and Settings.RegisterCanvasLayoutCategory then
		local category = Settings.RegisterCanvasLayoutCategory(stub, stub.name)
		Settings.RegisterAddOnCategory(category)
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(stub)
	end
end

B:Listen("READY", function()
	local ok, err = pcall(register)
	if not ok then geterrorhandler()(err) end
end)
