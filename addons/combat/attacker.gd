extends Node3D
## Child of whoever attacks (player, enemy, turret). Call attack(direction).
## A secondary weapon slot fires on its own cooldown, and the skill tree can
## scale both weapons' damage.

signal attacked(weapon: Resource)

const Projectile := preload("projectile.gd")
const MeleeArc := preload("melee_arc.gd")

@export var weapon: Resource
@export var secondary_weapon: Resource
var damage_scale := 1.0
var secondary_damage_scale := 1.0
## Wukong swings at 0.15 whatever fist-line weapon is in hand
## (Micheal 2026-12-18): override beats the weapon cooldown.
## cooldown_mult > 1 is an attack-speed slow (Wukong melee
## slow: 30% slower swings, cooldown / 0.7).
var cooldown_override := 0.0
var cooldown_mult := 1.0
## Dynamic attack-speed identity (Artemis rabbit stacks): separate from
## cooldown_mult so Wukong's attack slow stacks over it.
var base_cooldown_mult := 1.0
## Extra flat armor pen (Wukong fists tier 1).
var armor_pen_bonus := 0.0
## Class bleed identity set by main: Atlas double base from
## level 1, cap grows through the tree; Lilith double/cap
## 10 from L2. Defaults are the shared bleed law.
var bleed_damage_mult := 1.0
var bleed_cap := 5
## Artemis farm swings never hurt rabbits (Micheal
## 2026-12-20): her bonded prey. Arrows pass
## through them too (2026-12-23). Combat melee
## swings are untouched.
var spare_rabbits_on_farm := false
## Attacking slows movement 20% for everyone, Atlas
## included (Micheal 2026-12-20 03:53, supersedes the
## 15% Atlas-exempt law): while the swing/shot window
## is live the owner moves at x0.80. Main folds it
## into player slow_mult and rival/creature motor
## slow_mult; this owns the window.
const ATTACK_MOVE_SLOW_MULT := 0.80
var attacking_left := 0.0

func is_attacking() -> bool:
	return attacking_left > 0.0

## Swing window: melee follows the swing animation span,
## projectile is a shorter draw/release commitment.
func swing_duration(w: Resource = null) -> float:
	var use: Resource = w if w != null else weapon
	if use == null:
		return 0.0
	if str(use.get("mode")) == "melee":
		return clampf(effective_cooldown(use) * 0.8, 0.18, 0.7)
	return clampf(effective_cooldown(use) * 0.5, 0.15, 0.4)

## Continuous attacks (laser held) refresh the window.
## Act start clean (Micheal 2026-12-21 10:43 EST):
## swinging stops, swing cooldowns reset.
func reset_swing() -> void:
	_wait = 0.0
	_secondary_wait = 0.0
	attacking_left = 0.0
	_pending.clear()
	next_hit_flags.clear()
	next_swing_resolve = Callable()

func mark_attacking(duration: float) -> void:
	attacking_left = maxf(attacking_left, duration)

func effective_cooldown(w: Resource = null) -> float:
	var use: Resource = w if w != null else weapon
	if use == null:
		return 0.0
	var base: float = cooldown_override if cooldown_override > 0.0 \
		else float(use.cooldown)
	return base * cooldown_mult * base_cooldown_mult
## Flags merged into the next swing's hits only (Lilith opener).
var next_hit_flags: Dictionary = {}
## One-shot melee resolve callback: called with the number
## of bodies the swing actually attempted at contact frame
## (0 = whiff). Atlas retaliation stamps its ICD from this,
## so a swing that connects with air never burns the ICD.
## Captured and cleared when a swing starts; a failed
## attack() leaves it for the caller to clear.
var next_swing_resolve := Callable()
var _wait := 0.0
var _secondary_wait := 0.0
var _pending: Array = []
var _swing_side := 1.0
var _next_indicator_duration := 0.0
var _next_indicator_at := Vector3.ZERO
var _next_indicator_forced := false
## Contact frame as a fraction of the swing animation, by title.
## Damage resolves here, not at attack start, so blood lands when
## the visual swing arrives. Cooldown is unchanged.
const CONTACT_FRACTION := {"Fists": 0.25, "Dagger": 0.25, "Claws": 0.25,
	"Sword": 0.35, "Wooden Sword": 0.35, "Axe": 0.35, "Pickaxe": 0.35,
	"Greatsword": 0.45, "Bear Bite": 0.35}

static func contact_delay(w: Resource) -> float:
	if w == null or str(w.get("mode")) != "melee":
		return 0.0
	var attack_time := clampf(float(w.get("cooldown")) * 0.8, 0.18, 0.7)
	var title := str(w.get("title"))
	var frac := 0.25 if "dagger" in title.to_lower() \
		else float(CONTACT_FRACTION.get(title, 0.3))
	return attack_time * frac

func _physics_process(delta: float) -> void:
	attacking_left = maxf(attacking_left - delta, 0.0)
	_wait = maxf(_wait - delta, 0.0)
	_secondary_wait = maxf(_secondary_wait - delta, 0.0)
	if _pending.is_empty():
		return # no duplicate alloc per body per physics frame
	for entry in _pending.duplicate():
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			_pending.erase(entry)
			var hits := _melee(entry["direction"],
				entry["weapon"], float(entry["scale"]),
				entry.get("flags", {}))
			var resolve: Callable = entry.get("resolve",
				Callable())
			if resolve.is_valid():
				resolve.call(hits)

func ready_to_attack() -> bool:
	return _wait == 0.0

func ready_to_attack_secondary() -> bool:
	return _secondary_wait == 0.0

## How ready the secondary is, 0 just used to 1 ready. No secondary
## weapon means always ready. The touch button draws this as a ring
## that fills as the cooldown finishes.
func secondary_cooldown_fraction() -> float:
	if secondary_weapon == null or float(secondary_weapon.get("cooldown")) <= 0.0:
		return 1.0
	return clampf(1.0 - _secondary_wait / float(secondary_weapon.get("cooldown")), 0.0, 1.0)

## Spend a weapon's ammo (a stone for the sling). False when the bag
## has none, so the shot is saved instead of fired dry.
func _spend_ammo(w: Resource) -> bool:
	var ammo_item := str(w.get("ammo_item"))
	if ammo_item == "":
		return true
	var bag: Node = get_parent().get_node_or_null("Inventory")
	if bag == null:
		return false
	var need := int(w.get("ammo_per_shot"))
	if bag.count(ammo_item) < need:
		return false
	return bag.remove(ammo_item, need)

func attack(direction: Vector3) -> bool:
	# Dead means dead: an invisible corpse never swings.
	var own_health: Node = get_parent().get_node_or_null("Health") \
		if get_parent() != null else null
	if own_health != null and float(own_health.health) <= 0.0:
		return false
	if _wait > 0.0 or weapon == null:
		return false
	if not _spend_ammo(weapon):
		return false
	_wait = effective_cooldown(weapon)
	mark_attacking(swing_duration(weapon))
	var resolve := next_swing_resolve
	next_swing_resolve = Callable()
	_fire(weapon, direction, damage_scale, resolve)
	next_hit_flags = {}
	return true

## Farm swing: farm interval is the governing clock, not
## weapon cooldown. Axe/pickaxe cooldown 0.6 ate alternate
## 0.35s farm swings and their swing indicators. Indicator
## is forced, full interval, at vegetation height: arms
## moved but no swing indicator showed on herbs/trees,
## instant farm bypassed Attacker entirely (Micheal).
## The interval GOVERNS, it never resets: resetting the
## wait let a Brain calling attack_farm every physics
## frame cleave a bystander at frame rate (371 damage in
## seconds, Micheal 2026-12-19). One clock for farm and
## combat, so alternating them cannot bypass either.
func attack_farm(direction: Vector3, interval: float,
		at: Vector3 = Vector3.ZERO) -> bool:
	if weapon == null or str(weapon.get("mode")) == "projectile":
		return false
	if _wait > 0.0:
		return false
	_next_indicator_duration = clampf(interval, 0.12, 1.2)
	_next_indicator_at = at
	_next_indicator_forced = true
	next_hit_flags["farm_swing"] = true
	if not attack(direction):
		next_hit_flags.erase("farm_swing")
		return false
	_wait = maxf(interval, 0.05) * cooldown_mult
	return true

## Indicator only, for instant class farming that grants the
## whole node without an Attacker swing.
func show_swing_indicator(w: Resource, direction: Vector3,
		duration: float, at: Vector3 = Vector3.ZERO,
		alpha: float = 0.8) -> Node3D:
	if w == null or str(w.get("mode")) == "projectile":
		return null
	_swing_side = -_swing_side
	var arc: Node3D = MeleeArc.new()
	arc.name = "MeleeArc"
	arc.setup(w, direction, _swing_side,
		clampf(duration, 0.12, 1.2), alpha)
	var host: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	host.add_child(arc)
	arc.global_position = at if at != Vector3.ZERO else global_position + Vector3(0, 0.15, 0)
	return arc

func attack_secondary(direction: Vector3) -> bool:
	if _secondary_wait > 0.0 or secondary_weapon == null:
		return false
	if not _spend_ammo(secondary_weapon):
		return false
	_secondary_wait = effective_cooldown(secondary_weapon)
	mark_attacking(swing_duration(secondary_weapon))
	_fire(secondary_weapon, direction, secondary_damage_scale)
	return true

func _fire(w: Resource, direction: Vector3, scale: float,
		resolve: Callable = Callable()) -> void:
	direction = direction.normalized()
	if w.mode == "melee":
		var delay := contact_delay(w)
		var indicator_duration := _next_indicator_duration
		var indicator_at := _next_indicator_at
		var indicator_forced := _next_indicator_forced
		_next_indicator_duration = 0.0
		_next_indicator_at = Vector3.ZERO
		_next_indicator_forced = false
		# Stab weapons thrust, they do not swoosh in combat: no
		# arc VFX and damage arc is narrow. Farming forces the
		# indicator: vegetation swings must read (Micheal).
		if "dagger" in str(w.get("title")).to_lower() and not indicator_forced:
			if delay <= 0.0:
				var dagger_hits := _melee(direction, w, scale,
					next_hit_flags.duplicate())
				if resolve.is_valid():
					resolve.call(dagger_hits)
			else:
				_pending.append({"left": delay, "direction": direction, "weapon": w, "scale": scale, "flags": next_hit_flags.duplicate(), "resolve": resolve})
			attacked.emit(w)
			return
		show_swing_indicator(w, direction,
			indicator_duration if indicator_duration > 0.0 else delay + 0.1,
			indicator_at, 0.8 if indicator_forced else 0.5)
		if delay <= 0.0:
			var hits := _melee(direction, w, scale,
				next_hit_flags.duplicate())
			if resolve.is_valid():
				resolve.call(hits)
		else:
			_pending.append({"left": delay, "direction": direction, "weapon": w, "scale": scale, "flags": next_hit_flags.duplicate(), "resolve": resolve})
	else:
		var shot := Projectile.new()
		shot.setup(w, direction, get_parent(), team(), scale,
			float(w.get("armor_pen")) + armor_pen_bonus,
			spare_rabbits_on_farm)
		get_tree().current_scene.add_child(shot) if get_tree().current_scene else get_tree().root.add_child(shot)
		shot.global_position = global_position
		if resolve.is_valid():
			resolve.call(1)
	attacked.emit(w)

func team() -> String:
	var health := get_parent().get_node_or_null("Health")
	return health.team if health else ""

## Direction to a point, lifted to cancel projectile drop.
func lead(point: Vector3, w: Resource = null) -> Vector3:
	var use: Resource = w if w != null else weapon
	var to := point - global_position
	if use != null and use.mode == "projectile":
		var speed_scale := 1.0
		var parent_abilities: Resource = get_parent().get("abilities") if get_parent() != null else null
		if parent_abilities != null:
			speed_scale = maxf(float(parent_abilities.get("projectile_speed_scale")), 0.01)
		var t: float = to.length() / maxf(use.speed * speed_scale, 0.01)
		to += Vector3.UP * 0.5 * use.drop * t * t
	return to.normalized()

## True when nothing solid stands between the attacker and the target.
## A target behind a wall is not a target at all: the shot would die on
## the wall, so the aim never picks it in the first place.
func _sees(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		global_position, target.global_position, 0xFFFFFFFF, [get_parent().get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var body: Object = hit.get("collider")
	return body == target or (body is Node and target.is_ancestor_of(body))

## Auto-aim: enemies before resources, closest first within each
## class, in any direction. Enemy priority is absolute: a resource
## at arm's length loses to an enemy at the edge of reach. Distance
## is horizontal (x,z) only. Same-team targets are skipped here even
## though Health.take_hit has no same-team block. An enemy is a
## target on a hostile team; anything teamless counts as a resource.
## The given direction is only the fallback when nothing is in reach.
## Pass a weapon to aim with that weapon's reach instead of the primary's.
func aim(direction: Vector3, w: Resource = null) -> Vector3:
	var use: Resource = w if w != null else weapon
	if use == null:
		return direction.normalized()
	var best: Node3D = null
	var best_enemy := false
	var best_dist := INF
	for target in get_tree().get_nodes_in_group("targets"):
		var health: Node = target.get_node_or_null("Health")
		if health == null or health.health <= 0.0:
			continue
		# No projectile is ever aimed at a farmable resource.
		if use.mode == "projectile" and target.has_meta("resource_kind"):
			continue
		if team() != "" and health.team == team():
			continue
		var to: Vector3 = target.global_position - global_position
		var dist := Vector2(to.x, to.z).length()
		if dist > use.reach:
			continue
		if not _sees(target):
			continue
		var enemy: bool = health.team != "" and health.team != team()
		if best != null and best_enemy and not enemy:
			continue
		if best != null and best_enemy == enemy and dist >= best_dist:
			continue
		best = target
		best_enemy = enemy
		best_dist = dist
	if best == null:
		return direction.normalized()
	return lead(best.global_position, use)

## Melee hit test: horizontal reach plus vertical tolerance, so a
## bite/claw lands on a target a ridge-step below or above. Pure,
## pin-testable without physics.
## Height leniency, metres either way from the attacker origin
## (chest height). Covers heightmap slope differences and a bat
## that has come down to combat height (0.45 above its ground)
## even when the player stands 3m below that ground: attacker
## origin sits 1.2 above its ground, bat origin 0.45 above its
## own, so the difference is the slope less 0.75. A bat roosting at
## 5.0 above same ground (3.8 from attacker origin) stays
## unreachable, as it should.
const MELEE_VERTICAL_TOLERANCE := 3.2

static func melee_can_hit(from: Vector3, to: Vector3, reach: float,
		arc_degrees: float, forward: Vector3) -> bool:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	if flat.length() > reach + 0.6:
		return false
	if absf(to.y - from.y) > MELEE_VERTICAL_TOLERANCE:
		return false
	if flat.length() < 0.05:
		return true
	var fwd := Vector3(forward.x, 0, forward.z).normalized()
	return flat.normalized().angle_to(fwd) <= deg_to_rad(arc_degrees * 0.5)

## Returns bodies attempted at contact (0 = whiff).
## A retaliation_target flag narrows the swing to that
## one body: an auto-counter never cleaves a friendly
## bystander or farms a node standing in the arc.
func _melee(direction: Vector3, w: Resource, scale: float, flags: Dictionary = {}) -> int:
	var sphere := SphereShape3D.new()
	# Query wider than reach so vertical-offset targets are found:
	# a descended bat capsule centre sits 1.6 above its origin,
	# so a short dagger query missed it on a slope before
	# melee_can_hit ever ran. melee_can_hit applies real rules.
	sphere.radius = w.reach + 4.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), global_position)
	query.collision_mask = 0xFFFFFFFF
	query.exclude = [get_parent().get_rid()]
	var forward := Vector3(direction.x, 0, direction.z).normalized()
	var only_target: Variant = flags.get(
		"retaliation_target", null)
	var hit_flags := flags.duplicate()
	hit_flags.erase("retaliation_target")
	var attempted := 0
	for found in get_world_3d().direct_space_state.intersect_shape(query, 64):
		var body: Node3D = found.collider
		if only_target != null and body != only_target:
			continue
		var health := body.get_node_or_null("Health")
		if health == null or (team() != "" and health.team == team()):
			continue
		if spare_rabbits_on_farm \
				and bool(flags.get("farm_swing", false)) \
				and str(body.get("kind")) == "rabbit":
			continue
		var to := body.global_position - global_position
		to.y = 0.0
		if melee_can_hit(global_position, body.global_position, w.reach,
				w.arc_degrees, forward):
			attempted += 1
			var hit := {"damage": ceilf(w.damage * scale), "kind": w.kind, "mode": w.mode, "direction": to.normalized(), "knockback": w.knockback, "team": team(), "from": get_parent(), "weapon": w, "armor_pen": float(w.get("armor_pen")) + armor_pen_bonus}
			hit.merge(hit_flags)
			if not hit.has("bleed_mult"):
				hit["bleed_mult"] = bleed_damage_mult
			if not hit.has("bleed_cap"):
				hit["bleed_cap"] = bleed_cap
			var strikes := maxi(int(w.get("hits")), 1) \
				if health.team != "" else 1
			for strike in strikes:
				health.take_hit(hit.duplicate())
	return attempted
