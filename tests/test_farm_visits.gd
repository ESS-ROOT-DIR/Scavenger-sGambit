extends SceneTree
## Standalone pins for game/farm_visits.gd.
## Run: godot --headless -s tests/test_farm_visits.gd
const Visits := preload("res://game/farm_visits.gd")
const RivalState := preload("res://game/rival_state.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _entry(disp: String, pts: int) -> Dictionary:
	var e := RivalState.fresh(disp, 7)
	e.friendship = pts
	return e

## First day in range where the seeded roll lets this plan through.
func _day_that_fires(name: String, e: Dictionary, phase: String) -> int:
	for d in 60:
		if str(Visits.plan_for(name, e, 4242, d, phase, "clear").kind) != "none":
			return d
	return -1

func _init() -> void:
	# Below discovery: nothing, any disposition, any day.
	var quiet := true
	for d in 30:
		if str(Visits.plan_for("Mara", _entry("friendly", 199), 4242, d, "day", "clear").kind) != "none":
			quiet = false
	check("visits none below discovery", quiet)
	check("visits enemy never", _day_that_fires("Koda", _entry("enemy", 100), "day") == -1)
	# Positive controls: each kind actually fires on some seeded day.
	var sight_day := _day_that_fires("Mara", _entry("friendly", 200), "day")
	check("visits sighting at tint fires", sight_day >= 0
		and Visits.plan_for("Mara", _entry("friendly", 200), 4242, sight_day, "day", "clear").kind == "sighting")
	var note_day := _day_that_fires("Iris", _entry("neutral", 400), "day")
	var note: Dictionary = Visits.plan_for("Iris", _entry("neutral", 400), 4242, note_day, "day", "clear")
	check("visits neutral gate note", note_day >= 0 and note.kind == "gate_note"
		and bool(note.body) and not bool(note.trade_offer))
	var trade_day := _day_that_fires("Iris", _entry("neutral", 600), "day")
	check("visits neutral trade offer at 600", trade_day >= 0
		and bool(Visits.plan_for("Iris", _entry("neutral", 600), 4242, trade_day, "day", "clear").trade_offer))
	var gift_day := _day_that_fires("Mara", _entry("friendly", 400), "day")
	var gift: Dictionary = Visits.plan_for("Mara", _entry("friendly", 400), 4242, gift_day, "day", "clear")
	check("visits truce mailbox gift no body", gift_day >= 0 and gift.kind == "mailbox_gift"
		and not bool(gift.body) and str(gift.gift) != "")
	var walk_day := _day_that_fires("Mara", _entry("friendly", 800), "day")
	var walk: Dictionary = Visits.plan_for("Mara", _entry("friendly", 800), 4242, walk_day, "day", "clear")
	check("visits ally walks in with gift", walk_day >= 0 and walk.kind == "walk_in"
		and bool(walk.body) and walk.route == ["gate", "mailbox", "pond", "plots", "gate"])
	# Nemesis: evidence at night only, never a body, never by day.
	check("visits nemesis silent by day", _day_that_fires("Vex", _entry("nemesis", 0), "day") == -1)
	var nem_day := _day_that_fires("Vex", _entry("nemesis", 0), "night")
	var nem: Dictionary = Visits.plan_for("Vex", _entry("nemesis", 0), 4242, nem_day, "night", "clear")
	check("visits nemesis night evidence no body", nem_day >= 0
		and nem.kind == "night_evidence" and not bool(nem.body)
		and str(nem.evidence) in Visits.EVIDENCE)
	# Storm cancels bodies, not nemesis.
	check("visits storm cancels walk-in",
		str(Visits.plan_for("Mara", _entry("friendly", 800), 4242, walk_day, "day", "storm").kind) == "none")
	check("visits storm keeps evidence",
		str(Visits.plan_for("Vex", _entry("nemesis", 0), 4242, nem_day, "night", "storm").kind) == "night_evidence")
	# Deterministic + one per rival per day by construction.
	check("visits deterministic", Visits.plan_for("Mara", _entry("friendly", 800), 4242, walk_day, "day", "clear")
		== Visits.plan_for("Mara", _entry("friendly", 800), 4242, walk_day, "day", "clear"))
	# Mail application lands once, cap refuses the repeat.
	var mail: Array = []
	check("visits mail lands once", Visits.apply_mail(mail, walk, _entry("friendly", 800))
		and not Visits.apply_mail(mail, walk, _entry("friendly", 800)) and mail.size() == 1)
	# One body at a time across the roster.
	var crowd_ok := true
	for d in 60:
		var state := {"Mara": _entry("friendly", 900), "Iris": _entry("neutral", 600),
			"Vex": _entry("nemesis", 0), "Koda": _entry("enemy", 0)}
		var plans := Visits.plans_for_day(state, 4242, d, "day", "clear")
		var walk_ins := plans.filter(func(p): return str(p.kind) == "walk_in").size()
		if walk_ins > 1:
			crowd_ok = false
	check("visits max one walk-in", crowd_ok)
	# State machine walks the route and finishes.
	check("visits step route", Visits.step_state(walk, 0).at == "gate"
		and Visits.step_state(walk, 2).at == "pond"
		and Visits.step_state(walk, 99).state == "done")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
