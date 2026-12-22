extends SceneTree
## Round one hundred twenty-nine: Dev News beside
## Credits, short description plus updates home, and
## small white build number bottom right.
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

func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn") \
		.instantiate()
	root.add_child(title)
	for i in 15:
		await process_frame
	var credits: Button = title.find_child(
		"CreditsButton", true, false)
	var news: Button = title.find_child(
		"DevNewsButton", true, false)
	check("dev news button present", news != null)
	check("dev news beside credits",
		credits != null and news != null
		and news.get_parent() == credits.get_parent()
		and news.get_index() == credits.get_index() + 1,
		[credits.get_index() if credits != null else -1,
			news.get_index() if news != null else -1])
	check("dev news label plain",
		news != null and news.text == "Dev News",
		news.text if news != null else "")
	var build: Label = title.find_child(
		"BuildNumber", true, false)
	var version := str(ProjectSettings.get_setting(
		"application/config/version", ""))
	check("build number reads project version",
		build != null and version != ""
		and build.text == "Build " + version,
		[build.text if build != null else "", version])
	check("build number small white bottom right",
		build != null
		and build.get_theme_font_size("font_size") < 17
		and build.get_theme_color("font_color") \
			== Color.WHITE
		and build.anchor_left == 1.0
		and build.anchor_top == 1.0
		and build.anchor_right == 1.0
		and build.anchor_bottom == 1.0
		and build.offset_right < 0.0
		and build.offset_bottom < 0.0
		and build.mouse_filter \
			== Control.MOUSE_FILTER_IGNORE,
		[build.get_theme_font_size("font_size") \
			if build != null else -1,
			build.get_theme_color("font_color") \
			if build != null else Color.BLACK,
			build.offset_right if build != null else 0.0,
			build.offset_bottom if build != null else 0.0])
	if news != null:
		news.pressed.emit()
	for i in 10:
		await process_frame
	var body: Label = title.find_child(
		"ComplianceBody", true, false)
	var text := body.text if body != null else ""
	check("dev news overlay opens", body != null)
	check("dev news short description",
		text.find("Dev News") >= 0
		and text.find("symmetric eco-race roguelite") >= 0
		and text.find("keep your relics") >= 0,
		text)
	check("dev news updates home",
		text.find("Updates") >= 0
		and text.find("Build " + version) >= 0,
		text)
	check("dev news keeps discoveries hidden",
		text.to_lower().find("cartridge") < 0
		and text.to_lower().find("victrola") < 0
		and text.to_lower().find("companion") < 0,
		text)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
