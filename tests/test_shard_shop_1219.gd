extends SceneTree
## Shard shop exact Micheal ruling 2026-12-19: Iron Skin
## +25 HP +2 armor (900 kept), Survivalist kit expanded
## (1000, id herbalist), Swift Boots 800 = 10% CDR on
## abilities and relics every class incl normal dash,
## +10% attack speed, +5% move; Armory 1200, Companion
## 2000, Shrine Mastery 5000 and heals on the swap path.
## Behavior first, source only for site wiring.
const Meta := preload("res://game/meta.gd")
const Autos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# Prices exact, every ruled row.
	var prices := {"iron_skin": 900, "swift_boots": 800,
		"herbalist": 1000, "armory": 1200,
		"companion": 2000, "shrine_mastery": 5000}
	var prices_ok := true
	for id in prices:
		prices_ok = prices_ok and Meta.UNLOCKS.has(id) \
			and int(Meta.UNLOCKS[id]["cost"]) == prices[id]
	check("shard prices iron900 swift800 survivalist1000 "
		+ "armory1200 companion2000 shrine5000", prices_ok)
	check("shard descs state the ruling",
		"+25 max health and +2 armor" in Meta.UNLOCKS["iron_skin"]["desc"]
		and "10% cooldown reduction on abilities and relics"
			in Meta.UNLOCKS["swift_boots"]["desc"]
		and "+10% attack speed, +5% move speed"
			in Meta.UNLOCKS["swift_boots"]["desc"]
		and "2 herbs, a bandage, 1 meat, 2 hide, 2 iron ore and 2 ironwood"
			in Meta.UNLOCKS["herbalist"]["desc"]
		and Meta.UNLOCKS["herbalist"]["title"] == "Survivalist"
		and "including on a swap"
			in Meta.UNLOCKS["shrine_mastery"]["desc"])
	# Buy debits the ruled price once.
	var buyer = Meta.new()
	buyer.shards = 5000
	check("buy shrine debits 5000 once",
		buyer.buy_unlock("shrine_mastery")
		and buyer.shards == 0
		and not buyer.buy_unlock("shrine_mastery"))
	# Both shops show the desc, not just title and price.
	var matches_src := FileAccess.get_file_as_string(
		"res://game/matches.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("matches and main shops show desc",
		'info["desc"]' in matches_src
		and 'info["desc"]' in main_src)

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.unlocks = []
	main._class_id = "shield"
	main._level = 1
	main.set_meta("armor_id", "")
	main._recompute_stats(true)
	var hp_plain: float = main._max_health
	var armor_plain: float = main._player_health.armor
	var speed_plain: float = main._player.speed_mult
	main._meta.unlocks = ["iron_skin"]
	main._recompute_stats(true)
	check("iron skin +25 hp +2 armor",
		near(main._max_health, hp_plain + 25.0)
		and near(main._player_health.armor, armor_plain + 2.0),
		[hp_plain, main._max_health,
			armor_plain, main._player_health.armor])
	# Armor stacks AFTER the worn maxf: mithril worn 8
	# beats Atlas base 5, Iron Skin still adds its 2.
	main.set_meta("armor_id", "mithril_armor")
	main._apply_armor_stats()
	check("iron skin armor after worn maxf",
		near(main._player_health.armor, 10.0),
		main._player_health.armor)
	main.set_meta("armor_id", "")
	main._meta.unlocks = []

	# Survivalist kit exact deltas, wired at run start.
	var kit_ids := ["herb", "bandage", "meat", "hide",
		"iron_ore", "ironwood"]
	var before := {}
	for id in kit_ids:
		before[id] = main._bag.count(id)
	main._grant_survivalist_kit()
	check("survivalist kit herbs2 bandage1 meat1 hide2 "
		+ "iron2 ironwood2",
		main._bag.count("herb") - before["herb"] == 2
		and main._bag.count("bandage") - before["bandage"] == 1
		and main._bag.count("meat") - before["meat"] == 1
		and main._bag.count("hide") - before["hide"] == 2
		and main._bag.count("iron_ore") - before["iron_ore"] == 2
		and main._bag.count("ironwood") - before["ironwood"] == 2)
	check("survivalist kit granted at run start",
		'has_unlock("herbalist")' in main_src
		and "_grant_survivalist_kit()" in main_src)

	# Swift helper: durations x0.9 only when owned.
	check("swift helper inert unowned",
		near(main._swift_cd(20.0), 20.0)
		and near(main._swift_cdr_mult(), 1.0))
	main._meta.unlocks = ["swift_boots"]
	check("swift helper durations x0.9",
		near(main._swift_cd(20.0), 18.0)
		and near(main._swift_cd(3.0), 2.7)
		and near(main._swift_cdr_mult(), 0.9))
	# Class dash every class, excluded three included.
	var dash_ok := true
	for class_id in ["shield", "archer", "phantom",
			"climber", "mage", "monk"]:
		main._class_id = class_id
		main._level = 3
		main._apply_mobility()
		dash_ok = dash_ok and near(
			main._player.dash_cooldown_mult,
			float(main.CLASS_DASH_COOLDOWNS[class_id]) * 0.9)
	check("swift class dash x0.9 all classes", dash_ok)
	# Normal dash levels 1-2 included.
	main._class_id = "shield"
	main._level = 1
	main._apply_mobility()
	check("swift normal dash 3s x0.9",
		near(main._player.dash_cooldown_mult, 2.7),
		main._player.dash_cooldown_mult)
	# Ability site behavior: Artemis rope trap 20 -> 18.
	main._class_id = "archer"
	main._level = 1
	main._trap_cooldown = 0.0
	main._clear_class_zones()
	main._archer_trap()
	check("swift ability trap cooldown x0.9",
		near(main._trap_cooldown, 18.0), main._trap_cooldown)
	main._clear_class_zones()
	# Every other ability site + fader denominator wired
	# through the helper (behavior above proves helper).
	var sites := ["_swift_cd(45.0)", "_swift_cd(HYPERION_SPIN_CD)",
		"_swift_cd(10.0)", "_swift_cd(20.0)", "_swift_cd(24.0)",
		"_swift_cd(MONK_FOF_CD)", "/ _swift_cd(45.0)",
		"/ _swift_cd(HYPERION_SPIN_CD)", "/ _swift_cd(10.0)",
		"/ _swift_cd(20.0)", "/ _swift_cd(24.0)",
		"/ _swift_cd(MONK_FOF_CD)"]
	var sites_ok := true
	for site in sites:
		sites_ok = sites_ok and site in main_src
	check("swift ability sites and faders wired", sites_ok)
	# Attack speed both seams /1.1, move +5%.
	main._class_id = "shield"
	main._level = 1
	var sword: Resource = load("res://data/weapons/sword.tres")
	main._player_attacker.weapon = sword
	main._recompute_stats(true)
	check("swift swing seam one /1.1",
		near(main._swing_cooldown(sword),
			float(sword.cooldown) / 1.1),
		main._swing_cooldown(sword))
	check("swift attacker seam two /1.1",
		near(main._player_attacker.base_cooldown_mult, 1.0 / 1.1)
		and near(main._player_attacker.effective_cooldown(sword),
			float(sword.cooldown) / 1.1),
		main._player_attacker.base_cooldown_mult)
	check("swift move +5 percent",
		near(main._player.speed_mult, speed_plain * 1.05),
		[speed_plain, main._player.speed_mult])

	# Relic timers: proc_rate ticks 1/0.9, period x0.9.
	var player := Node3D.new()
	root.add_child(player)
	var parent := Node3D.new()
	root.add_child(parent)
	var hooks := {
		"effect": func(name: String) -> float:
			return 1.0 if name == "auto_nova" else 0.0,
		"behavior": func(_id: String) -> Dictionary:
			return {"extra_blades": 0, "proc_mult": 1.0,
				"radius_mult": 1.0, "heal_cap_mult": 1.0},
		"foe_candidates": func(_p: Node3D) -> Array: return [],
		"stealthed": func() -> bool: return false,
		"set_suppress_relic_vfx": func(_v: bool) -> void: pass,
		"burst": func(_a: Vector3, _c: Color, _n: int,
			_s: float) -> void: pass,
		"ring": func(_a: Vector3, _c: Color,
			_r: float) -> void: pass,
		"play": func(_n: String) -> void: pass,
		"play_at": func(_n: String, _a: Vector3) -> void: pass,
		"parent": parent,
		"make_familiar": func() -> Node3D: return Node3D.new(),
		"make_blade": func() -> Node3D: return Node3D.new(),
	}
	var state := {"orbitals": [], "pending_hits": [],
		"auto_timers": {"nova": 12.0}, "orbital_shot": 2.0,
		"orb_recoil": 0.0, "storm_timer": 3.0, "shake": 0.0,
		"companion": true, "fan_unlocked": true,
		"started": true, "run_over": false,
		"class_id": "climber", "cam_yaw": 0.0,
		"max_health": 100.0, "cdr_mult": 0.9}
	player.set_meta("fan_left", 30.0)
	Autos.tick(player, state, hooks, 0.9)
	check("swift relic proc timer period x0.9",
		near(float(state["auto_timers"]["nova"]), 11.0),
		state["auto_timers"])
	check("swift fan orbital timers x0.9 storm inert",
		near(float(player.get_meta("fan_left", 0.0)), 29.0)
		and near(float(state["orbital_shot"]), 1.0)
		and near(float(state["storm_timer"]), 3.0),
		[player.get_meta("fan_left", 0.0),
			state["orbital_shot"], state["storm_timer"]])
	# Storm crown needs its effect on; same tick rate.
	hooks["effect"] = func(name: String) -> float:
		return 1.0 if name == "storm_crown" else 0.0
	state["storm_timer"] = 3.0
	Autos.tick(player, state, hooks, 0.9)
	check("swift storm crown timer x0.9",
		near(float(state["storm_timer"]), 2.0),
		state["storm_timer"])

	# Shrine heal on the swap path, full.
	main._meta.unlocks = ["shrine_mastery"]
	main._class_id = "shield"
	main._level = 1
	main._started = false
	main._run_relics = [str(main._relics[0].id)]
	main._run_relic_affixes = {}
	main._pending_relic_affix = {}
	main._recompute_stats(true)
	main._player_health.health = 1.0
	main._health = 1.0
	main._swap_relic(str(main._relics[0].id),
		str(main._relics[1].id))
	check("shrine swap path fully heals",
		near(main._player_health.health, main._max_health)
		and str(main._relics[1].id) in main._run_relics,
		[main._player_health.health, main._max_health])
	# Control: no shrine, swap does not heal.
	main._meta.unlocks = []
	main._player_health.health = 1.0
	main._health = 1.0
	main._swap_relic(str(main._relics[1].id),
		str(main._relics[0].id))
	check("swap without shrine control no heal",
		main._player_health.health < main._max_health,
		main._player_health.health)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
