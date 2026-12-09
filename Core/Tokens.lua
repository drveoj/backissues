--[[--------------------------------------------------------------------------
	Back Issues :: tokens

	The reader's own character, dropped into the copy. A real-life weekly is a
	confession, so the story is "as told to" by whoever is reading it.

	    {name}            Morwenna
	    {level}           37
	    {class}           warlock      {Class} Warlock      {CLASS} WARLOCK
	    {race}            orc          (same three cases)
	    {guild}           Cold Tea Society
	    {guild|nobody}    the fallback is used when there is no guild
	    {home}            Orgrimmar    the capital of the reader's race
	    {realm}           Firemaw      empty on Forever, which has no realms:
	                                   use {home} for where the reader is from
	    {faction}         horde
	    {a class}         a warlock    {a race} an orc      {A race} An orc

	Only ever the reader's own character. Nothing here reads anybody else.
	Unknown tokens are left exactly as written, so a stray pair of braces in
	the copy survives.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Tokens = {}
B.Tokens = Tokens

-- Lower-cased in running prose; names are left alone.
local PROSE = { class = true, race = true, faction = true }

--- The realm, from whichever call this client fills in. Forever was seen
--  giving an empty GetRealmName() in a page's standfirst.
local function realm()
	local r = GetRealmName and GetRealmName()
	if (not r or r == "") and GetNormalizedRealmName then r = GetNormalizedRealmName() end
	if (not r or r == "") and UnitFullName then r = select(2, UnitFullName("player")) end
	return r ~= "" and r or nil
end

-- Where the reader is "from", by race (UnitRace's second return). Forever
-- has no realms, so the copy uses place names. Anything not listed falls
-- back to the faction's capital.
local HOME = {
	Human = "Stormwind", Dwarf = "Ironforge", Gnome = "Ironforge",
	NightElf = "Darnassus",
	Orc = "Orgrimmar", Troll = "Orgrimmar", Tauren = "Thunder Bluff",
	Scourge = "the Undercity", Undead = "the Undercity",
	-- Forever's new race: token "Skyborne" (race IDs 95 Alliance, 96 Horde)
	-- and capital Valanaar, on Zephras Isle, per warcraft.wiki.gg (RaceID;
	-- Skyborne (playable)), checked 9 December 2026.
	Skyborne = "Valanaar",
}
local FACTION_HOME = { Alliance = "Stormwind", Horde = "Orgrimmar" }

local function home(faction)
	local _, race = UnitRace("player")
	return HOME[race or ""] or FACTION_HOME[faction or ""]
end

-- The Skyborne's name in the client carries its faction's order ("High
-- Order", "Windshaper") in a compound whose exact form no source gives. The
-- copy wants the race: "a Skyborne", not "a High Order Skyborne - ...".
local function raceName()
	local name, race = UnitRace("player")
	if race == "Skyborne" then return "Skyborne" end
	return name
end

local function values()
	local _, faction = UnitFactionGroup("player")
	return {
		name    = UnitName("player"),
		level   = tostring(UnitLevel("player") or ""),
		class   = (UnitClass("player")),
		race    = raceName(),
		guild   = (GetGuildInfo("player")),
		realm   = realm(),
		home    = home(faction),
		faction = faction,
	}
end

local function cased(key, lower, value)
	if key == key:upper() then return value:upper() end
	if key:sub(1, 1) == key:sub(1, 1):upper() then return value end
	if PROSE[lower] then return value:lower() end
	return value
end

function Tokens:Fill(text)
	if type(text) ~= "string" or not text:find("{", 1, true) then return text end
	local v = values()

	return (text:gsub("%b{}", function(tok)
		local inner = tok:sub(2, -2)
		local body, fallback = inner:match("^(.-)|(.*)$")
		body = body or inner

		local article, key = body:match("^([aA]) (%a+)$")
		key = key or body
		if not key:match("^%a+$") then return tok end

		local lower = key:lower()
		local known = v[lower] ~= nil or lower == "guild" or lower == "realm"
		if not known then return tok end

		local value = v[lower]
		if value == nil or value == "" then
			return fallback or ""
		end
		value = cased(key, lower, value)

		if article then
			local an = value:sub(1, 1):lower():find("[aeiou]") and "n" or ""
			return article .. an .. " " .. value
		end
		return value
	end))
end
