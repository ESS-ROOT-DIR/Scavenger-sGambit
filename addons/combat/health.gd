extends Node
const SlowToolkit := preload("res://addons/slow_toolkit/slow_toolkit.gd")
const StatusEffects := preload("res://addons/status_effects/status_effects.gd")
const StunGate := preload("res://addons/stun_gate/stun_gate.gd")
## Add as a child named "Health" to anything that can be hit.

signal damaged(amount: float, hit: Dictionary)
signal hit_attempted(hit: Dictionary)
signal died

## Damage variance and crit rolls. Shared and seedable: the game
## seeds it from the world seed, so a seeded fight replays exactly.
## The global RNG is never touched here, because visual code (camera
## shake) rolling on it per rendered frame would shift every fight.
static var rng := RandomNumberGenerator.new()

## Bleed DPS per stack as a fraction of weapon damage.
const BLEED_WEAPON_FRACTION := 0.10
## Fire slow (Micheal 2026-12-22): 50%, stacking
## slot, duration shaping.
const FIRE_SLOW_AMOUNT := 0.5
const FIRE_SLOW_SECONDS := 2.0

@export var max_health := 30.0
@export var team := ""   ## team label only; take_hit has no same-team block (see below)
## Damage multiplier per kind, e.g. {"chop": 1.0}. Unlisted kinds use `default_multiplier`.
@export var multipliers := {}
@export var default_multiplier := 1.0
## Armor is a flat reduction: every hit loses this much damage, down to
## a minimum of 0. It scales with max health (the Abilities file sets a
## base armor and an armor gain per level), so a tougher body is both
## harder to hurt and harder to kill.
@export var armor := 0.0
## A shield is a bubble of extra health that soaks damage before health
## does. It is granted by a skill, an item, or a level-up. A hit takes
## from the shield first, then from health. After 10 seconds without
## a hit that got past armor, the bubble refills gradually at 10 per
## second up to its granted size, so the skill is a renewable buffer,
## not a one-time coupon. A hit fully eaten by armor returns before
## the damage timer resets, so it does not delay the refill.
## Shield/HP stacking rework (Micheal 2026-12-20):
## total bubble (shield + overheal, every source)
## caps at half max health, both sides. Before:
## shield 100% + overheal 50% + Hyperion uncapped.
const BUBBLE_CAP_FRAC := 0.5
## Bubble pools, each to their own (Micheal
## 2026-12-21 13:08 EST): relic, companion, class
## Bulwark/latent, Vesta, synergy bubbles never
## count against each other's cap, never refill
## or decay each other. The one shared rule left
## is the round-37 global ceiling: shield plus
## overheal caps at half max health total.
## Pool: {amount, cap, delay, rate, decay, tier}
## tier soak order: decaying 0, temporary 1,
## inherent 2; proportional inside a tier.
var _bubble_pools := {}
var shield: float:
	get:
		var total := 0.0
		for source in _bubble_pools:
			var pool: Dictionary = _bubble_pools[source]
			total += float(pool["amount"])
		return total
	set(value):
		# Legacy direct write (fixtures, resets):
		# scale every pool proportionally, or seed
		# a generic temporary pool from empty.
		if is_nan(value) or is_inf(value) \
				or value <= 0.0:
			for source in _bubble_pools:
				var pool: Dictionary = _bubble_pools[source]
				pool["amount"] = 0.0
			return
		var current := shield
		if current > 0.0:
			for source in _bubble_pools:
				var pool: Dictionary = _bubble_pools[source]
				pool["amount"] = float(
					pool["amount"]) * value / current
		else:
			_pool("generic", 1)["amount"] = value
## Overheal: temporary health from hearts, decays over time,
## capped at half max health, soaks after shield.
var overheal := 0.0
var overheal_decay_scale := 1.0
## Regen ceiling total: sum of inherent pool caps.
var shield_max: float:
	get:
		var total := 0.0
		for source in _bubble_pools:
			var pool: Dictionary = _bubble_pools[source]
			if int(pool["tier"]) == 2:
				total += float(pool["cap"])
		return total
	set(value):
		# Legacy direct write: generic inherent cap.
		# Zero clears every inherent pool (reset).
		if is_nan(value) or is_inf(value) \
				or value <= 0.0:
			for source in _bubble_pools.keys():
				if int(_bubble_pools[source]["tier"]) == 2:
					_bubble_pools.erase(source)
			return
		var pool := _pool("inherent", 2)
		pool["cap"] = value
		pool["amount"] = minf(
			float(pool["amount"]), value)
## Decaying proc shield (Crimson Aegis, Micheal
## 2026-12-20): melts at DECAY per second, soaks
## first, never raises the regen ceiling.
const DECAYING_SHIELD_PER_SEC := 0.5
var decaying_shield: float:
	get:
		var total := 0.0
		for source in _bubble_pools:
			var pool: Dictionary = _bubble_pools[source]
			if float(pool["decay"]) > 0.0:
				total += float(pool["amount"])
		return total
	set(value):
		var current := decaying_shield
		if value <= 0.0:
			for source in _bubble_pools:
				var pool: Dictionary = _bubble_pools[source]
				if float(pool["decay"]) > 0.0:
					pool["amount"] = 0.0
		elif current > 0.0:
			for source in _bubble_pools:
				var pool: Dictionary = _bubble_pools[source]
				if float(pool["decay"]) > 0.0:
					pool["amount"] = float(
						pool["amount"]) \
						* value / current
		else:
			grant_decaying_bubble(value)
var shield_refill_delay := 15.0
var _since_damage := 999.0
var health := 0.0
var invulnerable := false
## Farmable resource nodes set this: projectiles can neither
## be aimed at them nor used to farm them (Micheal). Melee
## tools and hands still harvest normally.
var projectile_immune := false
var dodge_chance := 0.0
var back_damage_mult := 1.0   ## a dash sets this while it lasts
var back_immune := false  ## Atlas: no increased back-attack damage
## Atlas talent: chance to deflect a projectile and reflect
## its full incoming damage back to the shooter. Reflected
## hits cannot deflect again.
var deflect_projectile_chance := 0.0
## Vulcan L9 Living Fuse (Micheal 2026-12-22):
## back attack only, attacker within melee range,
## any hit type, rival hits only, 60s internal
## cooldown, zero damage taken, the hit reflects
## onto the attacker as fire damage over 3s and
## stuns them 3s. Main arms it from the passive
## table, both sides.
var back_reflect := false
var _back_reflect_left := 0.0
const BACK_REFLECT_ICD := 60.0
const BACK_REFLECT_SECONDS := 3.0
## Longest melee connect envelope: greatsword reach
## 3.0 plus Attacker.melee_can_hit tolerance 0.6.
## A melee weapon in the hit narrows it to that
## weapon's own reach plus the same tolerance.
const BACK_REFLECT_MELEE_RANGE := 3.6
const BACK_REFLECT_MELEE_HEIGHT := 3.2
## Fraction of blast damage taken (Atlas x0.30, armor blast
## resist and percent reduction folded in by main). 1 = full.
var blast_frac := 1.0
## Who dealt the last hit that actually hurt health. The kill credit
## reads it: a foe that died to another foe pays the hero nothing.
var last_attacker: Node = null

func _ready() -> void:
	health = max_health
	_refresh_process()

## Timed state only (round 148): resource-node
## Health children were physics-ticking forever
## with no bubble/overheal/reflect state.
func _needs_tick() -> bool:
	if overheal > 0.0 or _back_reflect_left > 0.0:
		return true
	for source in _bubble_pools:
		var pool: Dictionary = _bubble_pools[source]
		if float(pool["decay"]) > 0.0 and float(pool["amount"]) > 0.0:
			return true
		if int(pool["tier"]) == 2 and health > 0.0 and float(pool["amount"]) < float(pool["cap"]):
			return true
	return false

func _refresh_process() -> void:
	set_physics_process(_needs_tick())

func bubble_cap() -> float:
	return max_health * BUBBLE_CAP_FRAC

func _pool(source: String, tier: int) -> Dictionary:
	if not _bubble_pools.has(source):
		_bubble_pools[source] = {
			"amount": 0.0, "cap": 0.0,
			"delay": shield_refill_delay,
			"rate": 2.0, "decay": 0.0,
			"tier": tier}
	return _bubble_pools[source]

func bubble_pool(source: String) -> float:
	if not _bubble_pools.has(source):
		return 0.0
	return float(_bubble_pools[source]["amount"])

func bubble_pool_cap(source: String) -> float:
	if not _bubble_pools.has(source):
		return 0.0
	return float(_bubble_pools[source]["cap"])

func bubble_pool_delay(source: String) -> float:
	if not _bubble_pools.has(source):
		return -1.0
	return float(_bubble_pools[source]["delay"])

func _bubble_room() -> float:
	return maxf(bubble_cap() - overheal - shield, 0.0)

func _grant_pool(source: String, amount: float,
		tier: int, decay: float = 0.0) -> float:
	if is_nan(amount) or is_inf(amount) \
			or amount <= 0.0:
		return 0.0
	var granted := minf(amount, _bubble_room())
	var pool := _pool(source, tier)
	pool["tier"] = tier
	if decay > 0.0:
		pool["decay"] = decay
	pool["amount"] = float(pool["amount"]) + granted
	_refresh_process()
	return granted

## Inherent bubble with its own cap and refill
## rule: Atlas Bulwark 50 after 10s clean, Merlin
## latent 20% steady, relic/gear static 15s.
## Cap growth grants the delta at once (level-up
## Bulwark lands full); recompute at the same cap
## never refills for free.
func set_inherent_bubble(source: String,
		cap: float, delay: float,
		rate: float = 2.0) -> void:
	if source != "inherent":
		_bubble_pools.erase("inherent")
	if is_nan(cap) or is_inf(cap) or cap <= 0.0:
		_bubble_pools.erase(source)
		return
	var pool := _pool(source, 2)
	var old_cap := float(pool["cap"])
	pool["cap"] = cap
	pool["delay"] = delay
	pool["rate"] = rate
	pool["tier"] = 2
	if cap > old_cap:
		pool["amount"] = minf(cap,
			float(pool["amount"]) + minf(
				cap - old_cap, _bubble_room()))
	else:
		pool["amount"] = minf(
			float(pool["amount"]), cap)

## Legacy inherent grant: cap and amount grow.
func add_shield(amount: float,
		source: String = "inherent") -> void:
	if is_nan(amount) or is_inf(amount) \
			or amount <= 0.0:
		return
	var pool := _pool(source, 2)
	pool["cap"] = float(pool["cap"]) + amount
	pool["amount"] = float(pool["amount"]) \
		+ minf(amount, _bubble_room())

## Max health dropped (Glass Cannon): inherent
## caps recap proportionally under the new global
## ceiling. Temporary pools are not eaten.
func recap_shield() -> void:
	var total_cap := shield_max
	if total_cap <= bubble_cap() \
			or total_cap <= 0.0:
		return
	var scale := bubble_cap() / total_cap
	for source in _bubble_pools:
		var pool: Dictionary = _bubble_pools[source]
		if int(pool["tier"]) == 2:
			pool["cap"] = float(pool["cap"]) * scale
			pool["amount"] = minf(
				float(pool["amount"]),
				float(pool["cap"]))

## Temporary proc bubble (Dash Aegis, Auto Mend):
## own pool, never raises any regen ceiling.
func grant_bubble(amount: float,
		source: String = "proc") -> void:
	_grant_pool(source, amount, 1)

## Crimson Aegis: own decaying pool, melts alone.
func grant_decaying_bubble(amount: float,
		source: String = "crimson_aegis") -> void:
	_grant_pool(source, amount, 0,
		DECAYING_SHIELD_PER_SEC)

## Top one source up to its own cap, never
## counting other bubbles against it, never
## shrinking it (Wisp, Vesta hearth/sanctuary,
## Atlas ally, synergy).
func top_up_bubble(cap: float,
		source: String = "top_up") -> void:
	if is_nan(cap) or is_inf(cap) or cap <= 0.0:
		return
	var pool := _pool(source, 1)
	pool["tier"] = 1
	pool["amount"] = maxf(float(pool["amount"]),
		minf(cap, float(pool["amount"])
			+ _bubble_room()))

## Grant into one source pool up to its own cap
## (sanctuary overheal accumulates to 30).
func grant_bubble_capped(amount: float,
		cap: float, source: String) -> void:
	if is_nan(amount) or is_inf(amount) \
			or amount <= 0.0 or cap <= 0.0:
		return
	var pool := _pool(source, 1)
	pool["tier"] = 1
	var want := minf(amount,
		maxf(cap - float(pool["amount"]), 0.0))
	pool["amount"] = float(pool["amount"]) \
		+ minf(want, _bubble_room())

func add_bubble_no_regen(amount: float,
		source: String = "no_regen") -> void:
	_grant_pool(source, amount, 1)

func add_overheal(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) \
			or amount <= 0.0:
		return
	overheal = minf(overheal + amount,
		maxf(bubble_cap() - shield, 0.0))
	_refresh_process()

## Act start clean: temporary and decaying pools
## clear, overheal clears, every inherent pool
## refills its own cap.
func reset_bubbles_act_clean() -> void:
	overheal = 0.0
	for source in _bubble_pools.keys():
		if int(_bubble_pools[source]["tier"]) < 2:
			_bubble_pools.erase(source)
	var total_cap := shield_max
	var scale := 1.0
	if total_cap > bubble_cap() and total_cap > 0.0:
		scale = bubble_cap() / total_cap
	for source in _bubble_pools:
		var pool: Dictionary = _bubble_pools[source]
		pool["amount"] = float(pool["cap"]) * scale
	_since_damage = 999.0
	_back_reflect_left = 0.0 # act start clean
	_refresh_process()

## Every bubble on this body as one number for
## HP bars: shield pools plus overheal.
func bubble_total() -> float:
	return shield + overheal

## Shield armor (Micheal 2026-12-23): while any
## shield/bubble holds, armor is +5 flat. Every
## source counts (Bulwark, latent, relic, Wisp,
## Vesta hearth, Hyperion flash, Crimson Aegis)
## and overheal counts too: it folds into the
## same visible shield overlay, so visible
## shield means the bonus. Pools never stack
## it; exactly +5 while bubble_total > 0.
const SHIELD_ARMOR_BONUS := 5.0
func effective_armor() -> float:
	return armor + (SHIELD_ARMOR_BONUS
		if bubble_total() > 0.0 else 0.0)

func bubble_frac() -> float:
	return clampf(bubble_total() / maxf(max_health, 1.0), 0.0, 1.0)

func _physics_process(delta: float) -> void:
	_since_damage += delta
	if _back_reflect_left > 0.0:
		_back_reflect_left = maxf(
			_back_reflect_left - delta, 0.0)
	if overheal > 0.0:
		overheal = maxf(overheal - max_health * 0.02 * overheal_decay_scale * delta, 0.0)
	for source in _bubble_pools:
		var pool: Dictionary = _bubble_pools[source]
		if float(pool["decay"]) > 0.0 \
				and float(pool["amount"]) > 0.0:
			pool["amount"] = maxf(
				float(pool["amount"])
				- float(pool["decay"]) * delta, 0.0)
	# Each inherent pool refills itself on its own
	# delay: Merlin steady in combat, Bulwark
	# after 10s clean, static after 15s.
	if health > 0.0:
		for source in _bubble_pools:
			var pool: Dictionary = _bubble_pools[source]
			if int(pool["tier"]) != 2:
				continue
			if _since_damage <= float(pool["delay"]):
				continue
			if float(pool["amount"]) \
					>= float(pool["cap"]):
				continue
			pool["amount"] = minf(
				float(pool["cap"]),
				float(pool["amount"]) + minf(
					float(pool["rate"]) * delta,
					_bubble_room()))
	_refresh_process()

## Soak damage pool by pool: decaying first,
## temporary next, inherent last, proportional
## inside a tier. Returns damage left over.
func _soak_bubbles(amount: float) -> float:
	for tier in [0, 1, 2]:
		if amount <= 0.0:
			break
		var tier_total := 0.0
		for source in _bubble_pools:
			var pool: Dictionary = _bubble_pools[source]
			if int(pool["tier"]) == tier:
				tier_total += float(pool["amount"])
		if tier_total <= 0.0:
			continue
		var soaked := minf(tier_total, amount)
		for source in _bubble_pools:
			var pool: Dictionary = _bubble_pools[source]
			if int(pool["tier"]) == tier \
					and float(pool["amount"]) > 0.0:
				pool["amount"] = float(
					pool["amount"]) - soaked \
					* float(pool["amount"]) \
					/ tier_total
		amount -= soaked
	return amount

## hit = { damage, kind, mode, direction, knockback }
## The resist cycle is mode against mode only, with no distance check:
## a hit whose mode differs from this body's primary weapon mode
## (melee against projectile, or projectile against melee) deals 1.5x,
## at any range. Same mode against same mode is normal damage. A body
## with no Attacker or no weapon has no mode, so it takes normal
## damage, and a hit with no mode never counters.
func take_hit(hit: Dictionary) -> float:
	var raw_damage: Variant = hit.get("damage", 0.0)
	if typeof(raw_damage) not in [TYPE_INT, TYPE_FLOAT] or is_nan(float(raw_damage)) or is_inf(float(raw_damage)) or float(raw_damage) <= 0.0:
		return 0.0
	if projectile_immune and str(hit.get("mode", "")) == "projectile":
		return 0.0
	hit_attempted.emit(hit)
	if dodge_chance > 0.0 and rng.randf() < dodge_chance:
		hit["dodged"] = true
		damaged.emit(0.0, hit)
		return 0.0
	if invulnerable or health <= 0.0:
		return 0.0
	# A body cannot hurt itself. Foes can hurt each other now (the
	# aggression rock-paper-scissors), so there is no same-team block:
	# a grunt can fight an archer, and an archer can fight a critter.
	if hit.get("from") == get_parent():
		return 0.0
	# Shadow bat: enemies can kill it, owner never can
	# (Micheal 2026-12-20).
	if get_parent().has_meta("summon_owner") \
			and hit.get("from") == get_parent().get_meta("summon_owner"):
		return 0.0
	# Endless shrine turrets (round eighty-eight):
	# rivals can kill them, the player side cannot.
	if bool(get_parent().get_meta("endless_turret", false)) \
			and str(hit.get("team", "")) == "player":
		return 0.0
	if deflect_projectile_chance > 0.0 \
			and str(hit.get("mode", "")) == "projectile" \
			and not bool(hit.get("reflected", false)) \
			and rng.randf() < deflect_projectile_chance:
		hit["deflected"] = true
		var shooter: Variant = hit.get("from")
		if shooter != null and is_instance_valid(shooter):
			var shooter_health: Node = shooter.get_node_or_null(
				"Health")
			if shooter_health != null:
				shooter_health.take_hit({
					"damage": float(hit.get("damage", 0.0)),
					"kind": str(hit.get("kind", "pierce")),
					"mode": "projectile",
					"direction": -Vector3(hit.get(
						"direction", Vector3.ZERO)),
					"knockback": float(hit.get("knockback", 0.0)),
					"team": team, "from": get_parent(),
					"weapon": hit.get("weapon"),
					"reflected": true})
		damaged.emit(0.0, hit)
		return 0.0
	var reflected := bool(hit.get("reflected", false))
	# Reflected projectile damage is full and exact: no
	# resist cycle, variance, accuracy, crit, or back bonus
	# re-rolls it. Shooter armor/shield still apply below.
	var amount: float = float(hit.damage) if reflected else \
		float(hit.damage) * float(multipliers.get(
			hit.kind, default_multiplier))
	var hit_mode := str(hit.get("mode", ""))
	if hit_mode != "" and not reflected:
		var my_mode := _my_weapon_mode()
		if my_mode != "" and my_mode != hit_mode:
			# Opposite modes counter each other: melee beats ranged
			# up close, ranged beats melee at distance.
			amount *= 1.5
	# The roll, the crit, and the accuracy check are properties of the
	# weapon and the attacker. A direct take_hit with no weapon and no
	# attacker (the way the older tests call it) gets none of them, so
	# its damage stays exactly as before. Real combat always passes
	# both, through the Attacker and the Projectile, so it gets the
	# full math: every weapon has a min and a max, so the damage varies
	# hit to hit instead of being one flat number.
	var weapon: Resource = hit.get("weapon")
	# Variant, not Node: the attacker can be freed before the hit
	# lands (a projectile outlives its shooter), and assigning a
	# freed instance to a typed Node errors. Check validity below.
	var from: Variant = hit.get("from")
	var variance := 0.0
	var acc := 10.0
	var tough := 10.0
	var crit := 0.0
	var crit_mult := 2.0
	var diff := 0.0
	if weapon != null and not reflected:
		variance = float(weapon.get("damage_variance"))
	if from != null and is_instance_valid(from):
		var from_abilities: Resource = from.get("abilities")
		if from_abilities:
			acc = float(from_abilities.get("accuracy"))
			crit = float(from_abilities.get("crit_chance"))
			crit_mult = float(from_abilities.get("crit_mult"))
			if bool(from_abilities.get("crouch_crit")) and "crouching" in from and bool(from.get("crouching")):
				crit = 1.0
	# Lilith stealth opener: crouch crit bonus guaranteed on the
	# first swing, no crouch posture required.
	if bool(hit.get("force_crit", false)):
		crit = 1.0
		var my_abilities: Resource = get_parent().get("abilities")
		if my_abilities:
			tough = float(my_abilities.get("toughness"))
		diff = acc - tough
	amount *= rng.randf_range(1.0 - variance, 1.0 + variance)
	# Accuracy vs toughness: the attacker's accuracy against the
	# defender's toughness. High accuracy vs low toughness deals more
	# damage and crits slightly more often; the reverse deals less.
	amount *= 1.0 + clampf(diff * 0.02, -0.5, 0.5)
	# Crit: a random roll, slightly more likely when accuracy beats
	# toughness. A crit multiplies the damage and is flagged on the hit
	# so the damage number can say so.
	if not reflected and crit > 0.0 and rng.randf() < crit + diff * 0.005:
		amount *= crit_mult
		hit["crit"] = true
	# Back attack rule, as coded: the hit's team must be "player", the
	# attacker and weapon must be present, and the defender must have
	# a Brain child. So a player-team NPC peer can back-attack a Brain
	# body, and a defender with no Brain is immune. The attacker must
	# be behind the defender: the direction from the defender to the
	# attacker points opposite the defender's facing.
	var behind_hit := false
	var attacker_in_melee_range := false
	if not reflected and from != null and is_instance_valid(from):
		var defender: Node3D = get_parent()
		var forward: Vector3 = defender.get("facing") if defender.get("facing") != null else -defender.global_transform.basis.z
		forward.y = 0.0
		var to_attacker: Vector3 = (from as Node3D).global_position - defender.global_position
		to_attacker.y = 0.0
		# Lilith stealth opener: full backstab bonus on first swing
		# regardless of angle. Atlas back immunity still wins.
		var behind: bool = to_attacker.length() > 0.01 and forward.normalized().dot(to_attacker.normalized()) < -0.5
		behind_hit = behind or bool(hit.get("force_back", false))
		# Melee range is a distance gate, never a hit
		# type gate: a rival standing close reflects
		# projectile, kit, and melee back hits alike.
		var melee_range := BACK_REFLECT_MELEE_RANGE
		if weapon != null and str(weapon.get("mode")) == "melee":
			melee_range = float(weapon.get("reach")) + 0.6
		attacker_in_melee_range = to_attacker.length() <= melee_range and absf((from as Node3D).global_position.y - defender.global_position.y) <= BACK_REFLECT_MELEE_HEIGHT
		if not back_immune and behind_hit:
			hit["back"] = true
			if weapon != null:
				var back_bonus := 0.0
				var fa: Resource = from.get("abilities")
				if fa:
					back_bonus = float(fa.get("back_attack_bonus"))
				amount *= (float(weapon.get("back_attack_mult")) + back_bonus) * back_damage_mult
	# Vulcan Living Fuse: back attack only, hostile
	# only, attacker within melee range, any hit
	# type (Micheal 2026-12-22 correction: range,
	# not restricted to a melee hit), rival hits
	# only, never a bat, 60s ICD. Zero damage
	# taken, bubble and bleed untouched, the whole
	# hit (back bonus included) burns the attacker
	# over 3s and the stun gate stuns them 3s.
	# Front, far, and creature hits never spend ICD.
	if back_reflect and behind_hit \
			and attacker_in_melee_range \
			and from != null and is_instance_valid(from) \
			and ("rival_name" in from \
				or from.has_meta("rival_name") \
				or "class_id" in from) \
			and _back_reflect_left <= 0.0 \
			and from != null and is_instance_valid(from) \
			and from != get_parent() and team != "" \
			and str(hit.get("team", "")) != "" \
			and str(hit.get("team", "")) != team:
		_back_reflect_left = BACK_REFLECT_ICD
		_refresh_process()
		hit["back_reflected"] = true
		var se: Node = from.get_node_or_null(
			"StatusEffects")
		if se == null:
			se = StatusEffects.new()
			se.name = "StatusEffects"
			from.add_child(se)
		se.apply_stack("fire",
			amount / BACK_REFLECT_SECONDS,
			BACK_REFLECT_SECONDS, get_parent(), 5,
			false, team)
		SlowToolkit.apply_stacking(from,
			"fire", FIRE_SLOW_SECONDS, FIRE_SLOW_AMOUNT)
		if StunGate.apply(from, BACK_REFLECT_SECONDS) \
				and "brain" in from \
				and from.get("brain") != null:
			from.get("brain").enabled = false
		damaged.emit(0.0, hit)
		return 0.0
	# Bleed only on a hostile living defender: never attacker,
	# never same team, never teamless resource nodes (trees/rocks
	# were showing BLEED labels). Label parents to defender.
	var hostile: bool = from != null and is_instance_valid(from) and from != get_parent() and team != "" and str(hit.get("team", "")) != "" and str(hit.get("team", "")) != team
	# Fire damage slows enemies 50%, stacking
	# (Micheal 2026-12-22): own slow slot, multiplies
	# with trap/disengage/beam, refreshes per hit.
	# Blast is Vulcan fire. Friendly fire never slows.
	if hostile and amount > 0.0 \
			and (str(hit.get("kind", "")) == "fire" \
				or bool(hit.get("blast", false))):
		SlowToolkit.apply_stacking(get_parent(),
			"fire", FIRE_SLOW_SECONDS, FIRE_SLOW_AMOUNT)
	# Vulcan fire DoT (2026-12-22): 3s burn, total
	# equal to the hit that lit it, kill credit to
	# the shooter. Shaping: total = hit amount.
	var fire_dot := float(hit.get("fire_dot_seconds", 0.0))
	if hostile and amount > 0.0 and fire_dot > 0.0:
		var fse: Node = get_parent().get_node_or_null(
			"StatusEffects")
		if fse == null:
			fse = StatusEffects.new()
			fse.name = "StatusEffects"
			get_parent().add_child(fse)
		fse.apply_stack("fire", amount / fire_dot,
			fire_dot, from, 5, false,
			str(hit.get("team", "")))
	# Bleed always scales weapon damage (Micheal), every
	# source/class/tier: 10% of weapon damage per second per
	# stack. bleed_mult scales that (Zephyr slam 3x/5x).
	# No flat per-title table, no flat bleed_dps override.
	var bleed_title := str(weapon.get("title")).to_lower() if weapon != null else ""
	var bleed_dps := 0.0
	if weapon != null and (bleed_title in ["blowgun", "wooden sword", "sword", "greatsword"] or int(hit.get("bleed_stacks", 0)) > 0):
		bleed_dps = float(weapon.get("damage")) * BLEED_WEAPON_FRACTION * float(hit.get("bleed_mult", 1.0))
	# bleed_mult 0 still applies the entry: Atlas landing
	# thud wants the slow stack without bleed damage.
	if hostile and (bleed_dps > 0.0
			or int(hit.get("slow_stacks", 0)) > 0) \
			and weapon != null:
		var se: Node = get_parent().get_node_or_null("StatusEffects")
		if se == null:
			se = StatusEffects.new()
			se.name = "StatusEffects"
			get_parent().add_child(se)
		# Atlas sword-line weapon damage slow stacks: 15%
		# movement slow per slowing bleed stack, cap 3.
		# Dagger hits never bleed (Micheal 2026-12-20
		# 04:36 final, Artemis accident included);
		# class bleed sources ride bleed_stacks flags.
		var bleed_slow: bool = bleed_title in ["wooden sword", "sword", "greatsword"] and not bool(hit.get("bleed_no_slow", false))
		# bleed_stacks: apply that many stacks at once, capped
		# by the attacker's class/tree cap (Atlas 5/10/20,
		# Lilith 10, shared law 5). Atlas retaliation applies
		# his current max. slow_stacks: only that many slow.
		var bleed_cap := clampi(int(hit.get("bleed_cap", 5)), 1, 20)
		var bleed_count := clampi(
			int(hit.get("bleed_stacks", 1)), 1, bleed_cap)
		var slow_limit := clampi(
			int(hit.get("slow_stacks", bleed_count)), 0, bleed_count)
		for i in bleed_count:
			se.apply_stack("bleed", bleed_dps, 5.0, from if from != null and is_instance_valid(from) else null, bleed_cap, bleed_slow and i < slow_limit, str(hit.get("team", "")), bool(hit.get("fan_bats", false)))
	var pre_armor := amount
	# Shield armor reads before soak, so the hit
	# that breaks the shield still benefits.
	var armor_pen := float(hit.get("armor_pen", 0.0))
	if bool(hit.get("blast", false)):
		# Percent pipeline already includes worn armor
		# reduction; only the shield bonus subtracts
		# flat after it, penetration eating it first.
		var shield_bonus := maxf(effective_armor()
			- armor_pen, 0.0) - maxf(armor - armor_pen, 0.0)
		amount = maxf(amount * blast_frac - shield_bonus,
			1.0) if amount > 0.0 else 0.0
	else:
		amount = maxf(amount - maxf(effective_armor()
			- armor_pen, 0.0), 1.0) if amount > 0.0 else 0.0
	# The shield soaks first, then overheal, then health. The amount
	# reported is what got through to health. A fully soaked hit emits
	# damaged(0), which hit_feedback ignores: no flash, number, or
	# shove. It still resets the shield refill timer above.
	_since_damage = 0.0
	_refresh_process()
	# Thorns and Poise: while the bubble holds, a melee attacker takes
	# a quarter of the post-armor, pre-shield amount back as a fresh
	# melee hit (so the attacker's own armor, shield, crit, and thorns
	# all apply to the reflection), and poise flags the shove off.
	var my_ab: Resource = get_parent().get("abilities")
	if my_ab != null and bool(my_ab.get("thorns")) and (shield > 0.0 or overheal > 0.0) and str(hit.get("mode", "")) == "melee":
		hit["poise"] = true
		if from != null and is_instance_valid(from):
			var fh: Node = from.get_node_or_null("Health")
			if fh != null:
				fh.take_hit({"damage": pre_armor * 0.25, "kind": "slash", "mode": "melee", "direction": Vector3.ZERO, "knockback": 0.0, "from": get_parent()})
	if amount <= 0.0:
		return 0.0
	amount = _soak_bubbles(amount)
	var over_soaked := minf(overheal, amount)
	overheal -= over_soaked
	amount -= over_soaked
	if amount <= 0.0:
		damaged.emit(0.0, hit)
		return 0.0
	if from != null and is_instance_valid(from):
		last_attacker = from
	# Actual HP lost only: a 200-damage killing blow on
	# a 3-HP body records 3 everywhere (scoreboard,
	# lifetime stats, lifesteal return), never 200.
	amount = minf(amount, health)
	health = maxf(health - amount, 0.0)
	damaged.emit(amount, hit)
	if health == 0.0:
		died.emit()
	return amount

func restore() -> void:
	health = max_health
	reset_bubbles_act_clean()

## The mode of this body's primary weapon (melee or projectile), or ""
## when it has no Attacker or no weapon. The resist cycle uses it to
## decide whether an incoming hit counters this body.
func _my_weapon_mode() -> String:
	var attacker: Node = get_parent().get_node_or_null("Attacker")
	if attacker == null or attacker.weapon == null:
		return ""
	return str(attacker.weapon.mode)
