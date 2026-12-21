extends SceneTree
## Prestige Friday gate pins, standalone.
## Run: godot --headless -s tests/test_prestige_gate.gd

const Gate := preload("res://game/prestige_gate.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0
const WEEK := SeasonClock.WEEK_SEC
const DAY := 86400
# A Wednesday: anchor Monday + 2 days, 15:00 UTC.
const WED := SeasonClock.ANCHOR + 2 * DAY + 15 * 3600
# Eligible = Nightmare Act Four win plus the
# Nightmare nemesis kill (round eighty-two law).
const ELIGIBLE := {"victories": 1,
	"victories_by_difficulty": [0, 0, 0, 1],
	"classes_won": ["shield"],
	"nightmare_nemesis_wins": 1}

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var s := Gate.new_state()
	check("climbing before eligibility",
		Gate.status(s, {"victories": 0}, WED)["phase"] == "climbing")
	check("eligible first prestige holds indefinitely",
		Gate.status(s, ELIGIBLE, WED + 52 * WEEK)["phase"] == "holding"
		and not Gate.status(s, ELIGIBLE, WED + 52 * WEEK)["auto_due"])
	check("auto cannot fire before first prestige",
		not Gate.perform(s, ELIGIBLE, 777, WED, false)["applied"]
		and s["prestige_count"] == 0)
	check("manual first prestige refused when ineligible",
		not Gate.perform(s, {"victories": 0}, 777, WED, true)["applied"])
	var out := Gate.perform(s, ELIGIBLE, 777, WED, true)
	check("manual first prestige applies",
		out["applied"] and s["prestige_count"] == 1
		and s["first_prestige_at"] == WED, out)
	# Next auto: Friday same week, same time of day 15:00.
	var friday := SeasonClock.ANCHOR + 4 * DAY + 15 * 3600
	check("next auto is Friday same time",
		Gate.next_auto_at(s) == friday, Gate.next_auto_at(s))
	check("not due Thursday, due Friday",
		not Gate.status(s, ELIGIBLE, friday - DAY)["auto_due"]
		and Gate.status(s, ELIGIBLE, friday)["auto_due"])
	out = Gate.perform(s, ELIGIBLE, 777, friday, false)
	check("Friday auto-prestige applies without asking",
		out["applied"] and s["prestige_count"] == 2, out)
	check("following auto is next Friday same time",
		Gate.next_auto_at(s) == friday + WEEK)
	# First prestige ON a Friday: next is a week later, not same day.
	var sf := Gate.new_state()
	Gate.perform(sf, ELIGIBLE, 777, friday, true)
	check("Friday first prestige waits a full week",
		Gate.next_auto_at(sf) == friday + WEEK)
	# Missed weeks collapse, seed advances past every Friday.
	var sm := Gate.new_state()
	Gate.perform(sm, ELIGIBLE, 777, WED, true)
	var back := friday + 3 * WEEK + DAY
	check("missed cycles counted",
		Gate.cycles_missed(sm, back) == 4,
		Gate.cycles_missed(sm, back))
	out = Gate.perform(sm, ELIGIBLE, 777, back, false)
	check("missed weeks collapse to one prestige, cycle jumps",
		out["applied"] and sm["prestige_count"] == 2
		and out["cycles_advanced"] == 4 and sm["cycle"] == 5, out)
	# Seed switches dispositions: deterministic per cycle, and
	# actually changes across cycles (positive control).
	var w1 := Gate.cycle_world(777, 1, WED)
	check("cycle world deterministic",
		w1["dispositions"] == Gate.cycle_world(777, 1, WED)["dispositions"]
		and w1["seed"] != Gate.cycle_world(777, 2, WED)["seed"])
	var changed := 0
	for c in range(1, 21):
		if Gate.cycle_world(777, c, WED)["dispositions"] \
				!= Gate.cycle_world(777, c + 1, WED)["dispositions"]:
			changed += 1
	check("seed switches friend/enemy/nemesis across cycles",
		changed >= 15, changed)
	var kinds := {}
	for name in w1["dispositions"]:
		kinds[w1["dispositions"][name]] = true
	check("dispositions cover friend and nemesis kinds",
		kinds.has("friendly") and kinds.has("nemesis"), kinds)
	# Season acts reflect time of year.
	var winter_t := SeasonClock.ANCHOR + 3 * WEEK
	var ww := Gate.cycle_world(777, 1, winter_t)
	check("winter cycle is winter scene, act 4 featured",
		ww["season"] == "winter" and ww["featured_act"] == 4
		and ww["scene"]["biome"] == "snow", ww)
	var spring := Gate.cycle_world(777, 1, SeasonClock.ANCHOR)
	check("spring cycle is spring scene, act 1 featured",
		spring["season"] == "spring" and spring["featured_act"] == 1
		and spring["scene"]["biome"] == "meadow")
	# Serialize / clean.
	var parsed: Variant = JSON.parse_string(
		JSON.stringify(Gate.serialize(s)))
	check("state survives JSON round trip",
		Gate.clean(parsed)["prestige_count"] == 2
		and Gate.clean(parsed)["first_prestige_at"] == WED)
	check("clean zeroes gate times when never prestiged",
		Gate.clean({"prestige_count": 0,
			"first_prestige_at": 999})["first_prestige_at"] == 0)
	check("reset plan rides the outcome",
		"heirlooms" in out["reset_plan"]["keep"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
