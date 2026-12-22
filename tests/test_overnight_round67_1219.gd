extends SceneTree
## Round sixty-seven (Micheal 2026-12-21 08:46 EST):
## reel and drag icons switched, all fish pull harder.
## Icon art files are right (reel art is a reel, drag
## art is a bobber); the switch is in when each shows.
## The button names the next move: released shows
## REEL (hold to reel in), held shows DRAG (ease off
## and let the drag work). Pull: released shore loss
## x1.5 every rarity, struggle multiplier kept.
const Session := preload("res://game/fishing_session.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _reeling(fish: String, rod: String = "twig") -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	var s = Session.new(rng)
	s.rod_id = rod
	s.fish_id = fish
	s._start_reel()
	s.reel_seconds = 20.0
	return s

func _init() -> void:
	# Icons switched: held shows DRAG, released REEL.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	farm.pond.session.state = "reeling"
	farm.touch.interact_held = true
	check("held shows DRAG icon",
		farm._action_label() == "DRAG", farm._action_label())
	farm.touch.interact_held = false
	check("released shows REEL icon",
		farm._action_label() == "REEL", farm._action_label())
	# Art itself is not swapped in the files.
	var icons: Dictionary = farm.touch._action_icons
	check("REEL art is the reel file",
		icons["REEL"].resource_path.ends_with("action_reel.png"),
		icons["REEL"].resource_path)
	check("DRAG art is the drag file",
		icons["DRAG"].resource_path.ends_with("action_drag.png"),
		icons["DRAG"].resource_path)
	check("positive control SET art untouched",
		icons["SET"].resource_path.ends_with("action_set.png"),
		icons["SET"].resource_path)
	farm.queue_free()
	for i in 3:
		await process_frame
	# All fish pull harder: calm released pull x1.5
	# over the old 1.3 / 2.6 / 3.9 shore per second.
	var fish := ["chub", "carp", "catfish"]
	var old_pull := [1.3, 2.6, 3.9]
	for r in 3:
		var s = _reeling(fish[r])
		s.set_holding(false)
		s.struggling = false
		s._struggle_t_ms = 0.0
		s._next_struggle_ms = 99999.0
		for i in 10:
			s.tick(100.0)
		var drop: float = 20.0 - s.shore_pct
		check("rarity %d calm pull harder" % r,
			absf(drop - old_pull[r] * 1.5) < 0.01,
			[drop, old_pull[r] * 1.5])
	# Struggle pull harder too, same 2.3 multiplier.
	for r in 3:
		var s = _reeling(fish[r])
		s.set_holding(false)
		s.struggling = true
		s._struggle_t_ms = 0.0
		for i in 5:
			s.tick(100.0)
		var drop: float = 20.0 - s.shore_pct
		check("rarity %d struggle pull harder" % r,
			absf(drop - old_pull[r] * 1.5 * 2.3 * 0.5) < 0.01,
			[drop, old_pull[r] * 1.5 * 2.3 * 0.5])
	# Positive control: holding still gains shore, the
	# harder pull only bites on release.
	var held = _reeling("catfish")
	held.set_holding(true)
	held.struggling = false
	held._next_struggle_ms = 99999.0
	for i in 10:
		held.tick(100.0)
	check("positive control holding gains shore",
		held.shore_pct > 20.0, held.shore_pct)
	# Positive control: right play still catches a
	# common on the twig rod, harder pull and all.
	var sim = _reeling("chub")
	sim.reel_seconds = 4.0
	var result := {}
	var guard := 0
	while sim.state == "reeling" and guard < 900:
		sim.set_holding(not sim.struggling
			and sim.tension < 85.0)
		result = sim.tick(50.0)
		guard += 1
	check("positive control common still catchable",
		result.get("event", "") == "caught", result)
	# Crafting menus click off anywhere close
	# (Micheal 2026-12-21): grill, cauldron, oven
	# each get a click-off overlay behind the panel;
	# a click on it closes menu and overlay.
	var farm2 = load("res://game/farm.tscn").instantiate()
	root.add_child(farm2)
	for i in 15:
		await process_frame
	for station in ["grill", "cauldron", "oven"]:
		farm2._show_bag(station, true)
		for i in 3:
			await process_frame
		var overlay: Control = farm2.find_child(
			"CraftPanelOverlay", true, false)
		check("%s menu click-off overlay" % station,
			overlay != null and farm2.bag_panel.visible)
		if overlay:
			var click := InputEventMouseButton.new()
			click.pressed = true
			click.button_index = MOUSE_BUTTON_LEFT
			overlay.gui_input.emit(click)
		for i in 3:
			await process_frame
		check("%s click off closes menu" % station,
			not farm2.bag_panel.visible
			and farm2.find_child("CraftPanelOverlay",
				true, false) == null)
	# Round 104 law: bag and shop click off too, every
	# farm panel. Positive control moved same count.
	farm2._show_bag("bag", true)
	for i in 3:
		await process_frame
	check("positive control bag click-off overlay",
		farm2.bag_panel.visible
		and farm2.find_child("CraftPanelOverlay",
			true, false) != null)
	farm2.queue_free()
	print("round67: failures: %d" % failures)
	quit(1 if failures else 0)
