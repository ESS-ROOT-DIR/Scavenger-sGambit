extends RefCounted
## Lifetime stats per class (Micheal 2026-12-18, economy
## 2026-12-19): damage, healing, kills, deaths, plus what
## the class actually earned and how far it got: runs,
## victories, acts cleared, farmed yields, gold, Soul
## Shards, and premium (gems) earned in matches. Shown on
## the Classes page with the relic equipped. Pure state;
## meta persists it, main records at the same points the
## scoreboard and wallets move, so they can never disagree.
## Out-of-match grants (ads, store) name no class and are
## never attributed to one.

const CLASS_IDS := ["shield", "archer", "climber", "bomber",
	"mage", "healer", "phantom", "monk", "starfall"]
const KEYS := ["damage", "damage_taken", "healing", "kills",
	"deaths", "runs", "victories", "acts_cleared", "farmed",
	"gold_earned", "shards_earned", "premium_earned"]
const CAP := 999999999

static func fresh() -> Dictionary:
	var out := {}
	for key in KEYS:
		out[key] = 0
	return out

static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in CLASS_IDS:
			var row: Variant = raw.get(id, {})
			if row is Dictionary:
				var entry := fresh()
				for key in KEYS:
					var v: Variant = row.get(key, 0)
					entry[key] = clampi(int(v), 0, CAP) if typeof(v) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(v)) and not is_inf(float(v)) else 0
				# A death proves a run happened: legacy rows
				# where deaths outran runs squash back to
				# truth on the Classes board.
				entry["runs"] = maxi(int(entry["runs"]),
					int(entry["deaths"]))
				# Fractional carry survives save: bleed and
				# meat HoT tick sub-unit per frame, and
				# per-tick rounding erased them from the
				# lifetime board (round nineteen).
				for key in KEYS:
					var c: Variant = row.get("carry_" + key, 0.0)
					entry["carry_" + key] = clampf(float(c), 0.0, 0.999) if typeof(c) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(c)) and not is_inf(float(c)) else 0.0
				out[id] = entry
	return out

static func row_of(state: Dictionary, class_id: String) -> Dictionary:
	if not state.has(class_id) or not (state[class_id] is Dictionary):
		state[class_id] = fresh()
	return state[class_id]

static func record(state: Dictionary, class_id: String,
		key: String, amount: float) -> void:
	if class_id not in CLASS_IDS or key not in KEYS or amount <= 0.0:
		return
	var row := row_of(state, class_id)
	# Whole units land in the int row; the remainder
	# carries, so 60 ticks of 0.07 record 4, not 0.
	var total := float(row.get("carry_" + key, 0.0)) + amount
	var whole := int(floor(total))
	row["carry_" + key] = total - float(whole)
	row[key] = clampi(int(row.get(key, 0)) + whole, 0, CAP)
	if key == "deaths":
		row["runs"] = maxi(int(row.get("runs", 0)),
			int(row["deaths"]))
