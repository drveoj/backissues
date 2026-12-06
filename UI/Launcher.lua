--[[--------------------------------------------------------------------------
	Back Issues :: the launcher

	A button on the edge of the minimap, wearing the bitten magazine
	(docs/art/logo.png). Click opens the rack; right-click the options; drag
	it round the minimap's rim. Built by hand rather than with LibDBIcon, so
	the addon carries no libraries; if LibDataBroker is loaded anyway, the
	same launcher is offered to broker bars (Titan, ElvUI and the like).

	Saved: db.minimap.angle (degrees, 0 is east, anticlockwise) and
	db.minimap.hide. /bi minimap shows or hides it.
----------------------------------------------------------------------------]]

local ADDON, B = ...
local Skin = B.Skin

local Launcher = {}
B.Launcher = Launcher

local ICON = "Interface\\AddOns\\BackIssues\\Media\\Textures\\icon"
-- The minimap button recipe everyone uses (LibDBIcon's classic sizes): a
-- 31 px button, the tracking ring on top, the icon in the ring's hole.
local SIZE, RING, HOLE = 31, 53, 20

local button

-- ---------------------------------------------------------------------------
-- what it does
-- ---------------------------------------------------------------------------

function Launcher:Click(which)
	if which == "RightButton" then
		if B.Options then
			B.Options:Toggle()
		else
			SlashCmdList.BACKISSUES("help")
		end
	else
		B.Rack:Toggle()
	end
end

function Launcher:Tooltip(tt)
	local s = Skin.c.slime
	tt:AddLine("Back Issues", s[1], s[2], s[3])
	tt:AddLine("Something to read while you wait.", 0.73, 0.77, 0.73)
	tt:AddLine(" ")
	tt:AddDoubleLine("Click", "the rack", 0.91, 0.89, 0.82, 1, 1, 1)
	tt:AddDoubleLine("Right-click", "options", 0.91, 0.89, 0.82, 1, 1, 1)
	if button and tt == GameTooltip then
		tt:AddDoubleLine("Drag", "move round the map", 0.91, 0.89, 0.82, 1, 1, 1)
	end
end

-- ---------------------------------------------------------------------------
-- the minimap button
-- ---------------------------------------------------------------------------

local function place()
	local a = math.rad(B.db.minimap.angle)
	local r = Minimap:GetWidth() / 2 + 5
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

-- While dragging: the angle from the minimap's centre to the pointer.
local function follow()
	local mx, my = Minimap:GetCenter()
	if not mx then return end
	local s = Minimap:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	B.db.minimap.angle = math.deg(math.atan2(cy / s - my, cx / s - mx)) % 360
	place()
end

local function build()
	button = CreateFrame("Button", "BackIssuesMinimapButton", Minimap)
	button:SetSize(SIZE, SIZE)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local back = button:CreateTexture(nil, "BACKGROUND")
	back:SetSize(HOLE, HOLE)
	back:SetPoint("TOPLEFT", 7, -5)
	back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(HOLE, HOLE)
	icon:SetPoint("TOPLEFT", 6, -5)
	icon:SetTexture(ICON)
	-- Round the square art so its corners do not poke past the ring.
	local mask = button.CreateMaskTexture and button:CreateMaskTexture()
	if mask then
		mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask",
			"CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(icon)
		icon:AddMaskTexture(mask)
	end
	button.icon = icon

	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetSize(RING, RING)
	ring:SetPoint("TOPLEFT")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	button:SetScript("OnClick", function(_, which) Launcher:Click(which) end)
	button:SetScript("OnMouseDown", function() icon:SetPoint("TOPLEFT", 7, -6) end)
	button:SetScript("OnMouseUp", function() icon:SetPoint("TOPLEFT", 6, -5) end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		Launcher:Tooltip(GameTooltip)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		icon:SetPoint("TOPLEFT", 6, -5)
		self:SetScript("OnUpdate", follow)
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
	end)

	place()
end

--- Show or hide the minimap button, as db.minimap.hide says.
function Launcher:Refresh()
	if not Minimap then return end
	if not button then
		if B.db.minimap.hide then return end
		build()
	end
	button:SetShown(not B.db.minimap.hide)
	place()
end

function Launcher:SetHidden(hide)
	B.db.minimap.hide = hide and true or false
	self:Refresh()
end

-- ---------------------------------------------------------------------------
-- start-up
-- ---------------------------------------------------------------------------

B:Listen("READY", function()
	Launcher:Refresh()
	-- At login rather than load: a broker library carried by another addon
	-- may load after this one.
	local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
	if LDB and not LDB:GetDataObjectByName(ADDON) then
		LDB:NewDataObject(ADDON, {
			type = "launcher",
			label = "Back Issues",
			icon = ICON,
			OnClick = function(_, which) Launcher:Click(which) end,
			OnTooltipShow = function(tt) Launcher:Tooltip(tt) end,
		})
	end
end)
