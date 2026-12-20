extends RefCounted
## Hidden loot chest toolkit (Micheal 2026-12-19): a
## purple glowy box, gold trimmed, very sexy, decent
## loot, spawns as often as gold, ONLY in rooms or on
## tops of structures, hidden. A reason to go into and
## on top of things, and a reason to really fear campers
## and stealth: opening is a live 5s channel, no menu,
## no pause, damage interrupts, fight or flee.
##
## Policy + visual + channel state live here; the caller
## owns the world: candidate spots in (rooms/tops it
## found in its structures), payout hooks out (bank
## gold/shards/jewels, bag items, relic event, armor
## adornment). No autoload, no reach into game data.
## Remove the caller's preload and thin dispatch to
## uninstall; chests stop spawning.
##
## Loot (Micheal 2026-12-19): larger gold, shards and
## premium jewels instant-banked, tiny mithril, armor
## adornment chance, reroll/new-relic chance. Numbers
## are shaping, flagged for his feel call.

const CHANNEL_SECONDS := 5.0
const CHANNEL_RADIUS := 2.4
## Damage taken while channeling breaks the channel and
## progress decays; leaving the radius decays it too.
## Fight back or flee, the chest waits, campers know.
const DECAY_PER_SECOND := 0.5
const RELIC_CHANCE := 0.30
const ADORN_CHANCE := 0.20

## Expected chests per act mirrors expected gold nodes:
## 110 scatter rolls at the gold band plus the seeded
## floor node. Halved across the board (Micheal
## 2026-12-20 07:43): the gold band arrives halved and
## the floor term halves 0.5 -> 0.25 with the gold
## floor roll, so expectation is exactly half.
## The caller passes its gold chance; count rolls the
## fractional part, capped by spots.
const FLOOR_TERM := 0.25
static func expected_count(gold_chance: float) -> float:
	return 110.0 * gold_chance + FLOOR_TERM

static func roll_count(gold_chance: float,
		spot_count: int, rng: RandomNumberGenerator) -> int:
	if spot_count <= 0:
		return 0
	var expected := expected_count(gold_chance)
	var count := int(floor(expected))
	if rng.randf() < expected - float(count):
		count += 1
	return mini(count, spot_count)

## Pick count distinct spots, seeded shuffle, order
## stable for a given rng stream.
static func pick_spots(spots: Array, count: int,
		rng: RandomNumberGenerator) -> Array:
	var pool := spots.duplicate()
	var out: Array = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out

## One chest's loot roll. Act 0..3 scales the gold.
## Jewels are premium gems. Mithril stays tiny: this is
## a treat, not a mine. Relic/adorn are chance events
## the caller resolves (grant/reroll, adorn/convert).
static func roll_loot(act: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var a := clampi(act, 0, 3)
	return {
		"gold": rng.randi_range(250, 400) + a * 75,
		"shards": rng.randi_range(8, 16) + a * 4,
		"jewels": rng.randi_range(2, 4) + (1 if a >= 2 else 0),
		"mithril": rng.randi_range(1, 2),
		"bandage": rng.randi_range(1, 2),
		"cooked_meat": 1,
		"relic_event": rng.randf() < RELIC_CHANCE,
		"adorn_event": rng.randf() < ADORN_CHANCE,
	}

## Channel state machine, pure: feed it distance and
## damage-taken each tick. Returns "idle", "channeling",
## "interrupted", or "opened". Progress 0..1 in state.
static func channel_tick(state: Dictionary, delta: float,
		distance: float, took_damage: bool) -> String:
	if bool(state.get("opened", false)):
		return "opened"
	var progress := float(state.get("progress", 0.0))
	if took_damage and progress > 0.0:
		state["progress"] = maxf(progress
			- DECAY_PER_SECOND * delta * 4.0, 0.0)
		return "interrupted"
	if distance <= CHANNEL_RADIUS:
		progress += delta / CHANNEL_SECONDS
		if progress >= 1.0:
			state["progress"] = 1.0
			state["opened"] = true
			return "opened"
		state["progress"] = progress
		return "channeling"
	if progress > 0.0:
		state["progress"] = maxf(progress
			- DECAY_PER_SECOND * delta, 0.0)
		return "interrupted"
	return "idle"

static func _mat(color: Color, emission: float = 0.0,
		metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.35
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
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

## The chest itself: deep purple body, glowing violet
## lid seam and core gem, gold trim bands and corner
## caps, a gold lock plate. Local glow only, no beacon
## column, no minimap marker: hidden means hidden.
## Returns {root, lid, bar, bar_bg} for channel anim.
static func build_chest() -> Dictionary:
	var root := Node3D.new()
	root.name = "LootChest"
	var purple := _mat(Color(0.32, 0.10, 0.55), 0.55, 0.25)
	var purple_dark := _mat(Color(0.20, 0.06, 0.38), 0.35, 0.25)
	var glow := _mat(Color(0.72, 0.35, 1.0), 2.2)
	var gold := _mat(Color(0.95, 0.72, 0.20), 0.35, 0.9)
	_box(root, Vector3(0.95, 0.55, 0.65), Vector3(0, 0.28, 0),
		purple_dark, "ChestBody")
	var lid := Node3D.new()
	lid.name = "ChestLid"
	lid.position = Vector3(0, 0.55, -0.325)
	root.add_child(lid)
	_box(lid, Vector3(0.95, 0.30, 0.65), Vector3(0, 0.15, 0.325),
		purple, "ChestLidBox")
	_box(lid, Vector3(0.99, 0.07, 0.69), Vector3(0, 0.02, 0.325),
		gold, "ChestLidTrim")
	# Glowing seam where lid meets body.
	_box(root, Vector3(0.97, 0.05, 0.67), Vector3(0, 0.55, 0),
		glow, "ChestSeam")
	# Gold bands wrapping body and lid.
	for x in [-0.32, 0.32]:
		_box(root, Vector3(0.10, 0.58, 0.69), Vector3(x, 0.28, 0),
			gold, "ChestBand")
		_box(lid, Vector3(0.10, 0.32, 0.69),
			Vector3(x, 0.15, 0.325), gold, "ChestLidBand")
	# Corner caps.
	for sx in [-0.48, 0.48]:
		for sz in [-0.33, 0.33]:
			_box(root, Vector3(0.09, 0.60, 0.09),
				Vector3(sx, 0.28, sz), gold, "ChestCorner")
	# Lock plate + glowing core gem on the front.
	_box(root, Vector3(0.22, 0.30, 0.06), Vector3(0, 0.48, 0.36),
		gold, "ChestLock")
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
	# Local violet light, short range: a glow you find,
	# not a beacon you follow.
	var light := OmniLight3D.new()
	light.light_color = Color(0.65, 0.35, 1.0)
	light.light_energy = 1.4
	light.omni_range = 4.5
	light.position = Vector3(0, 0.9, 0)
	light.name = "ChestGlow"
	root.add_child(light)
	# Channel bar: billboarded quads over the lid, shown
	# only while channeling. Fill scales with progress.
	var bar_bg := MeshInstance3D.new()
	var bg_quad := QuadMesh.new()
	bg_quad.size = Vector2(1.1, 0.13)
	bar_bg.mesh = bg_quad
	bar_bg.material_override = _mat(Color(0.08, 0.04, 0.14, 0.85))
	bar_bg.material_override.transparency = \
		BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_bg.material_override.shading_mode = \
		BaseMaterial3D.SHADING_MODE_UNSHADED
	bar_bg.material_override.billboard_mode = \
		BaseMaterial3D.BILLBOARD_ENABLED
	bar_bg.position = Vector3(0, 1.25, 0)
	bar_bg.name = "ChestBarBg"
	bar_bg.visible = false
	bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bar_bg)
	var bar := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.04, 0.09)
	bar.mesh = quad
	bar.material_override = _mat(Color(0.85, 0.55, 1.0), 1.6)
	bar.material_override.shading_mode = \
		BaseMaterial3D.SHADING_MODE_UNSHADED
	bar.material_override.billboard_mode = \
		BaseMaterial3D.BILLBOARD_ENABLED
	bar.position = Vector3(0, 1.25, 0)
	bar.name = "ChestBar"
	bar.visible = false
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bar)
	return {"root": root, "lid": lid, "bar": bar, "bar_bg": bar_bg}

## Paint channel progress: bar visible while progress
## lives, fill by x scale, lid cracks open as it fills.
static func paint_channel(parts: Dictionary,
		progress: float, opened: bool) -> void:
	var bar: MeshInstance3D = parts.get("bar")
	var bar_bg: MeshInstance3D = parts.get("bar_bg")
	var lid: Node3D = parts.get("lid")
	var show := progress > 0.0 and not opened
	if bar:
		bar.visible = show
		# Depleting timer: full at start, drains to empty
		# as the unlock channel completes.
		bar.scale.x = clampf(1.0 - progress, 0.01, 1.0)
	if bar_bg:
		bar_bg.visible = show
	if lid:
		# Unlock animation: lid rattles/cracks wider as
		# timer depletes, flies open at completion.
		var rattle := sin(progress * 40.0) * 0.03 * progress
		lid.rotation.x = -1.9 if opened else -0.35 * progress + rattle
		lid.position.y = 0.55 + (0.08 * progress if not opened else 0.0)
