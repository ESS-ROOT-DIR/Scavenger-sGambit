extends SceneTree
## Round seventy-two (Micheal 2026-12-21 10:31 EST):
## "Vulcan firecracker 5 sec CD between swings and
## bomb attack 3 seconds". Swing cooldowns on the
## weapon resources: firecracker 5.0, Iron Bomb and
## Mithril Rocket 3.0. Rival cadence x1.25 rides on
## top (existing law), Auto-Cracker L10 3s passive
## is separate and untouched.
const Attacker := preload(
	"res://addons/combat/attacker.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var atk: Node3D = Attacker.new()
	root.add_child(atk)
	var cracker: Resource = load(
		"res://data/weapons/firecracker.tres")
	var bomb: Resource = load(
		"res://data/weapons/bomb.tres")
	var rocket: Resource = load(
		"res://data/weapons/cluster_bomb.tres")
	var sword: Resource = load(
		"res://data/weapons/sword.tres")
	check("firecracker swing cd 5s",
		is_equal_approx(
			atk.effective_cooldown(cracker), 5.0),
		atk.effective_cooldown(cracker))
	check("iron bomb attack cd 3s",
		is_equal_approx(
			atk.effective_cooldown(bomb), 3.0),
		atk.effective_cooldown(bomb))
	check("mithril rocket attack cd 3s",
		is_equal_approx(
			atk.effective_cooldown(rocket), 3.0),
		atk.effective_cooldown(rocket))
	# Rival cadence law: base attack speed -20%, so a
	# rival Vulcan swings at 6.25 / 3.75.
	atk.base_cooldown_mult = 1.25
	check("rival firecracker cd 6.25s",
		is_equal_approx(
			atk.effective_cooldown(cracker), 6.25),
		atk.effective_cooldown(cracker))
	check("rival bomb cd 3.75s",
		is_equal_approx(
			atk.effective_cooldown(bomb), 3.75),
		atk.effective_cooldown(bomb))
	# Positive control: other weapons untouched.
	atk.base_cooldown_mult = 1.0
	check("sword cd unchanged 0.4s",
		is_equal_approx(
			atk.effective_cooldown(sword), 0.4),
		atk.effective_cooldown(sword))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
