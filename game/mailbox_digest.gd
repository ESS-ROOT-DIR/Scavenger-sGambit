extends RefCounted
## Mailbox daily digest: pure composition of farm_forecast,
## rival_visit_plan, and season_clock. Display/mail data only;
## caller enqueues through mailbox rules (caps apply there).
## No state: seeded inputs re-derive the identical digest.
## Call sites: Claude's farm.gd on farm entry (enqueue mail),
## hub/mailbox panel (render lines). Mail kinds are deduped:
## one digest entry plus at most one entry per visit mail kind.

const Forecast := preload("res://game/farm_forecast.gd")
const VisitPlan := preload("res://game/rival_visit_plan.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

static func digest(state: Dictionary, world_seed: int, day: int) -> Dictionary:
	var fc := Forecast.rows(world_seed, day, 2)
	var today: Dictionary = fc[0]
	var tomorrow: Dictionary = fc[1]
	# Day is a game day: featured act and challenge follow the
	# 84-game-day season, not the real-time clock fed a game day.
	var featured_act := FarmWeather.season_index_of_day(day) + 1
	var challenge: Dictionary = SeasonClock.CHALLENGES[str(today.season)]
	var visits: Array = []
	for row in VisitPlan.rows(state, world_seed, day, 1):
		if int(row.day) == day:
			visits.append(row)
	var storm := str(today.weather) == "storm"
	var lines: Array = []
	lines.append("%s, %s. %s" % [str(today.season).capitalize(),
		str(today.month_name), str(today.hint)])
	if storm:
		lines.append("Storm day. Body visits postponed, nemesis unbothered.")
	lines.append("Featured Act %d this week. Challenge: %s." % [
		featured_act, str(challenge.title)])
	for row in visits:
		lines.append("%s: %s%s." % [str(row.rival), str(row.kind).replace("_", " "),
			" (postponed from storm)" if int(row.postponed_from) >= 0 else ""])
	lines.append("Tomorrow: %s. %s" % [str(tomorrow.weather), str(tomorrow.hint)])
	var mail: Array = [{"sender": "Farm", "kind": "digest", "day": day,
		"body": "\n".join(lines)}]
	var seen := {"digest": true}
	for row in visits:
		var kind := str(row.mail_kind)
		if kind != "" and not seen.has(kind):
			seen[kind] = true
			mail.append({"sender": str(row.rival), "kind": kind, "day": day,
				"body": str(row.mailbox_line)})
	return {
		"day": day,
		"season": str(today.season),
		"month_name": str(today.month_name),
		"featured_act": featured_act,
		"challenge_id": str(challenge.id),
		"weather": str(today.weather),
		"hint": str(today.hint),
		"storm": storm,
		"growth_mult": float(today.growth_mult),
		"pest_risk": float(today.pest_risk),
		"tomorrow_weather": str(tomorrow.weather),
		"tomorrow_hint": str(tomorrow.hint),
		"visits": visits,
		"lines": lines,
		"mail": mail,
	}
