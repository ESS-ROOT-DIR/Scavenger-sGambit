extends SceneTree
## Round eighty-one: bubble rules, each to their
## own (Micheal 2026-12-21 13:08 EST). Relic,
## companion, and Atlas Bulwark bubbles shared one
## shield number: top-ups counted other bubbles
## against their cap, refills restored whoever's
## pool damage ate, Merlin's latent want overwrote
## relic shield entirely. Source pools now.
const Health := preload(
	"res://addons/combat/health.gd")
const ActGating := preload(
	"res://game/act_gating.gd")
var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func body(max_hp: float) -> Node:
	var b := Node3D.new()
	var h: Node = Health.new()
	h.name = "Health"
	h.max_health = max_hp
	h.health = max_hp
	h.team = "player"
	b.add_child(h)
	root.add_child(b)
	return b
func pool(h: Node, source: String) -> float:
	if not h.has_method("bubble_pool"):
		return -1.0
	return float(h.call("bubble_pool", source))
func _init() -> void:
	await process_frame
	# Wisp vs Atlas Bulwark: Wisp cap is its own
	# 10, never counted against Bulwark's 50, and
	# a Wisp mend never refills Bulwark.
	var b := body(200.0)
	var h: Node = b.get_node("Health")
	if h.has_method("set_inherent_bubble"):
		h.call("set_inherent_bubble", "bulwark",
			50.0, 10.0, 2.0)
		h.call("top_up_bubble", 10.0, "wisp")
	check("wisp bubble own cap beside bulwark",
		pool(h, "bulwark") == 50.0
		and pool(h, "wisp") == 10.0
		and h.shield == 60.0,
		[pool(h, "bulwark"), pool(h, "wisp"),
			h.shield])
	h.take_hit({"damage": 15.0, "kind": "blunt",
		"mode": "melee", "team": "enemy",
		"from": null})
	if h.has_method("top_up_bubble"):
		h.call("top_up_bubble", 10.0, "wisp")
	check("wisp mend never refills bulwark",
		pool(h, "wisp") == 10.0
		and pool(h, "bulwark") < 50.0,
		[pool(h, "wisp"), pool(h, "bulwark")])
	# Bulwark refills only itself after 10s clean;
	# the Wisp pool rides untouched beside it.
	var wisp_before := pool(h, "wisp")
	h._physics_process(30.0)
	check("bulwark refill own pool only",
		pool(h, "bulwark") == 50.0
		and pool(h, "wisp") == wisp_before,
		[pool(h, "bulwark"), pool(h, "wisp")])
	b.free()
	# Merlin latent vs relic static shield: both
	# pools exist, latent steady-refills itself,
	# static waits its own 15s clean.
	b = body(200.0)
	h = b.get_node("Health")
	if h.has_method("set_inherent_bubble"):
		h.call("set_inherent_bubble", "latent",
			40.0, 0.0, 2.0)
		h.call("set_inherent_bubble", "static",
			8.0, 15.0, 2.0)
	check("merlin latent and relic shield coexist",
		pool(h, "latent") == 40.0
		and pool(h, "static") == 8.0
		and h.shield_max == 48.0,
		[pool(h, "latent"), pool(h, "static"),
			h.shield_max])
	h.take_hit({"damage": 24.0, "kind": "blunt",
		"mode": "melee", "team": "enemy",
		"from": null})
	var static_hurt := pool(h, "static")
	h._physics_process(10.0)
	check("latent steady refill static waits",
		pool(h, "latent") == 40.0
		and pool(h, "static") == static_hurt
		and static_hurt < 8.0,
		[pool(h, "latent"), pool(h, "static")])
	b.free()
	# Top-up sources each own cap: Vesta hearth
	# 50, sanctuary 30, synergy 20 all land beside
	# an existing bubble instead of counting it.
	b = body(400.0)
	h = b.get_node("Health")
	if h.has_method("set_inherent_bubble"):
		h.call("set_inherent_bubble", "bulwark",
			50.0, 10.0, 2.0)
		h.call("top_up_bubble", 50.0, "hearth")
		h.call("top_up_bubble", 30.0, "sanctuary")
		h.call("top_up_bubble", 20.0, "synergy")
	check("hearth sanctuary synergy own caps",
		pool(h, "hearth") == 50.0
		and pool(h, "sanctuary") == 30.0
		and pool(h, "synergy") == 20.0
		and h.shield == 150.0,
		[pool(h, "hearth"), pool(h, "sanctuary"),
			pool(h, "synergy"), h.shield])
	# Crimson decay melts only Crimson, never the
	# inherent pool beside it.
	if h.has_method("grant_decaying_bubble"):
		h.call("grant_decaying_bubble", 3.0,
			"crimson_aegis")
	h._physics_process(2.0)
	check("crimson decay own pool only",
		pool(h, "crimson_aegis") == 2.0
		and pool(h, "bulwark") == 50.0,
		[pool(h, "crimson_aegis"),
			pool(h, "bulwark")])
	# Grant sources stack in their own pool, and
	# the global half-max cap still binds total.
	if h.has_method("grant_bubble"):
		h.call("grant_bubble", 12.0, "dash_aegis")
		h.call("grant_bubble", 12.0, "dash_aegis")
		h.call("grant_bubble", 8.0, "auto_mend")
	check("grant sources own pools global cap",
		pool(h, "dash_aegis") == 24.0
		and pool(h, "auto_mend") == 8.0
		and h.shield <= 200.0,
		[pool(h, "dash_aegis"),
			pool(h, "auto_mend"), h.shield])
	b.free()
	# Global cap control: every source together
	# still caps at half max HP (round 37 law).
	b = body(100.0)
	h = b.get_node("Health")
	if h.has_method("set_inherent_bubble"):
		h.call("set_inherent_bubble", "bulwark",
			50.0, 10.0, 2.0)
		h.call("top_up_bubble", 10.0, "wisp")
		h.call("grant_bubble", 30.0, "dash_aegis")
	h.add_overheal(30.0)
	check("global bubble cap half max control",
		h.bubble_total() <= 50.0
		and pool(h, "bulwark") == 50.0,
		[h.bubble_total(), pool(h, "bulwark")])
	# Act clean: temporary pools clear, inherent
	# refills its own cap, overheal clears.
	h.take_hit({"damage": 20.0, "kind": "blunt",
		"mode": "melee", "team": "enemy",
		"from": null})
	if h.has_method("reset_bubbles_act_clean"):
		h.call("reset_bubbles_act_clean")
	check("act clean temp clear inherent full",
		pool(h, "bulwark") == 50.0
		and pool(h, "wisp") == 0.0
		and h.overheal == 0.0,
		[pool(h, "bulwark"), pool(h, "wisp"),
			h.overheal])
	b.free()
	# Live wiring: Merlin with Crimson Aegis
	# earned keeps latent 20% AND relic shield 8;
	# Wisp mend on Atlas adds its own pool.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("mage")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	var crimson: Resource = null
	for r in main._relics:
		if r.id == "crimson_aegis":
			crimson = r
	main._grant_relic(crimson)
	main._recompute_stats(false)
	check("live merlin latent plus relic shield",
		pool(main._player_health, "latent") > 0.0
		and pool(main._player_health, "static")
			== 8.0,
		[pool(main._player_health, "latent"),
			pool(main._player_health, "static"),
			main._player_health.shield_max])
	# Nemesis timer (Micheal 13:12 EST): 4:30
	# reverse countdown, timeout is a loss, never
	# the old slips-away victory settlement.
	main.act = 4
	main.elapsed = 269.9
	main._run_over = false
	main._extracted = false
	var victories_before: int = main._meta.victories
	main._tick_run_loop(0.0)
	check("nemesis timer reverse before zero",
		not main._run_over
		and RunConfig.act_length(4) == 270.0,
		[main._run_over, RunConfig.act_length(4)])
	main.elapsed = 270.0
	main._tick_run_loop(0.0)
	var head_text := ""
	if main._panel_box.get_child_count() > 0:
		head_text = str(main._panel_box
			.get_child(0).text)
	check("nemesis timeout loses",
		main._run_over
		and main._meta.victories == victories_before
		and main._meta.death_return
		and head_text.length() > 0,
		[main._run_over, main._meta.victories,
			victories_before, head_text])
	main.free()
	# More wolves nemesis (Micheal 13:17 EST):
	# pack 9-12 shaping (round 101), arena only.
	var rng := RandomNumberGenerator.new()
	rng.seed = 81
	var plan: Dictionary = ActGating.gate_spawn_plan(
		{"wolf": 1, "stag": 2, "bat": 5}, 4, rng)
	check("nemesis wolf pack more 9 to 12",
		ActGating.WOLF_PACK_MIN == 9
		and ActGating.WOLF_PACK_MAX == 12
		and int(plan.get("wolf", 0)) >= 9
		and int(plan.get("wolf", 0)) <= 12
		and plan.size() == 1,
		[ActGating.WOLF_PACK_MIN,
			ActGating.WOLF_PACK_MAX, plan])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
