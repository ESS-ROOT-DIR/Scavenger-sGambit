extends SceneTree
## Landmark lore pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_landmark_lore.gd

const LandmarkLore := preload("res://game/landmark_lore.gd")
const WorldLandmarks := preload("res://game/world_landmarks.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("no missing keys", LandmarkLore.missing_keys().is_empty(),
		LandmarkLore.missing_keys())
	check("expected keys count", LandmarkLore.expected_keys().size() >= 20,
		LandmarkLore.expected_keys().size())
	# Positive control: real landmark rows resolve to real lines,
	# never fallback, across acts and seeds.
	var fallback_hits := 0
	var lines_seen := {}
	for seed_v in [1, 42, 777, 2024]:
		for act in 4:
			for row in WorldLandmarks.landmarks(seed_v, act):
				var text := LandmarkLore.line(row["lore_key"])
				if text == LandmarkLore.FALLBACK:
					fallback_hits += 1
				lines_seen[text] = true
	check("rows never hit fallback", fallback_hits == 0, fallback_hits)
	check("lines actually vary", lines_seen.size() > 8, lines_seen.size())
	check("unknown key falls back plainly",
		LandmarkLore.line("landmark.atlantis.dome") == LandmarkLore.FALLBACK
		and not LandmarkLore.has_line("landmark.atlantis.dome"))
	# No em dashes in finished text, lines are one sentence-ish.
	for key in LandmarkLore.LINES:
		var text: String = LandmarkLore.LINES[key]
		check("line clean " + key,
			not text.contains("—") and text.length() > 20
			and text.length() < 110, text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
