extends SceneTree
## Round one hundred forty-eight: lag grows over a
## run, frozen rival relics in Nemesis. Lifecycle,
## bystander, hot-path, world, and UI resource pins.
const Health := preload("res://addons/combat/health.gd")
const StatusEffects := preload(
	"res://addons/status_effects/status_effects.gd")
const BodySkin := preload("res://addons/skins/skin.gd")
const Textures := preload("res://addons/skins/textures.gd")
const AutoLevels := preload("res://game/auto_levels.gd")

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

func processing_count(node: Node) -> int:
	var total := 0
	if node.is_processing() \
			or node.is_physics_processing():
		total += 1
	for child in node.get_children():
		total += processing_count(child)
	return total

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	# Unit gates first: inert timed nodes must not
	# physics/process tick, active ones still do.
	var health: Node = Health.new()
	root.add_child(health)
	await process_frame
	var inert_health := not health.is_physics_processing()
	health.max_health = 100.0
	health.health = 100.0
	health.grant_decaying_bubble(3.0)
	var active_health := health.is_physics_processing()
	var before_decay: float = health.decaying_shield
	health._physics_process(1.0)
	check("health inert off active decay ticks",
		inert_health and active_health
		and health.decaying_shield < before_decay,
		[inert_health, active_health,
			before_decay, health.decaying_shield])
	health.queue_free()
	var body := Node3D.new()
	var body_health: Node = Health.new()
	body_health.name = "Health"
	body.add_child(body_health)
	var status: Node = StatusEffects.new()
	status.name = "StatusEffects"
	body.add_child(status)
	root.add_child(body)
	await process_frame
	body_health.max_health = 100.0
	body_health.health = 100.0
	var inert_status := not status.is_processing()
	status.apply_stack("bleed", 2.0, 1.0, null, 5, true)
	var active_status := status.is_processing()
	status._process(0.1)
	status.clear_all()
	check("status inert off active stack ticks",
		inert_status and active_status
		and body_health.health < 100.0
		and not status.is_processing(),
		[inert_status, active_status,
			body_health.health, status.is_processing()])
	body.queue_free()
	# AutoLevels totals are immutable class/level
	# data; repeated reads share one cached table.
	var totals_a: Dictionary = AutoLevels.totals("mage", 10)
	var totals_b: Dictionary = AutoLevels.totals("mage", 10)
	check("autolevel totals cached exact",
		totals_a == totals_b
		and is_same(totals_a, totals_b)
		and AutoLevels.effect("mage", 10, "hp_regen")
			== float(totals_a.get("hp_regen", 0.0)),
		[totals_a, totals_b])
	# Creature trim jitter must not mint a material
	# per body forever.
	var mat_before: int = Textures._materials.size()
	var glow_before: int = BodySkin._glow_materials.size()
	for i in 80:
		var visual := Node3D.new()
		root.add_child(visual)
		BodySkin.apply(visual, "beast",
			Color(0.45, 0.3, 0.18), i * 7919 + 13)
		visual.free()
	check("creature trim materials bounded",
		Textures._materials.size() - mat_before <= 12
		and BodySkin._glow_materials.size()
			- glow_before <= 16,
		[mat_before, Textures._materials.size(),
			glow_before, BodySkin._glow_materials.size()])

	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main._meta.victories = 1
	main._meta.victories_by_difficulty = {
		"0": 1, "1": 1, "2": 1, "3": 1}
	main._meta.classes_won = ["shield"]
	main._meta.rival_state = {
		"Iris": {"disposition": "friendly",
			"friendship": 800},
		"Mara": {"disposition": "nemesis",
			"friendship": 0},
	}
	main._meta.season_week = main._meta.week_key_now()
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	paused = false
	# Effect fold cache: exact value, shared totals,
	# level change invalidates.
	main._level = 7
	var effect_a: float = main._effect("hp_regen")
	var cache_a: Variant = main.get("_effect_totals_cache")
	var effect_b: float = main._effect("damage_mult")
	main._level = 8
	var effect_c: float = main._effect("hp_regen")
	var cache_b: Variant = main.get("_effect_totals_cache")
	check("effect totals cached invalidated",
		cache_a is Dictionary and cache_b is Dictionary
		and not is_same(cache_a, cache_b)
		and effect_a == float(cache_a.get("hp_regen", 0.0))
		and effect_c == float(cache_b.get("hp_regen", 0.0)),
		[effect_a, effect_b, effect_c, cache_a, cache_b])
	main._level = 7
	# Foe snapshot: same membership/order, cached
	# for the frame, bystanders excluded later.
	var foes_a: Array = main._foe_candidates(main._player)
	var foes_b: Array = main._foe_candidates(main._player)
	check("foe snapshot stable membership order",
		foes_a == foes_b
		and main.get("_foe_snapshot") is Dictionary
		and not foes_a.is_empty(),
		[foes_a.size(), foes_b.size(),
			main.get("_foe_snapshot")])
	# Baked height sampling for shadows/failsafe.
	var fast_ok: bool = main._terrain != null \
		and load("res://game/height_fast.gd") != null
	var fast_detail: Array = []
	if fast_ok:
		for p in [Vector2(0, 0), Vector2(20, -15),
				Vector2(-35, 25), Vector2(45, 40)]:
			var exact: float = main._terrain.height_at(p.x, p.y)
			var fast: float = load("res://game/height_fast.gd").height_at_fast(main._terrain, p.x, p.y)
			fast_detail.append([p, exact, fast])
			if absf(exact - fast) > 0.25:
				fast_ok = false
	check("baked height fast near exact", fast_ok,
		fast_detail)
	# Resource visuals share primitive meshes.
	var rng := RandomNumberGenerator.new()
	rng.seed = 148
	var unique_meshes := {}
	for i in 12:
		var node: Node = main._make_node(
			"tree", -40.0 + i * 3.0, 45.0, rng)
		for child in node.get_children():
			if child is MeshInstance3D \
					and child.mesh != null:
				unique_meshes[child.mesh.get_instance_id()] = true
	check("resource tree meshes shared",
		unique_meshes.size() <= 8,
		unique_meshes.size())
	# Player Orby tracer shares mesh/material; no
	# per-shot CylinderMesh/material construction.
	var autos_src := FileAccess.get_file_as_string(
		"res://addons/player_autos_toolkit/player_autos_toolkit.gd")
	check("player orby tracer shared resources",
		autos_src.count("CylinderMesh.new()") <= 1
		and autos_src.count("StandardMaterial3D.new()") <= 1,
		"per-shot tracer resources remain")
	# Beep players pooled, not throwaway per note.
	var audio_before := 0
	for child in main.get_children():
		if child is AudioStreamPlayer:
			audio_before += 1
	for i in 12:
		main._beep(440.0 + i, 0.01)
	var audio_after := 0
	for child in main.get_children():
		if child is AudioStreamPlayer:
			audio_after += 1
	check("beep players pooled bounded",
		audio_after - audio_before <= 4,
		[audio_before, audio_after])
	# Dead ordinary creatures leave hot arrays and
	# stop callbacks at once; roost bats still spawn.
	var victim: Node = null
	for creature in main._creatures:
		if creature.alive and creature.kind != "bat":
			victim = creature
			break
	var creatures_before: int = main._creatures.size()
	if victim != null:
		victim.health_node.last_attacker = main._player
		victim.health_node.health = 0.0
		main._on_creature_died(victim)
	check("dead creature leaves hot set callbacks off",
		victim != null and victim not in main._creatures
		and processing_count(victim) <= 1
		and main._creatures.size() <= creatures_before + 1,
		[creatures_before, main._creatures.size(),
			processing_count(victim) if victim else -1])
	# Nemesis: force blades/companions, then arena.
	main.act = 3
	for i in main._rivals.size():
		if i >= main._rival_relics.size():
			main._rival_relics.append([])
		if "orbiting_blades" not in main._rival_relics[i]:
			main._rival_relics[i].append("orbiting_blades")
	if main.has_method("_tick_rival_relics"):
		main._tick_rival_relics(0.016)
	main._sync_rival_companions()
	var companions_before: int = main._rival_companions.size()
	main._face_nemesis()
	await process_frame
	var bystanders: Array = []
	var live: Array = []
	for rival in main._rivals:
		if bool(rival.get_meta("arena_bystander", false)):
			bystanders.append(rival)
		else:
			live.append(rival)
	var positions_before: Array = []
	for rival in bystanders:
		positions_before.append(rival.position)
	for i in 8:
		main._tick_creatures(1.0)
		main._lod_tick()
		main._process(1.0 / 60.0)
		await physics_frame
	var parked := bystanders.size() >= 5 \
		and live.size() >= 1 and live.size() <= 2
	var parked_detail: Array = []
	for i in bystanders.size():
		var rival: Node = bystanders[i]
		var ok: bool = (not rival.is_inside_tree() \
			or rival.process_mode \
				== Node.PROCESS_MODE_DISABLED) \
			and processing_count(rival) == 0 \
			and rival.brain != null \
			and not rival.brain.enabled \
			and rival.position == positions_before[i]
		parked = parked and ok
		parked_detail.append([rival.rival_name,
			rival.is_inside_tree(), rival.process_mode,
			processing_count(rival),
			rival.brain.enabled if rival.brain else null,
			rival.position, positions_before[i]])
	check("nemesis bystanders parked live duel remains",
		parked, parked_detail)
	var orphan_visuals := 0
	for rival in bystanders:
		for blade in rival.get_meta("relic_blades", []):
			if is_instance_valid(blade) \
					and blade.is_inside_tree():
				orphan_visuals += 1
	for entry in main._rival_companions:
		if entry.get("owner") in bystanders \
				and is_instance_valid(entry.get("node")) \
				and entry["node"].is_inside_tree():
			orphan_visuals += 1
	for disc in main._blob_shadows:
		if is_instance_valid(disc) and disc.visible \
				and disc.has_meta("owner") \
			and disc.get_meta("owner") in bystanders:
			orphan_visuals += 1
	check("nemesis no frozen bystander visuals",
		orphan_visuals == 0 and companions_before > 0,
		[orphan_visuals, companions_before,
			main._rival_companions.size()])
	var live_ok := true
	for rival in live:
		live_ok = live_ok and rival.is_inside_tree() \
			and rival.visible
	check("nemesis live bodies visible in tree",
		live_ok and not live.is_empty(), live.size())
	# Cleanup clears companion registry and rival
	# blades; summary timeline does not accumulate.
	main._cleanup_between_acts()
	var blades_clear := true
	for rival in bystanders:
		if not (rival.get_meta("relic_blades", []) as Array).is_empty():
			blades_clear = false
	check("cleanup clears companion registry blades",
		main._rival_companions.is_empty() and blades_clear,
		[main._rival_companions.size(), blades_clear])
	main._run_over = false
	main._player_dying = false
	main._end_run(false)
	main._run_over = false
	main._player_dying = false
	main._end_run(false)
	var timelines := 0
	for child in main.get_children():
		if child.get_script() != null and str(
				child.get_script().resource_path).ends_with(
				"summary_timeline.gd"):
			timelines += 1
	check("summary timeline bounded", timelines <= 1,
		timelines)
	print("round148 passes=%d fails=%d" % [passes, failures])
	print("failures: %d" % failures)
	quit(1 if failures else 0)
