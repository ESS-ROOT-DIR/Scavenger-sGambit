extends SceneTree
## Round one hundred sixty-five (Micheal 2026-12-29):
## Scavenger alignment slice five. neutral_engage and
## cc_visuals re-sync byte-identical from the clean
## catalog; junk guards land, shipped chances, linger,
## CC colors/geometry stay. Catalog genericized away
## two shipped laws, kept by caller adapter in main:
## nemesis always hunts the player, and trap-slot root
## coils / disengage-slot slow ring read on the body.
## hoe_tend_anim does NOT sync: the catalog stroke is
## the pre-round149 generic (shaft 0.10 through the
## body, whole-body tilt, no leg IK, no foot_ground),
## and the consumer stroke is phone-verified
## "Hoe sexy" 2026-12-23. Tweaked for the game,
## diverged-approved, stroke pinned exact here so no
## future sync can quiet-regress it.
var NeutralEngage = load(
	"res://addons/neutral_engage/neutral_engage.gd")
var CCVisuals = load(
	"res://addons/cc_visuals/cc_visuals.gd")
var HoeTend = load(
	"res://addons/hoe_tend_anim/hoe_tend_anim.gd")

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

## Typed entry points script-error on junk and abort
## the caller, so junk blocks only run once the sync
## lands Variant params; before that the gate check
## itself is the counted red.
func _takes_variant(script: GDScript,
		method: String) -> bool:
	for m in script.get_script_method_list():
		if m["name"] == method:
			for a in m["args"]:
				if int(a["type"]) != TYPE_NIL:
					return false
			return true
	return false

func _cc(body: Node, part: String) -> bool:
	var node_root := body.get_node_or_null("CCVisuals")
	if node_root == null or not node_root.visible:
		return false
	var node := node_root.get_node_or_null(part)
	return node != null and node.visible

func _init() -> void:
	# Neutral engage settled law.
	var ne_consts: Dictionary = \
		NeutralEngage.get_script_constant_map()
	check("neutral half chance, ten second linger",
		float(ne_consts.get(
			"DEFAULT_ENGAGE_CHANCE", -1.0)) == 0.5
		and float(ne_consts.get(
			"DEFAULT_DEFENSE_LINGER", -1.0)) == 10.0)
	check("neutral roll under half hunts",
		NeutralEngage.hunts_player(
			"neutral", 0.25, -1.0, 100.0))
	check("neutral roll over half stands down",
		not NeutralEngage.hunts_player(
			"neutral", 0.75, -1.0, 100.0)
		and not NeutralEngage.hunts_player(
			"neutral", 0.5, -1.0, 100.0))
	check("provoked neutral full defense, then lapses",
		NeutralEngage.hunts_player(
			"neutral", 0.99, 110.0, 100.0)
		and not NeutralEngage.hunts_player(
			"neutral", 0.99, 110.0, 111.0))
	check("provoked stamp is now plus linger",
		NeutralEngage.provoked_until(100.0) == 110.0)
	check("enemy always, friendly never",
		NeutralEngage.hunts_player(
			"enemy", 0.99, -1.0, 100.0)
		and not NeutralEngage.hunts_player(
			"friendly", 0.0, 999.0, 100.0))
	var ne_variant := _takes_variant(
		NeutralEngage, "hunts_player")
	check("neutral entry takes Variant junk",
		ne_variant)
	if ne_variant:
		check("junk roll never hunts unprovoked",
			not NeutralEngage.hunts_player(
				"neutral", NAN, -1.0, 100.0)
			and not NeutralEngage.hunts_player(
				"neutral", true, -1.0, 100.0)
			and not NeutralEngage.hunts_player(
				"neutral", 2.0, -1.0, 100.0))
		check("wrapped disposition and string roll land",
			NeutralEngage.hunts_player(
				" Neutral ", "0.25", -1.0, 100.0))
		check("junk clock stamps NAN, junk linger shipped",
			is_nan(NeutralEngage.provoked_until("soon"))
			and NeutralEngage.provoked_until(
				100.0, "junk") == 110.0)
	# CC visuals settled states on a bare body.
	var body := Node3D.new()
	root.add_child(body)
	body.set_meta("stun_left", 2.0)
	var state: Dictionary = CCVisuals.state_of(body)
	check("stun state reads stars",
		bool(state["stunned"])
		and not bool(state["rooted"])
		and not bool(state["slowed"]))
	body.set_meta("stun_left", 0.0)
	body.set_meta("slow_left", 5.0)
	body.set_meta("slow_amount", 0.9)
	body.set_meta("slow_decay", true)
	state = CCVisuals.state_of(body)
	check("vine slow reads rooted, not slowed",
		bool(state["rooted"])
		and not bool(state["slowed"]))
	body.set_meta("slow_amount", 0.5)
	body.set_meta("slow_decay", false)
	state = CCVisuals.state_of(body)
	check("plain slow reads slowed, not rooted",
		bool(state["slowed"])
		and not bool(state["rooted"]))
	body.set_meta("slow_left", 0.0)
	state = CCVisuals.state_of(body)
	check("clean body reads clean",
		not bool(state["stunned"])
		and not bool(state["rooted"])
		and not bool(state["slowed"]))
	var cc_config := false
	for m in CCVisuals.get_script_method_list():
		if m["name"] == "state_of":
			cc_config = m["args"].size() == 2
	check("cc state takes caller config", cc_config)
	if cc_config:
		check("null body reads clean, never errors",
			CCVisuals.state_of(null) == {
				"stunned": false, "rooted": false,
				"slowed": false})
		body.set_meta("stun_left", "junk")
		body.set_meta("slow_left", NAN)
		state = CCVisuals.state_of(body)
		check("junk meta clocks read clean",
			not bool(state["stunned"])
			and not bool(state["slowed"]))
		body.set_meta("stun_left", 0.0)
		body.set_meta("slow_left", 0.0)
	# Hoe stroke pinned exact, phone-verified.
	check("hoe period bite drag exact",
		HoeTend.PERIOD == 1.6
		and HoeTend.BITE_PHASE == 0.46
		and HoeTend.DRAG_END == 0.78)
	check("hoe shaft plane clears chest at 0.30",
		HoeTend.HOE_SIDE == 0.30)
	var bite: Dictionary = HoeTend.pose_at(
		HoeTend.PERIOD * HoeTend.BITE_PHASE)
	check("bite pose exact round149 table",
		is_equal_approx(float(bite["hoe_pitch"]), 0.95)
		and is_equal_approx(
			float(bite["torso_lean"]), 0.46)
		and is_equal_approx(float(bite["knee_l"]), 1.05)
		and is_equal_approx(float(bite["knee_r"]), 0.82),
		bite)
	var lift: Dictionary = HoeTend.pose_at(
		HoeTend.PERIOD * 0.30)
	check("lift pose exact round149 table",
		is_equal_approx(float(lift["hoe_pitch"]), 1.12)
		and is_equal_approx(
			float(lift["grip_height"]), 1.14), lift)
	var apply_args := 0
	for m in HoeTend.get_script_method_list():
		if m["name"] == "apply":
			apply_args = m["args"].size()
	check("hoe apply keeps foot_ground sampler",
		apply_args == 6, apply_args)
	# Plugin shells present for all three.
	for addon in ["neutral_engage", "cc_visuals",
			"hoe_tend_anim"]:
		check(addon + " plugin shell present",
			FileAccess.file_exists(
				"res://addons/" + addon + "/plugin.cfg")
			and FileAccess.file_exists(
				"res://addons/" + addon + "/plugin.gd"))
	# Caller adapters in main: nemesis hunts, trap
	# coils, disengage ring, metas restored exact.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("archer")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var rival: Node3D = main._rivals[0]
	main._rival_entry(rival.rival_name)[
		"disposition"] = "nemesis"
	check("nemesis hunts player through caller",
		main._player in main._foe_candidates(rival))
	main._rival_entry(rival.rival_name)[
		"disposition"] = "friendly"
	check("friendly never hunts player",
		main._player not in main._foe_candidates(rival))
	rival.set_meta("trap_slow_left", 30.0)
	rival.set_meta("trap_slow_amount", 0.9)
	main._tick_creatures(0.016)
	check("rope trap coils through caller",
		_cc(rival, "RootCoils")
		and not _cc(rival, "SlowRing"))
	check("trap mirror restores slow slot exact",
		float(rival.get_meta("slow_left", 0.0)) == 0.0
		and float(rival.get_meta(
			"slow_amount", 0.0)) == 0.0)
	rival.set_meta("trap_slow_left", 0.0)
	rival.set_meta("disengage_slow_left", 30.0)
	rival.set_meta("disengage_slow_amount", 0.5)
	main._tick_creatures(0.016)
	check("disengage ring through caller",
		_cc(rival, "SlowRing")
		and not _cc(rival, "RootCoils"))
	check("disengage mirror restores slow slot exact",
		float(rival.get_meta("slow_left", 0.0)) == 0.0
		and float(rival.get_meta(
			"slow_amount", 0.0)) == 0.0)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
