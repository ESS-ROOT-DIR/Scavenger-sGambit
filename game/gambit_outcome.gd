extends RefCounted
## Gambit outcome helper: settlement arithmetic as data for the
## caller to apply to meta. Composes gambit.gd (single source for
## extract/push/death numbers) and season_clock featured bonus.
## Never touches save, meta, or scenes.
##
## Outcome: {kind, bank_delta, unbanked_after, lost, run_ends,
## counts_as_victory, season_bonus_mult}
## Extract banks all and ends the run but is NOT a victory
## (banking is not beating the Apex; prestige/difficulty feats
## must not fire). Victory banks all and counts.

const Gambit := preload("res://game/gambit.gd")
const SeasonClock := preload("res://game/season_clock.gd")

static func settle(state: Dictionary, kind: String,
		unix_sec: int = 0, act: int = -1) -> Dictionary:
	var work := state.duplicate(true)
	var bonus := 1.0
	if unix_sec > 0 and act >= 0:
		bonus = SeasonClock.act_bonus_mult(unix_sec, act)
	var out := {"kind": kind, "bank_delta": 0, "lost": 0,
		"unbanked_after": int(work.get("unbanked", 0)),
		"run_ends": false, "counts_as_victory": false,
		"season_bonus_mult": bonus, "state_after": work}
	match kind:
		"extract":
			out["bank_delta"] = Gambit.extract(work)
			out["run_ends"] = true
		"push":
			Gambit.push(work)
		"death":
			var result := Gambit.death(work)
			out["bank_delta"] = int(result["banked"])
			out["lost"] = int(result["lost"])
			out["run_ends"] = true
		"victory":
			out["bank_delta"] = Gambit.victory(work)
			out["run_ends"] = true
			out["counts_as_victory"] = true
		_:
			out["kind"] = "unknown"
			return out
	out["unbanked_after"] = int(work["unbanked"])
	out["state_after"] = work
	return out

## Featured-act earn preview: base shards with season bonus,
## fractional remainder carried by caller like difficulty.
static func featured_earn(base: int, unix_sec: int,
		act: int) -> float:
	return base * SeasonClock.act_bonus_mult(unix_sec, act)
