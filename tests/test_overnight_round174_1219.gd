extends SceneTree
## Round one hundred seventy-four (Micheal
## 2026-12-29): Scavenger alignment slice
## fourteen, duplicate invented tools cleanse,
## fishing_pose, blink_toolkit synced
## byte-identical from the clean catalog.
## Shipped law exact: Atlas leap clears CC only,
## Vesta Ascension and Merlin blink clear CC and
## DoTs, Lilith vanish sheds DoTs only, Hyperion
## blink cannot cross structures and does not
## cleanse, Merlin/Koda blink phases and cleanses.
## Named adapters outside the synced files:
## callers pass monk timer keys and the chakram
## array key to clear_cc, and pass an explicit
## can_phase bool to BlinkToolkit.dest (mage
## phases, starfall does not). Fishing defaults
## are the shipped numbers exact (grips 0.38 /
## -0.05, reel -0.05, spin 9, crank 0.055).
# Variant loads: the pin calls catalog junk forms
# the consumer typed signatures refuse at parse.
var Cleanse: Variant = load(
	"res://addons/cleanse/cleanse.gd")
var FishingPose: Variant = load(
	"res://addons/fishing_pose/fishing_pose.gd")
var BlinkToolkit: Variant = load(
	"res://addons/blink_toolkit/blink_toolkit.gd")

var passes := 0
var failures := 0

class FakeBrain:
	extends RefCounted
	var enabled := false

class FakeStatus:
	extends Node
	var cleared_all := 0
	var cleared_slow := 0
	func clear_all() -> void:
		cleared_all += 1
	func clear_slow() -> void:
		cleared_slow += 1

class WrongArityStatus:
	extends Node
	func clear_all(_x: Variant) -> void:
		pass
	func clear_slow(_x: Variant) -> void:
		pass

class FakeBody:
	extends Node3D
	var brain: Variant = null
	var alive: Variant = true
	var slow_mult := 0.4
	var facing_yaw := 0.0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _make_body() -> FakeBody:
	var body := FakeBody.new()
	root.add_child(body)
	var se := FakeStatus.new()
	se.name = "StatusEffects"
	body.add_child(se)
	body.set_meta("stun_left", 2.0)
	body.set_meta("monk_kick_slow_left", 2.0)
	body.set_meta("monk_melee_slow_left", 2.0)
	body.set_meta("chakram_slow_stacks", [0.5, 0.5])
	body.set_meta("slow_mult", 0.4)
	body.set_meta("slow_stacks", 3)
	var brain := FakeBrain.new()
	body.brain = brain
	return body

const CC_TIMERS := ["monk_kick_slow_left",
	"monk_melee_slow_left"]
const CC_ARRAYS := ["chakram_slow_stacks"]

func _init() -> void:
	var has_shell := FileAccess.file_exists(
		"res://addons/cleanse/plugin.cfg")

	# --- cleanse: shipped law exact ---
	# Adapter form: caller keys ride the call.
	# Pre-sync consumer hardcodes the same keys,
	# so the settled checks call the shipped form.
	var leap := _make_body()
	if has_shell:
		Cleanse.clear_cc(leap, false,
			CC_TIMERS, CC_ARRAYS)
	else:
		Cleanse.clear_cc(leap)
	check("leap cleanse clears stun monk chakram",
		float(leap.get_meta("stun_left")) == 0.0
		and float(leap.get_meta(
			"monk_kick_slow_left")) == 0.0
		and float(leap.get_meta(
			"monk_melee_slow_left")) == 0.0
		and (leap.get_meta(
			"chakram_slow_stacks") as Array).is_empty())
	var leap_se: FakeStatus = leap.get_node(
		"StatusEffects")
	check("leap cleanse keeps DoTs, unpublishes slow",
		leap_se.cleared_all == 0
		and leap_se.cleared_slow == 1
		and float(leap.get_meta("slow_mult")) == 1.0
		and int(leap.get_meta("slow_stacks")) == 0
		and leap.slow_mult == 1.0,
		[leap_se.cleared_all, leap_se.cleared_slow])
	check("cleanse wakes living brain",
		(leap.brain as FakeBrain).enabled)
	var full := _make_body()
	if has_shell:
		Cleanse.clear_cc(full, true,
			CC_TIMERS, CC_ARRAYS)
	else:
		Cleanse.clear_cc(full, true)
	var full_se: FakeStatus = full.get_node(
		"StatusEffects")
	check("ascension/blink full cleanse clears DoTs",
		full_se.cleared_all == 1
		and float(full.get_meta("stun_left")) == 0.0)
	var vanish := _make_body()
	Cleanse.clear_dots(vanish)
	var vanish_se: FakeStatus = vanish.get_node(
		"StatusEffects")
	check("vanish sheds DoTs only, CC stays",
		vanish_se.cleared_all == 1
		and float(vanish.get_meta("stun_left")) == 2.0
		and float(vanish.get_meta(
			"monk_kick_slow_left")) == 2.0)
	var dead := _make_body()
	dead.alive = false
	if has_shell:
		Cleanse.clear_cc(dead, false,
			CC_TIMERS, CC_ARRAYS)
	else:
		Cleanse.clear_cc(dead)
	check("cleanse dead brain stays off",
		not (dead.brain as FakeBrain).enabled)
	if has_shell:
		check("cleanse junk body reads false",
			Cleanse.clear_cc(null) == false
			and Cleanse.clear_dots(null) == false
			and Cleanse.clear_cc("junk") == false)
		var junk_dots := _make_body()
		Cleanse.clear_cc(junk_dots, "yes",
			CC_TIMERS, CC_ARRAYS)
		var jd_se: FakeStatus = junk_dots.get_node(
			"StatusEffects")
		check("cleanse dots explicit bool only",
			jd_se.cleared_all == 0
			and jd_se.cleared_slow == 1)
		var wrong := FakeBody.new()
		root.add_child(wrong)
		var wse := WrongArityStatus.new()
		wse.name = "StatusEffects"
		wrong.add_child(wse)
		wrong.set_meta("stun_left", 2.0)
		var wbrain := FakeBrain.new()
		wrong.brain = wbrain
		Cleanse.clear_cc(wrong, true,
			CC_TIMERS, CC_ARRAYS)
		check("cleanse wrong-arity seam inert, brain wakes",
			float(wrong.get_meta("stun_left")) == 0.0
			and wbrain.enabled
			and wrong.slow_mult == 1.0)
		var padded := _make_body()
		Cleanse.clear_cc(padded, false,
			[" monk_kick_slow_left "],
			[&"chakram_slow_stacks"])
		check("cleanse padded/StringName keys land",
			float(padded.get_meta(
				"monk_kick_slow_left")) == 0.0
			and (padded.get_meta(
				"chakram_slow_stacks") as Array)
				.is_empty())
	else:
		for n in ["cleanse junk body reads false",
				"cleanse dots explicit bool only",
				"cleanse wrong-arity seam inert, brain wakes",
				"cleanse padded/StringName keys land"]:
			check(n, false, "catalog form absent")

	# --- fishing pose: shipped numbers exact ---
	var pose: Variant = FishingPose.new()
	check("fishing defaults shipped exact",
		pose.get("grip_right_z") == 0.38
		and pose.get("grip_left_z") == -0.05
		and pose.get("reel_z") == -0.05
		and pose.get("reel_spin_speed") == 9.0
		and pose.get("crank_radius") == 0.055,
		[pose.get("grip_right_z"),
			pose.get("grip_left_z"),
			pose.get("crank_radius")])
	var player := FakeBody.new()
	root.add_child(player)
	for arm_name in ["ArmL", "ArmR"]:
		var arm := Node3D.new()
		arm.name = arm_name
		arm.position = Vector3(
			-0.25 if arm_name == "ArmL" else 0.25,
			1.45, 0)
		player.add_child(arm)
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0, -0.32, 0)
		arm.add_child(elbow)
		var hand := Node3D.new()
		hand.name = "Hand"
		hand.position = Vector3(0, -0.30, 0)
		elbow.add_child(hand)
	var pole := Node3D.new()
	pole.position = Vector3(0.35, 0.92, -0.55)
	root.add_child(pole)
	var reel := Node3D.new()
	reel.name = "ReelSpin"
	pole.add_child(reel)
	await process_frame
	var held: Dictionary = pose.apply(player, pole,
		"waiting", false, 0.016)
	check("fishing grips pole-local shipped",
		(held["grip_right"] as Vector3).distance_to(
			pole.to_global(Vector3(0, 0, 0.38))) < 0.001
		and (held["grip_left"] as Vector3).distance_to(
			pole.to_global(Vector3(0, 0, -0.05))) < 0.001
		and not bool(held["reeling"]), held)
	var arm_l: Node3D = player.get_node("ArmL")
	var posed := arm_l.global_transform
	var reeling: Dictionary = pose.apply(player, pole,
		"reeling", true, 0.1)
	var center: Vector3 = pole.to_global(
		Vector3(0.06, -0.12, -0.05))
	check("fishing left hand cranks close to reel",
		bool(reeling["reeling"])
		and absf(float(reeling["spin"]) - 0.9) < 0.001
		and absf((reeling["grip_left"] as Vector3)
			.distance_to(center) - 0.055) < 0.001
		and absf(reel.rotation.x - 0.9) < 0.001,
		reeling)
	pose.clear()
	check("fishing clear hands arms back",
		arm_l.transform.origin.distance_to(
			Vector3(-0.25, 1.45, 0)) < 0.001
		and arm_l.rotation.length() < 0.001,
		[arm_l.transform, posed])
	if has_shell:
		check("fishing junk apply empty",
			pose.apply(null, null, "reeling",
				true, 0.1).is_empty()
			and pose.apply(player, null, 7,
				"yes", NAN).is_empty())
		pose.spin = NAN
		var nan_frame: Dictionary = pose.apply(
			player, pole, "reeling", true, NAN)
		check("fishing NaN spin/delta stays finite",
			is_finite(float(nan_frame["spin"])),
			nan_frame)
		pose.clear()
	else:
		check("fishing junk apply empty", false,
			"catalog form absent")
		check("fishing NaN spin/delta stays finite",
			false, "catalog form absent")

	# --- blink: shipped law exact ---
	# Adapter form: explicit can_phase bool.
	# Pre-sync consumer takes the class id.
	var anchors := [Vector2(0, -8)]
	var merlin: Vector3
	var hyper: Vector3
	var crossing: Vector3
	var beside: Vector3
	var escape: Vector3
	if has_shell:
		merlin = BlinkToolkit.dest(true,
			Vector3.ZERO, Vector3(0, 0, -1), 7.56,
			anchors)
		hyper = BlinkToolkit.dest(false,
			Vector3.ZERO, Vector3(0, 0, -1), 8.0,
			anchors)
		crossing = BlinkToolkit.dest(false,
			Vector3(0, 0, 6), Vector3(0, 0, -1), 12.0,
			[Vector2(0, 0)])
		beside = BlinkToolkit.dest(false,
			Vector3(5, 0, 0), Vector3(0, 0, -1), 8.0,
			anchors)
		escape = BlinkToolkit.dest(false,
			Vector3(0, 0, -8), Vector3(0, 0, 1), 8.0,
			anchors)
	else:
		merlin = BlinkToolkit.dest("mage",
			Vector3.ZERO, Vector3(0, 0, -1), 7.56,
			anchors)
		hyper = BlinkToolkit.dest("starfall",
			Vector3.ZERO, Vector3(0, 0, -1), 8.0,
			anchors)
		crossing = BlinkToolkit.dest("starfall",
			Vector3(0, 0, 6), Vector3(0, 0, -1), 12.0,
			[Vector2(0, 0)])
		beside = BlinkToolkit.dest("starfall",
			Vector3(5, 0, 0), Vector3(0, 0, -1), 8.0,
			anchors)
		escape = BlinkToolkit.dest("starfall",
			Vector3(0, 0, -8), Vector3(0, 0, 1), 8.0,
			anchors)
	check("merlin blink phases through structure",
		merlin == Vector3(0, 0, -7.56), merlin)
	check("hyperion dest inside footprint stays",
		hyper == Vector3.ZERO, hyper)
	check("hyperion crossing footprint cancels",
		crossing == Vector3(0, 0, 6), crossing)
	check("hyperion beside structure lands",
		beside == Vector3(5, 0, -8), beside)
	check("blink escape from inside never traps",
		escape == Vector3(0, 0, 0), escape)
	check("blink footprint radius shipped 4",
		BlinkToolkit.FOOTPRINT_RADIUS == 4.0)
	var phase_land: Vector3 = BlinkToolkit.resolve(
		Vector3(0, 0, 6), Vector3(0, 0, 0),
		[Vector2(0, 0)], true)
	check("phase resolve extends to clear ground",
		phase_land.z < -3.9, phase_land)
	var face: Vector3 = BlinkToolkit.resolve(
		Vector3(0, 0, 10), Vector3(0, 0, -10),
		[Vector2(0, 0)], false)
	check("solid resolve stops at footprint face",
		face.z > 4.19 and face.z < 4.21, face)
	var out: Vector3 = BlinkToolkit.resolve(
		Vector3(0, 0, 0), Vector3(0, 0, -10),
		[Vector2(0, 0)], false)
	check("resolve starting inside escapes",
		out == Vector3(0, 0, -10), out)
	if has_shell:
		check("blink junk distance stays finite",
			BlinkToolkit.dest(false, Vector3.ZERO,
				Vector3(0, 0, -1), NAN, anchors)
				== Vector3.ZERO
			and BlinkToolkit.dest(false, Vector3.ZERO,
				Vector3(0, 0, -1), INF, anchors)
				.is_finite())
		check("blink junk anchors skipped, real blocks",
			BlinkToolkit.dest(false, Vector3.ZERO,
				Vector3(0, 0, -1), 8.0,
				["junk", null, Vector2(0, -8)])
				== Vector3.ZERO)
		check("blink phase explicit bool only",
			BlinkToolkit.dest("mage", Vector3.ZERO,
				Vector3(0, 0, -1), 8.0, anchors)
				== Vector3.ZERO)
	else:
		for n in ["blink junk distance stays finite",
				"blink junk anchors skipped, real blocks",
				"blink phase explicit bool only"]:
			check(n, false, "catalog form absent")

	# --- shells and manifest land with the sync ---
	check("plugin shells present all three",
		FileAccess.file_exists(
			"res://addons/cleanse/plugin.cfg")
		and FileAccess.file_exists(
			"res://addons/fishing_pose/plugin.cfg")
		and FileAccess.file_exists(
			"res://addons/blink_toolkit/plugin.cfg"))
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var rows: Dictionary = manifest.get("addons", {})
	var identical := true
	for a in ["cleanse", "fishing_pose",
			"blink_toolkit"]:
		var row: Dictionary = rows.get(a, {})
		if str(row.get("status", "")) != "identical" \
				or str(row.get("vendored_from", "")) \
				!= "b1d69a3":
			identical = false
	check("manifest three identical vendored b1d69a3",
		identical, rows.get("cleanse", {}))

	print("ROUND174 ", passes, " PASS ", failures,
		" FAIL")
	quit(1 if failures > 0 else 0)
