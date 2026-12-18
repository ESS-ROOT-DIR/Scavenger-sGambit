extends SceneTree
## Micheal 2026-12-18: no bending knees, player gates at
## different movement speeds wonky. Creator rigs carry
## Knee/Elbow/Foot joints; LimbAnim now bends them by gait
## band (idle/walk/jog/sprint), blended across gates, for
## every actor on the shared anim (player, rivals, farm).
## Run: godot --headless --fixed-fps 60 -s tests/test_gait_knees.gd

const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const ActorSkin := preload("res://game/actor_skin.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Speed gates: partial stick walks, class run speeds
	# (6.0 x 0.8-1.25 = 4.8-7.5) jog to sprint.
	check("band idle", LimbAnim.gait_band_for(0.0) == "idle")
	check("band walk", LimbAnim.gait_band_for(2.0) == "walk")
	check("band jog vulcan full stick",
		LimbAnim.gait_band_for(4.8) == "jog")
	check("band sprint base run",
		LimbAnim.gait_band_for(6.0) == "sprint")
	check("band sprint zephyr",
		LimbAnim.gait_band_for(7.5) == "sprint")
	# Amplitude grows with speed, no pop at the gates:
	# sampled across each boundary the step stays small.
	var amps := [0.0, 2.0, 4.0, 6.0, 7.5].map(
		func(s): return LimbAnim.knee_amp_for(s))
	check("knee amp idle zero walk jog sprint grows",
		amps[0] == 0.0 and amps[1] > 0.3 and amps[2] > amps[1]
		and amps[3] > amps[2] and amps[4] > 1.3, amps)
	var smooth := true
	var prev := 0.0
	for i in 161:
		var a := LimbAnim.knee_amp_for(i * 0.05)
		if absf(a - prev) > 0.05:
			smooth = false
		prev = a
	check("knee amp no pop across gates", smooth)
	# Bend timing: peak in swing-through (phase ~0.5),
	# near straight at heel strike (pi/2) and stance.
	var amp := LimbAnim.knee_amp_for(6.0)
	check("knee bends swing-through",
		LimbAnim.knee_bend_at(0.35, amp) > amp * 0.9)
	check("knee straightens heel strike",
		LimbAnim.knee_bend_at(PI * 0.5, amp) < amp * 0.45,
		LimbAnim.knee_bend_at(PI * 0.5, amp))
	check("knee mostly straight stance",
		LimbAnim.knee_bend_at(PI, amp) < amp * 0.1)

	# Live creator body: pose() drives the real joints.
	var visual := Node3D.new()
	root.add_child(visual)
	var body := ActorSkin.apply(visual, "shield", "low")
	var anim: Node = LimbAnim.new()
	anim.rig = body
	root.add_child(anim)
	anim._capture_rig_base()
	var knee_l: Node3D = body.get_node("Rig/LegL/Knee")
	var knee_r: Node3D = body.get_node("Rig/LegR/Knee")
	var elbow_r: Node3D = body.get_node("Rig/ArmR/Elbow")
	# Idle: knees straight.
	anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	check("idle knees straight band idle",
		absf(knee_l.rotation.x) < 0.01
		and absf(knee_r.rotation.x) < 0.01
		and anim.gait_band == "idle",
		[knee_l.rotation.x, knee_r.rotation.x])
	# Walk swing-through: left knee bent backward (negative
	# x), right leg in stance near straight.
	anim.pose(2.0, 0.35, "punch", 1.0, false, false)
	check("walk left knee bends right carries",
		knee_l.rotation.x < -0.25 and knee_r.rotation.x > -0.2
		and anim.gait_band == "walk",
		[knee_l.rotation.x, knee_r.rotation.x])
	# Sprint heel-kick is much deeper than walk, elbows pump.
	anim.pose(6.5, 0.35, "punch", 1.0, false, false)
	check("sprint heel kick deep elbow pump lean",
		knee_l.rotation.x < -1.1 and elbow_r.rotation.x > 0.8
		and anim.gait_band == "sprint"
		and body.rotation.x < -0.1,
		[knee_l.rotation.x, elbow_r.rotation.x, body.rotation.x])
	# Opposite phase swaps the bent leg.
	anim.pose(6.5, 0.35 + PI, "punch", 1.0, false, false)
	check("sprint opposite phase swaps knee",
		knee_r.rotation.x < -1.1 and knee_l.rotation.x > -0.35,
		[knee_l.rotation.x, knee_r.rotation.x])
	# Airborne and dash keep knees bent, never stiff.
	anim.pose(6.0, 0.0, "punch", 1.0, false, true)
	check("airborne knees tucked",
		knee_l.rotation.x < -0.6 and knee_r.rotation.x < -0.35,
		[knee_l.rotation.x, knee_r.rotation.x])
	anim.pose(14.0, 0.0, "punch", 1.0, false, false, true)
	check("dash back knee kicks",
		knee_l.rotation.x < -0.9,
		[knee_l.rotation.x, knee_r.rotation.x])
	# Crouch pose flags bend both knees.
	anim.pose(0.0, 0.0, "punch", 1.0, false, false,
		false, false, "trap_place")
	check("trap crouch both knees bent",
		knee_l.rotation.x < -1.1 and knee_r.rotation.x < -1.0,
		[knee_l.rotation.x, knee_r.rotation.x])
	# Held weapon rides the Hand through elbow bend.
	anim.pose(6.5, 0.35, "chop", 1.0, false, false)
	anim.show_weapon("Sword")
	var hand: Node3D = body.get_node("Rig/ArmR/Elbow/Hand")
	check("held weapon parented to hand",
		hand.get_child_count() > 1, hand.get_child_count())
	# Reset straightens sub-joints.
	anim.reset_pose()
	check("reset pose knees elbows straight",
		absf(knee_l.rotation.x) < 0.01
		and absf(elbow_r.rotation.x) < 0.01
		and anim.gait_band == "idle")
	# Every pantheon preset carries knee joints to bend.
	var all_knees := true
	for archetype in ActorSkin.PRESET_FOR:
		var v := Node3D.new()
		root.add_child(v)
		var b := ActorSkin.apply(v, archetype, "low")
		if b == null or b.get_node_or_null("Rig/LegL/Knee") == null \
				or b.get_node_or_null("Rig/LegR/Knee") == null \
				or b.get_node_or_null("Rig/ArmL/Elbow") == null:
			all_knees = false
	check("all nine presets have knees elbows", all_knees)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
