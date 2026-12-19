extends SceneTree
## Music wiring truth, standalone.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	for track in ["SG_Home", "SG_Main", "SG_Farm", "SG_Acts"]:
		var path: String = "res://assets/audio/" + track + ".mp3"
		check(track + " exists loads", ResourceLoader.exists(path) and load(path) != null)
	var hub := FileAccess.get_file_as_string("res://game/hub.gd")
	var farm := FileAccess.get_file_as_string("res://game/farm.gd")
	var title := FileAccess.get_file_as_string("res://game/title.gd")
	check("hub requests SG_Main", hub.contains("SG_Main.mp3") and hub.contains("MusicLoop.make"))
	check("farm requests SG_Farm replay gap", farm.contains("SG_Farm.mp3") and farm.contains("create_timer(30.0)"))
	check("title requests SG_Home", title.contains("SG_Home.mp3"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
