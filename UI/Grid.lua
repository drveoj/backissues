--[[ Grids the reader writes in: a crossword on a page.

The page bakes the empty grid (squares, blocks, numbers); its `grids` say
where the first cell is, the cell size, the solution and the font the
reader's letters are written in (see docs/CONTRACT.md). Here: a button over
every open cell, a highlight on the clue being answered, and one hidden
edit box that takes the typing while a square is selected (so W, A, S and
D write letters instead of walking you off). ESCAPE, ENTER or a click off
the grid puts the pen down.

Answers are kept in BackIssuesDB.grids["<item key>/<grid id>"], one string
of the grid's cells, row by row: a letter, "." for an empty square, "#"
for a block. A filled grid can be checked against the solution.
]]

local _, B = ...

local Grid = {}
B.Grid = Grid

local Skin = B.Skin
local MIN_LEN = 3                        -- a run shorter than this is not an answer
local WORD  = { 1, 0.86, 0.2, 0.28 }     -- the clue being answered
local HERE  = { 1, 0.74, 0.05, 0.55 }    -- the square the pen is on
local WRONG = { 0.82, 0.08, 0.08 }       -- a letter Check found wrong
local SOLVED = { 0.1, 0.55, 0.2 }        -- every letter, once it is all right

Grid.pool = {}

-- ---------------------------------------------------------------------------
-- the grids on this page, and their answers
-- ---------------------------------------------------------------------------

local function valid(def)
	if type(def) ~= "table" or type(def.rows) ~= "table" or #def.rows == 0 then return false end
	if type(def.x) ~= "number" or type(def.y) ~= "number" then return false end
	if type(def.cell) ~= "number" or def.cell <= 0 then return false end
	local w = #def.rows[1]
	for _, row in ipairs(def.rows) do
		if type(row) ~= "string" or #row ~= w or row:find("[^A-Z#]") then return false end
	end
	return true
end

local function key(item, def)
	return (item and item.key or "?") .. "/" .. tostring(def.id or "grid")
end

-- The saved answers, as rows of single letters ("" for empty).
local function load(item, def)
	local h, w = #def.rows, #def.rows[1]
	local saved = B.db and B.db.grids and B.db.grids[key(item, def)]
	local t = {}
	for r = 1, h do
		t[r] = {}
		for c = 1, w do
			local ch = type(saved) == "string" and saved:sub((r - 1) * w + c, (r - 1) * w + c) or ""
			t[r][c] = ch:find("^[A-Z]$") and ch or ""
		end
	end
	return t
end

local function save(g)
	if not B.db then return end
	B.db.grids = B.db.grids or {}
	local parts = {}
	for r = 1, g.h do
		for c = 1, g.w do
			parts[#parts + 1] = g.open(r, c) and (g.ans[r][c] ~= "" and g.ans[r][c] or ".") or "#"
		end
	end
	B.db.grids[g.key] = table.concat(parts)
end

local run, live -- below

local function makeGrid(item, def, index)
	local g = { def = def, index = index, h = #def.rows, w = #def.rows[1], key = key(item, def) }
	g.sol = function(r, c) return def.rows[r]:sub(c, c) end
	g.open = function(r, c)
		return r >= 1 and r <= g.h and c >= 1 and c <= g.w and g.sol(r, c) ~= "#"
	end
	g.ans = load(item, def)
	g.wrong = {}
	g.live = function(r, c) return live(g, r, c) end
	return g
end

-- A square in at least one answer: one in none could never be filled (the
-- crossword press refuses such a grid; this is for one written by hand).
function live(g, r, c)
	return g.open(r, c) and (run(g, r, c, "A") or run(g, r, c, "D")) and true or false
end

-- The run through (r, c) one way: its first and last cells, or nil when it is
-- too short to be an answer.
function run(g, r, c, dir)
	local dr, dc = dir == "D" and 1 or 0, dir == "A" and 1 or 0
	local r0, c0 = r, c
	while g.open(r0 - dr, c0 - dc) do r0, c0 = r0 - dr, c0 - dc end
	local r1, c1 = r, c
	while g.open(r1 + dr, c1 + dc) do r1, c1 = r1 + dr, c1 + dc end
	local len = (r1 - r0) + (c1 - c0) + 1
	if len < MIN_LEN then return nil end
	return r0, c0, r1, c1
end

-- Every answer in the grid in clue order: across by start, then down.
local function answers(g)
	local list = {}
	for _, dir in ipairs({ "A", "D" }) do
		local dr, dc = dir == "D" and 1 or 0, dir == "A" and 1 or 0
		for r = 1, g.h do
			for c = 1, g.w do
				if g.open(r, c) and not g.open(r - dr, c - dc) and run(g, r, c, dir) then
					list[#list + 1] = { r = r, c = c, dir = dir }
				end
			end
		end
	end
	return list
end

-- ---------------------------------------------------------------------------
-- drawing
-- ---------------------------------------------------------------------------

local function cellButton(i, sheet)
	local b = Grid.pool[i]
	if b then return b end
	b = CreateFrame("Button", nil, sheet)
	b.hl = b:CreateTexture(nil, "BACKGROUND")
	b.hl:SetAllPoints(b)
	b.hl:Hide()
	b.text = b:CreateFontString(nil, "OVERLAY")
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.text:SetJustifyH("CENTER")
	if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
	b:SetScript("OnClick", function(self, button)
		Grid:Click(self.g, self.r, self.c, button)
	end)
	Grid.pool[i] = b
	return b
end

function Grid:Paint(reader, page, item)
	local f = reader.frame
	if not f then return end
	self.reader = reader
	self:Input(f)
	local sheet = f.sheet
	local k = (sheet:GetWidth() or 1) / (reader:Shape())
	local fonts = (item and item.fonts) or {}

	-- A different page or issue puts the pen down.
	if self.page ~= page or self.item ~= item then
		self:Deselect()
		self.grids = {}
		for i, def in ipairs((type(page) == "table" and page.grids) or {}) do
			if valid(def) then self.grids[#self.grids + 1] = makeGrid(item, def, i) end
		end
		self.page, self.item = page, item
	end

	local used = 0
	for _, g in ipairs(self.grids) do
		local d = g.def
		local font = fonts[d.font or ""] or Skin.FONT
		local size = math.max(1, (d.size or d.cell * 0.6) * k)
		g.cells = {}
		for r = 1, g.h do
			g.cells[r] = {}
			for c = 1, g.w do
				if g.open(r, c) then
					used = used + 1
					local b = cellButton(used, sheet)
					b.g, b.r, b.c = g, r, c
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", sheet, "TOPLEFT", (d.x + (c - 1) * d.cell) * k, -(d.y + (r - 1) * d.cell) * k)
					b:SetSize(d.cell * k, d.cell * k)
					b.text:SetFont(font, size, "")
					if not b.text:GetFont() then b.text:SetFont(Skin.FONT, size, "") end
					-- The letter sits a little below the middle: the number has
					-- the top-left corner.
					b.text:ClearAllPoints()
					b.text:SetPoint("CENTER", b, "CENTER", d.cell * 0.04 * k, -d.cell * 0.06 * k)
					g.cells[r][c] = b
					b:Show()
				end
			end
		end
	end
	for i = used + 1, #self.pool do self.pool[i]:Hide() end
	self:Refresh()
	self:SyncCheck()
end

--- Letters, colours and highlights, from the state.
function Grid:Refresh()
	local sel = self.sel
	for _, g in ipairs(self.grids or {}) do
		local r0, c0, r1, c1
		if sel and sel.g == g then r0, c0, r1, c1 = run(g, sel.r, sel.c, sel.dir) end
		local ink = g.def.color or { 0, 0, 0 }
		for r = 1, g.h do
			for c = 1, g.w do
				local b = g.cells and g.cells[r] and g.cells[r][c]
				if b then
					local ch = g.ans[r][c]
					b.text:SetText("")
					b.text:SetText(ch)
					local col = (g.solved and SOLVED) or (g.wrong[r * 100 + c] and WRONG) or ink
					b.text:SetTextColor(col[1], col[2], col[3], 1)
					local here = sel and sel.g == g and sel.r == r and sel.c == c
					local inWord = r0 and r >= r0 and r <= r1 and c >= c0 and c <= c1
					local hl = here and HERE or (inWord and WORD) or nil
					if hl then
						b.hl:SetColorTexture(hl[1], hl[2], hl[3], hl[4])
						b.hl:Show()
					else
						b.hl:Hide()
					end
				end
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- the pen
-- ---------------------------------------------------------------------------

--- The hidden edit box that takes the typing while a square is selected.
function Grid:Input(f)
	if self.input then return self.input end
	local e = CreateFrame("EditBox", nil, f)
	e:SetAutoFocus(false)
	e:SetSize(1, 1)
	e:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	e:SetAlpha(0)
	if e.SetAltArrowKeyMode then e:SetAltArrowKeyMode(false) end
	e:SetScript("OnChar", function(self, ch)
		self:SetText("")
		ch = (ch or ""):upper()
		if ch:find("^[A-Z]$") then Grid:Type(ch) end
	end)
	e:SetScript("OnKeyDown", function(_, k)
		if k == "BACKSPACE" then Grid:Back()
		elseif k == "DELETE" then Grid:Type("")
		end
	end)
	e:SetScript("OnArrowPressed", function(_, k) Grid:Arrow(k) end)
	e:SetScript("OnTabPressed", function() Grid:NextWord(IsShiftKeyDown and IsShiftKeyDown() and -1 or 1) end)
	e:SetScript("OnSpacePressed", function() Grid:Turn() end)
	e:SetScript("OnEnterPressed", function() Grid:Deselect() end)
	e:SetScript("OnEscapePressed", function() Grid:Deselect() end)
	e:SetScript("OnEditFocusLost", function() Grid:Deselect(true) end)
	e:SetScript("OnHide", function(self) self:ClearFocus() end)
	self.input = e

	-- Check, in the strip under the page, on a page with a grid.
	local check = Skin.Button(f, "Check", 64, 22)
	check:SetPoint("LEFT", f.next, "RIGHT", 12, 0)
	check:SetScript("OnClick", function() Grid:Check() end)
	check:Hide()
	self.check = check
	return e
end

function Grid:SyncCheck()
	if not self.check then return end
	local g = self.grids and self.grids[1]
	if not g then self.check:Hide() return end
	self.check.label:SetText(g.solved and "Solved!" or "Check")
	self.check:Show()
end

function Grid:Select(g, r, c, dir)
	if not (g and g.open(r, c)) then return end
	-- The way asked for, if there is an answer that way; else the other.
	if not run(g, r, c, dir) then dir = dir == "A" and "D" or "A" end
	if not run(g, r, c, dir) then return end
	self.sel = { g = g, r = r, c = c, dir = dir }
	if self.input and not self.input:HasFocus() then self.input:SetFocus() end
	self:Refresh()
end

--- Put the pen down. `quiet`: the focus has already gone.
function Grid:Deselect(quiet)
	if not self.sel then return end
	-- A click on a square takes the focus from the box before the square
	-- hears it, so the pen is already down when Click runs. Keep what was
	-- selected for a moment, so a second click on the same square turns.
	if quiet then self.lost, self.lostAt = self.sel, GetTime and GetTime() or 0 end
	self.sel = nil
	if not quiet and self.input then self.input:ClearFocus() end
	self:Refresh()
end

--- Left: select, keeping the way the pen was going. Right: select going
--- down. The same square again: turn.
function Grid:Click(g, r, c, button)
	local sel = self.sel
	local now = GetTime and GetTime() or 0
	if not sel and self.lost and now - (self.lostAt or 0) < 0.5 then sel = self.lost end
	self.lost = nil
	if sel and sel.g == g and sel.r == r and sel.c == c then
		self:Select(g, r, c, sel.dir == "A" and "D" or "A")
	elseif button == "RightButton" then
		self:Select(g, r, c, "D")
	else
		self:Select(g, r, c, sel and sel.dir or "A")
	end
end

--- Across to down and back, where the square has both.
function Grid:Turn()
	local s = self.sel
	if not s then return end
	local other = s.dir == "A" and "D" or "A"
	if run(s.g, s.r, s.c, other) then s.dir = other end
	self:Refresh()
end

local function step(s, by)
	local dr, dc = s.dir == "D" and by or 0, s.dir == "A" and by or 0
	if s.g.open(s.r + dr, s.c + dc) then s.r, s.c = s.r + dr, s.c + dc return true end
	return false
end

function Grid:Changed(g)
	g.solved = nil
	save(g)
	self:SyncCheck()
end

--- Write a letter ("" rubs one out) and move on along the answer.
function Grid:Type(ch)
	local s = self.sel
	if not s then return end
	local g = s.g
	g.ans[s.r][s.c] = ch
	g.wrong[s.r * 100 + s.c] = nil
	self:Changed(g)
	if ch ~= "" then step(s, 1) end
	self:Refresh()
end

--- Rub out this square, or the one before it if this one is empty.
function Grid:Back()
	local s = self.sel
	if not s then return end
	local g = s.g
	if g.ans[s.r][s.c] == "" then step(s, -1) end
	g.ans[s.r][s.c] = ""
	g.wrong[s.r * 100 + s.c] = nil
	self:Changed(g)
	self:Refresh()
end

--- Arrows: along the answer, or across to the other way first.
function Grid:Arrow(k)
	local s = self.sel
	if not s then return end
	local dir = (k == "LEFT" or k == "RIGHT") and "A" or "D"
	local by = (k == "RIGHT" or k == "DOWN") and 1 or -1
	if dir ~= s.dir and run(s.g, s.r, s.c, dir) then
		s.dir = dir
	else
		-- Over a block to the next open square in that line, if any.
		local dr, dc = dir == "D" and by or 0, dir == "A" and by or 0
		local r, c = s.r + dr, s.c + dc
		while r >= 1 and r <= s.g.h and c >= 1 and c <= s.g.w and not s.g.open(r, c) do
			r, c = r + dr, c + dc
		end
		if s.g.open(r, c) then
			s.r, s.c = r, c
			if not run(s.g, r, c, s.dir) then s.dir = dir end
		end
	end
	self:Refresh()
end

--- The next answer in clue order (Tab), or the one before (Shift-Tab).
function Grid:NextWord(by)
	local s = self.sel
	if not s then return end
	local list = answers(s.g)
	if #list == 0 then return end
	local r0, c0 = run(s.g, s.r, s.c, s.dir)
	local at = 0
	for i, a in ipairs(list) do
		if a.dir == s.dir and a.r == r0 and a.c == c0 then at = i end
	end
	local nxt = list[((at - 1 + by) % #list) + 1]
	self:Select(s.g, nxt.r, nxt.c, nxt.dir)
end

--- Mark wrong letters; a full grid with none wrong is solved.
function Grid:Check()
	for _, g in ipairs(self.grids or {}) do
		local full, bad = true, 0
		g.wrong = {}
		for r = 1, g.h do
			for c = 1, g.w do
				if g.live(r, c) then
					local ch = g.ans[r][c]
					if ch == "" then
						full = false
					elseif ch ~= g.sol(r, c) then
						g.wrong[r * 100 + c] = true
						bad = bad + 1
					end
				end
			end
		end
		g.solved = full and bad == 0 or nil
	end
	self:SyncCheck()
	self:Refresh()
end

--- How many squares are filled, and how many there are (for the smoke test).
function Grid:Count(g)
	local filled, total = 0, 0
	for r = 1, g.h do
		for c = 1, g.w do
			if g.live(r, c) then
				total = total + 1
				if g.ans[r][c] ~= "" then filled = filled + 1 end
			end
		end
	end
	return filled, total
end
