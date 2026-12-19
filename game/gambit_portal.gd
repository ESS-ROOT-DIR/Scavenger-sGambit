extends RefCounted
## Gambit portal decision: Extract vs Push presentation and
## outcome, pure and caller-applies. Every number comes from
## gambit.gd (extract_value, push_value, DEATH_LOSS,
## push_breakeven_survival) — no formula is restated here, so the
## panel can never promise a number the state machine won't pay.
##
## Known duplication, flagged: gambit.gd reward_mult duplicates
## meta.gd's difficulty reward formula. This module never calls
## either; portal numbers are pile arithmetic only, so the
## duplication does not touch the decision. Whoever wires earning
## picks one reward source.

const Gambit := preload("res://game/gambit.gd")

## Presentation data for the portal panel. context:
## {"act": int (0-based), "acts_total": int}
## Final act portal is the victory door: Push is disabled, Extract
## is the win. An empty pile still offers Push (interest on zero
## is zero, said plainly) because advancing is the point.
static func presentation(state: Dictionary,
		context: Dictionary) -> Dictionary:
	var act := int(context.get("act", 0))
	var acts_total := int(context.get("acts_total", 4))
	var final := act >= acts_total - 1
	var unbanked := int(state.get("unbanked", 0))
	var banked := int(state.get("banked", 0))
	var extract_gain := Gambit.extract_value(state)
	var push_pile := Gambit.push_value(state)
	var push_bonus := push_pile - unbanked
	var death_loss := int(floor(unbanked * Gambit.DEATH_LOSS))
	var lines: Array = [
		"Unbanked shards: %d" % unbanked,
		"Banked this run: %d" % banked,
	]
	if final:
		lines.append("Act Four clears. Take it all home.")
	else:
		lines.append("Push interest: +%d shards (+%d%%)" % [
			push_bonus, int(round(Gambit.PUSH_INTEREST * 100.0))])
		lines.append("Death next act loses %d of the pile." % death_loss)
		lines.append("Push beats Extract above %d%% survival." % int(
			round(Gambit.push_breakeven_survival() * 100.0)))
	return {
		"title": "Victory Portal" if final else "The Gambit",
		"act": act, "final": final,
		"unbanked": unbanked, "banked": banked,
		"extract_gain": extract_gain, "push_pile": push_pile,
		"push_bonus": push_bonus, "death_loss": death_loss,
		"breakeven_survival": Gambit.push_breakeven_survival(),
		"lines": lines,
		"options": [
			{"id": "extract", "enabled": true,
				"label": "Extract: bank %d shards, run ends safe"
					% extract_gain},
			{"id": "push", "enabled": not final,
				"label": "Push: carry %d shards into Act %d"
					% [push_pile, act + 2]},
		],
	}

## Apply the player's choice through gambit.gd and return the
## outcome the scene acts on. Unknown or disabled choices change
## nothing and say so. Extract ends the run; Push advances.
static func decide(state: Dictionary, choice: String,
		context: Dictionary) -> Dictionary:
	var view := presentation(state, context)
	var option: Dictionary = {}
	for o in view["options"]:
		if str(o["id"]) == choice:
			option = o
	if option.is_empty() or not bool(option.get("enabled", false)):
		return {"choice": choice, "applied": false,
			"run_ends": false, "advance_act": false,
			"banked_delta": 0,
			"unbanked_after": int(state.get("unbanked", 0)),
			"toast": ""}
	if choice == "extract":
		var gained := Gambit.extract(state)
		return {"choice": choice, "applied": true,
			"run_ends": true, "advance_act": false,
			"banked_delta": gained, "unbanked_after": 0,
			"toast": "Extracted. %d shards banked." % gained}
	var pile := Gambit.push(state)
	return {"choice": choice, "applied": true,
		"run_ends": false, "advance_act": true,
		"banked_delta": 0, "unbanked_after": pile,
		"toast": "Pushed. %d shards ride into the next act." % pile}
