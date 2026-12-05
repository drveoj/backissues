--[[--------------------------------------------------------------------------
	Back Issues :: legacy gossip

	INTERIM. Lattice's IFEC season packs already carry magazines, as items with
	`type = "gossip"` registered through the global AetherUI_IFEC.Register.
	Until Lattice forwards those itself (docs/LATTICE-HANDOVER.md), this file
	listens in on that call and copies the gossip items onto our rack.

	BEST EFFORT, AND IT DEPENDS ON LOAD ORDER. Lattice publishes
	AetherUI_IFEC.Register when it starts; we can only wrap it once it exists.
	OptionalDeps puts Lattice before us and the packs normally load after
	both, in which case this sees every pack. A pack that registered before
	the wrap went on is missed. Delete this file when the handover lands.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local wrapped

local function adopt(manifest)
	if type(manifest) ~= "table" or type(manifest.items) ~= "table" then return end
	if type(manifest.packId) ~= "string" then return end
	if B.Registry.packs["legacy:" .. manifest.packId] then return end

	local gossip = {}
	for _, item in ipairs(manifest.items) do
		if type(item) == "table" and item.type == "gossip" then
			gossip[#gossip + 1] = item
		end
	end
	if #gossip == 0 then return end

	B.Registry:Register({
		-- Prefixed, so a pack that later registers with us directly under its
		-- own name is not refused as a duplicate of its own legacy copy.
		packId      = "legacy:" .. manifest.packId,
		apiVersion  = 1,
		displayName = manifest.displayName,
		items       = gossip,
	})
end

local function wrap()
	local ifec = _G.AetherUI_IFEC
	if type(ifec) ~= "table" or type(ifec.Register) ~= "function" then return end
	if wrapped == ifec.Register then return end

	local original = ifec.Register
	local function relay(manifest, ...)
		pcall(adopt, manifest)
		return original(manifest, ...)
	end
	ifec.Register = relay
	wrapped = relay
end

-- Anything still waiting for a console that never drained it.
local function pending()
	local list = _G.AetherUI_IFEC_Pending
	if type(list) ~= "table" then return end
	for _, manifest in ipairs(list) do pcall(adopt, manifest) end
end

B:On("ADDON_LOADED", function() wrap() end)
B:On("PLAYER_LOGIN", function()
	wrap()
	pending()
end)
wrap()
