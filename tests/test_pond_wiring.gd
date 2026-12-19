extends SceneTree
## Pond wiring pins against the real farm scene: water fills only,
## dock fishes through the adapter, bag buys bait with gold.
## Run: godot --headless --fixed-fps 60 -s tests/test_pond_wiring.gd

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
	var landing: Vector2 = pier["landing"]
	var dir: Vector2 = pier["dir"]
	var dock_at: Vector2 = landing + dir * 3.0

	# In the water: fill only, bait untouched, no fish.
	farm.player.position = farm.pond_pos
	farm.meta.water_can = 0
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 3}})
	farm.meta.fish_stock = {}
	farm._on_button("Use")
	check("water fill fills can, spends no bait, catches nothing",
		farm.meta.water_can == farm.meta.water_can_capacity()
		and farm.pond.bait_count("worm") == 3
		and farm.meta.fish_stock.is_empty(),
		[farm.meta.water_can, farm.pond.bait_count("worm")])

	# On the dock with no bait: plain refusal, never negative.
	farm.player.position = Vector3(dock_at.x, 0.0, dock_at.y)
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 0}})
	farm._on_button("Use")
	check("dock zero bait refuses, bait stays zero",
		farm.pond.state() == "idle"
		and farm.pond.bait_count("worm") == 0
		and farm.hud_prompt.text == "", farm.pond.state())

	# Positive control: dock cast runs the real minigame.
	# Pin the pond RNG: it seeds from world_seed, which a
	# fresh save rolls, and some rolls snap the line even
	# with perfect easing at coarse ticks.
	farm.pond._rng.seed = 1219
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 5}})
	farm._on_button("Use")
	check("positive control: dock Use starts a cast sweep",
		farm.pond.state() == "sweeping", farm.pond.state())
	farm._apply_pond(farm.pond.tick(600.0))
	farm._on_button("Use") # lock cast at centre-ish
	check("second tap locks cast into waiting",
		farm.pond.state() == "waiting", farm.pond.state())
	var guard := 0
	while farm.pond.state() == "waiting" and guard < 400:
		farm._apply_pond(farm.pond.tick(100.0))
		guard += 1
	check("bite arrives on the dock", farm.pond.state() == "bite",
		farm.pond.state())
	farm._on_button("Use") # hook -> fish on, hold to reel
	check("hook puts fish on, reeling state",
		farm.pond.state() == "reeling", farm.pond.state())
	farm.pond.set_holding(true)
	guard = 0
	while farm.pond.state() == "reeling" and guard < 4000:
		# Ease off during struggles like a player would,
		# at frame-size ticks: 100 ms steps let tension
		# spike a whole step before the ease lands.
		farm.pond.set_holding(not farm.pond.session.struggling)
		farm._apply_pond(farm.pond.tick(25.0))
		guard += 1
	check("hold-reel resolves, exactly one bait spent, fish stocked",
		farm.pond.state() == "idle"
		and farm.pond.bait_count("worm") == 4
		and farm.meta.fish_total() >= 1,
		[farm.pond.bait_count("worm"), farm.meta.fish_stock])
	check("meta fragments persisted from adapter",
		int(farm.meta.bait_stock.get("worm", -1)) == 4
		and farm.meta.bait == 4, farm.meta.bait_stock)

	# Bag buys bait with gold through the selection rows.
	farm.meta.gold = 200 ## worm 20g x5 after economy x10
	var bought: Dictionary = farm.gear_ui.buy_bait("worm", 5,
		{"shards": farm.meta.shards, "gold": farm.meta.gold,
		"embers": farm.meta.embers})
	check("positive control: gold buys worms into pond stock",
		bought.ok and bought.currency == "gold"
		and farm.pond.bait_count("worm") == 9, bought)

	# Walk away stops fishing, pole unsticks.
	farm._on_button("Use")
	farm._process(0.016)
	var was_fishing: bool = farm.pond.state() != "idle"
	farm.player.position += Vector3(6, 0, 0)
	farm._process(0.016)
	check("positive control: walking away stops fishing, pole hides",
		was_fishing and farm.pond.state() == "idle"
		and (farm.tool == null or not farm.tool.visible)
		and not farm.line_mesh.visible and not farm.bobber.visible
		and not farm.fish_shadow.visible and not farm.reel_bar.visible,
		[farm.pond.state(), farm.tool.visible if farm.tool else false])

	# Micheal: fish-shaped silhouette, graded pole angle.
	# 2026-12-17: horizontal-to-vertical was too fast and easy;
	# ease-out front-loaded the travel, so the pin now locks
	# ease-in-out: slow start, half travel at half lift, soft top.
	var FarmScript := preload("res://game/farm.gd")
	var a0: float = FarmScript.pole_angle(0.0)
	var a1: float = FarmScript.pole_angle(0.25)
	var a2: float = FarmScript.pole_angle(0.5)
	var a3: float = FarmScript.pole_angle(0.75)
	var a4: float = FarmScript.pole_angle(1.0)
	check("pole angle ease-in-out slow early graded late",
		a0 == 0.0 and a1 > a0 and a2 > a1 and a3 > a2 and a4 > a3
		and a1 < a4 * 0.2 and a2 > a4 * 0.45 and a2 < a4 * 0.55
		and (a2 - a1) > (a1 - a0) and (a3 - a2) > (a4 - a3)
		and a4 > 1.4,
		[a0, a1, a2, a3, a4])
	check("fish shadow is silhouette body+single-tail+dorsal not circle",
		farm.fish_shadow.get_child_count() == 3,
		farm.fish_shadow.get_child_count())
	check("pole fight graded easy stands hard stays horizontal",
		FarmScript.pole_angle(0.5, 0.0) > FarmScript.pole_angle(0.5, 0.5)
		and FarmScript.pole_angle(0.5, 0.5) > FarmScript.pole_angle(0.5, 1.0)
		and FarmScript.pole_angle(1.0, 0.0) > 1.4
		and FarmScript.pole_angle(1.0, 1.0) < 0.6,
		[FarmScript.pole_angle(0.5, 0.0), FarmScript.pole_angle(0.5, 1.0)])
	var Layout := preload("res://game/farm_layout.gd")
	check("bobber sinks below surface on bite, floats waiting",
		FarmScript.bobber_y("bite", 0.0) < Layout.WATER_Y - 0.3
		and FarmScript.bobber_y("waiting", 0.0) > Layout.WATER_Y)
	check("haptics escalate with tension redder harder faster",
		FarmScript.haptic_pulse(90).x > FarmScript.haptic_pulse(50).x
		and FarmScript.haptic_pulse(50).x > FarmScript.haptic_pulse(20).x
		and FarmScript.haptic_pulse(90).y < FarmScript.haptic_pulse(20).y)
	var farm_src := FileAccess.get_file_as_string("res://game/farm.gd")
	check("no fishing texts bobber and fight bar only",
		not farm_src.contains("BITE !! TAP")
		and farm_src.contains('hud_prompt.text = ""'))
	# Dock restored, fake pink bobber gone (2026-12-19):
	# plank deck over the water, no LilyFlower ball in
	# the pond dressing, real bobber hidden while idle.
	check("dock deck restored over pond",
		farm.get_node_or_null("DockDeck") != null)
	check("no fake pink bobber in pond dressing",
		farm.pond_refs["root"].get_node_or_null(
			"LilyFlower") == null
		and not farm.bobber.visible)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
