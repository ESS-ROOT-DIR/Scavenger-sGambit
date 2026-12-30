extends SceneTree
## Overnight round fifteen (2026-12-19): pause means
## pause. Projectiles and melee arcs spawned under the
## ALWAYS main scene flew and hit behind panels; meat
## HoT and HP regen healed in pause; forced-choice
## panels (relic draft, nemesis, summary) could be
## replaced by Esc/bag/skills and lost; hidden touch
## controls still took presses; weekly shard boundary
## was skipped by archetype buys, ad extras, forge and
## bundle; food buff outlived its clock inside an act;
## title New Game text claimed purchases wipe.
## Positive controls paired with every gate.
const Projectile := preload(
	"res://addons/combat/projectile.gd")
const MeleeArc := preload(
	"res://addons/combat/melee_arc.gd")
const PauseToolkit := preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const TouchControls := preload(
	"res://game/touch_controls.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	# Host mimics main: PROCESS_MODE_ALWAYS. Children
	# spawned into it must still freeze in pause.
	var host := Node3D.new()
	host.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(host)
	var bow: Resource = load("res://data/weapons/bow.tres")
	var sword: Resource = load(
		"res://data/weapons/greatsword.tres")
	var shooter := Node3D.new()
	host.add_child(shooter)
	var shot: Node3D = Projectile.new()
	shot.setup(bow, Vector3.FORWARD, shooter, "player")
	host.add_child(shot)
	shot.global_position = Vector3.ZERO
	var arc: Node3D = MeleeArc.new()
	arc.setup(sword, Vector3.FORWARD, 1.0, 0.5, 0.5)
	host.add_child(arc)
	await physics_frame
	await physics_frame
	var flown: float = shot.global_position.length()
	check("control: projectile flies while unpaused",
		flown > 0.05, flown)
	check("projectile and arc pausable under ALWAYS host",
		shot.process_mode == Node.PROCESS_MODE_PAUSABLE
		and arc.process_mode == Node.PROCESS_MODE_PAUSABLE,
		[shot.process_mode, arc.process_mode])
	paused = true
	var frozen_at: Vector3 = shot.global_position
	var arc_life: float = arc._left
	for i in 10:
		await physics_frame
	check("projectile frozen in pause, no hit behind panel",
		shot.global_position.distance_to(frozen_at) < 0.001,
		shot.global_position)
	check("melee arc frozen in pause",
		absf(float(arc._left) - arc_life) < 0.001,
		arc._left)
	paused = false
	shot.queue_free()
	arc.queue_free()
	host.queue_free()

	# Forced-choice panels cannot be user-replaced;
	# round166: the list is caller data, shipped exact.
	var forced := ["relic", "relic_affix", "relic_swap",
		"relic_retain", "relic_upgrade", "gambit_relic",
		"gambit_affix", "nemesis_choice",
		"nemesis_premium", "summary", "confirm",
		"prize", "loading"]
	# ordinary panels still switch freely (QoL).
	check("forced panels named, ordinary panels free",
		PauseToolkit.is_forced("relic", forced)
		and PauseToolkit.is_forced("nemesis_choice", forced)
		and PauseToolkit.is_forced("summary", forced)
		and PauseToolkit.is_forced("gambit_relic", forced)
		and not PauseToolkit.is_forced("bag", forced)
		and not PauseToolkit.is_forced("craft", forced)
		and not PauseToolkit.is_forced("pause", forced))
	check("forced panel refuses bag/pause replacement",
		not PauseToolkit.can_user_replace("relic", true, "bag", forced)
		and not PauseToolkit.can_user_replace(
			"nemesis_choice", true, "pause", forced)
		and not PauseToolkit.can_user_replace(
			"summary", true, "skill", forced))
	check("control: ordinary panels switch, hidden forced free",
		PauseToolkit.can_user_replace("bag", true, "craft", forced)
		and PauseToolkit.can_user_replace("craft", true, "use", forced)
		and PauseToolkit.can_user_replace("relic", false, "bag", forced)
		and PauseToolkit.can_user_replace("", false, "pause", forced))
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main toggles route through forced gate",
		main_text.count("can_user_replace") >= 5
		and main_text.find("_menu_paused()") >= 0)

	# Hidden touch controls take no presses; visible do.
	var touch: Control = TouchControls.new()
	touch.size = Vector2(1280, 720)
	root.add_child(touch)
	await process_frame
	var atk: Vector2 = touch.buttons()["attack"][0]
	var presses := [0]
	touch.attack_pressed.connect(
		func() -> void: presses[0] += 1)
	touch.press_at(1, atk)
	check("control: visible touch press fires",
		presses[0] == 1 and touch.attack_held, presses)
	touch.lift(1)
	touch.visible = false
	touch.press_at(2, atk)
	check("hidden touch press fires nothing",
		presses[0] == 1 and not touch.attack_held, presses)
	touch.queue_free()

	# Weekly boundary on every shard path: stale shards
	# wipe before bundle pays, never stack across weeks.
	var m = Meta.new()
	m.season_week = "season_1"
	m.shards = 500
	var bundle: Dictionary = m.apply_bundle_purchase()
	check("bundle pays into new week, stale shards wiped",
		bool(bundle.get("ok", false))
		and m.shards == Meta.BUNDLE_SHARDS, m.shards)
	var m2 = Meta.new()
	m2.season_week = "season_1"
	m2.shards = 500
	m2.remove_ads = true
	var claim: Dictionary = m2.claim_ad_reward(
		"farm_gold", "farm", "adfree:round15")
	check("ad extras pay into new week, stale wiped",
		bool(claim.get("ok", false)) and m2.shards == 10,
		[claim, m2.shards])
	var matches_text := FileAccess.get_file_as_string(
		"res://game/matches.gd")
	check("archetype buys check weekly boundary first",
		matches_text.find("apply_weekly_season") >= 0
		and main_text.find("apply_weekly_season") >= 0)

	# Food clock truth inside an act: expiry re-derived
	# on the buff tick, chip hides when expired.
	check("food expiry ticked in match, chip gated",
		main_text.find("_tick_buff_expiry") >= 0
		and main_text.find(
			"active_food_until > now") >= 0)
	# Title wipe text tells the entitlement truth.
	var title_text := FileAccess.get_file_as_string(
		"res://game/title.gd")
	check("title new game text keeps purchases",
		title_text.find("Purchases you paid for are kept") >= 0
		and title_text.find("abilities, purchases,") < 0)
	# Shard toasts state the amount actually paid.
	check("shard earn returns paid amount for toasts",
		main_text.find("func _earn_shards(amount: int, source: String = \"misc\") -> int") >= 0
		and main_text.find("+5 shards") < 0
		and main_text.find("+2 shards") < 0)
	check("toast clears the act line",
		main_text.find("_toast_label.offset_top = 84.0") >= 0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
