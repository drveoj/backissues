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
}
