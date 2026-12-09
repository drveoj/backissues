--[[--------------------------------------------------------------------------
	Back Issues :: welcome

	Once, a few seconds after logging in:

	  * the first time ever, Brainda welcomes you and says where the rack is;
	  * the first time after an update, she hands you what's new (the newest
	    entries of B.CHANGELOG you have not seen).

	Otherwise nothing: no line in chat at every login. B.db.seenVersion is the
	version you were last shown. /bi notes shows the notes again, any time.

	Her words here are Joe's agreed house lines (bible/house-canon.md), not
	new copy.
----------------------------------------------------------------------------]]

local ADDON, B = ...

local Welcome = {}
B.Welcome = Welcome

local DELAY = 6        -- seconds after login: let the loading screen settle
local MOST = 4         -- lines on the notice; the rest are in /bi notes

-- "1.2.10" -> comparable numbers. Anything unparsed sorts as 0.
local function parts(v)
	local t = {}
	for n in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end
	return t
end
local function newer(a, b)
	local x, y = parts(a), parts(b)
	for i = 1, math.max(#x, #y) do
		local p, q = x[i] or 0, y[i] or 0
		if p ~= q then return p > q end
	end
	return false
end

--- The notes' lines newer than `since`, newest first, at most `most`.
function Welcome:Lines(since, most)
	local out = {}
	for _, entry in ipairs(B.CHANGELOG or {}) do
		if since and not newer(entry.version, since) then break end
		for _, line in ipairs(entry.lines or {}) do
			if #out < most then out[#out + 1] = line end
		end
	end
	return out
end

function Welcome:First()
	B.Receptionist:Show("Your ticket", "WELCOME TO THE WAITING ROOM",
		"Dr. Veoj will see you shortly.",
		"The magazines are on the rack: type /bi, or click the minimap button. Settings: /bi options.",
		true)
end

function Welcome:WhatsNew(since)
	local lines = self:Lines(since, MOST)
	if #lines == 0 then return false end
	B.Receptionist:Show("Back Issues " .. B.version, "WHAT'S NEW",
		"Dr. Veoj will see you shortly. While you wait:",
		table.concat(lines, "\n") .. "\n/bi notes for the rest.",
		true)
	return true
end

--- /bi notes: every entry, in chat.
function Welcome:Print()
	if not B.CHANGELOG or #B.CHANGELOG == 0 then
		B:Print("no release notes yet")
		return
	end
	for i, entry in ipairs(B.CHANGELOG) do
		if i > 3 then B:Print("...and earlier versions in CHANGELOG.md") break end
		B:Print(entry.version .. " (" .. (entry.date or "") .. ")")
		for _, line in ipairs(entry.lines or {}) do B:Print("  " .. line) end
	end
end

function Welcome:Check()
	local db = B.db
	if not db then return end
	local seen = db.seenVersion
	if seen == B.version then return end
	if UnitAffectingCombat and UnitAffectingCombat("player") then return end
	if B.Reader:IsOpen() or B.Rack:IsOpen() then return end
	if not seen then
		self:First()
	else
		self:WhatsNew(seen)
	end
	db.seenVersion = B.version
end

B:On("PLAYER_LOGIN", function()
	if C_Timer and C_Timer.After then
		C_Timer.After(DELAY, function() Welcome:Check() end)
	else
		Welcome:Check()
	end
end)
