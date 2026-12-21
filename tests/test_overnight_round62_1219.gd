extends SceneTree
## Round sixty-two (Micheal 2026-12-21 05:33): "I don't
## know why we have a hitbox on the side of the plots to
## begin with we didn't before and it was beautiful. And
## now my guy is walking around all funky"
## Plot beds are mesh only again: no side hitbox, walk
## straight through/over a plot at ground height, no
## step-up teleport, no stuck edge. Slope plant tilt is
## for steep Act faces only; gentle farm ground walks
## upright, no funky lean. Steep plant stays (control).
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")
const SlopePlant := preload(
	"res://addons/slope_plant/slope_plant.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	# Flat ground, one seeded plot bed at origin.
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var gshape := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(30, 1, 30)
	gshape.shape = gbox
	gshape.position.y = -0.5
	ground.add_child(gshape)
	root.add_child(ground)
	var refs := PlotStages.build(root, "seeded",
		Vector3.ZERO, "herb")
	check("plot bed carries no collision body",
		refs["root"].get_node_or_null(
			"BedCollision") == null)
	var bodies := 0
	for child in refs["root"].get_children():
		if child is StaticBody3D:
			bodies += 1
	check("plot bed has zero static bodies",
		bodies == 0, bodies)
	# Soil mesh still there (positive control: bed reads).
	var soil := 0
	for child in refs["root"].get_children():
		if child.name == "Soil":
			soil += 1
	check("plot soil mesh still built", soil == 1, soil)

	# Walk straight through the plot: crosses centre and
	# out the far side, height stays at ground level the
	# whole way (no step-up lift, no stuck edge).
	var player: CharacterBody3D = load(
		"res://game/player.gd").new()
	player.position = Vector3(0, 0.05, 3.0)
	root.add_child(player)
	await physics_frame
	await physics_frame
	player.move_yaw = 0.0
	player.move_input = Vector2(0, 1)
	var max_y := 0.0
	var crossed := false
	for i in 240:
		await physics_frame
		max_y = maxf(max_y, player.position.y)
		if player.position.z < -2.0:
			crossed = true
			break
	check("player walks through plot to far side",
		crossed, player.position)
	check("player height stays ground level in plot",
		max_y < 0.12, max_y)
	player.move_input = Vector2.ZERO

	# Gentle farm slopes walk upright: plant is plain
	# yaw at 5, 10, and 15 degrees, offset untouched.
	for deg in [5.0, 10.0, 15.0]:
		var n := Vector3(sin(deg_to_rad(deg)),
			cos(deg_to_rad(deg)), 0).normalized()
		var planted: Dictionary = SlopePlant.plant(
			n, 0.0, true)
		var up: Vector3 = planted["basis"] * Vector3.UP
		check("gentle %ddeg slope walks upright" % int(deg),
			up.y > 0.999
			and planted["offset"] == Vector3(0, 0.85, 0),
			[up, planted["offset"]])
	# Steep Act face still plants (positive control,
	# round fifty-six law intact) and caps near 24.
	var steep := Vector3(sin(deg_to_rad(60.0)),
		cos(deg_to_rad(60.0)), 0).normalized()
	var steep_planted: Dictionary = SlopePlant.plant(
		steep, 0.0, true)
	var steep_up: Vector3 = steep_planted["basis"] \
		* Vector3.UP
	var steep_deg := rad_to_deg(acos(
		clampf(steep_up.y, -1.0, 1.0)))
	check("steep 60deg face still plants, capped",
		steep_deg > 10.0 and steep_deg <= 25.0,
		steep_deg)
	# Flat and airborne plain (controls).
	check("flat plant plain",
		SlopePlant.plant(Vector3.UP, 0.0, true)["offset"]
			== Vector3(0, 0.85, 0))
	check("airborne plant plain",
		SlopePlant.plant(steep, 0.0, false)["offset"]
			== Vector3(0, 0.85, 0))

	# Mailbox delete (Micheal 2026-12-21 05:37): test
	# mails worked, mailbox looks good, delete button
	# per mail, delete all read, no close button, click
	# off anywhere closes is the standard.
	var m = Meta.new()
	var keep_unread := {"kind": "note", "sender": "a",
		"body": "unread", "read": false}
	var read_one := {"kind": "note", "sender": "b",
		"body": "read", "read": true}
	var read_two := {"kind": "note", "sender": "c",
		"body": "read2", "read": true}
	var unclaimed := {"kind": "grant", "sender": "d",
		"body": "grant", "read": true,
		"grant": {"claimed": false, "claim_id": "x1"}}
	m.mail = [keep_unread, read_one, read_two, unclaimed]
	check("delete all read removes read mail only",
		m.delete_read_mail() == 2
		and m.mail.size() == 2
		and m.mail.has(keep_unread), m.mail)
	check("delete all read keeps unclaimed grant",
		m.mail.has(unclaimed), m.mail)
	check("delete individual mail removes just it",
		m.delete_mail(keep_unread)
		and m.mail.size() == 1
		and m.mail.has(unclaimed), m.mail)
	check("delete missing mail refuses",
		not m.delete_mail(keep_unread), m.mail)
	# UI structure on the live farm panel.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 20:
		await process_frame
	farm.meta.mail = [
		{"kind": "note", "sender": "a", "body": "one",
			"read": true},
		{"kind": "note", "sender": "b", "body": "two",
			"read": false}]
	farm._show_mail_panel()
	for i in 5:
		await process_frame
	var panel: Node = farm.bag_panel
	var deletes := 0
	var close_texts := 0
	var stack: Array = [panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n.name == "MailDeleteButton":
			deletes += 1
		if n is Button and (n.text == "Close"
				or n.name == "PanelClose"):
			close_texts += 1
	check("mailbox delete button per mail",
		deletes == 2, deletes)
	check("mailbox has no close button",
		close_texts == 0, close_texts)
	check("mailbox delete all read button present",
		panel.find_child("MailDeleteAllReadButton",
			true, false) != null)
	check("mailbox click-off overlay present",
		farm.find_child("MailPanelOverlay",
			true, false) != null)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
