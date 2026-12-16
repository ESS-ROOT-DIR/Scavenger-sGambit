extends RefCounted
## Collectible 2D cartridges for the in-game PC (locked design,
## docs/RIVAL_FARMS.md 2026-12-15: "Cartridges home PC
## collect/trade mini games"). Pure caller-applies module:
## catalog as data, collection state, duplicate trade-later flag
## (no trading logic yet), seeded deterministic drop rolls.
##
## Flagged plainly: the locked doc is one line. Titles below are
## provisional data for schema/Micheal to rename; the structure
## (rarity, source gating, duplicates) is the locked part.
## Sources: shrine drops common/rare, rival gifts reach epic,
## season rewards reach legendary. A source can never roll above
## its rarity ceiling — gated cartridges stay gated.

const RARITIES := ["common", "rare", "epic", "legendary"]
const SOURCE_CEILING := {"shrine": 1, "rival_gift": 2, "season": 3}
## Rarity weights per source, index matches RARITIES. Zero means
## the source cannot reach that rarity at all.
const SOURCE_WEIGHTS := {
	"shrine": [70, 30, 0, 0],
	"rival_gift": [25, 45, 30, 0],
	"season": [10, 30, 40, 20],
}

const CATALOG := {
	"pond_hopper": {"title": "Pond Hopper", "rarity": "common",
		"source": "shrine", "game": "platformer"},
	"herb_dash": {"title": "Herb Dash", "rarity": "common",
		"source": "shrine", "game": "runner"},
	"stick_fighter": {"title": "Stick Fighter", "rarity": "common",
		"source": "shrine", "game": "fighter"},
	"koi_keeper": {"title": "Koi Keeper", "rarity": "rare",
		"source": "shrine", "game": "puzzle"},
	"rival_racer": {"title": "Rival Racer", "rarity": "rare",
		"source": "rival_gift", "game": "racer"},
	"mail_runner": {"title": "Mail Runner", "rarity": "rare",
		"source": "rival_gift", "game": "runner"},
	"nemesis_duel": {"title": "Nemesis Duel", "rarity": "epic",
		"source": "rival_gift", "game": "fighter"},
	"friendship_farm": {"title": "Friendship Farm", "rarity": "epic",
		"source": "rival_gift", "game": "farming"},
	"winter_hearth": {"title": "Winter Hearth", "rarity": "epic",
		"source": "season", "game": "puzzle"},
	"eclipse_runner": {"title": "Eclipse Runner", "rarity": "legendary",
		"source": "season", "game": "runner"},
	"apex_arcade": {"title": "Apex Arcade", "rarity": "legendary",
		"source": "season", "game": "fighter"},
	"starfall_saga": {"title": "Starfall Saga", "rarity": "legendary",
		"source": "season", "game": "rpg"},
}

const MAX_COUNT := 99

static func new_state() -> Dictionary:
	return {"owned": {}}

static func count_of(state: Dictionary, id: String) -> int:
	return int(state.get("owned", {}).get(id, 0))

## Collection progress rows for the PC shelf UI.
static func shelf(state: Dictionary) -> Array:
	var rows: Array = []
	for id in CATALOG:
		var n := count_of(state, id)
		rows.append({"id": id, "title": CATALOG[id]["title"],
			"rarity": CATALOG[id]["rarity"],
			"source": CATALOG[id]["source"],
			"count": n, "owned": n > 0,
			"trade_later": n > 1})
	return rows

static func completion(state: Dictionary) -> Dictionary:
	var owned := 0
	for id in CATALOG:
		if count_of(state, id) > 0:
			owned += 1
	return {"owned": owned, "total": CATALOG.size()}

## Unlock outcome, caller applies (toast, shelf refresh, mail).
## Duplicates stack and flag trade_later; trading itself is a
## later system, this module only keeps the count honest.
static func unlock(state: Dictionary, id: String,
		source: String) -> Dictionary:
	if id not in CATALOG or source not in SOURCE_CEILING:
		return {"applied": false}
	if RARITIES.find(CATALOG[id]["rarity"]) \
			> int(SOURCE_CEILING[source]):
		return {"applied": false, "reason": "source cannot reach rarity"}
	if not (state.get("owned") is Dictionary):
		state["owned"] = {}
	var before := count_of(state, id)
	state["owned"][id] = mini(MAX_COUNT, before + 1)
	return {"applied": true, "id": id,
		"title": CATALOG[id]["title"],
		"rarity": CATALOG[id]["rarity"], "source": source,
		"is_new": before == 0, "duplicate": before > 0,
		"count": int(state["owned"][id]),
		"trade_later": int(state["owned"][id]) > 1}

## Seeded drop roll: deterministic in (seed, source, roll_index),
## so a shrine/rival/season drop is reproducible and auditable.
## Returns cartridge id, or "" for an unknown source.
static func roll(source: String, seed_value: int,
		roll_index: int) -> String:
	if source not in SOURCE_WEIGHTS:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 2654435761 + roll_index * 40503 \
		+ source.hash()
	var weights: Array = SOURCE_WEIGHTS[source]
	var total := 0
	for w in weights:
		total += int(w)
	var pick := rng.randi_range(1, total)
	var rarity := "common"
	for i in weights.size():
		pick -= int(weights[i])
		if pick <= 0:
			rarity = RARITIES[i]
			break
	var pool: Array = []
	for id in CATALOG:
		if CATALOG[id]["rarity"] == rarity:
			pool.append(id)
	pool.sort()
	return str(pool[rng.randi_range(0, pool.size() - 1)])

static func serialize(state: Dictionary) -> Dictionary:
	return {"owned": clean(state)["owned"].duplicate()}

## Tamper clamping: known ids only, counts 1..MAX_COUNT.
static func clean(raw: Variant) -> Dictionary:
	var out := new_state()
	if not (raw is Dictionary):
		return out
	if raw.get("owned") is Dictionary:
		for id in raw["owned"]:
			var n := int(raw["owned"][id])
			if str(id) in CATALOG and n > 0:
				out["owned"][str(id)] = mini(MAX_COUNT, n)
	return out
