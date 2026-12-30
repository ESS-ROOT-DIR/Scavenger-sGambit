extends RefCounted
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const ContactGate := preload(
	"res://addons/contact_gate/contact_gate.gd")
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")
const CompanionsKit := preload(
	"res://addons/companions/companions.gd")
## Orby period pinned equal to the game
## companions adapter ORBY_SHOT_PERIOD;
## no reach into game data from here.
const ORBY_SHOT_PERIOD := 0.8

static var _companions_kit: RefCounted

static func _companions() -> RefCounted:
	if _companions_kit == null:
		_companions_kit = CompanionsKit.new()
	return _companions_kit
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
## Player autos/orbitals toolkit: dispatch for the
## player's timed relic autos, Stormcaller Crown,
## Orbiting Blade Storm plus companion familiar, and
## Zephyr's Fan of Knives auto. Extracted from main.gd
## (modular extraction, no behavior change): the game
## owns the player body, match state, effect totals,
## foe gating, VFX, sound, and node factories, and
## passes them in as a state dictionary plus hooks;
## this owns the schedule and applying every proc at
## the exact shipped numbers. No reach into main or
## game data.
##
## State (mutated in place, caller syncs floats back):
##   orbitals / pending_hits: Arrays (shared refs)
##   auto_timers: Dictionary (shared ref)
##   orbital_shot / orb_recoil / storm_timer / shake:
##     floats
##   companion / fan_unlocked / started / run_over:
##     bools
##   cdr_mult: float duration multiplier (Swift Boots
##     0.9, default 1.0): every timed relic/ability
##     timer here ticks at 1/cdr_mult rate, so periods
##     land at exactly duration x cdr_mult.
##   class_id: String, cam_yaw / max_health: floats
##   player_health: Node with health + grant_bubble()
## Hooks:
##   effect(name) -> float,
##   behavior(relic_id) -> Dictionary (scoped: level
##   behavior belongs to that relic only, never global)
##   foe_candidates(player) -> Array of foe bodies
##   stealthed() -> bool, set_suppress_relic_vfx(bool)
##   burst(at, color, amount, speed), ring(at, color, r)
##   make_blade() -> Node3D, make_familiar() -> Node3D
##   parent: Node (orbital/tracer owner)
##   orbit_speed / orbit_radius / orbit_height: floats
##   heal_player(amount), play(name), play_at(name, at)
## Missing hooks render inert, same safety contract as
## the other toolkits. Relic hits carry chain+relic, so
## they never break stealth and never re-proc; the Fan
## of Knives hit keeps its shipped no-relic shape.

static var _tracer_mesh: CylinderMesh
static func _shared_tracer_mesh() -> CylinderMesh:
	if _tracer_mesh == null:
		_tracer_mesh = CylinderMesh.new()
		_tracer_mesh.top_radius = 0.035
		_tracer_mesh.bottom_radius = 0.035
		_tracer_mesh.height = 1.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.9, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.85, 1.0)
		_tracer_mesh.material = mat
	return _tracer_mesh

static func _hook(hooks: Dictionary, key: String) -> Callable:
	var cb: Variant = hooks.get(key, Callable())
	return cb if cb is Callable else Callable()

static func _effect(hooks: Dictionary, name: String) -> float:
	var cb := _hook(hooks, "effect")
	return float(cb.call(name)) if cb.is_valid() else 0.0

static func _behavior(hooks: Dictionary,
		relic_id: String) -> Dictionary:
	var cb := _hook(hooks, "behavior")
	if cb.is_valid():
		return cb.call(relic_id)
	return {"extra_blades": 0, "proc_mult": 1.0,
		"radius_mult": 1.0, "heal_cap_mult": 1.0}

static func _foes(player: Node3D, hooks: Dictionary) -> Array:
	var cb := _hook(hooks, "foe_candidates")
	if not cb.is_valid():
		return []
	# Every player auto reads this list: companions,
	# relics, Fan, orbitals. None may start on a
	# neutral or friendly rival (Micheal 07:39-07:40).
	var out: Array = []
	for foe in cb.call(player):
		if auto_may_hit(foe, hooks):
			out.append(foe)
	return out

## Auto disposition law (Micheal 2026-12-21
## 07:39-07:40): autos, companions, and relics never
## start on neutral or friendly rivals. Enemy and
## nemesis rivals plus creatures (bats included) are
## fair. A neutral counts only once provoked by
## Micheal's own direct hit; friendly never.
static func auto_may_hit(foe: Node3D,
		hooks: Dictionary) -> bool:
	var is_rival: bool = foe.get("rival_name") != null \
		or foe.has_meta("rival_name")
	if not is_rival:
		return true
	var cb := _hook(hooks, "disposition")
	var disp := str(cb.call(foe)) if cb.is_valid() \
		else str(foe.get_meta("disposition", "enemy"))
	if disp in ["enemy", "nemesis"]:
		return true
	if disp != "neutral":
		return false
	var provoked := _hook(hooks, "provoked")
	if provoked.is_valid():
		return bool(provoked.call(foe))
	return bool(foe.get_meta("neutral_provoked", false))

static func _stealthed(hooks: Dictionary) -> bool:
	var cb := _hook(hooks, "stealthed")
	return bool(cb.call()) if cb.is_valid() else false

static func _burst(hooks: Dictionary, at: Vector3,
		color: Color, amount: int, speed: float) -> void:
	var cb := _hook(hooks, "burst")
	if cb.is_valid():
		cb.call(at, color, amount, speed)

static func _ring(hooks: Dictionary, at: Vector3,
		color: Color, radius: float) -> void:
	var cb := _hook(hooks, "ring")
	if cb.is_valid():
		cb.call(at, color, radius)

static func _play(hooks: Dictionary, name: String) -> void:
	var cb := _hook(hooks, "play")
	if cb.is_valid():
		cb.call(name)

static func _play_at(hooks: Dictionary, name: String,
		at: Vector3) -> void:
	var cb := _hook(hooks, "play_at")
	if cb.is_valid():
		cb.call(name, at)

## One relic hit from the player onto a foe.
static func proc_hit(player: Node3D, foe: Node3D,
		damage: float, kind: String, mode: String,
		extra: Dictionary = {}) -> void:
	var hit := {"damage": damage, "kind": kind, "mode": mode,
		"team": "player", "from": player,
		"chain": true, "relic": true}
	hit.merge(extra)
	foe.health_node.take_hit(hit)

## Orbital identity rides metadata, never node
## names (round one hundred fifty-three): a rival
## Pip owns the sibling name Pip, so the player
## Pip uniquified to Pip2 and the old name check
## inserted a new Pip every tick, popping one
## sword per tick until four Pips orbited Atlas.
## Body markers adopt pre-fix nodes in place.
static func _familiar_kind(node: Variant) -> String:
	if not is_instance_valid(node):
		return ""
	var kind := str(node.get_meta(
		"companion_kind", ""))
	if kind in ["orby", "pet", "sprite"]:
		return kind
	if node.get_node_or_null("PipLeg") != null:
		return "pet"
	if node.get_node_or_null("OrbyIris") != null:
		return "orby"
	if node.get_node_or_null("WispSmoke") != null:
		return "sprite"
	if str(node.name) in ["Orby", "Pip", "Wisp"]:
		return {"Orby": "orby", "Pip": "pet",
			"Wisp": "sprite"}[str(node.name)]
	return ""

static func _is_blade(node: Variant) -> bool:
	if not is_instance_valid(node):
		return false
	if bool(node.get_meta("orbital_blade", false)):
		return true
	return _familiar_kind(node) == ""

## Advance orbitals, the Fan of Knives auto, every
## timed auto, and the Stormcaller Crown one tick.
static func tick(player: Node3D, state: Dictionary,
		hooks: Dictionary, delta: float) -> void:
	if player == null:
		return
	var orbitals: Array = state.get("orbitals", [])
	var pending_hits: Array = state.get("pending_hits", [])
	var auto_timers: Dictionary = state.get("auto_timers", {})
	var contact_gate: Dictionary = state.get(
		"contact_gate", {})
	state["contact_gate"] = contact_gate
	ContactGate.advance(contact_gate, delta)
	var companion := bool(state.get("companion", false))
	# Trio (Micheal 07:47): only Orby deals damage.
	# Pet stuns, sprite mends, neither shoots nor
	# contact-hits. Blades keep their own contact.
	var companion_damage := companion and \
		str(state.get("companion_kind", "orby")) == "orby"
	var cdr_mult := float(state.get("cdr_mult", 1.0))
	if cdr_mult <= 0.0:
		cdr_mult = 1.0
	var parent: Variant = hooks.get("parent", null)
	var want_blades := int(_effect(hooks, "orbitals")) \
		+ (int(_behavior(hooks, "orbiting_blades")["extra_blades"]) \
			if _effect(hooks, "orbitals") > 0.0 else 0)
	var companion_kind: String = _companions().valid_kind(
		str(state.get("companion_kind", "orby")))
	# Reconcile by identity: exactly one familiar
	# of the picked kind plus exactly want_blades
	# swords. Wrong-kind, duplicate, and downed
	# familiars free; swords never pop to make
	# room for a familiar, and a familiar never
	# stays behind orbiting as a blade.
	var familiar: Node3D = null
	var blades: Array = []
	for orb in orbitals.duplicate():
		if not is_instance_valid(orb):
			continue
		var kind := _familiar_kind(orb)
		if kind != "":
			if companion and kind == companion_kind \
					and familiar == null:
				familiar = orb
				familiar.set_meta(
					"player_familiar", true)
				familiar.set_meta(
					"companion_kind", kind)
			else:
				orb.queue_free()
		elif _is_blade(orb):
			orb.set_meta("orbital_blade", true)
			blades.append(orb)
		else:
			orb.queue_free()
	if companion and familiar == null and parent != null:
		var make_fam := _hook(hooks, "make_familiar")
		if make_fam.is_valid():
			var fam: Node3D = make_fam.call()
			if fam != null:
				fam.set_meta("player_familiar", true)
				fam.set_meta("companion_kind",
					companion_kind)
				parent.add_child(fam)
				familiar = fam
	while blades.size() < want_blades:
		if parent == null:
			break
		var make := _hook(hooks, "make_blade")
		if not make.is_valid():
			break
		var orb: Node3D = make.call()
		if orb == null:
			break
		orb.set_meta("orbital_blade", true)
		parent.add_child(orb)
		blades.append(orb)
	while blades.size() > want_blades:
		blades.pop_back().queue_free()
	orbitals.clear()
	if familiar != null:
		orbitals.append(familiar)
	orbitals.append_array(blades)
	# Fan of Knives auto (Zephyr skill/effect): 14 pierce
	# to non-vermin foes in 8m every 30s, no relic flag.
	if str(state.get("class_id", "")) == "climber" \
			and bool(state.get("fan_unlocked", false)) \
			and bool(state.get("started", false)) \
			and not bool(state.get("run_over", false)):
		var fan: float = float(player.get_meta("fan_left", 30.0)) - delta / cdr_mult
		if fan <= 0.0:
			player.set_meta("fan_left", 30.0)
			for foe in _foes(player, hooks):
				if foe.get("kind") not in ["rat", "rabbit",
						"fawn", "stag"] \
						and foe.global_position.distance_to(
							player.global_position) < 8.0:
					foe.health_node.take_hit({"damage": 14.0,
						"kind": "slash", "mode": "projectile",
						"team": "player", "from": player,
						"chain": true})
			_ring(hooks, player.global_position + Vector3(0, 1.0, 0),
				Color(1.0, 0.85, 0.4), 8.0)
			_burst(hooks, player.global_position + Vector3(0, 1.2, 0),
				Color(1.0, 0.85, 0.4), 40, 8.0)
		else:
			player.set_meta("fan_left", fan)
	# Orby's shot: 9 pierce every 0.8s at the first
	# foe in 8m. Orby targets enemy/nemesis rivals
	# and creatures, bats included, never neutral or
	# friendly rivals (Micheal 2026-12-21 07:39),
	# unless owner stealthed (main holds autos then).
	# The spectral blades never shoot (Micheal
	# 2026-12-21 11:34): Orbiting Blade Storm circles
	# and shreds on contact, that is the whole relic.
	# The shot rode the shared orbitals array and the
	# blades inherited it; Pip and Wisp inherited it
	# too. Only Orby deals companion damage.
	var orbital_shot := float(state.get("orbital_shot", 0.0)) \
		- delta / cdr_mult * (2.0 if _effect(hooks, "proc_doubler") > 0.0 \
			else 1.0)
	var orb_recoil := float(state.get("orb_recoil", 0.0))
	if companion_damage and orbital_shot <= 0.0:
		# Orby shoots 20% faster (Micheal 07:58):
		# 0.8s period.
		orbital_shot = ORBY_SHOT_PERIOD
		for foe in _foes(player, hooks):
			if foe.global_position.distance_to(
					player.global_position) < 8.0:
				proc_hit(player, foe, 9.0, "pierce", "projectile")
				orb_recoil = 1.0
				if parent != null:
					var tracer := MeshInstance3D.new()
					tracer.mesh = _shared_tracer_mesh()
					parent.add_child(tracer)
					tracer.global_position = \
						orbitals[0].global_position \
						if not orbitals.is_empty() \
						else player.global_position + Vector3(0, 2, 0)
					tracer.visible = not _stealthed(hooks)
					# The entry names its shooter
					# (round one hundred forty-three):
					# the beam render anchors there,
					# never at orbitals[0] by default.
					pending_hits.append({"left": 0.45,
						"damage": 0.0, "tracer": tracer,
						"target": foe,
						"from_node": orbitals[0] \
							if not orbitals.is_empty() \
							else player,
						"from_pos":
							tracer.global_position})
				_play(hooks, "shoot")
				break
	state["orbital_shot"] = orbital_shot
	# Familiar hovers over the shoulder and recoils when
	# it shoots; blades share one orbit speed/radius with
	# even spacing, blade index excluding the familiar.
	var t := GameClock.now()
	var cam_yaw := float(state.get("cam_yaw", 0.0))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	orb_recoil = maxf(orb_recoil - delta * 5.0, 0.0)
	state["orb_recoil"] = orb_recoil
	var orbit_speed := float(hooks.get("orbit_speed", 3.2))
	var orbit_radius := float(hooks.get("orbit_radius", 2.0))
	var orbit_height := float(hooks.get("orbit_height", 1.2))
	for i in orbitals.size():
		if i == 0 and companion:
			# Pip ground, Wheatley float, Wisp circles
			# (Micheal 2026-12-21 08:24 EST). Pip
			# ground-follows terrain at his own xz,
			# upright yaw only, never dragged or
			# toppled (Micheal 09:59 EST).
			var kind := str(state.get(
				"companion_kind", "orby"))
			if kind == "pet":
				var target: Vector3 = \
					player.global_position \
					+ _companions().follow_offset(
						kind, t, right, back,
						orb_recoil)
				var ground_hook := _hook(hooks,
					"ground_height")
				# Stride phase rides distance traveled
				# so legs match ground speed, no
				# skating. pet_step bob reads t*9.
				var phase := float(state.get(
					"pet_phase", 0.0))
				var probe: Dictionary = \
					_companions().pet_step(
						orbitals[i].global_position,
						target, 0.0, delta,
						phase / 9.0)
				var gy: float = \
					float(ground_hook.call(
						probe["pos"].x,
						probe["pos"].z)) \
					if ground_hook.is_valid() \
					else player.global_position.y
				var stepped: Dictionary = \
					_companions().pet_step(
						orbitals[i].global_position,
						target, gy, delta,
						phase / 9.0)
				var traveled: float = Vector2(
					stepped["pos"].x
					- orbitals[i].global_position.x,
					stepped["pos"].z
					- orbitals[i].global_position.z) \
					.length()
				phase += traveled * 4.5
				state["pet_phase"] = phase
				orbitals[i].global_position = \
					stepped["pos"]
				var yaw := float(state.get(
					"pet_yaw", stepped["yaw"]))
				if bool(stepped["moving"]):
					yaw = lerp_angle(yaw,
						float(stepped["yaw"]),
						clampf(delta * 10.0,
							0.0, 1.0))
				state["pet_yaw"] = yaw
				orbitals[i].rotation = \
					Vector3(0, yaw, 0)
				var frac := float(
					stepped["speed_frac"])
				for part in orbitals[i].get_children():
					if part.name == "PipLeg":
						part.rotation.x = sin(
							phase + float(
								part.get_meta(
									"phase", 0.0))) \
							* 0.55 * frac
					elif part.name == "PipTail":
						part.rotation.z = sin(
							t * 6.0) * 0.35
			else:
				orbitals[i].global_position = \
					player.global_position \
					+ _companions().follow_offset(
						kind, t, right, back,
						orb_recoil)
			orbitals[i].scale = Vector3.ONE \
				* (1.0 + orb_recoil * 0.5)
			var blink: float = _companions().blink_amount(t)
			for lid_name in ["OrbyLidTop",
					"OrbyLidBottom"]:
				var lid: Node3D = orbitals[i].get_node_or_null(lid_name)
				if lid:
					var sgn := 1.0 if lid_name \
						== "OrbyLidTop" else -1.0
					lid.position.y = sgn * lerpf(
						0.13, 0.035, blink)
					lid.scale.y = lerpf(0.28, 0.85, blink)
		else:
			var blade_i := i - (1 if companion else 0)
			var blade_n := maxi(orbitals.size() \
				- (1 if companion else 0), 1)
			var angle := t * orbit_speed \
				+ TAU * float(blade_i) / float(blade_n)
			orbitals[i].global_position = player.global_position \
				+ Vector3(cos(angle) * orbit_radius,
					orbit_height, sin(angle) * orbit_radius)
			orbitals[i].rotation = Vector3(0, -angle, t * 9.0)
		if i == 0 and companion and not companion_damage:
			continue
		for foe in _foes(player, hooks):
			if foe.global_position.distance_to(
					orbitals[i].global_position) < 2.0 \
					and ContactGate.try_hit(contact_gate,
						foe.get_instance_id(),
						ContactGate.CONTACT_INTERVAL):
				proc_hit(player, foe, 6.0, "slash", "melee")
	# Timed autos: relic VFX hides while stealthed, the
	# hits and sounds do not.
	var suppress := _hook(hooks, "set_suppress_relic_vfx")
	if suppress.is_valid():
		suppress.call(_stealthed(hooks))
	# Base rate is build-wide (Overcharge, mage); the
	# leveled kept-relic proc_mult is per relic, added at
	# each timer below so it cannot leak across autos.
	# Swift CDR rides proc_rate at 1/cdr_mult so timed
	# relic periods are duration x0.9, not /1.1.
	var proc_rate := (2.0 if _effect(hooks, "proc_doubler") > 0.0 \
		else 1.0) * (1.4 if str(state.get("class_id", "")) \
			== "mage" else 1.0) / cdr_mult
	if _effect(hooks, "auto_nova") > 0.0:
		auto_timers["nova"] = float(auto_timers.get("nova", 12.0)) \
			- delta * proc_rate * float(_behavior(hooks, "auto_nova")["proc_mult"])
		if float(auto_timers["nova"]) <= 0.0:
			auto_timers["nova"] = 12.0
			for foe in _foes(player, hooks):
				if foe.global_position.distance_to(
						player.global_position) < 7.0:
					proc_hit(player, foe, 22.0, "blunt", "melee")
			_burst(hooks, player.global_position + Vector3(0, 1, 0),
				Color(1.0, 0.55, 0.2), 80, 10.0)
			_ring(hooks, player.global_position + Vector3(0, 0.5, 0),
				Color(1.0, 0.55, 0.2), 7.0)
			if not _stealthed(hooks):
				state["shake"] = maxf(
					float(state.get("shake", 0.0)), 0.25)
			_play_at(hooks, "explode", player.global_position)
	if _effect(hooks, "auto_volley") > 0.0:
		auto_timers["volley"] = float(auto_timers.get("volley", 8.0)) \
			- delta * proc_rate * float(_behavior(hooks, "auto_volley")["proc_mult"])
		if float(auto_timers["volley"]) <= 0.0:
			auto_timers["volley"] = 8.0
			for foe in _foes(player, hooks):
				if foe.global_position.distance_to(
						player.global_position) < 16.0:
					proc_hit(player, foe, 10.0,
						"pierce", "projectile")
					_burst(hooks, foe.global_position
						+ Vector3(0, 1.5, 0),
						Color(0.95, 0.9, 0.4), 24, 6.0)
	if _effect(hooks, "auto_bigshot") > 0.0:
		auto_timers["bigshot"] = float(
			auto_timers.get("bigshot", 15.0)) - delta * proc_rate * float(_behavior(hooks, "auto_bigshot")["proc_mult"])
		if float(auto_timers["bigshot"]) <= 0.0:
			auto_timers["bigshot"] = 15.0
			var toughest: Node3D = null
			for foe in _foes(player, hooks):
				if foe.global_position.distance_to(
						player.global_position) < 24.0 \
						and (toughest == null \
							or foe.health > toughest.health):
					toughest = foe
			if toughest != null:
				proc_hit(player, toughest, 45.0,
					"pierce", "projectile")
				_burst(hooks, toughest.global_position
					+ Vector3(0, 1.5, 0),
					Color(1.0, 0.35, 0.3), 64, 9.0)
				_ring(hooks, toughest.global_position
					+ Vector3(0, 0.5, 0),
					Color(1.0, 0.35, 0.3), 3.0)
				_play(hooks, "shoot")
	if _effect(hooks, "gravity_vortex") > 0.0:
		auto_timers["vortex"] = float(auto_timers.get("vortex", 14.0)) \
			- delta * proc_rate * float(_behavior(hooks, "gravity_vortex")["proc_mult"])
		if float(auto_timers["vortex"]) <= 0.0:
			auto_timers["vortex"] = 14.0
			for foe in _foes(player, hooks):
				if foe.global_position.distance_to(
						player.global_position) < 18.0:
					var pull: Vector3 = foe.global_position \
						.move_toward(player.global_position, 6.0)
					var anchors_hook := _hook(hooks,
						"structure_anchors")
					if anchors_hook.is_valid():
						pull = BlinkToolkit.resolve(
							foe.global_position, pull,
							anchors_hook.call(), false)
					var gh := _hook(hooks, "ground_height")
					if gh.is_valid():
						pull.y = maxf(foe.global_position.y,
							float(gh.call(pull.x, pull.z)) + 0.1)
					var pull_tween: Tween = foe.create_tween()
					pull_tween.tween_property(foe, "global_position", pull, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_ring(hooks, player.global_position + Vector3(0, 0.5, 0),
				Color(0.7, 0.5, 1.0), 10.0)
			_burst(hooks, player.global_position
				+ Vector3(0, 1.5, 0), Color(0.7, 0.5, 1.0), 56, 7.0)
	for spec in [["cyclone_sigil", 10.0], ["auto_mortar", 11.0],
			["auto_mend", 9.0], ["auto_snare", 10.0],
			["auto_lance", 6.0]]:
		var rid: String = spec[0]
		if _effect(hooks, rid) <= 0.0:
			continue
		auto_timers[rid] = float(auto_timers.get(rid,
			float(spec[1]))) - delta * proc_rate * float(_behavior(hooks, rid)["proc_mult"])
		if float(auto_timers[rid]) > 0.0:
			continue
		auto_timers[rid] = float(spec[1])
		var radius := float(_behavior(hooks, rid)["radius_mult"])
		match rid:
			"cyclone_sigil":
				for foe in _foes(player, hooks):
					var to_foe: Vector3 = foe.global_position \
						- player.global_position
					if to_foe.length() < 9.0 * radius:
						proc_hit(player, foe, 12.0, "blunt",
							"melee", {"knockback": 6.0,
								"direction": to_foe.normalized()})
				_ring(hooks, player.global_position
					+ Vector3(0, 0.5, 0),
					Color(0.65, 0.85, 1.0), 9.0 * radius)
			"auto_mortar":
				var toughest: Node3D = null
				for foe in _foes(player, hooks):
					if foe.global_position.distance_to(
							player.global_position) < 22.0 \
							and (toughest == null \
								or foe.health > toughest.health):
						toughest = foe
				if toughest != null:
					for foe in _foes(player, hooks):
						if foe.global_position.distance_to(
								toughest.global_position) \
								< 4.5 * radius:
							proc_hit(player, foe, 26.0, "blunt",
								"melee", {"blast": true})
					_burst(hooks, toughest.global_position
						+ Vector3(0, 1.0, 0),
						Color(1.0, 0.6, 0.25), 48, 9.0)
			"auto_mend":
				var player_health: Variant = \
					state.get("player_health", null)
				if player_health != null:
					if player_health.health \
							< float(state.get("max_health", 100.0)):
						var heal := _hook(hooks, "heal_player")
						if heal.is_valid():
							heal.call(float(state.get(
								"max_health", 100.0)) * 0.04
								* float(_behavior(hooks, rid)[
									"heal_cap_mult"]))
					else:
						player_health.grant_bubble(8.0, "auto_mend")
					_burst(hooks, player.global_position + Vector3(0, 1.2, 0), Color(0.4, 1.0, 0.55), 14, 3.0)
			"auto_snare":
				for foe in _foes(player, hooks):
					if foe.global_position.distance_to(
							player.global_position) < 12.0 * radius:
						SlowToolkit.apply(foe, 2.5, 0.5)
				_ring(hooks, player.global_position
					+ Vector3(0, 0.4, 0),
					Color(0.55, 0.9, 0.6), 8.0 * radius)
			"auto_lance":
				var nearest: Node3D = null
				for foe in _foes(player, hooks):
					if foe.global_position.distance_to(
							player.global_position) < 18.0 \
							and (nearest == null \
								or foe.global_position.distance_to(
									player.global_position) \
								< nearest.global_position.distance_to(
									player.global_position)):
						nearest = foe
				if nearest != null:
					proc_hit(player, nearest, 20.0,
						"pierce", "projectile")
					_burst(hooks, nearest.global_position
						+ Vector3(0, 1.5, 0),
						Color(1.0, 0.9, 0.55), 28, 8.0)
	# Stormcaller Crown: 18 pierce to the toughest foe
	# in 15m every 3s. No mage proc-rate bonus here;
	# Swift CDR still applies (relic timer).
	if _effect(hooks, "storm_crown") > 0.0:
		var storm_timer := float(state.get("storm_timer", 0.0)) \
			- delta / cdr_mult * (2.0 if _effect(hooks, "proc_doubler") > 0.0 \
				else 1.0) * float(_behavior(hooks,
				"stormcallers_crown")["proc_mult"])
		if storm_timer <= 0.0:
			storm_timer = 3.0
			var best: Node3D = null
			for foe in _foes(player, hooks):
				if foe.global_position.distance_to(
						player.global_position) < 15.0 \
						and (best == null or foe.health > best.health):
					best = foe
			if best != null:
				proc_hit(player, best, 18.0, "pierce", "projectile")
				_burst(hooks, best.global_position
					+ Vector3(0, 2.0, 0),
					Color(0.7, 0.85, 1.0), 48, 8.0)
				_play_at(hooks, "explode", player.global_position)
		state["storm_timer"] = storm_timer
	if suppress.is_valid():
		suppress.call(false)
