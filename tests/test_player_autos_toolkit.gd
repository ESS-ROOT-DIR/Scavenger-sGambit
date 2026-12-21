extends SceneTree
## Player autos/orbitals pin (modular extraction,
## 2026-12-18): timed autos, Stormcaller Crown,
## Orbiting Blade Storm plus companion familiar, and
## Fan of Knives dispatch moved from main.gd into the
## player_autos_toolkit addon, no behavior change.
## Fake bodies + state/hooks in, exact hits/heals/
## slows/VFX/sound-hook calls out, missing-hook
## safety, isolation, main dispatch only.
const Autos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var shield_added := 0.0
	var hits: Array = []
	func add_shield(amount: float, _source: String = "") -> void:
		shield_added += amount
	func grant_bubble(amount: float, _source: String = "") -> void:
		shield_added += amount
	func top_up_bubble(cap: float, _source: String = "") -> void:
		shield_added = maxf(shield_added, cap)
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)

class FakeBody:
	extends Node3D
	var health := 100.0
	var kind := "rival"
	var health_node := FakeHealth.new()

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001

func body_at(x: float, z: float = 0.0) -> FakeBody:
	var b := FakeBody.new()
	get_root().add_child(b)
	b.position = Vector3(x, 0.0, z)
	return b

func state_for() -> Dictionary:
	return {
		"orbitals": [], "pending_hits": [],
		"auto_timers": {"nova": 12.0, "volley": 8.0,
			"bigshot": 15.0},
		"orbital_shot": 1.0, "orb_recoil": 0.0,
		"storm_timer": 3.0, "shake": 0.0,
		"companion": false, "fan_unlocked": false,
		"started": true, "run_over": false,
		"class_id": "shield", "cam_yaw": 0.0,
		"max_health": 100.0,
		"player_health": FakeHealth.new(),
	}

func hooks_for(effects: Dictionary, foes: Array,
		log: Array) -> Dictionary:
	return {
		"effect": func(name: String) -> float:
			return float(effects.get(name, 0.0)),
		"behavior": func(_relic_id: String) -> Dictionary:
			return {"extra_blades": 0, "proc_mult": 1.0,
				"radius_mult": 1.0, "heal_cap_mult": 1.0},
		"foe_candidates": func(_p: Node3D) -> Array:
			return foes,
		"stealthed": func() -> bool: return false,
		"set_suppress_relic_vfx": func(v: bool) -> void:
			log.append(["suppress", v]),
		"burst": func(at: Vector3, _c: Color, n: int,
				s: float) -> void:
			log.append(["burst", at, n, s]),
		"ring": func(at: Vector3, _c: Color, r: float) -> void:
			log.append(["ring", at, r]),
		"play": func(name: String) -> void:
			log.append(["play", name]),
		"play_at": func(name: String, at: Vector3) -> void:
			log.append(["play_at", name, at]),
		"heal_player": func(amount: float) -> void:
			log.append(["heal", amount]),
	}

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var player := body_at(0.0)
	# Proc hit carries chain+relic, team, source, extra.
	var foe := body_at(3.0)
	Autos.proc_hit(player, foe, 26.0, "blunt", "melee",
		{"blast": true})
	var hit: Dictionary = foe.health_node.hits[0]
	check("proc_hit chain relic team extra",
		hit["damage"] == 26.0 and hit["kind"] == "blunt"
		and hit["mode"] == "melee" and hit["team"] == "player"
		and hit["from"] == player and bool(hit["chain"])
		and bool(hit["relic"]) and bool(hit["blast"]))
	# Orbitals: companion familiar first, three blades at
	# orbit radius/height, contact shred 6, Orby's 0.8s
	# shot 9 with tracer + sound + recoil, excess frees.
	# Blades alone never shoot (round seventy-six).
	var parent := Node3D.new()
	get_root().add_child(parent)
	var orb_foe := body_at(100.0)
	var orb_log: Array = []
	var orb_effects := {"orbitals": 3.0}
	var orb_hooks := hooks_for(orb_effects, [orb_foe], orb_log)
	orb_hooks["parent"] = parent
	orb_hooks["make_blade"] = func() -> Node3D:
		var blade := Node3D.new()
		blade.name = "Blade"
		return blade
	orb_hooks["make_familiar"] = func() -> Node3D:
		var familiar := Node3D.new()
		familiar.name = "Familiar"
		return familiar
	orb_hooks["orbit_speed"] = 3.2
	orb_hooks["orbit_radius"] = 2.0
	orb_hooks["orbit_height"] = 1.2
	var orb_state := state_for()
	orb_state["companion"] = true
	Autos.tick(player, orb_state, orb_hooks, 0.0)
	var orbitals: Array = orb_state["orbitals"]
	var orbit_ok: bool = orbitals.size() == 4 \
		and orbitals[0].name == "Familiar" \
		and parent.get_child_count() == 4
	for i in range(1, orbitals.size()):
		var flat := Vector2(orbitals[i].global_position.x,
			orbitals[i].global_position.z).length()
		orbit_ok = orbit_ok and near(flat, 2.0) \
			and near(orbitals[i].global_position.y, 1.2)
	orb_foe.position = orbitals[1].global_position
	Autos.tick(player, orb_state, orb_hooks, 0.0)
	var shred: bool = orb_foe.health_node.hits.size() >= 1 \
		and orb_foe.health_node.hits[0]["damage"] == 6.0
	orb_foe.position = Vector3(5.0, 0.0, 0.0)
	orb_foe.health_node.hits.clear()
	orb_state["orbital_shot"] = 0.05
	Autos.tick(player, orb_state, orb_hooks, 0.1)
	var shot: bool = orb_foe.health_node.hits.size() == 1 \
		and orb_foe.health_node.hits[0]["damage"] == 9.0 \
		and orb_state["pending_hits"].size() == 1 \
		and orb_state["pending_hits"][0]["target"] == orb_foe \
		and near(float(orb_state["orbital_shot"]), 0.8) \
		and float(orb_state["orb_recoil"]) > 0.0 \
		and ["play", "shoot"] in orb_log
	orb_effects["orbitals"] = 0.0
	orb_state["companion"] = false
	var last_blade: Node3D = orbitals[orbitals.size() - 1]
	Autos.tick(player, orb_state, orb_hooks, 0.0)
	check("orbitals familiar blades shred shot excess frees",
		orbit_ok and shred and shot and orbitals.is_empty()
		and last_blade.is_queued_for_deletion(),
		[orbit_ok, shred, shot, orbitals.size(),
			last_blade.is_queued_for_deletion(), orb_log,
			orb_state["pending_hits"].size(),
			orb_state["orbital_shot"], orb_state["orb_recoil"]])
	# Fan of Knives: 14 to non-vermin in 8m, no relic
	# flag, ring+burst; locked/not-started stays inert
	# and the meta clock only runs when live.
	var fan_player := body_at(0.0)
	fan_player.set_meta("fan_left", 0.0)
	var fan_foe := body_at(5.0)
	var fan_rat := body_at(4.0)
	fan_rat.kind = "rat"
	var fan_log: Array = []
	var fan_state := state_for()
	fan_state["class_id"] = "climber"
	fan_state["fan_unlocked"] = true
	Autos.tick(fan_player, fan_state,
		hooks_for({}, [fan_foe, fan_rat], fan_log), 0.1)
	var fan_hit: Dictionary = fan_foe.health_node.hits[0] \
		if not fan_foe.health_node.hits.is_empty() else {}
	check("fan knives 14 non-vermin no relic flag",
		fan_foe.health_node.hits.size() == 1
		and fan_hit.get("damage", 0.0) == 14.0
		and not bool(fan_hit.get("relic", false))
		and fan_rat.health_node.hits.is_empty()
		and near(float(fan_player.get_meta("fan_left", 0.0)), 30.0)
		and fan_log.size() >= 2)
	# Nova 22 in 7m + shake + explode; volley 10 in 16m;
	# big shot 45 toughest in 24m; vortex pulls 6m.
	var a_in := body_at(6.0)
	a_in.health = 40.0
	var a_mid := body_at(10.0)
	a_mid.health = 90.0
	var a_far := body_at(30.0)
	a_far.health = 99.0
	var auto_log: Array = []
	var auto_state := state_for()
	auto_state["auto_timers"] = {"nova": 0.0, "volley": 0.0,
		"bigshot": 0.0, "vortex": 0.0}
	Autos.tick(player, auto_state, hooks_for(
		{"auto_nova": 1.0, "auto_volley": 1.0,
			"auto_bigshot": 1.0, "gravity_vortex": 1.0},
		[a_in, a_mid, a_far], auto_log), 0.01)
	check("nova volley bigshot vortex exact",
		a_in.health_node.hits.size() == 2
		and a_in.health_node.hits[0]["damage"] == 22.0
		and a_in.health_node.hits[1]["damage"] == 10.0
		and near(a_in.global_position.x, 0.0)
		and a_mid.health_node.hits.size() == 2
		and a_mid.health_node.hits[0]["damage"] == 10.0
		and a_mid.health_node.hits[1]["damage"] == 45.0
		and near(a_mid.global_position.x, 4.0)
		and a_far.health_node.hits.is_empty()
		and near(float(auto_state["shake"]), 0.25)
		and float(auto_state["auto_timers"]["nova"]) == 12.0
		and float(auto_state["auto_timers"]["vortex"]) == 14.0)
	# Specs: cyclone 12 + knockback in 9m, mortar 26
	# blast splash, mend heal/shield, snare slow 2.5,
	# lance 20 nearest.
	var s_in := body_at(8.0)
	s_in.health = 90.0
	var s_near := body_at(11.0)
	s_near.health = 10.0
	var spec_log: Array = []
	var spec_state := state_for()
	spec_state["auto_timers"] = {"cyclone_sigil": 0.0,
		"auto_mortar": 0.0, "auto_snare": 0.0,
		"auto_lance": 0.0}
	Autos.tick(player, spec_state, hooks_for(
		{"cyclone_sigil": 1.0, "auto_mortar": 1.0,
			"auto_snare": 1.0, "auto_lance": 1.0},
		[s_in, s_near], spec_log), 0.01)
	var cyclone_ok := false
	var mortar_ok := false
	var lance_ok := false
	for h in s_in.health_node.hits:
		if h["damage"] == 12.0 and h.get("knockback", 0.0) == 6.0:
			cyclone_ok = true
		if h["damage"] == 26.0 and bool(h.get("blast", false)):
			mortar_ok = true
		if h["damage"] == 20.0:
			lance_ok = true
	check("cyclone mortar snare lance exact",
		cyclone_ok and mortar_ok and lance_ok
		and s_near.health_node.hits.size() == 1
		and s_near.health_node.hits[0]["damage"] == 26.0
		and float(s_in.get_meta("slow_left", 0.0)) == 2.5
		and float(s_near.get_meta("slow_left", 0.0)) == 2.5)
	var mend_log: Array = []
	var mend_state := state_for()
	mend_state["auto_timers"] = {"auto_mend": 0.0}
	mend_state["player_health"].health = 50.0
	Autos.tick(player, mend_state,
		hooks_for({"auto_mend": 1.0}, [], mend_log), 0.01)
	mend_state["auto_timers"] = {"auto_mend": 0.0}
	mend_state["player_health"].health = 100.0
	Autos.tick(player, mend_state,
		hooks_for({"auto_mend": 1.0}, [], mend_log), 0.01)
	check("mend heal 4pct or shield 8",
		["heal", 4.0] in mend_log
		and near(mend_state["player_health"].shield_added, 8.0))
	# Storm crown 18 toughest in 15m, reset 3s; mage
	# 1.4x and Overcharge 2x bend timed autos, storm
	# takes Overcharge only.
	var weak := body_at(6.0)
	weak.health = 40.0
	var tough := body_at(8.0)
	tough.health = 90.0
	var storm_state := state_for()
	storm_state["storm_timer"] = 0.0
	Autos.tick(player, storm_state, hooks_for(
		{"storm_crown": 1.0}, [weak, tough], []), 0.01)
	var rate_state := state_for()
	rate_state["class_id"] = "mage"
	rate_state["auto_timers"] = {"nova": 12.0}
	rate_state["storm_timer"] = 3.0
	Autos.tick(player, rate_state, hooks_for(
		{"auto_nova": 1.0, "storm_crown": 1.0,
			"proc_doubler": 1.0}, [], []), 1.0)
	check("storm toughest 18 proc rates exact",
		weak.health_node.hits.is_empty()
		and tough.health_node.hits.size() == 1
		and tough.health_node.hits[0]["damage"] == 18.0
		and near(float(storm_state["storm_timer"]), 3.0)
		and near(float(rate_state["auto_timers"]["nova"]),
			12.0 - 2.8)
		and near(float(rate_state["storm_timer"]), 1.0))
	# Stealth: suppress wraps the autos, shake stays,
	# hit and sound still land.
	var stealth_foe := body_at(5.0)
	var stealth_log: Array = []
	var stealth_hooks := hooks_for({"auto_nova": 1.0},
		[stealth_foe], stealth_log)
	stealth_hooks["stealthed"] = func() -> bool: return true
	var stealth_state := state_for()
	stealth_state["auto_timers"] = {"nova": 0.0}
	Autos.tick(player, stealth_state, stealth_hooks, 0.01)
	check("stealth suppress wraps autos shake held",
		stealth_log[0] == ["suppress", true]
		and stealth_log[stealth_log.size() - 1] \
			== ["suppress", false]
		and stealth_foe.health_node.hits.size() == 1
		and near(float(stealth_state["shake"]), 0.0))
	# Missing hooks/state render inert, never crash.
	var bare_state := state_for()
	Autos.tick(player, bare_state, {}, 0.1)
	Autos.tick(player, {}, {}, 0.1)
	Autos.tick(null, {}, {}, 0.1)
	check("missing hooks inert",
		bare_state["orbitals"].is_empty()
		and bare_state["pending_hits"].is_empty())
	# Isolation and main dispatch only.
	var addon_text := FileAccess.get_file_as_string(
		"res://addons/player_autos_toolkit/player_autos_toolkit.gd")
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("isolation no game reach-in",
		"res://game" not in addon_text
		and "RelicSynergy" not in addon_text)
	check("main dispatch only no autos mass",
		"PlayerAutosToolkit.tick" in main_text
		and "_tick_player_autos(delta)" in main_text
		and "var proc_rate" not in main_text
		and "_auto_timers[\"nova\"]" not in main_text
		and "_storm_timer -=" not in main_text
		and "_fan_timer" not in main_text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
