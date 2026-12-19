extends RefCounted
## Edge smoke toolkit: rising particle streams past a
## square map rim, so an invisible barrier reads as
## smoke, not a wall (Hero gym port, Micheal
## 2026-12-18 matches; farm added 2026-12-19).
## Four streams, one per side, density scales with
## side length, far sides culled by visibility range
## for lag. No autoload, no game state: caller passes
## parent + rim half-extent, gets the streams back.
## Install: one preload line.

const AMOUNT_PER_METER := 340.0 / 120.0
static var _puff_tex: ImageTexture

## Soft round puff sprite, Hero gym verbatim: radial
## falloff alpha, quads read as smoke, not squares.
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

## Streams just past the rim at half_extent + 0.5.
## amount <= 0 scales Hero density by side length;
## view_range culls far sides (lag).
static func build(parent: Node, half_extent: float,
		amount: int = 0, view_range: float = 58.0,
		alpha: float = 0.34) -> Array:
	if amount <= 0:
		amount = maxi(1, roundi(
			AMOUNT_PER_METER * half_extent * 2.0))
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color = Color(0.6, 0.65, 0.75, alpha)
	qmat.albedo_texture = puff_texture()
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = qmat
	var rim := half_extent + 0.5
	var out: Array = []
	for side in 4:
		var particles := GPUParticles3D.new()
		particles.name = "EdgeSmoke%d" % side
		particles.amount = amount
		particles.lifetime = 3.2
		particles.preprocess = 3.2
		particles.local_coords = true
		particles.visibility_aabb = AABB(
			Vector3(-rim - 5.0, -2, -rim - 5.0),
			Vector3(rim * 2.0 + 10.0, 14,
				rim * 2.0 + 10.0))
		particles.visibility_range_end = view_range
		particles.visibility_range_end_margin = 8.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = \
			ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = \
			Vector3(half_extent, 0.3, 0.6) \
			if side % 2 == 0 else \
			Vector3(0.6, 0.3, half_extent)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 12.0
		pm.initial_velocity_min = 0.9
		pm.initial_velocity_max = 1.5
		pm.gravity = Vector3.ZERO
		pm.scale_min = 1.4
		pm.scale_max = 2.6
		pm.color = Color(0.6, 0.65, 0.75, alpha)
		particles.process_material = pm
		particles.draw_pass_1 = quad
		particles.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particles.position = [Vector3(0, 0.4, -rim),
			Vector3(rim, 0.4, 0), Vector3(0, 0.4, rim),
			Vector3(-rim, 0.4, 0)][side]
		parent.add_child(particles)
		out.append(particles)
	return out
