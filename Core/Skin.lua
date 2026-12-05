--[[--------------------------------------------------------------------------
	Back Issues :: skin

	The waiting room's own chrome: surgery green, a red LED ticket counter,
	nothing frosted. Deliberately small, and deliberately the only file that
	knows what a panel or a button looks like, so a host UI can replace the
	lot. Lattice does that with BackIssues.SetSkin; see docs/CONTRACT.md.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Skin = {
	FONT = STANDARD_TEXT_FONT,
	c = {
		ground = { 0.204, 0.267, 0.247 },
		raised = { 0.267, 0.337, 0.310 },
		edge   = { 0.333, 0.404, 0.373 },
		text   = { 0.933, 0.953, 0.937 },
		dim    = { 0.765, 0.816, 0.784 },
		led    = { 1.000, 0.416, 0.302 },
		black  = { 0.047, 0.059, 0.055 },
		paper  = { 0.937, 0.914, 0.863 },
		red    = { 0.722, 0.000, 0.141 },
		strip  = { 0.749, 0.890, 0.816 },
		ink    = { 0.090, 0.075, 0.059 },
	},
}
B.Skin = Skin

function Skin.Fill(frame, color, layer)
	local t = frame:CreateTexture(nil, layer or "BACKGROUND")
	t:SetAllPoints(frame)
	t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	return t
end

local function edge(frame, color)
	local function line(p1, p2, w, h)
		local t = frame:CreateTexture(nil, "BORDER")
		t:SetColorTexture(color[1], color[2], color[3], 1)
		t:SetPoint(p1, frame, p1, 0, 0)
		t:SetPoint(p2, frame, p2, 0, 0)
		if w then t:SetWidth(w) end
		if h then t:SetHeight(h) end
		return t
	end
	line("TOPLEFT", "TOPRIGHT", nil, 1)
	line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
	line("TOPLEFT", "BOTTOMLEFT", 1, nil)
	line("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

function Skin.Panel(parent, name)
	local f = CreateFrame("Frame", name, parent)
	f.fill = Skin.Fill(f, Skin.c.ground)
	edge(f, Skin.c.edge)
	return f
end

function Skin.Text(parent, size, color, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(Skin.FONT, size or 12, "")
	fs:SetJustifyH(justify or "LEFT")
	local c = color or Skin.c.text
	fs:SetTextColor(c[1], c[2], c[3], 1)
	return fs
end

function Skin.Button(parent, label, w, h)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w or 80, h or 24)
	b.fill = Skin.Fill(b, Skin.c.raised)
	edge(b, Skin.c.edge)
	b.label = Skin.Text(b, 12, Skin.c.text, "CENTER")
	b.label:SetPoint("CENTER")
	b.label:SetText(label or "")
	b:SetScript("OnEnter", function(self)
		self.fill:SetColorTexture(Skin.c.edge[1], Skin.c.edge[2], Skin.c.edge[3], 1)
	end)
	b:SetScript("OnLeave", function(self)
		self.fill:SetColorTexture(Skin.c.raised[1], Skin.c.raised[2], Skin.c.raised[3], 1)
	end)
	return b
end

--- The LED ticket chip: "Now serving 041".
function Skin.Ticket(parent, number)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(38, 20)
	Skin.Fill(f, Skin.c.black)
	f.text = Skin.Text(f, 13, Skin.c.led, "CENTER")
	f.text:SetPoint("CENTER")
	f.text:SetText(number or "000")
	return f
end

--- Replace any of the above. Called by a host UI before our windows are built.
function BackIssues.SetSkin(overrides)
	if type(overrides) ~= "table" then return end
	for k, v in pairs(overrides) do Skin[k] = v end
	B:Fire("SKIN")
end
