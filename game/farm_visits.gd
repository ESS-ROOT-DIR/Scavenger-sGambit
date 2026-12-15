extends RefCounted
## Rival farm visits: pure plan/state rules over rival_state, farm
## weather phase, and mailbox. The farm scene executes a plan; this
## module decides who may show, in what form, and how often.
##
## Gating law:
## - Below discovery (friendship < 200, not discovered): nothing.
##   The friendship system stays an Easter egg until hints land.
## - Tint (200+): a sighting at the gate. Body visible, flees, no
##   contact. The hint, not the answer.
## - Neutral at truce (400+): gate note. Body at the gate only,
##   never past it. Trade (600+) adds a trade offer to the note.
## - Friendly at ally (800+): walks in. Gate, mailbox, pond, plots,
##   gift left behind. Truce friendly leaves a mailbox gift, no body.
## - Enemy: never. Nemesis: night evidence only (trap, theft,
##   sabotage, hate mail), never a body, at any hour, ever.
## Max one visit per rival per farm day, seeded deterministic, and
## max one body on the farm at a time: extra walk-ins downgrade to
## gate notes. Storm cancels body visits; nemesis loves storm cover.

const Mailbox := preload("res://game/mailbox.gd")

const DISCOVERY_AT := 200
const TRUCE_AT := 400
const TRADE_AT := 600
const ALLY_AT := 800
const SALT := 7331
const CHANCE := {"sighting": 0.35, "gate_note": 0.6, "mailbox_gift": 0.5,
	"walk_in": 0.5, "night_evidence": 0.45}
const EVIDENCE := ["trap", "theft", "sabotage", "hate_mail"]
const ROUTES := {
	"sighting": ["gate"],
	"gate_note": ["gate", "mailbox", "gate"],
	"mailbox_gift": [],
	"walk_in": ["gate", "mailbox", "pond", "plots", "gate"],
	"night_evidence": [],
}
const DWELL := {"sighting": 3.0, "gate_note": 6.0, "mailbox_gift": 0.0,
	"walk_in": 12.0, "night_evidence": 0.0}

static func _roll(world_seed: int, name: String, day: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 2654435761 + name.hash() * 40503 + day * 97 + SALT
	return rng.randf()

static func _kind_for(entry: Dictionary, phase: String) -> String:
	var disp := str(entry.get("disposition", "enemy"))
	var pts := int(entry.get("friendship", 0))
	if disp == "nemesis":
		return "night_evidence" if phase == "night" else "none"
	if disp == "enemy":
		return "none"
	if pts < DISCOVERY_AT and not bool(entry.get("discovered", false)):
		return "none"
	if disp == "friendly":
		if pts >= ALLY_AT:
			return "walk_in"
		if pts >= TRUCE_AT:
			return "mailbox_gift"
		return "sighting"
	# neutral
	if pts >= TRUCE_AT:
		return "gate_note"
	return "sighting"

static func plan_for(name: String, entry: Dictionary, world_seed: int,
		day: int, phase: String, weather: String) -> Dictionary:
	var kind := _kind_for(entry, phase)
	if kind == "none":
		return {"rival": name, "kind": "none", "body": false}
	if weather == "storm" and kind in ["sighting", "gate_note", "walk_in"]:
		return {"rival": name, "kind": "none", "body": false, "reason": "storm"}
	if _roll(world_seed, name, day) >= float(CHANCE[kind]):
		return {"rival": name, "kind": "none", "body": false, "reason": "roll"}
	var pts := int(entry.get("friendship", 0))
	var plan := {
		"rival": name,
		"kind": kind,
		"body": kind in ["sighting", "gate_note", "walk_in"],
		"route": ROUTES[kind].duplicate(),
		"dwell_sec": DWELL[kind],
		"day": day,
		"gift": "",
		"evidence": "",
		"trade_offer": kind == "gate_note" and pts >= TRADE_AT,
		"mail_kind": "",
	}
	if kind == "walk_in":
		plan.gift = "rare_seed" if pts >= 1000 else "herbs"
		plan.mail_kind = "pun"
	elif kind == "mailbox_gift":
		plan.gift = "herbs"
		plan.mail_kind = "pun"
	elif kind == "gate_note":
		plan.mail_kind = "pun" if pts >= TRUCE_AT else "hate"
	elif kind == "night_evidence":
		var idx := int(_roll(world_seed, name + "ev", day) * EVIDENCE.size())
		plan.evidence = EVIDENCE[clampi(idx, 0, EVIDENCE.size() - 1)]
		plan.mail_kind = "hate"
	return plan

## All of today's plans, non-none only. One body at a time: the
## highest-friendship body keeps the farm, other walk-ins become
## gate notes so the drama still lands without a crowd scene.
static func plans_for_day(rival_state: Dictionary, world_seed: int,
		day: int, phase: String, weather: String) -> Array:
	var plans: Array = []
	for name in rival_state:
		var p := plan_for(name, rival_state[name], world_seed, day, phase, weather)
		if str(p.kind) != "none":
			plans.append(p)
	var bodies := plans.filter(func(p): return bool(p.body))
	if bodies.size() > 1:
		bodies.sort_custom(func(a, b): return int(rival_state[a.rival].friendship)
			> int(rival_state[b.rival].friendship))
		for i in range(1, bodies.size()):
			if str(bodies[i].kind) == "walk_in":
				bodies[i].kind = "gate_note"
				bodies[i].route = ROUTES.gate_note.duplicate()
				bodies[i].dwell_sec = DWELL.gate_note
				bodies[i].gift = ""
	return plans

## Drop the plan's mail into the mailbox. Mailbox caps (1 per sender
## per day) make re-applying the same plan harmless.
static func apply_mail(mail: Array, plan: Dictionary, entry: Dictionary) -> bool:
	if str(plan.get("mail_kind", "")) == "":
		return false
	var body := Mailbox.body_for(str(plan.rival), entry, int(plan.day))
	if str(plan.kind) == "night_evidence":
		body = "Evidence by the gate: %s. %s" % [str(plan.evidence), body]
	elif bool(plan.get("trade_offer", false)):
		body += " Trade prices at my gate, if you want them."
	return Mailbox.enqueue(mail, str(plan.rival), str(plan.mail_kind),
		int(plan.day), body)

## Scene state machine, pure: feed step index, get where to walk and
## whether the visit is finished. Steps walk the route, dwelling at
## each stop; sighting flees after its single gate dwell.
static func step_state(plan: Dictionary, step: int) -> Dictionary:
	var route: Array = plan.get("route", [])
	if route.is_empty() or step >= route.size():
		return {"state": "done", "at": "", "dwell_sec": 0.0}
	return {"state": "dwelling" if step > 0 else "arriving",
		"at": str(route[step]), "dwell_sec": float(plan.get("dwell_sec", 0.0))}
