--[[--------------------------------------------------------------------------
	Back Issues :: skin

	The waiting room's own chrome, in drveoj.com's colours and type (see
	docs/RACK.md, "Colours and fonts"). Deliberately the only file that knows
	what a panel or a button looks like, so a host UI can replace the lot.
	Lattice does that with BackIssues.SetSkin; see docs/CONTRACT.md.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local FONTS = [[Interface\AddOns\BackIssues\Media\Fonts\]]

local function hex(s)
	return {
		tonumber(s:sub(1, 2), 16) / 255,
		tonumber(s:sub(3, 4), 16) / 255,
		tonumber(s:sub(5, 6), 16) / 255,
	}
end

local c = {
	-- drveoj.com's tokens.
	ground = hex("0b1216"), -- header
	panel  = hex("121d23"), -- table
	shadow = hex("05090b"), -- ticker, LED board
	line   = hex("24363e"), -- rules, borders
	slime  = hex("a8f04a"), -- highlights, hover, primary button
	ember  = hex("ff9a3d"), -- ticker label
	alarm  = hex("ff6b4a"), -- LED numbers
	bone   = hex("e9e4d0"), -- text, paper scraps
	ink    = hex("1a1a12"), -- text on paper
	moss   = hex("3b5a12"), -- marker scrawl
	rust   = hex("7a1408"), -- marker scrawl, warnings
	muted  = hex("b9c4bb"), -- secondary text
}
-- The scaffold's names, kept so older callers (and host skins) still work.
c.raised, c.edge, c.text, c.dim = c.panel, c.line, c.bone, c.muted
c.led, c.black, c.paper, c.red, c.strip = c.alarm, c.shadow, c.bone, c.rust, c.slime

local Skin = {
	FONT = FONTS .. "SpecialElite-Regular.ttf",   -- labels, buttons, ticker
	TITLE = FONTS .. "GrenzeGotisch-Black.ttf",   -- the rack's title
	MARKER = FONTS .. "PermanentMarker-Regular.ttf", -- scrawl
	FALLBACK = STANDARD_TEXT_FONT,
	c = c,
}
B.Skin = Skin

-- LOAD THE CHROME FONTS NOW, not when the rack first opens. A text set in
-- the moment its font file first loads can stay blank while the client says
-- it is drawn (seen on Forever, December 2026: a different few texts blank
-- each first session, all there after a /reload). A hidden string per font,
-- set as the addon loads, has them ready long before anything is shown.
-- Skin.Warm does the same for a pack's fonts as the pack registers.
local warmed = {}

--- Load a font file now, on a hidden string, so text set in it later draws.
function Skin.Warm(path)
	if type(path) ~= "string" or warmed[path] then return end
	warmed[path] = true
	if not Skin.warm then
		local warm = CreateFrame("Frame", nil, UIParent)
		warm:SetSize(1, 1)
		warm:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -100, 100)
		warm:SetAlpha(0)
		Skin.warm = warm
	end
	local fs = Skin.warm:CreateFontString(nil, "OVERLAY")
	fs:SetFont(path, 14, "")
	fs:SetText("Back Issues HRRNNGH 0123456789")
end

for _, path in ipairs({ Skin.FONT, Skin.TITLE, Skin.MARKER }) do Skin.Warm(path) end

function Skin.Fill(frame, color, layer, alpha)
	local t = frame:CreateTexture(nil, layer or "BACKGROUND")
	t:SetAllPoints(frame)
	t:SetColorTexture(color[1], color[2], color[3], alpha or color[4] or 1)
	return t
end

--- A 1 px (or `w` px) border on all four sides, drawn inside the frame.
function Skin.Edge(frame, color, w, layer)
	w = w or 1
	local lines = {}
	local function line(p1, p2, horizontal)
		local t = frame:CreateTexture(nil, layer or "BORDER")
		t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
		t:SetPoint(p1, frame, p1, 0, 0)
		t:SetPoint(p2, frame, p2, 0, 0)
		if horizontal then t:SetHeight(w) else t:SetWidth(w) end
		lines[#lines + 1] = t
	end
	line("TOPLEFT", "TOPRIGHT", true)
	line("BOTTOMLEFT", "BOTTOMRIGHT", true)
	line("TOPLEFT", "BOTTOMLEFT", false)
	line("TOPRIGHT", "BOTTOMRIGHT", false)
	return lines
end

function Skin.Panel(parent, name)
	local f = CreateFrame("Frame", name, parent)
	f.fill = Skin.Fill(f, Skin.c.ground)
	Skin.Edge(f, Skin.c.line)
	return f
end

--- A FontString in one of the skin's fonts. A font the client cannot load
--  falls back to the game's own, so text never goes missing.
function Skin.Text(parent, size, color, justify, font, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	fs:SetFont(font or Skin.FONT, size or 12, "")
	if not fs:GetFont() then fs:SetFont(Skin.FALLBACK, size or 12, "") end
	fs:SetJustifyH(justify or "LEFT")
	local col = color or Skin.c.text
	fs:SetTextColor(col[1], col[2], col[3], 1)
	return fs
end

--- A button. style "primary" is slime with dark text and a glow; "outline"
--  is a muted 1 px border with bone text; the default is a plain panel
--  button for small controls (close, page arrows).
function Skin.Button(parent, label, w, h, style, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w or 80, h or 24)
	local primary, outline = style == "primary", style == "outline"
	local rest = primary and Skin.c.slime or Skin.c.panel
	local hover = primary and Skin.c.bone or Skin.c.line

	if primary then
		b.glow = b:CreateTexture(nil, "BACKGROUND", nil, -8)
		b.glow:SetPoint("TOPLEFT", -6, 6)
		b.glow:SetPoint("BOTTOMRIGHT", 6, -6)
		b.glow:SetColorTexture(Skin.c.slime[1], Skin.c.slime[2], Skin.c.slime[3], 0.18)
	end
	b.fill = Skin.Fill(b, rest, nil, outline and 0 or 1)
	Skin.Edge(b, outline and Skin.c.muted or (primary and Skin.c.slime or Skin.c.line))

	b.label = Skin.Text(b, size or 12, primary and Skin.c.ground or Skin.c.text, "CENTER")
	b.label:SetPoint("CENTER")
	b.label:SetText(label or "")

	b:SetScript("OnEnter", function(self)
		self.fill:SetColorTexture(hover[1], hover[2], hover[3], outline and 0.15 or 1)
	end)
	b:SetScript("OnLeave", function(self)
		self.fill:SetColorTexture(rest[1], rest[2], rest[3], outline and 0 or 1)
	end)
	return b
end

--- Sets every text in `frame` and its children again, unchanged. Backstop
--  for the fonts' first load (the warm-up above): a text that came out
--  blank then draws now. Windows call it once, shortly after first showing.
function Skin.Retext(frame)
	for _, r in ipairs({ frame:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "FontString" then
			local text = r:GetText()
			if text and text ~= "" then
				r:SetText("")
				r:SetText(text)
			end
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do Skin.Retext(child) end
end

--- The LED ticket chip: "Now serving 041".
function Skin.Ticket(parent, number)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(44, 22)
	Skin.Fill(f, Skin.c.shadow)
	Skin.Edge(f, Skin.c.line)
	f.text = Skin.Text(f, 15, Skin.c.alarm, "CENTER")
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
