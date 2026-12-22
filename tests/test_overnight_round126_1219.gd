extends SceneTree
## Round one hundred twenty-six (Micheal
## 2026-12-22): remove the top seed display
## from the classes screen corner. Copy seed
## and Paste seed stay, Back stays.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 20:
		await process_frame
	matches._show_classes(false)
	for i in 5:
		await process_frame
	var texts: Array = []
	for n in matches.find_children("*", "Button", true, false):
		texts.append(n.text)
	var seed_display := false
	for t in texts:
		if str(t).begins_with("Seed:"):
			seed_display = true
	check("no top seed display", not seed_display, texts)
	check("copy seed kept", "Copy seed" in texts, texts)
	check("paste seed kept", "Paste seed" in texts, texts)
	check("back kept", "Back" in texts, texts)
	var copy_b: Button = matches.find_child(
		"CopySeed", true, false)
	if copy_b:
		copy_b.pressed.emit()
		for i in 3:
			await process_frame
		check("copy still confirms code",
			copy_b.text.begins_with("Seed copied:"),
			copy_b.text)
	else:
		check("copy still confirms code", false, "no button")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
