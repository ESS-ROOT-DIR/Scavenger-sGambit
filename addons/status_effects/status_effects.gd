extends Node
## Bleed/poison stacks: tick unmitigated (direct health, no
## armor/shield), cap 5. Atlas sword-line weapon damage slow
## stacks: each slowing bleed entry is 15% movement slow,
## multiplicative, capped at 3 stacks (0.85^3), via slow_mult
## meta consumed in main _tick_creatures. Dagger bleed never
## slows. No word labels (Micheal
## ruling): each tick shows a red damage number popping over
## the bleeding body, stacking offsets, plus blood splatter
## particles. Abilities speak for themselves.
##
## Every stack remembers who applied it. A bleed death credits
## the player when any active stack is player-applied, even if
## a rival stack landed later (Micheal: bleed death player
## applied counts player kill, loot and XP). Without a player
## stack, the last damaging application takes the kill:
## last hit, DoT included (round ninety-three).
## Junk cannot fake an effect (adoption slice two,
## Godot Spike guard port): blank kind, negative,
## NaN, or infinite dps, or non-positive, NaN, or
## infinite duration is refused, so negative poison
## cannot heal and NaN cannot zero health or steal
## kill credit. Zero dps stays legal (slow-only
## entries) and credits nobody. A junk reapply
## changes nothing, credit included.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const SLOW_MULT_PER_STACK := 0.85
const SLOW_STACK_CAP := 3
var stacks := {}
var _entries := {}  # kind -> [{from, team, dps, left, slow}]
var _dps := {}
var _left := {}
var _tick_acc := {}
var _from := {}
var _popup_count := 0
var _splatter: GPUParticles3D
var _health_node: Node
var _published_slow := -1

## Act boundary (Micheal 2026-12-20): bleed and poison
## never carry into the next act. Clears every stack,
## slow publish, and tick accumulator.
func _ready() -> void:
	set_process(false)

func _has_stacks() -> bool:
	for kind in stacks:
		if int(stacks[kind]) > 0:
			return true
	return false

func _refresh_process() -> void:
	set_process(_has_stacks())

func clear_all() -> void:
	for kind in stacks.keys():
		stacks[kind] = 0
		_entries[kind] = []
		_dps[kind] = 0.0
		_left[kind] = 0.0
		_tick_acc[kind] = 0.0
	_from.clear()
	if get_parent():
		get_parent().set_meta("slow_mult", 1.0)
		get_parent().set_meta("slow_stacks", 0)
		get_parent().set_meta("bleed_stacks", 0)
	_published_slow = 0
	_refresh_process()


## Shed the sword-bleed slow only (CC cleanse,
## round 123): entries keep damaging, none slow.
func clear_slow() -> void:
	for kind in _entries.keys():
		for entry in _entries[kind]:
			entry["slow"] = false
		_publish_slow(kind)

static func _valid(kind: String, dps: float,
		duration: float, cap: int) -> bool:
	return kind.strip_edges() != "" and is_finite(dps) \
		and dps >= 0.0 and is_finite(duration) \
		and duration > 0.0 and cap >= 1

static func _num(v: Variant) -> float:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(v)):
		return float(v)
	return NAN

func apply_stack(kind: String, dps: float, duration: float, from: Node = null, cap: int = 5, apply_slow: bool = true, team: String = "", fan_bats: bool = false) -> void:
	if not _valid(kind, dps, duration, cap):
		return
	# Ascension immunity: no DoT lands ascended.
	if get_parent() != null and float(
			get_parent().get_meta("ascent_until", 0.0)) \
			> GameClock.now():
		return
	var entries: Array = _entries.get(kind, [])
	if int(stacks.get(kind, 0)) <= 0:
		entries.clear()
	# fan_bats rides the stack: Fan of Bats is the stealth-entry
	# strike and never breaks the stealth it just started, so
	# its dagger bleed ticking a frame later must not either.
	var entry := {"from": from, "team": team, "dps": dps,
		"left": duration, "slow": apply_slow, "fan_bats": fan_bats}
	if entries.size() < cap:
		entries.append(entry)
	else:
		# At cap a fresh stack replaces the oldest, so the
		# newest applier is always represented in the credit.
		entries.remove_at(0)
		entries.append(entry)
	_entries[kind] = entries
	_sync(kind)
	if from != null and is_instance_valid(from):
		_from[kind] = from
	_publish_slow(kind)
	_refresh_process()

## Slowing entries only (sword line), capped at 3 stacks.
func slow_stacks(kind: String = "bleed") -> int:
	var count := 0
	for entry in _entries.get(kind, []):
		if bool(entry.get("slow", false)):
			count += 1
	return mini(count, SLOW_STACK_CAP)

func _publish_slow(kind: String) -> void:
	if kind != "bleed":
		return # sword slow rides bleed entries only
	var parent := get_parent()
	if parent == null:
		return
	var n := slow_stacks(kind)
	var bleed_n := int(stacks.get(kind, 0))
	var packed := n * 100 + bleed_n
	if packed == _published_slow:
		return
	_published_slow = packed
	parent.set_meta("slow_mult", pow(SLOW_MULT_PER_STACK, n))
	parent.set_meta("slow_stacks", n)
	parent.set_meta("bleed_stacks", bleed_n)

func _sync(kind: String) -> void:
	var entries: Array = _entries.get(kind, [])
	stacks[kind] = entries.size()
	if entries.is_empty():
		_dps[kind] = 0.0
		_left[kind] = 0.0
		return
	var total := 0.0
	var longest := 0.0
	for entry in entries:
		total += float(entry.get("dps", 0.0))
		longest = maxf(longest, float(entry.get("left", 0.0)))
	_dps[kind] = total / float(entries.size())
	_left[kind] = longest

## Kill credit for a status death: player-applied stack wins
## (Micheal law), else the last damaging application. Entries
## ride in application order; cap replacement appends, so the
## newest applier is always last represented.
func credit_source(kind: String) -> Node:
	var player_source: Node = null
	var last_source: Node = null
	for entry in _entries.get(kind, []):
		var src: Variant = entry.get("from", null)
		if src == null or not is_instance_valid(src):
			continue
		var entry_dps := _num(entry.get("dps", null))
		if is_nan(entry_dps) or entry_dps <= 0.0:
			continue
		if str(entry.get("team", "")) == "player":
			player_source = src
		last_source = src
	return player_source if player_source != null else last_source

func _process(delta: float) -> void:
	# A bad delta moves nothing; it must not poison
	# health or the entry clocks.
	if not is_finite(delta) or delta <= 0.0:
		return
	if not _has_stacks():
		set_process(false)
		return
	for kind in stacks:
		if int(stacks[kind]) <= 0:
			_entries[kind] = []
			continue
		var entries: Array = _entries.get(kind, [])
		for entry in entries:
			entry["left"] = float(entry.get("left", 0.0)) - delta
		var write := 0
		for read in entries.size():
			# Pre-poisoned entries (junk dps or clock
			# stamped before the guard) drop here
			# instead of healing or ticking forever.
			var entry_dps := _num(
				entries[read].get("dps", null))
			var entry_left := _num(
				entries[read].get("left", null))
			if not is_nan(entry_dps) and entry_dps >= 0.0 \
					and not is_nan(entry_left) \
					and entry_left > 0.0:
				entries[write] = entries[read]
				write += 1
		entries.resize(write)
		_entries[kind] = entries
		_sync(kind)
		# Partial expiry drops slow stacks too, not only the
		# last entry: republish every tick entries change.
		_publish_slow(kind)
		if entries.is_empty():
			continue
		if _health_node == null or not is_instance_valid(_health_node):
			_health_node = get_parent().get_node_or_null("Health") if get_parent() else null
		var health: Node = _health_node
		if health and float(health.health) > 0.0 and not bool(health.get("invulnerable")):
			var raw := float(_dps.get(kind, 1.0)) * float(stacks[kind]) * delta
			if not is_finite(raw) or raw < 0.0:
				continue
			var dmg := clampf(raw, 0.0, float(health.health))
			health.health = maxf(0.0, float(health.health) - dmg)
			_tick_acc[kind] = float(_tick_acc.get(kind, 0.0)) + dmg
			# Scoreboard hears every tick with its source;
			# feedback stays the stacked number below.
			if dmg > 0.0 and health.has_signal("damaged"):
				var credit := credit_source(kind)
				health.damaged.emit(dmg, {"damage": dmg, "kind": kind,
					"mode": "status", "status_tick": true,
					"fan_bats": _all_fan_bats(kind),
					"from": credit,
					"team": "player" if credit != null and _has_player_stack(kind) else ""})
			if float(_tick_acc[kind]) >= 1.0:
				var shown := int(floor(float(_tick_acc[kind])))
				_tick_acc[kind] = float(_tick_acc[kind]) - float(shown)
				_tick_feedback(kind, shown)
			if float(health.health) <= 0.0 and health.has_signal("died"):
				var src := credit_source(kind)
				if src != null:
					health.set("last_attacker", src)
				# One death, one credit: clear every stack so
				# died cannot re-emit and duplicate loot/XP.
				for other in stacks:
					stacks[other] = 0
					_entries[other] = []
				if get_parent():
					get_parent().set_meta("slow_mult", 1.0)
					get_parent().set_meta("slow_stacks", 0)
					get_parent().set_meta("bleed_stacks", 0)
				_published_slow = 0
				set_process(false)
				health.died.emit()
				return

	_refresh_process()

## True only when every damaging live stack came from Fan of
## Bats. A mixed tick (fan stack plus a plain dagger stack)
## is plain damage dealt and breaks stealth like any other
## tick. Zero-dps slow-only entries deal no tick damage, so
## they neither grant nor poison the exemption.
func _all_fan_bats(kind: String) -> bool:
	var damaging := false
	for entry in _entries.get(kind, []):
		var entry_dps := _num(entry.get("dps", null))
		if is_nan(entry_dps) or entry_dps <= 0.0:
			continue
		damaging = true
		if not bool(entry.get("fan_bats", false)):
			return false
	return damaging

func _has_player_stack(kind: String) -> bool:
	for entry in _entries.get(kind, []):
		if str(entry.get("team", "")) == "player":
			return true
	return false

## Damage number like a real hit, offset so successive ticks
## stack visually instead of overwriting, plus blood splatter.
func _tick_feedback(kind: String, amount: int) -> void:
	var parent := get_parent()
	if parent == null or not parent is Node3D:
		return
	# Bounded feedback per body: numbers/splatter reuse slots, excess
	# ticks still damage but do not allocate label+particles+timer.
	var live_feedback := 0
	for ch in parent.get_children():
		if ch.name in ["BleedDamage", "BloodSplatter"]: live_feedback += 1
	if live_feedback >= 5: return
	_popup_count += 1
	var slot := _popup_count % 4
	var num := Label3D.new()
	num.name = "BleedDamage"
	num.text = str(amount)
	num.font_size = 56
	num.pixel_size = 0.01
	num.modulate = Color(1.0, 0.18, 0.12) if kind == "bleed" else Color(1.0, 0.55, 0.1) if kind == "fire" else Color(0.45, 1.0, 0.35)
	num.outline_size = 12
	num.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	num.no_depth_test = false
	parent.add_child(num)
	num.position = Vector3(-0.45 + 0.3 * slot, 2.1 + 0.22 * slot, 0)
	var tw := num.create_tween()
	tw.set_parallel(true)
	tw.tween_property(num, "position:y", num.position.y + 1.1, 0.9)
	tw.tween_property(num, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(num.queue_free)
	if kind == "bleed":
		_blood_splatter(parent)

func _blood_splatter(parent: Node3D) -> void:
	# One reusable system per bleeding body. Before: every 1 HP
	# tick allocated particles + 2 materials + mesh + timer,
	# 22 particles for 0.55s, across every bleeding body.
	if _splatter == null or not is_instance_valid(_splatter):
		_splatter = GPUParticles3D.new()
		_splatter.name = "BloodSplatter"
		_splatter.amount = 10
		_splatter.lifetime = 0.35
		_splatter.one_shot = true
		_splatter.explosiveness = 0.95
		_splatter.visibility_aabb = AABB(
			Vector3(-2, -2, -2), Vector3(4, 4, 4))
		var mat := ParticleProcessMaterial.new()
		mat.direction = Vector3(0, 1, 0)
		mat.spread = 80.0
		mat.initial_velocity_min = 1.6
		mat.initial_velocity_max = 4.2
		mat.gravity = Vector3(0, -9.0, 0)
		mat.scale_min = 0.7
		mat.scale_max = 1.6
		mat.color = Color(0.78, 0.04, 0.07)
		_splatter.process_material = mat
		# Round droplets, never squares (Micheal
		# 2026-12-22 black square overlay).
		var quad := SphereMesh.new()
		quad.radius = 0.045
		quad.height = 0.09
		quad.radial_segments = 8
		quad.rings = 4
		var qmat := StandardMaterial3D.new()
		qmat.albedo_color = Color(0.78, 0.04, 0.07)
		# Unshaded: shaded billboard quads rendered
		# black shards over the head (Micheal
		# 2026-12-22 shadow step bleed eyes).
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Particle billboard, not plain: plain mode
		# left quads fixed-axis, black squares /
		# culled edge-on (Micheal 2026-12-22).
		qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material = qmat
		_splatter.draw_pass_1 = quad
		_splatter.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		parent.add_child(_splatter)
		_splatter.position = Vector3(0, 1.2, 0)
	_splatter.restart()
