extends SceneTree
## Standalone pins: game/rival_visit_plan.gd
## Run: godot --headless -s tests/test_rival_visit_plan.gd
const Plan := preload("res://game/rival_visit_plan.gd")
const RivalState := preload("res://game/rival_state.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _ally_state() -> Dictionary:
	var state := RivalFarms.fresh(4242)
	var friend := RivalFarms.rival_with(4242, "friendly")
	var neutral := RivalFarms.rival_with(4242, "neutral")
	state[friend].friendship = 900
	state[neutral].friendship = 600
	return state

func _init() -> void:
	var state := _ally_state()
	var friend := RivalFarms.rival_with(4242, "friendly")
	var nem := RivalFarms.rival_with(4242, "nemesis")
	# Positive controls over a long window: friend brings gift-kind,
	# nemesis brings challenge/hate-mail, never a body.
	var saw_gift := false
	var saw_nemesis := false
	var nemesis_body := false
	var kinds_ok := true
	var ids_ok := true
	for start in range(33000, 33000 + 28 * 7, 7):
		for row in Plan.rows(state, 4242, start, 7):
			if str(row.kind) not in Plan.KINDS:
				kinds_ok = false
			if str(row.rival) not in RivalState.NAMES:
				ids_ok = false
			if str(row.disposition) != str(state[row.rival].disposition):
				ids_ok = false
			if str(row.rival) == friend and str(row.kind) == "gift":
				saw_gift = true
			if str(row.rival) == nem:
				if str(row.kind) in ["challenge", "hate_mail"]:
					saw_nemesis = true
				if bool(row.body):
					nemesis_body = true
	check("visit plan friend brings gift kind", saw_gift)
	check("visit plan nemesis challenge or hate mail", saw_nemesis)
	check("visit plan nemesis never body", not nemesis_body)
	check("visit plan kinds and ids single-sourced", kinds_ok and ids_ok)
	# Storm postponement actually happens somewhere seeded, and the
	# moved row lands on a non-storm day after its storm day.
	var postponed: Dictionary = {}
	for seed_value in range(1, 60):
		var st := RivalFarms.fresh(seed_value)
		var f := RivalFarms.rival_with(seed_value, "friendly")
		st[f].friendship = 900
		for start in range(34000, 34000 + 28 * 7, 7):
			for row in Plan.rows(st, seed_value, start, 7):
				if int(row.postponed_from) >= 0:
					postponed = row
					break
			if not postponed.is_empty():
				break
		if not postponed.is_empty():
			break
	check("visit plan storm postpones visit", not postponed.is_empty()
		and str(postponed.weather) != "storm"
		and int(postponed.day) > int(postponed.postponed_from), postponed)
	# No body row sits on a storm day, ever.
	var storm_body := false
	for start in range(33000, 33000 + 28 * 7, 7):
		for row in Plan.rows(state, 4242, start, 7):
			if bool(row.body) and FarmWeather.weather_for(4242, int(row.day)) == "storm":
				storm_body = true
	check("visit plan no body on storm day", not storm_body)
	# Mailbox lines present where mail_kind set; deterministic.
	var mail_ok := true
	for row in Plan.rows(state, 4242, 33000, 28):
		if str(row.mail_kind) != "" and str(row.mailbox_line) == "":
			mail_ok = false
	check("visit plan mailbox lines filled", mail_ok)
	check("visit plan same seed identical",
		Plan.rows(state, 4242, 33000, 7) == Plan.rows(state, 4242, 33000, 7))
	check("visit plan fresh seed rows valid",
		Plan.rows_for_seed(99, 33000).all(func(r): return str(r.kind) in Plan.KINDS))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
