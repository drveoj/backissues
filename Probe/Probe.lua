--[[--------------------------------------------------------------------------
	Back Issues :: probe

	DEVELOPMENT ONLY. Answers the three questions the design rests on, on
	whichever client it is run in, and writes the answers to the saved
	variables so they can be read back out of
	WTF\Account\<account>\SavedVariables\BackIssues.lua after a /reload.

	    /bi probe              run all of it and print a summary
	    /bi probe text         1. does live text land where the browser put it?
	    /bi probe api          2. which calls does this client have (rotation etc.)?
	    /bi probe events on    3. log wait-related events as they fire; stays on
	                              across /reload and logins until turned off
	    /bi probe events off
	    /bi probe glyphs       every character's width in each font and size in use
	    /bi probe overlay      draw the browser's box for every line on the open page
	    /bi probe nudge <font> <fraction>
	                           move a font's lines down by fraction x size (try it
	                           with the overlay on); no fraction clears it
	    /bi probe rack         put six stand-in issues on the table (until /reload),
	                           so the rack's layout and paging can be judged
	    /bi probe strings      with the rack open: every text on it, where it is and
	                           whether the client says it is drawn
	    /bi probe swatch       ten numbered ways of putting dark text on a light box,
	                           to see which ones the client draws
	    /bi probe retext       with the rack open: set every text on it again, moving
	                           nothing, to see whether missing ones come back
	    /bi probe clear

	1 compares, for every pre-broken line of every contract-2 page installed,
	the width the press measured in the browser (`w` in the manifest, in page
	pixels) with the width this client gives the same string in the same font
	at the same size. Small and consistent is what we want; a few percent of
	drift only moves the ragged right edge.

	VERTICAL PLACEMENT is not something a width can tell. The browser's `h`
	is the font's content area (ascent + descent: Anton at 80 is 120) and `y`
	is its top; the game puts a string's top about ascent / (ascent + descent)
	of the size above the baseline. `/bi probe overlay` shows the boxes and
	`/bi probe nudge` tries a correction by eye.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Probe = {}
B.Probe = Probe

local function store()
	B.db.probe = B.db.probe or {}
	return B.db.probe
end

local function client()
	local version, build, date, toc = GetBuildInfo()
	return { version = version, build = build, date = date, toc = toc }
end

-- ---------------------------------------------------------------------------
-- 1. text fidelity
-- ---------------------------------------------------------------------------

function Probe:Text()
	-- MEASURED ON THE READER'S OWN STRINGS. A spare FontString under a 1x1
	-- frame gave nonsense on Forever (every height 17.25, Anton at 80 measured
	-- a third of what the reader draws), so each page is painted for real and
	-- the pool read back, in page pixels.
	local R = B.Reader
	local was = { item = R.item, page = R.page, zoomed = R.zoomed, open = R:IsOpen() }
	R:Build()

	local rows, worst, total, n = {}, 0, 0, 0
	local missing, perFont = {}, {}
	local shrunk = 0

	for _, item in ipairs(B.Registry:Items()) do
		R.item, R.zoomed = item, nil
		R:Size()
		for p, page in ipairs(item.pages) do
			if type(page) == "table" and page.lines then
				R.page = p
				R:Paint()
				local k = (R.frame.sheet:GetWidth() or 1024) / (R:Shape())
				if k <= 0 then k = 1 end
				for i, l in ipairs(page.lines) do
					local fs = R.pool[i]
					if fs and not l.wrap and l.w and l.w > 0 and not l.text:find("{", 1, true) then
						local want = (item.fonts[l.font or ""] or ""):lower():gsub("/", "\\")
						local have = (fs:GetFont() or ""):lower():gsub("/", "\\")
						if want ~= "" and have ~= want then missing[l.font or "?"] = true end
						local got = (fs:GetStringWidth() or 0) / k
						local gotH = (fs:GetStringHeight() or 0) / k
						local err = (got - l.w) / l.w * 100
						n = n + 1
						total = total + math.abs(err)
						if math.abs(err) > math.abs(worst) then worst = err end
						rows[#rows + 1] = {
							issue = item.key, page = p, line = i, font = l.font,
							size = l.size, browser = l.w, client = got,
							height = gotH, browserH = l.h, errPct = err,
							shrunkPct = R.shrunk[i] and R.shrunk[i] * 100 or nil,
						}
						if R.shrunk[i] then shrunk = shrunk + 1 end
						local pf = perFont[l.font or "?"] or { n = 0, err = 0, hOverSize = 0 }
						perFont[l.font or "?"] = pf
						pf.n = pf.n + 1
						pf.err = pf.err + err
						pf.hOverSize = pf.hOverSize + gotH / l.size
					end
				end
			end
		end
	end

	-- Put the reader back as it was found.
	R.item, R.page, R.zoomed = was.item, was.page, was.zoomed
	if was.open and was.item then
		R:Size(); R:Paint()
	else
		R.item = nil
	end

	local fonts = {}
	for font, pf in pairs(perFont) do
		fonts[font] = {
			lines = pf.n,
			meanWidthErrPct = pf.err / pf.n,
			clientHeightOverSize = pf.hOverSize / pf.n,
		}
	end

	local out = { client = client(), lines = n, worstPct = worst,
		meanAbsPct = n > 0 and total / n or 0, missingFonts = missing,
		fonts = fonts, rows = rows, measuredOn = "reader", shrunk = shrunk }
	store().text = out

	if n == 0 then
		B:Print("text probe: no contract-2 pages installed to measure")
	else
		B:Print(string.format("text probe: %d lines, mean |error| %.2f%%, worst %.2f%%, %d shrunk to fit",
			n, out.meanAbsPct, worst, shrunk))
	end
	for font, f in pairs(fonts) do
		B:Print(string.format("text probe: %s, %d lines, width %+.1f%%, height %.2f x size",
			font, f.lines, f.meanWidthErrPct, f.clientHeightOverSize))
	end
	for font in pairs(missing) do
		B:Print("text probe: font '" .. font .. "' did not load on this client")
	end
	return out
end

--- Every printable character, alone, in each font and size the installed
--  pages use, drawn on the reader's sheet and read back in page pixels; with
--  the scales in play. Lines come out 4 to 8% wider than the browser and it
--  is not kerning, so this is for working out the rule offline.
function Probe:Glyphs()
	local R = B.Reader
	R:Build()
	local hadItem = R.item
	local wanted = {}
	for _, item in ipairs(B.Registry:Items()) do
		for _, page in ipairs(item.pages) do
			if type(page) == "table" and page.lines then
				for _, l in ipairs(page.lines) do
					local path = item.fonts[l.font or ""]
					if path then wanted[(l.font or "?") .. "@" .. l.size] = { path = path, size = l.size } end
				end
			end
		end
		if not R.item then R.item = item end
	end
	R:Size()
	R.item = hadItem

	local sheet = R.frame.sheet
	local k = (sheet:GetWidth() or 1024) / (B.Reader:Shape())
	if k <= 0 then k = 1 end
	self.gfs = self.gfs or sheet:CreateFontString(nil, "OVERLAY")
	local fs = self.gfs
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, 0)
	fs:SetWordWrap(false)

	local px, py = 0, 0
	if GetPhysicalScreenSize then px, py = GetPhysicalScreenSize() end
	local out = {
		client = client(),
		k = k,
		sheetEffectiveScale = sheet:GetEffectiveScale(),
		uiParentScale = UIParent:GetScale(),
		uiParentHeight = UIParent:GetHeight(),
		physicalWidth = px, physicalHeight = py,
		fonts = {},
	}
	local n = 0
	for key, f in pairs(wanted) do
		fs:SetFont(f.path, f.size * k, "")
		local widths = {}
		for c = 32, 126 do
			local ch = string.char(c)
			-- A space alone measures nothing: measure it between two bars.
			if ch == " " then
				-- "||" is one drawn bar: | is WoW's escape character.
				fs:SetText("|| ||"); local a = fs:GetStringWidth() or 0
				fs:SetText("||||"); widths["space"] = (a - (fs:GetStringWidth() or 0)) / k
			else
				fs:SetText(ch == "|" and "||" or ch)
				widths[ch] = (fs:GetStringWidth() or 0) / k
			end
		end
		out.fonts[key] = widths
		n = n + 1
	end
	fs:SetText("")
	fs:Hide()
	store().glyphs = out
	B:Print(string.format("glyph probe: %d font sizes, sheet k %.3f, effective scale %.3f, screen %dx%d",
		n, k, out.sheetEffectiveScale, px or 0, py or 0))
	return out
end

-- ---------------------------------------------------------------------------
-- 2. what this client has
-- ---------------------------------------------------------------------------

function Probe:Api()
	local f = CreateFrame("Frame")
	local fs = f:CreateFontString(nil, "OVERLAY")
	fs:SetFont(B.Skin.FONT, 12, "")
	local tex = f:CreateTexture()

	local rotated = false
	if fs.SetRotation then
		rotated = pcall(fs.SetRotation, fs, math.rad(9))
	end

	local out = {
		client = client(),
		fontStringSetRotation = fs.SetRotation ~= nil,
		fontStringRotationCallOk = rotated,
		fontStringSetWordWrap = fs.SetWordWrap ~= nil,
		fontStringSetSpacing = fs.SetSpacing ~= nil,
		fontStringSetMaxLines = fs.SetMaxLines ~= nil,
		fontStringSetTextScale = fs.SetTextScale ~= nil,
		textureSetRotation = tex.SetRotation ~= nil,
		textureSetColorTexture = tex.SetColorTexture ~= nil,
		maskTexture = f.CreateMaskTexture ~= nil,
		propagateKeyboard = f.SetPropagateKeyboardInput ~= nil,
		cTimer = C_Timer ~= nil and C_Timer.After ~= nil,
		cAddOns = C_AddOns ~= nil,
		getBattlefieldStatus = GetBattlefieldStatus ~= nil,
		getMaxBattlefieldID = GetMaxBattlefieldID ~= nil,
		unitIsAFK = UnitIsAFK ~= nil,
		unitOnTaxi = UnitOnTaxi ~= nil,
		isInGroup = IsInGroup ~= nil,
		isInInstance = IsInInstance ~= nil,
		latticeLoaded = _G.AetherUI_IFEC ~= nil,
	}
	-- What each realm call gives, as text: {realm} came out empty on Forever.
	out.realmCalls = {
		GetRealmName = tostring(GetRealmName and GetRealmName()),
		GetNormalizedRealmName = tostring(GetNormalizedRealmName and GetNormalizedRealmName()),
		UnitFullName = tostring(UnitFullName and select(2, UnitFullName("player"))),
	}
	store().api = out

	local no = {}
	for k, v in pairs(out) do
		if v == false then no[#no + 1] = k end
	end
	table.sort(no)
	B:Print("api probe: client", out.client.version, "toc", out.client.toc)
	B:Print("api probe: missing or failed:", #no > 0 and table.concat(no, ", ") or "nothing")
	return out
end

-- ---------------------------------------------------------------------------
-- 3. which events fire
-- ---------------------------------------------------------------------------

local WATCH = {
	"UPDATE_BATTLEFIELD_STATUS", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
	"GROUP_ROSTER_UPDATE", "READY_CHECK", "PLAYER_FLAGS_CHANGED",
	"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
	"ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
	"RESURRECT_REQUEST", "CONFIRM_SUMMON", "LFG_UPDATE", "PVPQUEUE_ANYWHERE_SHOW",
}

local watcher

function Probe:Events(on, quiet)
	local s = store()
	s.events = s.events or {}
	s.eventsOn = on and true or nil

	if not watcher then
		watcher = CreateFrame("Frame")
		watcher:SetScript("OnEvent", function(_, event, a1, a2)
			local s = store()
			local log = s.events
			if not s.eventsOn or not log or #log >= 1000 then return end
			log[#log + 1] = {
				t = date("%H:%M:%S"), event = event,
				a1 = a1 ~= nil and tostring(a1) or nil,
				a2 = a2 ~= nil and tostring(a2) or nil,
				dead = UnitIsDeadOrGhost("player") and true or false,
				combat = UnitAffectingCombat("player") and true or false,
				taxi = (UnitOnTaxi and UnitOnTaxi("player")) and true or false,
				zone = GetRealZoneText and GetRealZoneText() or nil,
			}
		end)
	end

	if on then
		local unknown = {}
		for _, event in ipairs(WATCH) do
			if not pcall(watcher.RegisterEvent, watcher, event) then
				unknown[#unknown + 1] = event
			end
		end
		s.unknownEvents = unknown
		-- A marker, so a log that spans sessions can be read in pieces.
		s.events[#s.events + 1] = { t = date("%H:%M:%S"), event = "-- log on",
			a1 = client().version }
		if not quiet then
			B:Print("event log on. Not on this client:",
				#unknown > 0 and table.concat(unknown, ", ") or "none")
		else
			B:Print("event log still on (" .. #s.events .. " entries). /bi probe events off to stop")
		end
	else
		if watcher then watcher:UnregisterAllEvents() end
		B:Print("event log off,", #s.events, "entries kept. /reload to write them to disk")
	end
end

-- ---------------------------------------------------------------------------
-- the overlay: where the browser put each line, drawn over the live text
-- ---------------------------------------------------------------------------

local boxes = {}

local function edge(sheet, i)
	local t = boxes[i]
	if not t then
		t = sheet:CreateTexture(nil, "OVERLAY", nil, 7)
		if t.SetColorTexture then t:SetColorTexture(1, 0, 0.6, 0.8)
		else t:SetTexture(1, 0, 0.6, 0.8) end
		boxes[i] = t
	end
	t:SetParent(sheet)
	t:ClearAllPoints()
	return t
end

local function drawOverlay(sheet, lines, k)
	local used = 0
	if store().overlay then
		for _, l in ipairs(lines) do
			if l.w and l.h then
				local x, y, w, h = l.x * k, -l.y * k, l.w * k, l.h * k
				-- Four one-pixel edges: the line box. A fifth, dimmer, at the
				-- middle: the browser centres the glyphs on it.
				local sides = {
					{ x, y, w, 1 }, { x, y - h + 1, w, 1 },
					{ x, y, 1, h }, { x + w - 1, y, 1, h },
					{ x, y - h / 2, w, 1 },
				}
				for j, r in ipairs(sides) do
					used = used + 1
					local t = edge(sheet, used)
					t:SetPoint("TOPLEFT", sheet, "TOPLEFT", r[1], r[2])
					t:SetSize(r[3], r[4])
					t:SetAlpha(j == 5 and 0.35 or 0.8)
					t:Show()
				end
			end
		end
	end
	for i = used + 1, #boxes do boxes[i]:Hide() end
end

B:Listen("PAINTED", drawOverlay)

function Probe:Overlay()
	local s = store()
	s.overlay = (not s.overlay) or nil
	B:Print("overlay", s.overlay and "on" or "off")
	if B.Reader:IsOpen() then B.Reader:Paint() end
end

function Probe:Nudge(arg)
	local font, value = (arg or ""):match("^(%S+)%s*(%S*)$")
	local s = store()
	s.nudge = s.nudge or {}
	if not font then
		local parts = {}
		for f, v in pairs(s.nudge) do parts[#parts + 1] = f .. " " .. v end
		B:Print("nudge:", #parts > 0 and table.concat(parts, ", ") or "none set")
		return
	end
	s.nudge[font] = tonumber(value)
	B:Print("nudge", font, s.nudge[font] and string.format("%.3f x size", s.nudge[font]) or "cleared")
	if B.Reader:IsOpen() then B.Reader:Paint() end
end

B:Listen("READY", function()
	if B.db and B.db.probe and B.db.probe.eventsOn then Probe:Events(true, true) end
end)

-- ---------------------------------------------------------------------------
-- 4. a full table
-- ---------------------------------------------------------------------------

-- Stand-ins borrowing the starter issue's pages, named after the mockup's
-- covers. Registered as a pack of their own, gone at the next /reload.
local STANDINS = {
	{ "rez_me_up", "Rez Me Up!", "GHOST WALK OF SHAME", "Brainda" },
	{ "what_mount", "What Mount?", "42 SADDLES TESTED", "the 2 o'clock" },
	{ "explorers", "Explorers' League Quarterly", "THE LONG WALK OF THE MURLOC", "the householder" },
	{ "questionable", "The Azeroth Journal of Questionable Experiment", "INFORMED CONSENT: IS IT NECESSARY?", "Dr. Veoj" },
	{ "my_imp", "Take a Hearth, No. 15", "MY IMP TOLD EVERYONE", "the cleaner" },
	{ "win_gold", "Puzzle Corner", "WIN 500 GOLD", "the cleaner" },
}

function Probe:Rack()
	if B.Registry.packs.BackIssues_ProbeRack then
		B.Rack:Open()
		return B:Print("the stand-ins are already on the table")
	end
	local source = B.Registry:Items()[1]
	if not source then return B:Print("no issue installed to borrow pages from") end
	local items = {}
	for _, s in ipairs(STANDINS) do
		items[#items + 1] = {
			id = s[1], title = s[2], headline = s[3], donor = s[4],
			cover = source.cover, pages = source.pages,
		}
	end
	B.Registry:Register({
		packId = "BackIssues_ProbeRack", apiVersion = 2, displayName = "Probe stand-ins",
		pile = "probe", fonts = source.fonts, items = items,
	})
	B.Rack:Open()
	B:Print("six stand-ins on the table; /reload takes them away")
end

-- Every FontString on the rack, for text that is set but does not show.
function Probe:Strings()
	local rack = B.Rack and B.Rack.frame
	if not rack or not rack:IsShown() then return B:Print("open the rack first: /bi") end
	local left, top = rack:GetLeft() or 0, rack:GetTop() or 0
	local out, blank = {}, 0
	local function walk(frame, path)
		for _, r in ipairs({ frame:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "FontString" then
				local font, size = r:GetFont()
				local cr, cg, cb, ca = r:GetTextColor()
				local layer, sub = r:GetDrawLayer()
				local row = {
					path = path, text = r:GetText(),
					shown = r:IsShown(), visible = r:IsVisible(),
					font = font, size = size,
					color = string.format("%.2f %.2f %.2f %.2f", cr or -1, cg or -1, cb or -1, ca or -1),
					alpha = r:GetAlpha(), shadow = r.GetShadowOffset and select(1, r:GetShadowOffset()) or nil,
					stringW = r:GetStringWidth(), w = r:GetWidth(), h = r:GetHeight(),
					x = r:GetLeft() and (r:GetLeft() - left) or nil,
					y = r:GetTop() and (top - r:GetTop()) or nil,
					layer = layer, sub = sub,
					level = frame:GetFrameLevel(), frameAlpha = frame:GetEffectiveAlpha(),
					rotation = r.GetRotation and r:GetRotation() or nil,
				}
				out[#out + 1] = row
				if row.text and row.text ~= "" and (not row.visible or (row.stringW or 0) <= 0) then
					blank = blank + 1
				end
			end
		end
		for i, child in ipairs({ frame:GetChildren() }) do walk(child, path .. "/" .. i) end
	end
	walk(rack, "rack")
	store().strings = out
	B:Print(#out .. " texts on the rack, " .. blank .. " set but not drawn; /reload to write them")
end

-- Sets every text on the open rack again, unchanged. If the missing ones
-- then show, they were set but never redrawn; if not, something blocks them.
function Probe:Retext()
	local rack = B.Rack and B.Rack.frame
	if not rack or not rack:IsShown() then return B:Print("open the rack first: /bi") end
	local n = 0
	local function walk(frame)
		for _, r in ipairs({ frame:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "FontString" then
				local text = r:GetText()
				if text and text ~= "" then
					r:SetText("")
					r:SetText(text)
					n = n + 1
				end
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do walk(child) end
	end
	walk(rack)
	B:Print(n .. " texts set again")
end

-- Ten ways to put dark text on a light box, numbered, side by side. On the
-- rack, READ IT, the scrap and the placard draw their fill but not their
-- text, while the tab, built much the same way, shows both. Whichever of
-- these show "SAMPLE" says why. Case 1 is built exactly as READ IT is.
local SWATCH = {
	"as READ IT: Button, flat fill, then ink text",
	"text made before the fill",
	"bone text, not ink",
	"a Frame, not a Button",
	"fill from the edge texture, tinted",
	"the game's own font",
	"text on OVERLAY 7, fill on BACKGROUND -8",
	"text in a child frame above",
	"fill in a sibling frame below; text alone",
	"mid-grey text",
	-- Round two: 1 to 10 all drew. What the rack's failing texts share is a
	-- texture in their own frame that reaches outside it (READ IT's glow, the
	-- scrap's and placard's shadows); the tab and CARRY ON have none.
	"as 1, plus a flat glow 6 px outside the box",
	"the real Skin.Button, primary",
	"as 1, plus the soft shadow 15 px outside",
	"as 1, plus a glow kept inside the box",
	"the real Skin.Button, outline (as CARRY ON)",
}

function Probe:Swatch()
	if self.swatch then
		self.swatch:SetShown(not self.swatch:IsShown())
		return
	end
	local Skin = B.Skin
	local c = Skin.c
	local panel = CreateFrame("Frame", nil, UIParent)
	panel:SetFrameStrata("DIALOG")
	panel:SetSize(5 * 150 + 20, 3 * 90 + 20)
	panel:SetPoint("TOP", UIParent, "TOP", 0, -80)
	local back = panel:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints(panel)
	back:SetColorTexture(c.panel[1], c.panel[2], c.panel[3], 1)
	self.swatch = panel

	for i in ipairs(SWATCH) do
		local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
		local x, y = 10 + col * 150, -(10 + row * 90)

		local num = Skin.Text(panel, 14, c.bone)
		num:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
		num:SetText(tostring(i))

		if i == 12 or i == 15 then
			local real = Skin.Button(panel, "SAMPLE", 130, 46, i == 12 and "primary" or "outline", 14)
			real:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y - 22)
		else

		local kind = (i == 4) and "Frame" or "Button"
		local box = CreateFrame(kind, nil, panel)
		box:SetSize(130, 46)
		box:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y - 22)

		if i == 11 or i == 14 then
			local glow = box:CreateTexture(nil, "BACKGROUND", nil, -8)
			local d = (i == 11) and 6 or -4
			glow:SetPoint("TOPLEFT", box, "TOPLEFT", -d, d)
			glow:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", d, -d)
			glow:SetColorTexture(c.bone[1], c.bone[2], c.bone[3], 0.5)
		elseif i == 13 then
			local shadow = box:CreateTexture(nil, "BACKGROUND", nil, -2)
			shadow:SetTexture([[Interface\AddOns\BackIssues\Media\Textures\soft]])
			shadow:SetVertexColor(0, 0, 0, 0.6)
			shadow:SetPoint("TOPLEFT", box, "TOPLEFT", -15, 15)
			shadow:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 15, -15)
		end

		local textOwner = box
		if i == 8 then
			textOwner = CreateFrame("Frame", nil, box)
			textOwner:SetAllPoints(box)
			textOwner:SetFrameLevel(box:GetFrameLevel() + 1)
		end

		local fs
		local function makeText()
			local colour = (i == 3) and c.bone or (i == 10) and { 0.5, 0.5, 0.5 } or c.ink
			local font = (i == 6) and Skin.FALLBACK or nil
			fs = Skin.Text(textOwner, 14, colour, "CENTER", font)
			fs:SetPoint("CENTER", box, "CENTER")
			if i == 7 then fs:SetDrawLayer("OVERLAY", 7) end
			fs:SetText("SAMPLE")
		end

		if i == 2 then makeText() end
		if i == 9 then
			local under = CreateFrame("Frame", nil, panel)
			under:SetAllPoints(box)
			under:SetFrameLevel(math.max(0, box:GetFrameLevel() - 1))
			local t = under:CreateTexture(nil, "BACKGROUND")
			t:SetAllPoints(under)
			t:SetColorTexture(c.slime[1], c.slime[2], c.slime[3], 1)
		else
			local fill = box:CreateTexture(nil, "BACKGROUND", nil, (i == 7) and -8 or 0)
			fill:SetAllPoints(box)
			if i == 5 then
				fill:SetTexture([[Interface\AddOns\BackIssues\Media\Textures\edge]])
				fill:SetVertexColor(c.slime[1], c.slime[2], c.slime[3], 1)
			else
				fill:SetColorTexture(c.slime[1], c.slime[2], c.slime[3], 1)
			end
		end
		if i ~= 2 then makeText() end
		end
	end
	B:Print("swatch up: which numbers show SAMPLE? /bi probe swatch again hides it")
end

-- ---------------------------------------------------------------------------

function Probe:Run(arg)
	local cmd, rest = (arg or ""):match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()

	if cmd == "text" then
		self:Text()
	elseif cmd == "api" then
		self:Api()
	elseif cmd == "events" then
		self:Events(rest:lower() ~= "off")
	elseif cmd == "glyphs" then
		self:Glyphs()
	elseif cmd == "overlay" then
		self:Overlay()
	elseif cmd == "nudge" then
		self:Nudge(rest)
	elseif cmd == "strings" then
		self:Strings()
	elseif cmd == "retext" then
		self:Retext()
	elseif cmd == "swatch" then
		self:Swatch()
	elseif cmd == "rack" then
		self:Rack()
	elseif cmd == "clear" then
		if watcher then watcher:UnregisterAllEvents() end
		B.db.probe = {}
		B:Print("probe results cleared")
	else
		self:Api()
		self:Text()
		self:Glyphs()
		B:Print("results are in the saved variables after a /reload")
	end
end
