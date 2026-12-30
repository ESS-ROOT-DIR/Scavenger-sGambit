extends SceneTree
## Round one hundred fifty-six (Micheal 2026-12-24):
## adoption slice three, free safe syncs from Godot
## Spike. Guards and deltas only, never whole files:
## settled defaults, visuals, countdown law, hotbar
## consumable sweep read, beam stack law, and procgen
## scatter/no_ground are pinned beside junk refusals.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const Draft := preload("res://addons/draft/draft.gd")
const CountdownRing := preload(
	"res://addons/countdown_ring/countdown_ring.gd")
const Hotbar := preload("res://addons/ui/hotbar.gd")
const BeamPips := preload(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")
const Platform := preload(
	"res://addons/procgen/platform.gd")

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# --- game_clock deadline fail-closed ---
	var saved_now: float = GameClock.now()
	check("nan deadline never ready, inf left",
		not GameClock.ready(GameClock.deadline(NAN))
		and is_inf(GameClock.remaining(NAN))
		and not GameClock.ready(NAN))
	check("inf deadline never ready",
		not GameClock.ready(GameClock.deadline(INF))
		and is_inf(GameClock.remaining(INF)))
	check("negative deadline clamps to now, ready",
		GameClock.ready(GameClock.deadline(-5.0))
		and GameClock.remaining(
			GameClock.deadline(-5.0)) == 0.0)
	GameClock._now = 1.0e308
	GameClock.tick(1.0e308)
	check("tick cannot overflow now to inf",
		is_finite(GameClock.now()))
	GameClock._now = saved_now
	GameClock.tick(NAN)
	GameClock.tick(-1.0)
	check("junk tick moves nothing",
		GameClock.now() == saved_now)

	# --- draft junk guards ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 156
	check("null rng rolls nothing",
		Draft.roll([{"item": "a"}], 1, null).is_empty()
		and Draft.roll_affixes([], 1, 1, null).is_empty())
	var picked: Array = Draft.roll(
		["junk", 42, {"weight": 1.0},
			{"item": null}, {"item": "real"}], 3, rng)
	check("junk pool entries skipped, real picked",
		picked.size() == 1
		and str(picked[0]["item"]) == "real", picked)
	check("junk weight reads one, zero bans",
		Draft._weight({"weight": NAN}, {}) == 1.0
		and Draft._weight({"weight": "x"}, {}) == 1.0
		and Draft._weight({"weight": 0.0}, {}) == 0.0
		and Draft._weight({"weight": -2.0}, {}) == 0.0)
	check("inf weight reads one, product capped",
		Draft._weight({"weight": INF}, {}) == 1.0
		and Draft._weight({"weight": 1.0e308,
			"rarity": "rare"}, {"rare": 1.0e308})
			== 1.0e12)
	check("junk rarity multiplier reads one",
		Draft._weight({"weight": 2.0, "rarity": "rare"},
			{"rare": NAN}) == 2.0
		and Draft._weight({"weight": 2.0,
			"rarity": "rare"}, {"rare": 0.0}) == 0.0)
	var affixes: Array = Draft.roll_affixes([
		"junk",
		{"id": "", "slot": "prefix", "stat": "hp",
			"min": 1, "max": 2},
		{"id": "bad", "slot": "prefix", "stat": "hp",
			"min": NAN, "max": 2},
		{"id": "rev", "slot": "prefix", "stat": "hp",
			"min": 5, "max": 2, "weight": INF},
	], 1, 0, rng)
	check("affix junk rows skipped, reversed swaps",
		affixes.size() == 1
		and str(affixes[0]["id"]) == "rev"
		and float(affixes[0]["value"]) >= 2.0
		and float(affixes[0]["value"]) <= 5.0, affixes)
	var seeded := RandomNumberGenerator.new()
	seeded.seed = 7
	var offers: Array = Draft.roll([
		{"item": "a", "weight": 1.0},
		{"item": "b", "weight": 1.0}], 2, seeded)
	check("settled seeded draft still distinct",
		offers.size() == 2
		and offers[0]["item"] != offers[1]["item"])

	# --- countdown_ring endpoints and junk ---
	var ring: Control = CountdownRing.new()
	root.add_child(ring)
	ring.set_left(0.001, 5.0)
	ring.set_left(0.0, 5.0)
	check("final drain endpoint lands exact zero",
		ring.fraction() == 0.0, ring.fraction())
	ring.set_left(4.999, 5.0)
	ring.set_left(5.0, 5.0)
	check("refill endpoint lands exact full",
		ring.fraction() == 1.0, ring.fraction())
	ring.set_left(2.5, 5.0)
	ring.set_left(NAN, 5.0)
	check("nan left holds last honest arc",
		absf(ring.fraction() - 0.5) < 0.001)
	ring.set_left(1.0, NAN)
	ring.set_left(1.0, INF)
	check("nan inf total holds last honest arc",
		absf(ring.fraction() - 0.5) < 0.001)
	ring.set_left(9.0, 5.0)
	check("over total clamps full",
		ring.fraction() == 1.0)

	# --- hotbar safe insets ---
	var bar: Control = Hotbar.new()
	root.add_child(bar)
	bar.set_safe_insets(10.0, 20.0, 30.0)
	check("valid insets preserved via getter",
		bar.has_method("safe_insets")
		and bar.safe_insets() == Vector3(10, 20, 30))
	bar.set_safe_insets(NAN, INF, -5.0)
	check("junk insets clamp to zero",
		bar.has_method("safe_insets")
		and bar.safe_insets() == Vector3.ZERO,
		bar.safe_insets() if bar.has_method(
			"safe_insets") else "no getter")
	bar.set_safe_insets(0.0, 0.0, 0.0)
	check("zero insets authored geometry",
		bar.has_method("safe_insets")
		and bar.safe_insets() == Vector3.ZERO)

	# --- beam pips finite guards, shipped color ---
	var pips: Node3D = BeamPips.new()
	root.add_child(pips)
	pips.show_stacks(Vector3(1, 2, 3), 3)
	check("three stacks lit at position",
		pips.lit_count() == 3
		and pips.global_position == Vector3(1, 2, 3))
	pips.show_stacks(Vector3(NAN, 0, 0), 5)
	check("nan position refused, read holds",
		pips.lit_count() == 3
		and pips.global_position == Vector3(1, 2, 3))
	pips._process(NAN)
	pips._process(INF)
	pips._process(-1.0)
	check("junk delta moves no hold",
		pips.lit_count() == 3)
	var mat: Material = pips._pips[0].material_override
	check("catalog pip color emission equals albedo",
		mat.albedo_color == Color(0.55, 0.88, 1.0)
		and mat.emission == Color(0.55, 0.88, 1.0))
	pips._process(0.31)
	check("hold expiry still hides",
		pips.lit_count() == 0)
	pips.show_stacks(Vector3.ZERO, 99)
	check("stack count clamps at five",
		pips.lit_count() == 5)

	# --- procgen done latch only ---
	var parent := Node3D.new()
	root.add_child(parent)
	var scatter_root := Node3D.new()
	parent.add_child(scatter_root)
	var state := {
		"parent": parent,
		"data": {"seed": 156, "clusters": [
			{"type": "wood",
				"points": [Vector3(1, 0, 1)]}]},
		"terrain": null,
		"built": {"walls": [], "ramps": [],
			"platforms": [], "cover": [],
			"clusters": [], "ground": [],
			"scatter": []},
		"phase": 7, "index": 0, "scatter_state": {},
		"scatter_root": scatter_root}
	check("final build step completes",
		Platform.build_step(state)
		and scatter_root.get_child_count() == 1
		and state["built"]["scatter"].size() == 1)
	check("late build step is done, not second build",
		Platform.build_step(state)
		and scatter_root.get_child_count() == 1
		and state["built"]["scatter"].size() == 1,
		[scatter_root.get_child_count(),
			state["built"]["scatter"].size()])
	var bare_parent := Node3D.new()
	root.add_child(bare_parent)
	var bare := Platform.build_begin(bare_parent, {
		"size": 40.0, "no_ground": true,
		"ramps": [], "platforms": [], "cover": [],
		"walls": [], "biomes": {}})
	var guard := 0
	while not Platform.build_step(bare) and guard < 20:
		guard += 1
	var bare_children := bare_parent.get_child_count()
	check("no_ground build completes, scatter skipped",
		guard < 20 and bare_children == 0
		and Platform.build_step(bare)
		and bare_parent.get_child_count() == 0)

	print("round156: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
