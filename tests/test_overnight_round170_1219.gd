extends SceneTree
## Round one hundred seventy (Micheal 2026-12-29):
## Scavenger alignment slice ten, hero_controller
## alone. Shared abilities/plugin already identical.
## hero_feel and jump_logic sync byte-identical
## (junk guards, jump_air_speed_scale, pixel_units);
## shipped 1.5x jump stays at the callers (rival and
## creature feel apex 0.38/1.5, air scale 1.5, 2D
## feel pixel_units). Motor takes catalog junk
## guards only: shipped law stays (slow_mult fold
## and cap, slope traversal and stick, bounce snap,
## bat flight height above ground, 0.4 wall-like
## step, climb watchdog and fan probe, lag gates),
## so the addon is diverged-approved exact.
## Catalog-only camera_framing, hero_input and
## orbit_camera omitted: shipped camera and input
## are game-side, no dead camera or input surface.
const Motor := preload(
	"res://addons/hero_controller/hero_motor_3d.gd")
const Feel := preload(
	"res://addons/hero_controller/hero_feel.gd")
const JumpLogic := preload(
	"res://addons/hero_controller/jump_logic.gd")
class ImpostorAbilities:
	extends Resource
	var can_jump = 1
	var can_move = true
	var can_climb = false
	var can_dash = true
	var can_crouch = true
	var can_stack = true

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

func _shipped_feel() -> Resource:
	var feel: Resource = Feel.new()
	feel.time_to_apex = 0.38 / 1.5
	if feel.get("jump_air_speed_scale") != null:
		feel.jump_air_speed_scale = 1.5
	return feel

func _body(at: Vector3) -> CharacterBody3D:
	var body: CharacterBody3D = Motor.new()
	body.feel = _shipped_feel()
	body.abilities = load(
		"res://addons/hero_controller/abilities.gd").new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.2
	shape.shape = capsule
	shape.position.y = 0.6
	body.add_child(shape)
	body.collision_layer = 8
	body.collision_mask = 1
	root.add_child(body)
	body.global_position = at
	return body

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	# --- feel junk guards (catalog) ---
	var feel: Resource = Feel.new()
	feel.jump_height = NAN
	check("feel nan height gravity finite default",
		is_finite(feel.gravity())
		and absf(feel.gravity()
			- 2.0 * 2.0 / (0.38 * 0.38)) < 0.01,
		feel.gravity())
	feel = Feel.new()
	feel.time_to_apex = 0.0
	check("feel junk apex jump speed finite",
		is_finite(feel.jump_speed())
		and feel.jump_speed() > 0.0, feel.jump_speed())
	feel = Feel.new()
	feel.run_speed = NAN
	feel.fall_gravity_scale = NAN
	check("feel nan run and fall max_gap finite",
		is_finite(feel.max_gap()) and feel.max_gap() > 0.0,
		feel.max_gap())
	check("feel jump air scale junk reads one",
		feel.has_method("jump_air_scale")
		and feel.jump_air_scale() == 1.0)
	# --- shipped jump law at the caller ---
	var shipped := _shipped_feel()
	check("shipped apex 1.5x faster same height",
		absf(shipped.time_to_apex - 0.38 / 1.5) < 0.001
		and shipped.jump_height == 2.0)
	var old_fall := sqrt(2.0 * 2.0
		/ ((2.0 * 2.0 / (0.38 * 0.38)) * 1.6))
	check("shipped jump distance unchanged",
		absf(shipped.max_gap()
			- 6.0 * (0.38 + old_fall)) < 0.02,
		shipped.max_gap())
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Pin", Color.WHITE, "shield", 0)
	check("rival caller carries shipped jump",
		absf(rival.feel.time_to_apex - 0.38 / 1.5) < 0.001
		and rival.feel.get("jump_air_speed_scale") == 1.5,
		[rival.feel.time_to_apex,
			rival.feel.get("jump_air_speed_scale")])
	rival.free()
	var creature: Node = load("res://game/creature.gd").new()
	creature.setup("rat")
	check("creature caller carries shipped jump",
		absf(creature.feel.time_to_apex - 0.38 / 1.5) < 0.001
		and creature.feel.get("jump_air_speed_scale") == 1.5,
		[creature.feel.time_to_apex,
			creature.feel.get("jump_air_speed_scale")])
	creature.free()
	var feel2d: Resource = load("res://data/feel_2d.tres")
	check("2d feel pixel units for jump bands",
		feel2d.get("pixel_units") == true,
		feel2d.get("pixel_units"))
	# --- jump logic junk guards ---
	var jump: RefCounted = JumpLogic.new(null)
	jump.press()
	var vy: float = jump.step(0.0, true, 1.0 / 60.0)
	check("null feel still jumps on defaults", vy > 0.0, vy)
	jump = JumpLogic.new(_shipped_feel())
	jump.press()
	vy = jump.step(0.0, true, NAN)
	check("nan delta jump step finite", is_finite(vy), vy)
	# --- catalog-only surfaces stay out ---
	for f in ["camera_framing.gd", "hero_input.gd",
			"orbit_camera.gd"]:
		check("catalog only omitted " + f,
			not FileAccess.file_exists(
				"res://addons/hero_controller/" + f))
	check("readme present", FileAccess.file_exists(
		"res://addons/hero_controller/README.md"))
	# --- known route, before and after numbers ---
	var holder := StaticBody3D.new()
	holder.collision_layer = 1
	var hshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	hshape.shape = box
	holder.add_child(hshape)
	root.add_child(holder)
	holder.global_position = Vector3(0, -0.5, 0)
	var body := _body(Vector3(-20, 0.05, 0))
	for i in 10:
		await physics_frame
	body.move_input = Vector2(1, 0)
	for i in 60:
		await physics_frame
	var run_x: float = body.global_position.x
	print("ROUTE run60 x=", run_x)
	check("route run 60 frames distance",
		run_x > -15.2 and run_x < -14.2, run_x)
	# Jump while running: airtime and distance.
	var jump_x: float = body.global_position.x
	body.press_jump()
	var air_frames := 0
	var peak := 0.0
	for i in 90:
		await physics_frame
		peak = maxf(peak, body.global_position.y)
		if not body.is_on_floor():
			air_frames += 1
		elif air_frames > 0:
			break
	var jump_dist: float = body.global_position.x - jump_x
	print("ROUTE jump air=", air_frames, " peak=", peak,
		" dist=", jump_dist)
	check("route jump airtime 1.5x arc",
		air_frames >= 24 and air_frames <= 36, air_frames)
	check("route jump peak near two metres",
		peak > 1.6 and peak < 2.3, peak)
	check("route jump distance kept",
		jump_dist > 3.4 and jump_dist < 5.2, jump_dist)
	# Dash from standstill.
	body.move_input = Vector2.ZERO
	for i in 30:
		await physics_frame
	var dash_x: float = body.global_position.x
	check("route dash starts", body.dash(Vector3.RIGHT))
	for i in 30:
		await physics_frame
	var dash_dist: float = body.global_position.x - dash_x
	print("ROUTE dash dist=", dash_dist)
	check("route dash distance", dash_dist > 7.2
		and dash_dist < 8.2, dash_dist)
	check("route dash cooldown fraction sane",
		body.dash_cooldown_fraction() >= 0.0
		and body.dash_cooldown_fraction() <= 1.0)
	# Slow fold caps at once (shipped law).
	body.move_input = Vector2(1, 0)
	for i in 60:
		await physics_frame
	body.slow_mult = 0.5
	await physics_frame
	await physics_frame
	var flat_speed := Vector2(body.velocity.x,
		body.velocity.z).length()
	print("ROUTE slow flat=", flat_speed)
	check("slow fold caps flat speed at once",
		flat_speed <= 3.05, flat_speed)
	body.slow_mult = 1.0
	body.move_input = Vector2.ZERO
	# --- motor junk guards (catalog) ---
	body.move_input = Vector2(NAN, NAN)
	body.view_yaw = NAN
	for i in 5:
		await physics_frame
	check("nan input and yaw velocity finite",
		is_finite(body.velocity.x)
		and is_finite(body.velocity.y)
		and is_finite(body.velocity.z), body.velocity)
	body.move_input = Vector2.ZERO
	body.view_yaw = 0.0
	var impostor := ImpostorAbilities.new()
	body.abilities = impostor
	body.press_jump()
	for i in 5:
		await physics_frame
	check("junk ability value never unlocks jump",
		body.is_on_floor(), body.global_position)
	body.abilities = load(
		"res://addons/hero_controller/abilities.gd").new()
	body.apply_knockback(Vector3(NAN, 0, 0), NAN)
	check("nan knockback inert finite",
		is_finite(body.velocity.x), body.velocity)
	var junk := _body(Vector3(20, 0.05, 20))
	junk.feel = null
	junk.move_input = Vector2(1, 0)
	for i in 30:
		await physics_frame
	check("null feel motor drives finite",
		is_finite(junk.global_position.x)
		and junk.global_position.x > 20.5,
		junk.global_position)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
