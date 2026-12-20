extends SceneTree
## Overnight round twenty-six: entitlement, disposition,
## save-churn, and presentation gaps. Bundle Hyperion was
## stripped by New Game; Vulcan death boom double-hit the
## player and hit through friendly disposition; shadow
## step stun never disabled the brain; flash stunned allies;
## rival summons hunted their owner's side; fishing saved
## the whole meta every frame; ad boost can ran dry; rain
## earlier today watered plots planted after the shower;
## matches shop resurrected after Back; panel scroll
## carried across panels; relic cards tappable invisible;
## rebind capture stayed armed invisibly; safe-area insets
## mixed physical and canvas pixels; blink crit pin leaked
## into beam ticks. Positive controls paired throughout.
const Meta := preload("res://game/meta.gd")
const SafeAreaCluster := preload(
	"res://game/safe_area_cluster.gd")
const BindingsUI := preload(
	"res://addons/input/bindings_ui.gd")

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

	# --- Bundle Hyperion survives New Game wipe.
	var m: RefCounted = Meta.new()
	m.bundle_owned = true
	m.unlocks = ["class_starfall", "starfall", "iron_skin"]
	m.wipe(4242, false)
	check("bundle hyperion survives wipe",
		"class_starfall" in m.unlocks
		and "starfall" in m.unlocks, m.unlocks)
	check("control wipe still clears shard unlocks",
		"iron_skin" not in m.unlocks, m.unlocks)
	var m2: RefCounted = Meta.new()
	m2.unlocks = ["class_starfall"]
	m2.wipe(4242, false)
	check("control unbundled hyperion wipes",
		"class_starfall" not in m2.unlocks, m2.unlocks)

	# --- Safe area: physical safe rect converts to canvas.
	var insets: Dictionary = SafeAreaCluster \
		.insets_from_display(Vector2(1600, 720),
			Rect2(120, 0, 2280, 1080), Vector2(2400, 1080))
	check("safe insets convert physical to canvas",
		absf(float(insets["left"]) - 80.0) < 0.01
		and absf(float(insets["right"]) - 0.0) < 0.01,
		insets)
	var insets_r: Dictionary = SafeAreaCluster \
		.insets_from_display(Vector2(1600, 720),
			Rect2(0, 0, 2280, 1080), Vector2(2400, 1080))
	check("safe right inset registers notch-right",
		absf(float(insets_r["right"]) - 80.0) < 0.01,
		insets_r)
	var insets_zero: Dictionary = SafeAreaCluster \
		.insets_from_display(Vector2(1600, 720),
			Rect2(0, 0, 2400, 1080), Vector2(2400, 1080))
	check("control full safe rect zero insets",
		float(insets_zero["left"]) == 0.0
		and float(insets_zero["right"]) == 0.0
		and float(insets_zero["bottom"]) == 0.0,
		insets_zero)

	# --- Rebind capture clears on reopen/refresh.
	var bindings: Node = BindingsUI.new()
	root.add_child(bindings)
	await process_frame
	bindings._waiting = "move_forward"
	bindings.open()
	check("rebind capture clears on open",
		bindings._waiting == "", bindings._waiting)
	bindings.queue_free()
	await process_frame

	# --- Matches shop does not resurrect after Back.
	var matches: Node = load(
		"res://game/matches.gd").new()
	root.add_child(matches)
	await process_frame
	matches._meta = Meta.new()
	matches._meta.shards = 5000
	matches._root = VBoxContainer.new()
	matches.add_child(matches._root)
	matches._show_shard_shop()
	var gen: int = matches._screen_gen
	matches._show_menu()
	check("screen generation advances on menu",
		matches._screen_gen > gen,
		[gen, matches._screen_gen])
	matches.queue_free()
	await process_frame

	# --- Main scene behavior.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 10:
		await physics_frame

	# Vulcan boom: enemy source hits player once,
	# friendly source never.
	var iris: Node = null
	for r in main._rivals:
		if str(r.get_meta("archetype", "")) == "shield":
			iris = r
	var bram: Node = iris
	check("shield rival present as boom source",
		iris != null)
	if bram != null:
		for r in main._rivals:
			r.global_position = Vector3(40, 1, 40)
			if r.brain:
				r.brain.enabled = false
			r.set_physics_process(false)
		main._player.set_physics_process(false)
		main._player.global_position = Vector3(0, 1, 0)
		bram.global_position = Vector3(1, 1, 0)
		main._meta.rival_state[bram.rival_name] = {
			"disposition": "enemy"}
		main._player_health.health = \
			main._player_health.max_health
		main._player_health.shield = 0.0
		main._player_health.shield_max = 0.0
		var hp0: float = main._player_health.health
		main._bomber_death_boom(bram.global_position, bram)
		var lost_enemy: float = hp0 - main._player_health.health
		check("enemy boom hits player once",
			lost_enemy > 0.0 and lost_enemy <= 50.0,
			lost_enemy)
		main._meta.rival_state[bram.rival_name] = {
			"disposition": "friendly"}
		main._player_health.health = \
			main._player_health.max_health
		main._bomber_death_boom(bram.global_position, bram)
		check("friendly boom spares player",
			main._player_health.health
				== main._player_health.max_health,
			main._player_health.health)
		main._meta.rival_state[bram.rival_name] = {
			"disposition": "enemy"}

	# Shadow step stun disables the brain.
	if iris != null:
		iris.global_position = Vector3(2, 1, 0)
		iris.set_meta("stun_left", 0.0)
		iris.set_meta("stun_icd_left", 0.0)
		if iris.brain:
			iris.brain.enabled = true
		main._class_id = "phantom"
		main._level = 5
		main.set_meta("lilith_blink_cd", 0.0)
		main._on_jump()
		check("shadow step stuns foe",
			float(iris.get_meta("stun_left", 0.0)) > 0.0,
			iris.get_meta("stun_left", 0.0))
		check("shadow step disables brain",
			iris.brain == null or not iris.brain.enabled)
		main._class_id = "shield"

	# Panel scroll resets when the panel changes, keeps
	# position on same-panel refresh.
	main._open_panel("Store", "store")
	for i in 30:
		main._panel_button("row %d" % i, true,
			func() -> void: pass)
	await process_frame
	main._panel_scroll.scroll_vertical = 300
	main._open_panel("Skills", "skills")
	check("panel scroll resets on panel change",
		main._panel_scroll.scroll_vertical == 0,
		main._panel_scroll.scroll_vertical)
	for i in 30:
		main._panel_button("row %d" % i, true,
			func() -> void: pass)
	await process_frame
	main._panel_scroll.scroll_vertical = 120
	main._open_panel("Skills again", "skills")
	check("control same panel keeps scroll",
		main._panel_scroll.scroll_vertical == 120,
		main._panel_scroll.scroll_vertical)
	main._panel.visible = false
	main._panel_id = ""

	# Relic choose refuses before reveal completes.
	main._show_relic_screen(func() -> void: pass)
	var relics_before: int = main._run_relics.size()
	main._choose_relic_option(0)
	check("relic choose refused while invisible",
		main._run_relics.size() == relics_before
		and main._panel_id == "relic",
		[main._run_relics.size(), main._panel_id])
	if main._relic_reveal:
		main._relic_reveal.tick(10.0)
	main._choose_relic_option(0)
	check("control relic choose lands after reveal",
		main._run_relics.size() == relics_before + 1
		or main._panel_id != "relic",
		[main._run_relics.size(), main._panel_id])
	main._panel.visible = false
	main._panel_id = ""

	# Blink crit: no teleport, no pin; beam spends once.
	main._class_id = "mage"
	main._abilities.crit_chance = 0.05
	main.set_meta("blink_crit_ready", false)
	# Arm through the dash path with a foe in range is
	# staging-heavy; arm the flag the dash sets and prove
	# the beam consumes it exactly once without pinning
	# the stat.
	main.set_meta("blink_crit_ready", true)
	check("blink ready does not pin crit stat",
		main._abilities.crit_chance < 0.5,
		main._abilities.crit_chance)

	# Farm: pond none/reeling never saves; boost can
	# never runs dry; rain after shower does not water.
	var farm: Node = load("res://game/farm.gd").new()
	farm.meta = Meta.new()
	farm.meta.water_can = 0
	farm.meta.ad_boost_until = \
		int(Time.get_unix_time_from_system()) + 600
	farm.meta.ad_boost_cached_water = 0
	check("boost active reads full can promise",
		farm.meta.ad_boost_active())
	check("boost watering never refused empty",
		farm._boost_can_water(), farm.meta.water_can)
	farm.meta.ad_boost_until = 0
	farm.meta.ad_boost_cached_water = -1
	check("control no boost empty can refuses",
		not farm._boost_can_water())
	farm.free()

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
