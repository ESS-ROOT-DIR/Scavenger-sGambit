extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var idx := main_text.find("func _on_player_died")
	var first := main_text.substr(idx, 1400)
	check("release_all before run_over on death", first.contains("release_all()")
		and first.find("release_all()") < first.find("_run_over = true")
		and first.find("release_all()") < first.find("_player_dying = true"))
	var adapter := FileAccess.get_file_as_string(
		"res://game/fishing_pond_adapter.gd")
	check("rare weight gated by flag", adapter.contains("if rare_fish and"))
	check("clear control no flag no weight",
		not adapter.contains("w *= 2.0\n\t\tweights") or adapter.contains("rare_fish"))
	var farm := FileAccess.get_file_as_string("res://game/farm.gd")
	check("farm sets rare from weather", farm.contains("pond.rare_fish"))
	print("failures: ", failures)
	quit(1 if failures else 0)
