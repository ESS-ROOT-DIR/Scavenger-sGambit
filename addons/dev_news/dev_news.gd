extends RefCounted
## Dev News (Micheal 2026-12-22): short game
## description and the home for update notes on
## the title screen. Add new updates at the top
## of the Updates list. Keep discovery-layer
## secrets out; this is player-facing copy.
## Install: one preload line.

static func text(version: String) -> String:
	return "Dev News\n\n" \
		+ "Race rivals, farm the wilds, keep your " \
		+ "relics. Scavenger's Gambit is a symmetric " \
		+ "eco-race roguelite: everyone drops into " \
		+ "the same living map unarmed, gathers and " \
		+ "crafts under the same clock, and races " \
		+ "for the relic at the center.\n\n" \
		+ "Between matches, tend your homestead, " \
		+ "cook, fish, and prepare for the next run. " \
		+ "Nine mantles, four acts, and rivals who " \
		+ "remember what you did.\n\n" \
		+ "Updates\n\n" \
		+ "Build " + version + "\n" \
		+ "First Dev News post. Updates will land here."
