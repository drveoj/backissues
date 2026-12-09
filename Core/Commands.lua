--[[--------------------------------------------------------------------------
	Back Issues :: slash commands

	    /bi               open or close the rack
	    /bi options       open or close the paperwork (the options form)
	    /bi seat          pretend a wait has started
	    /bi called        pretend you have been called
	    /bi brainda       the notice with her next line, each in turn
	    /bi notes         what's new, in chat
	    /bi toast         show the notice to drag it somewhere; /bi toast reset
	    /bi scale 0.8     how much of a page to draw (0.4 to 1.0)
	    /bi prompt        switch the "please take a seat" offer on or off
	    /bi greet         switch the line in chat at login on or off
    /bi minimap       show or hide the minimap button
	    /bi packs         what registered, and what was refused and why
----------------------------------------------------------------------------]]

local ADDON, B = ...

SLASH_BACKISSUES1 = "/backissues"
SLASH_BACKISSUES2 = "/bi"

SlashCmdList.BACKISSUES = function(msg)
	local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()

	if cmd == "" then
		B.Rack:Toggle()

	elseif cmd == "seat" then
		B.Receptionist:Pretend(true)

	elseif cmd == "toast" then
		B.Receptionist:BuildToast()
		B.Receptionist:Place(rest:lower() == "reset")
		B.Receptionist:Seat("Drag this where you want it")
	elseif cmd == "called" then
		B.Receptionist:Pretend(false)

	elseif cmd == "brainda" then
		B.Receptionist:Parade()

	elseif cmd == "notes" or cmd == "changelog" then
		B.Welcome:Print()

	elseif cmd == "scale" then
		local n = tonumber(rest)
		if not n or n < 0.4 or n > 1 then
			B:Print("scale is", B.db.readerScale, "- give a number from 0.4 to 1.0")
			return
		end
		B.db.readerScale = n
		B.Reader:Size()
		if B.Reader:IsOpen() then B.Reader:Paint() end

	elseif cmd == "options" or cmd == "config" then
		B.Options:Toggle()

	elseif cmd == "minimap" then
		B.Launcher:SetHidden(not B.db.minimap.hide)
		B:Print("the minimap button is now", B.db.minimap.hide and "hidden" or "shown")

	elseif cmd == "greet" then
		B.db.greet = not B.db.greet
		B:Print("the line at login is now", B.db.greet and "on" or "off")

	elseif cmd == "prompt" then
		B.db.prompt = not B.db.prompt
		B:Print("the offer of a seat is now", B.db.prompt and "on" or "off")

	elseif cmd == "packs" then
		local R = B.Registry
		for _, packId in ipairs(R.order) do
			B:Print(packId, "-", #R.packs[packId].items, "issue(s)")
		end
		if #R.order == 0 then B:Print("no packs registered") end
		for _, f in ipairs(R.failed) do
			B:Print("refused", f.packId, "-", f.reason)
		end

	else
		B:Print("/bi, /bi options, /bi seat, /bi called, /bi brainda, /bi notes, /bi toast [reset], /bi scale <n>, /bi prompt, /bi greet, /bi minimap, /bi packs")
	end
end
