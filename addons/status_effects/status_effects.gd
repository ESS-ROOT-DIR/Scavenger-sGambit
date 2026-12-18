extends Node
## Bleed/poison stacks: tick unmitigated (direct health, no
## armor/shield), cap 5, sword slow 15% via slow_mult meta
## consumed in main _tick_creatures. No word labels (Micheal
## ruling): each tick shows a red damage number popping over
## the bleeding body, stacking offsets, plus blood splatter
## particles. Abilities speak for themselves.
var stacks := {}
var _dps := {}
var _left := {}
var _tick_acc := {}
var _from := {}
var _popup_count := 0
var _splatter: GPUParticles3D

func apply_stack(kind: String, dps: float, duration: float, from: Node = null, cap: int = 5, apply_slow: bool = true) -> void:
	var old_stacks := int(stacks.get(kind, 0))
	stacks[kind] = mini(cap, old_stacks + 1)
	if from != null and is_instance_valid(from):
		_from[kind] = from
	# Per-stack DPS is the weighted average of applied stacks,
	# so mixed weapon tiers each keep their scaled share.
	_dps[kind] = (float(_dps.get(kind, 0.0)) * old_stacks + dps) / float(maxi(int(stacks[kind]), 1)) if old_stacks > 0 else dps
	_left[kind] = duration
	var parent := get_parent()
	if parent:
		if apply_slow:
			parent.set_meta("slow_mult", 0.85)
		parent.set_meta("bleed_stacks", int(stacks[kind]))

func _process(delta: float) -> void:
	for kind in stacks.keys():
		if int(stacks[kind]) <= 0:
			continue
		_left[kind] = float(_left.get(kind, 0.0)) - delta
		var health: Node = get_parent().get_node_or_null("Health") if get_parent() else null
		if health and not bool(health.get("invulnerable")):
			var dmg := float(_dps.get(kind, 1.0)) * float(stacks[kind]) * delta
			health.health = maxf(0.0, float(health.health) - dmg)
			_tick_acc[kind] = float(_tick_acc.get(kind, 0.0)) + dmg
			if float(_tick_acc[kind]) >= 1.0:
				var shown := int(floor(float(_tick_acc[kind])))
				_tick_acc[kind] = float(_tick_acc[kind]) - float(shown)
				_tick_feedback(kind, shown)
			if float(health.health) <= 0.0 and health.has_signal("died"):
				# Bleed kill credits its source: XP/shards
				# read last_attacker, which bleed never set.
				var src: Variant = _from.get(kind, null)
				if src != null and is_instance_valid(src):
					health.set("last_attacker", src)
				health.died.emit()
				stacks[kind] = 0
		if float(_left[kind]) <= 0.0:
			stacks[kind] = 0
			if get_parent():
				get_parent().set_meta("slow_mult", 1.0)
				get_parent().set_meta("bleed_stacks", 0)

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
	num.modulate = Color(1.0, 0.18, 0.12) if kind == "bleed" else Color(0.45, 1.0, 0.35)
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
		var mat := ParticleProcessMaterial.new()
		mat.direction = Vector3(0, 1, 0)
		mat.spread = 80.0
		mat.initial_velocity_min = 1.6
		mat.initial_velocity_max = 4.2
		mat.gravity = Vector3(0, -9.0, 0)
		mat.scale_min = 0.06
		mat.scale_max = 0.20
		mat.color = Color(0.78, 0.04, 0.07)
		_splatter.process_material = mat
		var quad := QuadMesh.new()
		quad.size = Vector2(0.18, 0.18)
		var qmat := StandardMaterial3D.new()
		qmat.albedo_color = Color(0.78, 0.04, 0.07)
		qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		quad.material = qmat
		_splatter.draw_pass_1 = quad
		_splatter.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		parent.add_child(_splatter)
		_splatter.position = Vector3(0, 1.2, 0)
	_splatter.restart()
