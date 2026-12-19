extends SceneTree
## Weekly friend/neutral stability: dispositions are weekly
## state, not a per-load seed reroll. Match seed changes and
## reloads must never shuffle who is friendly/neutral; only
## the weekly reset (empty saved state) rerolls the split.
const RivalState := preload("res://game/rival_state.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _counts(state: Dictionary) -> Dictionary:
	var out := {}
	for name in state:
		var d := str(state[name].get("disposition", ""))
		out[d] = int(out.get(d, 0)) + 1
	return out
func _init() -> void:
	var week := RivalState.build(424242, {})
	var counts := _counts(week)
	check(int(counts.get("friendly", 0)) == 1
		and int(counts.get("neutral", 0)) == 2
		and int(counts.get("enemy", 0)) == 6
		and int(counts.get("nemesis", 0)) == 1,
		"fresh week split 1/2/6/1")
	# Earn friendship: enemy crosses neutral threshold.
	var enemy := ""
	var friendly := ""
	for name in week:
		if str(week[name].disposition) == "enemy" and enemy == "":
			enemy = name
		if str(week[name].disposition) == "friendly":
			friendly = name
	RivalState.add_friendship(week[enemy], 100)
	check(str(week[enemy].disposition) == "neutral",
		"enemy at 1 heart becomes neutral")
	# Reload under a DIFFERENT seed (match seed overwrote
	# world_seed): nobody shuffles, earned neutral stands.
	var reloaded := RivalState.build(987654, week)
	check(str(reloaded[enemy].disposition) == "neutral",
		"earned neutral survives reload new seed")
	check(str(reloaded[friendly].disposition) == "friendly",
		"weekly friend survives reload new seed")
	var same := true
	for name in week:
		if str(reloaded[name].disposition) != str(week[name].disposition):
			same = false
	check(same, "no disposition shuffles on reload")
	check(int(reloaded[enemy].friendship) == 100,
		"friendship points survive reload")
	# Betrayal drop also stands across reload.
	RivalState.betray(reloaded[friendly])
	var again := RivalState.build(111111, reloaded)
	check(str(again[friendly].disposition) == "neutral",
		"betrayal drop survives reload")
	# Positive control: weekly reset passes empty saved
	# state and rerolls a fresh exact split.
	var next_week := RivalState.build(987654, {})
	var nc := _counts(next_week)
	check(int(nc.get("friendly", 0)) == 1
		and int(nc.get("neutral", 0)) == 2
		and int(nc.get("nemesis", 0)) == 1,
		"weekly reset rerolls exact split")
	# Tampered disposition falls back to the seeded roll,
	# never invents a kind.
	var tampered := week.duplicate(true)
	tampered[friendly]["disposition"] = "bestie"
	var cleaned := RivalState.build(424242, tampered)
	check(str(cleaned[friendly].disposition) in RivalState.KINDS,
		"tampered disposition cleaned to real kind")
	print("failures: ", failures)
	quit(1 if failures else 0)
