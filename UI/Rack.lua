--[[--------------------------------------------------------------------------
	Back Issues :: rack

	The waiting room of Dr. Veoj's surgery: the table with the pile on it.
	Built to docs/RACK.md and docs/mockups/rack.png; every position below is
	a design pixel of that 1120 by 880 mockup, measured from its top-left.

	One hero ("top of the pile") and, beside it, the pile itself: six covers
	heaped at angles, each over the one before, with the next few peeking
	out from underneath and a note saying how many more are down there.
	Clicking the note or a peeking cover, or the mouse wheel, digs: the next
	six are dealt out of the heap. At the bottom, the next dig goes back to
	the top. The hero stays.

	Angles are written as the mockup's CSS degrees (positive is clockwise) and
	negated on the way in: SetRotation is anticlockwise.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Skin = B.Skin

local Rack = { slots = {}, first = 1 }
B.Rack = Rack

local W, H = 1120, 880
local TAGLINE = "Please put it back when you're called for your experiment...sorry...we mean treatment..."
local HOVER_TIME, LIFT, GROW = 0.18, 14, 0.05

local HERO = { x = 70, y = 176, w = 300, h = 390, deg = -4 }
-- The pile: six covers in two loose rows, overlapping, each drawn over the
-- one before.
local SCATTER = {
	{ x = 556, y = 176, w = 200, h = 260, deg = -7 },
	{ x = 722, y = 168, w = 200, h = 260, deg = 4 },
	{ x = 880, y = 186, w = 200, h = 260, deg = -3 },
	{ x = 584, y = 432, w = 200, h = 260, deg = 5 },
	{ x = 748, y = 420, w = 200, h = 260, deg = -4 },
	{ x = 878, y = 446, w = 200, h = 260, deg = 7 },
}
-- Underneath: the next few, only their edges showing past the six.
local UNDER = {
	{ x = 556, y = 512, w = 200, h = 260, deg = -15 },
	{ x = 714, y = 536, w = 200, h = 260, deg = 9 },
	{ x = 532, y = 300, w = 200, h = 260, deg = -12 },
}
-- The note on the pile, and where a dig deals cards from.
local DIG = { x = 852, y = 712, w = 214, h = 70, deg = -3 }
local DEAL_FROM = { x = 960, y = 760 }
local DEAL_TIME, DEAL_GAP = 0.26, 0.16

local function host()
	return B.host or UIParent
end

local function rgb(col, a)
	return col[1], col[2], col[3], a or 1
end

-- A turned region must not be snapped to the pixel grid. The client snaps
-- textures to whole pixels by default, which is right for UI drawn square to
-- the screen and wrong for anything at an angle: the snap undoes the
-- filtering that smooths a turned edge, at every resolution. WeakAuras turns
-- it off the same way for its rotated textures.
local function unsnap(region)
	if region.SetSnapToPixelGrid then pcall(region.SetSnapToPixelGrid, region, false) end
	if region.SetTexelSnappingBias then pcall(region.SetTexelSnappingBias, region, 0) end
end

local unsnapped = setmetatable({}, { __mode = "k" })

local function turn(region, rad)
	if not unsnapped[region] then
		unsnap(region)
		unsnapped[region] = true
	end
	if region.SetRotation then pcall(region.SetRotation, region, rad) end
end

local function cssAngle(deg)
	return -math.rad(deg or 0)
end

--- Top-left placement in design pixels.
local function at(region, parent, x, y, w, h)
	region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	if w and h then region:SetSize(w, h) elseif w then region:SetWidth(w) end
end

-- Rotated edges are smoothed the way Lattice smooths its circles: shapes are
-- textures whose own alpha falls away at the edge, tinted by vertex colour,
-- so the GPU's filtering softens the edge. A flat colour quad turned by a few
-- degrees has a stair-stepped edge. Each white shape below has a two-texel
-- ramp at its edge and is sized near the screen pixels it is drawn at: the
-- client builds no mipmaps, so a texture shrunk much below its own size
-- skips its ramp and the edge comes out hard again. SOFT falls off over its
-- outer ~6% (shadows and glows, where blur is the point).
local TEX = [[Interface\AddOns\BackIssues\Media\Textures\]]
local CARD, SCRAP, TAB = TEX .. "card", TEX .. "scrap", TEX .. "tab"
local SOFT = TEX .. "soft"

local function shape(t, path, col, a)
	t:SetTexture(path)
	t:SetVertexColor(col[1], col[2], col[3], a or 1)
	return t
end

local function solid(parent, col, x, y, w, h, layer, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
	t:SetColorTexture(rgb(col))
	at(t, parent, x, y, w, h)
	return t
end

-- ---------------------------------------------------------------------------
-- what goes on the table
-- ---------------------------------------------------------------------------

local function coverOf(item)
	if item.cover then return item.cover end
	local first = item.pages[1]
	if type(first) == "string" then return first end
	return first and first.bg
end

--- The cover's headline: an explicit `headline`, else the largest type on
--  page one, read in order. Tokens filled, so it reads as the page does.
local function headlineOf(item)
	local text = item.headline
	if not text then
		local first = item.pages[1]
		local lines = type(first) == "table" and first.lines or nil
		if lines then
			local big = 0
			for _, l in ipairs(lines) do
				if not l.wrap and (l.size or 0) > big then big = l.size end
			end
			local parts = {}
			for _, l in ipairs(lines) do
				if not l.wrap and l.size == big and l.text then parts[#parts + 1] = l.text end
			end
			if #parts > 0 then text = table.concat(parts, " ") end
		end
	end
	text = text or item.title or ""
	if B.Tokens and B.Tokens.Fill then text = B.Tokens:Fill(text) end
	return text
end
Rack.headlineOf = headlineOf

local function finished(item)
	local p = B.db and B.db.progress and B.db.progress[item.key]
	return p and p.done
end

-- A pile named like "2026-12" sorts by date; anything else ("starter") is
-- older than every dated pile.
local function pileKey(item)
	local pile = item.pile
	if type(pile) == "string" and pile:match("^%d%d%d%d%-%d%d") then return pile end
	return "0"
end

--- The issue read most recently, finished or not, or nil.
local function lastRead(items)
	local last, lastSeq
	for _, item in ipairs(items) do
		local p = B.db and B.db.progress and B.db.progress[item.key]
		if p and (not lastSeq or (p.seq or 0) > lastSeq) then last, lastSeq = item, p.seq or 0 end
	end
	return last
end
Rack.lastRead = lastRead

--- The hero: the issue you read last, where you left off (Joe, 9 December
--  2026: reading Highborne to the end and putting it down, he expected it
--  back on top, not the puzzle book he had started earlier). Until a newer
--  pile arrives: then its newest unfinished issue, until you open one from
--  it. With nothing read, the newest unfinished issue in the newest pile;
--  if all are finished, the newest. "Newest" within a pile is the last the
--  pack lists. Returns the hero and the rest, in rack order.
function Rack:Arrange(items)
	local hero, heroAt, heroKey
	local newest, newestAt, newestKey
	for i, item in ipairs(items) do
		local key = pileKey(item)
		if not newest or key > newestKey or (key == newestKey and i > newestAt) then
			newest, newestAt, newestKey = item, i, key
		end
		if not finished(item) then
			if not hero or key > heroKey or (key == heroKey and i > heroAt) then
				hero, heroAt, heroKey = item, i, key
			end
		end
	end
	hero = hero or newest
	local last = lastRead(items)
	if last and not (hero and pileKey(hero) > pileKey(last)) then hero = last end
	local rest = {}
	for _, item in ipairs(items) do
		if item ~= hero then rest[#rest + 1] = item end
	end
	return hero, rest
end

-- ---------------------------------------------------------------------------
-- a magazine on the table
-- ---------------------------------------------------------------------------

-- Everything a card draws, each anchored by insets so resizing the card
-- (the hover grow) resizes the lot, and each rotated about the card's
-- centre, which is also its own.
local function inset(t, card, d)
	t:SetPoint("TOPLEFT", card, "TOPLEFT", -d, d)
	t:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", d, -d)
end

local function buildCard(parent, spec)
	local b = CreateFrame("Button", nil, parent)
	b.spec = spec
	b.rad = cssAngle(spec.deg)
	b.t = 0
	b.deal, b.spin = 1, 0 -- in place; see poseCard
	b.parts = {}

	local function part(layer, sub)
		local t = b:CreateTexture(nil, layer, nil, sub)
		b.parts[#b.parts + 1] = t
		return t
	end

	-- A soft drop shadow, 14 down, as the mockup's.
	b.shadow = shape(part("BACKGROUND", -8), SOFT, { 0, 0, 0 }, 0.7)
	b.shadow:SetPoint("TOPLEFT", b, "TOPLEFT", -20, 20 - 14)
	b.shadow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 20, -20 - 14)

	-- The slime glow and the 3 px outline. Shown when lit.
	b.glow = { shape(part("BACKGROUND", -6), SOFT, Skin.c.slime, 0.45) }
	inset(b.glow[1], b, 24)
	b.outline = shape(part("BORDER"), CARD, Skin.c.slime)
	inset(b.outline, b, 5) -- CARD's edge sits ~2 texels in: 3 px of outline show

	b.paper = shape(part("ARTWORK", -1), CARD, Skin.c.bone)
	inset(b.paper, b, 2)

	-- The press gives the cover a clear border texel too (see press.py).
	b.cover = part("ARTWORK", 1)
	inset(b.cover, b, 2) -- the press fades the cover's edge in ~3 of 512 texels

	-- No texture to draw: the title on the paper.
	b.plain = Skin.Text(b, 16, Skin.c.ink, "CENTER")
	b.plain:SetPoint("CENTER")
	b.plain:SetWidth(spec.w - 28)

	b:SetScript("OnClick", function(self)
		if self.item then B.Reader:Open(self.item) end
	end)
	return b
end

local function lightCard(b, on)
	b.outline:SetShown(on)
	for _, g in ipairs(b.glow) do g:SetShown(on) end
end

--- Lay a card out for hover progress t (0 at rest, 1 fully lifted), and
--  for its deal (b.deal: below 0 waiting its turn, 0 to 1 travelling from
--  the heap, 1 in place).
local function poseCard(b, t)
	local s = b.spec
	local grow = 1 + GROW * t
	local cx, cy = s.x + s.w / 2, s.y + s.h / 2
	local d = math.max(0, math.min(1, b.deal))
	local e = 1 - (1 - d) ^ 3
	cx = cx + (1 - e) * (DEAL_FROM.x - cx)
	cy = cy + (1 - e) * (DEAL_FROM.y - cy)
	b:ClearAllPoints()
	b:SetPoint("CENTER", b:GetParent(), "TOPLEFT", cx, -cy + LIFT * t)
	b:SetSize(s.w * grow, s.h * grow)
	b:SetAlpha(math.max(0, math.min(1, b.deal * 4)))
	local rad = b.rad * (1 - t) + (1 - e) * b.spin
	for _, p in ipairs(b.parts) do turn(p, rad) end
	turn(b.plain, rad)
end

local function animate(b, elapsed)
	local goal = b.hovered and 1 or 0
	local step = (elapsed or 0) / HOVER_TIME
	if b.t < goal then b.t = math.min(goal, b.t + step) else b.t = math.max(goal, b.t - step) end
	if b.deal < 1 then b.deal = math.min(1, b.deal + (elapsed or 0) / DEAL_TIME) end
	poseCard(b, b.t)
	if b.t == goal and b.deal >= 1 then b:SetScript("OnUpdate", nil) end
end

local function hoverable(b)
	b:SetScript("OnEnter", function(self)
		self.hovered = true
		self:SetFrameLevel(self.restLevel + 20)
		lightCard(self, true)
		self:SetScript("OnUpdate", animate)
	end)
	b:SetScript("OnLeave", function(self)
		self.hovered = false
		self:SetFrameLevel(self.restLevel)
		lightCard(self, false)
		self:SetScript("OnUpdate", animate)
	end)
end

local function fillCard(b, item)
	b.item = item
	if not item then b:Hide(); return end
	local cover = coverOf(item)
	if cover then
		b.cover:SetTexture(cover)
		-- A `cover` is page one squeezed square: drawn whole on a card of
		-- the page's shape, it comes back to shape. Without one, page one's
		-- background: a portrait page sits in the texture's top-left; an
		-- old square page shows its middle.
		local first = item.pages[1]
		local pw = type(first) == "table" and tonumber(first.w)
		local ph = type(first) == "table" and tonumber(first.h)
		if item.cover then
			b.cover:SetTexCoord(0, 1, 0, 1)
		elseif pw and ph then
			b.cover:SetTexCoord(0, pw / 1024, 0, ph / 1024)
		else
			local a = b.spec.w / b.spec.h
			b.cover:SetTexCoord((1 - a) / 2, 1 - (1 - a) / 2, 0, 1)
		end
		b.cover:Show()
		b.plain:SetText("")
	else
		b.cover:Hide()
		b.plain:SetText(item.title or "")
	end
	b:Show()
end

-- ---------------------------------------------------------------------------
-- a rotated scrap: a filled box with text lines on it, all turned together
-- ---------------------------------------------------------------------------

--- Places a child's centre at (dx, dy) from the scrap's centre, before the
--  turn; y down, as in the mockup.
local function onScrap(scrap, region, dx, dy, rad)
	local c, s = math.cos(rad), math.sin(rad)
	-- Rotating the offset anticlockwise by rad in y-up coordinates.
	local x, y = dx, -dy
	region:ClearAllPoints()
	region:SetPoint("CENTER", scrap, "CENTER", x * c - y * s, x * s + y * c)
	turn(region, rad)
end

local function buildScrap(parent, x, y, w, h, deg, col)
	local f = CreateFrame("Frame", nil, parent)
	at(f, parent, x, y, w, h)
	f.rad = cssAngle(deg)
	f.w, f.h = w, h

	f.shadow = shape(f:CreateTexture(nil, "BACKGROUND", nil, -2), SOFT, { 0, 0, 0 }, 0.6)
	f.shadow:SetSize(w + 30, h + 30)
	onScrap(f, f.shadow, 0, 7, f.rad)

	f.fill = shape(f:CreateTexture(nil, "BACKGROUND"), SCRAP, col)
	f.fill:SetSize(w + 2, h + 2)
	onScrap(f, f.fill, 0, 0, f.rad)
	return f
end

--- A text line on a scrap, its top-left at (x, y) inside the scrap.
local function scrapText(f, text, x, y, w, size, col, font, extraDeg)
	local fs = Skin.Text(f, size, col, "LEFT", font)
	fs:SetWidth(w)
	fs:SetText(text)
	local h = fs:GetStringHeight() or size
	onScrap(f, fs, x + w / 2 - f.w / 2, y + h / 2 - f.h / 2, f.rad + cssAngle(extraDeg))
	return fs
end

-- ---------------------------------------------------------------------------
-- the room
-- ---------------------------------------------------------------------------

local function fitScale()
	local pw = UIParent:GetWidth() or 1365
	-- Less a band a host keeps clear at the bottom (BackIssues.Reserve).
	local ph = (UIParent:GetHeight() or 768) - B.Reserved()
	local s = math.min(1, 0.92 * ph / H, 0.92 * pw / W)
	local want = B.db and tonumber(B.db.rackScale)
	return want and s * want or s
end

local function buildHeader(f)
	local kicker = Skin.Text(f, 13, Skin.c.slime)
	at(kicker, f, 60, 30)
	kicker:SetText("THE SURGERY OF DR. VEOJ. WAITING ROOM.")

	local title = Skin.Text(f, 76, Skin.c.bone, "LEFT", Skin.TITLE)
	at(title, f, 60, 44)
	title:SetText("Back Issues. |cffa8f04aTake one.|r")
	if title.SetWordWrap then title:SetWordWrap(false) end

	local tag = Skin.Text(f, 12, Skin.c.muted)
	at(tag, f, 60, 126)
	tag:SetText(TAGLINE)

	-- The LED board: 236 wide, its right edge 60 from the right.
	local led = CreateFrame("Frame", nil, f)
	at(led, f, W - 60 - 236, 34, 236, 90)
	led.glow = led:CreateTexture(nil, "BACKGROUND", nil, -2)
	led.glow:SetPoint("TOPLEFT", -12, 12)
	led.glow:SetPoint("BOTTOMRIGHT", 12, -12)
	led.glow:SetColorTexture(rgb(Skin.c.alarm, 0.07))
	Skin.Fill(led, Skin.c.shadow)
	Skin.Edge(led, Skin.c.line, 2)

	local function row(label, top)
		local l = Skin.Text(led, 11, Skin.c.muted)
		l:SetPoint("TOPLEFT", led, "TOPLEFT", 16, -(top + 14))
		l:SetText(label)
		local n = Skin.Text(led, 30, Skin.c.alarm, "RIGHT")
		n:SetPoint("TOPRIGHT", led, "TOPRIGHT", -16, -top)
		return n
	end
	f.serving = row("NOW SERVING", 10)
	f.you = row("YOU ARE", 48)

	f.close = Skin.Button(f, "x", 22, 20)
	f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)
	f.close:SetScript("OnClick", function() Rack:Close() end)
end

local function buildPile(f)
	f.hero = buildCard(f, HERO)
	f.hero.restLevel = f:GetFrameLevel() + 5
	f.hero:SetFrameLevel(f.hero.restLevel)
	lightCard(f.hero, true)
	poseCard(f.hero, 0)

	-- The tab above the hero.
	local tab = CreateFrame("Frame", nil, f)
	tab:SetFrameLevel(f.hero.restLevel + 2)
	tab.text = Skin.Text(tab, 11, Skin.c.ground)
	tab.text:SetText("TOP OF THE PILE")
	local tw = (tab.text:GetStringWidth() or 100) + 18
	at(tab, f, 70, 152, tw, 21)
	tab.fill = shape(tab:CreateTexture(nil, "BACKGROUND"), TAB, Skin.c.slime)
	tab.fill:SetSize(tw + 2, 23)
	onScrap(tab, tab.fill, 0, 0, cssAngle(HERO.deg))
	onScrap(tab, tab.text, 0, 0, cssAngle(HERO.deg))

	-- Underneath first, so the six lie over them; a click on one digs.
	Rack.under = {}
	for i, spec in ipairs(UNDER) do
		local card = buildCard(f, spec)
		card.restLevel = f:GetFrameLevel() + 3
		card:SetFrameLevel(card.restLevel)
		lightCard(card, false)
		poseCard(card, 0)
		card:SetScript("OnClick", function() Rack:Page(1) end)
		card:SetScript("OnEnter", function() if f.dig then f.dig.lit(true) end end)
		card:SetScript("OnLeave", function() if f.dig then f.dig.lit(false) end end)
		Rack.under[i] = card
	end

	-- The six, each over the one before; a lifted card goes over them all.
	for i, spec in ipairs(SCATTER) do
		local card = buildCard(f, spec)
		card.restLevel = f:GetFrameLevel() + 10 + i * 2
		card:SetFrameLevel(card.restLevel)
		lightCard(card, false)
		hoverable(card)
		poseCard(card, 0)
		Rack.slots[i] = card
	end

	-- Brianz's scrap of paper, over the hero's corner.
	local scrap = buildScrap(f, 330, 540, 214, 100, 4, Skin.c.bone)
	scrap:SetFrameLevel(f.hero.restLevel + 3)
	scrapText(scrap, "HRRNNGH!", 14, 12, 186, 27, Skin.c.moss, Skin.MARKER)
	scrapText(scrap, "Brianz recommends this one. Or wants to eat it. We have never established which.",
		14, 46, 186, 11, Skin.c.ink)

	f.read = Skin.Button(f, "READ IT", 101, 46, "primary", 14)
	at(f.read, f, 70, 612)
	f.read:SetScript("OnClick", function()
		if f.hero.item then B.Reader:Open(f.hero.item) end
	end)

	f.resume = Skin.Button(f, "CARRY ON WHERE I LEFT OFF", 221, 44, "outline", 12)
	at(f.resume, f, 70, 672)
	f.resume:SetScript("OnClick", function() Rack:Resume() end)

	-- The placard, and the bell: ring it anyway and the receptionist brings
	-- the paperwork (the options). Square to the table; only its scrawl is
	-- crooked. Lit in slime on hover, as a card is, so it reads as a button.
	local PW, PH = 230, 60
	local placard = buildScrap(f, 318, 664, PW, PH, 0, Skin.c.bone)
	placard.glow = shape(placard:CreateTexture(nil, "BACKGROUND", nil, -3), SOFT, Skin.c.slime, 0.45)
	placard.glow:SetSize(PW + 44, PH + 44)
	onScrap(placard, placard.glow, 0, 0, 0)
	placard.edge = shape(placard:CreateTexture(nil, "BACKGROUND", nil, -1), SCRAP, Skin.c.slime)
	placard.edge:SetSize(PW + 8, PH + 8)
	onScrap(placard, placard.edge, 0, 0, 0)
	scrapText(placard, "RING FOR THE RECEPTIONIST", 12, 10, PW - 24, 12, Skin.c.ink)
	local scrawl = scrapText(placard, "do NOT ring", 12, 30, PW - 24, 20, Skin.c.rust, Skin.MARKER, -5)
	local function lit(on)
		placard.glow:SetShown(on)
		placard.edge:SetShown(on)
		scrawl:SetText(on and "oh, go on then" or "do NOT ring")
	end
	lit(false)

	f.bell = CreateFrame("Button", nil, f)
	at(f.bell, f, 318, 664, PW, PH)
	f.bell:SetFrameLevel(placard:GetFrameLevel() + 1)
	f.bell:SetScript("OnClick", function() B.Options:Toggle() end)
	f.bell:SetScript("OnEnter", function(self)
		lit(true)
		if GameTooltip then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText("The receptionist")
			GameTooltip:AddLine("Sizes, when she offers a magazine, the notice and the minimap button.", 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)
	f.bell:SetScript("OnLeave", function()
		lit(false)
		if GameTooltip then GameTooltip:Hide() end
	end)

	-- The note on the pile: how many more are underneath. Click it (or a
	-- peeking cover, or the wheel) to dig. Lit in slime on hover, as the
	-- placard is.
	local note = buildScrap(f, DIG.x, DIG.y, DIG.w, DIG.h, DIG.deg, Skin.c.bone)
	note.cold, note.hot = "", ""
	note:SetFrameLevel(f:GetFrameLevel() + 26)
	note.glow = shape(note:CreateTexture(nil, "BACKGROUND", nil, -3), SOFT, Skin.c.slime, 0.45)
	note.glow:SetSize(DIG.w + 44, DIG.h + 44)
	onScrap(note, note.glow, 0, 0, note.rad)
	note.edge = shape(note:CreateTexture(nil, "BACKGROUND", nil, -1), SCRAP, Skin.c.slime)
	note.edge:SetSize(DIG.w + 8, DIG.h + 8)
	onScrap(note, note.edge, 0, 0, note.rad)
	-- (placeholder text: scrapText measures a line's height to place it)
	note.text = scrapText(note, "6 MORE UNDERNEATH", 12, 8, DIG.w - 24, 22, Skin.c.rust, Skin.MARKER, -2)
	note.sub = scrapText(note, "Rummage. Everyone does.", 12, 44, DIG.w - 24, 11, Skin.c.ink)
	function note.lit(on)
		note.glow:SetShown(on)
		note.edge:SetShown(on)
		note.sub:SetText(on and note.hot or note.cold)
	end
	note.btn = CreateFrame("Button", nil, f)
	at(note.btn, f, DIG.x, DIG.y, DIG.w, DIG.h)
	note.btn:SetFrameLevel(note:GetFrameLevel() + 1)
	note.btn:SetScript("OnClick", function() Rack:Page(1) end)
	note.btn:SetScript("OnEnter", function() note.lit(true) end)
	note.btn:SetScript("OnLeave", function() note.lit(false) end)
	note.lit(false)
	f.dig = note

	f.empty = Skin.Text(f, 16, Skin.c.muted, "CENTER")
	f.empty:SetPoint("CENTER", f, "TOPLEFT", W / 2, -475)
	f.empty:SetText("The table is empty. Somebody has taken them all home.")
end

local function buildTicker(f)
	local label = Skin.Text(f, 12, Skin.c.ember)
	label:SetPoint("LEFT", f, "TOPLEFT", 60, -840)
	label:SetText("TODAY IN THE RAGS")
	f.tickerLabel = label

	f.waitHead = Skin.Text(f, 11, Skin.c.muted, "RIGHT")
	f.waitHead:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", W - 60, -838)
	f.waitHead:SetText("WAITING FOR")
	f.waitText = Skin.Text(f, 14, Skin.c.slime, "RIGHT")
	f.waitText:SetPoint("TOPRIGHT", f, "TOPLEFT", W - 60, -841)

	-- The headlines, clipped to the space between; scrolled where the
	-- client can clip, still and cut short where it cannot.
	local clip = CreateFrame("Frame", nil, f)
	clip:SetHeight(24)
	clip:SetPoint("LEFT", f, "TOPLEFT", 60 + (label:GetStringWidth() or 150) + 18, -840)
	f.clip = clip
	f.clips = clip.SetClipsChildren and pcall(clip.SetClipsChildren, clip, true) or false
	f.news = Skin.Text(clip, 14, Skin.c.bone)
	f.news:SetPoint("LEFT", clip, "LEFT", 0, 0)
	if f.news.SetWordWrap then f.news:SetWordWrap(false) end
	f.scroll = 0
	clip:SetScript("OnUpdate", function(self, elapsed)
		if not f.loop or f.loop <= 0 then return end
		f.scroll = (f.scroll + 28 * (elapsed or 0)) % f.loop
		f.news:SetPoint("LEFT", self, "LEFT", -f.scroll, 0)
	end)
end

function Rack:Build()
	if self.frame then return self.frame end

	local f = CreateFrame("Frame", "BackIssuesRack", host())
	B.AboveFades(f)
	f:SetSize(W, H)
	f:SetScale(fitScale())
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, B.Reserved() / 2 / f:GetScale())
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta) Rack:Page(delta > 0 and -1 or 1) end)
	f:Hide()
	tinsert(UISpecialFrames, "BackIssuesRack")

	-- The room: the painted table (docs/art/waiting-room-table.png, 14:11,
	-- stretched into a 2048 square for 4K and squeezed back here), under
	-- the header and the
	-- ticker as tinted bands so their type stays readable. The ground colour
	-- underneath shows if the texture is missing.
	f.ground = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.ground:SetAllPoints(f)
	f.ground:SetColorTexture(rgb(Skin.c.ground))
	f.backdrop = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	f.backdrop:SetAllPoints(f)
	f.backdrop:SetTexture(TEX .. "backdrop")
	local head = solid(f, Skin.c.ground, 0, 0, W, 150, "BACKGROUND", -6)
	head:SetAlpha(0.72)
	local foot = solid(f, Skin.c.shadow, 0, 800, W, 80, "BACKGROUND", -6)
	foot:SetAlpha(0.92)
	solid(f, Skin.c.line, 0, 150, W, 1, "BACKGROUND", -5)
	solid(f, Skin.c.line, 0, 800, W, 1, "BACKGROUND", -5)
	Skin.Edge(f, Skin.c.line)

	self.frame = f
	buildHeader(f)
	buildPile(f)
	buildTicker(f)
	return f
end

function Rack:Refresh()
	local f = self.frame
	if not f or not f:IsShown() then return end

	local items = B.Registry:Items()
	local hero, rest = self:Arrange(items)
	self.hero, self.rest = hero, rest
	local per = #SCATTER
	if self.first > #rest then self.first = 1 end

	fillCard(f.hero, hero)
	for i, card in ipairs(self.slots) do
		fillCard(card, rest[self.first + i - 1])
	end
	f.read:SetShown(hero ~= nil)
	f.resume:SetShown(hero ~= nil)
	f.empty:SetShown(hero == nil)

	-- Underneath: the ones after these six; at the bottom, the ones dug
	-- past, which are under the pile now. The note says how many.
	local dig = #rest > per
	local below = #rest - (self.first - 1) - per
	for i, card in ipairs(self.under) do
		local item
		if dig then
			if below > 0 then
				item = i <= below and rest[self.first + per + i - 1] or nil
			else
				item = rest[i]
			end
		end
		fillCard(card, item)
	end
	f.dig:SetShown(dig)
	f.dig.btn:SetShown(dig)
	if dig then
		if below > 0 then
			f.dig.text:SetText(string.format("%d MORE UNDERNEATH", below))
			f.dig.cold, f.dig.hot = "Rummage. Everyone does.", "Dig deeper"
		else
			f.dig.text:SetText("THAT'S THE BOTTOM")
			f.dig.cold, f.dig.hot = "Somebody's been through all these.", "Back to the top"
		end
		f.dig.lit(f.dig.btn:IsMouseOver() and true or false)
	end

	-- The LED board: you, and somebody a few tickets ahead.
	local you = (B.Receptionist and B.Receptionist.ticketNumber) or 47
	f.you:SetText(string.format("%03d", you))
	f.serving:SetText(string.format("%03d", math.max(1, you - (self.ahead or 6))))

	self:RefreshTicker()
end

function Rack:RefreshTicker()
	local f = self.frame
	if not f then return end

	local wait = B.Receptionist and B.Receptionist:Label()
	f.waitHead:SetShown(wait ~= nil)
	f.waitText:SetShown(wait ~= nil)
	f.waitText:SetText(wait or "")
	local right = W - 60
	if wait then
		right = right - math.max(f.waitText:GetStringWidth() or 0, f.waitHead:GetStringWidth() or 0) - 18
	end
	local left = 60 + (f.tickerLabel:GetStringWidth() or 150) + 18
	f.clip:SetWidth(math.max(40, right - left))

	local heads = {}
	local items = B.Registry:Items()
	for i = 1, math.min(#items, 12) do heads[#heads + 1] = headlineOf(items[i]):upper() end
	local one = table.concat(heads, " /// ")
	if one == "" then
		f.news:SetText("")
		f.loop = nil
		return
	end
	f.news:SetText(one .. " /// ")
	local width = f.news:GetStringWidth() or 0
	if f.clips and width > (f.clip:GetWidth() or 0) then
		f.loop = width
		f.news:SetText(one .. " /// " .. one .. " /// ")
	else
		f.loop = nil
		f.news:SetText(one)
		f.news:SetPoint("LEFT", f.clip, "LEFT", 0, 0)
	end
end

--- Dig into the pile (by 1) or back up it (by -1), six at a time. Digging
--  at the bottom goes back to the top; backing up at the top stays put.
--  The new six are dealt out of the heap, one after another.
function Rack:Page(by)
	local per = #SCATTER
	local count = #(self.rest or {})
	if count <= per then return end
	local want = self.first + by * per
	if want > count then want = 1 end
	if want < 1 then return end
	self.first = want
	self:Refresh()
	for i, card in ipairs(self.slots) do
		if card:IsShown() then
			card.deal = -(i - 1) * DEAL_GAP / DEAL_TIME
			card.spin = cssAngle(math.random(-25, 25))
			poseCard(card, card.t)
			card:SetScript("OnUpdate", animate)
		end
	end
end

--- Carry on where I left off: the issue read most recently, at the page it
--  was put down on, even its last (it is where you left off). With nothing
--  read yet, the hero.
function Rack:Resume()
	local items = B.Registry:Items()
	local last = lastRead(items)
	if last then return B.Reader:Open(last, B.db.progress[last.key].page) end
	local hero = self:Arrange(items)
	if hero then return B.Reader:Open(hero) end
end

function Rack:Open()
	local f = self:Build()
	f:SetScale(fitScale())
	self.ahead = math.random(3, 9)
	f:Show()
	f:Raise()
	self:Refresh()
	-- No deal left half done from last time: the pile is as it lies.
	for _, card in ipairs(self.slots) do
		card.deal = 1
		poseCard(card, card.t)
	end
	if not self.retexted and C_Timer and C_Timer.After then
		self.retexted = true
		C_Timer.After(0.2, function() Skin.Retext(f) end)
	end
end

--- Size the open rack again, after db.rackScale or the screen changed.
function Rack:Rescale()
	if self.frame then self.frame:SetScale(fitScale()) end
end

-- A host took or gave back the bottom band: fit, and centre in what is left.
-- That puts back a rack dragged elsewhere, which is the price of fitting.
B:Listen("RESERVE", function()
	local f = Rack.frame
	if not f then return end
	f:SetScale(fitScale())
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "CENTER", 0, B.Reserved() / 2 / f:GetScale())
end)

function Rack:Close()
	if self.frame then self.frame:Hide() end
end

function Rack:IsOpen()
	return self.frame ~= nil and self.frame:IsShown()
end

function Rack:Toggle()
	if self:IsOpen() then self:Close() else self:Open() end
end

B:Listen("ITEMS", function() Rack:Refresh() end)
B:Listen("WAIT", function() if Rack:IsOpen() then Rack:RefreshTicker() end end)
B:Listen("HOST", function()
	if Rack.frame then Rack.frame:SetParent(host()) end
end)

function BackIssues.Toggle()
	Rack:Toggle()
end
