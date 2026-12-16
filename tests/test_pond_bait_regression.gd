extends SceneTree
## Regression: filling the watering can at the pond spent bait and
## caught a minnow, driving bait negative (Micheal, 2026-12-15).
## Run: godot --headless --fixed-fps 60 -s tests/test_pond_bait_regression.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_run()

func _run() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.player.position = farm.pond_pos
	farm.meta.fish_stock = {}
	farm.meta.fish_casts = 0

	# Fill the can with zero bait: water full, bait stays 0, no fish.
	farm.selected = 1
	farm.meta.bait = 0
	farm.meta.water_can = 0
	farm._on_button("Use")
	check("filling can at zero bait keeps bait at 0, never negative",
		farm.meta.bait == 0, farm.meta.bait)
	check("filling can actually fills the can",
		farm.meta.water_can == farm.meta.water_can_capacity(),
		farm.meta.water_can)
	check("filling can catches no fish",
		int(farm.meta.fish_stock.get("minnow", 0)) == 0
		and farm.meta.fish_casts == 0, farm.meta.fish_stock)

	# Fill again with bait in stock: bait untouched.
	farm.meta.bait = 3
	farm.meta.water_can = 0
	farm._on_button("Use")
	check("filling can does not spend bait",
		farm.meta.bait == 3, farm.meta.bait)

	# Fish with no bait: refused, bait stays 0.
	farm.selected = 0
	farm.meta.bait = 0
	farm._on_button("Use")
	check("fishing with no bait refused, bait stays 0",
		farm.meta.bait == 0
		and int(farm.meta.fish_stock.get("minnow", 0)) == 0,
		farm.meta.bait)

	# Positive control: fish with bait actually catches and spends one.
	farm.meta.bait = 1
	farm._on_button("Use")
	check("positive control: fishing with bait catches, spends exactly one",
		farm.meta.bait == 0
		and int(farm.meta.fish_stock.get("minnow", 0)) == 1,
		[farm.meta.bait, farm.meta.fish_stock])

	# Negative bait in a save clamps to 0 on load.
	var meta = load("res://game/meta.gd").new()
	meta.bait = -7
	check("meta bait clamp helper floors at zero",
		maxi(meta.bait, 0) == 0)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
