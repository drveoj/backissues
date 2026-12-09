-- A permissive mock of the WoW API: enough to load Back Issues and drive it.
local function widget(kind)
	local w = { __kind = kind, __shown = true, __w = 100, __h = 100, __text = "", __scripts = {} }
	local special = {
		GetWidth = function(s) return s.__w end, GetHeight = function(s) return s.__h end,
		SetWidth = function(s, v) s.__w = v end, SetHeight = function(s, v) s.__h = v end,
		SetSize = function(s, a, b) s.__w, s.__h = a, b end,
		GetEffectiveScale = function() return 1 end, GetScale = function() return 1 end,
		IsShown = function(s) return s.__shown end, Show = function(s) s.__shown = true end,
		Hide = function(s) s.__shown = false end, SetShown = function(s, v) s.__shown = v and true or false end,
		SetText = function(s, t) assert(s.__font or s.__kind ~= "FontString", "SetText on a fontless string"); s.__text = t end,
		GetText = function(s) return s.__text end,
		SetFont = function(s, path, size) assert(type(size) == "number" and size > 0, "bad font size"); s.__font = path; s.__size = size end,
		GetFont = function(s) return s.__font, s.__size end,
		GetStringWidth = function(s) return #s.__text * (s.__size or 12) * 0.5 end,
		GetStringHeight = function(s) return (s.__size or 12) * 1.2 end,
		SetScript = function(s, n, f) s.__scripts[n] = f end, GetScript = function(s, n) return s.__scripts[n] end,
		CreateFontString = function() return widget("FontString") end,
		CreateTexture = function() return widget("Texture") end,
		GetHorizontalScroll = function() return 0 end, GetVerticalScroll = function() return 0 end,
		RegisterEvent = function(s, e) if e == "LFG_UPDATE" or e == "PVPQUEUE_ANYWHERE_SHOW" then error("unknown event " .. e) end s.__events = s.__events or {}; s.__events[e] = true end,
		SetRotation = function(s, r) s.__rot = r end,
		GetFrameLevel = function(s) return s.__level or 1 end, SetFrameLevel = function(s, v) s.__level = v end,
		UnregisterAllEvents = function(s) s.__events = nil end,
		SetPoint = function(s, ...) s.__point = { ... } end,
		GetPoint = function(s) if s.__point then return unpack(s.__point) end end,
		ClearAllPoints = function(s) s.__point = nil end,
		GetNumPoints = function(s) return s.__point and 1 or 0 end,
		SetIgnoreParentAlpha = function(s, v) s.__ignoreAlpha = v and true or false end,
		IsIgnoringParentAlpha = function(s) return s.__ignoreAlpha or false end,
	}
	return setmetatable(w, { __index = function(_, k) if type(k) == "string" and k:sub(1, 2) == "__" then return nil end return special[k] or function() end end })
end
FRAMES = {}
function CreateFrame(kind, name) local f = widget(kind); FRAMES[#FRAMES + 1] = f; if name then _G[name] = f end; return f end
UIParent = widget("Frame"); UIParent.__w, UIParent.__h = 1365, 768
Minimap = widget("Frame"); Minimap.__w, Minimap.__h = 140, 140
GameTooltip = widget("GameTooltip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("CHAT " .. m) end }
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
UISpecialFrames = {}; SlashCmdList = {}
tinsert = table.insert
function strjoin(sep, ...) return table.concat({ ... }, sep) end
function tostringall(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end return unpack(t) end
unpack = unpack or table.unpack
function geterrorhandler() return function(e) ERRORS = (ERRORS or 0) + 1; print("LUA ERROR " .. tostring(e)) end end
function GetBuildInfo() return "1.15.9", "60000", "Dec 1 2026", 11509 end
function UnitName() return "Morwenna" end function UnitLevel() return 37 end
function UnitClass() return "Warlock", "WARLOCK" end function UnitRace() return "Orc", "Orc" end
GUILD = "Cold Tea Society"
function GetGuildInfo() return GUILD end function GetRealmName() return "Firemaw" end
function UnitFactionGroup() return "Horde", "Horde" end
function UnitAffectingCombat() return false end function UnitIsDeadOrGhost() return DEAD or false end
function UnitIsAFK() return false end function UnitOnTaxi() return false end
function IsInGroup() return false end function IsInInstance() return false end
function GetCursorPosition() return 0, 0 end function GetRealZoneText() return "Booty Bay" end
BG = {}
function GetMaxBattlefieldID() return 3 end function GetBattlefieldStatus(i) return BG[i] or "none", "Alterac Valley" end
C_Timer = { After = function(_, f) TIMERS = TIMERS or {}; TIMERS[#TIMERS + 1] = f end }
C_AddOns = { GetAddOnMetadata = function() return "0.1.0" end }
date = os.date
function FIRE(event, ...) for _, f in ipairs(FRAMES) do if f.__events and f.__events[event] and f.__scripts.OnEvent then f.__scripts.OnEvent(f, event, ...) end end end
