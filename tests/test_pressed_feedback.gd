extends SceneTree
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var PF = load("res://game/pressed_feedback.gd")
	var idle_lit: Color = PF.icon_color(false, true)
	var pressed_lit: Color = PF.icon_color(true, true)
	var idle_cd: Color = PF.icon_color(false, false)
	var pressed_cd: Color = PF.icon_color(true, false)
	check(pressed_lit != idle_lit, "pressed distinct from idle ready")
	check(pressed_cd != idle_cd, "pressed distinct from idle cooldown")
	check(pressed_lit != idle_cd and pressed_cd != idle_lit,
		"pressed distinct from cooldown color")
	check(pressed_lit.a < idle_lit.a, "pressed alpha dips")
	# Positive control: identical idle-vs-pressed fails distinctness.
	var fake := idle_lit
	check(not (fake != idle_lit),
		"positive control identical colors fail distinct check")
	# Current live colors preserved for idle states.
	check(idle_lit == Color(1.25, 1.25, 1.0, 1.0),
		"idle ready color unchanged")
	check(idle_cd == Color(0.55, 0.55, 0.6, 0.85),
		"idle cooldown color unchanged")
	print("failures: ", failures)
	quit(1 if failures else 0)
