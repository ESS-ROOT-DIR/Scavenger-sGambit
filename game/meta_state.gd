extends RefCounted
## Meta persistence umbrella: one versioned save dict composing
## the pure module states, prep for gambit/meta wiring. Single
## source by construction: serialize/clean delegate to each
## module's own functions; this file restates no formula.
##
## Bundle shape (in memory and on disk, same keys):
## {"version": 1, "world_seed": int, "gambit": {...},
##  "prestige_record": {...}, "prestige_gate": {...},
##  "season_progress": {...}, "heirlooms": {...},
##  "ascension": {...}, "rival_farms": {...}}
## Rival dispositions are never trusted from disk: rival_farms
## re-derives them from (world_seed, prestige_count) on clean,
## so a tampered save cannot rewrite who is friendly.
##
## Flagged plainly: gambit.gd and prestige.gd have no clean() of
## their own yet, so their clamping lives here (non-negative
## ints, known shapes) until those modules grow one. Umbrella
## version is its own counter, nested under meta's save later;
## meta SAVE_VERSION stays meta's business.

const Gambit := preload("res://game/gambit.gd")
const PrestigeGate := preload("res://game/prestige_gate.gd")
const SeasonProgress := preload("res://game/season_progress.gd")
const Heirlooms := preload("res://game/heirlooms.gd")
const Ascension := preload("res://game/ascension.gd")
const RivalFarms := preload("res://game/rival_farms.gd")

const VERSION := 1

static func fresh(world_seed: int) -> Dictionary:
	return {"version": VERSION, "world_seed": world_seed,
		"gambit": Gambit.new_state(),
		"prestige_record": {"victories": 0,
			"victories_by_difficulty": [0, 0, 0, 0],
			"classes_won": [], "hell_victories": 0},
		"prestige_gate": PrestigeGate.new_state(),
		"season_progress": {},
		"heirlooms": Heirlooms.new_state(),
		"ascension": {"ascension": 0, "ascension_wins": {}},
		"rival_farms": RivalFarms.fresh(world_seed)}

## Serialize a bundle for meta to drop into its save dict.
static func serialize(bundle: Dictionary) -> Dictionary:
	var gate: Dictionary = bundle.get("prestige_gate", {})
	return {"version": VERSION,
		"world_seed": int(bundle.get("world_seed", 0)),
		"gambit": _clean_gambit(bundle.get("gambit", {})).duplicate(true),
		"prestige_record": _clean_record(
			bundle.get("prestige_record", {})),
		"prestige_gate": PrestigeGate.serialize(gate),
		"season_progress": SeasonProgress.clean(
			bundle.get("season_progress", {})),
		"heirlooms": Heirlooms.serialize(bundle.get("heirlooms", {})),
		"ascension": Ascension.serialize(bundle.get("ascension", {})),
		"rival_farms": RivalFarms.serialize(
			bundle.get("rival_farms", {}))}

## Clean a loaded dict: migrate, then every module clamps its own
## state. Unknown keys drop. Never returns null-shaped garbage.
static func clean(raw: Variant) -> Dictionary:
	var data := migrate(raw)
	var world_seed := int(data.get("world_seed", 0))
	var gate := PrestigeGate.clean(data.get("prestige_gate"))
	return {"version": VERSION, "world_seed": world_seed,
		"gambit": _clean_gambit(data.get("gambit", {})),
		"prestige_record": _clean_record(data.get("prestige_record", {})),
		"prestige_gate": gate,
		"season_progress": SeasonProgress.clean(
			data.get("season_progress")),
		"heirlooms": Heirlooms.clean(data.get("heirlooms")),
		"ascension": Ascension.clean(data.get("ascension")),
		"rival_farms": RivalFarms.clean(data.get("rival_farms"),
			world_seed, int(gate.get("prestige_count", 0)))}

## Migration stub: version bumps add a step here, each step
## upgrades one version and falls through. v0 = pre-umbrella
## saves with loose top-level keys; they map into the bundle.
static func migrate(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"version": VERSION}
	var data: Dictionary = raw.duplicate(true)
	var version := int(data.get("version", 0))
	if version < 1:
		data["version"] = 1
		version = 1
	# Future steps: if version < 2: ...; version = 2
	return data

## gambit.gd has no clean() yet; clamp to its state shape here.
static func _clean_gambit(raw: Variant) -> Dictionary:
	var out := Gambit.new_state()
	if not (raw is Dictionary):
		return out
	for key in ["unbanked", "banked", "act", "pushes"]:
		out[key] = maxi(0, int(raw.get(key, 0)))
	out["remainder"] = clampf(float(raw.get("remainder", 0.0)), 0.0, 0.999)
	out["extracted"] = bool(raw.get("extracted", false))
	for key in ["source_this_act", "rival_kills_this_act", "by_source"]:
		if raw.get(key) is Dictionary:
			for name in raw[key]:
				var n := int(raw[key][name])
				if n > 0:
					out[key][str(name)] = n
	return out

## prestige.gd record has no clean() yet; clamp here.
static func _clean_record(raw: Variant) -> Dictionary:
	var out := {"victories": 0,
		"victories_by_difficulty": [0, 0, 0, 0],
		"classes_won": [], "hell_victories": 0}
	if not (raw is Dictionary):
		return out
	out["victories"] = maxi(0, int(raw.get("victories", 0)))
	out["hell_victories"] = maxi(0, int(raw.get("hell_victories", 0)))
	if raw.get("victories_by_difficulty") is Array:
		for d in mini(4, raw["victories_by_difficulty"].size()):
			out["victories_by_difficulty"][d] = maxi(0,
				int(raw["victories_by_difficulty"][d]))
	if raw.get("classes_won") is Array:
		for id in raw["classes_won"]:
			if str(id) not in out["classes_won"]:
				out["classes_won"].append(str(id))
	return out
