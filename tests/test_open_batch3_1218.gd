extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Open batch 3 (2026-12-19 night): flagged remainders.
## Fists on a too-hard node said nothing (nearest-node
## sticks, silence read as broken); Merlin beam stacks were
## write-only; wolf cloak cold resist had no consumer; blink
## afterimage was a box. Behavior only, real main scene.
const Seasonal := preload("res://game/seasonal_animals.gd")
const Signatures := preload("res://addons/anim/class_signatures.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# Cold resist is a real buff key, capped.
	var buffs: Dictionary = Seasonal.merge_buffs(
		Seasonal.empty_buffs(), "wolf_pelt_cloak")
	check("wolf cloak cold resist pays",
		absf(float(buffs["cold_resist"]) - 0.5) < 0.0001
		and absf(float(buffs["sight"]) - 0.10) < 0.0001, buffs)
	buffs = Seasonal.merge_buffs(buffs, "wolf_pelt_cloak")
	check("cold resist caps at 0.75",
		absf(float(buffs["cold_resist"]) - 0.75) < 0.0001, buffs)
	# Blink afterimage is a capsule body, not a box.
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
	var body: CharacterBody3D = load("res://game/player.gd").new()
	root.add_child(body)
	await process_frame
	body.set_class("mage")
	await process_frame
	var sig: Node = body.get_node("ClassSignatures")
	sig.blink_fx(Vector3.ZERO, Vector3(4, 0, 0))
	var ghost_mesh: Mesh = null
	for effect in sig._effects:
		var node: Node = effect["node"]
		if node is MeshInstance3D and node.mesh is CapsuleMesh:
			ghost_mesh = node.mesh
	check("blink ghost is capsule not box", ghost_mesh != null)
	body.queue_free()
	# Real main scene for fist refusal, cold slow, beam stacks.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	# Act 2: iron exists (Act 1 gating, 2026-12-19).
	main.build_act(1)
	await physics_frame
	await physics_frame
	main._started = true
	main._run_over = false
	# Fist refusal: stand on an iron node with only fists.
	var iron: Node3D = null
	for node in main._nodes:
		if is_instance_valid(node) and str(node.kind) == "iron":
			iron = node
			break
	check("iron node exists for refusal pin", iron != null)
	if iron != null:
		main._class_id = "climber"
		main._abilities.weapons.clear()
		main._abilities.weapons.append(load("res://data/weapons/fists.tres"))
		main._player.global_position = iron.global_position
		main._toast = ""
		main._fist_refusal_key = ""
		main._fist_refusal_left = 0.0
		main._auto_farm()
		check("fist refusal names the tool",
			"pickaxe" in main._toast, main._toast)
		main._toast = ""
		main._auto_farm()
		check("fist refusal throttled, no toast spam",
			main._toast == "", main._toast)
	# Cold slow halved by cloak; trap slow untouched.
	main._reagent_buffs = Seasonal.merge_buffs(
		Seasonal.empty_buffs(), "wolf_pelt_cloak")
	main._player.set_meta("slow_left", 3.0)
	main._player.set_meta("slow_amount", 1.0)
	main._player.set_meta("slow_decay", false)
	main._player.set_meta("slow_kind", "cold")
	main._tick_creatures(0.016)
	check("cold resist halves frost slow",
		absf(main._player.slow_mult - 0.5) < 0.01,
		main._player.slow_mult)
	main._player.set_meta("slow_kind", "")
	main._tick_creatures(0.016)
	check("trap slow ignores cold resist",
		main._player.slow_mult < 0.01, main._player.slow_mult)
	main._player.set_meta("slow_left", 0.0)
	# Merlin beam stacks pay damage and decay off-beam.
	main._class_id = "mage"
	main._abilities.weapons.clear()
	var staff: Resource = load(
		"res://data/weapons/wooden_staff.tres").duplicate()
	staff.damage = 100.0
	main._abilities.weapons.append(staff)
	# Beam ticks can crit; a crit on the decay hit out-damages
	# the capped ramp hit and false-reds the decay check.
	main._abilities.crit_chance = 0.0
	var foe: Node3D = null
	for rival in main._rivals:
		if is_instance_valid(rival):
			foe = rival
			break
	check("rival exists for beam pin", foe != null)
	if foe != null:
		foe.health_node.max_health = 100000.0
		foe.health_node.health = 100000.0
		# Beam needs a hostile, unshielded target and no
		# menu open (pause gate); weekly friend rides
		# team player, Atlas deflect eats projectiles.
		foe.health_node.team = "rival"
		foe.health_node.shield = 0.0
		foe.health_node.dodge_chance = 0.0
		foe.health_node.deflect_projectile_chance = 0.0
		foe.health_node.invulnerable = false
		main._panel.visible = false
		main._panel_id = ""
		paused = false
		foe.remove_meta("merlin_dot_stacks") \
			if foe.has_meta("merlin_dot_stacks") else null
		main._player.global_position = Vector3(0, 1, 0)
		foe.global_position = Vector3(0, 1, -6)
		main._cam_yaw = 0.0
		var dealt: Array = []
		for i in 5:
			var before: float = foe.health_node.health
			main._attack_cooldown = 0.0
			main._try_attack()
			dealt.append(before - foe.health_node.health)
		check("beam stacks ramp damage",
			dealt[4] > dealt[0] * 1.3, dealt)
		check("beam stacks cap at 5",
			int(foe.get_meta("merlin_dot_stacks", 0)) == 5,
			foe.get_meta("merlin_dot_stacks", 0))
		foe.set_meta("merlin_dot_at",
			GameClock.now() - 10.0)
		var before_decay: float = foe.health_node.health
		main._attack_cooldown = 0.0
		main._try_attack()
		check("beam stacks decay off-beam",
			int(foe.get_meta("merlin_dot_stacks", 0)) == 1
			and before_decay - foe.health_node.health
				< dealt[4],
			[dealt, foe.get_meta("merlin_dot_stacks", 0),
				before_decay - foe.health_node.health])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
