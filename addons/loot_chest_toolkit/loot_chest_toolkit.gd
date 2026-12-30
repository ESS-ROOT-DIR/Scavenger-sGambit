class_name LootChestToolkit
extends RefCounted
## Loot chest toolkit: a hidden chest the caller places,
## opened by a live channel, paying out a caller-defined
## loot roll. Policy, visual, and channel state live here;
## the caller owns the world: candidate spots in (rooms,
## rooftops, wherever its structures hide things), payout
## handling out (whatever the roll returns, the caller
## banks, bags, or announces). Zero dependencies, no tree
## position, no singleton: every function is static, state
## rides in plain Dictionaries the caller holds.
##
##   var spots := LootChestToolkit.pick_spots(candidates,
##       LootChestToolkit.roll_count(expected, candidates.size(), rng), rng)
##   var parts := LootChestToolkit.build_chest()
##   var state := LootChestToolkit.new_state()
##   # once per frame near the chest:
##   var phase := LootChestToolkit.channel_tick(state, delta,
##       distance_to_player, player_took_damage)
##   LootChestToolkit.paint_channel(parts, state.progress, state.opened)
##   if phase == "opened" and not paid:
##       paid = true
##       grant(LootChestToolkit.roll_loot(my_table, rng))
##
## Remove this folder and the caller's dispatch to
## uninstall; chests stop spawning, nothing else notices.
##
## Junk is inert, never poison: NAN/INF counts never
## overflow, a null rng counts the whole part, picks in
## order, and rolls no loot, junk table keys/chances/
## amounts clean to a safe subset (amounts clamp, junk
## chance never hits), wrong-arity loot callables roll
## empty, junk channel config/state reads shipped or
## zero, NAN/INF/negative delta and distance never move
## the channel, junk chest colors/energy read shipped or
## clamp, and impostor paint parts are skipped.

## Channel defaults: seconds of uninterrupted proximity to
## open, radius that counts as proximity, progress decay
## per second outside the radius. Damage taken while
## channeling decays progress interrupt_decay_multiplier
## times faster: fight back or flee, the chest waits.
const DEFAULT_CHANNEL_SECONDS := 5.0
const DEFAULT_CHANNEL_RADIUS := 2.4
const DEFAULT_DECAY_PER_SECOND := 0.5
const DEFAULT_INTERRUPT_DECAY_MULTIPLIER := 4.0

## Real numbers only: NAN and junk types read the shipped
## value, INF and overflow clamp to the band.
static func _num(v: Variant, shipped: float, lo: float,
		hi: float) -> float:
	if (v is int or v is float) and not (v is bool):
		var f := float(v)
		if not is_nan(f):
			return clampf(f, lo, hi)
	return shipped

static func _amount(v: Variant) -> int:
	return int(_num(v, 0.0, -1000000000.0, 1000000000.0))


## Spawn-count policy, caller-parameterized: a caller that
## scatters other things by chance can mirror that rate
## (rolls scatter attempts at chance each, plus a floor
## expectation that guarantees the occasional chest), or
## skip this and pass its own expected count to roll_count.
static func expected_count(rolls: int, chance: float,
		floor_expected: float = 0.0) -> float:
	var clean_rolls := clampf(float(rolls), 0.0, 1000000000.0)
	return clampf(clean_rolls * _num(chance, 0.0, 0.0, 1.0)
		+ _num(floor_expected, 0.0, 0.0, 1000000000.0),
		0.0, 1000000000000.0)


## Roll an integer count from a fractional expectation: the
## whole part always spawns, the fraction is the chance of
## one more, capped by the spots actually available.
static func roll_count(expected: float, spot_count: int,
		rng: RandomNumberGenerator) -> int:
	if spot_count <= 0 or is_nan(expected) or expected <= 0.0:
		return 0
	var clean := minf(expected, 1000000000.0)
	var count := int(floor(clean))
	if rng != null and rng.randf() < clean - float(count):
		count += 1
	return mini(count, spot_count)


## Pick count distinct spots, seeded: same rng stream,
## same picks, no spot twice. The caller's array is
## never mutated.
static func pick_spots(spots: Array, count: int,
		rng: RandomNumberGenerator) -> Array:
	var pool := spots.duplicate()
	var out: Array = []
	while out.size() < count and not pool.is_empty():
		var at := rng.randi_range(0, pool.size() - 1) \
			if rng != null else 0
		out.append(pool.pop_at(at))
	return out


## One chest's loot roll, caller-defined. Two forms:
##
## Table: an Array of entry Dictionaries. An entry with
## "min"/"max" rolls an integer amount in that inclusive
## range (swapped bounds are forgiven); an entry without
## them is a chance event and rolls a bool. "chance"
## (default 1.0) gates either form: a failed amount entry
## pays 0, a failed event is false, so every key is always
## present and the caller never checks has(). Entries
## without a "key" are skipped, never crash the roll.
##   [{"key": "coins", "min": 250, "max": 400},
##    {"key": "gem", "min": 2, "max": 4, "chance": 0.5},
##    {"key": "bonus_event", "chance": 0.3}]
##
## Callable: called with the rng, must return a Dictionary
## (anything else rolls empty). For scaling curves and
## table shapes this generic form cannot say.
static func roll_loot(table: Variant,
		rng: RandomNumberGenerator) -> Dictionary:
	if rng == null:
		return {}
	if table is Callable:
		var fn := table as Callable
		if not fn.is_valid() or fn.get_argument_count() != 1:
			return {}
		var rolled: Variant = fn.call(rng)
		return rolled if rolled is Dictionary else {}
	var out := {}
	if not (table is Array):
		return out
	for entry in table:
		if not (entry is Dictionary) or not entry.has("key"):
			continue
		if not (entry["key"] is String) \
				or entry["key"].strip_edges() == "":
			continue
		var key: String = entry["key"]
		var chance := _num(entry.get("chance", 1.0), 0.0, 0.0, 1.0)
		var hit := rng.randf() < chance
		if entry.has("min") or entry.has("max"):
			var lo := _amount(entry.get("min", entry.get("max", 0)))
			var hi := _amount(entry.get("max", entry.get("min", 0)))
			out[key] = rng.randi_range(mini(lo, hi), maxi(lo, hi)) \
				if hit else 0
		else:
			out[key] = hit
	return out


## Fresh channel state. Config keys (all optional):
## seconds, radius, decay_per_second,
## interrupt_decay_multiplier. Non-positive seconds or
## radius fall back to the defaults; decay clamps at zero.
static func new_state(config: Dictionary = {}) -> Dictionary:
	return {
		"progress": 0.0,
		"opened": false,
		"seconds": _positive(config.get("seconds"),
			DEFAULT_CHANNEL_SECONDS),
		"radius": _positive(config.get("radius"),
			DEFAULT_CHANNEL_RADIUS),
		"decay_per_second": _num(config.get(
			"decay_per_second", DEFAULT_DECAY_PER_SECOND),
			DEFAULT_DECAY_PER_SECOND, 0.0, 1000000.0),
		"interrupt_decay_multiplier": _num(config.get(
			"interrupt_decay_multiplier",
			DEFAULT_INTERRUPT_DECAY_MULTIPLIER),
			DEFAULT_INTERRUPT_DECAY_MULTIPLIER, 0.0, 1000000.0),
	}


static func _positive(value: Variant, fallback: float) -> float:
	if (value is int or value is float) and not (value is bool):
		var number := float(value)
		if is_finite(number) and number > 0.0:
			return minf(number, 1000000000.0)
	return fallback


## Channel state machine, pure: feed it distance and
## damage-taken each tick, it mutates state.progress /
## state.opened and returns "idle", "channeling",
## "interrupted", or "opened". Opened latches: once open,
## every later tick returns "opened" and progress holds.
## Config passed here overrides the state's own for this
## tick only. No menu, no pause: the world keeps moving
## while the channel runs, that is the point.
static func channel_tick(state: Dictionary, delta: float,
		distance: float, took_damage: bool,
		config: Dictionary = {}) -> String:
	var opened_v: Variant = state.get("opened", false)
	if opened_v is bool and opened_v:
		return "opened"
	var seconds := _positive(config.get("seconds",
		state.get("seconds")), DEFAULT_CHANNEL_SECONDS)
	var radius := _positive(config.get("radius",
		state.get("radius")), DEFAULT_CHANNEL_RADIUS)
	var decay := _num(config.get("decay_per_second",
		state.get("decay_per_second",
			DEFAULT_DECAY_PER_SECOND)),
		DEFAULT_DECAY_PER_SECOND, 0.0, 1000000.0)
	var interrupt_multiplier := _num(config.get(
		"interrupt_decay_multiplier",
		state.get("interrupt_decay_multiplier",
			DEFAULT_INTERRUPT_DECAY_MULTIPLIER)),
		DEFAULT_INTERRUPT_DECAY_MULTIPLIER, 0.0, 1000000.0)
	var progress := _num(state.get("progress", 0.0), 0.0, 0.0, 1.0)
	var step := minf(delta, 3600.0) \
		if is_finite(delta) and delta > 0.0 else 0.0
	var dist := distance \
		if is_finite(distance) and distance >= 0.0 else INF
	if took_damage and progress > 0.0:
		state["progress"] = maxf(progress
			- decay * interrupt_multiplier * step, 0.0)
		return "interrupted"
	if dist <= radius:
		progress += step / seconds
		if progress >= 1.0:
			state["progress"] = 1.0
			state["opened"] = true
			return "opened"
		state["progress"] = progress
		return "channeling"
	if progress > 0.0:
		state["progress"] = maxf(progress - decay * step, 0.0)
		return "interrupted"
	state["progress"] = 0.0
	return "idle"


static func _color(v: Variant, shipped: Color) -> Color:
	return v if v is Color else shipped

static func _mat(color: Color, emission: float = 0.0,
		metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = _num(metallic, 0.0, 0.0, 1.0)
	mat.roughness = 0.35
	var glow := _num(emission, 0.0, 0.0, 100.0)
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat


static func _box(parent: Node3D, size: Vector3, at: Vector3,
		mat: Material, node_name: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = at
	mesh.name = node_name
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


## The chest itself: deep purple body, glowing violet lid
## seam and core gem, gold trim bands and corner caps, a
## gold lock plate, a short-range local light (a glow you
## find, not a beacon you follow), and a billboarded
## channel bar over the lid. Every look knob is config:
## body_color, lid_color, glow_color, trim_color,
## bar_color, bar_bg_color, light_color, glow_energy,
## light_energy, light_range, bar_height. Defaults keep
## the purple/gold look. Returns {root, lid, bar, bar_bg}
## for paint_channel; the caller adds root to its world.
static func build_chest(config: Dictionary = {}) -> Dictionary:
	var body_color := _color(config.get("body_color"),
		Color(0.20, 0.06, 0.38))
	var lid_color := _color(config.get("lid_color"),
		Color(0.32, 0.10, 0.55))
	var glow_color := _color(config.get("glow_color"),
		Color(0.72, 0.35, 1.0))
	var trim_color := _color(config.get("trim_color"),
		Color(0.95, 0.72, 0.20))
	var bar_color := _color(config.get("bar_color"),
		Color(0.85, 0.55, 1.0))
	var bar_bg_color := _color(config.get("bar_bg_color"),
		Color(0.08, 0.04, 0.14, 0.85))
	var light_color := _color(config.get("light_color"),
		Color(0.65, 0.35, 1.0))
	var glow_energy := _num(config.get("glow_energy", 2.2),
		2.2, 0.0, 100.0)
	var root := Node3D.new()
	root.name = "LootChest"
	var lid_mat := _mat(lid_color, 0.55, 0.25)
	var body_mat := _mat(body_color, 0.35, 0.25)
	var glow := _mat(glow_color, glow_energy)
	var trim := _mat(trim_color, 0.35, 0.9)
	_box(root, Vector3(0.95, 0.55, 0.65), Vector3(0, 0.28, 0),
		body_mat, "ChestBody")
	var lid := Node3D.new()
	lid.name = "ChestLid"
	lid.position = Vector3(0, 0.55, -0.325)
	root.add_child(lid)
	_box(lid, Vector3(0.95, 0.30, 0.65), Vector3(0, 0.15, 0.325),
		lid_mat, "ChestLidBox")
	_box(lid, Vector3(0.99, 0.07, 0.69), Vector3(0, 0.02, 0.325),
		trim, "ChestLidTrim")
	# Glowing seam where lid meets body.
	_box(root, Vector3(0.97, 0.05, 0.67), Vector3(0, 0.55, 0),
		glow, "ChestSeam")
	# Trim bands wrapping body and lid.
	for x in [-0.32, 0.32]:
		_box(root, Vector3(0.10, 0.58, 0.69), Vector3(x, 0.28, 0),
			trim, "ChestBand")
		_box(lid, Vector3(0.10, 0.32, 0.69),
			Vector3(x, 0.15, 0.325), trim, "ChestLidBand")
	# Corner caps.
	for sx in [-0.48, 0.48]:
		for sz in [-0.33, 0.33]:
			_box(root, Vector3(0.09, 0.60, 0.09),
				Vector3(sx, 0.28, sz), trim, "ChestCorner")
	# Lock plate + glowing core gem on the front.
	_box(root, Vector3(0.22, 0.30, 0.06), Vector3(0, 0.48, 0.36),
		trim, "ChestLock")
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.16, 0.26, 0.10)
	gem.mesh = prism
	gem.material_override = glow
	gem.position = Vector3(0, 0.48, 0.42)
	gem.rotation_degrees = Vector3(0, 0, 180)
	gem.name = "ChestGem"
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gem)
	# Local light, short range by default.
	var light := OmniLight3D.new()
	light.light_color = light_color
	light.light_energy = _num(config.get("light_energy", 1.4),
		1.4, 0.0, 100.0)
	light.omni_range = _positive(config.get("light_range"), 4.5)
	light.position = Vector3(0, 0.9, 0)
	light.name = "ChestGlow"
	root.add_child(light)
	# Channel bar: billboarded quads over the lid, shown
	# only while channeling. Fill scales with progress.
	var bar_height := _num(config.get("bar_height", 1.25),
		1.25, -10.0, 100.0)
	var bar_bg := MeshInstance3D.new()
	var bg_quad := QuadMesh.new()
	bg_quad.size = Vector2(1.1, 0.13)
	bar_bg.mesh = bg_quad
	var bg_mat := _mat(bar_bg_color)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bar_bg.material_override = bg_mat
	bar_bg.position = Vector3(0, bar_height, 0)
	bar_bg.name = "ChestBarBg"
	bar_bg.visible = false
	bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bar_bg)
	var bar := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.04, 0.09)
	bar.mesh = quad
	var bar_mat := _mat(bar_color, 1.6)
	bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bar.material_override = bar_mat
	bar.position = Vector3(0, bar_height, 0)
	bar.name = "ChestBar"
	bar.visible = false
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bar)
	return {"root": root, "lid": lid, "bar": bar, "bar_bg": bar_bg}


## Paint channel progress: bar visible while progress
## lives, fill by x scale, lid cracks open as it fills
## and swings wide once opened. Angles are config:
## lid_crack_angle (at full progress, pre-open) and
## lid_open_angle, both radians, negative swings back.
static func paint_channel(parts: Dictionary,
		progress: float, opened: bool,
		config: Dictionary = {}) -> void:
	var clean := _num(progress, 0.0, 0.0, 1.0)
	var show := clean > 0.0 and not opened
	var bar_v: Variant = parts.get("bar")
	if typeof(bar_v) == TYPE_OBJECT and is_instance_valid(bar_v) \
			and bar_v is MeshInstance3D:
		var bar := bar_v as MeshInstance3D
		bar.visible = show
		bar.scale.x = clampf(clean, 0.01, 1.0)
	var bg_v: Variant = parts.get("bar_bg")
	if typeof(bg_v) == TYPE_OBJECT and is_instance_valid(bg_v) \
			and bg_v is MeshInstance3D:
		(bg_v as MeshInstance3D).visible = show
	var lid_v: Variant = parts.get("lid")
	if typeof(lid_v) == TYPE_OBJECT and is_instance_valid(lid_v) \
			and lid_v is Node3D:
		var open_angle := _num(config.get("lid_open_angle", -1.9),
			-1.9, -TAU, TAU)
		var crack_angle := _num(
			config.get("lid_crack_angle", -0.35), -0.35, -TAU, TAU)
		(lid_v as Node3D).rotation.x = open_angle if opened \
			else crack_angle * clean
