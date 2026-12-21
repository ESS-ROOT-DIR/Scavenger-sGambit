extends SceneTree
## Rival proc dispatch pin (modular extraction,
## 2026-12-18): the applying mass moved from main.gd
## into the rival_relic_procs toolkit, no behavior
## change. Fake bodies + hooks in, exact hits/heals/
## slows/VFX-hook calls out: timed autos, orbiting
## blades, dash procs, hit procs, kill procs,
## missing-hook safety, isolation, main dispatch only.
const Procs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var team := "rival"
	var health := 100.0
	var max_health := 100.0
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

class FakeAbilities:
	extends RefCounted
	var crit_chance := 0.05

class FakeBody:
	extends Node3D
	var alive := true
	var facing := Vector3(-1, 0, 0)
	var health := 100.0
	var kind := "" # person: real rivals/player carry no kind
	var health_node := FakeHealth.new()
	var abilities := FakeAbilities.new()
	var _dash_cd := 5.0
	var label_refreshes := 0
	func refresh_label() -> void:
		label_refreshes += 1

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

func hooks_for(foes: Array, log: Array) -> Dictionary:
	return {
		"foe_candidates": func(_r: Node3D) -> Array: return foes,
		"stealthed": func(_b: Node3D) -> bool: return false,
		"burst": func(at: Vector3, _c: Color, n: int,
				s: float) -> void:
			log.append(["burst", at, n, s]),
		"ring": func(at: Vector3, _c: Color, r: float) -> void:
			log.append(["ring", at, r]),
	}

func _init() -> void:
	_run()

func _run() -> void:
	# One frame so fake bodies are in-tree and global
	# positions read true.
	await process_frame
	# Owned lookup: in range exact, unknown owns nothing.
	var r0 := body_at(0.0)
	var r1 := body_at(30.0)
	check("owned_for range and unknown",
		Procs.owned_for([r0, r1], [["a"], ["b"]], r1) == ["b"]
		and Procs.owned_for([r0], [["a"]], r1).is_empty()
		and Procs.owned_for([r0, r1], [["a"]], r1).is_empty())
	# Proc hit carries chain+relic, team, source, extra.
	var foe := body_at(3.0)
	Procs.proc_hit(r0, foe, 26.0, "blunt", "melee",
		{"blast": true})
	var hit: Dictionary = foe.health_node.hits[0]
	check("proc_hit chain relic team extra",
		hit["damage"] == 26.0 and hit["kind"] == "blunt"
		and hit["mode"] == "melee" and hit["team"] == "rival"
		and hit["from"] == r0 and bool(hit["chain"])
		and bool(hit["relic"]) and bool(hit["blast"]))
	# Foes in radius via hook; missing hook is empty.
	var near_foe := body_at(5.0)
	var far_foe := body_at(50.0)
	var log: Array = []
	var hooks := hooks_for([near_foe, far_foe], log)
	check("foes_in radius and missing hook",
		Procs.foes_in(r0, 10.0, hooks) == [near_foe]
		and Procs.foes_in(r0, 10.0, {}).is_empty())
	# Timed tick: fresh draft never fires instantly; a
	# wound-down storm crown hits the toughest foe for
	# 18 and bursts.
	var weak := body_at(6.0)
	weak.health_node.health = 40.0
	var tough := body_at(8.0)
	tough.health_node.health = 90.0
	var storm := body_at(0.0)
	var storm_hooks := hooks_for([weak, tough], log)
	Procs.tick_all([storm], [["stormcallers_crown"]], 0.1,
		storm_hooks)
	var fresh_quiet: bool = weak.health_node.hits.is_empty() \
		and tough.health_node.hits.is_empty()
	storm.set_meta("relic_timers", {"storm_crown": 0.05})
	Procs.tick_all([storm], [["stormcallers_crown"]], 0.1,
		storm_hooks)
	check("tick_all fresh quiet then storm toughest 18",
		fresh_quiet and weak.health_node.hits.is_empty()
		and tough.health_node.hits.size() == 1
		and tough.health_node.hits[0]["damage"] == 18.0
		and log.size() == 1 and log[0][0] == "burst"
		and log[0][2] == 40)
	# Mortar splashes 26 blast around the toughest foe.
	var m_tough := body_at(20.0)
	m_tough.health_node.health = 90.0
	var m_near := body_at(23.0)
	m_near.health_node.health = 10.0
	var m_far := body_at(-20.0)
	m_far.health_node.health = 10.0
	Procs.fire_timed(r0, "auto_mortar",
		hooks_for([m_tough, m_near, m_far], []))
	check("mortar splash blast 26",
		m_tough.health_node.hits.size() == 1
		and m_near.health_node.hits.size() == 1
		and m_near.health_node.hits[0]["damage"] == 26.0
		and bool(m_near.health_node.hits[0]["blast"])
		and m_far.health_node.hits.is_empty())
	# Nova 22 in 7m; cyclone 12 in 9m with knockback.
	var n_in := body_at(6.0)
	var n_out := body_at(8.0)
	Procs.fire_timed(r0, "auto_nova",
		hooks_for([n_in, n_out], []))
	Procs.fire_timed(r0, "cyclone_sigil",
		hooks_for([n_in, n_out], []))
	check("nova cyclone radius damage knockback",
		n_in.health_node.hits.size() == 2
		and n_in.health_node.hits[0]["damage"] == 22.0
		and n_in.health_node.hits[1]["damage"] == 12.0
		and n_in.health_node.hits[1]["knockback"] == 6.0
		and n_out.health_node.hits.size() == 1)
	# Volley 10 to all in 16m; lance 20 to nearest in 18m.
	var v1 := body_at(10.0)
	var v2 := body_at(15.0)
	Procs.fire_timed(r0, "auto_volley",
		hooks_for([v1, v2], []))
	Procs.fire_timed(r0, "auto_lance",
		hooks_for([v1, v2], []))
	check("volley all lance nearest",
		v1.health_node.hits.size() == 2
		and v1.health_node.hits[0]["damage"] == 10.0
		and v1.health_node.hits[1]["damage"] == 20.0
		and v2.health_node.hits.size() == 1)
	# Mend heals 4% when hurt, shields 8 when full.
	var hurt := body_at(0.0)
	hurt.health_node.health = 50.0
	Procs.fire_timed(hurt, "auto_mend", {})
	var full := body_at(0.0)
	Procs.fire_timed(full, "auto_mend", {})
	check("mend heal or shield",
		near(hurt.health_node.health, 54.0)
		and near(full.health_node.shield_added, 8.0)
		and hurt.label_refreshes == 1)
	# Snare slows 2.5s in 12m; vortex pulls 6m in 18m.
	var s_in := body_at(10.0)
	var s_out := body_at(13.0)
	Procs.fire_timed(r0, "auto_snare",
		hooks_for([s_in, s_out], []))
	var pulled := body_at(10.0)
	Procs.fire_timed(r0, "gravity_vortex",
		hooks_for([pulled], []))
	check("snare slow vortex pull",
		float(s_in.get_meta("slow_left", 0.0)) == 2.5
		and float(s_out.get_meta("slow_left", 0.0)) == 0.0
		and near(pulled.global_position.x, 4.0))
	# Orbitals: three blades under the parent at orbit
	# radius, contact shred 6, never shoot (Micheal
	# 2026-12-21 11:34), stealth hides, death frees.
	var orb_rival := body_at(0.0)
	var parent := Node3D.new()
	get_root().add_child(parent)
	var orb_foe := body_at(100.0)
	var orb_hooks := hooks_for([orb_foe], [])
	orb_hooks["parent"] = parent
	orb_hooks["make_blade"] = func() -> Node3D:
		return Node3D.new()
	orb_hooks["orbit_speed"] = 3.2
	orb_hooks["orbit_radius"] = 2.0
	orb_hooks["orbit_height"] = 1.2
	Procs.tick_orbitals(orb_rival, ["orbiting_blades"], 0.0,
		orb_hooks)
	var blades: Array = orb_rival.get_meta("relic_blades", [])
	var orbit_ok: bool = blades.size() == 3 \
		and parent.get_child_count() == 3
	for blade in blades:
		var flat := Vector2(blade.global_position.x,
			blade.global_position.z).length()
		orbit_ok = orbit_ok and near(flat, 2.0) \
			and near(blade.global_position.y, 1.2) \
			and blade.visible
	orb_foe.position = blades[0].global_position
	Procs.tick_orbitals(orb_rival, ["orbiting_blades"], 0.0,
		orb_hooks)
	var shred: bool = orb_foe.health_node.hits.size() >= 1 \
		and orb_foe.health_node.hits[0]["damage"] == 6.0
	orb_foe.position = Vector3(5.0, 0.0, 0.0)
	orb_foe.health_node.hits.clear()
	orb_rival.set_meta("relic_orbital_shot", 0.05)
	Procs.tick_orbitals(orb_rival, ["orbiting_blades"], 0.1,
		orb_hooks)
	var shot: bool = orb_foe.health_node.hits.is_empty()
	orb_hooks["stealthed"] = func(_b: Node3D) -> bool:
		return true
	Procs.tick_orbitals(orb_rival, ["orbiting_blades"], 0.0,
		orb_hooks)
	var hidden: bool = not blades[0].visible
	orb_rival.alive = false
	Procs.tick_orbitals(orb_rival, ["orbiting_blades"], 0.0,
		orb_hooks)
	check("orbitals blades shred no-shot stealth death",
		orbit_ok and shred and shot and hidden
		and orb_rival.get_meta("relic_blades", []).is_empty()
		and blades[0].is_queued_for_deletion())
	# Dash procs: nova 14 in 7.5m, aegis shield 12,
	# trail slow+8 in 6m, blink teleports via ground
	# hook and pins crit; not-started is inert.
	var dasher := body_at(10.0)
	var d_foe := body_at(5.0)
	var d_hooks := hooks_for([d_foe], [])
	d_hooks["ground"] = func(dest: Vector3) -> Vector3:
		return dest + Vector3(0.0, 3.0, 0.0)
	var dash_owned := ["dash_nova", "dash_aegis",
		"dash_trail", "blink_strike"]
	Procs.on_dashed(dasher, dash_owned, false, false, d_hooks)
	var inert: bool = d_foe.health_node.hits.is_empty()
	Procs.on_dashed(dasher, dash_owned, true, false, d_hooks)
	check("dash nova aegis trail blink crit pin",
		inert and d_foe.health_node.hits.size() == 2
		and d_foe.health_node.hits[0]["damage"] == 14.0
		and d_foe.health_node.hits[1]["damage"] == 8.0
		and float(d_foe.get_meta("slow_left", 0.0)) == 2.0
		and near(dasher.health_node.shield_added, 12.0)
		and near(dasher.global_position.x, 6.5)
		and near(dasher.global_position.y, 3.0)
		and dasher.abilities.crit_chance == 1.0
		and bool(dasher.get_meta("blink_crit_ready", false)))
	# Hit procs: lifesteal cap 3, chain 8/7/6/5, crit
	# blast 16, slow, tempest fifth 16, dash refresh,
	# blink crit spent and restored.
	var hitter := body_at(0.0)
	hitter.health_node.health = 50.0
	hitter.set_meta("blink_crit_ready", true)
	hitter.set_meta("blink_crit_prev", 0.05)
	hitter.abilities.crit_chance = 1.0
	hitter.set_meta("tempest_hits", 4)
	var target := body_at(0.0)
	var chain_foes: Array = [target]
	for i in 4:
		chain_foes.append(body_at(5.0 + 5.0 * i))
	var blast_foe := body_at(3.0, 3.0)
	chain_foes.append(blast_foe)
	var hit_owned := ["blood_pact", "static_core",
		"crit_explosion", "stormglass_lens", "tempest_heart",
		"crit_cascade"]
	Procs.hit_procs(hitter, hit_owned, target, 100.0,
		{"crit": true}, hooks_for(chain_foes, []))
	var chain_ok: bool = true
	for i in 4:
		var cf: FakeBody = chain_foes[i + 1]
		chain_ok = chain_ok and cf.health_node.hits.size() >= 1 \
			and cf.health_node.hits[0]["damage"] == 8.0 - i
	check("hit procs lifesteal chain blast slow tempest",
		near(hitter.health_node.health, 53.0)
		and chain_ok
		and blast_foe.health_node.hits.size() >= 1
		and target.health_node.hits.size() == 1
		and target.health_node.hits[0]["damage"] == 16.0
		and float(target.get_meta("slow_left", 0.0)) == 1.5
		and int(hitter.get_meta("tempest_hits", 0)) == 5
		and hitter._dash_cd == 0.0
		and near(hitter.abilities.crit_chance, 0.05)
		and not bool(hitter.get_meta("blink_crit_ready", true)))
	# Chain hits never re-proc lifesteal or tempest.
	var chain_hitter := body_at(0.0)
	chain_hitter.health_node.health = 50.0
	Procs.hit_procs(chain_hitter, hit_owned, target, 100.0,
		{"crit": false, "chain": true},
		hooks_for(chain_foes, []))
	check("chain hit never re-procs",
		near(chain_hitter.health_node.health, 50.0)
		and int(chain_hitter.get_meta("tempest_hits", 0)) == 0)
	# Kill procs: dash refresh, heal 7, shield 0 on an
	# animal kill (Crimson person-only, round 39), summon
	# via hook; non-rival and dead killers inert.
	var killer := body_at(0.0)
	killer.health_node.health = 50.0
	var summons: Array = []
	var kill_hooks := {
		"spawn_summon": func(at: Vector3, team: String,
				owner: Node3D) -> void:
			summons.append([at, team, owner]),
	}
	var kill_owned := [["feather_step", "bloodrush",
		"crimson_aegis", "vampiric_swarm"]]
	Procs.kill(killer, Vector3(1.0, 2.0, 3.0), [killer],
		kill_owned, kill_hooks)
	var dash_refreshed: bool = killer._dash_cd == 0.0
	var stranger := body_at(0.0)
	Procs.kill(stranger, Vector3.ZERO, [killer], kill_owned,
		kill_hooks)
	killer.alive = false
	killer._dash_cd = 5.0
	Procs.kill(killer, Vector3.ZERO, [killer], kill_owned,
		kill_hooks)
	check("kill procs summon and inert killers",
		dash_refreshed
		and near(killer.health_node.health, 57.0)
		and near(killer.health_node.shield_added, 0.0)
		and killer._dash_cd == 5.0
		and summons.size() == 1
		and summons[0][0] == Vector3(1.0, 2.0, 3.0)
		and summons[0][1] == "rival"
		and summons[0][2] == killer)
	# Missing hooks render inert, never crash.
	var bare := body_at(0.0)
	Procs.fire_timed(bare, "auto_nova", {})
	Procs.tick_all([bare], [["orbiting_blades",
		"stormcallers_crown"]], 0.1, {})
	Procs.on_dashed(bare, dash_owned, true, false, {})
	Procs.kill(bare, Vector3.ZERO, [bare],
		[["vampiric_swarm"]], {})
	check("missing hooks inert",
		bare.get_meta("relic_blades", []).is_empty())
	# Isolation and main dispatch only.
	var addon_text := FileAccess.get_file_as_string(
		"res://addons/rival_relic_procs/rival_relic_procs.gd")
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("isolation no game reach-in",
		"res://game" not in addon_text
		and "RelicSynergy" not in addon_text)
	check("main dispatch only no proc mass",
		"RivalRelicProcs.tick_all" in main_text
		and "RivalRelicProcs.hit_procs" in main_text
		and "RivalRelicProcs.kill" in main_text
		and "relic_timers" not in main_text
		and "relic_orbital_shot" not in main_text
		and "relic_blades" not in main_text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
