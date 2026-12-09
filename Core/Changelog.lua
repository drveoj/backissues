--[[--------------------------------------------------------------------------
	Back Issues :: changelog

	What changed, newest first. The source of the notes Brainda hands you
	after an update (UI/Welcome.lua), of `/bi notes`, and of CHANGELOG.md,
	which `addon-release markdown` renders from this file.

	The version is NOT kept here: `## Version` in BackIssues.toc is. Each entry
	names the version it belongs to, and the smoke test refuses a build whose
	newest entry does not match the .toc. Use `addon-release bump` (see
	release.toml), which writes both together.

	Style: each line is a sentence, present tense, about what the reader can
	now do or now sees, starting "New:", "Fixed:" or "Changed:".
----------------------------------------------------------------------------]]

local ADDON, B = ...

B.CHANGELOG = {
	{
		version = "1.0.0",
		date    = "2026-12-09",
		lines   = {
			"New: The waiting room. A rack of magazines to read while you wait. Type /bi or click the minimap button.",
			"New: Seven issues in the starter pile: Take a Hearth, Rez Me Up!, What Mount?, the Questionable Journal, Puzzle Corner, Hearsay! and Highborne.",
			"New: Brainda, the receptionist, offers you something to read when you queue for a battleground, die, wait for a group or step away. She puts it away when you're called, and keeps your page.",
			"New: The magazines know who you are: your name, class and home town turn up in the stories.",
			"New: Settings: /bi options, or right-click the minimap button.",
		},
	},
}
