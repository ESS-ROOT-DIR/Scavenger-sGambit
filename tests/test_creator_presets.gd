extends SceneTree
## Micheal 2026-12-18: My Scavenger Creator love. Sliders
## left phantom copies (preview never freed in _rebuild);
## a male and a female preset; a few looks each, colour
## and style together.
## Run: godot --headless -s tests/test_creator_presets.gd

const Vessel := preload("res://game/vessel.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Phantom: ten rebuilds (slider ticks) leave exactly one
	# preview body and one studio on the stage.
	var host := Node3D.new()
	root.add_child(host)
	var creator = Creator.install(host, {"mode": "player",
		"quality": "low", "panel": false,
		"data": Vessel.default_vessel()})
	for i in 10:
		var d: Dictionary = creator.data.duplicate(true)
		d["body"]["height"] = 0.9 + 0.02 * i
		creator.set_data(d)
	var previews := 0
	var studios := 0
	for child in creator.get_children():
		if child.name == "Studio":
			studios += 1
		elif child is Node3D:
			previews += 1
	check("slider rebuilds leave one body, no phantoms",
		previews == 1 and studios == 1,
		"previews=%d studios=%d" % [previews, studios])
	# Turntable facing survives a rebuild.
	creator._preview.rotation.y = 1.25
	creator.set_data(creator.data)
	check("rebuild keeps turntable facing",
		is_equal_approx(creator._preview.rotation.y, 1.25),
		creator._preview.rotation.y)
	host.queue_free()

	# Looks: male/female bases plus four looks each, every
	# one valid, buildable, signature-free, and distinct.
	check("ten starting looks, male and female first",
		Vessel.LOOKS.size() == 10
		and Vessel.LOOKS[0][0] == "male"
		and Vessel.LOOKS[1][0] == "female", Vessel.LOOKS)
	var seen := {}
	var all_valid := true
	for look in Vessel.LOOKS:
		var data := Vessel.look_data(str(look[0]))
		var verdict: Dictionary = Creator.validate(data)
		if not verdict["ok"] \
				or data["accessory"]["signature"] != "none":
			all_valid = false
		seen[JSON.stringify(data)] = true
	check("every look validates, no god signature", all_valid)
	check("every look is a distinct person",
		seen.size() == Vessel.LOOKS.size(), seen.size())
	var male := Vessel.look_data("male")
	var female := Vessel.look_data("female")
	check("female preset reads female, male reads male",
		float(female["body"]["hip"]) > float(male["body"]["hip"])
		and float(female["body"]["shoulder"])
			< float(male["body"]["shoulder"])
		and female["hair"]["style"] == "long"
		and female["hair"]["facial"] == "none"
		and male["hair"]["facial"] != "none",
		[female["body"], male["body"]])
	var huntress := Vessel.look_data("female_huntress")
	check("look carries colour and style together",
		huntress["hair"]["style"] == "ponytail"
		and huntress["hair"]["color"] == "8a4a26"
		and huntress["outfit"]["primary"] == "4a6a52",
		huntress["hair"])

	# Hub: buttons exist, applying a look swaps the person,
	# keeps the name, and the panel rebuilds on the new body.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._meta.vessel_data = Vessel.default_vessel()
	hub._meta.vessel_data["name"] = "Keep Me"
	hub._open_vessel_creator()
	await process_frame
	var buttons := 0
	for look in Vessel.LOOKS:
		if hub._vessel_layer.get_node_or_null(
				"VesselLook_" + str(look[0])) != null:
			buttons += 1
	check("hub shows every starting look button",
		buttons == Vessel.LOOKS.size(), buttons)
	hub._apply_vessel_look("female_huntress")
	await process_frame
	await process_frame
	check("applying a look swaps person, keeps name",
		hub._vessel_creator != null
		and hub._vessel_creator.data["hair"]["style"]
			== "ponytail"
		and Vessel.display_name(hub._meta.vessel_data)
			== "Keep Me",
		hub._meta.vessel_data.get("hair", {}))
	var bodies := 0
	for child in hub._vessel_creator.get_children():
		if child is Node3D and child.name != "Studio":
			bodies += 1
	check("reopened creator has one body", bodies == 1, bodies)
	hub._close_vessel_creator()
	print("failures ", failures)
	quit(1 if failures > 0 else 0)
