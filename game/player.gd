extends CharacterBody3D

const ClassSignatures := preload("res://addons/anim/class_signatures.gd")
const Haptics := preload("res://addons/anim/haptics.gd")
const ShieldBubble := preload("res://addons/anim/shield_bubble.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const ActorSkin := preload("res://game/actor_skin.gd")
const Vessel := preload("res://game/vessel.gd")
const Traversal := preload("res://game/terrain_traversal.gd")
const SlopePlant := preload(
	"res://addons/slope_plant/slope_plant.gd")
const SkyhookToolkit := preload(
	"res://addons/skyhook_toolkit/skyhook_toolkit.gd")
## Scaffold player body: walk, jump, dash on heightmap terrain.
## Everyone starts with fists; weapons, crafting, and classes land
## on top of this body, they do not replace it.
##
## Slope contract (Micheal): most heightmap terrain traverses
## gracefully, extreme slopes at extreme reduced speed, no
## hopping hills unless jump. Walls stay climb-class only.

const SPEED := 6.0
## Jump completes 1.5x faster, same height and distance
## (Micheal): launch x1.5, gravity x2.25 keeps height
## v^2/2g identical, airtime 0.74s -> 0.50s, and airborne
## horizontal speed x1.5 during the arc keeps distance.
const JUMP_TIME_SCALE := 1.5
const JUMP_SPEED := 7.8
const GRAVITY := 31.5
const DASH_SPEED := 14.0
const DASH_TIME := 0.18
const DASH_COOLDOWN := 1.0

var move_input := Vector2.ZERO
var climbing := false
var allow_climb := false ## class-gated: Climber/Phantom only, farm always false
var climb_speed := 3.0
var dashing := false
var grappling := false
var _grapple_serial := 0 ## boundary cancel token
var pose_flag := ""  ## transient kit pose, cleared by timer in main  ## grapple pull in flight, pose branch  ## x strafe, y forward, camera-relative set by main
var facing_yaw := 0.0
var spin_offset := 0.0
var class_id := ""
## The person you made (game/vessel.gd): farm body wears
## this as-is, a match lends a mantle over the same face.
var vessel_data: Dictionary = {}
var gliding := false
var monk_spinning := false

## Class trim: swap to the class skin/colour and retarget the
## animator rig. Main calls this once at run start.
func set_class(id: String) -> void:
	class_id = id
	var bubble_node = get_node_or_null("ShieldBubble")
	if id == "shield":
		if bubble_node:
			bubble_node.queue_free()
	elif bubble_node == null:
		# Recreate after Atlas freed it: Merlin bubble
		# must exist when he is picked next.
		var bubble: Node = ShieldBubble.new()
		bubble.name = "ShieldBubble"
		add_child(bubble)
		var health_node = get_node_or_null("Health")
		if health_node != null:
			bubble.bind_health(health_node)
	else:
		bubble_node.visible = true
	if _visual == null:
		return
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	# Mantle over your vessel (game/vessel.gd): your face,
	# body, and hair, the god's outfit and signature. One
	# player body, so medium tier.
	# No old primitive skin fallback: unknown id wears the
	# plain vessel, creator body either way.
	var rig: Node3D = ActorSkin.apply_data(_visual,
		Vessel.mantle_data(vessel_data, id), "medium",
		ActorSkin.preset_for(id))
	var anim := get_node_or_null("LimbAnim")
	if anim != null:
		anim.rig = rig
		anim._flash_meshes.clear()
## Hand the body its person. On the farm (no class) the
## body rebuilds as made; in a match the next set_class
## wears the mantle over this same face.
func set_vessel(data: Dictionary) -> void:
	vessel_data = Vessel.vessel_of(data)
	if class_id == "" and _visual != null:
		for child in _visual.get_children():
			_visual.remove_child(child)
			child.queue_free()
		var rig: Node3D = ActorSkin.apply_data(_visual,
			Vessel.farm_data(vessel_data), "medium", "vessel")
		var anim := get_node_or_null("LimbAnim")
		if anim != null:
			anim.rig = rig
			anim._flash_meshes.clear()

var move_yaw := 0.0  ## camera yaw; move_input is read against this, not facing
var facing: Vector3:
	get: return Vector3(-sin(facing_yaw), 0, -cos(facing_yaw))
var abilities: Resource
var speed_mult := 1.0
var slow_mult := 1.0 ## trap slow, set by main tick
var dash_cooldown_mult := 1.0
var dash_time_mult := 1.0
var dash_speed_mult := 1.0
## Vulcan rocket dash: +30% for 1s, read inside physics
## (main multiplying velocity after the fact was
## overwritten next tick and never moved the body).
var rocket_speed_left := 0.0
const ROCKET_SPEED_MULT := 1.30
var dash_reverse := false ## Archer: leap backward from facing
var dash_up_walls := false ## Climber: dash is vertical, wall only
var _dash_left := 0.0
var _dash_cooldown := 0.0
var _attack_cooldown := 0.0
var _visual: Node3D
var _dash_dir := Vector3.ZERO
var _lunge := Vector3.ZERO

func _init() -> void:
	floor_max_angle = deg_to_rad(65.0)
	floor_snap_length = 1.2
	floor_block_on_wall = true
	floor_constant_speed = true
	safe_margin = 0.08
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	_visual = Node3D.new()
	_visual.position.y = 0.85
	add_child(_visual)
	# Farm body: the person you made, own clothes, no mantle.
	var rig: Node3D = ActorSkin.apply_data(_visual,
		Vessel.farm_data(vessel_data), "medium", "vessel")
	# Walk arm/leg swing everywhere, farm included. Main used to
	# add this, so farm PC glided with frozen limbs.
	var anim: Node = LimbAnim.new()
	anim.name = "LimbAnim"
	anim.show_held = true
	anim.body = self
	anim.rig = rig
	add_child(anim)
	var signatures: Node = ClassSignatures.new()
	signatures.name = "ClassSignatures"
	add_child(signatures)
	if class_id != "shield":
		var bubble: Node = ShieldBubble.new()
		bubble.name = "ShieldBubble"
		add_child(bubble)

var _plant_normal := Vector3.UP
func _process(_delta: float) -> void:
	# Skin front is -z; facing_yaw 0 looks down -z. Turn with camera.
	spin_offset = move_toward(spin_offset, 0.0, _delta * 18.0)
	# Slope plant (Micheal 2026-12-20 11:15): tilt the
	# visual partway to the floor normal about the feet
	# so steep faces do not cut through the shins while
	# the downhill foot floats. Smoothed normal, flat
	# and airborne read plain.
	var want_normal := get_floor_normal() \
		if is_on_floor() else Vector3.UP
	_plant_normal = _plant_normal.lerp(want_normal,
		minf(_delta * 10.0, 1.0)).normalized()
	var planted: Dictionary = SlopePlant.plant(
		_plant_normal, facing_yaw + spin_offset,
		is_on_floor())
	var squash: Vector3 = _visual.scale
	_visual.transform.basis = planted["basis"] \
		* Basis.from_scale(squash)
	_visual.position = planted["offset"]

var air_jumps := 1
var jump_arc_active := false ## airborne from a jump press until landing
## Regular jump arc is stick-steered, camera-
## relative, live mid-arc (Micheal 2026-12-22
## 06:22 EST): "not ONLY straight up on a jump...
## I can't move while jumping now. It's just not
## supposed to make me auto jump backwards. I need
## to control where jump goes, still." Round
## ninety-two killed all horizontal travel; that
## was the overcorrection. No stick, no horizontal
## travel, so nothing auto jumps backwards. Stick
## back travels back only because he asked. Facing
## never buys jump travel. Backward dash travel
## is Artemis disengage only.
var float_mult := 0.25
var jump_speed_mult := 1.0
var _air_jumps_left := 1
var air_jump_used := false
## Input buffer: a jump pressed just before landing
## fires on landing instead of being eaten.
var jump_buffer_left := 0.0
const JUMP_BUFFER_SEC := 0.15
## Vesta's Luigi float (Micheal): invulnerable while floating,
## normal damage again the moment she lands. Main starts it on
## her level-5 class jump; landing after being airborne ends it.
var luigi_float_active := false
var _luigi_airborne_seen := false
func start_luigi_float() -> void:
	luigi_float_active = true
	_luigi_airborne_seen = false
## Atlas heroic leap: launched hard, heavy gravity both ways,
## heavier falling. Height = v^2/(2*g_rise) = 16^2/64 = 4.0m
## (old floaty leap: 9.36^2/28 = 3.13m, rise 0.67s).
## Rise time 0.50s, fall time sqrt(2*4/52) = 0.39s: down
## faster than up, impact speed above launch speed.
const LEAP_SPEED := 16.0
const LEAP_GRAVITY_RISE := 32.0
const LEAP_GRAVITY_FALL := 52.0
## 50% further (Micheal) without breaking feel: same height,
## same rise/fall timing, horizontal speed 1.5x run speed for
## the whole airborne arc, so distance grows exactly 50%.
const LEAP_DISTANCE_MULT := 1.35 # round37: leap ~7.2m, inside 8m bash
var leap_active := false
var _leap_velocity := Vector3.ZERO
## Leap state latch guard (Micheal 2026-12-22
## 07:53 EST): standing jump backwards, walking
## normal, and once bouncing backwards jump
## control was lost. Landing on a slope bounce
## could leave leap_active armed (the old clear
## needed velocity.y < 0 on a floor frame), so
## the stale leap velocity owned every later
## jump and the travel lock held facing stale.
## Leap now clears on any touchdown after being
## airborne, expires on a hard clock, and a
## plain jump press always takes control back.
var _leap_airborne_seen := false
var _leap_left := 0.0
const LEAP_MAX_SEC := 1.4
func _clear_leap() -> void:
	leap_active = false
	_leap_airborne_seen = false
	_leap_left = 0.0
	_leap_velocity = Vector3.ZERO
## Travel direction for dash/leap/rocket/blink.
## Standing, backpedal, or strafe, character
## facing buys travel (Micheal 2026-12-21 11:22
## EST: backpedal rocket never travels backward).
## Stick pushed into the forward half, the wish
## he is walking buys it (2026-12-22 07:01 EST:
## "wasn't holding attack. literally walking
## forward and would jump backwards and now
## right"): facing can sit split from the wish
## after a snap, farm swing, or camera swing, and
## reading it sent the rocket right/backwards
## while he walked forward.
func travel_dir() -> Vector3:
	if move_input.length() > 0.35 and move_input.y > 0.2:
		var wish := _wish_dir()
		wish.y = 0.0
		if wish.length() > 0.01:
			return wish.normalized()
	return facing

func press_heroic_leap() -> void:
	leap_active = true
	_leap_airborne_seen = false
	_leap_left = LEAP_MAX_SEC
	jump_arc_active = false
	velocity.y = LEAP_SPEED
	var dir := travel_dir()
	# Body aligned with travel for the whole arc;
	# main holds facing here while airborne.
	facing_yaw = atan2(-dir.x, -dir.z)
	_leap_velocity = dir.normalized() * SPEED * speed_mult * LEAP_DISTANCE_MULT
	velocity.x = _leap_velocity.x
	velocity.z = _leap_velocity.z
func leap_gravity() -> float:
	return LEAP_GRAVITY_RISE if velocity.y > 0.0 else LEAP_GRAVITY_FALL
func press_jump() -> void:
	# A plain jump always takes control back: no
	# latched leap velocity, no stale lunge.
	_clear_leap()
	_lunge = Vector3.ZERO
	if is_on_floor():
		_air_jumps_left = air_jumps
		air_jump_used = false
		jump_arc_active = true
		velocity.y = JUMP_SPEED * jump_speed_mult
	elif _air_jumps_left > 0:
		_air_jumps_left -= 1
		air_jump_used = true
		jump_arc_active = true
		velocity.y = JUMP_SPEED * 0.9
	else:
		jump_buffer_left = JUMP_BUFFER_SEC

## Dash travel reads travel_dir: stick wish while
## walking, character facing standing (Archer
## reverse). See travel_dir.
## Dashing at landing negates fall damage once fall damage exists;
## the flag is here so that rule has one home.
func consume_dash() -> bool:
	if _dash_cooldown > 0.0:
		return false
	Haptics.play("dash")
	_dash_cooldown = DASH_COOLDOWN * dash_cooldown_mult
	return true

## Act boundary: an armed wall-grapple pull must not
## teleport to the old act anchor after reveal.
func cancel_grapple() -> void:
	_grapple_serial += 1
	grappling = false

func press_dash() -> void:
	if not consume_dash():
		return
	# Pull length is decided by THIS press only. The old
	# grapple_anchor meta was set once and never cleared,
	# so every dash after a grapple inherited 0.6s.
	var pulling := false
	if dash_up_walls and get_world_3d() != null:
		# Grapple rays: scan facing at rising heights for climbable
		# wall, aim as high as it goes, pull up and to it. Collision
		# pass-through during pull clips overhang lips.
		var space := get_world_3d().direct_space_state
		var anchor := Vector3.ZERO
		var found := false
		for h in range(1, 25):
			var from := global_position + Vector3(0, float(h), 0)
			var query := PhysicsRayQueryParameters3D.create(from, from + facing * 12.0)
			query.exclude = [self]
			var hit := space.intersect_ray(query)
			# Wall-like faces only (Micheal 2026-12-20
			# 07:52): slope normals tilt up, accepting
			# them grappled into the heightmap and the
			# anchor sat past the hit, inside terrain,
			# depenetration bouncing the body. Anchor
			# stands off before the wall now.
			if not hit.is_empty() and hit.collider.is_in_group("climbable") \
					and absf(float(hit.normal.y)) < 0.35:
				anchor = hit.position - facing * 0.9 + Vector3(0, 0.5, 0)
				found = true
		if found:
			grappling = true
			pulling = true
			_dash_dir = (anchor - global_position).normalized()
			collision_layer = 0
			collision_mask = 0
			var grapple_serial := _grapple_serial
			get_tree().create_timer(SkyhookToolkit.PULL_TIME, false).timeout.connect(func() -> void:
				if grapple_serial != _grapple_serial:
					return
				grappling = false
				global_position = anchor
				velocity = Vector3.ZERO
				collision_layer = 2
				collision_mask = 1)
		else:
			_dash_dir = (facing * 0.25 + Vector3.UP).normalized()
	elif dash_up_walls:
		_dash_dir = (facing * 0.25 + Vector3.UP).normalized()
	else:
		_dash_dir = (-travel_dir() if dash_reverse
			else travel_dir()).normalized()
		if not dash_reverse:
			facing_yaw = atan2(-_dash_dir.x, -_dash_dir.z)
	_dash_left = SkyhookToolkit.PULL_TIME if pulling else DASH_TIME * dash_time_mult

func is_dashing() -> bool:
	return _dash_left > 0.0

func _wish_dir() -> Vector3:
	# Camera-relative input must be resolved against the camera.
	# Resolving it against facing double-rotates the wish direction
	# while the character turns faster than the camera settles.
	var forward := Vector3(-sin(move_yaw), 0, -cos(move_yaw))
	var right := Vector3(cos(move_yaw), 0, -sin(move_yaw))
	return (right * move_input.x + forward * move_input.y)

func _physics_process(delta: float) -> void:
	if luigi_float_active:
		if not is_on_floor():
			_luigi_airborne_seen = true
		elif _luigi_airborne_seen:
			luigi_float_active = false
			_luigi_airborne_seen = false
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	rocket_speed_left = maxf(rocket_speed_left - delta, 0.0)
	var rocket_mult := ROCKET_SPEED_MULT \
		if rocket_speed_left > 0.0 else 1.0
	if jump_buffer_left > 0.0:
		jump_buffer_left = maxf(jump_buffer_left - delta, 0.0)
		if is_on_floor():
			jump_buffer_left = 0.0
			press_jump()
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	if _visual != null:
		_visual.scale = _visual.scale.lerp(Vector3.ONE, minf(delta * 10.0, 1.0))
	if leap_active:
		_leap_left -= delta
		if _leap_left <= 0.0:
			_clear_leap()
	if not is_on_floor():
		if leap_active:
			_leap_airborne_seen = true
			velocity.y -= leap_gravity() * delta
		else:
			velocity.y -= GRAVITY * delta * (float_mult if velocity.y < 0.0 and InputMap.has_action("jump") and Input.is_action_pressed("jump") else 1.0)
	elif _leap_airborne_seen:
		# Touchdown after a leap arc, any vy sign:
		# slope bounce landing clears the state.
		_clear_leap()
		jump_arc_active = false
		if velocity.y < 0.0:
			velocity.y = -0.5
	elif velocity.y < 0.0:
		velocity.y = -0.5
		_clear_leap()
		jump_arc_active = false
	dashing = _dash_left > 0.0
	# Climb: pushing into a climbable wall goes up it.
	climbing = false
	if allow_climb and is_on_wall() and move_input.length() > 0.3:
		for i in get_slide_collision_count():
			var collider := get_slide_collision(i).get_collider()
			if collider != null and collider.is_in_group("climbable"):
				climbing = true
				velocity.y = climb_speed
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity.x = _dash_dir.x * DASH_SPEED * dash_speed_mult * rocket_mult
		velocity.z = _dash_dir.z * DASH_SPEED * dash_speed_mult * rocket_mult
		if _dash_dir.y > 0.0:
			velocity.y = _dash_dir.y * DASH_SPEED * dash_speed_mult
	elif leap_active and not is_on_floor():
		velocity.x = _leap_velocity.x
		velocity.z = _leap_velocity.z
	else:
		# Ground, ledge fall, and jump arc all steer
		# by the same camera-relative wish: the stick
		# controls where the jump goes, live mid-arc,
		# and no stick means no horizontal travel, so
		# a jump never auto travels backwards.
		var wish := _wish_dir()
		if wish.length() > 1.0:
			wish = wish.normalized()
		var slope_mult := 1.0
		if is_on_floor():
			slope_mult = Traversal.slope_speed_mult(Traversal.signed_grade(get_floor_normal(), wish))
		var air_mult := JUMP_TIME_SCALE if jump_arc_active and not is_on_floor() else 1.0
		velocity.x = wish.x * SPEED * speed_mult * slow_mult * slope_mult * air_mult * rocket_mult + _lunge.x
		velocity.z = wish.z * SPEED * speed_mult * slow_mult * slope_mult * air_mult * rocket_mult + _lunge.z
		_lunge = _lunge.move_toward(Vector3.ZERO, delta * 14.0)
	# Grounded stick (Micheal 2026-12-20 11:15): flat
	# -0.5 grounded let steep downhill faces fall away
	# faster than the body; track the drop rate.
	if is_on_floor() and not climbing \
			and _dash_left <= 0.0 and not leap_active \
			and velocity.y <= 0.0:
		velocity.y = SlopePlant.stick_vy(
			Vector3(velocity.x, 0, velocity.z),
			get_floor_normal())
	move_and_slide()
	if is_on_floor() and _leap_airborne_seen \
			and velocity.y <= 0.0:
		_clear_leap()
		jump_arc_active = false
	_step_up_low_lip()

## Step up a low lip (SG3-10, plot beds): ankle ray
## finds the lip, a downward ray past it measures the
## top, and only a top within 0.60 of the feet steps.
## Cover/walls stay walls; no jump needed for a bed.
func _step_up_low_lip() -> void:
	if not is_on_floor() or _dash_left > 0.0 or climbing:
		return
	var flat := Vector3(velocity.x, 0, velocity.z)
	if flat.length() < 0.5:
		return
	var fwd := flat.normalized()
	var feet_y := global_position.y
	var space := get_world_3d().direct_space_state
	var ankle := Vector3(global_position.x,
		feet_y + 0.2, global_position.z)
	var low := space.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			ankle, ankle + fwd * 0.8, 1, [get_rid()]))
	# Slope guard (Micheal 2026-12-20 11:15): this step
	# had none, unlike the rival motor. A heightmap
	# slope read as a low lip and teleported the player
	# up it frame after frame, bouncing. Only a
	# wall-like face (bed/wall lip) steps.
	if low.is_empty() \
			or absf(float(low["normal"].y)) >= 0.15:
		return
	# Plot-edge probes (Micheal round sixty-one): one
	# centre probe missed bed corners and downhill
	# edges where bed top sits over 0.45 over the feet,
	# leaving the body stuck pushing the vertical side.
	# Probe a small fan past the lip; top face must read
	# up, height within a bed step, then lift and step
	# forward onto it so depenetration cannot shove the
	# body back off the edge.
	var side := Vector3(-fwd.z, 0, fwd.x)
	for fwd_off in [0.2, 0.35, 0.5]:
		for side_off in [0.0, -0.25, 0.25]:
			var probe: Vector3 = low["position"] \
				+ fwd * fwd_off + side * side_off
			var down := space.intersect_ray(
				PhysicsRayQueryParameters3D.create(
					Vector3(probe.x, feet_y + 1.2, probe.z),
					Vector3(probe.x, feet_y - 0.5, probe.z),
					1, [get_rid()]))
			if down.is_empty() \
					or float(down["normal"].y) < 0.7:
				continue
			var top_y := float(down["position"].y)
			if top_y - feet_y > 0.05 \
					and top_y - feet_y <= 0.60:
				global_position += fwd * 0.12
				global_position.y = top_y + 0.02
				return

## Fists placeholder with honest feedback: a short lunge and a squash
## pulse, cooldown gated. Damage lands with combat; the button is
## never a dead control.
func press_attack() -> bool:
	if _attack_cooldown > 0.0:
		return false
	_attack_cooldown = 0.45
	# No lunge: swinging stands in place, no creeping forward.
	if _visual != null:
		_visual.scale = Vector3(1.18, 0.86, 1.18)
	return true
