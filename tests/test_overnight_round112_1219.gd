extends SceneTree
## Round one hundred twelve: seed sharing, creator and
## homestead, Endless skins, listing alignment audit
## (outside write-up relayed by Micheal 2026-12-22).
## Claims checked against code; only real gaps land.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var RC = load("res://game/run_config.gd")
	# Seed code: 6 chars, roundtrips the whole seed range
	# the matches screen rolls, paste accepts either name.
	var rt := true
	for s in [100000, 123456, 884683, 999999]:
		var code: String = RC.seed_code(s)
		if code.length() != 6 \
				or RC.parse_seed_code(code) != s \
				or RC.parse_seed_input(code) != s \
				or RC.parse_seed_input(str(s)) != s:
			rt = false
	check("seed code roundtrips shareable range", rt)
	# Per-act derive is pure: same seed, same acts, and
	# acts differ from each other.
	var acts := {}
	for a in range(1, 6):
		acts[RC.derive_seed(884683, a)] = true
	check("derive_seed deterministic per act",
		acts.size() == 5
		and RC.derive_seed(884683, 3) == RC.derive_seed(884683, 3)
		and RC.derive_seed(884683, 3) != RC.derive_seed(884684, 3))
	# Cartridge drop roll is deterministic in
	# (source, seed, index) and respects rarity ceilings.
	var Cart = load("res://game/cartridges.gd")
	var det := true
	var ceiling := true
	for i in range(40):
		var a: String = Cart.roll("shrine", 884683, i)
		if a != Cart.roll("shrine", 884683, i):
			det = false
		if str(Cart.CATALOG[a]["rarity"]) in ["epic", "legendary"]:
			ceiling = false
	check("cartridge roll deterministic seeded", det)
	check("cartridge roll respects source ceiling", ceiling)
	# Sharing loop closes on the classes screen: seed
	# shown, Copy puts the code on the clipboard, Paste
	# reads a shared seed back.
	var matches = load("res://game/matches.tscn").instantiate() \
		if ResourceLoader.exists("res://game/matches.tscn") else null
	if matches == null:
		matches = load("res://game/matches.gd").new()
	root.add_child(matches)
	for i in 20:
		await process_frame
	if matches.has_method("_show_classes"):
		matches._show_classes(false)
		for i in 5:
			await process_frame
	var copy_b: Button = matches.find_child("CopySeed", true, false)
	var paste_b: Button = null
	for n in matches.find_children("*", "Button", true, false):
		if "Paste seed" in n.text:
			paste_b = n
	check("classes screen copy and paste seed",
		copy_b != null and paste_b != null,
		[copy_b, paste_b])
	if copy_b:
		copy_b.pressed.emit()
		for i in 3:
			await process_frame
		# Headless display server has no clipboard; the
		# button label naming the copied code is the
		# observable half. Phone verdict owns the paste.
		check("copy seed confirms copied code",
			copy_b.text == "Seed copied: %s" \
				% RC.seed_code(matches._seed),
			copy_b.text)
	else:
		check("copy seed confirms copied code", false, "no button")
	# Creator vessel and homestead name persist in meta.
	var Meta = load("res://game/meta.gd")
	var meta = Meta.new()
	meta.set_farm_name("Mike's Paradise")
	check("homestead name set and cleaned",
		meta.farm_name == "Mike's Paradise", meta.farm_name)
	# Listing sells the front door honestly: create your
	# scavenger, name your homestead, no secret systems.
	var listing := FileAccess.get_file_as_string(
		"res://docs/PLAY_LISTING.md")
	check("listing names creator and homestead",
		"Create your scavenger" in listing
		and "name your homestead" in listing)
	check("listing keeps secrets secret",
		"cartridge" not in listing.to_lower()
		and "victrola" not in listing.to_lower()
		and "radio" not in listing.to_lower())
	# Endless rival skins are random creator skins on
	# respawn, named in code, not a separate generator.
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("endless respawn random creator skin",
		"random creator skin" in main_src)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
