extends SceneTree
## Overnight round eighteen (2026-12-19): frame rate
## is not a stat, and promises kept. Orbital blades
## hit per frame with no ICD (DPS scaled with the
## frame-cap setting), fire/sanctuary zones dealt
## delta damage floored to 1 per frame and stacked
## per overlapping zone, Slipstream's dash cut was
## dead on Atlas/Artemis/Lilith and pre-L3, charmed
## creatures and turrets attacked friendly and
## nemesis-ally rivals, fresh runs kept trap/monk
## cooldowns, the UI color scheme setting did
## nothing, Random seed hid in pause settings, and
## body separation pushed bodies behind the pause
## panel. Positive controls paired throughout.
const SettingsUI := preload(
	"res://addons/save/settings_ui.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	# --- Contact gate: one hit per interval per foe,
	# however many frames land inside it.
	var gate_ok := false
	var gate_block := false
	var gate_open := false
	if ResourceLoader.exists(
			"res://addons/contact_gate/contact_gate.gd"):
		var Gate = load(
			"res://addons/contact_gate/contact_gate.gd")
		var gate: Dictionary = {}
		gate_ok = Gate.try_hit(gate, "foe_a", 0.25)
		for i in 30:
			Gate.advance(gate, 1.0 / 240.0)
			if Gate.try_hit(gate, "foe_a", 0.25):
				gate_block = true
		gate_block = not gate_block
		for i in 40:
			Gate.advance(gate, 1.0 / 240.0)
		gate_open = Gate.try_hit(gate, "foe_a", 0.25) \
			and Gate.try_hit(gate, "foe_b", 0.25)
	check("contact gate first hit lands", gate_ok)
	check("contact gate blocks inside interval at 240fps",
		gate_block)
	check("control: gate opens after interval, foe independent",
		gate_open)

	# --- Live main staging.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 240:
		await process_frame
		if main._rivals.size() >= 3:
			break
	check("main staged with rivals", main._rivals.size() >= 3,
		main._rivals.size())

	# Slipstream dash cut: Atlas at class-dash level and
	# the plain pre-L3 dash both recharge 20% faster.
	main._class_id = "shield"
	main._level = 3
	main._apply_mobility()
	var atlas_before: float = main._player.dash_cooldown_mult
	var slip: Resource = null
	for relic in main._relics:
		if relic.id == "slipstream":
			slip = relic
	check("slipstream relic in catalog", slip != null)
	if slip != null:
		main._grant_relic(slip)
		main._apply_mobility()
		check("slipstream cuts Atlas class dash 20%",
			is_equal_approx(main._player.dash_cooldown_mult,
				atlas_before * 0.8),
			[atlas_before, main._player.dash_cooldown_mult])
		main._level = 1
		main._apply_mobility()
		var plain_with: float = main._player.dash_cooldown_mult
		main._remove_run_relic("slipstream")
		main._apply_mobility()
		check("slipstream cuts plain pre-L3 dash 20%",
			is_equal_approx(plain_with,
				main._player.dash_cooldown_mult * 0.8),
			[plain_with, main._player.dash_cooldown_mult])
		main._level = 3

	# Fire zones: two overlapping zones, 30 ticks of
	# 1/30s, one written 6 DPS total, never 1/frame/zone.
	var foe: Node3D = main._rivals[0]
	main._rival_entry(main._rival_name_of(foe))["disposition"] = "enemy"
	foe.set_meta("nemesis_ally", false)
	foe.alive = true
	foe.health_node.armor = 0.0
	foe.health_node.shield = 0.0
	foe.health_node.max_health = 500.0
	foe.health_node.health = 500.0
	foe.global_position = Vector3(20, 1, 20)
	main._player.global_position = Vector3(-20, 1, -20)
	main._class_zones.clear()
	for i in 2:
		main._class_zones.append({"pos": foe.global_position,
			"left": 3.0, "radius": 2.0, "kind": "fire"})
	for i in 30:
		main._tick_new_classes(1.0 / 30.0)
	var burned: float = 500.0 - foe.health_node.health
	check("fire zones deal written 6 dps, no frame/stack pay",
		burned > 2.0 and burned <= 9.0, burned)
	main._class_zones.clear()

	# Turret and charmed foe policy: friendly and
	# nemesis-ally rivals are never targets, enemy is.
	var turret: Node3D = load(
		"res://game/creature.gd").new()
	turret.kind = "turret"
	turret.alive = true
	main._creatures.append(turret)
	var names: Array = []
	for rival in main._rivals:
		names.append(main._rival_name_of(rival))
		var entry: Dictionary = main._rival_entry(
			main._rival_name_of(rival))
		entry["disposition"] = "enemy"
		rival.set_meta("nemesis_ally", false)
		rival.alive = true
	var friendly: Node3D = main._rivals[0]
	var ally: Node3D = main._rivals[1]
	var enemy: Node3D = main._rivals[2]
	main._rival_entry(names[0])["disposition"] = "friendly"
	ally.set_meta("nemesis_ally", true)
	var targets: Array = main._foe_candidates(turret)
	check("turret spares friendly and nemesis ally",
		friendly not in targets and ally not in targets,
		targets.size())
	check("control: turret still targets enemy rival",
		enemy in targets)
	main._creatures.erase(turret)
	turret.free()

	# Fresh run clears duration-left cooldowns too.
	main._trap_cooldown = 12.0
	main.set_meta("monk_stomp_cooldown", 1.5)
	main._reset_run(false)
	check("fresh run clears trap and monk cooldowns",
		main._trap_cooldown == 0.0
		and float(main.get_meta("monk_stomp_cooldown", -1.0)) == 0.0,
		[main._trap_cooldown,
			main.get_meta("monk_stomp_cooldown", -1.0)])

	# Pause honesty: no Random seed row in match
	# settings, texture row control still there.
	check("no random seed row in match settings",
		main.find_child("RandomSeed", true, false) == null)
	check("control: texture quality row still present",
		main.find_child("TextureQuality", true, false) != null)

	# Body separation must not move bodies in pause.
	var body: Node3D = main._rivals[0]
	body.global_position = main._player.global_position + Vector3(0.2, 0, 0)
	paused = true
	var frozen_at: Vector3 = body.global_position
	main._process(0.016)
	check("body separation frozen behind pause panel",
		body.global_position.distance_to(frozen_at) < 0.001,
		body.global_position)
	paused = false
	main._process(0.016)
	check("control: separation pushes again unpaused",
		body.global_position.distance_to(frozen_at) > 0.001,
		body.global_position)

	# Dead setting row hidden, live rows stay visible.
	var ui: Control = SettingsUI.new()
	root.add_child(ui)
	await process_frame
	check("ui color scheme row hidden until wired",
		not ui._scheme.get_parent().visible)
	check("control: frame cap row visible",
		ui._frames.get_parent().visible)
	ui.queue_free()

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
