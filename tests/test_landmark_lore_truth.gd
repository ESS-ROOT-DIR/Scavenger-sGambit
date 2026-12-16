extends SceneTree
## Landmark lore display truth: shown line belongs to the row
## the player stands at, not nearest-by-index.
## Run: godot --headless --fixed-fps 60 -s tests/test_landmark_lore_truth.gd

const Display := preload("res://game/landmark_lore_display.gd")
const LandmarkLore := preload("res://game/landmark_lore.gd")
const WorldLandmarks := preload("res://game/world_landmarks.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Every row, every act: standing at row i shows row i's line,
	# even when row 0 exists and is nearer by index.
	for act in 4:
		var rows := WorldLandmarks.landmarks(31337, act)
		for i in rows.size():
			var display = Display.new()
			display.reset(rows)
			var ev: Dictionary = display.update(rows[i]["position"])
			check("act %d row %d truth" % [act, i],
				ev["action"] == "show"
				and ev["lore_key"] == rows[i]["lore_key"]
				and ev["text"] == LandmarkLore.line(rows[i]["lore_key"]),
				ev)
	# Out of range shows nothing, all acts, center and corners.
	for act in 4:
		var display = Display.new()
		display.reset(WorldLandmarks.landmarks(99, act))
		for pos in [Vector2.ZERO, Vector2(55, 55), Vector2(-55, 0)]:
			check("out of range act %d %s" % [act, pos],
				display.update(pos)["action"] == "none")
	# Positive control: swapped rows actually fail truth. Stand at
	# row A position but with rows' keys swapped: shown key must
	# follow position's row, proving the check can catch mismatch.
	var rows: Array = []
	for seed_v in range(100):
		rows = WorldLandmarks.landmarks(seed_v, 1)
		if rows[0]["lore_key"] != rows[1]["lore_key"]:
			break
	var swapped: Array = []
	for row in rows:
		swapped.append(row.duplicate())
	var tmp = swapped[0]["lore_key"]
	swapped[0]["lore_key"] = swapped[1]["lore_key"]
	swapped[1]["lore_key"] = tmp
	var display = Display.new()
	display.reset(swapped)
	var ev: Dictionary = display.update(swapped[0]["position"])
	check("swapped row shows swapped key (control can fail)",
		ev["lore_key"] == swapped[0]["lore_key"]
		and ev["lore_key"] != rows[0]["lore_key"], ev)
	# Nearest wins when two rows in range: closer row's line.
	var pair = Display.new()
	pair.reset([
		{"position": Vector2(0, 0), "lore_key": "landmark.meadow.hut"},
		{"position": Vector2(4, 0), "lore_key": "landmark.meadow.camp"}])
	var pev: Dictionary = pair.update(Vector2(3.5, 0))
	check("nearest row wins", pev["lore_key"] == "landmark.meadow.camp", pev)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
