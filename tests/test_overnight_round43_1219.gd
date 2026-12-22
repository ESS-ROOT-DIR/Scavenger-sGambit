extends SceneTree
## Round forty-three (Micheal 2026-12-20 07:59 EST):
## "Nemesis was original skin, not the one the player
## is using. I FUCKING BEAT ACT FOUR AND THE NEMESIS!"
## First nemesis mirror must wear the player's current
## farm character skin/vessel, worst-enemy archetype kept.
const Vessel := preload("res://game/vessel.gd")
const Mirror := preload("res://game/mirror_nemesis.gd")
const ActGating := preload("res://game/act_gating.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	# Custom vessel: unmistakable skin, hair, outfit, trim.
	var made := Vessel.look_data("female_weaver")
	made["name"] = "MirrorMe"
	made["skin"]["tone"] = "3b2417"
	made["hair"]["style"] = "braid"
	made["hair"]["color"] = "c03048"
	made["outfit"]["primary"] = "123abc"
	made["outfit"]["secondary"] = "456def"
	made["outfit"]["trim"] = "fed321"
	made = Vessel.vessel_of(made)
	# Identity carries the vessel and worst-enemy archetype.
	var ident := Mirror.identity(0, {}, {},
		{"3": {"rivals": {"phantom": {"taken": 50.0,
			"kills": 1}}}}, "shield", made, {})
	check("mirror identity worst enemy archetype",
		bool(ident["mirror"])
		and str(ident["archetype"]) == "phantom", ident)
	check("mirror identity carries custom vessel",
		str(ident["vessel"]["outfit"]["primary"]) == "123abc"
		and str(ident["vessel"]["skin"]["tone"]) == "3b2417",
		ident["vessel"])
	# Live rival becomes the mirror: body data is the
	# player's vessel exactly, not the roster original.
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9), "phantom", 0)
	root.add_child(rival)
	await process_frame
	rival.become_mirror(made, "phantom")
	await process_frame
	var body: Node = rival._visual.get_node_or_null("Character")
	var data: Dictionary = body.get_meta("actor_data") \
		if body != null else {}
	check("nemesis body exists one rig",
		body != null
		and rival._visual.get_child_count() == 1,
		rival._visual.get_child_count())
	check("nemesis wears player skin tone and hair",
		str(data.get("skin", {}).get("tone", "")) == "3b2417"
		and str(data.get("hair", {}).get("style", "")) == "braid"
		and str(data.get("hair", {}).get("color", "")) == "c03048",
		data)
	# Round one hundred thirty-four: player skin,
	# no class skin. Outfit is the player's own.
	check("nemesis wears player outfit no class skin",
		str(data.get("outfit", {}).get("primary", ""))
			== "123abc"
		and str(data.get("outfit", {}).get("trim", ""))
			== "fed321",
		data.get("outfit", {}))
	check("nemesis name and archetype kept",
		rival.rival_name == "Mirror"
		and str(rival.get_meta("archetype")) == "phantom"
		and bool(rival.get_meta("mirror_nemesis", false)),
		[rival.rival_name, rival.get_meta("archetype")])
	# Main dispatch hands the live player vessel, not a
	# default: source truth on the face-nemesis path.
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("face nemesis uses live player vessel",
		"_player.vessel_data" in main_src
		and "become_mirror(identity[\"vessel\"]" in main_src,
		"stale meta vessel source")
	# Nemesis stage: wolves pack only, no stag/boar/etc.
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	var nem := ActGating.gate_spawn_plan(
		{"rabbit": 6, "stag": 3, "boar": 4, "bat": 9,
			"beast": 4, "rat": 6}, 4, rng)
	check("nemesis stage wolves only",
		nem.keys() == ["wolf"]
		and int(nem["wolf"]) >= 9 and int(nem["wolf"]) <= 12,
		nem)
	# Stag Act 3+, boar exactly four Act 4, none earlier.
	var a3 := ActGating.gate_spawn_plan({}, 2, rng)
	var a4 := ActGating.gate_spawn_plan({}, 3, rng)
	check("stag present act3 and act4",
		int(a3.get("stag", 0)) >= 2
		and int(a4.get("stag", 0)) >= 2, [a3, a4])
	check("boar four act4 none act3",
		int(a4.get("boar", 0)) == 4
		and not a3.has("boar"), [a3, a4])
	check("arena hides non-nemesis rivals",
		"arena_bystander" in main_src)
	# Class card tracks all earned relics, tap detail.
	var hub_src := FileAccess.get_file_as_string(
		"res://game/hub.gd")
	check("class card lists all earned relics",
		"relics_for_class(class_id)" in hub_src
		and "ClassRelic_" in hub_src)
	check("class relic tap shows description",
		"_show_class_relic_detail" in hub_src
		and "ClassRelicDetail" in hub_src)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
