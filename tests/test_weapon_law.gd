extends SceneTree
## Micheal law all classes: fists default (Artemis stone dagger
## and Hyperion iron chakram inherent, no fists), upgrade,
## equipped always when owned, tools out only farming then back,
## armor slot4 never highlights / never steals weapon.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var scene: PackedScene = load("res://game/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._bag.max_slots = 0
	main._started = true
	main._transition_stage = -1
	if "armory" not in main._meta.unlocks:
		main._meta.unlocks.append("armory")
	var CW := load("res://game/class_weapons.gd")
	for class_id in CW.LINES.keys():
		main._class_id = class_id
		main._player.set_class(class_id)
		main._abilities.weapons.clear()
		main._abilities.weapons.append(load("res://data/weapons/fists.tres").duplicate())
		main._equipped = main._abilities.weapons[0]
		main._player_attacker.weapon = main._equipped
		main._weapon_tiers.clear()
		main.set_meta("armor_step", 0)
		main.set_meta("armor_id", "")
		main._farming = false
		for i in 4:
			main._hotbar._slots[i] = ""
		for id in ["wood", "stone", "iron_ore", "mithril", "herb", "hide", "heartwood", "ironwood", "rope"]:
			if main._items.has(id):
				main._bag.add(main._items[id], 60)
		main._apply_starting_weapon()
		if class_id == "archer":
			check("archer default stone dagger no fists",
				str(main._best_weapon().title) == "Stone Dagger"
				and not main._abilities.weapons.any(func(w): return str(w.title) == "Fists"))
		elif class_id == "starfall":
			check("starfall default iron chakram no fists",
				str(main._best_weapon().title) == "Iron Chakram"
				and not main._abilities.weapons.any(func(w): return str(w.title) in ["Fists", "Stone Chakram"]))
		else:
			check(class_id + " default fists", str(main._best_weapon().title) == "Fists")
		for i in 14:
			main._auto_craft_tick()
		var line: Array = CW.LINES[class_id]
		var top_id: String = line[line.size() - 1]
		main._hotbar._auto_assign()
		main._hotbar._refresh()
		check(class_id + " equipped top weapon always",
			main._weapon_id(str(main._equipped.title)) == top_id,
			main._equipped.title if main._equipped else "none")
		check(class_id + " attacker top weapon",
			main._weapon_id(str(main._player_attacker.weapon.title)) == top_id,
			main._player_attacker.weapon.title)
		check(class_id + " slot1 top weapon", main._hotbar.slot_item(0) == top_id,
			main._hotbar.slot_item(0))
		check(class_id + " slot4 armor", str(main._hotbar.slot_item(3)).ends_with("_armor"),
			main._hotbar.slot_item(3))
		var style: StyleBoxFlat = main._hotbar._buttons[3].get_theme_stylebox("normal")
		check(class_id + " armor never highlights",
			style == null or style.border_color != Color(0.4, 1.0, 0.5),
			style.border_color if style else "none")
		# Tool out only farming, straight back to weapon after.
		var axe: Resource = null
		for w in main._abilities.weapons:
			if str(w.title) == "Axe":
				axe = w
		if axe != null:
			main._farming = true
			main._player_attacker.weapon = axe
			main._farming = false
			main._sync_equipped_weapon()
			check(class_id + " tool back to weapon",
				main._weapon_id(str(main._player_attacker.weapon.title)) == top_id,
				main._player_attacker.weapon.title)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
