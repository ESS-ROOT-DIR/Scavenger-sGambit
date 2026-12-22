extends SceneTree
## Round fifty-four (Micheal 10:42 EST): borders all
## perfect. A relic said hard to spot crouched and
## there is no crouching: no player-facing relic,
## skill, or passive text may promise a crouch.
## Credits dedication first. Round 106 superseded
## no-names: Micheal and Rook are credited by name.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _descriptions(dir_path: String) -> Array:
	var out := []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".tres"):
			var res: Resource = load(dir_path + "/" + f)
			if res != null:
				out.append([f, str(res.get("description"))])
	return out

func _run() -> void:
	# Every draftable relic description: no crouch.
	var relics := _descriptions("res://data/relics")
	check("relic pool loaded", relics.size() == 30,
		relics.size())
	var bad := []
	for pair in relics:
		if "crouch" in pair[1].to_lower():
			bad.append(pair[0])
	check("no relic text promises crouch", bad.is_empty(),
		bad)
	# Positive control: Glass Cannon still says its
	# real trade, back multiplier and half health.
	var glass: Resource = load(
		"res://data/relics/glass_cannon.tres")
	var gtext := str(glass.get("description"))
	check("glass cannon trade still stated",
		"+0.5" in gtext and "Half max health" in gtext,
		gtext)
	# Dormant skill descriptions get the same law so a
	# revival cannot reintroduce the lie.
	var skills := _descriptions("res://data/skills")
	check("skill pool loaded", skills.size() >= 20,
		skills.size())
	bad = []
	for pair in skills:
		if "crouch" in pair[1].to_lower():
			bad.append(pair[0])
	check("no skill text promises crouch", bad.is_empty(),
		bad)
	# Auto-level passive text, all classes, levels 2-10.
	var auto_levels = load("res://game/auto_levels.gd")
	bad = []
	for class_id in auto_levels.CLASSES:
		for level in range(2, 11):
			var text: String = auto_levels.detail(
				class_id, level) + " " \
				+ auto_levels.boost(class_id, level)
			if "crouch" in text.to_lower():
				bad.append(class_id + " L" + str(level))
	check("no passive text promises crouch",
		bad.is_empty(), bad)
	# Lilith L10 positive control: backstab and crit
	# numbers survive the reword.
	var lilith: String = auto_levels.detail("phantom", 10)
	check("lilith signature numbers kept",
		"5.5x" in lilith and "crit" in lilith, lilith)
	# Credits: dedication, Micheal and Rook named.
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn").instantiate()
	root.add_child(title)
	for i in 15:
		await process_frame
	var credits_btn: Button = title.find_child(
		"CreditsButton", true, false)
	check("credits button present", credits_btn != null)
	credits_btn.pressed.emit()
	for i in 10:
		await process_frame
	var body: Label = title.find_child(
		"ComplianceBody", true, false)
	check("credits overlay open", body != null)
	var text := body.text if body != null else ""
	check("dedication to my son present",
		"Dedicated to my son" in text, text)
	var named := []
	for person in ["Micheal Langille", "Rook"]:
		if person in text:
			named.append(person)
	for person in ["Courtenay", "Taylor", "Everett"]:
		if person in text:
			named.append("extra:" + person)
	check("credits name Micheal and Rook only",
		named.size() == 2, named)
	check("credits still credit the engine",
		"Godot" in text, text)
	# Positive control: privacy overlay still opens.
	var privacy_btn: Button = title.find_child(
		"PrivacyButton", true, false)
	privacy_btn.pressed.emit()
	for i in 10:
		await process_frame
	body = title.find_child("ComplianceBody", true, false)
	check("privacy overlay still opens",
		body != null and "Privacy Policy" in body.text)
	print("round54: %s, failures: %d"
		% ["ok" if failures == 0 else "red", failures])
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run.call_deferred()
