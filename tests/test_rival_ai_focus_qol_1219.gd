extends SceneTree
## Rival AI tag-team focus: a focus candidate (foe on the
## player, set by main for the friendly teammate) outranks
## a nearer non-focus foe; without focus, nearer wins.
const Brain := preload("res://addons/ai/brain.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _cand(node: Node3D, dist: float, focus: bool) -> Dictionary:
	return {"node": node, "dist": dist, "rel_hp": 1.0,
		"is_animal": false, "seen": true, "avoid": false,
		"focus": focus}
func _init() -> void:
	var brain = Brain.new()
	# Off-tree: _pick_candidate is pure scoring.
	var near := Node3D.new()
	var far := Node3D.new()
	root.add_child(near)
	root.add_child(far)
	var picked = brain.call("_pick_candidate",
		[_cand(near, 5.0, false), _cand(far, 14.0, true)])
	check(picked == far, "focus foe outranks nearer foe")
	var plain = brain.call("_pick_candidate",
		[_cand(near, 5.0, false), _cand(far, 14.0, false)])
	check(plain == near, "without focus nearer wins")
	var both = brain.call("_pick_candidate",
		[_cand(near, 5.0, true), _cand(far, 14.0, true)])
	check(both == near, "both focus nearer wins")
	print("failures: ", failures)
	quit(1 if failures else 0)
