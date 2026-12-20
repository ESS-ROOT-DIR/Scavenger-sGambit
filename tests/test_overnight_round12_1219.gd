extends SceneTree
## Overnight round twelve (2026-12-19): modular armor
## extraction plus failure gaps. Armor toolkit owns
## the line walk for player and rivals; fresh runs
## start unworn (root: mithril survived reset free,
## step maxed); rivals craft worn armor from their
## own bag; hostile creatures scale on endless loops
## like rivals, prey never. Positive controls paired.
const ArmorToolkit := preload(
	"res://addons/armor_toolkit/armor_toolkit.gd")
const Inventory := preload(
	"res://addons/inventory/inventory.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	# Toolkit fresh state: unworn, monk born leather.
	var fresh := ArmorToolkit.fresh_state("shield")
	check("fresh shield unworn step zero",
		fresh["armor_id"] == "" and fresh["armor_step"] == 0,
		fresh)
	var born := ArmorToolkit.fresh_state("monk")
	check("control: monk born leather line complete",
		born["armor_id"] == "leather_armor"
		and ArmorToolkit.next_armor("monk",
			int(born["armor_step"])) == "", born)
	# try_craft spends exact, refuses spending nothing.
	var bag: Node = Inventory.new()
	root.add_child(bag)
	# Inventory duck type: counts dict is the bag truth
	# the toolkit reads through count/remove.
	bag.counts["iron_ore"] = 2
	bag.counts["hide"] = 1
	var refused := ArmorToolkit.try_craft(bag, "shield", 0)
	check("unaffordable iron armor refuses, spends nothing",
		not bool(refused["crafted"])
		and bag.count("iron_ore") == 2
		and bag.count("hide") == 1, refused)
	bag.counts["iron_ore"] = 3
	var crafted := ArmorToolkit.try_craft(bag, "shield", 0)
	check("control: affordable crafts iron, spends exact",
		bool(crafted["crafted"])
		and crafted["armor_id"] == "iron_armor"
		and crafted["armor_step"] == 1
		and bag.count("iron_ore") == 0
		and bag.count("hide") == 0, crafted)
	# Effective: worn replaces only when higher, passive
	# rides both sides.
	check("worn iron beats Atlas base, passive rides",
		is_equal_approx(ArmorToolkit.effective_armor(
			"shield", 1.0, "iron_armor"), 7.0))
	check("control: leather under Atlas base never lowers",
		is_equal_approx(ArmorToolkit.effective_armor(
			"shield", 0.0, "leather_armor"), 5.0))
	check("cloth beats Merlin base",
		is_equal_approx(ArmorToolkit.effective_armor(
			"mage", 0.0, "cloth_armor"), 2.0))

	# Live main: reset clears last run's armor.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_meta("armor_id", "mithril_armor")
	main.set_meta("armor_step", 2)
	main._weapon_tiers["sword"] = 3
	if main._hotbar:
		main._hotbar.set_slot(3, "mithril_armor")
	main._reset_run(false)
	check("reset clears mithril, step, slot, weapon tiers",
		str(main.get_meta("armor_id", "?")) == ""
		and int(main.get_meta("armor_step", -1)) == 0
		and main._weapon_tiers.is_empty()
		and (main._hotbar == null
			or main._hotbar.slot_item(3) == ""),
		[main.get_meta("armor_id", "?"),
			main.get_meta("armor_step", -1)])
	main._class_id = "monk"
	main._fresh_player_armor()
	check("control: monk fresh is born leather in slot",
		str(main.get_meta("armor_id", "")) == "leather_armor"
		and (main._hotbar == null
			or main._hotbar.slot_item(3) == "leather_armor"))
	main._class_id = "shield"
	main._fresh_player_armor()

	# Rival worn armor: Atlas rival crafts iron from
	# its own bag on the armor tick.
	var shield_idx := -1
	for i in main._rivals.size():
		if main._rival_archetype(i) == "shield":
			shield_idx = i
	check("shield rival staged", shield_idx >= 0,
		main._rivals.size())
	if shield_idx >= 0:
		var rival: Node3D = main._rivals[shield_idx]
		main._fresh_rival_armor(rival, "shield")
		rival.health_node.health = rival.health_node.max_health
		rival.bag.add(main._items["iron_ore"], 3)
		rival.bag.add(main._items["hide"], 1)
		main._rival_armor_clock = 0.0
		main._tick_rival_armor(1.0)
		check("rival crafts iron armor, worn value live",
			str(rival.get_meta("armor_id", "")) == "iron_armor"
			and is_equal_approx(rival.health_node.armor, 6.0)
			and rival.bag.count("iron_ore") == 0,
			[rival.get_meta("armor_id", "?"),
				rival.health_node.armor])
		check("rival blast follows worn tier exact",
			is_equal_approx(rival.health_node.blast_frac,
				0.30 * 0.75 * 0.80),
			rival.health_node.blast_frac)
		# Dead rival crafts nothing, control alive did.
		rival.bag.add(main._items["mithril"], 4)
		rival.bag.add(main._items["iron_ore"], 2)
		rival.bag.add(main._items["hide"], 2)
		rival.health_node.health = 0.0
		main._rival_armor_clock = 0.0
		main._tick_rival_armor(1.0)
		check("dead rival crafts no mithril",
			str(rival.get_meta("armor_id", "")) == "iron_armor"
			and rival.bag.count("mithril") == 4)
		rival.health_node.health = rival.health_node.max_health
		main._rival_armor_clock = 0.0
		main._tick_rival_armor(1.0)
		check("control: living rival crafts mithril next",
			str(rival.get_meta("armor_id", ""))
				== "mithril_armor"
			and is_equal_approx(rival.health_node.armor, 8.0),
			rival.get_meta("armor_id", "?"))

	# Creature endless scaling: hostile loops harder,
	# prey untouched, same seed both spawns.
	main._endless = false
	main._endless_loop = 0
	main._spawn_creatures(424242)
	var base_hp := {}
	for creature in main._creatures:
		base_hp[creature.kind] = creature.health_node.max_health
	main._endless = true
	main._endless_loop = 2
	main._spawn_creatures(424242)
	var hostile_scaled := false
	var prey_flat := true
	var prey_seen := false
	for creature in main._creatures:
		if not base_hp.has(creature.kind):
			continue
		var ratio: float = creature.health_node.max_health \
			/ float(base_hp[creature.kind])
		if creature.kind in ["bat", "rat", "beast",
				"boar", "wolf"]:
			if is_equal_approx(ratio, 1.30):
				hostile_scaled = true
		elif creature.kind in ["rabbit", "fawn", "stag"]:
			prey_seen = true
			if not is_equal_approx(ratio, 1.0):
				prey_flat = false
	check("hostile creatures endless loop2 hp x1.30",
		hostile_scaled, base_hp)
	check("control: prey endless hp flat",
		prey_flat and prey_seen, [prey_flat, prey_seen])
	main._endless = false
	main._endless_loop = 0
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
