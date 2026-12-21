extends CharacterBody3D
## Drive it with move_input, press_jump() and release_jump(). Skins listen to the signals.
## Walls in the "climbable" group can be climbed by pushing into them.
## dash(direction) is a quick dash with brief invulnerability; set_crouch
## lowers the body and halves speed, so it can pass under low cover.

signal jumped
signal landed
signal climb_changed(climbing: bool)
signal dashed
signal crouch_changed(crouching: bool)

const JumpLogic := preload("jump_logic.gd")
const Traversal := preload("res://game/terrain_traversal.gd")
const SlopePlant := preload(
	"res://addons/slope_plant/slope_plant.gd")

@export var feel: Resource
@export var abilities: Resource   ## abilities.gd; none means everything is allowed
@export var dash_cooldown := 1.0
@export var auto_dash_cooldown := 5.0
@export var dash_time := 0.25
@export var dash_speed := 18.0
@export var crouch_speed_scale := 0.5
var speed_scale := 1.0   ## the skill tree multiplies run speed through this
var slow_mult := 1.0   ## CC slow fold on target speed (round 27), set by main tick
var dash_cooldown_scale := 1.0  ## Nimble shortens both dash cooldowns
var move_input := Vector2.ZERO   ## x = right, y = back
var view_yaw := 0.0              ## set by the camera
var facing := Vector3.FORWARD
var climbing := false
var dashing := false
var crouching := false
var _normal := Vector3.ZERO
var _regrab := 0.0
var _climb_time := 0.0
var _climb_start_y := 0.0
var _mantle := 0.0
var _jump: RefCounted
var jump_arc_active := false
var _dash_timer := 0.0
var _dash_cd := 0.0
var _dash_cd_total := 0.0
var _dash_dir := Vector3.ZERO
var _capsule: CollisionShape3D
var _capsule_height := 0.0
var _capsule_y := 0.0
## Live bodies whose abilities refuse stacking. The no-stack
## slide-off query below can only fire when one exists, and no
## shipped body sets can_stack false, so gating on this count
## removes a shape query per grounded body per physics frame
## (Act 2 lag) with identical shipped behavior. A body that
## flips can_stack after _ready still queries for itself via
## the own-flag check at the call site.
static var _no_stack_bodies := 0
var _counted_no_stack := false
var _flight_ray_left := 0
var _flight_ground_y := 0.0
var _flight_ground_valid := false
## Step-up ray pairs actually fired. Pin-visible: flat-ground
## walking pays at most one pair per STEP_RAY_PERIOD frames
## (creature cost slice), never one per frame.
var step_ray_checks := 0
const STEP_RAY_PERIOD := 4
var _step_ray_left := 0
var _step_active := false

func _exit_tree() -> void:
	if _counted_no_stack:
		_no_stack_bodies = maxi(_no_stack_bodies - 1, 0)
		_counted_no_stack = false

func _ready() -> void:
	_flight_ray_left = int(get_instance_id() % 4)
	_step_ray_left = int(get_instance_id() % STEP_RAY_PERIOD)
	if abilities != null and not bool(abilities.get("can_stack")):
		_no_stack_bodies += 1
		_counted_no_stack = true
	_jump = JumpLogic.new(feel)
	_jump.jumped.connect(func() -> void: jump_arc_active = true; jumped.emit())
	_jump.landed.connect(func() -> void: jump_arc_active = false; landed.emit())
	floor_max_angle = deg_to_rad(feel.max_slope_degrees)
	# Stay glued to the floor on slopes. The default snap (0.1 m) is
	# short enough that a fast body loses floor contact at a ramp
	# transition and gets stuck; 0.5 m keeps it on the slope.
	# General bounce clamp (Micheal 2026-12-20 07:53):
	# rivals generally, not Zephyr only. Longer snap
	# glues downhill Act 3 slopes, constant speed stops
	# slope speed surging, safe margin matches player.
	floor_snap_length = 1.2
	floor_constant_speed = true
	safe_margin = 0.08
	floor_block_on_wall = true
	for child in get_children():
		if child is CollisionShape3D and child.shape is CapsuleShape3D:
			_capsule = child
			_capsule_height = child.shape.height
			_capsule_y = child.position.y
			break

## Spawn-clean motor state (round eighty-six):
## cached bodies port across acts, and climb,
## crouch, dash, mantle, and stale input rode the
## transition into the next act. Respawn calls
## this; a new life starts standing, still, and
## uncommitted. Capsule restores directly, no
## headroom refusal at a spawn pad.
func reset_motor_state() -> void:
	move_input = Vector2.ZERO
	velocity = Vector3.ZERO
	climbing = false
	dashing = false
	_dash_timer = 0.0
	_dash_dir = Vector3.ZERO
	_normal = Vector3.ZERO
	_regrab = 0.0
	_climb_time = 0.0
	_mantle = 0.0
	jump_arc_active = false
	if _jump != null:
		_jump.reset()
	if crouching:
		crouching = false
		if _capsule != null:
			_capsule.shape.height = _capsule_height
			_capsule.position.y = _capsule_y
		crouch_changed.emit(false)
	_set_invulnerable(false)

func press_jump() -> void:
	if climbing:
		_set_climbing(false)
		_regrab = 0.3
		velocity = _normal * feel.run_speed * speed_scale + Vector3.UP * feel.jump_speed() * 0.8
		facing = _normal
		jump_arc_active = true
		jumped.emit()
	elif _can("can_jump"):
		_jump.press()

func release_jump() -> void:
	velocity.y = _jump.release(velocity.y)

## How ready the dash is, 0 just used to 1 ready. The status ring
## draws this as a ring that fills as the cooldown finishes.
func dash_cooldown_fraction() -> float:
	if _dash_cd_total <= 0.0:
		return 1.0
	return clampf(1.0 - _dash_cd / _dash_cd_total, 0.0, 1.0)

## A dash in the given (horizontal) direction. True when it starts,
## false when still on cooldown or dashing is not allowed.
## Invulnerable while it lasts. The cooldown is 1 s by hand and 5 s
## when this body's Brain is enabled, scaled by dash_cooldown_scale;
## that Brain check, not the caller, picks the price.
func dash(direction: Vector3) -> bool:
	if _dash_cd > 0.0 or not _can("can_dash"):
		return false
	var dir := Vector3(direction.x, 0, direction.z)
	if dir.length() < 0.2:
		dir = facing
	_dash_dir = dir.normalized()
	_dash_timer = dash_time
	# The Brain's dash costs more: Auto is doing the work, so its dash is
	# a 5 second escape, not a 1 second spam. The player's own dash is 1 s.
	var brain: Node = get_node_or_null("Brain")
	if brain != null and bool(brain.get("enabled")):
		_dash_cd = auto_dash_cooldown * dash_cooldown_scale
	else:
		_dash_cd = dash_cooldown * dash_cooldown_scale
	_dash_cd_total = _dash_cd
	dashing = true
	_set_invulnerable(true)
	dashed.emit()
	return true

## True when the full-height capsule fits where the body stands.
## Standing up under a slope or a low ceiling would wedge the body, so
## the stand-up is refused and the body stays crouched until it moves
## out from under the cover.
func _has_headroom() -> bool:
	if _capsule == null:
		return true
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = _capsule.shape.radius * 0.8
	shape.height = _capsule_height
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position + Vector3(0, _capsule_y, 0))
	params.collision_mask = 1
	params.exclude = [get_rid()]
	return space.intersect_shape(params).is_empty()

func set_crouch(on: bool) -> void:
	if on == crouching or not _can("can_crouch"):
		return
	# Standing up needs headroom: if the full capsule does not fit,
	# stay crouched instead of getting wedged under the cover.
	if not on and not _has_headroom():
		return
	crouching = on
	if _capsule:
		var h := _capsule_height * 0.55 if on else _capsule_height
		_capsule.shape.height = h
		_capsule.position.y = _capsule_y - (_capsule_height - h) * 0.5
	crouch_changed.emit(on)

## A shove in the given direction, as a one-time impulse to the velocity.
## The motor's normal acceleration bleeds it off, so a heavy hit throws the
## body and a light one just nudges it. It is an impulse, not a held
## push, but repeated calls do stack: each one adds to velocity. A
## dash overrides the horizontal velocity, wiping a shove mid-dash.
func apply_knockback(direction: Vector3, force: float) -> void:
	var dir := Vector3(direction.x, 0, direction.z)
	if dir.length() < 0.1 or force <= 0.0:
		return
	velocity += dir.normalized() * force

func _set_invulnerable(on: bool) -> void:
	var health: Node = get_node_or_null("Health")
	if health:
		health.invulnerable = on

func _physics_process(delta: float) -> void:
	_regrab = maxf(_regrab - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			dashing = false
			_set_invulnerable(false)
	var wish := Vector3(move_input.x, 0, move_input.y).rotated(Vector3.UP, view_yaw)
	if not _can("can_move"):
		wish = Vector3.ZERO
	if climbing:
		_climb(wish, delta)
		return
	if wish.length() > 0.2:
		facing = wish.normalized()
		# Wall ray only for bodies that can climb (Act 2 lag):
		# every creature/rival paid a physics ray per frame for
		# a branch its abilities always refused.
		var wall := _wall(facing) if _can("can_climb") else Vector3.ZERO
		if _can("can_climb") and _regrab == 0.0 and wall != Vector3.ZERO and wish.normalized().dot(-wall) > 0.3 and not _overhang(facing) and _auto_climb_ok(facing):
			_normal = wall
			_set_climbing(true)
			return
	var accel: float = feel.acceleration if is_on_floor() else feel.air_acceleration
	var speed: float = feel.run_speed * speed_scale * slow_mult
	if jump_arc_active and not is_on_floor():
		speed *= feel.JUMP_TIME_SCALE
	if is_on_floor():
		speed *= Traversal.slope_speed_mult(Traversal.signed_grade(get_floor_normal(), wish))
	if crouching:
		speed *= crouch_speed_scale
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(wish * speed, accel * delta)
	# Slow cap (Micheal 2026-12-20 03:53): a slowed
	# target speed caps current flat speed at once.
	# Accel-only decay meant a short swing window
	# barely dented full speed, so attack slow read
	# as absent. Cap is to the target, never a
	# per-frame multiply, so no compounding.
	if slow_mult < 1.0 and wish.length() > 0.2 \
			and flat.length() > speed:
		flat = flat.normalized() * speed
	if dashing:
		flat = _dash_dir * dash_speed
	if _mantle > 0.0:
		_mantle -= delta
		flat = -_normal * 3.0
	var vy: float = _jump.step(velocity.y, is_on_floor(), delta)
	if has_meta("flight_height"):
		# flight_height is height ABOVE GROUND. Treating it as absolute
		# Y pinned bats at y=1.2, inside terrain on any raised ground:
		# bats on the ground in daylight, never roosting, never hunting.
		# Ground ray cached 4 physics frames, staggered per body
		# (Act 2 lag): terrain under a bat changes slowly and the
		# hover spring already smooths vy, so a 66ms-old ground
		# sample is invisible in flight.
		var hover := global_position.y + float(get_meta("flight_height"))
		_flight_ray_left -= 1
		if _flight_ray_left <= 0 or not _flight_ground_valid:
			_flight_ray_left = 4
			var space := get_world_3d().direct_space_state
			var ray := PhysicsRayQueryParameters3D.create(
				global_position + Vector3.UP * 2.0,
				global_position + Vector3.DOWN * 40.0, 1, [get_rid()])
			var ground := space.intersect_ray(ray)
			_flight_ground_valid = not ground.is_empty()
			if _flight_ground_valid:
				_flight_ground_y = float(ground["position"].y)
		if _flight_ground_valid:
			hover = _flight_ground_y + float(get_meta("flight_height"))
		vy = clampf((hover - global_position.y) * 3.0, -6.0, 4.0)
	# Grounded stick (Micheal 2026-12-20 11:15, still
	# bouncing half through the ground): vy=0 grounded
	# meant downhill faces fell away faster than the
	# body, snap never engaged, gravity built, slam,
	# porpoise. Track the surface drop rate instead.
	if is_on_floor() and vy <= 0.0 \
			and not has_meta("flight_height"):
		vy = SlopePlant.stick_vy(flat, get_floor_normal())
	velocity = Vector3(flat.x, vy, flat.z)
	move_and_slide()
	# Step up a low lip: a body walking up a ramp can catch its forehead
	# on the top edge, where the slope meets the flat above. The capsule
	# is vertical, so the lip is a wall at head height, but the feet are
	# only a small step below the flat. If the body is on the floor,
	# wants to move, but barely moved, and the way is blocked at ankle
	# height yet clear at knee height, the lip is low enough to step
	# over, so lift the body onto it instead of staying wedged.
	# Ray schedule (creature cost): the pair used to run every
	# physics frame for every grounded moving body. Discovery
	# staggers on a 4-frame schedule (bat-ray pattern): at run
	# speed the 1 m ankle ray still catches a lip several frames
	# before contact. Once a lip is found, lifting runs full
	# rate until the ankle ray clears; staggered lifting alone
	# drops the body between checks and contact depenetrates it
	# back out (pinned). Flat walking pays a quarter of the
	# rays, spread across bodies.
	_step_ray_left -= 1
	if is_on_floor() and wish.length() > 0.2 \
			and (_step_active or _step_ray_left <= 0):
		_step_ray_left = STEP_RAY_PERIOD
		# No speed gate: a body sliding along a lip moves fast sideways,
		# so any speed check stays over threshold even though it is
		# making no progress across the lip. The rays are the gate: an
		# ankle hit with a clear knee means the lip is low enough.
		if _capsule != null:
			step_ray_checks += 1
			var feet_y := global_position.y + _capsule_y - _capsule_height * 0.5
			var fwd := wish.normalized()
			var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
			var ankle := Vector3(global_position.x, feet_y + 0.2, global_position.z)
			var knee := Vector3(global_position.x, feet_y + 1.2, global_position.z)
			var low_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(ankle, ankle + fwd * 1.0, 1, [get_rid()]))
			var high_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(knee, knee + fwd * 1.0, 1, [get_rid()]))
			# Slope guard (Micheal 2026-12-20): a steep
			# heightmap slope reads as an ankle lip with a
			# clear knee, and the +0.4 step repeated into
			# a bounce. Only a wall-like face (normal
			# near horizontal) is a lip; terrain slope
			# normals tilt up and never step.
			_step_active = not low_hit.is_empty() \
				and high_hit.is_empty() \
				and absf(float(low_hit["normal"].y)) < 0.15
			if _step_active:
				global_position.y += 0.4 # step, never a hop (Micheal)
	# No stacking: if this body is resting on another body's head and
	# either of them has can_stack off, slide off instead of riding.
	# Only the first body found below is considered; a second body
	# underneath is ignored this frame.
	# Heads are slippery. The push is horizontal, away from the body
	# below, strong enough to clear the capsule in a few frames but
	# gentle enough to read as sliding, not launching. With stacking
	# on (the default) this never runs and capsule physics rules.
	# A ray down, not slide collisions: floor snap rests a body on a
	# head with is_on_floor true and zero slide collisions, so the
	# collision list never sees the body below.
	if is_on_floor() and (_no_stack_bodies > 0 \
			or (abilities != null and not bool(abilities.get("can_stack")))):
		var space2: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var sphere := SphereShape3D.new()
		sphere.radius = 0.45
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = sphere
		query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.DOWN * 0.8)
		query.collision_mask = 2 | 4
		query.exclude = [get_rid()]
		for hit in space2.intersect_shape(query, 4):
			var other := hit.get("collider") as CharacterBody3D
			if other == null:
				continue
			# Only a body below counts: a neighbour at the same height
			# is just standing next to this one, not under it.
			if other.global_position.y > global_position.y - 0.8:
				continue
			var mine: bool = abilities == null or bool(abilities.get("can_stack"))
			var theirs: bool = other.get("abilities") == null or bool(other.abilities.get("can_stack"))
			if not (mine and theirs):
				var away := global_position - other.global_position
				away.y = 0.0
				if away.length_squared() < 0.001:
					away = Vector3(1, 0, 0)
				global_position += away.normalized() * 3.0 * delta
			break

func _can(what: String) -> bool:
	return abilities == null or abilities.get(what)

func _climb(wish: Vector3, delta: float = 0.016) -> void:
	# Progress watchdog (round seventy-eight): Lilith
	# half-speed climb grabbed Act 2/3 structure
	# corners the top probe missed, gained nothing,
	# fell, regrabbed, stuck bouncing at the base.
	# Two seconds climbing with under half a metre
	# gained ejects with a long regrab so the brain
	# routes around instead of looping.
	_climb_time += delta
	if _climb_time > 2.0 and global_position.y \
			- _climb_start_y < 0.5:
		_set_climbing(false)
		_regrab = 2.0
		return
	facing = -_normal
	var up := wish.dot(-_normal)               # push in = up, pull back = down
	var side := wish - _normal * wish.dot(_normal)
	if up > 0.0 and _slope_above():
		# Roof lip at head height: mantle up and over
		# it, same as reaching a wall top. The old
		# eject dropped climbers halfway up a building
		# and the brain looped grab-climb-eject on the
		# same lip forever (Micheal 2026-12-21).
		# Brain bodies keep a long regrab if the
		# mantle falls short, so the brain stuck check
		# can sidestep instead of re-grabbing at once.
		_set_climbing(false)
		var brain: Node = get_node_or_null("Brain")
		_regrab = 2.0 if brain != null \
			and bool(brain.enabled) else 0.5
		_mantle = 0.35
		velocity = Vector3.UP * feel.mantle_speed
		return
	velocity = (Vector3.UP * up + side) * feel.climb_speed - _normal * 0.5
	move_and_slide()
	var wall := _wall(-_normal)
	if wall == Vector3.ZERO:
		_set_climbing(false)
		_regrab = 0.3
		if up > 0.0:                           # reached the top: pull up and over
			_mantle = 0.3
			velocity = Vector3.UP * feel.mantle_speed
	elif is_on_floor() and up < 0.0:
		_set_climbing(false)
		_regrab = 0.3
	else:
		_normal = wall

## Roof lip overhanging the wall: climbing hits its underside
## and loops. Only an underside, or a face protruding past the
## wall plane toward the climber, is a lip. The wall face itself
## is neither: this ray crosses it on every tall wall (the face
## is 0.4 m ahead, the ray runs 0.8 m forward), so counting any
## near-vertical hit ejects the climber the frame after grabbing,
## at any height, and the regrab timer makes it loop at the base.
func _slope_above() -> bool:
	# Head clearance only: the old ray reached 3.3 m
	# above the feet and ejected climbers halfway up
	# a 6 m building whose roof lip was still metres
	# overhead (Micheal 2026-12-21).
	var from := global_position + Vector3.UP * 1.8
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 0.6 - _normal * 0.8, 1, [get_rid()])
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return false
	if found.normal.y < -0.3:
		return true
	# A lip edge face is vertical like the wall, but its plane sits
	# closer than the wall plane the capsule is pressed against
	# (about a radius ahead). A hit materially inside that plane
	# protrudes over the climber's head; the wall face does not.
	var radius: float = _capsule.shape.radius if _capsule != null else 0.4
	var ahead: float = (found.position - global_position).dot(-_normal)
	return ahead < radius - 0.15

func _auto_climb_ok(direction: Vector3) -> bool:
	# Brain bodies only: manual climbers grab what they
	# push into. The old name check ("hero", a gym body
	# name) made this gate dead for every Scavenger
	# rival, so Vex and Nyx auto-grabbed any wall,
	# lipped or tall, and looped halfway up buildings
	# (Micheal 2026-12-21).
	var brain: Node = get_node_or_null("Brain")
	if brain == null or not bool(brain.enabled):
		return true
	# Fan probe (round seventy-eight): one centre ray
	# missed tall corners on diagonal approaches, so
	# Lilith grabbed walls the gate meant to refuse.
	# Any fan ray reading tall or lipped refuses.
	var side := Vector3(-direction.z, 0, direction.x)
	var top := -1.0
	for off in [-0.45, 0.0, 0.45]:
		var from: Vector3 = global_position + direction * 0.8 \
			+ side * off + Vector3.UP * 12.0
		var query := PhysicsRayQueryParameters3D.create(
			from, from + Vector3.DOWN * 12.0, 1, [get_rid()])
		var found := get_world_3d().direct_space_state.intersect_ray(query)
		if found.is_empty():
			continue
		var hit_top: float = found.position.y - global_position.y
		top = maxf(top, hit_top)
		if hit_top >= 4.0:
			return false
	if top < 0.0:
		return true
	if top <= 0.9:
		return false
	# Roof lip over the wall face: climbing ends at
	# its underside, so refuse the grab and let the
	# brain route around instead of looping.
	var lip_from := global_position + direction * 0.2 \
		+ Vector3.UP * 0.5
	var lip_query := PhysicsRayQueryParameters3D.create(
		lip_from, lip_from + Vector3.UP * (top + 1.0),
		1, [get_rid()])
	var lip := get_world_3d().direct_space_state.intersect_ray(lip_query)
	return lip.is_empty() or lip.normal.y >= -0.3

func _overhang(direction: Vector3) -> bool:
	var from := global_position + Vector3.UP * 1.5
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 1.2 + Vector3.UP * 2.5, 1, [get_rid()])
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	return not found.is_empty() and found.normal.y < -0.3

func _wall(direction: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + direction * 0.75, 1, [get_rid()])
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if found and found.collider.is_in_group("climbable") and absf(found.normal.y) < 0.3:
		return Vector3(found.normal.x, 0, found.normal.z).normalized()
	return Vector3.ZERO

func _set_climbing(on: bool) -> void:
	climbing = on
	if on:
		_climb_time = 0.0
		_climb_start_y = global_position.y
	velocity = Vector3.ZERO
	climb_changed.emit(on)
