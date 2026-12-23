extends RefCounted
## Relic Mastery (Micheal 2026-12-23): level 10 XP is
## not useless. In Endless, overflow XP splits among
## the class relics that can still level. Affixes gate
## the climb: grey level 2, one affix level 3, two
## affixes level 4, all three affixes level 5. A ready
## relic (level 5, three affixes) plus an Endless
## nemesis seal plus 100 gems at the farm Shop Owns
## it into the vault: any class, tradable, origin
## stamped. Pure module: data in, decisions out.

const GearAffixes := preload(
	"res://game/gear_affixes.gd")
const EndlessMode := preload(
	"res://addons/endless_mode/endless_mode.gd")

const SEAL_GEM_COST := 100
## XP to climb from level to level+1. Shaped from the
## Endless economy: a level 10 day pays roughly
## 400-800 overflow XP (rival 25, animal 12, farm
## nodes), split among up to five eligible relics.
## Full climb is 1850 XP into one relic: a long chase
## shared across the collection, faster with fewer
## eligible relics. Micheal's feel call.
const XP_COSTS := {1: 100, 2: 250, 3: 500, 4: 1000}
const LEVEL_CAP := 5
## Affix kinds in climb order: defense, offense,
## synergy. One of each is the full three.
const KIND_ORDER := ["defense", "offense", "synergy"]
const RARITY_FOR_KIND := {"defense": "green",
	"offense": "purple", "synergy": "legendary"}

static func max_level(affix_count: int) -> int:
	return mini(LEVEL_CAP, 2 + clampi(affix_count, 0, 3))

static func cost_to_next(level: int) -> int:
	return int(XP_COSTS.get(clampi(level, 1, 5), 0))

static func affixes_of(entry: Dictionary) -> Array:
	var raw: Variant = entry.get("affixes", [])
	return raw if raw is Array else []

static func eligible(entry: Dictionary) -> bool:
	var level := clampi(int(entry.get("level", 1)), 1, 5)
	if level >= LEVEL_CAP:
		return false
	# XP banks toward a gated level, but a relic whose
	# bank already covers the next climb stops taking
	# split until an affix opens the gate.
	return int(entry.get("xp", 0)) < cost_to_next(level)

static func ready(entry: Dictionary) -> bool:
	return int(entry.get("level", 1)) >= LEVEL_CAP \
		and affixes_of(entry).size() >= 3

## Apply XP: levels climb while the affix gate allows
## and the bank covers the cost. Overflow XP stays
## banked on the relic, never lost.
static func apply_xp(entry: Dictionary,
		amount: int) -> Dictionary:
	var out := entry.duplicate(true)
	out["level"] = clampi(int(out.get("level", 1)), 1, 5)
	out["xp"] = maxi(0, int(out.get("xp", 0))) \
		+ maxi(0, amount)
	out["affixes"] = affixes_of(out)
	while int(out["level"]) < max_level(
			(out["affixes"] as Array).size()) \
			and int(out["xp"]) >= cost_to_next(
				int(out["level"])):
		out["xp"] = int(out["xp"]) \
			- cost_to_next(int(out["level"]))
		out["level"] = int(out["level"]) + 1
	if int(out["level"]) >= LEVEL_CAP:
		out["xp"] = 0
	return out

## Equal split among eligible entries. Floor share,
## remainder banks: no XP lost to rounding. A bank
## smaller than the eligible count allocates nothing
## and banks whole.
static func split(bank: int, entries: Array) -> Dictionary:
	var allocations: Array = []
	allocations.resize(entries.size())
	allocations.fill(0)
	var eligible_at: Array[int] = []
	for i in entries.size():
		if entries[i] is Dictionary \
				and eligible(entries[i]):
			eligible_at.append(i)
	if bank <= 0 or eligible_at.is_empty():
		return {"allocations": allocations,
			"remainder": maxi(0, bank)}
	var share := bank / eligible_at.size()
	if share <= 0:
		return {"allocations": allocations,
			"remainder": bank}
	for i in eligible_at:
		allocations[i] = share
	return {"allocations": allocations,
		"remainder": bank - share * eligible_at.size()}

## Secret Endless nemesis chance (Micheal 2026-12-23):
## 1% day one, graded up each morning, max 20% from
## the morning of day 21 for the rest of the run.
static func nemesis_chance(day: int) -> float:
	return EndlessMode.nemesis_chance(day)

static func next_affix_kind(affixes: Array) -> String:
	var have := {}
	for affix in affixes:
		if affix is Dictionary:
			have[str(affix.get("kind", ""))] = true
	for kind in KIND_ORDER:
		if not have.has(kind):
			return kind
	return ""

## Merge one affix into a list: same kind replaces,
## new kind appends, grey adds nothing. Cap three.
static func merge_affix(affixes: Array,
		affix: Dictionary) -> Array:
	var out: Array = []
	var clean := GearAffixes.clean(affix)
	var kind := str(clean.get("kind", "none"))
	for existing in affixes:
		if existing is Dictionary \
				and str(existing.get("kind", "")) != kind \
				and str(existing.get(
					"affix_id", "")) != "":
			out.append(GearAffixes.clean(existing))
	if kind != "none" \
			and str(clean.get("affix_id", "")) != "":
		out.append(clean)
	# Stable climb order for display.
	out.sort_custom(func(a: Dictionary,
			b: Dictionary) -> bool:
		return KIND_ORDER.find(str(a.get("kind", ""))) \
			< KIND_ORDER.find(str(b.get("kind", ""))))
	return out.slice(0, 3)

static func clean_affixes(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for affix in raw:
			if affix is Dictionary:
				out = merge_affix(out, affix)
	elif raw is Dictionary and not (raw as Dictionary).is_empty():
		out = merge_affix(out, raw)
	return out

## Clean a stored mastery entry. Level and XP clamp,
## affixes rebuild from the table: a tampered save
## cannot invent stats or a fourth affix.
static func clean_entry(raw: Variant,
		fallback_affix: Dictionary = {},
		fallback_level: int = 1) -> Dictionary:
	var entry := {"level": clampi(fallback_level, 1, 5),
		"xp": 0, "affixes": clean_affixes(fallback_affix)}
	if raw is Dictionary:
		entry["level"] = clampi(
			int(raw.get("level", entry["level"])), 1, 5)
		entry["xp"] = clampi(int(raw.get("xp", 0)),
			0, 999999)
		if raw.has("affixes"):
			entry["affixes"] = clean_affixes(
				raw.get("affixes", []))
	# A stored level past its affix gate stands: the
	# weekly kept upgrade predates mastery gates and
	# earned levels are never taken away.
	return entry

static func clean_vault_entry(raw: Variant,
		known_ids: Array, known_classes: Array) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var id := str(raw.get("id", ""))
	if id not in known_ids:
		return {}
	var origin := str(raw.get("origin", ""))
	if origin not in known_classes:
		origin = "shield"
	var equipped := str(raw.get("equipped", ""))
	if equipped not in known_classes:
		equipped = ""
	return {"uid": str(raw.get("uid", "")).substr(0, 64),
		"id": id,
		"level": clampi(int(raw.get("level", 5)), 1, 5),
		"affixes": clean_affixes(raw.get("affixes", [])),
		"origin": origin, "equipped": equipped}

## Plain XP bar for panels: blocks, level, bank/cost,
## gate named when the next level needs an affix.
static func bar_text(entry: Dictionary) -> String:
	var level := clampi(int(entry.get("level", 1)), 1, 5)
	var affix_count := affixes_of(entry).size()
	if level >= LEVEL_CAP:
		return "▓▓▓▓▓ Lv5 MAX%s" % (
			" READY" if ready(entry) else "")
	var cost := cost_to_next(level)
	var xp := mini(int(entry.get("xp", 0)), cost)
	var filled := int(round(5.0 * float(xp)
		/ float(maxi(cost, 1))))
	var bar := "▓".repeat(filled) \
		+ "░".repeat(5 - filled)
	var gate := ""
	if level >= max_level(affix_count):
		gate = " needs %s affix" % next_affix_kind(
			affixes_of(entry))
	return "%s Lv%d %d/%d XP%s" % [bar, level,
		int(entry.get("xp", 0)), cost, gate]
