extends SceneTree
## Orbiting Blade Storm (Micheal, 2026-12-18): three blades,
## same speed, better skin. Live scene: grant the relic, tick
## orbitals, measure count/spacing/radius/speed/skin parts.
## Run: godot --headless --fixed-fps 60 -s tests/test_orbiting_blades.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var relic: Resource = null
	for r in main._relics:
		if r.id == "orbiting_blades":
			relic = r
	check("relic exists three blades",
		relic != null and int(relic.effects.get("orbitals", 0)) == 3,
		relic.effects if relic else "missing")
	main._grant_relic(relic)
	main._tick_orbitals(0.016)
	check("three blades live", main._orbitals.size() == 3,
		main._orbitals.size())
	var center: Vector3 = main._player.global_position
	var angles: Array = []
	for blade in main._orbitals:
		var off: Vector3 = blade.global_position - center
		angles.append(atan2(off.z, off.x))
		check("blade radius height exact",
			absf(Vector2(off.x, off.z).length()
				- main.BLADE_ORBIT_RADIUS) < 0.01
			and absf(off.y - main.BLADE_ORBIT_HEIGHT) < 0.01, off)
	angles.sort()
	var gaps := [angles[1] - angles[0], angles[2] - angles[1],
		angles[0] + TAU - angles[2]]
	for gap in gaps:
		check("even 120 spacing", absf(gap - TAU / 3.0) < 0.02, gaps)
	# Same speed: sample positions, wait real time, compare
	# angular travel per blade. One shared speed constant.
	var before: Array = []
	for blade in main._orbitals:
		var off: Vector3 = blade.global_position - center
		before.append(atan2(off.z, off.x))
	await create_timer(0.25).timeout
	main._tick_orbitals(0.016)
	var travels: Array = []
	for i in 3:
		var off: Vector3 = main._orbitals[i].global_position - center
		var d := atan2(off.z, off.x) - float(before[i])
		while d < -PI:
			d += TAU
		while d > PI:
			d -= TAU
		travels.append(d)
	check("all blades same speed",
		absf(travels[0] - travels[1]) < 0.02
		and absf(travels[1] - travels[2]) < 0.02, travels)
	# absf: under parallel load the 0.25s timer can stretch
	# past PI of travel and the angle wrap flips the sign.
	check("one shared speed constant",
		main.BLADE_ORBIT_SPEED == 3.2
		and absf(travels[0]) > 0.1, travels)
	# Skin: layered parts, not one box. Shared meshes.
	var blade0: Node3D = main._orbitals[0]
	check("blade skin layered parts", blade0.get_child_count() == 6,
		blade0.get_child_count())
	var mats := {}
	for part in blade0.get_children():
		mats[part.material_override] = true
		check("blade part shadow off culled",
			part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and part.visibility_range_end == 44.0)
	check("blade skin steel edge gold grip", mats.size() == 4,
		mats.size())
	check("blades share meshes",
		main._orbitals[0].get_child(0).mesh
			== main._orbitals[1].get_child(0).mesh)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
