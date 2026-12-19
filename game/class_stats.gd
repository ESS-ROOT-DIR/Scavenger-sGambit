extends RefCounted
## Lifetime stats per class (Micheal 2026-12-18): damage,
## healing, kills, deaths, shown on the Classes page with
## the relic equipped (prestige kept relic). Pure state;
## meta persists it, main records at the scoreboard points
## so lifetime and scoreboard can never disagree.

const CLASS_IDS := ["shield", "archer", "climber", "bomber",
	"mage", "healer", "phantom", "monk", "starfall"]
const KEYS := ["damage", "healing", "kills", "deaths"]

static func fresh() -> Dictionary:
	return {"damage": 0, "healing": 0, "kills": 0, "deaths": 0}

static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in CLASS_IDS:
			var row: Variant = raw.get(id, {})
			if row is Dictionary:
				var entry := fresh()
				for key in KEYS:
					var v: Variant = row.get(key, 0)
					entry[key] = clampi(int(v), 0, 999999999) if typeof(v) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(v)) and not is_inf(float(v)) else 0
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
	row[key] = int(row[key]) + int(round(amount))
