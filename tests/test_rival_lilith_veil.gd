extends SceneTree
## Invisible enemy Lilith root hunt: rival Phantom veil had
## no duration, broke only on landed damage, re-stealthed
## every 30 s, so she hunted invisible forever. Now timed
## 8 s, enemy-only, respawn clears.
## Run: godot --headless --fixed-fps 60 -s tests/test_rival_lilith_veil.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var lilith: Node3D = null
	for i in main._rivals.size():
		if main._rival_archetype(i) == "phantom":
			lilith = main._rivals[i]
	check("hell roster has phantom rival", lilith != null,
		main._rivals.size())
	if lilith == null:
		print("failures: ", failures)
		quit(1)
		return
	# Manual veil does not set kit cooldown; without this
	# the expiry tick can immediately re-veil her and the
	# expiry law reads as never expiring.
	lilith.set_meta("kit_cd", 999.0)
	main._set_rival_stealth(lilith, true)
	check("veil hides body timed",
		not lilith.visible
		and float(lilith.get_meta("stealth_left")) == main.RIVAL_STEALTH_SECONDS)
	main._tick_rivals(4.0)
	check("veil holds inside duration", not lilith.visible)
	main._tick_rivals(4.1)
	check("veil expires visible again", lilith.visible
		and not bool(lilith.get_meta("stealthed", false)))
	# Damage dealt breaks early.
	main._set_rival_stealth(lilith, true)
	main._break_rival_stealth(lilith)
	check("damage break visible", lilith.visible)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
