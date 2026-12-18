extends Node
## Bleed/poison stacks: tick unmitigated (direct health, no
## armor/shield), cap 5, sword slow 15% via slow_mult meta
## consumed in main _tick_creatures. Visible: red BLEED xN
## label over the body plus a red tick popup each second, so
## the player can SEE the bleed working.
var stacks := {}
var _dps := {}
var _left := {}
var _label: Label3D
var _tick_acc := 0.0

func apply_stack(kind: String, dps: float, duration: float, from: Node = null, cap: int = 5) -> void:
	stacks[kind] = mini(cap, int(stacks.get(kind, 0)) + 1)
	_dps[kind] = dps
	_left[kind] = duration
	var parent := get_parent()
	if parent:
		parent.set_meta("slow_mult", 0.85)
		parent.set_meta("bleed_stacks", int(stacks[kind]))
	_refresh_label()

func _refresh_label() -> void:
	var parent := get_parent()
	if parent == null or not parent is Node3D:
		return
	var n := int(stacks.get("bleed", 0))
	if n <= 0:
		if _label:
			_label.visible = false
		return
	if _label == null:
		_label = Label3D.new()
		_label.name = "BleedLabel"
		_label.font_size = 64
		_label.pixel_size = 0.008
		_label.modulate = Color(1.0, 0.15, 0.15)
		_label.outline_size = 12
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = false
		parent.add_child(_label)
		_label.position = Vector3(0, 2.3, 0)
	_label.text = "BLEED x%d" % n
	_label.visible = true

func _process(delta: float) -> void:
	for kind in stacks.keys():
		if int(stacks[kind]) <= 0:
			continue
		_left[kind] = float(_left.get(kind, 0.0)) - delta
		var health: Node = get_parent().get_node_or_null("Health") if get_parent() else null
		if health:
			var dmg := float(_dps.get(kind, 1.0)) * float(stacks[kind]) * delta
			health.health = maxf(0.0, float(health.health) - dmg)
			_tick_acc += dmg
			if _tick_acc >= 1.0:
				_tick_acc = 0.0
				_bleed_popup()
			if float(health.health) <= 0.0 and health.has_signal("died"):
				health.died.emit()
				stacks[kind] = 0
		if float(_left[kind]) <= 0.0:
			stacks[kind] = 0
			if get_parent():
				get_parent().set_meta("slow_mult", 1.0)
				get_parent().set_meta("bleed_stacks", 0)
	_refresh_label()

func _bleed_popup() -> void:
	var parent := get_parent()
	if parent == null or not parent is Node3D:
		return
	var drop := Label3D.new()
	drop.text = "🩸"
	drop.font_size = 72
	drop.pixel_size = 0.01
	drop.modulate = Color(1.0, 0.2, 0.2)
	drop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	drop.no_depth_test = false
	parent.add_child(drop)
	drop.position = Vector3(randf_range(-0.4, 0.4), 1.6, 0)
	var tw := drop.create_tween()
	tw.tween_property(drop, "position:y", 0.4, 0.7)
	tw.tween_callback(drop.queue_free)
