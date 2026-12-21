extends SceneTree
## Prestige QoL: start grant cannot be farmed by
## start-quit-reenter, Endless gate reads prestige tier
## (one truth), disposition vocabulary matches rival_state.
const Meta := preload("res://game/meta.gd")
const Prestige := preload("res://game/prestige.gd")
const RivalState := preload("res://game/rival_state.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _tier1_meta() -> Variant:
	var meta = Meta.new()
	meta.victories = 1
	meta.victories_by_difficulty = {"3": 1}
	meta.classes_won = ["shield"]
	meta.nightmare_nemesis_wins = 1
	return meta
func _init() -> void:
	var meta = _tier1_meta()
	check(meta.prestige_tier() == 1, "nightmare nemesis is prestige tier 1")
	check(meta.endless_unlocked(), "tier 1 unlocks endless")
	var first: Dictionary = meta.apply_prestige_start()
	check(int(first.get("bait", 0)) > 0, "first start grants bait")
	var bait_after_first := int(meta.bait_stock.get("worm", 0))
	var second: Dictionary = meta.apply_prestige_start()
	check(int(second.get("bait", 0)) == 0
		and int(meta.bait_stock.get("worm", 0)) == bait_after_first,
		"re-enter without run end grants nothing")
	check(meta.has_method("mark_run_ended"), "run end re-arms grant")
	if meta.has_method("mark_run_ended"):
		meta.call("mark_run_ended")
		var third: Dictionary = meta.apply_prestige_start()
		check(int(third.get("bait", 0)) > 0,
			"grant returns after a run ends")
	# Inconsistent record: nightmare win counted but no
	# victories/classes. Tier 0 and Endless closed agree.
	var broken = Meta.new()
	broken.victories = 0
	broken.victories_by_difficulty = {"3": 1}
	broken.classes_won = []
	check(broken.prestige_tier() == 0, "inconsistent record tier zero")
	check(not broken.endless_unlocked(),
		"inconsistent record endless closed")
	# Bundle bypass stays, lock text names the bundle.
	var bundled = Meta.new()
	bundled.bundle_owned = true
	check(bundled.endless_unlocked(), "bundle unlocks endless")
	check("bundle" in bundled.endless_lock_text().to_lower(),
		"bundle lock text names bundle")
	# Disposition vocabulary: friendly/enemy, never the
	# dead friend/aggressive strings.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var disp := Prestige.dispositions(
		["Iris", "Mara", "Vex", "Bram", "Koda"], "Iris", rng)
	var vocab_ok := true
	for name in disp:
		if str(disp[name]) not in RivalState.KINDS:
			vocab_ok = false
	check(vocab_ok and str(disp["Iris"]) == RivalState.FRIENDLY,
		"prestige dispositions use rival_state vocabulary")
	print("failures: ", failures)
	quit(1 if failures else 0)
