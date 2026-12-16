extends RefCounted
## Rival visit plan: next-7-days display rows over rival_state /
## rival_farms / farm_weather, executing farm_visits gating.
## Kinds in player words: gift (friendly truce+), pass_by (neutral
## gate note / tint sighting), challenge (nemesis trap/sabotage),
## hate_mail (nemesis theft/hate mail). Storm postpones body visits
## to the next non-storm day in the window instead of deleting the
## drama; nemesis evidence is never postponed, storm is cover.
## Seeded deterministic, no state to save. Caller applies/displays.
## Call sites: Claude's farm.gd (spawn body on today's row, credit
## gift), hub/mailbox panel (show week rows, enqueue mailbox_line).

const RivalState := preload("res://game/rival_state.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const FarmVisits := preload("res://game/farm_visits.gd")
const Mailbox := preload("res://game/mailbox.gd")

const KINDS := ["gift", "pass_by", "challenge", "hate_mail"]

static func _display_kind(plan: Dictionary) -> String:
	match str(plan.kind):
		"walk_in", "mailbox_gift":
			return "gift"
		"gate_note", "sighting":
			return "pass_by"
		"night_evidence":
			return "challenge" if str(plan.evidence) in ["trap", "sabotage"] else "hate_mail"
	return ""

static func _row(state: Dictionary, plan: Dictionary, day: int,
		from_day: int, weather: String, postponed_from: int) -> Dictionary:
	var entry: Dictionary = state[plan.rival]
	var line := ""
	if str(plan.get("mail_kind", "")) != "":
		line = Mailbox.body_for(str(plan.rival), entry, int(plan.day))
		if str(plan.kind) == "night_evidence":
			line = "Evidence by the gate: %s. %s" % [str(plan.evidence), line]
	return {
		"rival": str(plan.rival),
		"disposition": str(entry.get("disposition", "enemy")),
		"day": day,
		"offset": day - from_day,
		"kind": _display_kind(plan),
		"visit_kind": str(plan.kind),
		"body": bool(plan.body),
		"weather": weather,
		"postponed_from": postponed_from,
		"gift": str(plan.get("gift", "")),
		"evidence": str(plan.get("evidence", "")),
		"mailbox_line": line,
		"mail_kind": str(plan.get("mail_kind", "")),
	}

## Rows for the window, sorted by day then rival name order.
## A body visit the storm cancels reappears on the next non-storm
## day unless that rival already has a row that day or the window
## ends; postponed_from names the storm day it fled.
static func rows(state: Dictionary, world_seed: int, from_day: int,
		days: int = 7, phase: String = "day") -> Array:
	var out: Array = []
	var pending: Array = [] # {plan, from}
	for i in maxi(0, days):
		var day := from_day + i
		var weather := FarmWeather.weather_for(world_seed, day)
		var todays: Array = []
		# Postponed visits land first on a clear-enough day.
		if weather != "storm":
			for item in pending:
				todays.append(_row(state, item.plan, day, from_day, weather, int(item.from)))
			pending.clear()
		var plans := FarmVisits.plans_for_day(state, world_seed, day, phase, weather)
		# Nemesis works nights regardless of the display phase.
		for plan in FarmVisits.plans_for_day(state, world_seed, day, "night", weather):
			if str(plan.kind) == "night_evidence":
				plans.append(plan)
		var planned := {}
		for plan in plans:
			planned[plan.rival] = true
			var row := _row(state, plan, day, from_day, weather, -1)
			if not todays.any(func(r): return str(r.rival) == str(row.rival)):
				todays.append(row)
		if weather == "storm":
			# What would have visited in clear weather postpones.
			for plan in FarmVisits.plans_for_day(state, world_seed, day, phase, "clear"):
				if bool(plan.body) and not planned.has(plan.rival):
					pending.append({"plan": plan, "from": day})
		out.append_array(todays)
	out.sort_custom(func(a, b):
		if int(a.day) != int(b.day):
			return int(a.day) < int(b.day)
		return RivalState.NAMES.find(str(a.rival)) < RivalState.NAMES.find(str(b.rival)))
	return out

static func rows_for_seed(world_seed: int, from_day: int, prestige: int = 0,
		days: int = 7, phase: String = "day") -> Array:
	return rows(RivalFarms.fresh(world_seed, prestige), world_seed, from_day, days, phase)
