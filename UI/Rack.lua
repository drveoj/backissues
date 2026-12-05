--[[--------------------------------------------------------------------------
	Back Issues :: rack

	The pile on the waiting-room table: every issue from every installed pack,
	eight to a screen, each with how far you got and who left it there.

	A cover is the issue's `cover` texture if the pack gave one, otherwise the
	background of page one. A scaffold: a plain grid, no rotation, no sticky
	notes yet. The mockups are the target.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Skin = B.Skin

local Rack = { cells = {}, first = 1 }
B.Rack = Rack

local COLS, ROWS = 4, 2
local CELL, GAP  = 150, 14
local CAPTION    = 46
local PAD, TOP_H, BAR_H = 14, 30, 34

local TAGLINE = "Please put it back when you're called for your experiment...sorry...we mean treatment..."

local function host()
	return B.host or UIParent
end

local function coverOf(item)
	if item.cover then return item.cover end
	local first = item.pages[1]
	if type(first) == "string" then return first end
	return first and first.bg
end

local function stateOf(item)
	local p = B.db and B.db.progress[item.key]
	if not p then return "Unread" end
	if p.done then return "Finished" end
	return "Page " .. (p.page or 1) .. " of " .. #item.pages
end

local function buildCell(parent, index)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(CELL, CELL + CAPTION)

	b.paper = b:CreateTexture(nil, "BACKGROUND")
	b.paper:SetPoint("TOPLEFT")
	b.paper:SetSize(CELL, CELL)
	b.paper:SetColorTexture(Skin.c.paper[1], Skin.c.paper[2], Skin.c.paper[3], 1)

	b.cover = b:CreateTexture(nil, "ARTWORK")
	b.cover:SetPoint("TOPLEFT")
	b.cover:SetSize(CELL, CELL)

	-- Shown when there is no cover texture to draw: the title, on the paper.
	b.plain = Skin.Text(b, 13, Skin.c.ink, "CENTER")
	b.plain:SetPoint("TOPLEFT", 8, -8)
	b.plain:SetWidth(CELL - 16)

	b.title = Skin.Text(b, 11, Skin.c.text)
	b.title:SetPoint("TOPLEFT", b.paper, "BOTTOMLEFT", 0, -4)
	b.title:SetWidth(CELL)
	if b.title.SetMaxLines then b.title:SetMaxLines(1) end
	if b.title.SetWordWrap then b.title:SetWordWrap(false) end

	b.state = Skin.Text(b, 11, Skin.c.dim)
	b.state:SetPoint("TOPLEFT", b.title, "BOTTOMLEFT", 0, -2)
	b.state:SetWidth(CELL)

	b.donor = Skin.Text(b, 10, Skin.c.dim)
	b.donor:SetPoint("TOPLEFT", b.state, "BOTTOMLEFT", 0, -2)
	b.donor:SetWidth(CELL)

	b:SetScript("OnClick", function(self)
		if self.item then B.Reader:Open(self.item) end
	end)
	return b
end

function Rack:Build()
	if self.frame then return self.frame end

	local f = Skin.Panel(host(), "BackIssuesRack")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetSize(PAD * 2 + COLS * CELL + (COLS - 1) * GAP,
		PAD * 2 + TOP_H + ROWS * (CELL + CAPTION) + (ROWS - 1) * GAP + BAR_H)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta) Rack:Page(delta > 0 and -1 or 1) end)
	f:Hide()
	tinsert(UISpecialFrames, "BackIssuesRack")

	f.title = Skin.Text(f, 12, Skin.c.text)
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -PAD)
	f.title:SetText("BACK ISSUES")

	f.close = Skin.Button(f, "x", 22, 20)
	f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -PAD + 4)
	f.close:SetScript("OnClick", function() Rack:Close() end)

	f.sub = Skin.Text(f, 11, Skin.c.dim)
	f.sub:SetPoint("LEFT", f.title, "RIGHT", 10, 0)
	f.sub:SetPoint("RIGHT", f.close, "LEFT", -10, 0)
	if f.sub.SetWordWrap then f.sub:SetWordWrap(false) end
	f.sub:SetText(TAGLINE)

	for i = 1, COLS * ROWS do
		local cell = buildCell(f, i)
		local col = (i - 1) % COLS
		local row = math.floor((i - 1) / COLS)
		cell:SetPoint("TOPLEFT", f, "TOPLEFT",
			PAD + col * (CELL + GAP),
			-(PAD + TOP_H + row * (CELL + CAPTION + GAP)))
		self.cells[i] = cell
	end

	f.empty = Skin.Text(f, 13, Skin.c.dim, "CENTER")
	f.empty:SetPoint("CENTER")
	f.empty:SetText("The rack is empty. Somebody has taken them all home.")

	f.prev = Skin.Button(f, "<", 34, 22)
	f.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, PAD)
	f.prev:SetScript("OnClick", function() Rack:Page(-1) end)

	f.count = Skin.Text(f, 11, Skin.c.dim, "CENTER")
	f.count:SetPoint("LEFT", f.prev, "RIGHT", 6, 0)
	f.count:SetWidth(150)

	f.next = Skin.Button(f, ">", 34, 22)
	f.next:SetPoint("LEFT", f.count, "RIGHT", 6, 0)
	f.next:SetScript("OnClick", function() Rack:Page(1) end)

	f.resume = Skin.Button(f, "Carry on where I left off", 170, 22)
	f.resume:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, PAD)
	f.resume:SetScript("OnClick", function() Rack:Resume() end)

	self.frame = f
	return f
end

function Rack:Refresh()
	local f = self.frame
	if not f or not f:IsShown() then return end

	local items = B.Registry:Items()
	local per = COLS * ROWS
	if self.first > #items then self.first = 1 end

	for i = 1, per do
		local cell = self.cells[i]
		local item = items[self.first + i - 1]
		cell.item = item
		if item then
			local cover = coverOf(item)
			if cover then
				cell.cover:SetTexture(cover)
				cell.cover:Show()
				cell.plain:SetText("")
			else
				cell.cover:Hide()
				cell.plain:SetText(item.title)
			end
			cell.title:SetText(item.title)
			cell.state:SetText(stateOf(item))
			cell.donor:SetText(item.donor and ("Left by " .. item.donor) or "")
			cell:Show()
		else
			cell:Hide()
		end
	end

	f.empty:SetShown(#items == 0)
	f.count:SetText(#items .. (#items == 1 and " magazine" or " magazines"))
	f.prev:SetAlpha(self.first > 1 and 1 or 0.3)
	f.next:SetAlpha(self.first + per <= #items and 1 or 0.3)
end

function Rack:Page(by)
	local per = COLS * ROWS
	local count = #B.Registry:Items()
	local want = self.first + by * per
	if want < 1 or want > count then return end
	self.first = want
	self:Refresh()
end

--- The first unfinished issue, else the first unread one, else the first.
function Rack:Resume()
	local items = B.Registry:Items()
	local unread
	for _, item in ipairs(items) do
		local p = B.db and B.db.progress[item.key]
		if p and not p.done then return B.Reader:Open(item) end
		if not p and not unread then unread = item end
	end
	if unread then return B.Reader:Open(unread) end
	if items[1] then return B.Reader:Open(items[1]) end
end

function Rack:Open()
	local f = self:Build()
	f:Show()
	f:Raise()
	self:Refresh()
end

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
B:Listen("HOST", function()
	if Rack.frame then Rack.frame:SetParent(host()) end
end)

function BackIssues.Toggle()
	Rack:Toggle()
end
