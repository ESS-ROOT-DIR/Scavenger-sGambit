class_name EdgeSmokeToolkit
extends RefCounted
## Edge smoke toolkit: rising particle streams past a
## square map rim, so an invisible barrier reads as
## smoke, not a wall. Four streams, one per side,
## density scales with side length, far sides culled
## by visibility range for lag. No singleton, no game
## state: caller passes parent + rim half-extent and
## gets the streams back. Look and motion are caller
## config (opts) with the tuned defaults below.
## Install: one preload line.
##
## Junk is inert, never a script error: NAN or
## non-positive extent and null parents build
## nothing, junk opts values read shipped,
## extent/amount/lifetime/sizes clamp, velocity
## and scale ranges never invert.

const AMOUNT_PER_METER := 340.0 / 120.0
static var _puff_tex: ImageTexture


## Soft round puff sprite: radial falloff alpha, so
## quads read as smoke, not squares.
static func puff_texture() -> ImageTexture:
	if _puff_tex != null:
		return _puff_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 32, y - 32).length() / 32.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


static func _num(opts: Dictionary, key: String,
		fallback: float, lo: float, hi: float) -> float:
	var raw: Variant = opts.get(key, fallback)
	if typeof(raw) != TYPE_INT and typeof(raw) != TYPE_FLOAT:
		return fallback
	var value := float(raw)
	return clampf(value, lo, hi) if is_finite(value) \
		else fallback


static func _color(opts: Dictionary, key: String,
		fallback: Color) -> Color:
	var raw: Variant = opts.get(key, fallback)
	if not (raw is Color):
		return fallback
	var c: Color = raw
	if not (is_finite(c.r) and is_finite(c.g)
			and is_finite(c.b) and is_finite(c.a)):
		return fallback
	return Color(clampf(c.r, 0.0, 1.0),
		clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0),
		clampf(c.a, 0.0, 1.0))


## Streams just past the rim. amount <= 0 scales the
## default density by side length; view_range culls
## far sides. opts keys (all optional): color (Color,
## alpha included), rim_offset, base_height, quad_size,
## lifetime, spread, velocity_min, velocity_max,
## scale_min, scale_max, density_per_meter.
static func build(parent: Node, half_extent: float,
		amount: int = 0, view_range: float = 58.0,
		opts: Dictionary = {}) -> Array:
	if parent == null or not is_instance_valid(parent) \
			or not is_finite(half_extent) \
			or half_extent <= 0.0:
		return []
	var extent := clampf(half_extent, 0.0, 10000.0)
	var clean_view := clampf(view_range, 0.0, 10000.0) \
		if is_finite(view_range) else 58.0
	var color := _color(opts, "color",
		Color(0.6, 0.65, 0.75, 0.34))
	var rim := maxf(0.0, extent
		+ _num(opts, "rim_offset", 0.5, -10.0, 100.0))
	var base_height := _num(opts, "base_height", 0.4,
		-100.0, 1000.0)
	var lifetime := _num(opts, "lifetime", 3.2, 0.01, 60.0)
	if amount <= 0:
		amount = maxi(1, roundi(
			_num(opts, "density_per_meter",
				AMOUNT_PER_METER, 0.0, 100.0)
			* extent * 2.0))
	amount = clampi(amount, 1, 100000)
	var quad := QuadMesh.new()
	var quad_size := _num(opts, "quad_size", 2.0, 0.01, 100.0)
	quad.size = Vector2(quad_size, quad_size)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color = color
	qmat.albedo_texture = puff_texture()
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = qmat
	var out: Array = []
	for side in 4:
		var particles := GPUParticles3D.new()
		particles.name = "EdgeSmoke%d" % side
		particles.amount = amount
		particles.lifetime = lifetime
		particles.preprocess = lifetime
		particles.local_coords = true
		particles.visibility_aabb = AABB(
			Vector3(-rim - 5.0, -2, -rim - 5.0),
			Vector3(rim * 2.0 + 10.0, 14,
				rim * 2.0 + 10.0))
		particles.visibility_range_end = clean_view
		particles.visibility_range_end_margin = 8.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = \
			ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = \
			Vector3(extent, 0.3, 0.6) \
			if side % 2 == 0 else \
			Vector3(0.6, 0.3, extent)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = _num(opts, "spread", 12.0, 0.0, 180.0)
		pm.initial_velocity_min = _num(opts,
			"velocity_min", 0.9, -100.0, 100.0)
		pm.initial_velocity_max = maxf(
			pm.initial_velocity_min, _num(opts,
				"velocity_max", 1.5, -100.0, 100.0))
		pm.gravity = Vector3.ZERO
		pm.scale_min = _num(opts, "scale_min", 1.4, 0.0, 100.0)
		pm.scale_max = maxf(pm.scale_min,
			_num(opts, "scale_max", 2.6, 0.0, 100.0))
		pm.color = color
		particles.process_material = pm
		particles.draw_pass_1 = quad
		particles.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particles.position = [
			Vector3(0, base_height, -rim),
			Vector3(rim, base_height, 0),
			Vector3(0, base_height, rim),
			Vector3(-rim, base_height, 0)][side]
		parent.add_child(particles)
		out.append(particles)
	return out
