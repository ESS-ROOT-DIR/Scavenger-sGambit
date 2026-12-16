extends SceneTree
## Landmark placement collision audit across seeds/acts.
## Run: godot --headless --fixed-fps 60 -s tests/test_landmark_collision.gd

const WorldLandmarks := preload("res://game/world_landmarks.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## Clearance audit for one row set. Returns violation strings.
func audit(rows: Array) -> Array:
	var bad: Array = []
	for row in rows:
		var pos: Vector2 = row["position"]
		# Spawn ring: 8 pads r4 at 36m.
		for i in 8:
			var a := TAU * float(i) / 8.0
			var spawn := Vector2(cos(a), sin(a)) * 36.0
			if pos.distance_to(spawn) < 4.0 + 2.0:
				bad.append("spawn overlap " + str(row))
		# Structure ring: 6 anchors r9 pads at 24m.
		for i in 6:
			var a := TAU * float(i) / 6.0 + 0.4
			var anchor := Vector2(cos(a), sin(a)) * 24.0
			if pos.distance_to(anchor) < 9.0:
				bad.append("structure pad overlap " + str(row))
		# Shrine pad r6 center.
		if pos.length() < 6.0 + 2.0:
			bad.append("shrine overlap " + str(row))
	for i in rows.size():
		for j in range(i + 1, rows.size()):
			if rows[i]["position"].distance_to(rows[j]["position"]) \
					< WorldLandmarks.MIN_SPACING:
				bad.append("landmark overlap " + str(rows[i]))
	return bad

func _init() -> void:
	var total_rows := 0
	var violations: Array = []
	for seed_v in range(0, 2000, 37):
		for act in 4:
			var rows := WorldLandmarks.landmarks(seed_v, act)
			total_rows += rows.size()
			violations.append_array(audit(rows))
		for act in [4, 5, 9]:
			var rows := WorldLandmarks.landmarks(seed_v, act, true)
			total_rows += rows.size()
			violations.append_array(audit(rows))
	check("audit covered rows", total_rows > 1000, total_rows)
	check("zero overlaps across seeds/acts", violations.is_empty(),
		violations.slice(0, 3))
	# Positive controls: planted overlaps actually fail audit.
	var on_spawn := [{"position": Vector2(36, 0), "kind": "hut"}]
	check("planted spawn overlap fails", not audit(on_spawn).is_empty())
	var anchor := Vector2(cos(0.4), sin(0.4)) * 24.0
	check("planted structure overlap fails",
		not audit([{"position": anchor, "kind": "hut"}]).is_empty())
	check("planted shrine overlap fails",
		not audit([{"position": Vector2(2, 0), "kind": "hut"}]).is_empty())
	var pair := [{"position": Vector2(29, 0), "kind": "hut"},
		{"position": Vector2(30, 0), "kind": "camp"}]
	check("planted pair overlap fails", not audit(pair).is_empty())
	# And a clean planted row passes, audit is not always-fail.
	var clean := [{"position": Vector2(cos(1.0), sin(1.0)) * 29.5,
		"kind": "hut"}]
	check("clean row passes audit", audit(clean).is_empty(), audit(clean))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
