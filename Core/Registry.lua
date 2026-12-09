--[[--------------------------------------------------------------------------
	Back Issues :: registry

	Content ships as separate addons, one volume a quarter, each gaining a
	pile a month (an issue's `pile` says which). This is where they
	announce themselves and where their manifests are merged into one rack.

	Adapted from Lattice's IFEC registry, with the audio taken out and the
	page contract widened: a page is either a texture path (contract 1, the
	whole page baked) or a table of background plus live text lines
	(contract 2). See docs/CONTRACT.md.

	Never raises. A pack is somebody else's data, and one bad manifest must
	not stop the next from registering.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Registry = {
	API_MIN = 1,
	API_MAX = 2,
	packs  = {},   -- packId -> { manifest fields, items }
	order  = {},   -- accepted packIds, sorted
	failed = {},   -- { packId, reason }
	byKey  = {},   -- "packId:itemId" -> item
}
B.Registry = Registry

local function refuse(packId, reason)
	Registry.failed[#Registry.failed + 1] = { packId = packId or "?", reason = reason }
	return false, reason
end

local function lineOk(l)
	return type(l) == "table"
		and type(l.text) == "string"
		and type(l.x) == "number" and type(l.y) == "number"
		and type(l.size) == "number" and l.size > 0
end

local function pageOk(page)
	if type(page) == "string" then return page ~= "" end
	if type(page) ~= "table" then return false end
	if page.bg ~= nil and (type(page.bg) ~= "string" or page.bg == "") then return false end
	if page.lines ~= nil then
		if type(page.lines) ~= "table" then return false end
		for _, l in ipairs(page.lines) do
			if not lineOk(l) then return false end
		end
	end
	-- A page with neither is a blank sheet, which is a row in the rack that
	-- opens onto nothing.
	return page.bg ~= nil or (page.lines ~= nil and #page.lines > 0)
end

local function itemOk(item)
	if type(item) ~= "table" then return false end
	if type(item.id) ~= "string" or item.id == "" then return false end
	if type(item.title) ~= "string" or item.title == "" then return false end
	-- Lattice's packs mark magazines `type = "gossip"`. Ours need no type, but
	-- anything else here is audio that wandered in.
	if item.type ~= nil and item.type ~= "gossip" then return false end
	if type(item.pages) ~= "table" or #item.pages == 0 then return false end
	for _, page in ipairs(item.pages) do
		if not pageOk(page) then return false end
	end
	return true
end

--- Take a pack's manifest, or say why not.
function Registry:Register(manifest)
	if type(manifest) ~= "table" then return refuse(nil, "malformed") end

	local packId = manifest.packId
	if type(packId) ~= "string" or packId == "" then return refuse(nil, "no id") end
	if self.packs[packId] then return refuse(packId, "duplicate") end

	local api = manifest.apiVersion
	if type(api) ~= "number" then return refuse(packId, "malformed") end
	if api < self.API_MIN then return refuse(packId, "too old") end
	if api > self.API_MAX then return refuse(packId, "too new") end

	if type(manifest.items) ~= "table" then return refuse(packId, "no items") end

	local fonts = type(manifest.fonts) == "table" and manifest.fonts or {}
	-- Load the pack's fonts now, as the rack's own are (Skin.lua, the
	-- warm-up): text set the moment a font first loads can stay blank.
	if B.Skin and B.Skin.Warm then
		for _, path in pairs(fonts) do B.Skin.Warm(path) end
	end
	local items = {}
	for _, item in ipairs(manifest.items) do
		if itemOk(item) then
			local copy = {
				key      = packId .. ":" .. item.id,
				packId   = packId,
				id       = item.id,
				title    = item.title,
				masthead = item.masthead,
				format   = item.format,   -- "rag", "consumer", "geographic", ...
				donor    = item.donor,    -- who left it in the waiting room
				cover    = item.cover,    -- optional texture for the rack
				headline = item.headline, -- optional, for the rack's ticker
				pages    = item.pages,
				fonts    = fonts,
				-- A quarterly volume gains a month's pile at a time, so an
				-- issue may name its own; else the pack's.
				pile     = type(item.pile) == "string" and item.pile or manifest.pile,
			}
			items[#items + 1] = copy
			self.byKey[copy.key] = copy
		end
	end
	if #items == 0 then return refuse(packId, "no items") end

	self.packs[packId] = {
		packId = packId,
		displayName = manifest.displayName or packId,
		pile = manifest.pile,
		items = items,
	}
	self.order[#self.order + 1] = packId
	table.sort(self.order)

	B:Fire("ITEMS")
	return true
end

--- Every issue, packs in a stable order and issues in the order the pack
--  listed them. Never depends on which addon happened to load first.
function Registry:Items()
	local out = {}
	for _, packId in ipairs(self.order) do
		for _, item in ipairs(self.packs[packId].items) do
			out[#out + 1] = item
		end
	end
	return out
end

function Registry:Get(key)
	return self.byKey[key]
end

--- Manifests left for us by packs that loaded before we did.
function Registry:Drain()
	local pending = _G.BackIssues_Pending
	if type(pending) ~= "table" then return 0 end
	local taken = 0
	for _, manifest in ipairs(pending) do
		local ok, accepted = pcall(self.Register, self, manifest)
		if ok and accepted then taken = taken + 1 end
	end
	_G.BackIssues_Pending = nil
	return taken
end

-- THE HANDSHAKE, BOTH WAYS ROUND, same as IFEC's: a pack that loads after us
-- calls straight in, and one that loaded first leaves its manifest in
-- BackIssues_Pending where Drain looks.
BackIssues.apiVersion = Registry.API_MAX

function BackIssues.Register(manifest)
	return Registry:Register(manifest)
end

function BackIssues.Items()
	return Registry:Items()
end

Registry:Drain()
B:On("PLAYER_LOGIN", function() Registry:Drain() end)
