extends Node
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
var shield := 0.0
## Overheal: temporary health from hearts, decays over time,
## capped at half max health, soaks after shield.
var overheal := 0.0
var overheal_decay_scale := 1.0
var shield_max := 0.0
## Decaying proc shield (Crimson Aegis, Micheal
## 2026-12-20): melts at DECAY per second, soaks
## first, never raises the regen ceiling.
const DECAYING_SHIELD_PER_SEC := 0.5
var decaying_shield := 0.0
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
## Fraction of blast damage taken (Atlas x0.30, armor blast
## resist and percent reduction folded in by main). 1 = full.
var blast_frac := 1.0
## Who dealt the last hit that actually hurt health. The kill credit
## reads it: a foe that died to another foe pays the hero nothing.
var last_attacker: Node = null

func _ready() -> void:
	health = max_health

## Grant a shield (a bubble) of this much extra health. It stacks with
## any shield already there, up to the body's max health.
func bubble_cap() -> float:
	return max_health * BUBBLE_CAP_FRAC
func add_shield(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	shield_max = minf(shield_max + amount, bubble_cap())
	shield = minf(shield + amount, minf(shield_max, bubble_cap() - overheal))

## Bubble with no cap and no regen (Hyperion flash): stacks
## past shield_max, soaks first, never refills on its own
## because shield stays above the refill ceiling.
## Max health dropped (Glass Cannon): the regen ceiling
## follows it down, or shield refills to a stale cap above
## the new max. Current shield is NOT clamped: a no-regen
## bubble past the cap (Hyperion) is not eaten.
func recap_shield() -> void:
	shield_max = minf(shield_max, bubble_cap())
	shield = minf(shield, maxf(bubble_cap() - overheal, 0.0))
	decaying_shield = minf(decaying_shield, shield)

## Temporary proc bubble (Dash/Crimson Aegis, Auto
## Mend): stacks as shield up to max health but
## NEVER raises shield_max. add_shield is the
## inherent regen ceiling (Bulwark, Merlin); a proc
## riding it turned every dash into permanent
## regenerating bubble (round twenty-three).
func grant_bubble(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	shield = minf(shield + amount, maxf(bubble_cap() - overheal, 0.0))

## Crimson Aegis grant: same cap, tracked decaying
## portion melts in _physics_process.
func grant_decaying_bubble(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	var before := shield
	grant_bubble(amount)
	decaying_shield += shield - before

## Top the bubble up to a cap, never shrink a
## bigger one, never raise the regen ceiling
## (hearth, sanctuary overheal, synergy pattern).
func top_up_bubble(cap: float) -> void:
	if is_nan(cap) or is_inf(cap) or cap <= 0.0:
		return
	shield = maxf(shield, minf(cap, maxf(bubble_cap() - overheal, 0.0)))

func add_bubble_no_regen(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	shield = minf(shield + amount, maxf(bubble_cap() - overheal, 0.0))

func add_overheal(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	overheal = minf(overheal + amount, maxf(bubble_cap() - shield, 0.0))

## Every bubble on this body as one number: shield (any
## source, Hyperion no-cap included) plus overheal. HP bars
## draw it as an overlay growing right to left (Micheal
## 2026-12-18), width = bubble / max health, clamped full.
func bubble_total() -> float:
	return shield + overheal

func bubble_frac() -> float:
	return clampf(bubble_total() / maxf(max_health, 1.0), 0.0, 1.0)

func _physics_process(delta: float) -> void:
	_since_damage += delta
	if overheal > 0.0:
		overheal = maxf(overheal - max_health * 0.02 * overheal_decay_scale * delta, 0.0)
	if decaying_shield > 0.0:
		var melt := minf(decaying_shield,
			minf(DECAYING_SHIELD_PER_SEC * delta, shield))
		shield -= melt
		decaying_shield -= melt
	if shield_max > 0.0 and shield < shield_max and _since_damage > shield_refill_delay and health > 0.0:
		shield = minf(shield + 2.0 * delta, shield_max)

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
	if not reflected and from != null and is_instance_valid(from) and weapon != null:
		var defender: Node3D = get_parent()
		var forward: Vector3 = defender.get("facing") if defender.get("facing") != null else -defender.global_transform.basis.z
		forward.y = 0.0
		var to_attacker: Vector3 = (from as Node3D).global_position - defender.global_position
		to_attacker.y = 0.0
		# Lilith stealth opener: full backstab bonus on first swing
		# regardless of angle. Atlas back immunity still wins.
		var behind: bool = to_attacker.length() > 0.01 and forward.normalized().dot(to_attacker.normalized()) < -0.5
		if not back_immune and (behind or bool(hit.get("force_back", false))):
			var back_bonus := 0.0
			var fa: Resource = from.get("abilities")
			if fa:
				back_bonus = float(fa.get("back_attack_bonus"))
			amount *= (float(weapon.get("back_attack_mult")) + back_bonus) * back_damage_mult
			hit["back"] = true
	# Bleed only on a hostile living defender: never attacker,
	# never same team, never teamless resource nodes (trees/rocks
	# were showing BLEED labels). Label parents to defender.
	var hostile: bool = from != null and is_instance_valid(from) and from != get_parent() and team != "" and str(hit.get("team", "")) != "" and str(hit.get("team", "")) != team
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
			se = load("res://addons/status_effects/status_effects.gd").new()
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
	if bool(hit.get("blast", false)):
		# Percent pipeline already includes armor reduction;
		# flat subtraction on top would double-count.
		amount = maxf(amount * blast_frac, 1.0) if amount > 0.0 else 0.0
	else:
		amount = maxf(amount - maxf(armor - float(hit.get("armor_pen", 0.0)), 0.0), 1.0) if amount > 0.0 else 0.0
	# The shield soaks first, then overheal, then health. The amount
	# reported is what got through to health. A fully soaked hit emits
	# damaged(0), which hit_feedback ignores: no flash, number, or
	# shove. It still resets the shield refill timer above.
	_since_damage = 0.0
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
	var soaked := minf(shield, amount)
	shield -= soaked
	decaying_shield = maxf(decaying_shield - soaked, 0.0)
	amount -= soaked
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
	shield = shield_max
	decaying_shield = 0.0

## The mode of this body's primary weapon (melee or projectile), or ""
## when it has no Attacker or no weapon. The resist cycle uses it to
## decide whether an incoming hit counters this body.
func _my_weapon_mode() -> String:
	var attacker: Node = get_parent().get_node_or_null("Attacker")
	if attacker == null or attacker.weapon == null:
		return ""
	return str(attacker.weapon.mode)
