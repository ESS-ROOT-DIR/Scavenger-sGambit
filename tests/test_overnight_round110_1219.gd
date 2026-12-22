extends SceneTree
## Round 110: Play listing claims verified against code.
## Counts read constants, stale relic law gone, no brand
## names, no Easter eggs revealed, asset sizes exact.
const RunConfig := preload("res://game/run_config.gd")
const Archetypes := preload("res://game/archetype_unlocks.gd")
var failures := 0
var passes := 0
func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
func _init() -> void:
	var listing := FileAccess.get_file_as_string(
		"res://docs/PLAY_LISTING.md")
	var short_at := listing.find("## Short description")
	var short_line := ""
	for line in listing.substr(short_at).split("\n"):
		if line.strip_edges() != "" \
				and not line.begins_with("#"):
			short_line = line.strip_edges()
			break
	check(short_line.length() <= 80 and short_line != "",
		"short description fits 80")
	var full := listing.split("## Full description")[1] \
		.split("## Category")[0].strip_edges()
	check(full.length() <= 4000, "full description fits 4000")
	check(Archetypes.ARCHETYPES.size() == 9
		and "Nine mantles" in listing,
		"nine mantles matches code")
	for id in Archetypes.ARCHETYPES:
		check(str(Archetypes.ARCHETYPES[id]["title"]) in listing,
			"mantle named " + str(id))
	check(RunConfig.ACTS.size() == 5
		and "Four acts" in listing,
		"four acts plus nemesis arena")
	check(RunConfig.ACT_SECONDS == 270.0
		and "four and a half minutes" in listing,
		"act clock 4:30 claimed true")
	check("keep one relic" not in listing
		and "keep exactly one" not in listing
		and "run relics are gone" not in listing,
		"stale keep-one relic law gone")
	check("Earn the relic, keep the relic" in listing,
		"earn keep relic law claimed")
	check("Diablo" not in listing, "no other brand named")
	check("no blood" not in listing.to_lower(),
		"blood claim honest, splatter exists")
	check("easter" not in listing.to_lower()
		and "eat anytime" not in listing.to_lower()
		and "eat-anytime" not in listing.to_lower(),
		"no Easter eggs revealed")
	check("No account. No ads. No purchases. No internet."
		in listing, "v1 services claim stands")
	var icon := Image.load_from_file(ProjectSettings
		.globalize_path("res://assets/icon_512.png"))
	check(icon != null and icon.get_width() == 512
		and icon.get_height() == 512, "icon 512 exact")
	var feat := Image.load_from_file(ProjectSettings
		.globalize_path(
			"res://docs/feature_graphic_1024x500.png"))
	check(feat != null and feat.get_width() == 1024
		and feat.get_height() == 500,
		"feature graphic 1024x500 exact")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
