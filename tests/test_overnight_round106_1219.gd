extends SceneTree
## Round one hundred six: credits dedication.
## Micheal and Rook named professionally, dedication
## to his son kept first.
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn") \
		.instantiate()
	root.add_child(title)
	for i in 15:
		await process_frame
	var button: Button = title.find_child(
		"CreditsButton", true, false)
	check("credits button present", button != null)
	if button != null:
		button.pressed.emit()
	for i in 10:
		await process_frame
	var body: Label = title.find_child(
		"ComplianceBody", true, false)
	var credits := body.text if body != null else ""
	check("credits overlay opens", body != null)
	check("dedication to my son kept",
		credits.find("Dedicated to my son.") >= 0,
		credits)
	check("Micheal credited design and direction",
		credits.find(
			"Design and direction\nMicheal Langille") \
			>= 0, credits)
	check("Rook credited partner in crime",
		credits.find("Partner in crime\nRook") >= 0,
		credits)
	check("anonymous credit lines retired",
		credits.find("Built with a partner in crime") < 0
		and credits.find("Design and direction\nBuilt") < 0,
		credits)
	check("engine and music close kept",
		credits.find("Engine: Godot") >= 0
		and credits.find("Music is life.") >= 0,
		credits)
	var scroll := body.get_parent() as ScrollContainer \
		if body != null else null
	check("credits centered and fully visible",
		body != null
		and body.horizontal_alignment \
			== HORIZONTAL_ALIGNMENT_CENTER
		and scroll != null
		and body.size.y <= scroll.size.y + 1.0,
		[body.horizontal_alignment if body != null else -1,
			body.size if body != null else Vector2.ZERO,
			scroll.size if scroll != null else Vector2.ZERO])
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
