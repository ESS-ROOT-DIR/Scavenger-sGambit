extends SceneTree
## Landmark lore display isolation pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_landmark_lore_display.gd

const Display := preload("res://game/landmark_lore_display.gd")
const LandmarkLore := preload("res://game/landmark_lore.gd")
const WorldLandmarks := preload("res://game/world_landmarks.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var rows := WorldLandmarks.landmarks(4242, 0)
	var display = Display.new()
	display.reset(rows)
	# Far away: nothing shows (positive control baseline).
	check("far shows nothing",
		display.update(Vector2.ZERO)["action"] == "none")
	# Walk to a real landmark: its exact lore line shows.
	var row: Dictionary = rows[0]
	var ev: Dictionary = display.update(row["position"])
	check("approach shows lore", ev["action"] == "show", ev)
	check("shown text is the lore line",
		ev["text"] == LandmarkLore.line(row["lore_key"])
		and ev["text"] != LandmarkLore.FALLBACK, ev)
	check("no em dash in shown text", not ev["text"].contains("—"))
	check("is_showing true", display.is_showing())
	# Staying in range does not re-show.
	check("stay does not reshow",
		display.update(row["position"])["action"] == "none")
	# Hysteresis band: 7m still showing, 12m hides.
	var edge: Vector2 = row["position"] + Vector2(7, 0)
	check("hysteresis holds at 7m",
		display.update(edge)["action"] == "none" and display.is_showing())
	var far: Vector2 = row["position"] + Vector2(20, 0)
	var hide: Dictionary = display.update(far)
	check("leaving range hides",
		hide["action"] == "hide" and not display.is_showing(), hide)
	# Once per act: returning does not re-show same landmark.
	check("return does not reshow seen",
		display.update(row["position"])["action"] == "none")
	# Unknown key row falls back plainly.
	var weird = Display.new()
	weird.reset([{"position": Vector2(10, 0),
		"lore_key": "landmark.atlantis.dome"}])
	var wev: Dictionary = weird.update(Vector2(10, 0))
	check("unknown key fallback shows",
		wev["action"] == "show" and wev["text"] == LandmarkLore.FALLBACK, wev)
	# Reset clears seen: new act shows again.
	display.reset(rows)
	check("reset shows again",
		display.update(row["position"])["action"] == "show")
	# Call-site drift pins against live main.gd.
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check("toast call site exists", main_src.contains("func _show_toast"))
	check("process exists", main_src.contains("func _process(delta"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
