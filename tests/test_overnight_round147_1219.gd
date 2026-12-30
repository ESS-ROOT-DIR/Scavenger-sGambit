extends SceneTree
## Round one hundred forty-seven (Micheal
## 2026-12-23, after Nightmare Act Four):
## Wisp shield overlay not seen on the HP bar,
## Atlas Heroic Leap must free him of CC on
## use, Nightmare Nemesis nigh impossible.
## Pins: real Wisp mend at 10% and 20% on the
## player HUD, Atlas/Iris leap through stun,
## root, and slow with cooldown and class
## gates intact, nemesis arena bonus exact
## with no double difficulty stack.
const HudToolkit := preload(
	"res://addons/hud_toolkit/hud_toolkit.gd")
const RivalTick := preload(
	"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
const NemesisAct5 := preload("res://game/nemesis_act5.gd")
const RunConfig := preload("res://game/run_config.gd")
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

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

func near(a: float, b: float, eps: float = 0.01) -> bool:
	return absf(a - b) < eps

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func stamp_cc(body: Node, stun: bool = true) -> void:
	body.set_meta("stun_left", 2.0 if stun else 0.0)
	body.set_meta("slow_left", 3.0)
	body.set_meta("slow_amount", 0.9)
	body.set_meta("trap_slow_left", 2.0)
	body.set_meta("fire_slow_left", 2.0)
	body.set_meta("monk_kick_slow_left", 2.0)
	body.set_meta("monk_melee_slow_left", 2.0)
	body.set_meta("chakram_slow_stacks", [0.5, 0.5])
	body.set("slow_mult", 0.1)
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		se = load(
			"res://addons/status_effects/status_effects.gd").new()
		se.name = "StatusEffects"
		body.add_child(se)
	se.apply_stack("bleed", 2.0, 5.0, null, 5, true)
	se.apply_stack("poison", 2.0, 5.0, null, 5, false)
	se.apply_stack("fire", 2.0, 5.0, null, 5, false)

func cc_gone(body: Node) -> bool:
	return float(body.get_meta("stun_left", 0.0)) <= 0.0 \
		and float(body.get_meta("slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("trap_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("fire_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_kick_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_melee_slow_left", 0.0)) <= 0.0 \
		and (body.get_meta("chakram_slow_stacks", []) as Array).is_empty() \
		and float(body.get("slow_mult")) >= 0.99

func dots(body: Node) -> Array:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		return [-1, -1, -1]
	return [int(se.stacks.get("bleed", 0)),
		int(se.stacks.get("poison", 0)),
		int(se.stacks.get("fire", 0))]

func arena_bonus(state: Dictionary) -> Dictionary:
	var cb := Callable(NemesisAct5, "arena_bonus")
	if not cb.is_valid():
		return {}
	return cb.call(state)

func rival_tick(main: Node) -> void:
	var state := {
		"rival_relics": main._rival_relics,
		"elapsed": main.elapsed,
		"act": main.act,
		"phase": main.phase,
		"run_serial": main._run_serial,
		"health": main._health,
		"max_health": main._max_health,
	}
	RivalTick.tick(0.016, state, main._rival_tick_hooks())

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main._meta.victories = 1
	main._meta.victories_by_difficulty = {
		"0": 1, "1": 1, "2": 1, "3": 1}
	main._meta.classes_won = ["shield"]
	main._meta.nightmare_nemesis_wins = 1
	main._meta.rival_state = {
		"Iris": {"disposition": "friendly",
			"friendship": 800},
		"Mara": {"disposition": "nemesis",
			"friendship": 0},
	}
	main._meta.season_week = main._meta.week_key_now()
	main._meta.rival_reroll_pending = false
	main._meta.nemesis_reward_week = ""
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	main._level = 7
	main._recompute_stats(true)
	var hp: Node = main._player_health
	var max_hp: float = main._max_health
	var overlay: Panel = main.get_meta("shield_overlay", null)
	var gloss: ColorRect = main.get_meta(
		"shield_overlay_gloss", null)
	var label: Label = main.get_meta("hp_label", null)

	# Wisp overlay, real mend path. Full HP first:
	# the 10% stack sits over red fill, the exact
	# posture Micheal could not see.
	hp.health = max_hp
	main._health = max_hp
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	main._update_phase(true, 0.0)
	check("wisp 10pct pool included overlay label",
		near(hp.bubble_pool("wisp"), max_hp * 0.10)
		and near(hp.bubble_total(), max_hp * 0.10)
		and overlay.visible and gloss.visible
		and near(overlay.size.x, 33.2)
		and near(overlay.position.x + overlay.size.x, 462.0)
		and label.text == "%d / %d  +%d" % [
			int(max_hp), int(max_hp),
			int(ceil(max_hp * 0.10))],
		[hp.bubble_pool("wisp"), hp.bubble_total(),
			overlay.position, overlay.size, label.text])
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	main._update_phase(true, 0.0)
	check("wisp 20pct stack overlay doubles label",
		near(hp.bubble_pool("wisp"), max_hp * 0.20)
		and overlay.visible
		and near(overlay.size.x, 66.4)
		and near(overlay.position.x + overlay.size.x, 462.0)
		and label.text == "%d / %d  +%d" % [
			int(max_hp), int(max_hp),
			int(ceil(max_hp * 0.20))],
		[hp.bubble_pool("wisp"), overlay.position,
			overlay.size, label.text])
	# Damaged but mostly full: overlay crosses the
	# red fill edge and still reads, numbers on top.
	hp.health = max_hp * 0.90
	main._health = hp.health
	main._update_phase(true, 0.0)
	check("wisp overlay damaged hp geometry label",
		overlay.visible and near(overlay.size.x, 66.4)
		and near(overlay.position.y, 66.0)
		and near(overlay.size.y, 32.0)
		and label.text == "%d / %d  +%d" % [
			int(ceil(max_hp * 0.90)), int(max_hp),
			int(ceil(max_hp * 0.20))],
		[overlay.position, overlay.size, label.text])
	var style := overlay.get_theme_stylebox("panel") \
		as StyleBoxFlat
	var hp_gloss: ColorRect = overlay.get_parent() \
		.get_node_or_null("hp_gloss")
	check("wisp overlay contrast order numbers clear",
		style != null and style.bg_color.a >= 0.80
		and style.border_color.a >= 0.98
		and style.border_width_left >= 3
		and hp_gloss != null
		and overlay.get_index() > hp_gloss.get_index()
		and label.get_index() > overlay.get_index()
		and label.get_index() > gloss.get_index(),
		[style.bg_color if style else "none",
			style.border_width_left if style else -1,
			hp_gloss.get_index() if hp_gloss else -1,
			overlay.get_index(), label.get_index()])
	main._hud_toolkit.set_live(main._hud_nodes, null, null,
		null, null, false, false, false, false, false)
	var hidden_off_live := not overlay.visible \
		and not gloss.visible
	main._hud_toolkit.set_live(main._hud_nodes, null, null,
		null, null, true, false, false, false, false)
	main._update_phase(true, 0.0)
	check("wisp overlay live gate off then on",
		hidden_off_live and overlay.visible
		and gloss.visible,
		[hidden_off_live, overlay.visible, gloss.visible])

	# Atlas player: stunned, leap ready. The jump
	# button itself is the CC break.
	main._class_id = "shield"
	main._level = 7
	main.set_meta("leap_cd", 0.0)
	main._player._clear_leap()
	main._player.velocity = Vector3.ZERO
	stamp_cc(main._player, true)
	main._on_jump()
	check("atlas stunned leap breaks cc dots tick",
		cc_gone(main._player)
		and main._player.leap_active
		and near(main._player.velocity.y, 16.0)
		and float(main.get_meta("leap_cd", 0.0)) \
			> GameClock.now()
		and dots(main._player)[0] > 0
		and dots(main._player)[1] > 0
		and dots(main._player)[2] > 0,
		[main._player.get_meta("stun_left"),
			main._player.leap_active,
			main._player.velocity, dots(main._player)])
	# Root/slow without stun: same break, travel
	# velocity is bought by facing, not slow_mult.
	main.set_meta("leap_cd", 0.0)
	main._player._clear_leap()
	main._player.velocity = Vector3.ZERO
	main._player.facing = Vector3(0, 0, -1)
	main._player.move_input = Vector2.ZERO
	stamp_cc(main._player, false)
	main._on_jump()
	var horiz := Vector2(main._player.velocity.x,
		main._player.velocity.z).length()
	check("atlas rooted slowed leap breaks cc travel",
		cc_gone(main._player)
		and main._player.leap_active
		and near(main._player.velocity.y, 16.0)
		and horiz > 1.0,
		[main._player.velocity, horiz])
	# Cooldown not ready: stun still owns the
	# button, no regular jump sneaks through.
	main._player._clear_leap()
	main._player.velocity = Vector3.ZERO
	main.set_meta("leap_cd", GameClock.now() + 5.0)
	stamp_cc(main._player, true)
	main._on_jump()
	check("atlas stunned leap on cd stays stunned",
		float(main._player.get_meta("stun_left", 0.0)) > 0.0
		and not main._player.leap_active
		and near(main._player.velocity.y, 0.0),
		[main._player.get_meta("stun_left"),
			main._player.leap_active,
			main._player.velocity])
	# No broadening: another class stunned gets
	# no jump, Atlas below the unlock gets none.
	main._class_id = "climber"
	main._level = 7
	main._player._clear_leap()
	main._player.velocity = Vector3.ZERO
	main._player.jump_buffer_left = 0.0
	stamp_cc(main._player, true)
	main._on_jump()
	check("non atlas stunned jump stays gated",
		float(main._player.get_meta("stun_left", 0.0)) > 0.0
		and near(main._player.velocity.y, 0.0)
		and near(main._player.jump_buffer_left, 0.0),
		[main._player.get_meta("stun_left"),
			main._player.velocity,
			main._player.jump_buffer_left])
	main._class_id = "shield"
	main._level = 4
	main.set_meta("leap_cd", 0.0)
	main._player._clear_leap()
	main._player.velocity = Vector3.ZERO
	stamp_cc(main._player, true)
	main._on_jump()
	check("atlas below leap level stunned stays gated",
		float(main._player.get_meta("stun_left", 0.0)) > 0.0
		and not main._player.leap_active
		and near(main._player.velocity.y, 0.0),
		[main._player.get_meta("stun_left"),
			main._player.leap_active,
			main._player.velocity])
	main._level = 7
	main._player.set_meta("stun_left", 0.0)

	# Rival Iris parity through the real rival
	# tick dispatch, not a direct kit call.
	var iris: Node3D = null
	var mara: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype")) == "shield":
			iris = rival
		if str(rival.get_meta("archetype")) == "archer":
			mara = rival
		rival.set_meta("arena_bystander", true)
		if rival.brain:
			rival.brain.enabled = false
	check("iris and mara present for parity",
		iris != null and mara != null)
	if iris != null:
		iris.set_meta("arena_bystander", false)
		iris.set_meta("level", 7)
		iris.alive = true
		iris.visible = true
		iris.global_position = main._player.global_position \
			+ Vector3(6, 0, 0)
		iris.velocity = Vector3.ZERO
		iris.set_meta("kit_cd", 0.0)
		iris.set_meta("kit_dash_cd", 0.0)
		iris.set_meta("kit_jump_cd", 0.0)
		iris.set_meta("combo_next", "")
		iris.set_meta("kit_last_action", "")
		stamp_cc(iris, true)
		rival_tick(main)
		check("iris stunned tick leap breaks cc dots tick",
			cc_gone(iris)
			and str(iris.get_meta("kit_last_action", "")) == "leap"
			and iris.velocity.y > 8.0
			and float(iris.get_meta("kit_jump_cd", 0.0)) > 0.0
			and dots(iris)[0] > 0,
			[iris.get_meta("stun_left"),
				iris.get_meta("kit_last_action"),
				iris.velocity, dots(iris)])
		# Close foe would plan bash. Stunned Iris
		# must not bash her way out.
		hp.health = max_hp
		main._health = max_hp
		iris.global_position = main._player.global_position \
			+ Vector3(3, 0, 0)
		iris.velocity = Vector3.ZERO
		iris.set_meta("kit_cd", 0.0)
		iris.set_meta("kit_dash_cd", 0.0)
		iris.set_meta("kit_jump_cd", 0.0)
		iris.set_meta("combo_next", "")
		iris.set_meta("kit_last_action", "")
		stamp_cc(iris, true)
		rival_tick(main)
		check("iris stunned close foe leaps not bash",
			float(iris.get_meta("stun_left", 0.0)) <= 0.0
			and str(iris.get_meta("kit_last_action", "")) == "leap"
			and near(hp.health, max_hp),
			[iris.get_meta("stun_left"),
				iris.get_meta("kit_last_action"),
				hp.health, max_hp])
		# Leap slot on cooldown, dash ready, foe in
		# leap band: fallback bash must not fire
		# while stunned either.
		iris.global_position = main._player.global_position \
			+ Vector3(6, 0, 0)
		iris.velocity = Vector3.ZERO
		iris.set_meta("kit_cd", 0.0)
		iris.set_meta("kit_dash_cd", 0.0)
		iris.set_meta("kit_jump_cd", 5.0)
		iris.set_meta("combo_next", "")
		iris.set_meta("kit_last_action", "")
		stamp_cc(iris, true)
		rival_tick(main)
		check("iris stunned leap cd no fallback bash",
			float(iris.get_meta("stun_left", 0.0)) > 0.0
			and str(iris.get_meta("kit_last_action", "")) == ""
			and near(hp.health, max_hp),
			[iris.get_meta("stun_left"),
				iris.get_meta("kit_last_action"),
				hp.health, max_hp])
		iris.set_meta("arena_bystander", true)
	if mara != null:
		mara.set_meta("arena_bystander", false)
		mara.set_meta("level", 7)
		mara.alive = true
		mara.visible = true
		mara.global_position = main._player.global_position \
			+ Vector3(4, 0, 0)
		mara.velocity = Vector3.ZERO
		mara.set_meta("kit_cd", 0.0)
		mara.set_meta("kit_dash_cd", 0.0)
		mara.set_meta("kit_jump_cd", 0.0)
		mara.set_meta("combo_next", "")
		mara.set_meta("kit_last_action", "")
		stamp_cc(mara, true)
		rival_tick(main)
		check("non atlas rival stunned kit stays gated",
			float(mara.get_meta("stun_left", 0.0)) > 0.0
			and str(mara.get_meta("kit_last_action", "")) == "",
			[mara.get_meta("stun_left"),
				mara.get_meta("kit_last_action")])
		mara.set_meta("arena_bystander", true)

	# Nemesis bonus: scaling() is the total
	# difficulty-plus-farm table. The arena body
	# already carries difficulty, so the arena
	# bonus is the ratio, never the table again.
	var bonus0: Dictionary = arena_bonus(
		{"difficulty": 3, "nemesis_farm_growth": 0.0})
	var bonus1: Dictionary = arena_bonus(
		{"difficulty": 3, "nemesis_farm_growth": 1.0})
	check("nightmare arena bonus no double difficulty",
		near(float(bonus0.get("hp_mult", 0.0)), 1.5, 0.0001)
		and near(float(bonus0.get("damage_mult", 0.0)),
			1.0, 0.0001)
		and near(float(bonus1.get("hp_mult", 0.0)),
			1.96875, 0.0001)
		and near(float(bonus1.get("damage_mult", 0.0)),
			1.7 / 1.4, 0.0001),
		[bonus0, bonus1])
	var total1: Dictionary = NemesisAct5.scaling(
		{"difficulty": 3, "nemesis_farm_growth": 1.0})
	check("nemesis total scaling table preserved",
		near(float(total1["hp_mult"]), 2.1, 0.0001)
		and near(float(total1["damage_mult"]), 1.7, 0.0001)
		and near(NemesisAct5.strength_mult(), 1.5, 0.0001),
		total1)
	# Live arena: Mara pre-topped to the Nightmare
	# relic ladder, so the measured ratio is the
	# arena bonus alone over her Act Four body.
	for rival in main._rivals:
		rival.set_meta("arena_bystander", false)
		rival.alive = true
		rival.visible = true
	var mara_idx: int = main._rivals.find(mara)
	mara.set_meta("level", 10)
	var four_relics: Array = []
	for relic in main._relics:
		if four_relics.size() < 4:
			four_relics.append(relic.id)
	main._rival_relics[mara_idx] = four_relics.duplicate()
	main._apply_rival_relics(mara_idx, 80.0)
	mara.health_node.health = mara.health_node.max_health
	var act4_hp: float = mara.health_node.max_health
	var act4_dmg: float = mara.attacker.damage_scale
	var act4_base_dmg: float = float(
		mara.get_meta("base_damage_scale", act4_dmg))
	main.act = 3
	main._run_over = false
	main._face_nemesis()
	check("live nightmare nemesis hp damage ratios",
		main.act == 4
		and bool(mara.get_meta("nemesis_body", false))
		and near(mara.health_node.max_health,
			act4_hp * 1.5, 0.01)
		and near(mara.attacker.damage_scale,
			act4_dmg, 0.0001)
		and near(float(mara.get_meta(
			"base_damage_scale", 0.0)), act4_base_dmg, 0.0001),
		[act4_hp, mara.health_node.max_health,
			act4_dmg, mara.attacker.damage_scale,
			act4_base_dmg,
			mara.get_meta("base_damage_scale"),
			main.act, main._meta.difficulty,
			main._meta.prestige_tier(),
			main._nemesis_identity()])
	main._sync_rival_companions()
	var wolves := 0
	for creature in main._creatures:
		if str(creature.get("kind")) == "wolf" \
				and creature.alive:
			wolves += 1
	var nemesis_companion := false
	for entry in main._rival_companions:
		if entry.get("owner") == mara:
			nemesis_companion = true
	check("nemesis relics companion wolves timer",
		main._rival_relics[mara_idx].size() == 4
		and nemesis_companion
		and wolves >= 9 and wolves <= 12
		and near(RunConfig.act_length(4), 270.0)
		and near(mara.scale.x, 1.2),
		[main._rival_relics[mara_idx].size(),
			nemesis_companion, wolves,
			RunConfig.act_length(4), mara.scale])

	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
