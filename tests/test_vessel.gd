extends SceneTree
## Micheal 2026-12-18: farm character plot hole. You are the
## Scavenger you made; gods lend mantles, they never show up.
## Cards only Nyx, no class names. No rival or class
## nametags in matches, HP bars only.
## Run: godot --headless -s tests/test_vessel.gd

const Vessel := preload("res://game/vessel.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func label_texts(node: Node) -> Array:
	var out: Array = []
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label3D:
			out.append((n as Label3D).text)
		stack.append_array(n.get_children())
	return out

func _init() -> void:
	# player.gd reads Input "jump" in _physics_process;
	# the action is registered by InputCompliance.apply_all
	# in farm/main, which this pin never boots. Register it
	# here so a falling body does not error per physics tick.
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
	# A made person: distinctive identity, own farm clothes.
	var made := Vessel.default_vessel()
	made["name"] = "Test Scavenger"
	made["skin"]["tone"] = "3b2417"
	made["hair"]["style"] = "mohawk" \
		if "mohawk" in Creator.HAIR_STYLES else made["hair"]["style"]
	made["hair"]["color"] = "c94f7c"
	made["body"]["height"] = 0.9
	var farm := Vessel.farm_data(made)
	check("farm body is the person as made",
		farm["skin"]["tone"] == "3b2417"
		and farm["hair"]["color"] == "c94f7c"
		and farm["accessory"]["signature"] == "none", farm)
	# Mantle: identity stays, outfit and signature are the god's.
	var lilith := Creator.preset_data("lilith")
	var worn := Vessel.mantle_data(made, "phantom")
	check("mantle keeps your face under lilith",
		worn["skin"]["tone"] == "3b2417"
		and worn["hair"]["color"] == "c94f7c"
		and is_equal_approx(float(worn["body"]["height"]), 0.9)
		and worn["name"] == "Test Scavenger", worn)
	check("mantle outfit and signature are the god's",
		worn["outfit"] == lilith["outfit"]
		and worn["accessory"]["signature"]
			== lilith["accessory"]["signature"]
		and worn["accessory"]["signature"] != "none", worn)
	check("unknown archetype wears no mantle",
		Vessel.mantle_data(made, "grunt")["accessory"]["signature"]
			== "none")
	check("empty save is the default scavenger",
		Vessel.display_name({}) == "Scavenger"
		and Vessel.farm_data({})["accessory"]["signature"] == "none")
	# Rivals are people: one face per name, mantle on top.
	var nyx_a := Vessel.rival_vessel("Nyx")
	var nyx_b := Vessel.rival_vessel("Nyx")
	var iris := Vessel.rival_vessel("Iris")
	check("nyx has one deterministic face",
		nyx_a == nyx_b and nyx_a["name"] == "Nyx"
		and nyx_a["accessory"]["signature"] == "none")
	check("different rivals are different people", nyx_a != iris)
	var nyx_worn := Vessel.mantle_data(nyx_a, "phantom")
	check("nyx wears lilith, stays nyx",
		nyx_worn["name"] == "Nyx"
		and nyx_worn["skin"] == nyx_a["skin"]
		and nyx_worn["hair"] == nyx_a["hair"]
		and nyx_worn["accessory"]["signature"]
			== lilith["accessory"]["signature"])
	# Persistence: vessel rides the save, wipe clears the person.
	var meta = Meta.new()
	meta.vessel_data = made
	var dict: Dictionary = meta.to_dict()
	check("vessel persists in save dict",
		str(dict.get("vessel_data", {}).get("name", ""))
			== "Test Scavenger")
	meta.wipe(0, false)
	check("new game wipe clears the person",
		meta.vessel_data.is_empty())
	# Live player: farm body as made, match body mantle over it.
	var player: Node = load("res://game/player.gd").new()
	root.add_child(player)
	player.set_physics_process(false)
	await process_frame
	player.set_vessel(made)
	await process_frame
	var farm_body: Node = player._visual.get_node_or_null("Character")
	check("live farm body wears the vessel",
		farm_body != null
		and str(farm_body.get_meta("actor_preset")) == "vessel"
		and str(farm_body.get_meta("actor_data")["skin"]["tone"])
			== "3b2417", farm_body)
	player.set_class("phantom")
	await process_frame
	var match_body: Node = player._visual.get_node_or_null("Character")
	check("live match body is mantle over same face",
		match_body != null
		and str(match_body.get_meta("actor_preset")) == "lilith"
		and str(match_body.get_meta("actor_data")["skin"]["tone"])
			== "3b2417"
		and str(match_body.get_meta("actor_data")["name"])
			== "Test Scavenger", match_body)
	player.queue_free()
	# Live rival: person under mantle, HP bar only, no tag text.
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9), "phantom", 0)
	root.add_child(rival)
	rival.set_physics_process(false)
	await process_frame
	var rival_body: Node = rival._visual.get_node_or_null("Character")
	check("live nyx body is her face in the mantle",
		rival_body != null
		and str(rival_body.get_meta("actor_data")["name"]) == "Nyx"
		and str(rival_body.get_meta("actor_data")["skin"]["tone"])
			== str(nyx_a["skin"]["tone"]), rival_body)
	check("rival carries hp bar, level badge, no nametag text",
		rival._hp_bg != null and rival._hp_fg != null
		and rival._level_badge != null
		and label_texts(rival) == ["1"], label_texts(rival))
	rival.queue_free()
	# Source truth: card and scoreboard name the person only,
	# match toast names nobody.
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("card header is only the person",
		'name_label.text = str(card["name"])' in main_src
		and 'card["name"], card["title"]' not in main_src)
	# Scoreboard render lives in its toolkit addon now; the
	# person-only row law is pinned where the row is built.
	var board_src := FileAccess.get_file_as_string(
		"res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
	check("scoreboard row is only the person",
		'name_btn.text = "    %s  ›" % display_name' in board_src
		and "%s · %s  ›" not in board_src
		and "%s · %s  ›" not in main_src)
	check("no armor skin visual anywhere in main",
		"ArmorMesh" not in main_src
		and "_refresh_armor_mesh" not in main_src)
	# Round fifteen: toast states the paid amount.
	check("match toast names no rival",
		'"Rival down. +%d shards."' in main_src
		and '"%s down. +%d shards' not in main_src)
	# Hub creator opens, saves the person, back closes it.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._open_vessel_creator()
	await process_frame
	check("hub creator studio opens with lore",
		hub._vessel_creator != null
		and hub.find_child("VesselLore", true, false) != null
		and hub.find_child("VesselBack", true, false) != null)
	hub._save_vessel(made)
	check("creator save lands the person in meta",
		str(hub._meta.vessel_data.get("name", ""))
			== "Test Scavenger"
		and hub._profile_name.text == "Test Scavenger")
	hub._close_vessel_creator()
	await process_frame
	check("creator closes clean", hub._vessel_creator == null)
	print("failures: ", failures)
	quit(1 if failures else 0)
