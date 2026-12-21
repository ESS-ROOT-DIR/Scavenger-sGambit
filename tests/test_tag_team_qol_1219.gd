extends SceneTree
## Tag-team: friendly rival is on the player's team and
## fights enemy/nemesis rivals; neutrals are not friendly
## targets, enemies can fight the teammate back.
const TeamSynergy := preload("res://game/team_synergy.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var probe = TeamSynergy.new()
	check(probe.has_method("rival_team"), "rival team policy exists")
	check(probe.has_method("rival_foe"), "rival foe policy exists")
	if probe.has_method("rival_team"):
		check(str(probe.call("rival_team", "friendly")) == "player",
			"friendly rival joins player team")
		check(str(probe.call("rival_team", "enemy", "Vex")) == "rival:Vex",
			"enemy rival own team")
		check(str(probe.call("rival_team", "neutral", "Iris")) == "rival:Iris",
			"neutral rival own team")
		check(str(probe.call("rival_team", "nemesis", "Orin")) == "rival:Orin",
			"nemesis own team")
	if probe.has_method("rival_foe"):
		check(bool(probe.call("rival_foe", "friendly", "enemy")),
			"friendly fights enemy")
		check(bool(probe.call("rival_foe", "friendly", "nemesis")),
			"friendly fights nemesis")
		check(not bool(probe.call("rival_foe", "friendly", "neutral")),
			"friendly spares neutral")
		check(not bool(probe.call("rival_foe", "friendly", "friendly")),
			"friendly spares friendly")
		check(bool(probe.call("rival_foe", "enemy", "friendly")),
			"enemy fights teammate back")
		check(not bool(probe.call("rival_foe", "neutral", "friendly")),
			"neutral spares teammate unprovoked")
		check(bool(probe.call("rival_foe", "enemy", "enemy")),
			"rival ecosystem enemy fights enemy")
	print("failures: ", failures)
	quit(1 if failures else 0)
