extends SceneTree
## Aim snap pins. Positive controls: an off-axis target really
## gets snapped to on touch/pad and really gets refused on
## mouse outside its tight cone; lead really offsets toward
## target travel and really caps; click point really lands on
## the aim plane.
## Run: godot --headless -s tests/test_aim_snap.gd
const AimSnap := preload("res://game/aim_snap.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func body_at(pos: Vector3, vel: Vector3 = Vector3.ZERO) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.position = pos
	b.velocity = vel
	root.add_child(b)
	return b

func at_angle(deg: float, dist: float) -> Vector3:
	# Forward is -z; rotate around y by deg.
	var r := deg_to_rad(deg)
	return Vector3(sin(r), 0, -cos(r)) * dist

func _init() -> void:
	await process_frame
	var origin := Vector3.ZERO
	var forward := Vector3(0, 0, -1)
	var bow := Resource.new()
	bow.set_meta("mode", "projectile")
	# Weapon fields are read via get(); use a real weapon res.
	var weapon: Resource = load("res://data/weapons/bow.tres")
	var fists: Resource = load("res://data/weapons/fists.tres")
	check("bow is projectile", str(weapon.get("mode")) == "projectile")
	check("fists melee", str(fists.get("mode")) == "melee")

	# Profiles.
	check("mouse profile", AimSnap.profile_for("mouse") == "mouse")
	for device in ["touch", "pad", "keyboard"]:
		check(device + " snap profile", AimSnap.profile_for(device) == "snap")
	check("mouse cone tighter than snap",
		AimSnap.cone_dot("mouse", false) > AimSnap.cone_dot("touch", false))

	# Snap cone: 40 deg off-axis projectile target selected,
	# 60 deg at range refused; melee cone wider, 45 accepted,
	# 60 refused.
	var near20 := body_at(at_angle(20.0, 10.0))
	var far45 := body_at(at_angle(40.0, 10.0))
	var far60 := body_at(at_angle(60.0, 18.0))
	check("touch snap picks 20deg",
		AimSnap.select("touch", origin, forward, 30.0, [near20], [], false) == near20)
	check("pad snap picks 20deg",
		AimSnap.select("pad", origin, forward, 30.0, [near20], [], false) == near20)
	check("touch projectile picks 40deg",
		AimSnap.select("touch", origin, forward, 30.0, [far45], [], false) == far45)
	check("touch projectile refuses 60deg at range",
		AimSnap.select("touch", origin, forward, 30.0, [far60], [], false) == null)
	# Kiting fallback: cone empty, close chaser behind snaps.
	var chaser := body_at(Vector3(0, 0, 6))
	check("close chaser behind snaps when cone empty",
		AimSnap.select("touch", origin, forward, 18.0, [chaser], [], false) == chaser)
	check("mouse never falls back behind",
		AimSnap.select("mouse", origin, forward, 18.0, [chaser], [], false) == null)
	# Sticky lock: snapped target strafing out of cone stays.
	var sticky := body_at(at_angle(70.0, 12.0))
	var newcomer := body_at(at_angle(0.0, 8.0))
	check("sticky target held outside cone",
		AimSnap.select("touch", origin, forward, 18.0,
			[newcomer, sticky], [], false, sticky) == sticky)
	var melee45 := body_at(at_angle(45.0, 1.8))
	var melee60 := body_at(at_angle(60.0, 1.8))
	check("touch melee picks 45deg",
		AimSnap.select("touch", origin, forward, 1.5, [melee45], [], true) == melee45)
	check("touch melee refuses 60deg",
		AimSnap.select("touch", origin, forward, 1.5, [melee60], [], true) == null)

	# Mouse tight cone: 2 deg snapped, 10 deg refused (exact
	# click takes over in main), even at point blank.
	var mouse2 := body_at(at_angle(2.0, 10.0))
	var mouse10 := body_at(at_angle(10.0, 3.0))
	check("mouse picks 2deg",
		AimSnap.select("mouse", origin, forward, 30.0, [mouse2], [], false) == mouse2)
	check("mouse refuses 10deg",
		AimSnap.select("mouse", origin, forward, 30.0, [mouse10], [], false) == null)

	# Facing beats nearer-at-edge on snap score.
	var faced := body_at(at_angle(0.0, 12.0))
	var edge := body_at(at_angle(28.0, 8.0))
	check("faced target beats nearer edge target",
		AimSnap.select("touch", origin, forward, 30.0, [edge, faced], [], false) == faced)
	# Rival preference is not absolute: creature dead ahead in
	# face beats far rival at cone edge; faced rival beats
	# creature at edge.
	var face_creature := body_at(at_angle(0.0, 4.0))
	var edge_rival := body_at(at_angle(40.0, 16.0))
	check("face creature beats far edge rival",
		AimSnap.select("touch", origin, forward, 30.0,
			[edge_rival, face_creature], [edge_rival], false) == face_creature)
	var faced_rival := body_at(at_angle(0.0, 12.0))
	var edge_creature := body_at(at_angle(40.0, 10.0))
	check("faced rival beats edge creature",
		AimSnap.select("touch", origin, forward, 30.0,
			[edge_creature, faced_rival], [faced_rival], false) == faced_rival)

	# Intercept lead: crossing target, solved flight time.
	var crossing := body_at(Vector3(0, 0, -20), Vector3(4, 0, 0))
	var lead := AimSnap.lead_offset("touch", origin, crossing, weapon)
	check("lead toward travel +x", lead.x > 0.1 and absf(lead.z) < 0.001)
	var speed := float(weapon.get("speed"))
	# |rel + vel*t| = speed*t, rel=(0,-20), vel=(4,0):
	# t = 20 / sqrt(speed^2 - 16), lead = 4t.
	var expected := minf(0.75 * 4.0 * 20.0 / sqrt(speed * speed - 16.0),
		AimSnap.LEAD_CAP)
	check("lead is solved intercept capped",
		is_equal_approx(lead.length(), expected))
	# Actual projectile speed scale shortens flight, less lead.
	var slow_crossing := body_at(Vector3(0, 0, -10), Vector3(2, 0, 0))
	var unscaled := AimSnap.lead_offset("touch", origin, slow_crossing, weapon)
	var scaled := AimSnap.lead_offset("touch", origin, slow_crossing, weapon, 1.5)
	check("speed scale reduces lead", scaled.length() < unscaled.length()
		and scaled.x > 0.0)
	var fast := body_at(Vector3(0, 0, -30), Vector3(30, 0, 0))
	check("lead caps at LEAD_CAP", is_equal_approx(
		AimSnap.lead_offset("pad", origin, fast, weapon).length(),
		AimSnap.LEAD_CAP))
	check("mouse lead is zero, exact means exact",
		AimSnap.lead_offset("mouse", origin, crossing, weapon) == Vector3.ZERO)
	check("still target no lead", AimSnap.lead_offset(
		"touch", origin, body_at(Vector3(0, 0, -10)), weapon) == Vector3.ZERO)

	# Click point lands on the aim plane, exact.
	var point := AimSnap.click_point(Vector3(0, 10, 10),
		Vector3(0, -1, -1).normalized(), 0.8)
	check("click point on plane", is_equal_approx(point.y, 0.8))
	check("click point ahead", point.z < 10.0)
	var parallel := AimSnap.click_point(Vector3.ZERO, Vector3(0, 0, -1), 0.8)
	check("parallel ray fallback far point", parallel.z == -40.0)

	# Reach still binds snap selection.
	var beyond := body_at(at_angle(0.0, 31.0))
	check("beyond reach refused",
		AimSnap.select("touch", origin, forward, 30.0, [beyond], [], false) == null)

	print("test_aim_snap: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
