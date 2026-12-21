extends SceneTree
## Round thirty (Micheal 2026-12-20 03:11 EST):
## "how did our sexy difficulty buttons with our nice
## lock icons turn into a useless slider?" Restore
## four difficulty buttons stacked top right, gold
## padlocks on locked tiers, no slider. Plus 03:12:
## "The back and seed buttons need to be readjusted
## to fit bottom right corner."
var failures := 0
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const SynergyKit := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")
const ActGating := preload("res://game/act_gating.gd")
class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var invulnerable := false
	var hits: Array = []
	func add_bubble_no_regen(_a: float, _source: String = "") -> void: pass
	func take_hit(hit: Dictionary) -> void: hits.append(hit)
class FakeBrain:
	extends RefCounted
	var enabled := true
class FakeBody:
	extends CharacterBody3D
	var alive := true
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _all(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children(): _all(c, out)

func _has_lock(b: Button) -> bool:
	for c in b.get_children():
		if c is TextureRect and c.texture != null \
				and c.texture.resource_path.ends_with("lock.png"):
			return true
	return false

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var m = load("res://game/matches.tscn").instantiate()
	root.add_child(m)
	for i in 5: await process_frame
	m._meta.victories_by_difficulty = {}
	m._meta.difficulty = 0
	m._show_menu()
	for i in 5: await process_frame
	var nodes: Array = []
	_all(m, nodes)
	var sliders := 0
	var rival_text := false
	for n in nodes:
		if n is HSlider and n.visible: sliders += 1
		if n is Button and "rival" in n.text.to_lower():
			rival_text = true
	check("no difficulty slider on play screen", sliders == 0)
	check("no rival count shown", not rival_text)
	var btns := {}
	for tier in ["Normal", "Hard", "Hell", "Nightmare"]:
		var b = m.find_child("Difficulty" + tier, true, false)
		btns[tier] = b
		check("difficulty button " + tier, b is Button and b.visible)
	check("normal has no lock", btns["Normal"] != null \
		and not _has_lock(btns["Normal"]))
	for tier in ["Hard", "Hell", "Nightmare"]:
		check(tier + " gold padlock right side",
			btns[tier] != null and _has_lock(btns[tier]))
	# Stacked vertically top right.
	var stacked: bool = btns["Normal"] != null and btns["Hard"] != null \
		and btns["Hell"] != null and btns["Nightmare"] != null \
		and btns["Normal"].global_position.y < btns["Hard"].global_position.y \
		and btns["Hard"].global_position.y < btns["Hell"].global_position.y \
		and btns["Hell"].global_position.y < btns["Nightmare"].global_position.y \
		and btns["Normal"].global_position.x > 800.0 \
		and btns["Normal"].global_position.y < 80.0
	check("stacked vertically top right", stacked)
	# Selected clearly highlighted vs unselected/locked.
	var sel_style: StyleBox = btns["Normal"].get_theme_stylebox("normal") \
		if btns["Normal"] != null else null
	var lock_style: StyleBox = btns["Hard"].get_theme_stylebox("normal") \
		if btns["Hard"] != null else null
	check("selected tier highlighted distinct",
		sel_style is StyleBoxFlat and lock_style is StyleBoxFlat \
		and (sel_style.border_color != lock_style.border_color \
			or sel_style.bg_color != lock_style.bg_color \
			or sel_style.border_width_left != lock_style.border_width_left))
	# Locked refuses and names the gate.
	if btns["Hard"] != null:
		btns["Hard"].pressed.emit()
	for i in 3: await process_frame
	check("locked hard refuses selection", m._meta.difficulty == 0)
	var gate = m.find_child("DifficultyGate", true, false)
	check("locked tap names gate beat Normal",
		gate is Label and "beat Normal" in gate.text)
	# Controls: the rest of the play screen still whole.
	for label in ["Acts", "Endless", "Back"]:
		var found := false
		var ns: Array = []
		_all(m, ns)
		for n in ns:
			if n is Button and n.text == label and n.visible:
				found = true
		check("play screen " + label + " present", found)
	# Beat Normal opens Hard; selection persists to save.
	m._meta.victories_by_difficulty = {"0": 1}
	m._show_menu()
	for i in 5: await process_frame
	var hard = m.find_child("DifficultyHard", true, false)
	check("hard unlocked after beating normal",
		hard != null and not _has_lock(hard))
	if hard != null:
		hard.pressed.emit()
	for i in 3: await process_frame
	check("hard selectable once unlocked", m._meta.difficulty == 1)
	var Meta = load("res://game/meta.gd")
	var reloaded = Meta.new()
	reloaded.load_meta()
	check("selection persists in save", reloaded.difficulty == 1)
	# Graded-down numbers untouched.
	check("graded numbers unchanged",
		Meta.ENEMY_HP_MULT == [0.85, 1.3, 1.3, 1.6] \
		and Meta.ENEMY_DAMAGE_MULT == [0.85, 1.2, 1.2, 1.4])
	# Class screen: no difficulty buttons, Seed/Back
	# fitted bottom right corner, fat targets.
	m._show_classes(false)
	for i in 5: await process_frame
	check("no difficulty buttons on class screen",
		m.find_child("DifficultyNormal", true, false) == null)
	var seed_b: Button = null
	var back_b: Button = null
	var ns2: Array = []
	_all(m, ns2)
	for n in ns2:
		if n is Button and n.text.begins_with("Seed:"):
			seed_b = n
		if n is Button and n.text == "Back":
			back_b = n
	check("seed and back present on class screen",
		seed_b != null and back_b != null)
	if seed_b != null and back_b != null:
		var sr := seed_b.get_global_rect()
		var br := back_b.get_global_rect()
		var vp := root.get_visible_rect().size
		check("seed back fat targets 44px",
			sr.size.y >= 44.0 and br.size.y >= 44.0)
		# Round 53 border law: inset 48 inside frame.
		check("seed back fitted bottom right corner",
			sr.end.x <= vp.x - 40.0 and sr.end.x >= vp.x - 56.0 \
			and br.end.x <= vp.x - 40.0 and br.end.x >= vp.x - 56.0 \
			and br.end.y <= vp.y - 40.0 and br.end.y >= vp.y - 56.0 \
			and sr.position.y < br.position.y)
		check("seed back small not center screen",
			sr.position.x > vp.x - 380.0 and br.position.x > vp.x - 380.0 \
			and sr.size.x <= 320.0 and br.size.x <= 320.0)
	# Food/elixir buffs freeze while match paused
	# (Micheal 2026-12-20 03:21 EST): wall expiry
	# shifts by paused duration, remaining unchanged.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	for i in 10:
		await physics_frame
	var t0 := int(Time.get_unix_time_from_system())
	main._meta.active_food = "test_meal"
	main._meta.active_food_until = t0 + 600
	main._meta.active_elixir_until = t0 + 600
	main._meta.active_recipe = "test_recipe"
	main._meta.active_recipe_until = t0 - 10
	check("buff freeze hook exists",
		main.has_method("_freeze_buff_clocks"))
	if main.has_method("_freeze_buff_clocks"):
		main._freeze_buff_clocks(true, float(t0))
		main._freeze_buff_clocks(true, float(t0 + 300))
		check("paused meal remaining unchanged",
			main._meta.active_food_until - (t0 + 300) == 600,
			main._meta.active_food_until - (t0 + 300))
		check("paused elixir remaining unchanged",
			main._meta.active_elixir_until - (t0 + 300) == 600,
			main._meta.active_elixir_until - (t0 + 300))
		check("expired recipe not resurrected by pause",
			main._meta.active_recipe_until == t0 - 10,
			main._meta.active_recipe_until)
		main._freeze_buff_clocks(false, float(t0 + 300))
		main._freeze_buff_clocks(true, float(t0 + 400))
		main._freeze_buff_clocks(true, float(t0 + 460))
		check("second pause shifts only its duration",
			main._meta.active_food_until == t0 + 960,
			main._meta.active_food_until)
	else:
		check("paused meal remaining unchanged", false)
		check("paused elixir remaining unchanged", false)
		check("expired recipe not resurrected by pause", false)
		check("second pause shifts only its duration", false)
	# Control: unpaused expiry still clears the meal.
	main._meta.active_food_until = t0 - 1
	main._tick_buff_expiry()
	check("unpaused expiry still clears meal",
		main._meta.active_food == "", main._meta.active_food)
	check("elixir wall clock unchanged outside pause",
		not main._meta.battle_elixir_active(t0 + 2000))
	# Zephyr stun hunt (Micheal 2026-12-20 03:23,
	# superseded 03:50): stun only on successful
	# grapple, 5s radius 3m. This dispatch is a
	# success, so the target stuns.
	var zfoe := FakeBody.new()
	root.add_child(zfoe)
	zfoe.position = Vector3(4, 0, 0)
	var zrival := FakeBody.new()
	root.add_child(zrival)
	zrival.set_meta("level", 10)
	var zhooks := {
		"foe_candidates": func(_r: Node3D) -> Array: return [zfoe],
		"disposition": func(_r: Node3D) -> String: return "enemy",
		"ring": func(_a: Vector3, _c: Color, _r: float) -> void: pass,
		"burst": func(_a: Vector3, _c: Color, _n: int, _s: float) -> void: pass,
		"parent": root,
	}
	Kit.fire(zrival, "climber", zhooks)
	check("rival zephyr grapple success stuns 5s",
		float(zfoe.get_meta("stun_left", 0.0)) == 5.0
		and not zfoe.brain.enabled,
		zfoe.get_meta("stun_left", 0.0))
	var zally := FakeBody.new()
	root.add_child(zally)
	zally.position = Vector3(3, 0, 0)
	zfoe.set_meta("stun_left", 0.0)
	zfoe.set_meta("stun_icd_left", 0.0)
	zfoe.brain.enabled = true
	SynergyKit.fire(zrival, "climber", zally, [zfoe], {
		"synergy_for": func(a: String) -> Dictionary:
			return TeamSynergy.synergy_for(a),
		"rivals": [zrival], "creatures": [],
		"disposition": func(_r: Node3D) -> String: return "enemy",
	})
	check("zephyr grapple peel zero stun",
		float(zfoe.get_meta("stun_left", 0.0)) == 0.0
		and zfoe.brain.enabled,
		zfoe.get_meta("stun_left", 0.0))
	# Player Zephyr grapple arrival: success event,
	# same 5s stun inside 3m.
	var pfoe: Node3D = main._rivals[0]
	pfoe.global_position = main._player.global_position \
		+ Vector3(1.5, 0, 0)
	pfoe.set_meta("stun_left", 0.0)
	pfoe.set_meta("stun_icd_left", 0.0)
	if main.has_method("_zephyr_grapple_arrival"):
		main._zephyr_grapple_arrival()
	elif main.has_method("_zephyr_grapple_stun"):
		main._zephyr_grapple_stun()
	check("player zephyr grapple success stuns 5s",
		float(pfoe.get_meta("stun_left", 0.0)) == 5.0,
		pfoe.get_meta("stun_left", 0.0))
	# Positive controls: real stunners still stun.
	var hfoe := FakeBody.new()
	root.add_child(hfoe)
	hfoe.position = Vector3(4, 0, 0)
	var hrival := FakeBody.new()
	root.add_child(hrival)
	hrival.set_meta("level", 10)
	hrival.health_node.health = 50.0
	var hhooks := zhooks.duplicate()
	hhooks["foe_candidates"] = func(_r: Node3D) -> Array: return [hfoe]
	Kit.fire(hrival, "starfall", hhooks)
	check("hyperion flash still stuns control",
		float(hfoe.get_meta("stun_left", 0.0)) > 0.0,
		hfoe.get_meta("stun_left", 0.0))
	var lfoe := FakeBody.new()
	root.add_child(lfoe)
	lfoe.position = Vector3(4, 0, 0)
	var lrival := FakeBody.new()
	root.add_child(lrival)
	lrival.set_meta("level", 10)
	var lhooks := zhooks.duplicate()
	lhooks["foe_candidates"] = func(_r: Node3D) -> Array: return [lfoe]
	lhooks["set_stealth"] = func(_b: Node3D, _on: bool) -> void: pass
	Kit.fire(lrival, "phantom", lhooks)
	check("lilith shadow step still stuns control",
		float(lfoe.get_meta("stun_left", 0.0)) > 0.0,
		lfoe.get_meta("stun_left", 0.0))
	# Act 1 start clean (Micheal 2026-12-20 03:24 EST):
	# "match start, act one, shouldn't have relics nor
	# anything of that sort." Nobody, any difficulty.
	main._meta.difficulty = 3
	var fresh: Array = main._fresh_rival_relics()
	var rivals_clean: bool = fresh.size() == main._rival_roster().size()
	for owned in fresh:
		if not (owned as Array).is_empty():
			rivals_clean = false
	check("act1 rival relics zero nightmare", rivals_clean, fresh)
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {
		main._class_id: {"id": "static_core", "level": 1}}
	main._restore_owned_relics()
	check("act1 player relics zero kept deferred",
		main._run_relics.is_empty(), main._run_relics)
	# Positive control: between-act draft still grants.
	main._rival_relics = []
	for i in main._rivals.size():
		main._rival_relics.append([])
	main.act = 0
	main._advance_act()
	var drafted_any := false
	for owned2 in main._rival_relics:
		if not (owned2 as Array).is_empty():
			drafted_any = true
	check("act2 rival draft grants relics control", drafted_any,
		main._rival_relics)
	check("kept relic enters act2 control",
		"static_core" in main._run_relics, main._run_relics)
	# Boar Act 4 only (Micheal 2026-12-20 03:29 EST):
	# "boar not until act four was the decision."
	var plan3: Dictionary = ActGating.gate_spawn_plan(
		{"boar": 9, "stag": 0, "rat": 0}, 2)
	check("boar zero act3", int(plan3.get("boar", 0)) == 0, plan3)
	check("stag rats still act3",
		int(plan3.get("stag", 0)) > 0 and int(plan3.get("rat", 0)) > 0,
		plan3)
	var plan4: Dictionary = ActGating.gate_spawn_plan(
		{"boar": 9}, 3)
	check("boar exactly four act4",
		int(plan4.get("boar", 0)) == 4, plan4)
	check("boar allowed nemesis stage",
		ActGating.creature_allowed("boar", 4)
		and not ActGating.creature_allowed("boar", 2))
	# Dead roaming / respawn under map (Micheal
	# 2026-12-20 03:33-03:34 EST): drop from higher,
	# brain/marker/blocker live only once on map.
	var dead: Node3D = main._rivals[0]
	dead.global_position = Vector3(0, dead.global_position.y, 0)
	dead.health_node.health = 0.0
	dead.set_meta("death_handled", false)
	paused = false
	main._on_rival_died(dead)
	await physics_frame
	await physics_frame
	var shape_off := true
	for child in dead.get_children():
		if child is CollisionShape3D and not child.disabled:
			shape_off = false
	check("dead rival no blocker brain collision marker",
		not dead.alive and not dead.brain.enabled and shape_off
		and not (dead.rival_name in main._center_blockers()),
		[dead.alive, dead.brain.enabled, shape_off,
			main._center_blockers()])
	dead.set_meta("respawn_left", 0.0)
	main._tick_rivals(0.1)
	var ground_y: float = main._terrain.height_at(
		dead.global_position.x, dead.global_position.z)
	check("respawn drops from higher above terrain",
		dead.global_position.y > ground_y + 2.0,
		[dead.global_position.y, ground_y])
	dead.global_position.x = 0.0
	dead.global_position.z = 0.0
	check("settling respawn no brain no blocker",
		not dead.brain.enabled
		and not (dead.rival_name in main._center_blockers()),
		[dead.brain.enabled, main._center_blockers()])
	dead.global_position.y = main._terrain.height_at(0.0, 0.0) + 0.1
	main._tick_rivals(0.1)
	# Blocker list is enemy-only and disposition is
	# seed-rolled; settling cleared is the landing truth.
	check("landed respawn settling cleared control",
		not bool(dead.get_meta("respawn_settling", false)),
		dead.get_meta("respawn_settling", false))
	await physics_frame
	await physics_frame
	var shape_on := false
	for child in dead.get_children():
		if child is CollisionShape3D and not child.disabled:
			shape_on = true
	check("landed respawn brain live blocker control",
		dead.alive and dead.visible and dead.brain.enabled
		and shape_on and dead.is_physics_processing(),
		[dead.alive, dead.visible, dead.brain.enabled,
			shape_on, main._center_blockers()])
	# Floor failsafe: below heightmap floor lifted,
	# above floor untouched.
	dead.global_position.y = main._terrain.height_at(0.0, 0.0) - 5.0
	main._tick_rivals(0.1)
	check("below floor rival lifted cannot stay under map",
		dead.global_position.y > main._terrain.height_at(0.0, 0.0),
		dead.global_position.y)
	var above_y: float = main._terrain.height_at(0.0, 0.0) + 6.0
	dead.global_position.y = above_y
	main._tick_rivals(0.1)
	check("above floor rival untouched control",
		is_equal_approx(dead.global_position.y, above_y),
		dead.global_position.y)
	# Classes panel fits fully on screen.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 10:
		await process_frame
	hub._toggle_classes()
	for i in 10:
		await process_frame
	var panel = hub.find_child("ClassesPanel", true, false)
	var vp := root.get_visible_rect().size
	var rect: Rect2 = panel.get_global_rect() if panel else Rect2()
	check("classes panel fully on screen",
		panel != null and rect.position.x >= 0.0
		and rect.position.y >= 0.0
		and rect.end.x <= vp.x and rect.end.y <= vp.y,
		[rect, vp])
	var close_b = hub.find_child("ClassesClose", true, false)
	check("classes close fat target visible",
		close_b != null and close_b.visible
		and close_b.get_global_rect().size.y >= 44.0
		and close_b.get_global_rect().end.y <= vp.y,
		close_b.get_global_rect() if close_b else Rect2())
	print("failures: ", failures)
	quit(1 if failures else 0)
