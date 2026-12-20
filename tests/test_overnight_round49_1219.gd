extends SceneTree
## Round forty-nine (Micheal 2026-12-20 09:39 EST):
## title first screen vine+gem overlay border matching
## logo art, centered layout, Continue prominent,
## privacy/compliance footer professional.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _btn(title: Node, node_name: String) -> Button:
	return title.find_child(node_name, true, false) as Button

func _inside(inner: Rect2, outer: Rect2) -> bool:
	return outer.encloses(inner)

func _run() -> void:
	for view in [Vector2i(1600, 720), Vector2i(1280, 720),
			Vector2i(2400, 1080)]:
		root.size = view
		var title = load("res://game/title.tscn").instantiate()
		root.add_child(title)
		for i in 10:
			await process_frame
		var tag := "%dx%d" % [view.x, view.y]
		var border: Control = title.find_child(
			"TitleBorder", true, false)
		check(tag + " vine gem border present",
			border != null
			and border.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		var frame := Rect2(Vector2(28, 28),
			title.size - Vector2(56, 56))
		var cont := _btn(title, "ContinueButton")
		var new_game := _btn(title, "NewGameButton")
		var settings := _btn(title, "SettingsButton")
		check(tag + " menu buttons present",
			cont != null and new_game != null
			and settings != null)
		if cont != null and new_game != null \
				and settings != null:
			check(tag + " menu inside border",
				_inside(cont.get_global_rect(), frame)
				and _inside(new_game.get_global_rect(), frame)
				and _inside(settings.get_global_rect(), frame),
				[cont.get_global_rect(),
				new_game.get_global_rect(),
				settings.get_global_rect(), frame])
			var cx: float = title.size.x * 0.5
			check(tag + " menu centered",
				absf(cont.get_global_rect().get_center().x
					- cx) < 2.0
				and absf(new_game.get_global_rect()
					.get_center().x - cx) < 2.0)
			check(tag + " continue prominent",
				cont.size.y > new_game.size.y
				and cont.size.x >= new_game.size.x
				and cont.get_theme_font_size("font_size")
					> new_game.get_theme_font_size(
						"font_size"),
				[cont.size, new_game.size])
			check(tag + " fat touch targets",
				cont.size.y >= 56.0
				and new_game.size.y >= 48.0
				and settings.size.y >= 48.0)
		var privacy := _btn(title, "PrivacyButton")
		var terms := _btn(title, "TermsButton")
		var credits := _btn(title, "CreditsButton")
		check(tag + " compliance footer present",
			privacy != null and terms != null
			and credits != null)
		if privacy != null and terms != null \
				and credits != null:
			check(tag + " footer inside border bottom",
				_inside(privacy.get_global_rect(), frame)
				and _inside(terms.get_global_rect(), frame)
				and _inside(credits.get_global_rect(), frame)
				and privacy.get_global_rect().position.y
					> title.size.y * 0.8,
				[privacy.get_global_rect(), frame])
			check(tag + " footer fat targets",
				privacy.size.y >= 44.0
				and terms.size.y >= 44.0
				and credits.size.y >= 44.0)
		title.queue_free()
		await process_frame
	# Compliance overlays open with real text and close.
	root.size = Vector2i(1600, 720)
	var title2 = load("res://game/title.tscn").instantiate()
	root.add_child(title2)
	for i in 10:
		await process_frame
	for pair in [["PrivacyButton", "Privacy"],
			["TermsButton", "Terms"],
			["CreditsButton", "Credits"]]:
		var b := _btn(title2, pair[0])
		if b != null:
			b.pressed.emit()
		await process_frame
		var overlay: Control = title2.find_child(
			"ComplianceOverlay", true, false)
		var body: Label = title2.find_child(
			"ComplianceBody", true, false)
		check(pair[1] + " overlay opens with text",
			overlay != null and overlay.visible
			and body != null and body.text.length() > 40,
			body.text if body else "missing")
		var close := _btn(title2, "ComplianceClose")
		if close != null:
			close.pressed.emit()
		await process_frame
		check(pair[1] + " overlay closes",
			title2.find_child("ComplianceOverlay",
				true, false) == null)
	title2.queue_free()
	print("round49: %s, failures: %d"
		% ["ok" if failures == 0 else "red", failures])
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run.call_deferred()
