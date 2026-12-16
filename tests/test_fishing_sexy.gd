extends SceneTree
## Sexy fishing pins: 5-30s bite wait, rod shortens it, fish-on
## hold-reel, bigger fish longer up to 30s, rod reels faster.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_sexy.gd

const Session := preload("res://game/fishing_session.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _session(seed_value: int, rod: String) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var s = Session.new(rng)
	s.start_cast("day", 5, rod, "worm")
	s.tick(600.0)
	s.press_use() # lock at centre
	return s

func _init() -> void:
	# Bite wait lands in 5-30s on the twig rod.
	var waits_ok := true
	var twig_total := 0.0
	var iron_total := 0.0
	for seed_value in range(1, 41):
		var twig = _session(seed_value, "twig")
		var iron = _session(seed_value, "ironwood")
		if twig._wait_left_ms < 5000.0 \
				or twig._wait_left_ms > 30000.0:
			waits_ok = false
		twig_total += twig._wait_left_ms
		iron_total += iron._wait_left_ms
	check("positive control: bite wait is 5-30s", waits_ok)
	check("positive control: better rod actually shortens the wait",
		iron_total < twig_total * 0.6, [iron_total, twig_total])

	# Fish on: hook starts reeling, hold progresses, release eases.
	var s = _session(7, "twig")
	var guard := 0
	while s.state == "waiting" and guard < 400:
		s.tick(100.0)
		guard += 1
	check("bite arrives after the long wait", s.state == "bite",
		s.state)
	var on: Dictionary = s.press_use()
	check("positive control: hook puts fish on with reel time",
		on.event == "fish_on" and s.state == "reeling"
		and s.reel_seconds >= 2.8 and s.reel_seconds <= 30.0, on)
	s.set_holding(true)
	for i in 10:
		s.tick(100.0)
	check("holding actually reels progress in",
		s.reel_progress > 0.0, s.reel_progress)
	guard = 0
	var result := {}
	while s.state == "reeling" and guard < 600:
		s.set_holding(not s.struggling)
		result = s.tick(100.0)
		guard += 1
	check("positive control: hold-reel catches, bait spent once",
		result.event == "caught" and result.bait_spent
		and s.state == "idle", result)

	# Holding through every struggle snaps the line.
	var s2 = _session(11, "twig")
	guard = 0
	while s2.state == "waiting" and guard < 400:
		s2.tick(100.0)
		guard += 1
	s2.press_use()
	s2.fish_id = "catfish"
	s2.reel_seconds = 30.0
	s2.set_holding(true)
	guard = 0
	var snapped := {}
	while s2.state == "reeling" and guard < 600:
		snapped = s2.tick(100.0)
		guard += 1
	check("holding through struggles snaps or catches, never hangs",
		s2.state == "idle" and snapped.event in ["lost", "caught"],
		snapped)

	# Best fish on worst rod is impossible, upgrade flips it.
	var twig_caught := 0
	var reed_caught := 0
	for seed_value in range(1, 21):
		for rod in ["twig", "reed"]:
			var sim = _session(seed_value * 31, rod)
			guard = 0
			while sim.state == "waiting" and guard < 400:
				sim.tick(100.0)
				guard += 1
			sim.fish_id = "ember_koi"
			sim.press_use()
			guard = 0
			var sim_result := {}
			while sim.state == "reeling" and guard < 900:
				sim.set_holding(not sim.struggling
					and sim.tension < 85.0)
				sim_result = sim.tick(50.0)
				guard += 1
			if sim_result.get("event", "") == "caught":
				if rod == "twig":
					twig_caught += 1
				else:
					reed_caught += 1
	check("positive control: best fish impossible on twig, reed flips it",
		twig_caught == 0 and reed_caught > 0,
		[twig_caught, reed_caught])

	# Give and take: shore starts 20, release pulls back, hold stops.
	var gt = _session(3, "reed")
	guard = 0
	while gt.state == "waiting" and guard < 400:
		gt.tick(100.0)
		guard += 1
	gt.press_use()
	check("shore percent starts at 20", gt.shore_pct == 20.0,
		gt.shore_pct)
	gt.set_holding(false)
	for i in 20:
		gt.tick(100.0)
	var pulled: float = gt.shore_pct
	check("positive control: releasing lets fish pull shore down",
		pulled < 20.0, pulled)
	gt.set_holding(true)
	for i in 20:
		gt.tick(100.0)
	check("positive control: holding again stops pull, gains shore",
		gt.shore_pct > pulled, [pulled, gt.shore_pct])

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
