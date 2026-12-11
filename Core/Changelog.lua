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
		version = "1.2.0",
		date    = "2026-12-11",
		lines   = {
			"New: Back Issues is ready for volumes: add-on packs that bring new issues each month, with the newest pile on top of the rack.",
		},
	},
	{
		version = "1.1.1",
		date    = "2026-12-09",
		lines   = {
			"Fixed: Brainda's portrait is the right one.",
		},
	},
	{
		version = "1.1.0",
		date    = "2026-12-09",
		lines   = {
			"New: With the Lattice addon installed, its in-flight console has a button that opens the rack, and the magazine is put away when you land, keeping your page.",
			"New: Brainda's notice, the rack and the reader stay on screen when Lattice's Zen fades the interface, and settings tells you so.",
			"Changed: The rack puts the last issue you read on top, and Carry on where I left off opens it at the page you left it on, even if you'd finished it.",
		},
	},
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
