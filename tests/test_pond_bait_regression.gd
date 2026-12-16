extends SceneTree
## Regression: filling the watering can at the pond spent bait and
## caught a minnow, driving bait negative (Micheal, 2026-12-15).
## Current interface: position is the interface. In water fills,
## dock fishes, filling is just filling (Micheal, 2026-12-16).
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
	var pier: Dictionary = farm.layout["pier"]
	var dock: Vector2 = pier["landing"] + pier["dir"] * 3.0
	var water: Vector2 = pier["landing"] + pier["dir"] * 7.0
	farm.meta.fish_stock = {}
	farm.meta.water_can = 0
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 0}})
	farm.player.position = Vector3(water.x, -0.5, water.y)
	farm._on_button("Use")
	check("filling can at zero bait keeps bait at 0, never negative",
		farm.pond.bait_count("worm") == 0, farm.pond.bait_count("worm"))
	check("filling can actually fills the can",
		farm.meta.water_can == farm.meta.water_can_capacity(),
		farm.meta.water_can)
	check("filling can catches no fish",
		farm.meta.fish_total() == 0 and farm.pond.state() == "idle",
		farm.meta.fish_stock)
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 3}})
	farm.meta.water_can = 0
	farm._on_button("Use")
	check("filling can does not spend bait",
		farm.pond.bait_count("worm") == 3, farm.pond.bait_count("worm"))
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 0}})
	farm.player.position = Vector3(dock.x, 0.0, dock.y)
	farm._on_button("Use")
	check("fishing with no bait refused, bait stays 0",
		farm.pond.bait_count("worm") == 0
		and farm.pond.state() == "idle", farm.pond.state())
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 1}})
	farm._on_button("Use")
	check("positive control: dock with bait starts cast, bait unspent yet",
		farm.pond.state() == "sweeping"
		and farm.pond.bait_count("worm") == 1, farm.pond.state())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
