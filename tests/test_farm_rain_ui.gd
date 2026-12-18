extends SceneTree
## Micheal storm: farm raining sound, all UI gone, can't
## move, can't see rain. Root: _pellet.visible before creation
## aborted PC overlay build; terminal never existed, opening
## PC hid farm UI and zeroed movement with no exit. Rain
## particle AABB default 8m culled the sheet.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	check("farm ui visible", farm.ui != null and farm.ui.visible)
	check("farm touch visible", farm.touch != null and farm.touch.visible)
	check("pc terminal built", farm.farm_pc != null
		and farm.farm_pc._terminal != null
		and farm.farm_pc._use_button != null
		and farm.farm_pc._pellet != null)
	check("pc mode farm", farm.farm_pc.mode == "farm", farm.farm_pc.mode)
	# Rain visible sheet.
	farm.weather = "rain"
	farm._sky_fx(0.016)
	check("rain emitting", farm._rain_fx.emitting)
	check("rain aabb not culled", farm._rain_fx.visibility_aabb.size.x >= 80.0,
		farm._rain_fx.visibility_aabb)
	check("rain sfx playing", farm._rain_sfx.playing)
	# Movement works in rain.
	var start: Vector3 = farm.player.position
	farm.touch.stick = Vector2(0, -1)
	for i in 120:
		await physics_frame
	farm.touch.stick = Vector2.ZERO
	check("player moves in rain", farm.player.position.distance_to(start) > 2.0,
		[start, farm.player.position])
	# PC terminal opens and closes back to farm UI + movement.
	farm.farm_pc.open_terminal()
	await process_frame
	check("terminal opens", farm.farm_pc.mode == "terminal"
		and farm.farm_pc._terminal.visible)
	farm.farm_pc.back()
	await process_frame
	await process_frame
	check("terminal closes ui back", farm.farm_pc.mode == "farm"
		and farm.ui.visible and farm.touch.visible,
		[farm.farm_pc.mode, farm.ui.visible, farm.touch.visible])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
