extends SceneTree
## Edge smoke farm + farm name edit/save (Micheal
## 2026-12-19): match barrier particles confirmed via
## the shared toolkit, farm rim gets the same rising
## smoke; pencil icon on the HOME page farm panel
## renames the farm and saves, never on the farm.
## Run: godot --headless -s tests/test_edge_smoke_farm_name_1219.gd
const EdgeSmoke := preload(
	"res://addons/edge_smoke/edge_smoke.gd")
const Meta := preload("res://game/meta.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		_pass += 1
		print("PASS ", name)
	else:
		_fail += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	# Match rim positive control: toolkit at match
	# half-extent keeps Hero amount and +-60.5 streams.
	var host := Node3D.new()
	root.add_child(host)
	var match_streams := EdgeSmoke.build(host, 60.0,
		340, 58.0)
	var mpos: Array = []
	for p in match_streams:
		mpos.append(p.position)
	check("match smoke four streams at 60.5",
		match_streams.size() == 4
		and Vector3(0, 0.4, -60.5) in mpos
		and Vector3(60.5, 0.4, 0) in mpos
		and Vector3(0, 0.4, 60.5) in mpos
		and Vector3(-60.5, 0.4, 0) in mpos, mpos)
	check("match smoke hero amount rising",
		match_streams[0].amount == 340
		and match_streams[0].process_material \
			.direction.y > 0.99
		and match_streams[0].emitting,
		match_streams[0].amount)
	host.queue_free()
	await process_frame

	# Live farm: same smoke at the farm rim.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var streams: Array = farm.edge_smoke_refs
	var fpos: Array = []
	for p in streams:
		fpos.append(p.position)
	check("farm smoke four streams at 40.5 rim",
		streams.size() == 4
		and Vector3(0, 0.4, -40.5) in fpos
		and Vector3(40.5, 0.4, 0) in fpos
		and Vector3(0, 0.4, 40.5) in fpos
		and Vector3(-40.5, 0.4, 0) in fpos, fpos)
	check("farm smoke match density emitting",
		streams.size() == 4
		and streams[0].amount == 340
		and streams[0].emitting
		and streams[0].get_parent() == farm,
		streams[0].amount if streams.size() else "none")
	check("farm smoke spans side rising no gravity",
		streams.size() == 4
		and streams[0].process_material \
			.emission_box_extents.x >= 40.0
		and streams[0].process_material.direction.y > 0.99
		and streams[0].process_material \
			.gravity.length() < 0.01)

	# Farm name edit lives on home page, not farm
	# (Micheal 2026-12-19).
	var panel = farm.find_child("FarmStatusPanel",
		true, false)
	check("no edit icon on farm panel",
		panel != null and panel.find_child(
			"FarmNameEditButton", true, false) == null)
	var original: String = farm.meta.farm_name
	farm.queue_free()
	await process_frame
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	panel = hub.find_child("HubFarmPanel", true, false)
	var edit_b = panel.find_child("FarmNameEditButton",
		true, false) if panel else null
	var edit_row = panel.find_child("FarmNameEditRow",
		true, false) if panel else null
	var name_edit = panel.find_child("FarmNameEdit",
		true, false) if panel else null
	var save_b = panel.find_child("FarmNameSaveButton",
		true, false) if panel else null
	var title = panel.find_child("FarmPanelTitle",
		true, false) if panel else null
	check("edit icon on home farm panel",
		edit_b != null and edit_b.text == "✎"
		and edit_row != null and not edit_row.visible
		and save_b != null and save_b.text == "Save")
	if edit_b:
		edit_b.pressed.emit()
	check("edit icon opens name field prefilled",
		edit_row != null and edit_row.visible
		and name_edit != null
		and name_edit.text == original,
		name_edit.text if name_edit else "none")
	if name_edit and save_b:
		name_edit.text = "  Ember   Hollow Farm  "
		save_b.pressed.emit()
	await process_frame
	check("save renames farm and title",
		hub._meta.farm_name == "Ember Hollow Farm"
		and title != null
		and title.text == "🌾 Ember Hollow Farm"
		and edit_row != null and not edit_row.visible,
		[hub._meta.farm_name,
			title.text if title else "none"])
	# Persistence roundtrip on a temp save.
	var m = Meta.new()
	m.farm_name = "Ember Hollow Farm"
	m.save_meta("user://farm_name_pin.json")
	var m2 = Meta.new()
	m2.load_meta("user://farm_name_pin.json")
	check("farm name survives save load",
		m2.farm_name == "Ember Hollow Farm",
		m2.farm_name)
	check("blank name falls back default",
		Meta.clean_farm_name("   ") == "Homestead Farm"
		and Meta.clean_farm_name(null) == "Homestead Farm")
	check("long name capped 28",
		Meta.clean_farm_name(
			"123456789012345678901234567890").length()
			== 28)
	m2.wipe(0, false)
	check("new game wipe resets farm name",
		m2.farm_name == "Homestead Farm", m2.farm_name)
	# Restore the real save exactly as found.
	hub._meta.set_farm_name(original)
	hub.queue_free()
	print("EDGE SMOKE FARM NAME ", _pass, " PASS ",
		_fail, " FAIL")
	quit(1 if _fail else 0)
