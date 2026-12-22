extends SceneTree
## Round one hundred thirty-four (Micheal
## 2026-12-22 18:03 EST): pre-prestige nemesis
## wears the player skin, no class skin.
## Mechanics same: worst-enemy archetype kit,
## armor, crit, and climb rules unchanged; only
## the mantle outfit comes off the mirror.
const Vessel := preload("res://game/vessel.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
var failures := 0
var passes := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var made := Vessel.look_data("female_weaver")
	made["name"] = "MirrorMe"
	made["skin"]["tone"] = "3b2417"
	made["hair"]["style"] = "braid"
	made["hair"]["color"] = "c03048"
	made["outfit"]["primary"] = "123abc"
	made["outfit"]["secondary"] = "456def"
	made["outfit"]["trim"] = "fed321"
	made = Vessel.vessel_of(made)
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9),
		"phantom", 0)
	root.add_child(rival)
	await process_frame
	var armor_before: float = rival.health_node.armor
	var crit_before: float = rival.abilities.crit_chance
	rival.become_mirror(made, "phantom")
	await process_frame
	var body: Node = rival._visual.get_node_or_null(
		"Character")
	var data: Dictionary = body.get_meta("actor_data") \
		if body != null else {}
	check("mirror body one rig", body != null
		and rival._visual.get_child_count() == 1,
		rival._visual.get_child_count())
	check("mirror wears player skin and hair",
		str(data.get("skin", {}).get("tone", ""))
			== "3b2417"
		and str(data.get("hair", {}).get("style", ""))
			== "braid"
		and str(data.get("hair", {}).get("color", ""))
			== "c03048", data)
	check("mirror wears player outfit, no class skin",
		str(data.get("outfit", {}).get("primary", ""))
			== "123abc"
		and str(data.get("outfit", {}).get(
			"secondary", "")) == "456def"
		and str(data.get("outfit", {}).get("trim", ""))
			== "fed321",
		data.get("outfit", {}))
	var lilith := Creator.preset_data("lilith")
	check("mirror outfit is not archetype outfit",
		str(data.get("outfit", {}).get("top", ""))
			!= str(lilith["outfit"]["top"])
		or str(data.get("outfit", {}).get(
			"primary", ""))
			!= str(lilith["outfit"]["primary"]),
		data.get("outfit", {}))
	check("mirror preset tag is not class preset",
		body != null
		and str(body.get_meta("actor_preset", ""))
			!= "lilith",
		body.get_meta("actor_preset", "")
			if body != null else "no body")
	check("mirror mechanics archetype kept",
		rival.rival_name == "Mirror"
		and rival.class_id == "phantom"
		and str(rival.get_meta("archetype")) == "phantom"
		and bool(rival.get_meta("mirror_nemesis", false)),
		[rival.rival_name, rival.class_id])
	check("mirror armor and crit unchanged",
		is_equal_approx(rival.health_node.armor,
			armor_before)
		and is_equal_approx(
			rival.abilities.crit_chance, crit_before),
		[rival.health_node.armor, armor_before,
			rival.abilities.crit_chance, crit_before])
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)
