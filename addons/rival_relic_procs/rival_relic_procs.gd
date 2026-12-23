extends RefCounted
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const ContactGate := preload(
	"res://addons/contact_gate/contact_gate.gd")
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
## Rival relic procs toolkit: plans plus dispatch.
## Rivals draft real relics from the player's pool; this
## owns what those relics DO on a rival body, at the same
## numbers the player's own procs use in main.gd (timed
## autos, hit procs, dash procs, kill procs, orbiting
## blades). The game owns bodies and match state and
## passes its world in as hooks (foe lists, stealth, VFX,
## blade factory, terrain, summons); this owns the
## schedule, the plan, and applying them, so a rival
## build is a build with teeth, not a stat drip. No
## reach into main or game data: owned relic ids arrive
## as an Array, hooks arrive as a Dictionary.

## Timed procs: id -> cooldown seconds, player parity.
## storm_crown is the Stormcaller Crown effect key.
const TIMED := {
	"storm_crown": 3.0,
	"auto_lance": 6.0,
	"auto_volley": 8.0,
	"auto_mend": 9.0,
	"cyclone_sigil": 10.0,
	"auto_snare": 10.0,
	"auto_mortar": 11.0,
	"auto_nova": 12.0,
	"gravity_vortex": 14.0,
	"auto_bigshot": 15.0,
}

## Relic id -> timed proc key, where they differ.
const TIMED_KEY := {"stormcallers_crown": "storm_crown"}

## Auto-level keys that are also timed proc ids: the
## passive alone arms the proc rival-side exactly as
## player _effect arms it (starfall volley/bigshot,
## mage nova). Drafting the same relic never doubles
## the timer, one clock per key either side.
const AUTO_TIMED := ["auto_volley", "auto_nova",
	"auto_bigshot"]

static func has(owned: Array, relic_id: String) -> bool:
	return relic_id in owned

## Overcharge doubles proc rate, mage inherent x1.4,
## same as the player autos toolkit.
static func proc_rate(owned: Array, arch: String = "") -> float:
	return (2.0 if has(owned, "proc_doubler") else 1.0) \
		* (1.4 if arch == "mage" else 1.0)

## Drafted relics plus auto-armed timed keys, deduped:
## tick_timers decrements per entry, so a duplicated
## id would tick twice per frame.
static func effective_owned(owned: Array, arch: String,
		level: int, hooks: Dictionary) -> Array:
	var out: Array = []
	for id in owned:
		if str(id) not in out:
			out.append(str(id))
	var cb := _hook(hooks, "auto_effect")
	if cb.is_valid():
		for key in AUTO_TIMED:
			if key not in out and float(cb.call(
					arch, level, key)) > 0.0:
				out.append(key)
	return out

## Revive Grace parity decision: healer L10 passive,
## once per run, same promise the player sheet makes.
## Main owns applying it before kill credit.
static func revive_grace_applies(arch: String, level: int,
		used: bool, effect: float) -> bool:
	return arch == "healer" and level >= 10 \
		and not used and effect > 0.0

## Advance one rival's timed proc clocks. timers maps proc
## key -> seconds left; missing keys start at full
## cooldown, so a fresh draft never fires instantly.
## Returns {timers, fired}: fired proc keys in TIMED
## order, each reset to its full cooldown. Inputs are
## never mutated.
static func tick_timers(owned: Array, timers: Dictionary,
		delta: float, arch: String = "") -> Dictionary:
	var out := timers
	var fired: Array = []
	var rate := proc_rate(owned, arch)
	for relic_id in owned:
		var key := str(TIMED_KEY.get(str(relic_id),
			str(relic_id)))
		if key not in TIMED:
			continue
		var left := float(out.get(key, TIMED[key])) \
			- delta * rate
		if left <= 0.0:
			left = float(TIMED[key])
			if key not in fired:
				fired.append(key)
		out[key] = left
	return {"timers": out, "fired": fired}

## Hit procs for one landed rival hit. Facts arrive as
## data: amount, crit, chain. Returns the plan the game
## applies: lifesteal heal, chain bounces, crit blast,
## slows, tempest strike, dash refresh. Chain hits never
## re-proc lifesteal or tempest (player parity: no
## recursive proc storms).
static func hit_plan(owned: Array, amount: float,
		crit: bool, chain: bool, tempest_hits: int) -> Dictionary:
	var plan := {
		"lifesteal": 0.0, "chain_bounces": 0,
		"crit_blast": false, "slow_seconds": 0.0,
		"tempest_strike": false, "tempest_hits": tempest_hits,
		"dash_refresh": false,
	}
	if amount <= 0.0:
		return plan
	if has(owned, "blood_pact") and not chain:
		plan["lifesteal"] = minf(amount * 0.10, 3.0)
	if has(owned, "static_core") and not chain:
		plan["chain_bounces"] = 4
	if crit and not chain and has(owned, "crit_explosion"):
		plan["crit_blast"] = true
	if not chain:
		if has(owned, "stormglass_lens"):
			plan["slow_seconds"] = maxf(
				float(plan["slow_seconds"]), 1.5)
		if crit and has(owned, "deadeye_lens"):
			plan["slow_seconds"] = maxf(
				float(plan["slow_seconds"]), 2.0)
		if crit and has(owned, "crit_cascade"):
			plan["dash_refresh"] = true
		if has(owned, "tempest_heart"):
			var hits := tempest_hits + 1
			plan["tempest_hits"] = hits
			plan["tempest_strike"] = hits % 5 == 0
	return plan

## Dash procs for one rival dash.
static func dash_plan(owned: Array) -> Dictionary:
	return {
		"nova": has(owned, "dash_nova"),
		"aegis_shield": 12.0 if has(owned, "dash_aegis") else 0.0,
		"trail": has(owned, "dash_trail"),
		"blink_strike": has(owned, "blink_strike"),
	}

## Kill procs for one rival kill credit.
## Crimson Aegis parity (Micheal 2026-12-20): person
## kills only (player/rival), never animals; 3 shield
## shaping, decaying at grant.
static func kill_plan(owned: Array,
		victim_person: bool = false) -> Dictionary:
	return {
		"dash_refresh": has(owned, "feather_step"),
		"heal": (2.0 if has(owned, "bloodrush") else 0.0)
			+ (5.0 if has(owned, "vampiric_swarm") else 0.0),
		"shield": 3.0 if victim_person
			and has(owned, "crimson_aegis") else 0.0,
		"summon_bat": has(owned, "vampiric_swarm"),
	}

## Orbiting Blade Storm: three blades, player parity.
static func orbital_blades(owned: Array) -> int:
	return 3 if has(owned, "orbiting_blades") else 0

## ---- Dispatch: applying the plans on rival bodies ----
## Extracted from main.gd (modular extraction, no
## behavior change): the game passes its world in as
## hooks and keeps only thin dispatch. Hooks:
##   foe_candidates(rival) -> Array of foe bodies
##     (disposition gating stays the game's call)
##   stealthed(body) -> bool (quiet VFX, hidden blades)
##   burst(at, color, amount, speed), ring(at, color, r)
##   make_blade() -> Node3D, parent: Node (blade owner)
##   orbit_speed / orbit_radius / orbit_height: floats
##   ground(dest) -> Vector3 (terrain snap for blink)
##   spawn_summon(at, team, owner)
## Missing hooks render inert, same safety contract as
## the other toolkits. Relic hits carry chain+relic, so
## they never break stealth and never re-proc.

static func _hook(hooks: Dictionary, key: String) -> Callable:
	var cb: Variant = hooks.get(key, Callable())
	return cb if cb is Callable else Callable()

static func _quiet(rival: Node3D, hooks: Dictionary) -> bool:
	var cb := _hook(hooks, "stealthed")
	return bool(cb.call(rival)) if cb.is_valid() else false

static func _burst(hooks: Dictionary, at: Vector3,
		color: Color, amount: int, speed: float) -> void:
	var cb := _hook(hooks, "burst")
	if cb.is_valid():
		cb.call(at, color, amount, speed)

## Chain lightning arc between two bodies. Hook is optional:
## a missing "arc" hook draws nothing and never breaks the chain.
static func _arc(hooks: Dictionary, from: Vector3,
		to: Vector3, color: Color) -> void:
	var cb := _hook(hooks, "arc")
	if cb.is_valid():
		cb.call(from, to, color)

static func _ring(hooks: Dictionary, at: Vector3,
		color: Color, radius: float) -> void:
	var cb := _hook(hooks, "ring")
	if cb.is_valid():
		cb.call(at, color, radius)

## Owned relic ids for one rival body; unknown or
## out-of-range bodies own nothing.
static func owned_for(rivals: Array, rival_relics: Array,
		rival: Node3D) -> Array:
	var i := rivals.find(rival)
	if i < 0 or i >= rival_relics.size():
		return []
	return rival_relics[i]

## Health node for any foe body: rivals expose
## health_node, the player body only has a Health child.
static func health_of(body: Node3D) -> Variant:
	var h: Variant = body.get("health_node")
	return h if h != null else body.get_node_or_null("Health")


## One relic hit from a rival onto a foe.
static func proc_hit(rival: Node3D, foe: Node3D,
		damage: float, kind: String, mode: String,
		extra: Dictionary = {}) -> void:
	var hit := {"damage": damage, "kind": kind, "mode": mode,
		"team": rival.health_node.team, "from": rival,
		"chain": true, "relic": true}
	hit.merge(extra)
	var foe_health: Variant = health_of(foe)
	if foe_health != null:
		foe_health.take_hit(hit)

## Foes inside radius of the rival, foe list via hook.
static func foes_in(rival: Node3D, radius: float,
		hooks: Dictionary) -> Array:
	var out: Array = []
	var cb := _hook(hooks, "foe_candidates")
	if not cb.is_valid():
		return out
	for foe in cb.call(rival):
		if foe.global_position.distance_to(
				rival.global_position) < radius:
			out.append(foe)
	return out

static func _foes(rival: Node3D, hooks: Dictionary) -> Array:
	var cb := _hook(hooks, "foe_candidates")
	return cb.call(rival) if cb.is_valid() else []

## Advance every rival's orbital blades and timed procs.
## Auto-armed keys (volley/nova/bigshot), Fan of
## Knives, and the bomber fire trail ride here too:
## passives with clocks, same numbers as the player.
static func tick_all(rivals: Array, rival_relics: Array,
		delta: float, hooks: Dictionary) -> void:
	for i in rivals.size():
		var rival: Node3D = rivals[i]
		if not is_instance_valid(rival) \
				or bool(rival.get_meta(
					"arena_bystander", false)):
			continue
		var owned: Array = rival_relics[i] if i < rival_relics.size() else []
		tick_orbitals(rival, owned, delta, hooks)
		if not rival.alive:
			continue
		var arch := str(rival.get_meta("archetype", ""))
		var level := int(rival.get_meta("level", 1))
		_tick_fan(rival, arch, level, delta, hooks)
		_tick_fire_trail(rival, arch, level, hooks)
		var eff_key := [hash(owned), arch, level]
		var effective: Array
		if rival.get_meta("effective_owned_key", []) == eff_key:
			effective = rival.get_meta("effective_owned", [])
		else:
			effective = effective_owned(owned, arch, level, hooks)
			rival.set_meta("effective_owned_key", eff_key)
			rival.set_meta("effective_owned", effective)
		if effective.is_empty():
			continue
		var tick: Dictionary = tick_timers(
			effective, rival.get_meta("relic_timers", {}),
			delta, arch)
		rival.set_meta("relic_timers", tick["timers"])
		for key in tick["fired"]:
			fire_timed(rival, str(key), hooks)

## Fan of Knives parity: climber L10, 14 slash to
## non-vermin foes in 8m every 30s, chain, no relic
## flag (stealth interaction matches the player fan).
static func _tick_fan(rival: Node3D, arch: String,
		level: int, delta: float, hooks: Dictionary) -> void:
	var cb := _hook(hooks, "auto_effect")
	if arch != "climber" or not cb.is_valid() \
			or float(cb.call(arch, level,
				"fan_of_knives")) <= 0.0:
		return
	var left := float(rival.get_meta("fan_left", 30.0)) - delta
	if left > 0.0:
		rival.set_meta("fan_left", left)
		return
	rival.set_meta("fan_left", 30.0)
	var disp_cb := _hook(hooks, "disposition")
	var team := "player" if disp_cb.is_valid() \
		and str(disp_cb.call(rival)) == "friendly" \
		else "rival"
	for foe in foes_in(rival, 8.0, hooks):
		if str(foe.get("kind")) in ["rat", "rabbit", "fawn", "stag"]:
			continue
		var foe_health: Variant = health_of(foe)
		if foe_health != null:
			foe_health.take_hit({"damage": 14.0,
				"kind": "slash", "mode": "projectile",
				"team": team, "from": rival,
				"chain": true})
	_ring(hooks, rival.global_position + Vector3(0, 1.0, 0),
		Color(1.0, 0.85, 0.4), 8.0)
	_burst(hooks, rival.global_position + Vector3(0, 1.2, 0),
		Color(1.0, 0.85, 0.4), 40, 8.0)

## Fire trail parity: rocket window drops fire zones
## on the floor every 0.15s of game clock, radius and
## burn both scale with the passive (DETAIL promise;
## player burn was flat, fixed in main same round).
## Zones carry owner_body so the tick burns the
## owner's foes for the owner's side, never the
## player's by default.
static func _tick_fire_trail(rival: Node3D, arch: String,
		level: int, hooks: Dictionary) -> void:
	if arch != "bomber":
		return
	if float(rival.get_meta("rocket_until", 0.0)) \
			<= GameClock.now():
		return
	if not rival.is_on_floor():
		return
	if float(rival.get_meta("fire_trail_next", 0.0)) \
			> GameClock.now():
		return
	rival.set_meta("fire_trail_next", GameClock.now() + 0.15)
	var cb := _hook(hooks, "auto_effect")
	var effect := float(cb.call(arch, level, "fire_trail")) \
		if cb.is_valid() else 0.0
	var add := _hook(hooks, "add_zone")
	if add.is_valid():
		add.call({"pos": rival.global_position,
			"left": 3.0,
			"radius": 1.2 * (1.0 + effect),
			"burn_mult": 1.0 + effect,
			"kind": "fire", "owner_body": rival})

## One timed proc firing on a rival body.
static func fire_timed(rival: Node3D, key: String,
		hooks: Dictionary) -> void:
	if not rival.alive:
		return # procs never revive a corpse (auto_mend)
	var quiet := _quiet(rival, hooks)
	match key:
		"storm_crown", "auto_bigshot", "auto_mortar":
			var radius := 15.0 if key == "storm_crown" \
				else 24.0 if key == "auto_bigshot" else 22.0
			var toughest: Node3D = null
			for foe in foes_in(rival, radius, hooks):
				var foe_hp := float(health_of(foe).health) \
					if health_of(foe) != null else 0.0
				var tough_hp := float(health_of(toughest).health) \
					if toughest != null and health_of(toughest) != null else -1.0
				if toughest == null or foe_hp > tough_hp:
					toughest = foe
			if toughest == null:
				return
			if key == "auto_mortar":
				for foe in _foes(rival, hooks):
					if foe.global_position.distance_to(
							toughest.global_position) < 4.5:
						proc_hit(rival, foe, 26.0,
							"blunt", "melee", {"blast": true})
			else:
				proc_hit(rival, toughest,
					18.0 if key == "storm_crown" else 45.0,
					"pierce", "projectile")
			if not quiet:
				_burst(hooks, toughest.global_position
					+ Vector3(0, 2.0, 0),
					Color(0.7, 0.85, 1.0), 40, 8.0)
		"auto_nova", "cyclone_sigil":
			var radius := 7.0 if key == "auto_nova" else 9.0
			for foe in foes_in(rival, radius, hooks):
				var extra := {}
				if key == "cyclone_sigil":
					var to_foe: Vector3 = foe.global_position \
						- rival.global_position
					extra = {"knockback": 6.0,
						"direction": to_foe.normalized()}
				proc_hit(rival, foe,
					22.0 if key == "auto_nova" else 12.0,
					"blunt", "melee", extra)
			if not quiet:
				_ring(hooks, rival.global_position
					+ Vector3(0, 0.5, 0),
					Color(1.0, 0.55, 0.2), radius)
		"auto_volley":
			for foe in foes_in(rival, 16.0, hooks):
				proc_hit(rival, foe, 10.0,
					"pierce", "projectile")
				if not quiet:
					_burst(hooks, foe.global_position
						+ Vector3(0, 1.5, 0),
						Color(0.95, 0.9, 0.4), 16, 6.0)
		"auto_lance":
			var nearest: Node3D = null
			for foe in foes_in(rival, 18.0, hooks):
				if nearest == null or foe.global_position.distance_to(
						rival.global_position) \
						< nearest.global_position.distance_to(
							rival.global_position):
					nearest = foe
			if nearest != null:
				proc_hit(rival, nearest, 20.0,
					"pierce", "projectile")
				if not quiet:
					_burst(hooks, nearest.global_position
						+ Vector3(0, 1.5, 0),
						Color(1.0, 0.9, 0.55), 24, 8.0)
		"auto_mend":
			if rival.health_node.health < rival.health_node.max_health:
				rival.health_node.health = minf(
					rival.health_node.max_health,
					rival.health_node.health
						+ rival.health_node.max_health * 0.04)
			else:
				rival.health_node.grant_bubble(8.0, "auto_mend")
			if not quiet:
				_burst(hooks, rival.global_position
					+ Vector3(0, 1.2, 0),
					Color(0.4, 1.0, 0.55), 14, 3.0)
			rival.refresh_label()
		"auto_snare":
			for foe in foes_in(rival, 12.0, hooks):
				SlowToolkit.apply(foe, 2.5, 0.5)
			if not quiet:
				_ring(hooks, rival.global_position
					+ Vector3(0, 0.4, 0),
					Color(0.55, 0.9, 0.6), 8.0)
		"gravity_vortex":
			for foe in foes_in(rival, 18.0, hooks):
				# Pull landing resolves footprint and
				# terrain (round eighty): raw move_toward
				# dragged foes through walls/slopes.
				var pull: Vector3 = foe.global_position.move_toward(
					rival.global_position, 6.0)
				var anchors_hook := _hook(hooks,
					"structure_anchors")
				if anchors_hook.is_valid():
					pull = BlinkToolkit.resolve(
						foe.global_position, pull,
						anchors_hook.call(), false)
				var ground := _hook(hooks, "ground")
				if ground.is_valid():
					pull.y = maxf(foe.global_position.y,
						ground.call(pull).y)
				# Tween the pull so foes slide in instead of snapping.
				var pull_tween: Tween = foe.create_tween()
				pull_tween.tween_property(foe, "global_position",
					pull, 0.35).set_trans(Tween.TRANS_QUAD) \
					.set_ease(Tween.EASE_OUT)
			if not quiet:
				_ring(hooks, rival.global_position
					+ Vector3(0, 0.5, 0),
					Color(0.7, 0.5, 1.0), 10.0)

static func free_blades(rival: Node3D) -> void:
	for blade in rival.get_meta("relic_blades", []):
		if is_instance_valid(blade):
			if blade.get_parent() != null:
				blade.get_parent().remove_child(blade)
			blade.free()
	rival.set_meta("relic_blades", [])

## Orbiting Blade Storm on a rival: three real blades at
## the player's orbit, shredding contact foes. Blades
## never shoot (Micheal 2026-12-21 11:34), either side.
## Blades hide with stealth and free on death or relic
## loss.
static func tick_orbitals(rival: Node3D, owned: Array,
		delta: float, hooks: Dictionary) -> void:
	var want := orbital_blades(owned) if rival.alive else 0
	var blades: Array = rival.get_meta("relic_blades", [])
	if want == 0 and blades.is_empty():
		return
	blades = blades.filter(func(b: Variant) -> bool:
		return is_instance_valid(b))
	var parent: Variant = hooks.get("parent", null)
	var make_blade := _hook(hooks, "make_blade")
	while blades.size() < want:
		if parent == null or not make_blade.is_valid():
			break
		var blade: Node3D = make_blade.call()
		blade.set_meta("transition_transient", true)
		parent.add_child(blade)
		blades.append(blade)
	while blades.size() > want:
		blades.pop_back().queue_free()
	rival.set_meta("relic_blades", blades)
	if blades.is_empty():
		return
	var orbit_speed := float(hooks.get("orbit_speed", 3.2))
	var orbit_radius := float(hooks.get("orbit_radius", 2.0))
	var orbit_height := float(hooks.get("orbit_height", 1.2))
	var t := GameClock.now()
	var orbital_foes := _foes(rival, hooks)
	var contact_gate: Dictionary = rival.get_meta(
		"relic_contact_gate", {})
	rival.set_meta("relic_contact_gate", contact_gate)
	ContactGate.advance(contact_gate, delta)
	for i in blades.size():
		var angle := t * orbit_speed \
			+ TAU * float(i) / float(blades.size())
		blades[i].global_position = rival.global_position \
			+ Vector3(cos(angle) * orbit_radius,
				orbit_height, sin(angle) * orbit_radius)
		blades[i].rotation = Vector3(0, -angle, t * 9.0)
		blades[i].visible = not _quiet(rival, hooks)
		for foe in orbital_foes:
			if foe.global_position.distance_to(
					blades[i].global_position) < 2.0 \
					and ContactGate.try_hit(contact_gate,
						foe.get_instance_id(),
						ContactGate.ORBITAL_INTERVAL):
				proc_hit(rival, foe, 6.0, "slash", "melee")

## Dash procs when a rival's motor dashes.
static func on_dashed(rival: Node3D, owned: Array,
		started: bool, run_over: bool,
		hooks: Dictionary) -> void:
	if not rival.alive or not started or run_over:
		return
	var plan := dash_plan(owned)
	var quiet := _quiet(rival, hooks)
	if bool(plan["nova"]):
		for foe in foes_in(rival, 7.5, hooks):
			proc_hit(rival, foe, 14.0, "blunt", "melee")
		if not quiet:
			_ring(hooks, rival.global_position
				+ Vector3(0, 0.4, 0),
				Color(0.5, 0.9, 1.0), 5.0)
	if float(plan["aegis_shield"]) > 0.0:
		rival.health_node.grant_bubble(float(plan["aegis_shield"]), "dash_aegis")
		rival.refresh_label()
	if bool(plan["trail"]):
		for foe in foes_in(rival, 6.0, hooks):
			SlowToolkit.apply(foe, 2.0, 0.5)
			proc_hit(rival, foe, 8.0, "slash", "melee")
		if not quiet:
			_ring(hooks, rival.global_position
				+ Vector3(0, 0.4, 0),
				Color(0.65, 0.5, 1.0), 4.0)
	if bool(plan["blink_strike"]):
		# Blink Strike targets persons only (Micheal
		# 2026-12-20): creatures carry kind, player and
		# rivals do not. Never blink behind a bat.
		var nearest: Node3D = null
		# Character facing, not camera (round
		# seventy-five). Rival bodies carry a facing
		# vector from the motor, never facing_yaw;
		# reading the missing property errored live.
		var rival_facing := Vector3(0, 0, -1)
		var facing_value: Variant = rival.get("facing")
		if facing_value is Vector3 \
				and Vector3(facing_value).length() > 0.01:
			rival_facing = Vector3(facing_value)
			rival_facing.y = 0.0
			rival_facing = rival_facing.normalized()
		for foe in foes_in(rival, 16.0, hooks):
			var foe_kind: Variant = foe.get("kind")
			if foe_kind != null and str(foe_kind) != "":
				continue
			var to_foe: Vector3 = foe.global_position \
				- rival.global_position
			to_foe.y = 0.0
			if to_foe.length() < 0.01 \
					or rival_facing.dot(to_foe.normalized()) <= 0.5:
				continue
			if nearest == null or foe.global_position.distance_to(
					rival.global_position) \
					< nearest.global_position.distance_to(
						rival.global_position):
				nearest = foe
		if nearest != null:
			var away: Vector3 = rival.global_position \
				- nearest.global_position
			away.y = 0.0
			if away.length() > 0.1:
				var dest: Vector3 = nearest.global_position \
					+ away.normalized() * 1.5
				var anchors_hook := _hook(hooks,
					"structure_anchors")
				if anchors_hook.is_valid():
					dest = BlinkToolkit.resolve(
						rival.global_position, dest,
						anchors_hook.call(), false)
				var ground := _hook(hooks, "ground")
				rival.global_position = ground.call(dest) \
					if ground.is_valid() else dest
		# Next attack always crits: crit chance pinned until
		# the first landed hit spends it (hit procs restore).
		if rival.abilities:
			rival.set_meta("blink_crit_ready", true)
			rival.set_meta("blink_crit_prev",
				float(rival.abilities.crit_chance))
			rival.abilities.crit_chance = 1.0

## Hit procs for one landed rival hit.
static func hit_procs(rival: Node3D, owned: Array,
		body: Node3D, amount: float, hit: Dictionary,
		hooks: Dictionary) -> void:
	if owned.is_empty() or amount <= 0.0:
		return
	if bool(rival.get_meta("blink_crit_ready", false)):
		rival.set_meta("blink_crit_ready", false)
		if rival.abilities:
			rival.abilities.crit_chance = float(
				rival.get_meta("blink_crit_prev", 0.05))
	var plan := hit_plan(owned, amount,
		bool(hit.get("crit", false)), bool(hit.get("chain", false)),
		int(rival.get_meta("tempest_hits", 0)))
	rival.set_meta("tempest_hits", int(plan["tempest_hits"]))
	if float(plan["lifesteal"]) > 0.0 and rival.alive:
		rival.health_node.health = minf(rival.health_node.max_health,
			rival.health_node.health + float(plan["lifesteal"]))
		rival.refresh_label()
	if int(plan["chain_bounces"]) > 0:
		var from_body: Node3D = body
		var hit_set := [body]
		for bounce in int(plan["chain_bounces"]):
			var next_foe: Node3D = null
			for foe in _foes(rival, hooks):
				if foe not in hit_set and foe.global_position.distance_to(
						from_body.global_position) < 8.0:
					next_foe = foe
					break
			if next_foe == null:
				break
			hit_set.append(next_foe)
			proc_hit(rival, next_foe, 8.0 - bounce,
				"pierce", "projectile")
			if not _quiet(rival, hooks):
				_arc(hooks, from_body.global_position
					+ Vector3(0, 1.2, 0),
					next_foe.global_position
					+ Vector3(0, 1.2, 0),
					Color(0.7, 0.85, 1.0))
			from_body = next_foe
	if bool(plan["crit_blast"]):
		for foe in _foes(rival, hooks):
			if foe != body and foe.global_position.distance_to(
					body.global_position) < 6.0:
				proc_hit(rival, foe, 16.0, "blunt", "melee")
		if not _quiet(rival, hooks):
			_ring(hooks, body.global_position
				+ Vector3(0, 0.5, 0),
				Color(1.0, 0.8, 0.3), 6.0)
	if float(plan["slow_seconds"]) > 0.0:
		SlowToolkit.apply(body, float(plan["slow_seconds"]), 0.5)
	if bool(plan["tempest_strike"]):
		proc_hit(rival, body, 16.0, "pierce", "projectile")
		if not _quiet(rival, hooks):
			_burst(hooks, body.global_position
				+ Vector3(0, 2.0, 0),
				Color(0.7, 0.85, 1.0), 28, 8.0)
	if bool(plan["dash_refresh"]):
		rival._dash_cd = 0.0

## Kill procs for one rival kill credit.
static func kill(killer: Node3D, at: Vector3,
		rivals: Array, rival_relics: Array,
		hooks: Dictionary,
		victim_person: bool = false) -> void:
	if killer == null or not is_instance_valid(killer) \
			or killer not in rivals or not killer.alive:
		return
	var plan := kill_plan(owned_for(rivals, rival_relics, killer),
		victim_person)
	if bool(plan["dash_refresh"]):
		killer._dash_cd = 0.0
	if float(plan["heal"]) > 0.0:
		killer.health_node.health = minf(
			killer.health_node.max_health,
			killer.health_node.health + float(plan["heal"]))
	if float(plan["shield"]) > 0.0:
		if killer.health_node.has_method("grant_decaying_bubble"):
			killer.health_node.grant_decaying_bubble(
				float(plan["shield"]))
		else:
			killer.health_node.grant_bubble(float(plan["shield"]), "crimson_aegis")
	if float(plan["heal"]) > 0.0 or float(plan["shield"]) > 0.0:
		killer.refresh_label()
	if bool(plan["summon_bat"]):
		var summon := _hook(hooks, "spawn_summon")
		if summon.is_valid():
			summon.call(at, killer.health_node.team, killer)
