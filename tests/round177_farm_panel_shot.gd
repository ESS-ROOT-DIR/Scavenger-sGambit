extends SceneTree
## Round177 farm status panel eyes before/after
## sync: farm corner panel and hub panel, phone
## aspect, fixed data so pixels compare.
## xvfb-run godot --resolution 2400x1080 -s \
##   tests/round177_farm_panel_shot.gd -- before
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	root.size = Vector2i(2400, 1080)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.20, 0.13)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var Panel: Variant = load(
		"res://game/farm_status_panel_adapter.gd") \
		if ResourceLoader.exists(
			"res://game/farm_status_panel_adapter.gd") \
		else load(
			"res://addons/farm_status_panel/farm_status_panel.gd")
	var data := {
		"name": "Homestead Farm",
		"calendar": "Spring · Day 12 · Morning · Clear · Mail 2",
		"buffs": [
			"Basic Meal +8% damage · 25m left",
			"Battle Elixir +15% damage · 15m left",
		],
	}
	var farm_refs: Dictionary = Panel.build_farm(
		root, func() -> void: pass)
	farm_refs["message"].text = \
		"Buffs on you, ready for battle."
	Panel.update(farm_refs, data)
	var hub_refs: Dictionary = Panel.build_hub(
		root, func() -> void: pass,
		func(_n: String) -> void: pass)
	Panel.update(hub_refs, data)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	var fp: Control = farm_refs["panel"]
	var hp: Control = hub_refs["panel"]
	print("ROUND177 farm panel=", fp.position,
		" size=", fp.size, " name=", fp.name,
		" title=", farm_refs["title"].text,
		" calendar=", farm_refs["calendar"].text,
		" buffs=", farm_refs["buffs"].text,
		" message=", farm_refs["message"].text,
		" button=", farm_refs["button"].text,
		" hub panel=", hp.position,
		" size=", hp.size, " name=", hp.name,
		" hub button=", hub_refs["button"].text)
	root.get_texture().get_image().save_png(
		"res://docs/shots/round177_farm_panel_%s.png"
		% suffix)
	print("SHOT round177 farm panel ", suffix)
	quit(0)
