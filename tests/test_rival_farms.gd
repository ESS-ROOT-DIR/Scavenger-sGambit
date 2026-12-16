extends SceneTree
## Standalone pins: game/rival_farms.gd
## Run: godot --headless -s tests/test_rival_farms.gd
const RivalFarms := preload("res://game/rival_farms.gd")
const RivalState := preload("res://game/rival_state.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Positive control: counts hold across many seeds.
	var counts_ok := true
	var nemeses := {}
	var friendlies := {}
	for s in 200:
		var c := RivalFarms.counts(1000 + s)
		if int(c.friendly) != 1 or int(c.neutral) != 1 \
				or int(c.enemy) != 4 or int(c.nemesis) != 1:
			counts_ok = false
		nemeses[RivalFarms.rival_with(1000 + s, "nemesis")] = true
		friendlies[RivalFarms.rival_with(1000 + s, "friendly")] = true
	check("rival farms 1/1/4/1 across 200 seeds", counts_ok)
	check("rival farms roles actually rotate by seed",
		nemeses.size() >= 4 and friendlies.size() >= 4,
		[nemeses.keys(), friendlies.keys()])
	# Names/dispositions pinned against rival_state.
	check("rival farms names match rival_state",
		RivalFarms.dispositions(4242).size() == RivalState.NAMES.size())
	check("rival farms split matches rival_state",
		RivalFarms.counts(4242) == {"friendly": RivalState.SPLIT.friendly,
			"neutral": RivalState.SPLIT.neutral, "enemy": RivalState.SPLIT.enemy,
			"nemesis": RivalState.SPLIT.nemesis})
	# Prestige: tier 0 is the locked seed, reroll changes assignment,
	# nemesis does not carry over (differs on at least some seeds).
	check("rival farms prestige 0 is locked seed",
		RivalFarms.effective_seed(4242, 0) == 4242
		and RivalFarms.dispositions(4242, 0) == RivalState.assign(4242))
	var changed := 0
	var nemesis_changed := 0
	for s in 100:
		if RivalFarms.dispositions(2000 + s, 1) != RivalFarms.dispositions(2000 + s, 0):
			changed += 1
		if RivalFarms.rival_with(2000 + s, "nemesis", 1) \
				!= RivalFarms.rival_with(2000 + s, "nemesis", 0):
			nemesis_changed += 1
	check("rival farms prestige reroll actually changes", changed > 80, changed)
	check("rival farms nemesis no carryover", nemesis_changed > 50, nemesis_changed)
	# Clean: tampered disposition overwritten by locked seed,
	# earned numbers survive clamped.
	var state := RivalFarms.fresh(4242)
	var friend := RivalFarms.rival_with(4242, "friendly")
	state[friend].friendship = 500
	var tampered := RivalFarms.serialize(state)
	var nem := RivalFarms.rival_with(4242, "nemesis")
	tampered[nem].disposition = "friendly"
	tampered[nem].friendship = 9999
	var cleaned := RivalFarms.clean(tampered, 4242)
	check("rival farms clean restores locked disposition",
		str(cleaned[nem].disposition) == "nemesis"
		and int(cleaned[friend].friendship) == 500)
	check("rival farms serialize round trip",
		RivalFarms.clean(RivalFarms.serialize(cleaned), 4242) == cleaned)
	# Daily events deterministic; ally state yields visit+mail+gift
	# on some seeded day (positive control).
	var ally := RivalFarms.fresh(4242)
	ally[friend].friendship = 900
	var saw_gift := false
	var deterministic := true
	for d in 60:
		var ev := RivalFarms.events_for_day(ally, 4242, 32000 + d, "day", "clear")
		if ev != RivalFarms.events_for_day(ally, 4242, 32000 + d, "day", "clear"):
			deterministic = false
		for g in ev.gifts:
			if str(g.rival) == friend:
				saw_gift = true
	check("rival farms daily events deterministic", deterministic)
	check("rival farms ally gift event fires", saw_gift)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
