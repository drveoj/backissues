--[[--------------------------------------------------------------------------
	Back Issues :: core

	The addon table, the saved variables and a small event dispatcher.

	`B` is private to this addon's files. `BackIssues` is the public global:
	content packs and Lattice talk to that and nothing else. The public
	surface is documented in docs/CONTRACT.md.
----------------------------------------------------------------------------]]

local ADDON, B = ...

BackIssues = BackIssues or {}
B.API = BackIssues
B.ADDON = ADDON

local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
B.version = (meta and meta(ADDON, "Version")) or "dev"

local DEFAULTS = {
	-- itemKey -> { page = n, done = bool }
	progress = {},
	-- "itemKey/gridId" -> the reader's answers in a crossword, row by row:
	-- a letter, "." empty, "#" a block (UI/Grid.lua)
	grids = {},
	-- How much of a page's height (1024) to draw, as a fraction. The screen only clamps.
	readerScale = 0.7,
	-- Offer the rack when a wait starts.
	prompt = true,
	-- The one line in chat at login (version, commands, where to ask).
	-- /bi greet switches it off.
	greet = true,
	-- Which waits the receptionist notices. Flight paths are IFEC's.
	waits = { battleground = true, dead = true, group = false, afk = false },
	-- The minimap button: where on the rim (degrees, 0 is east), and hidden.
	minimap = { angle = 215, hide = false },
}

local function fill(into, from)
	for k, v in pairs(from) do
		if type(v) == "table" then
			if type(into[k]) ~= "table" then into[k] = {} end
			fill(into[k], v)
		elseif into[k] == nil then
			into[k] = v
		end
	end
	return into
end

function B:Print(...)
	local msg = strjoin(" ", tostringall(...))
	DEFAULT_CHAT_FRAME:AddMessage("|cffff6a4dBack Issues|r: " .. msg)
end

-- ---------------------------------------------------------------------------
-- events
-- ---------------------------------------------------------------------------

local frame = CreateFrame("Frame")
local handlers = {}

--- Run `fn(...)` whenever `event` fires. Returns false if this client does
--  not have the event at all: Era and Forever do not share every one, and
--  registering an unknown event is a Lua error rather than a quiet no.
function B:On(event, fn)
	if not handlers[event] then
		if not pcall(frame.RegisterEvent, frame, event) then return false end
		handlers[event] = {}
	end
	table.insert(handlers[event], fn)
	return true
end

frame:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	if not list then return end
	for i = 1, #list do
		local ok, err = pcall(list[i], ...)
		if not ok then geterrorhandler()(err) end
	end
end)

--- Listeners inside the addon: B:Listen("ITEMS", fn), B:Fire("ITEMS").
local listeners = {}

function B:Listen(what, fn)
	listeners[what] = listeners[what] or {}
	table.insert(listeners[what], fn)
end

function B:Fire(what, ...)
	local list = listeners[what]
	if not list then return end
	for i = 1, #list do
		local ok, err = pcall(list[i], ...)
		if not ok then geterrorhandler()(err) end
	end
end

-- ---------------------------------------------------------------------------
-- start-up
-- ---------------------------------------------------------------------------

B:On("ADDON_LOADED", function(name)
	if name ~= ADDON then return end
	BackIssuesDB = fill(BackIssuesDB or {}, DEFAULTS)
	-- The development probe's results and switches (its overlay, its event
	-- log), from before it was removed in December 2026.
	BackIssuesDB.probe = nil
	B.db = BackIssuesDB
end)

--- One line in chat at login, as Lattice and Tintean do: the version, the
--  two commands, and where to ask. ONE line: a greeting that scrolls the chat
--  frame is one people switch off (/bi greet does).
function B:Greet()
	if B.db and B.db.greet == false then return end
	local cmd, gold = "|cffa8f04a", "|cffffd100"
	B:Print("v" .. B.version .. " loaded  \194\183  " .. cmd .. "/bi|r the rack  \194\183  "
		.. cmd .. "/bi options|r settings  \194\183  Help: " .. gold .. "discord.gg/drveoj|r")
end

B:On("PLAYER_LOGIN", function()
	B.ready = true
	B:Greet()
	B:Fire("READY")
end)

-- ---------------------------------------------------------------------------
-- hooks for a host UI (Lattice)
-- ---------------------------------------------------------------------------

--- Parent our windows to `host` instead of UIParent. Lattice passes the frame
--  it keeps outside UIParent, so the reader survives the interface being
--  hidden in flight.
function BackIssues.SetHost(host)
	B.host = host
	B:Fire("HOST")
end

--- Keep the bottom `px` of the screen (in UIParent's units) clear of the rack
--  and the reader. Lattice docks its in-flight console there while you read
--  (Joe, 2026-12-09: the console sat over the rack), and gives it back with
--  nil or 0. The open windows fit themselves into what is left at once.
function BackIssues.Reserve(px)
	px = tonumber(px) or 0
	if px < 0 then px = 0 end
	if px == (B.reserve or 0) then return end
	B.reserve = px
	B:Fire("RESERVE")
end

--- The reserved band: B.reserve, in UIParent's units.
function B.Reserved()
	return B.reserve or 0
end

--- Keep a window of ours on screen when something fades UIParent. Lattice's
--  zen (Lattice/Modules/Zen.lua) takes the whole interface to alpha 0 when
--  you go idle or step away, and a child of UIParent goes with it: Brainda's
--  notice came up invisible over zen, and a page read for a minute without
--  touching the mouse faded out under you. Ignoring the parent's alpha keeps
--  ours drawn over zen's pane; Alt-Z still hides it (that is Hide, not
--  alpha). Lattice's own lifting leaves alone a frame that already ignores
--  its parent's alpha (Fader:Lift), so the two never undo each other.
function B.AboveFades(f)
	if f and f.SetIgnoreParentAlpha then f:SetIgnoreParentAlpha(true) end
end

--- Whether Lattice's zen comes up when you step away: Lattice loaded, its
--  fader on, zen on and set to start on AFK. Read off its saved settings
--  (Lattice/Core/Config.lua, profile.modules.zen), for the options' note.
function B.ZenOnAway()
	local L = _G.Lattice
	local p = type(L) == "table" and L.db and L.db.profile
	if type(p) ~= "table" then return false end
	local fader, zen = p.fader, p.modules and p.modules.zen
	if type(zen) ~= "table" or zen.enabled == false or zen.onAFK == false then return false end
	if type(fader) == "table" and fader.enabled == false then return false end
	return true
end
