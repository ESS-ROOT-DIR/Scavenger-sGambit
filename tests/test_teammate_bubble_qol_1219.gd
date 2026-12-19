extends SceneTree
## Teammate tag-team: Atlas friend bubble must fire for the
## real saved disposition vocabulary ("friendly"), not the
## dead "friend" string no state ever writes.
const RivalState := preload("res://game/rival_state.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var state := RivalState.build(424242, {})
	var friendly := ""
	var enemy := ""
	for name in state:
		if str(state[name].disposition) == RivalState.FRIENDLY:
			friendly = name
		if str(state[name].disposition) == RivalState.NEVER and enemy == "":
			enemy = name
	check(friendly != "" and enemy != "", "week has friend and enemy")
	var probe = TeamSynergy.new()
	check(probe.has_method("atlas_friend_bubble_cap"),
		"bubble cap policy exists")
	if probe.has_method("atlas_friend_bubble_cap"):
		check(float(probe.call("atlas_friend_bubble_cap",
			str(state[friendly].disposition))) == 20.0,
			"friendly rival gets atlas bubble cap 20")
		check(float(probe.call("atlas_friend_bubble_cap",
			str(state[enemy].disposition))) == 0.0,
			"enemy rival gets no atlas bubble")
		check(float(probe.call("atlas_friend_bubble_cap",
			"neutral")) == 0.0,
			"neutral rival gets no atlas bubble")
		check(float(probe.call("atlas_friend_bubble_cap",
			"nemesis")) == 0.0,
			"nemesis gets no atlas bubble")
	check(TeamSynergy.ally_side("shield",
		str(state[friendly].disposition)) == "player",
		"friendly atlas ally side is player")
	check(TeamSynergy.ally_side("shield",
		str(state[enemy].disposition)) == "rivals",
		"enemy atlas ally side is rivals")
	print("failures: ", failures)
	quit(1 if failures else 0)
