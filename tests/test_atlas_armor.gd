extends SceneTree
## Atlas armor pass: iron->mithril auto-craft, slot4 worn,
## mesh on model, reduction/blast applied, no lower remake.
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
	main._class_id = "shield"
	main._player.set_class("shield")
	main._started = true
	main._transition_stage = -1
	# Supply Cache herbs must NOT make cloth for Atlas.
	for id in ["wood", "stone", "herb"]:
		main._bag.add(main._items[id], 30)
	for i in 8:
		main._auto_craft_tick()
	check("atlas no cloth armor", str(main.get_meta("armor_id", "")) == "",
		main.get_meta("armor_id", ""))
	check("atlas slot4 empty before iron", main._hotbar.slot_item(3) == "",
		main._hotbar.slot_item(3))
	# Iron armor: 3 iron ore + 1 hide.
	main._bag.add(main._items["iron_ore"], 30)
	main._bag.add(main._items["hide"], 10)
	for i in 8:
		main._auto_craft_tick()
		if str(main.get_meta("armor_id", "")) == "iron_armor":
			break
	check("iron armor crafted", str(main.get_meta("armor_id", "")) == "iron_armor",
		main.get_meta("armor_id", ""))
	main._hotbar._refresh()
	check("slot4 iron armor worn", main._hotbar.slot_item(3) == "iron_armor",
		main._hotbar.slot_item(3))
	var btn: Button = main._hotbar._buttons[3]
	check("slot4 iron icon", btn.icon != null and "armor_iron" in btn.icon.resource_path,
		btn.icon.resource_path if btn.icon else "none")
	check("no armor skin visual on model",
		main._player.get_node_or_null("ArmorMesh") == null)
	# Reduction: iron flat 6 (2026-12-19) plus any
	# tier-3 armor affix armor (round 55), recompute
	# keeps both.
	main._recompute_stats(false)
	check("iron armor value survives recompute",
		main._player_health.armor
			== 6.0 + main._armor_affix_total("armor"),
		main._player_health.armor)
	var hp0: float = main._player_health.health
	main._player_health.shield = 0.0
	main._player_health.shield_max = 0.0
	var dealt: float = main._player_health.take_hit(
		{"damage": 20.0, "kind": "blunt", "mode": "melee"})
	check("iron reduction applied", dealt <= 16.0 and dealt >= 1.0, dealt)
	# Blast: Atlas 70% + iron blast 25% + reduction 20% = 18% taken.
	main._player_health.health = hp0
	var blast_dealt: float = main._player_health.take_hit(
		{"damage": 100.0, "kind": "blunt", "mode": "melee", "blast": true})
	check("iron blast resist applied", blast_dealt < 25.0 and blast_dealt >= 1.0,
		blast_dealt)
	# Mithril is top armor: Armory-gated (2026-12-19).
	# Consumes iron armor, 4 mithril 2 iron ore 2 hide.
	if not main._meta.has_unlock("armory"):
		main._meta.unlocks.append("armory")
	var mithril_before := 4
	main._bag.add(main._items["mithril"], mithril_before)
	var iron_ore_before: int = main._bag.count("iron_ore")
	var hide_before: int = main._bag.count("hide")
	for i in 8:
		main._auto_craft_tick()
		if str(main.get_meta("armor_id", "")) == "mithril_armor":
			break
	check("mithril armor crafted", str(main.get_meta("armor_id", "")) == "mithril_armor",
		main.get_meta("armor_id", ""))
	check("mithril cost exact", main._bag.count("mithril") == 0
		and main._bag.count("iron_ore") == iron_ore_before - 2
		and main._bag.count("hide") == hide_before - 2,
		[main._bag.count("mithril"), main._bag.count("iron_ore"), main._bag.count("hide")])
	main._hotbar._refresh()
	check("slot4 updates mithril", main._hotbar.slot_item(3) == "mithril_armor",
		main._hotbar.slot_item(3))
	btn = main._hotbar._buttons[3]
	check("slot4 mithril icon", btn.icon != null and "armor_mithril" in btn.icon.resource_path,
		btn.icon.resource_path if btn.icon else "none")
	check("no mithril skin visual on model",
		main._player.get_node_or_null("ArmorMesh") == null)
	main._recompute_stats(false)
	check("mithril armor value survives recompute",
		main._player_health.armor
			== 8.0 + main._armor_affix_total("armor"),
		main._player_health.armor)
	main._player_health.health = hp0
	main._player_health.shield = 0.0
	main._player_health.shield_max = 0.0
	blast_dealt = main._player_health.take_hit(
		{"damage": 100.0, "kind": "blunt", "mode": "melee", "blast": true})
	# Mithril tank takes 9.75% blast.
	check("mithril blast 9.75pct", blast_dealt < 12.0 and blast_dealt >= 1.0,
		blast_dealt)
	# No duplicate / lower tier remake with materials in bag.
	main._bag.add(main._items["mithril"], 8)
	main._bag.add(main._items["iron_ore"], 10)
	main._bag.add(main._items["hide"], 10)
	for i in 6:
		main._auto_craft_tick()
	check("no lower armor remake", str(main.get_meta("armor_id", "")) == "mithril_armor"
		and main._hotbar.slot_item(3) == "mithril_armor",
		[main.get_meta("armor_id", ""), main._hotbar.slot_item(3)])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
