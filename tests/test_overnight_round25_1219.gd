extends SceneTree
## Overnight round twenty-five: pause/economy/hub gaps.
## Summoned bats inherited PROCESS_MODE_ALWAYS and kept
## fighting behind the pause panel; the weekly legendary
## burned unpaid when betrayals lowered the friendship cap
## below the grant gate; the pond RNG reseeded identically
## every farm entry (repeatable koi loop); gem drops died
## unpaid at act cleanup while XP orbs credited; plot
## timestamps were not future-clamped; bait buys truncated
## at the 999 cap after charging full price; closing Your
## Scavenger resurrected every hidden hub panel and hub
## panels stacked behind each other; keyboard panel keys
## were open-only; held touch leaked through panel close;
## rival Atlas never retaliated; rival dodge level-delta
## dropped affix elusive; farm ignored quality/sensitivity
## settings. Positive controls paired throughout.
const Meta := preload("res://game/meta.gd")
const PondAdapter := preload(
	"res://game/fishing_pond_adapter.gd")
const SaveClean := preload(
	"res://addons/save_clean/save_clean.gd")
const Bait := preload("res://game/fishing_bait.gd")
const Selection := preload(
	"res://game/fishing_selection.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame

	# --- Weekly legendary: betrayals cap below grant gate.
	var m: RefCounted = Meta.new()
	m.season_week = "2026-W51"
	m.weekly_friend = {"week": "2026-W51", "name": "Iris",
		"legendary_claimed": false}
	m.rival_state = {"Iris": {"disposition": "friendly",
		"friendship": 600, "betrayals": 2}}
	var mail_before: int = m.mail.size()
	var due: String = m._claim_legendary_if_due(100)
	check("legendary unpaid does not burn",
		not bool(m.weekly_friend["legendary_claimed"])
		and m.mail.size() == mail_before,
		[due, m.weekly_friend, m.mail.size()])
	# Control: no betrayals, maxed, grants and claims once.
	m.rival_state["Iris"] = {"disposition": "friendly",
		"friendship": 1000, "betrayals": 0}
	due = m._claim_legendary_if_due(100)
	check("control legendary grants at max",
		due != "" and bool(m.weekly_friend["legendary_claimed"]),
		due)
	check("control legendary once only",
		m._claim_legendary_if_due(100) == "")

	# --- Pond RNG mixes cast count.
	var p1: RefCounted = PondAdapter.new(4242,
		{"fish_casts": 5})
	var p2: RefCounted = PondAdapter.new(4242,
		{"fish_casts": 6})
	var p3: RefCounted = PondAdapter.new(4242,
		{"fish_casts": 5})
	check("pond rng advances with casts",
		p1._rng.randf() != p2._rng.randf())
	check("control pond rng same state same draw",
		absf(p3._rng.randf()
			- PondAdapter.new(4242,
				{"fish_casts": 5})._rng.randf()) < 0.000001)

	# --- Plot timestamps future-clamp.
	var now := int(Time.get_unix_time_from_system())
	var plots: Array = SaveClean.plots([{
		"state": "watered", "planted_at": now + 86400,
		"half_at": now + 86400,
		"growth_anchor": now + 86400,
		"rain_credited_unix": now + 86400}], 16)
	check("plot timestamps clamp to now",
		int(plots[0]["half_at"]) <= now
		and int(plots[0]["growth_anchor"]) <= now
		and int(plots[0]["planted_at"]) <= now,
		plots[0])
	var past: Array = SaveClean.plots([{
		"state": "watered", "half_at": now - 3600}], 16)
	check("control past plot time stands",
		int(past[0]["half_at"]) == now - 3600)

	# --- Bait cap: buy refuses, wallet untouched.
	var pond: RefCounted = PondAdapter.new(7,
		{"bait_stock": {"worm": 997}})
	var sel: RefCounted = Selection.new(pond, {})
	var bought: Dictionary = sel.buy_bait("worm", 5,
		{"gold": 500, "embers": 0, "shards": 0})
	check("bait buy at cap refuses unpaid",
		not bool(bought.get("ok", false))
		and int(bought["wallet_after"]["gold"]) == 500
		and pond.bait_count("worm") == 997,
		bought)
	var pond2: RefCounted = PondAdapter.new(7,
		{"bait_stock": {"worm": 10}})
	var sel2: RefCounted = Selection.new(pond2, {})
	var bought2: Dictionary = sel2.buy_bait("worm", 5,
		{"gold": 500, "embers": 0, "shards": 0})
	check("control bait buy under cap pays",
		bool(bought2.get("ok", false))
		and pond2.bait_count("worm") == 15
		and int(bought2["wallet_after"]["gold"]) < 500,
		bought2)

	# --- Hub panels: mutual exclusion + creator snapshot.
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._toggle_quests()
	check("control quests opens",
		hub._quests_panel != null and hub._quests_panel.visible)
	hub._toggle_classes()
	check("classes opening closes quests",
		hub._classes_panel.visible
		and not hub._quests_panel.visible)
	hub._toggle_quests()
	check("quests opening closes classes",
		hub._quests_panel.visible
		and not hub._classes_panel.visible)
	hub._toggle_quests()
	hub._open_vessel_creator()
	await process_frame
	hub._close_vessel_creator()
	await process_frame
	check("creator close keeps hidden panels hidden",
		not hub._quests_panel.visible
		and not hub._classes_panel.visible)
	hub.queue_free()
	await process_frame

	# --- Main scene: summon pause, gems, toggles, touch,
	# rival Atlas retaliation, dodge delta.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 10:
		await physics_frame

	main._spawn_summon(main._player.global_position
		+ Vector3(2, 0, 0), "player", main._player)
	var summon: Node = null
	for c in main._creatures:
		if bool(c.get_meta("summoned", false)):
			summon = c
	check("summon spawned", summon != null)
	if summon != null:
		check("summon pausable like roost bats",
			summon.process_mode == Node.PROCESS_MODE_PAUSABLE,
			summon.process_mode)

	var gems_before: int = main._meta.gems
	main._spawn_gem_drop(main._player.global_position
		+ Vector3(20, 0, 0))
	main._spawn_gem_drop(main._player.global_position
		+ Vector3(22, 0, 0))
	main._cleanup_between_acts()
	check("gem drops credit at act cleanup",
		main._meta.gems == gems_before + 2,
		[gems_before, main._meta.gems])

	# Keyboard panel toggle closes what it opened.
	main._toggle_craft_panel()
	var craft_open: bool = main._panel != null \
		and main._panel.visible
	Input.action_press("craft")
	await process_frame
	await process_frame
	Input.action_release("craft")
	check("control craft key opens panel", craft_open)
	check("craft key again closes panel",
		not (main._panel != null and main._panel.visible),
		main._panel_id)

	# Held touch does not leak through resume.
	main._show_pause_panel()
	main._touch.attack_held = true
	main._resume_from_pause()
	check("resume releases held attack",
		not main._touch.attack_held)

	# Rival Atlas retaliation: back hit counters, front
	# does not, ICD gates the second back hit.
	var atlas: Node = null
	for r in main._rivals:
		if str(r.get_meta("archetype", "")) == "shield":
			atlas = r
	check("rival atlas present", atlas != null)
	if atlas != null:
		atlas.set_meta("level", 1)
		atlas.global_position = Vector3(0, 1, 0)
		atlas.facing = Vector3(0, 0, -1)
		if atlas.brain:
			atlas.brain.enabled = false
		atlas.set_physics_process(false)
		main._player.set_physics_process(false)
		main._player.global_position = Vector3(0, 1, 2)
		var hp_before: float = main._player_health.health
		main._on_body_damaged(1.0, {"from": main._player,
			"team": "player", "mode": "melee"}, atlas)
		for i in 30:
			await physics_frame
		check("rival atlas counters back hit",
			main._player_health.health < hp_before,
			[hp_before, main._player_health.health])
		var hp_mid: float = main._player_health.health
		main._on_body_damaged(1.0, {"from": main._player,
			"team": "player", "mode": "melee"}, atlas)
		for i in 30:
			await physics_frame
		# Bleed ticks ride the wait; a second counter
		# would drop 3x sword damage, far past bleed.
		check("rival atlas ICD gates second counter",
			hp_mid - main._player_health.health < 5.0,
			[hp_mid, main._player_health.health])
		atlas.set_meta("atlas_retaliate_until", 0.0)
		main._player.global_position = Vector3(0, 1, -2)
		main._on_body_damaged(1.0, {"from": main._player,
			"team": "player", "mode": "melee"}, atlas)
		for i in 30:
			await physics_frame
		check("control rival atlas front hit no counter",
			hp_mid - main._player_health.health < 5.0,
			[hp_mid, main._player_health.health])
		# Dodge delta keeps affix elusive.
		atlas.health_node.dodge_chance = 0.40
		main._apply_rival_level_delta(atlas, "climber", 6,
			{"elusive_bonus": 0.10})
		check("dodge delta never drops affix elusive",
			atlas.health_node.dodge_chance >= 0.40,
			atlas.health_node.dodge_chance)

	# Farm settings: quality + sensitivity are the player's.
	var farm: Node = load("res://game/farm.gd").new()
	var res: Resource = load(
		"res://addons/save/settings.gd").new()
	res.quality = 0
	res.sensitivity = 0.25
	farm._apply_farm_settings(res)
	check("farm reads quality setting",
		farm._texture_quality == "best", farm._texture_quality)
	check("farm reads sensitivity setting",
		absf(farm._sensitivity - 0.25) < 0.001,
		farm._sensitivity)
	res.quality = 2
	res.sensitivity = 2.0
	farm._apply_farm_settings(res)
	check("control farm settings follow change",
		farm._texture_quality == "maximum"
		and absf(farm._sensitivity - 2.0) < 0.001)
	farm.free()

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
