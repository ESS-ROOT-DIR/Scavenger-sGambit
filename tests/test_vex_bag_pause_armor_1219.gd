extends SceneTree
## Micheal 2026-12-19, live playtest batch:
## Vex invisible right in front, cape/wings suspect.
## Bag only materials found this run, never recipes.
## Pause only Resume, Settings, Main Menu.
## Bag double green highlight: never highlighted,
## Skills never. Base armor Atlas 5, Hyperion 3,
## Wukong 4, Vulcan 2, others verified. Worn armor
## cloth 2, leather 4, iron 6, mithril 8.
const CW := preload("res://game/class_weapons.gd")
const TouchControls := preload("res://game/touch_controls.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _named(body: Node, part_name: String) -> Array:
	var out: Array = []
	var stack: Array = [body]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if str(n.name).begins_with(part_name) \
				and n is MeshInstance3D:
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _panel_texts(main: Node) -> Array:
	var texts: Array = []
	for child in main._panel_box.get_children():
		if child is Button:
			texts.append(child.text)
	return texts

func _init() -> void:
	# Armor tables, pure.
	check("base armor named four",
		CW.base_armor("shield") == 5.0
		and CW.base_armor("starfall") == 3.0
		and CW.base_armor("monk") == 4.0
		and CW.base_armor("bomber") == 2.0)
	check("base armor others verified",
		CW.base_armor("archer") == 2.0
		and CW.base_armor("climber") == 1.0
		and CW.base_armor("mage") == 1.0
		and CW.base_armor("healer") == 1.0
		and CW.base_armor("phantom") == 1.0)
	check("worn armor cloth2 leather4 iron6 mithril8",
		CW.ARMOR_VALUES == [0.0, 2.0, 4.0, 6.0, 8.0],
		CW.ARMOR_VALUES)
	# Highlight law, pure, with positive control.
	check("bag skills never highlight",
		not TouchControls.highlight_for("craft", 1.0, false)
		and not TouchControls.highlight_for("skill", 1.0, false)
		and not TouchControls.highlight_for("bag", 1.0, false)
		and not TouchControls.highlight_for("crafting", 1.0, false))
	check("attack ready highlight positive control",
		TouchControls.highlight_for("attack", 1.0, false)
		and not TouchControls.highlight_for("attack", 0.5, false)
		and not TouchControls.highlight_for("dash", 1.0, true))

	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 900:
		if main._transition_stage < 0 and main._rivals.size() > 0:
			break
		await process_frame
	var vex: Node = null
	var iris: Node = null
	var mara: Node = null
	for r in main._rivals:
		match str(r.rival_name):
			"Vex": vex = r
			"Iris": iris = r
			"Mara": mara = r
	check("vex in normal roster visible close",
		vex != null and vex.visible and vex.alive)
	# Wings: ribbons and scarf tail are silhouette sheets,
	# double-sided, frustum margin, draw to 72m.
	var ribbons := _named(vex, "WindRibbon")
	var scarf := _named(vex, "ScarfTail")
	var ribbons_ok: bool = ribbons.size() == 5
	for m in ribbons:
		ribbons_ok = ribbons_ok \
			and m.visibility_range_end == 72.0 \
			and m.extra_cull_margin >= 1.5 \
			and m.material_override.cull_mode \
				== BaseMaterial3D.CULL_DISABLED
	check("vex wind ribbons five silhouette sheets",
		ribbons_ok, ribbons.size())
	check("vex scarf tail silhouette double sided",
		scarf.size() == 1
		and scarf[0].visibility_range_end == 72.0
		and scarf[0].material_override.cull_mode
			== BaseMaterial3D.CULL_DISABLED)
	# Only Lilith veils: Vex stealth refused, phantom
	# positive control still vanishes and returns.
	main._set_rival_stealth(vex, true)
	check("vex stealth refused stays visible",
		vex.visible
		and not bool(vex.get_meta("stealthed", false)))
	vex.set_meta("archetype", "phantom")
	main._set_rival_stealth(vex, true)
	var veiled: bool = not vex.visible
	main._set_rival_stealth(vex, false)
	vex.set_meta("archetype", "climber")
	check("phantom veil positive control",
		veiled and vex.visible)
	# Visibility invariant: anything that hid a living
	# rival is undone on the next rival tick.
	vex.visible = false
	main._tick_rivals(0.016)
	check("alive rival visibility invariant", vex.visible)
	# Dead means dead: brain/motor/attacker off, corpse
	# cannot drive or swing while invisible.
	vex.health_node.health = 0.0
	main._on_rival_died(vex)
	check("dead vex brain and motor off",
		not vex.brain.enabled
		and not vex.is_physics_processing())
	check("dead vex attacker refuses",
		not vex.attacker.attack(Vector3.FORWARD))
	vex.respawn(vex.global_position)
	main._enable_body(vex)
	check("respawned vex visible alive",
		vex.visible and vex.alive and vex.brain.enabled)
	# Armor parity on bodies.
	check("player atlas base armor 5",
		main._player_health.armor >= 5.0,
		main._player_health.armor)
	check("rival base armor parity",
		iris.health_node.armor == 5.0
		and mara.health_node.armor == 2.0
		and vex.health_node.armor == 1.0,
		[iris.health_node.armor, mara.health_node.armor,
			vex.health_node.armor])
	# Bag: materials this run only, never recipes.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.add(main._items["wood"], 3)
	main._bag.add(main._items["bandage"], 2)
	main._bag.add(main._items["cooked_meat"], 1)
	main._meta.seed_stock = {"herb": 4}
	main._meta.bait_stock = {"worm": 3}
	main._meta.fertilizer = 2
	var lines: Array = main._bag_lines()
	check("bag lines materials this run only",
		lines == ["Pine Wood x3"], lines)
	main._panel.visible = false
	main._toggle_bag_panel()
	var bag_texts := _panel_texts(main)
	var bag_clean: bool = bag_texts.has("Pine Wood x3")
	for t in bag_texts:
		bag_clean = bag_clean and not str(t).begins_with("Use ") \
			and "Relics" not in str(t) \
			and "Seed" not in str(t) \
			and "Bait" not in str(t)
	check("bag panel no recipes relics or use rows",
		bag_clean, bag_texts)
	# Pause only Resume, Settings, Main Menu.
	main._panel.visible = false
	main._panel_id = ""
	main._show_pause_panel()
	check("pause only resume settings main menu",
		_panel_texts(main) == ["Resume", "Settings",
			"Main Menu"],
		_panel_texts(main))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
