extends SceneTree
## Artemis bow tiers exact (Micheal 2026-12-19): Hunting
## damage 9 reach 16 pen 1, Ironwood 22.5 reach 18 pen 2,
## Repeater
## reach 12 damage 12 pen 3. Pen is flat armor ignored,
## carried through the projectile hit into Health.
const Projectile := preload("res://addons/combat/projectile.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

## Fire one real projectile hit into an armored body and
## return HP lost. Variance zeroed on a duplicate so the
## pen arithmetic is exact, never a roll.
func hp_lost(weapon: Resource, pen: float, armor: float) -> float:
	var w: Resource = weapon.duplicate()
	w.damage_variance = 0.0
	var shooter := Node3D.new()
	root.add_child(shooter)
	var body := Node3D.new()
	root.add_child(body)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.max_health = 100.0
	health.health = 100.0
	health.armor = armor
	health.team = "rival"
	body.add_child(health)
	var shot: Node3D = Projectile.new()
	root.add_child(shot)
	shot.setup(w, Vector3.FORWARD, shooter, "player", 1.0, pen)
	shot._damage_body(body, Vector3.ZERO)
	var lost := 100.0 - float(health.health)
	shot.free()
	body.free()
	shooter.free()
	return lost

func _init() -> void:
	await process_frame
	var bow: Resource = load("res://data/weapons/bow.tres")
	var ironwood: Resource = load(
		"res://data/weapons/ironwood_bow.tres")
	var repeater: Resource = load(
		"res://data/weapons/repeater_crossbow.tres")
	check("hunting damage9 pen1 reach16", bow.damage == 9.0
		and float(bow.armor_pen) == 1.0 and bow.reach == 16.0,
		[bow.damage, bow.armor_pen, bow.reach])
	check("ironwood 22.5 pen2 reach18", ironwood.damage == 22.5
		and float(ironwood.armor_pen) == 2.0
		and ironwood.reach == 18.0,
		[ironwood.damage, ironwood.armor_pen, ironwood.reach])
	check("repeater 12 pen3 reach12", repeater.damage == 12.0
		and float(repeater.armor_pen) == 3.0
		and repeater.reach == 12.0,
		[repeater.damage, repeater.armor_pen, repeater.reach])
	check("back shot 36 x4",
		bow.damage * bow.back_attack_mult == 36.0)
	# Behavior: pen reaches Health through the projectile.
	# Mithril-flat 8 armor: repeater 12 - (8 - 3) = 7.
	check("repeater pen3 bites mithril armor",
		hp_lost(repeater, float(repeater.armor_pen), 8.0) == 7.0)
	# Positive control: same shot pen 0 loses only 12 - 8.
	check("pen0 control full armor applies",
		hp_lost(repeater, 0.0, 8.0) == 4.0)
	# Hunting 9 - (8 - 1) = 2 through mithril-flat armor.
	check("hunting pen1 bites mithril armor",
		hp_lost(bow, float(bow.armor_pen), 8.0) == 2.0)
	var sword: Resource = load("res://data/weapons/greatsword.tres")
	check("non-bow unchanged", sword.damage == 26.0
		and float(sword.armor_pen) == 0.0)
	print("failures: ", failures)
	quit(1 if failures else 0)
