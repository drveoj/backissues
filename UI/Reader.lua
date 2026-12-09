--[[--------------------------------------------------------------------------
	Back Issues :: reader

	The magazine, opened. Lifted from Lattice's IFEC reader and cut loose from
	Glass, Widgets and Palette.

	A PAGE IS A TEXTURE, OR A TEXTURE WITH WORDS ON IT. Contract 1 pages are a
	bare 1024 texture path and are drawn exactly as IFEC drew them. Contract 2
	pages are { bg = texture, lines = { ... } }: the art is baked, the words
	are FontStrings placed at coordinates the press worked out in a browser.
	This file makes no layout decisions. It scales page pixels to screen and
	puts each line where it was told to.

	BUILT AROUND THE PAGE, not the screen: the size is a fraction of the
	art's own 1024 and the screen only says no.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Skin, Tokens = B.Skin, B.Tokens

local Reader = { pool = {} }
B.Reader = Reader

local PAGE   = 1024   -- the texture: a page is drawn from its top-left
-- A page's own size, in page pixels: a contract 2 page may give `w` and `h`
-- (the press makes magazines 788 by 1024, portrait); a page that does not
-- say, and every contract 1 page, is the whole 1024 square. An issue is one
-- shape throughout: its first page decides.
local PAD    = 10
local TOP_H  = 28     -- the strip over the page
local BAR_H  = 34     -- the strip under it
local MARGIN = 48     -- the least the window leaves of the screen
local FIT_LIMIT = 0.08 -- the most a pre-broken line is shrunk to fit its width
-- How far over its measured width a line may run before it is shrunk. Sizes
-- snap to whole pixels, so a 1% shrink can cost a whole pixel size (5% at
-- 15 px); the press's slack already leaves this much room.
local FIT_SLACK = 0.02
-- How far the mouse may move, in UI pixels, between press and release for
-- the press to count as a click (and turn the page) rather than a drag.
local CLICK_SLOP = 5

local function host()
	return B.host or UIParent
end

function Reader:Shape()
	local first = self.item and self.item.pages and self.item.pages[1]
	if type(first) == "table" then
		local w, h = tonumber(first.w), tonumber(first.h)
		if w and h and w > 0 and h > 0 then return w, h end
	end
	return PAGE, PAGE
end

function Reader:Build()
	if self.frame then return self.frame end

	local f = Skin.Panel(host(), "BackIssuesReader")
	B.AboveFades(f)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		Reader._placed = true
	end)
	f:Hide()

	f.title = Skin.Text(f, 12, Skin.c.text)
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 2, -PAD)
	f.title:SetText("BACK ISSUES")

	f.sub = Skin.Text(f, 11, Skin.c.dim)
	f.sub:SetPoint("LEFT", f.title, "RIGHT", 10, 0)
	f.sub:SetText("Dr. Veoj will see you shortly")

	f.close = Skin.Button(f, "x", 22, 20)
	f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -PAD + 4)
	f.close:SetScript("OnClick", function() Reader:Back() end)

	-- THE VIEWPORT. A ScrollFrame, because actual-size is bigger than the
	-- window and the page has to be clipped to it.
	local view = CreateFrame("ScrollFrame", nil, f)
	view:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(PAD + TOP_H))
	view:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, PAD + BAR_H)
	f.view = view

	local sheet = CreateFrame("Frame", nil, view)
	view:SetScrollChild(sheet)
	f.sheet = sheet

	-- Paper under the page, so a page with no background texture is still a
	-- page and not a hole in the window.
	sheet.paper = Skin.Fill(sheet, Skin.c.paper, "BACKGROUND")
	sheet.page = sheet:CreateTexture(nil, "ARTWORK")
	sheet.page:SetAllPoints(sheet)

	view:EnableMouse(true)
	view:EnableMouseWheel(true)
	view:SetScript("OnMouseWheel", function(_, delta)
		Reader:Turn(delta > 0 and -1 or 1)
	end)
	-- CLICK TO TURN: left for the next page, right for the one before, as a
	-- reader expects of a magazine. At actual size a left press also drags the
	-- page about, so a press only turns if the mouse hardly moved.
	view:SetScript("OnMouseDown", function(self, button)
		local x, y = GetCursorPosition()
		self._press = { x = x, y = y, button = button }
		if not Reader.zoomed or button ~= "LeftButton" then return end
		self._drag = { x = x, y = y,
			h = self:GetHorizontalScroll() or 0, v = self:GetVerticalScroll() or 0 }
	end)
	view:SetScript("OnMouseUp", function(self, button)
		local p = self._press
		self._drag, self._press = nil, nil
		if not p or p.button ~= button then return end
		local x, y = GetCursorPosition()
		local s = self:GetEffectiveScale()
		if s <= 0 then s = 1 end
		if math.abs(x - p.x) / s > CLICK_SLOP or math.abs(y - p.y) / s > CLICK_SLOP then return end
		if button == "LeftButton" then
			Reader:Turn(1)
		elseif button == "RightButton" then
			Reader:Turn(-1)
		end
	end)
	view:SetScript("OnUpdate", function(self)
		local d = self._drag
		if not d then return end
		local x, y = GetCursorPosition()
		local s = self:GetEffectiveScale()
		if s <= 0 then s = 1 end
		Reader:ScrollTo(d.h - (x - d.x) / s, d.v + (y - d.y) / s)
	end)

	-- The strip under the page.
	f.prev = Skin.Button(f, "<", 34, 22)
	f.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, PAD)
	f.prev:SetScript("OnClick", function() Reader:Turn(-1) end)

	f.pager = Skin.Text(f, 12, Skin.c.text, "CENTER")
	f.pager:SetPoint("LEFT", f.prev, "RIGHT", 6, 0)
	f.pager:SetWidth(84)

	f.next = Skin.Button(f, ">", 34, 22)
	f.next:SetPoint("LEFT", f.pager, "RIGHT", 6, 0)
	f.next:SetScript("OnClick", function() Reader:Turn(1) end)

	f.rack = Skin.Button(f, "Back to the rack", 120, 22)
	f.rack:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, PAD)
	f.rack:SetScript("OnClick", function() Reader:Back() end)

	f.zoom = Skin.Button(f, "1:1", 40, 22)
	f.zoom:SetPoint("RIGHT", f.rack, "LEFT", -6, 0)
	f.zoom:SetScript("OnClick", function() Reader:SetZoomed(not Reader.zoomed) end)

	f.wait = Skin.Text(f, 11, Skin.c.dim, "RIGHT")
	f.wait:SetPoint("RIGHT", f.zoom, "LEFT", -10, 0)

	-- ESCAPE puts the magazine back on the rack (a second ESCAPE closes the
	-- rack), and only ESCAPE is swallowed: everything else goes on to the
	-- game, so you can still walk about with a magazine open.
	f:EnableKeyboard(true)
	if f.SetPropagateKeyboardInput then f:SetPropagateKeyboardInput(true) end
	f:SetScript("OnKeyDown", function(self, key)
		if key ~= "ESCAPE" then return end
		if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
		Reader:Back()
	end)
	f:SetScript("OnShow", function(self)
		if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
	end)

	self.frame = f
	self:Size()
	return f
end

--- Fit the window to the page at the configured fraction, clamped by the screen.
function Reader:Size()
	local f = self.frame
	if not f then return end

	local mine = f:GetEffectiveScale()
	if not mine or mine <= 0 then mine = 1 end
	local theirs = UIParent:GetEffectiveScale()
	if not theirs or theirs <= 0 then theirs = 1 end

	local screenW = (UIParent:GetWidth()  or 1365) * theirs
	-- Less a band a host keeps clear at the bottom (BackIssues.Reserve).
	local reserved = B.Reserved() * theirs
	local screenH = (UIParent:GetHeight() or 768)  * theirs - reserved

	local chromeW = PAD * 2
	local chromeH = PAD * 2 + TOP_H + BAR_H

	local draw = (B.db and tonumber(B.db.readerScale)) or 0.7
	if draw <= 0 then draw = 0.7 end

	local pw, ph = self:Shape()
	-- `draw` is a fraction of the page's height, so a portrait page is as
	-- tall on screen as a square one would be.
	local fit = math.min(1,
		((screenH - MARGIN) / mine - chromeH) / (ph * draw),
		((screenW - MARGIN) / mine - chromeW) / (pw * draw))
	local tall = math.max(200, ph * draw * fit)
	local wide = tall * pw / ph

	f:SetSize(math.max(wide + chromeW, 380), tall + chromeH)
	if not self._placed or self._reserveMoved then
		self._reserveMoved = nil
		f:ClearAllPoints()
		f:SetPoint("CENTER", UIParent, "CENTER", 0, reserved / 2 / mine)
	end
	self:Fit()
end

-- A host took or gave back the bottom band: fit the open reader to what is
-- left, centred in it (a dragged reader too, as the rack does).
B:Listen("RESERVE", function()
	if not Reader:IsOpen() then return end
	Reader._reserveMoved = true
	Reader:Size()
end)

--- Lay the sheet out inside the viewport: fitted, or actual size.
function Reader:Fit()
	local f = self.frame
	if not f then return end

	local w = math.max(f.view:GetWidth() or 1, 1)
	local h = math.max(f.view:GetHeight() or 1, 1)

	local mine = f:GetEffectiveScale()
	if not mine or mine <= 0 then mine = 1 end
	-- ACTUAL SIZE MEANS IT: one page pixel to one screen pixel, whatever the
	-- UI scale is doing.
	local pw, ph = self:Shape()
	local k = self.zoomed and (1 / mine) or math.min(w / pw, h / ph)
	local side = pw * k

	f.sheet:SetSize(pw * k, ph * k)
	f.view:SetHorizontalScroll(0)
	f.view:SetVerticalScroll(0)
	f.sheet:ClearAllPoints()
	if self.zoomed then
		f.sheet:SetPoint("TOPLEFT", f.view, "TOPLEFT", 0, 0)
		self:ScrollTo((side - w) / 2, 0)
	else
		f.sheet:SetPoint("CENTER", f.view, "CENTER", 0, 0)
	end
end

function Reader:ScrollTo(h, v)
	local f = self.frame
	if not f then return end
	local maxH = math.max(0, (f.sheet:GetWidth() or 0) - (f.view:GetWidth() or 0))
	local maxV = math.max(0, (f.sheet:GetHeight() or 0) - (f.view:GetHeight() or 0))
	f.view:SetHorizontalScroll(math.max(0, math.min(h or 0, maxH)))
	f.view:SetVerticalScroll(math.max(0, math.min(v or 0, maxV)))
end

function Reader:SetZoomed(on)
	self.zoomed = on and true or nil
	self:Fit()
	self:Paint()
end

function Reader:Pages()
	return (self.item and self.item.pages) or {}
end

function Reader:Turn(by)
	local pages = self:Pages()
	if #pages == 0 then return false end

	-- NOT A LOOP. Past the back cover is nowhere.
	local want = (self.page or 1) + (by or 0)
	if want < 1 then want = 1 end
	if want > #pages then want = #pages end
	if want == self.page then return false end

	self.page = want
	self:Remember()
	self:Paint()
	return true
end

function Reader:Remember()
	if not self.item or not B.db then return end
	local n = self.page or 1
	-- `seq` orders the issues by when they were last read, for "carry on
	-- where I left off" (Rack:Resume). A counter, not the clock: it only has
	-- to say which came last.
	B.db.readSeq = (B.db.readSeq or 0) + 1
	B.db.progress[self.item.key] = { page = n, done = n >= #self:Pages(), seq = B.db.readSeq }
end

--- The live text of one page: one FontString per line, reused across pages.
function Reader:PaintLines(lines)
	local sheet = self.frame.sheet
	local pool = self.pool
	local k = (sheet:GetWidth() or PAGE) / (self:Shape())
	local fonts = (self.item and self.item.fonts) or {}
	local used = 0
	local fit = {} -- font@size -> the smallest ratio any of its lines needs

	for i, l in ipairs(lines or {}) do
		used = i
		local fs = pool[i]
		if not fs then
			fs = sheet:CreateFontString(nil, "OVERLAY")
			fs:SetJustifyV("TOP")
			pool[i] = fs
		end

		local size = math.max(1, l.size * k)
		fs:SetFont(fonts[l.font or ""] or Skin.FONT, size, "")
		-- A font file the client could not load leaves the string fontless,
		-- and SetText on a fontless string is an error.
		if not fs:GetFont() then fs:SetFont(Skin.FONT, size, "") end

		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", sheet, "TOPLEFT", l.x * k, -l.y * k)

		if l.wrap then
			-- A box the client wraps itself: used where the text is not known
			-- until it is drawn (anything with a token in it).
			fs:SetWidth((l.w or self:Shape()) * k)
			if fs.SetWordWrap then fs:SetWordWrap(true) end
			if fs.SetSpacing then
				fs:SetSpacing(math.max(0, ((l.leading or l.size) - l.size) * k))
			end
			fs:SetJustifyH(l.align or "LEFT")
		else
			-- A line the press already broke. Its x is its left edge, whatever
			-- the alignment was in the browser.
			fs:SetWidth(0)
			if fs.SetWordWrap then fs:SetWordWrap(false) end
			fs:SetJustifyH("LEFT")
		end

		local c = l.color
		fs:SetTextColor(c and c[1] or 0, c and c[2] or 0, c and c[3] or 0, 1)
		fs:SetText(Tokens:Fill(l.text))

		-- THE CLIENT RUNS WIDE: it rounds every character up to a whole screen
		-- pixel. The press leaves room for that; where a pre-broken line still
		-- comes out wider than the browser measured it, its whole style (font
		-- and size) is set a little smaller on this page, by no more than
		-- FIT_LIMIT. Shrinking only that line made neighbours visibly differ.
		if not l.wrap and l.w and l.w > 0 then
			local drawn, room = fs:GetStringWidth() or 0, l.w * k
			if drawn > room * (1 + FIT_SLACK) then
				local key = (l.font or "") .. "@" .. l.size
				fit[key] = math.min(fit[key] or 1, room / drawn)
			end
		end
		fs:Show()
	end

	for i, l in ipairs(lines or {}) do
		local ratio = not l.wrap and fit[(l.font or "") .. "@" .. l.size]
		if ratio then
			local fs, size = pool[i], math.max(1, l.size * k)
			local fitted = math.max(size * ratio, size * (1 - FIT_LIMIT))
			fs:SetFont(fonts[l.font or ""] or Skin.FONT, fitted, "")
			if not fs:GetFont() then fs:SetFont(Skin.FONT, fitted, "") end
			-- The same text again does not redraw a string the client has
			-- already drawn, so a reused string would keep its old size while
			-- a new one took the fitted size: half a paragraph at each.
			-- Clearing it first makes every line redraw (as Skin.Retext does).
			fs:SetText("")
			fs:SetText(Tokens:Fill(l.text))
		end
	end

	-- A run that carries on another's line in the browser (a span in another
	-- colour or font) starts where that run ends as the game drew it: the
	-- game's widths are not the browser's, so its measured x would leave a
	-- gap or an overlap. Anchors resolve whichever order the runs are in.
	for i, l in ipairs(lines or {}) do
		local base = l.after and lines[l.after]
		if base and pool[l.after] and l.after ~= i then
			local fs = pool[i]
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", pool[l.after], "TOPRIGHT", (l.gap or 0) * k, -(l.y - base.y) * k)
		end
	end

	for i = used + 1, #pool do pool[i]:Hide() end
end

function Reader:Paint()
	local f, item = self.frame, self.item
	if not f or not item then return end

	local pages = self:Pages()
	local n = math.max(1, math.min(self.page or 1, #pages))
	local page = pages[n]

	local bg, lines
	if type(page) == "string" then
		bg = page
	else
		bg, lines = page.bg, page.lines
	end

	if bg then
		local pw, ph = self:Shape()
		f.sheet.page:SetTexture(bg)
		f.sheet.page:SetTexCoord(0, pw / PAGE, 0, ph / PAGE)
		f.sheet.page:Show()
	else
		f.sheet.page:Hide()
	end
	self:PaintLines(lines)
	-- A crossword's squares, over the page, for the reader to write in.
	if B.Grid then B.Grid:Paint(self, page, self.item) end

	f.pager:SetText("Page " .. n .. " of " .. #pages)
	f.prev:SetAlpha(n > 1 and 1 or 0.3)
	f.next:SetAlpha(n < #pages and 1 or 0.3)
	f.zoom.label:SetTextColor(
		self.zoomed and Skin.c.led[1] or Skin.c.text[1],
		self.zoomed and Skin.c.led[2] or Skin.c.text[2],
		self.zoomed and Skin.c.led[3] or Skin.c.text[3], 1)

	local wait = B.Receptionist and B.Receptionist:Describe()
	f.wait:SetText(wait or "")
end

function Reader:IsOpen()
	return self.frame ~= nil and self.frame:IsShown()
end

--- Open an issue where it was left. A finished one starts again: reopened at
--  its last page it would be a magazine you cannot re-read. `page`, if
--  given, overrides that (carry on where I left off, Rack:Resume).
function Reader:Open(item, page)
	if type(item) == "string" then item = B.Registry:Get(item) end
	if not item or not item.pages or #item.pages == 0 then return false end

	local f = self:Build()
	self.item = item
	self.zoomed = nil

	local p = B.db and B.db.progress[item.key]
	local at = page or (p and not p.done and p.page) or 1
	if at < 1 or at > #item.pages then at = 1 end
	self.page = at

	if B.Rack then B.Rack:Close() end
	self:Size()
	self:Paint()
	self:Remember()
	f:Show()
	f:Raise()
	-- The backstop for a font's first load (Skin.Retext), once per issue:
	-- a line that came out blank draws now.
	self.retexted = self.retexted or {}
	if not self.retexted[item.key] and C_Timer and C_Timer.After then
		self.retexted[item.key] = true
		C_Timer.After(0.2, function()
			if self.item == item and f:IsShown() then Skin.Retext(f) end
		end)
	end
	return true
end

--- Put the magazine back on the rack: the X, the rack button and ESCAPE.
function Reader:Back()
	self:Close()
	if B.Rack then B.Rack:Open() end
end

function Reader:Close()
	if self.frame then self.frame:Hide() end
	self.item = nil
end

--- What was being read, for "your place has been kept".
function Reader:Place()
	if not self:IsOpen() or not self.item then return nil end
	return self.item.title, self.page or 1
end

B:Listen("HOST", function()
	if Reader.frame then Reader.frame:SetParent(host()) end
end)

function BackIssues.Open(key)
	return Reader:Open(key)
end

-- ---------------------------------------------------------------------------
-- for a host UI (Lattice's IFEC has a button that opens the rack, and puts
-- the magazine away on landing)
-- ---------------------------------------------------------------------------

--- Put the magazine and the rack away, keeping the place. Returns what was
--  being read, as Place does, from before it closed.
function BackIssues.Close()
	local title, page = Reader:Place()
	Reader:Close()
	if B.Rack then B.Rack:Close() end
	return title, page
end

--- The title and page being read, or nil when nothing is open.
function BackIssues.Place()
	return Reader:Place()
end

--- Whether the reader or the rack is on screen. Lattice's fader counts it
--  as you being at the keyboard, so zen does not come up behind a page
--  you are reading without touching the mouse.
function BackIssues.IsOpen()
	return Reader:IsOpen() or (B.Rack and B.Rack:IsOpen()) or false
end
