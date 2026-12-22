extends SceneTree
## Round one hundred thirty-two (Micheal 2026-12-22
## 17:46 EST): deleting a mail item darkens the
## screen each time, daylight updates on the farm
## but the light does not move dynamically, plots
## do not appear until leaving and coming back, and
## moving the character made it brighter faster.
var failures := 0
var passes := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	_run.call_deferred()
func _dim_layers(farm: Node) -> int:
	var n := 0
	for c in farm.ui.get_children():
		if c is ColorRect:
			n += 1
	return n
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	# Mail delete: one dim layer however many deletes.
	# The refresh rebuilds panel + overlay in the same
	# frame; a queue_freed sibling forces an auto-rename
	# that hides the new overlay from find_child, so
	# every delete stacked another 0.25 black sheet and
	# each movement tap peeled one back off.
	farm.meta.mail = []
	for k in 4:
		farm.meta.mail.append({"kind": "note",
			"sender": "s%d" % k, "body": "b",
			"read": true})
	farm._show_mail_panel()
	await process_frame
	check("mail panel one dim layer",
		_dim_layers(farm) == 1, _dim_layers(farm))
	for k in 3:
		var del_b: Button = farm.bag_panel.find_child(
			"MailDeleteButton", true, false)
		del_b.pressed.emit()
		await process_frame
	check("mail deletes never stack dim layers",
		_dim_layers(farm) == 1
		and farm.meta.mail.size() == 1,
		[_dim_layers(farm), farm.meta.mail.size()])
	farm._clear_mail_overlay()
	await process_frame
	check("mail overlay clear leaves no dim layer",
		_dim_layers(farm) == 0, _dim_layers(farm))
	# Daylight moves while standing on the farm: sun
	# pitch/yaw, sky, sun energy, and ambient follow
	# the game hour continuously, no phase snap.
	farm.weather = "clear"
	farm._lightning_flash = 0.0
	farm.set("_sky_hour", 8.0)
	farm._sky_fx(0.016)
	var morning_pitch: float = farm._sun.rotation_degrees.x
	var morning_yaw: float = farm._sun.rotation_degrees.y
	var morning_sky: Color = farm._env_res.background_color
	farm.set("_sky_hour", 16.0)
	farm._sky_fx(0.016)
	var evening_yaw: float = farm._sun.rotation_degrees.y
	farm.set("_sky_hour", 12.0)
	farm._sky_fx(0.016)
	check("sun moves across the farm day",
		absf(evening_yaw - morning_yaw) > 20.0
		and farm._sun.rotation_degrees.x < morning_pitch - 10.0,
		[farm._sun.rotation_degrees, morning_pitch,
			morning_yaw, evening_yaw])
	var noon_energy: float = farm._sun.light_energy
	var noon_ambient: float = \
		farm._env_res.ambient_light_energy
	farm.set("_sky_hour", 18.0)
	farm._sky_fx(0.016)
	check("dusk dims below noon dynamically",
		farm._sun.light_energy < noon_energy
		and farm._env_res.ambient_light_energy < noon_ambient
		and farm._env_res.background_color != morning_sky,
		[farm._sun.light_energy, noon_energy])
	farm.set("_sky_hour", 6.9)
	farm._sky_fx(0.016)
	var before_boundary: float = farm._sun.light_energy
	farm.set("_sky_hour", 7.1)
	farm._sky_fx(0.016)
	check("no light snap at phase boundary",
		absf(farm._sun.light_energy - before_boundary) < 0.1,
		[before_boundary, farm._sun.light_energy])
	farm.set("_sky_hour", 1.0)
	farm._sky_fx(0.016)
	check("night stays properly dark",
		farm._env_res.ambient_light_energy <= 0.15
		and farm._sun.light_energy < 0.2,
		[farm._env_res.ambient_light_energy,
			farm._sun.light_energy])
	# Bought plot appears live: field syncs to the
	# owned count without leaving the farm.
	var before: int = farm.plot_pos.size()
	if farm.meta.plot_count < 8:
		farm.meta.plot_count += 1
		while farm.meta.farm_plots.size() \
				< farm.meta.plot_count:
			farm.meta.farm_plots.append(
				{"state": "empty", "planted_at": 0})
		farm._refresh_crops()
		await process_frame
		check("new plot bed appears without re-entering",
			farm.plot_pos.size() == before + 1
			and farm.crop_nodes.size() == farm.plot_pos.size()
			and farm.crop_nodes[before] != null,
			[before, farm.plot_pos.size()])
		if farm.plot_pos.size() > before:
			farm.player.position = farm.plot_pos[before] \
				+ Vector3(0, 0.5, 0)
		check("new plot is interactable live",
			farm.plot_pos.size() > before
			and farm._nearest_plot() == before,
			farm._nearest_plot())
	else:
		check("new plot bed appears without re-entering",
			false, "save already at field cap")
		check("new plot is interactable live",
			false, "save already at field cap")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
