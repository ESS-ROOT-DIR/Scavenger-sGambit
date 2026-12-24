extends SceneTree
## Round one hundred fifty (Micheal
## 2026-12-23): Merlin Blink removes CC,
## Wisp shield still not seen, every shield
## grants flat +5 armor while it holds.
## Pins: player Merlin and rival Koda blink
## pressable through stun/root/slow with
## cooldown and class gates intact, Wisp
## actual companion spawn/follow/mend/HUD
## path including blades-first ordering,
## shield armor exact across pools, overheal,
## penetration, breaking hit, and blast.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const Health := preload(
	"res://addons/combat/health.gd")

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

func cc_gone(body: Node) -> bool:
	return float(body.get_meta("stun_left", 0.0)) <= 0.0 \
		and float(body.get_meta("slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("trap_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("fire_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_kick_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_melee_slow_left", 0.0)) <= 0.0 \
		and (body.get_meta("chakram_slow_stacks", []) as Array).is_empty() \
		and float(body.get("slow_mult")) >= 0.99

func dots_gone(body: Node) -> bool:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		return true
	return int(se.stacks.get("bleed", 0)) == 0 \
		and int(se.stacks.get("poison", 0)) == 0

func rival_tick(main: Node) -> void:
	var RivalTick := load(
		"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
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

func fresh_health(armor_value: float) -> Node:
	var body := Node3D.new()
	root.add_child(body)
	var hp: Node = Health.new()
	hp.name = "Health"
	body.add_child(hp)
	hp.max_health = 100.0
	hp.health = 100.0
	hp.armor = armor_value
	hp.team = "enemy"
	return hp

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
	main._meta.rival_reroll_pending = false
	if not main._meta.unlocks.has("companion"):
		main._meta.unlocks.append("companion")
	main._meta.companion_choice = "sprite"
	main._reset_run(false)
	main._start_run("mage")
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
	var label: Label = main.get_meta("hp_label", null)

	# Wisp actual path: autos tick spawns the
	# familiar, follow moves it, mend lands,
	# HUD paints the shield. No direct mend call.
	main._orbitals.clear()
	hp.health = max_hp
	main._health = max_hp
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._tick_player_autos(0.016)
	var fam: Node3D = main._orbitals[0] \
		if not main._orbitals.is_empty() else null
	var fam_pos: Vector3 = fam.global_position if fam else Vector3.ZERO
	GameClock.tick(0.5)
	main._tick_player_autos(0.5)
	main._update_phase(true, 0.0)
	# Merlin latent 20% rides beside Wisp 10%:
	# overlay reads the 30% total, pools apart.
	check("wisp actual spawn follow mend hud 10pct",
		fam != null and str(fam.get_meta("companion_kind", "")) == "sprite"
		and fam.global_position.distance_to(fam_pos) > 0.01
		and near(hp.bubble_pool("wisp"), max_hp * 0.10)
		and overlay.visible
		and near(overlay.size.x, 332.0 * hp.bubble_total() / max_hp)
		and near(overlay.position.x + overlay.size.x, 462.0)
		and label.text.ends_with("+%d" % int(ceil(hp.bubble_total()))),
		[fam.name if fam else "none", hp.bubble_pool("wisp"),
			overlay.visible, overlay.position, overlay.size,
			label.text])
	# Overlay covers the full HP bar height so
	# the shield read cannot hide in the inset.
	var hp_bar: ProgressBar = main._hud_nodes["hp_bar"]
	check("shield overlay full bar height",
		near(overlay.position.y, hp_bar.position.y)
		and near(overlay.size.y, hp_bar.size.y),
		[overlay.position, overlay.size,
			hp_bar.position, hp_bar.size])
	# Second mend at damaged HP stacks to 20%.
	hp.health = max_hp * 0.6
	main._health = hp.health
	main.set_meta("sprite_next", 0.0)
	main._tick_player_autos(0.016)
	main._update_phase(true, 0.0)
	check("wisp actual second mend 20pct damaged hud",
		near(hp.bubble_pool("wisp"), max_hp * 0.20)
		and overlay.visible
		and near(overlay.size.x, 332.0 * hp.bubble_total() / max_hp)
		and label.text.ends_with("+%d" % int(ceil(hp.bubble_total()))),
		[hp.bubble_pool("wisp"), overlay.size, label.text])
	# Damage soaks the Wisp pool; stealth mend
	# still lands through the veil path.
	var before_hp: float = hp.health
	hp.take_hit({"damage": max_hp * 0.10, "kind": "slash",
		"mode": "melee", "team": "enemy"})
	check("wisp bubble soaks before hp",
		hp.bubble_pool("wisp") < max_hp * 0.20
		and near(hp.health, before_hp),
		[hp.bubble_pool("wisp"), hp.health, before_hp])
	main._phantom_veil = 9999.0
	main.set_meta("sprite_next", 0.0)
	main._tick_player_autos(0.016)
	main._phantom_veil = 0.0
	check("wisp mend through stealth refills stack",
		near(hp.bubble_pool("wisp"), max_hp * 0.20),
		hp.bubble_pool("wisp"))
	# Act transition: orbitals freed, familiar
	# respawns first, mend timer reset, bubble
	# pool cleared then refilled by real mend.
	main._cleanup_between_acts()
	main._clear_act_transients()
	hp.health = max_hp
	main._health = max_hp
	main._tick_player_autos(0.016)
	check("wisp act transition respawn mend",
		not main._orbitals.is_empty()
		and str(main._orbitals[0].get_meta("companion_kind", "")) == "sprite"
		and near(hp.bubble_pool("wisp"), max_hp * 0.10),
		[main._orbitals.size(),
			main._orbitals[0].name if not main._orbitals.is_empty() else "none",
			hp.bubble_pool("wisp")])
	# Blades-first ordering (Endless companion
	# revive, blade relic already orbiting):
	# the familiar must still own slot zero or
	# the mend tick never sees the Wisp.
	for orb in main._orbitals:
		orb.queue_free()
	main._orbitals.clear()
	var blade := Node3D.new()
	blade.name = "OrbitalBlade"
	main.add_child(blade)
	main._orbitals.append(blade)
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._tick_player_autos(0.016)
	main._update_phase(true, 0.0)
	# No blade relic in this fixture, so want is
	# the familiar alone and the stray blade pops.
	check("wisp blades first familiar slot zero mend hud",
		main._orbitals.size() >= 1
		and str(main._orbitals[0].get_meta("companion_kind", "")) == "sprite"
		and near(hp.bubble_pool("wisp"), max_hp * 0.10)
		and overlay.visible,
		[main._orbitals.size(),
			main._orbitals[0].name if not main._orbitals.is_empty() else "none",
			hp.bubble_pool("wisp"), overlay.visible])

	# Merlin player: stunned blink is the CC
	# break. Travel, cleanse CC and DoTs, dash
	# cooldown consumed.
	main._class_id = "mage"
	main._level = 7
	main._player._dash_cooldown = 0.0
	main._player.global_position = Vector3(0, 2, 0)
	main._player.facing_yaw = 0.0
	stamp_cc(main._player, true)
	var from_pos: Vector3 = main._player.global_position
	main._on_dash()
	check("merlin stunned blink breaks cc dots travels",
		cc_gone(main._player) and dots_gone(main._player)
		and main._player.global_position.distance_to(from_pos) > 3.0
		and main._player._dash_cooldown > 0.0,
		[main._player.get_meta("stun_left"),
			main._player.global_position,
			main._player._dash_cooldown])
	# Root/slow without stun: same break.
	main._player._dash_cooldown = 0.0
	stamp_cc(main._player, false)
	from_pos = main._player.global_position
	main._on_dash()
	check("merlin rooted slowed blink breaks cc",
		cc_gone(main._player) and dots_gone(main._player)
		and main._player.global_position.distance_to(from_pos) > 3.0,
		[main._player.global_position, from_pos])
	# Cooldown not ready: stun owns the button,
	# no buffer sneaks the blink out later.
	main._player._dash_cooldown = 3.0
	main.set_meta("dash_buffer_until", 0.0)
	stamp_cc(main._player, true)
	from_pos = main._player.global_position
	main._on_dash()
	check("merlin stunned blink on cd stays stunned",
		float(main._player.get_meta("stun_left", 0.0)) > 0.0
		and main._player.global_position.distance_to(from_pos) < 0.01
		and float(main.get_meta("dash_buffer_until", 0.0)) <= 0.0,
		[main._player.get_meta("stun_left"),
			main.get_meta("dash_buffer_until", 0.0)])
	# Below dash level: no class blink, no break.
	main._level = 2
	main._player._dash_cooldown = 0.0
	stamp_cc(main._player, true)
	main._on_dash()
	check("merlin below dash level stunned stays",
		float(main._player.get_meta("stun_left", 0.0)) > 0.0,
		main._player.get_meta("stun_left"))
	main._level = 7
	# Hyperion blink does not broaden.
	main._class_id = "starfall"
	main._player._dash_cooldown = 0.0
	stamp_cc(main._player, true)
	from_pos = main._player.global_position
	main._on_dash()
	check("hyperion stunned blink stays gated",
		float(main._player.get_meta("stun_left", 0.0)) > 0.0
		and main._player.global_position.distance_to(from_pos) < 0.01,
		[main._player.get_meta("stun_left"),
			main._player.global_position])
	main._class_id = "mage"

	# Rival Koda: stunned, foe far outside the
	# offensive blink band. Blink is still the
	# CC break, dash slot arms.
	var koda: Node3D = null
	for i in main._rivals.size():
		if main._rival_archetype(i) == "mage":
			koda = main._rivals[i]
			break
	check("koda rival present", koda != null)
	if koda != null:
		koda.alive = true
		koda.visible = true
		koda.set_meta("arena_bystander", false)
		koda.set_meta("level", 7)
		koda.set_meta("kit_cd", 0.0)
		koda.set_meta("kit_dash_cd", 0.0)
		koda.set_meta("kit_jump_cd", 0.0)
		koda.set_meta("combo_next", "")
		koda.global_position = main._player.global_position \
			+ Vector3(20, 0, 0)
		stamp_cc(koda, true)
		var koda_from: Vector3 = koda.global_position
		rival_tick(main)
		check("koda stunned blink breaks cc dots travels",
			cc_gone(koda) and dots_gone(koda)
			and koda.global_position.distance_to(koda_from) > 3.0
			and str(koda.get_meta("kit_last_action", "")) == "blink"
			and float(koda.get_meta("kit_dash_cd", 0.0)) > 0.0,
			[koda.get_meta("stun_left"), koda.global_position,
				koda.get_meta("kit_last_action", "")])
		# Dash slot on cooldown: no frost, no
		# combo step escapes the stun.
		koda.set_meta("kit_cd", 0.0)
		koda.set_meta("kit_dash_cd", 3.0)
		koda.set_meta("kit_jump_cd", 0.0)
		koda.set_meta("combo_next", "blink")
		koda.set_meta("combo_at", 0.0)
		koda.set_meta("combo_until", GameClock.now() + 2.0)
		koda.set_meta("kit_last_action", "")
		koda.global_position = main._player.global_position \
			+ Vector3(3, 0, 0)
		stamp_cc(koda, true)
		rival_tick(main)
		check("koda stunned blink slot cd refuses kit",
			float(koda.get_meta("stun_left", 0.0)) > 0.0
			and str(koda.get_meta("kit_last_action", "")) == "",
			[koda.get_meta("stun_left"),
				koda.get_meta("kit_last_action", "")])

	# Shield armor: any bubble total above zero
	# grants exactly +5 flat, pools never stack
	# the bonus. Armor 2, hit 20: shielded
	# post-armor 13 soaks from 30 bubble.
	var h1 := fresh_health(2.0)
	h1.grant_bubble(10.0, "a")
	h1.grant_bubble(10.0, "b")
	h1.add_overheal(10.0)
	var eff1: float = h1.effective_armor() \
		if h1.has_method("effective_armor") else -1.0
	h1.take_hit({"damage": 20.0, "kind": "slash",
		"mode": "melee", "team": "player"})
	check("shield armor plus5 nonstacking pools",
		near(eff1, 7.0) and near(h1.health, 100.0)
		and near(h1.bubble_total(), 17.0),
		[eff1, h1.health, h1.bubble_total()])
	# Overheal alone is visible shield: +5 too.
	var h2 := fresh_health(2.0)
	h2.add_overheal(10.0)
	h2.take_hit({"damage": 20.0, "kind": "slash",
		"mode": "melee", "team": "player"})
	# Post-armor 13, overheal soaks 10, HP 97.
	check("overheal shield armor plus5",
		near(h2.health, 97.0) and near(h2.bubble_total(), 0.0)
		and near(h2.effective_armor(), 2.0)
		if h2.has_method("effective_armor") else false,
		[h2.health, h2.bubble_total()])
	# Penetration eats the bonus like armor;
	# minimum poke still 1.
	var h3 := fresh_health(2.0)
	h3.grant_bubble(5.0, "a")
	h3.take_hit({"damage": 20.0, "kind": "slash",
		"mode": "melee", "team": "player",
		"armor_pen": 4.0})
	check("shield armor penetration applies",
		near(h3.health, 88.0) and near(h3.bubble_total(), 0.0),
		[h3.health, h3.bubble_total()])
	var h4 := fresh_health(50.0)
	h4.grant_bubble(5.0, "a")
	var poke: float = h4.take_hit({"damage": 10.0,
		"kind": "slash", "mode": "melee", "team": "player"})
	check("shield armor minimum poke one",
		near(h4.bubble_total(), 4.0) and near(h4.health, 100.0)
		and near(poke, 0.0),
		[h4.bubble_total(), h4.health, poke])
	# The breaking hit benefits; the next does not.
	var h5 := fresh_health(0.0)
	h5.grant_bubble(5.0, "a")
	h5.take_hit({"damage": 20.0, "kind": "slash",
		"mode": "melee", "team": "player"})
	var after_break: float = h5.health
	h5.take_hit({"damage": 20.0, "kind": "slash",
		"mode": "melee", "team": "player"})
	check("shield armor breaking hit benefits next plain",
		near(after_break, 90.0) and near(h5.health, 70.0),
		[after_break, h5.health])
	# Blast: percent pipeline stands, shield
	# bonus subtracts flat after it.
	var h6 := fresh_health(0.0)
	h6.blast_frac = 0.5
	h6.grant_bubble(30.0, "a")
	h6.take_hit({"damage": 40.0, "kind": "fire",
		"mode": "melee", "team": "player", "blast": true})
	check("shield armor blast flat bonus",
		near(h6.health, 100.0) and near(h6.bubble_total(), 15.0),
		[h6.health, h6.bubble_total()])
	# Displayed effective armor in Skills gear
	# line names the live shield bonus.
	hp.reset_bubbles_act_clean()
	hp.grant_bubble(10.0, "wisp")
	var gear: Array = main._gear_lines()
	var armor_line := ""
	for line in gear:
		if str(line).begins_with("Armor:"):
			armor_line = str(line)
	var want_armor := int(round(hp.armor + 5.0))
	check("skills armor line shows shield bonus",
		armor_line.find("(%d)" % want_armor) >= 0,
		[armor_line, hp.armor, want_armor])

	# Every named shield source grants the +5:
	# Bulwark/latent inherent, Crimson decaying,
	# Vesta hearth, Hyperion flash, relic proc.
	var sources_ok := true
	for src in ["bulwark", "latent", "static"]:
		var hs := fresh_health(1.0)
		hs.set_inherent_bubble(src, 20.0, 0.0)
		sources_ok = sources_ok and hs.has_method("effective_armor") \
			and near(hs.effective_armor(), 6.0)
	var hc := fresh_health(1.0)
	hc.grant_decaying_bubble(10.0)
	sources_ok = sources_ok and hc.has_method("effective_armor") \
		and near(hc.effective_armor(), 6.0)
	var hv := fresh_health(1.0)
	hv.top_up_bubble(50.0, "vesta_hearth")
	sources_ok = sources_ok and hv.has_method("effective_armor") \
		and near(hv.effective_armor(), 6.0)
	var hh := fresh_health(1.0)
	hh.add_bubble_no_regen(20.0, "hyperion_flash")
	sources_ok = sources_ok and hh.has_method("effective_armor") \
		and near(hh.effective_armor(), 6.0)
	check("shield armor every named source plus5", sources_ok)

	# Vesta Ascension, player: pressable through
	# stun, full cleanse, complete invulnerability.
	main._class_id = "healer"
	main._level = 7
	main.set_meta("vesta_ascent_cd", 0.0)
	main.set_meta("vesta_ascent_until", 0.0)
	hp.health = max_hp * 0.5
	hp.reset_bubbles_act_clean()
	hp.grant_bubble(10.0, "vesta_hearth")
	stamp_cc(main._player, true)
	main._on_jump()
	var asc_hp: float = hp.health
	var asc_bubble: float = hp.bubble_total()
	check("vesta stunned ascension cleanses invulnerable",
		cc_gone(main._player) and dots_gone(main._player)
		and main._vesta_ascended() and hp.invulnerable,
		[main._player.get_meta("stun_left"),
			main.get_meta("vesta_ascent_until", 0.0),
			hp.invulnerable])
	hp.take_hit({"damage": 999.0, "kind": "slash",
		"mode": "melee", "team": "enemy"})
	hp.take_hit({"damage": 999.0, "kind": "fire",
		"mode": "projectile", "team": "enemy", "blast": true})
	main._damage_player(999.0)
	var SlowToolkit := load(
		"res://addons/slow_toolkit/slow_toolkit.gd")
	var StunGate := load(
		"res://addons/stun_gate/stun_gate.gd")
	SlowToolkit.apply(main._player, 3.0, 0.9)
	SlowToolkit.apply_stacking(main._player, "fire", 3.0, 0.5)
	StunGate.apply(main._player, 3.0)
	var pse: Node = main._player.get_node_or_null("StatusEffects")
	if pse:
		pse.apply_stack("bleed", 50.0, 5.0, null, 5, true)
		pse.apply_stack("poison", 50.0, 5.0, null, 5, false)
		pse._process(1.0)
	check("vesta ascended no damage debuffs refuse",
		near(hp.health, asc_hp)
		and near(hp.bubble_total(), asc_bubble)
		and cc_gone(main._player) and dots_gone(main._player),
		[hp.health, asc_hp, hp.bubble_total(), asc_bubble,
			main._player.get_meta("stun_left"),
			main._player.get_meta("slow_left")])
	# Sable parity: stunned ascension through
	# rival tick, invulnerability survives the
	# creature tick that used to clear it.
	var sable: Node3D = null
	for i in main._rivals.size():
		if main._rival_archetype(i) == "healer":
			sable = main._rivals[i]
			break
	check("sable rival present", sable != null)
	if sable != null:
		sable.alive = true
		sable.visible = true
		sable.set_meta("arena_bystander", false)
		sable.set_meta("level", 7)
		sable.set_meta("kit_cd", 0.0)
		sable.set_meta("kit_dash_cd", 0.0)
		sable.set_meta("kit_jump_cd", 0.0)
		sable.set_meta("combo_next", "")
		sable.set_meta("ascent_until", 0.0)
		sable.health_node.health = sable.health_node.max_health * 0.5
		sable.health_node.grant_bubble(10.0, "vesta_hearth")
		stamp_cc(sable, true)
		rival_tick(main)
		var sable_hp: float = sable.health_node.health
		var sable_bubble: float = sable.health_node.bubble_total()
		var ascended_ok: bool = cc_gone(sable) and dots_gone(sable) \
			and float(sable.get_meta("ascent_until", 0.0)) > GameClock.now() \
			and sable.health_node.invulnerable
		main._tick_creatures(0.016)
		sable.health_node.take_hit({"damage": 999.0,
			"kind": "slash", "mode": "melee", "team": "player",
			"from": main._player})
		SlowToolkit.apply(sable, 3.0, 0.9)
		StunGate.apply(sable, 3.0)
		check("sable stunned ascension invulnerable holds",
			ascended_ok and sable.health_node.invulnerable
			and near(sable.health_node.health, sable_hp)
			and near(sable.health_node.bubble_total(), sable_bubble)
			and cc_gone(sable),
			[ascended_ok, sable.health_node.invulnerable,
				sable.health_node.health, sable_hp,
				sable.get_meta("stun_left")])

	print("round150: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
