extends SceneTree
## Round thirty-nine (Micheal 2026-12-20 06:12 EST):
## shield bash was flying like a leap; Crimson Aegis
## still OP. Bash is a grounded dash, leap arc never
## rides it. Crimson pays rival/person kills only,
## smaller, decaying, base stats trimmed.
const Health := preload("res://addons/combat/health.gd")
const Player := preload("res://game/player.gd")
const Procs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	root.add_child(body)
func _init() -> void:
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
	_floor()
	# Flat grounded bash: no rise, real travel.
	var p = Player.new()
	root.add_child(p)
	p.position = Vector3(0, 0.1, 0)
	for i in 20: await physics_frame
	var start: Vector3 = p.global_position
	var start_y: float = p.global_position.y
	p.press_dash()
	var max_y: float = p.global_position.y
	for i in 30:
		await physics_frame
		max_y = maxf(max_y, p.global_position.y)
	var travelled: float = Vector2(
		p.global_position.x - start.x,
		p.global_position.z - start.z).length()
	check("bash stays grounded flat", max_y - start_y <= 0.05,
		[start_y, max_y])
	check("bash travel control", travelled >= 2.0, travelled)
	# Leap-bash geometry kept from round thirty-seven.
	var air := Player.LEAP_SPEED / Player.LEAP_GRAVITY_RISE \
		+ sqrt(2.0 * 4.0 / Player.LEAP_GRAVITY_FALL)
	check("leap lands inside bash radius",
		Player.SPEED * Player.LEAP_DISTANCE_MULT * air <= 8.0,
		Player.SPEED * Player.LEAP_DISTANCE_MULT * air)
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	# Blink Strike rivals only: player segment reads
	# _rivals, never _foe_candidates (creatures/bats).
	var blink_seg := main_src.substr(
		main_src.find('if _effect("blink_strike")'), 700)
	check("blink targets rivals only",
		blink_seg.find("for foe in _rivals:") >= 0
		and blink_seg.find("for foe in _foe_candidates") < 0, blink_seg)
	var procs_src := FileAccess.get_file_as_string(
		"res://addons/rival_relic_procs/rival_relic_procs.gd")
	var rival_blink := procs_src.substr(
		procs_src.find('if bool(plan["blink_strike"])'), 500)
	check("rival blink persons only",
		rival_blink.find('foe_kind') >= 0,
		rival_blink)
	# Crimson Aegis rework numbers (shaping).
	var crimson = load("res://data/relics/crimson_aegis.tres")
	check("crimson base shield trimmed",
		float(crimson.effects.get("shield", 0.0)) == 8.0,
		crimson.effects)
	check("crimson base hp trimmed",
		float(crimson.effects.get("max_health", 0.0)) == 5.0,
		crimson.effects)
	check("crimson animal kill pays nothing",
		float(Procs.kill_plan(["crimson_aegis"])["shield"]) == 0.0)
	var procs_dyn: Variant = load(
		"res://addons/rival_relic_procs/rival_relic_procs.gd")
	check("crimson person kill pays 3",
		float(procs_dyn.call("kill_plan", ["crimson_aegis"],
			true)["shield"]) == 3.0)
	check("player crimson rival kill only wired",
		main_src.find("_on_relic_kill(true)") >= 0
		and main_src.find("_on_relic_kill(false)") >= 0)
	# Decaying bubble: granted shield melts on its own,
	# regen ceiling untouched, cap still half max.
	var h = Health.new()
	h.max_health = 100.0
	h.health = 100.0
	root.add_child(h)
	if h.has_method("grant_decaying_bubble"):
		h.call("grant_decaying_bubble", 3.0)
		check("decaying bubble granted", h.shield == 3.0, h.shield)
		for i in 120: await physics_frame
		check("decaying bubble melts", h.shield < 3.0, h.shield)
		check("decaying bubble no regen ceiling",
			h.shield_max == 0.0, h.shield_max)
	else:
		check("decaying bubble granted", false, "missing")
		check("decaying bubble melts", false, "missing")
		check("decaying bubble no regen ceiling", false, "missing")
	print("round39: %d FAIL" % failures)
	quit(1 if failures > 0 else 0)
