extends SceneTree
## Round thirty-two (Micheal 2026-12-20 04:12):
## portrait and pencil edit inside the homestead
## panel; Play lands on match selection, never class
## selection, even with a stale death-return flag.
const Meta := preload("res://game/meta.gd")
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func texts(node: Node) -> Array:
	var out: Array = []
	for b in node.find_children("*", "Button",
			true, false):
		out.append(b.text)
	return out

func button_with(node: Node, prefix: String) -> Button:
	for b in node.find_children("*", "Button",
			true, false):
		if b.text.begins_with(prefix):
			return b
	return null

func _init() -> void:
	root.size = Vector2i(1280, 720)
	# Hub: portrait + pencil in Google Play card only
	# (Micheal 2026-12-20 10:12 EST, duplicate removed).
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	var panel = hub.find_child("HubFarmPanel",
		true, false)
	check("positive control homestead panel present",
		panel != null)
	var face = hub.find_child("ProfileFace",
		true, false)
	var pencil = hub.find_child(
		"ProfileEditButton", true, false)
	check("creator face portrait in profile card",
		face != null and face.visible
		and panel.find_child("HomesteadFace",
			true, false) == null)
	check("pencil edit in profile card, small",
		pencil != null and pencil.visible
		and pencil.text == "✎"
		and pencil.custom_minimum_size.x <= 48
		and pencil.custom_minimum_size.y <= 48)
	check("pencil adjacent to portrait",
		face != null and pencil != null
		and absf(pencil.get_global_rect().position.x
			- face.get_global_rect().end.x) <= 24.0,
		[face, pencil])
	check("portrait and pencil inside profile rect",
		panel != null and face != null
		and pencil != null
		and hub.find_child("ProfilePanel", true,
			false).get_global_rect().encloses(
			face.get_global_rect())
		and hub.find_child("ProfilePanel", true,
			false).get_global_rect().encloses(
			pencil.get_global_rect()))
	check("positive control Farm button stays in panel",
		panel != null
		and texts(panel).has("Farm"), texts(hub))
	if pencil:
		pencil.pressed.emit()
		await process_frame
		check("pencil opens vessel creator",
			hub.find_child("CreatorUI", true,
				false) != null)
	hub.queue_free()
	await process_frame
	# Matches entry with stale death-return flag:
	# Play must land on match selection.
	var backup := ""
	if FileAccess.file_exists(Meta.PATH):
		backup = FileAccess.get_file_as_string(
			Meta.PATH)
	var m = Meta.new()
	m.load_meta()
	m.death_return = true
	m.save_meta()
	var matches = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	await process_frame
	await process_frame
	var t := texts(matches)
	check("Play entry is match selection Acts Endless",
		t.has("Acts") and t.has("Endless"), t)
	check("match selection shows Shard Shop",
		button_with(matches, "Shard Shop") != null, t)
	check("match selection shows difficulty buttons",
		matches.find_child("DifficultyNormal",
			true, false) != null)
	check("match selection is not class selection",
		button_with(matches, "Seed:") == null, t)
	var acts := button_with(matches, "Acts")
	if acts:
		acts.pressed.emit()
		await process_frame
		t = texts(matches)
		check("Acts opens class selection",
			button_with(matches, "Seed:") != null, t)
		var back := button_with(matches, "Back")
		if back:
			back.pressed.emit()
			await process_frame
			t = texts(matches)
			check("Back from classes returns match selection",
				t.has("Acts")
				and button_with(matches,
					"Shard Shop") != null, t)
	matches.queue_free()
	if backup != "":
		var f := FileAccess.open(Meta.PATH,
			FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	print("failures: ", failures)
	quit(1 if failures else 0)
