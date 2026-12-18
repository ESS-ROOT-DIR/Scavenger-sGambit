extends RefCounted
## Heirlooms per docs/HEIRLOOMS.md (locked 2026-12-15). Pure
## caller-applies module over a state Dictionary shaped exactly
## like meta's fields, so meta can persist it later unchanged:
##   {"farm_storage": {family: count}, "heirlooms": [family, ...]}
## Craft a weapon, win carrying it, it stacks at the farm; five
## trips (three for Armory epics) forge the family heirloom once,
## forever. Death brings nothing home. Storage is a record, not
## a currency: counts keep rising after the forge, nothing spends.
##
## Doc/code state, stated plainly: the table below matches
## meta.gd HEIRLOOMS exactly. Every effect is wired in main.gd
## (2026-12-18 heirloom consumers slice): First Stick node
## bite, Widowmaker retaliate, Oathkeeper first-swing crit,
## Long Memory pierce, Hearthsplitter chop AoE, Deep Delver
## extra ore, Storm Ledger extra chain, Gatebreaker knockback,
## Returning Favor return damage, Second Opinion explosive
## fifth bolt. The "wired" flag carries that truth so UI never
## promises an effect that is not real. The doc defines no equip
## slot: an heirloom is passive when its family is in hand
## (Widowmaker checks the dagger), so active_effect() models
## family-match, nothing invented beyond it.

const FAMILIES := {
	"wooden_sword": {"need": 5, "title": "First Stick",
		"effect": "Farm nodes take one fewer swing.",
		"passive": {"farm_node_swings": -1}, "wired": true},
	"dagger": {"need": 5, "title": "Widowmaker",
		"effect": "Auto-retaliate hits for double damage.",
		"passive": {"retaliate_damage_mult": 2.0}, "wired": true},
	"sword": {"need": 5, "title": "Oathkeeper",
		"effect": "First swing each act crits.",
		"passive": {"first_swing_crit": true}, "wired": true},
	"bow": {"need": 5, "title": "Long Memory",
		"effect": "Arrows pierce one extra foe.",
		"passive": {"pierce_bonus": 1}, "wired": true},
	"axe": {"need": 5, "title": "Hearthsplitter",
		"effect": "Chopping also damages nearby foes.",
		"passive": {"chop_aoe": true}, "wired": true},
	"pickaxe": {"need": 5, "title": "Deep Delver",
		"effect": "Iron nodes drop one extra ore.",
		"passive": {"iron_ore_bonus": 1}, "wired": true},
	"arc_staff": {"need": 3, "title": "Storm Ledger",
		"effect": "Chain arcs jump one extra target.",
		"passive": {"chain_bonus": 1}, "wired": true},
	"greatsword": {"need": 3, "title": "Gatebreaker",
		"effect": "Cleave knocks foes twice as far.",
		"passive": {"knockback_mult": 2.0}, "wired": true},
	"chakram": {"need": 3, "title": "Returning Favor",
		"effect": "Return pass deals double damage.",
		"passive": {"return_damage_mult": 2.0}, "wired": true},
	"repeater_crossbow": {"need": 3, "title": "Second Opinion",
		"effect": "Every fifth bolt is explosive.",
		"passive": {"explosive_every_n": 5}, "wired": true},
}

## Natural weapons and defenses never stack, per doc pins.
const NEVER_STACK := ["fists", "claws", "turret"]

static func new_state() -> Dictionary:
	return {"farm_storage": {}, "heirlooms": []}

static func count_of(state: Dictionary, family: String) -> int:
	return int(state.get("farm_storage", {}).get(family, 0))

static func has(state: Dictionary, family: String) -> bool:
	return family in state.get("heirlooms", [])

## End of run: carried families stack, reaching need forges once.
## One per family per trip (doc loop rule 1): duplicates in the
## carried list count once. Death brings nothing home. Returns
## family ids forged by this trip.
static func bring_home(state: Dictionary, weapon_ids: Array,
		victory: bool) -> Array:
	var forged: Array = []
	if not victory:
		return forged
	if not (state.get("farm_storage") is Dictionary):
		state["farm_storage"] = {}
	if not (state.get("heirlooms") is Array):
		state["heirlooms"] = []
	var seen := {}
	for id in weapon_ids:
		var family := str(id)
		if family not in FAMILIES or family in NEVER_STACK:
			continue
		if seen.has(family):
			continue
		seen[family] = true
		state["farm_storage"][family] = count_of(state, family) + 1
		if count_of(state, family) >= int(FAMILIES[family]["need"]) \
				and not has(state, family):
			state["heirlooms"].append(family)
			forged.append(family)
	return forged

## Display rows for farm/craft panels: every family, count, need,
## forged title, and whether the effect is real yet.
static func progress(state: Dictionary) -> Array:
	var rows: Array = []
	for family in FAMILIES:
		rows.append({"family": family,
			"count": count_of(state, family),
			"need": int(FAMILIES[family]["need"]),
			"title": str(FAMILIES[family]["title"]),
			"effect": str(FAMILIES[family]["effect"]),
			"forged": has(state, family),
			"wired": bool(FAMILIES[family]["wired"])})
	return rows

## Passive effect data for the family in hand, {} when not forged
## or a different family is equipped. Caller applies the numbers;
## check "wired" before promising anything in UI.
static func active_effect(state: Dictionary,
		equipped_family: String) -> Dictionary:
	if not has(state, equipped_family):
		return {}
	var def: Dictionary = FAMILIES[equipped_family]
	return {"family": equipped_family, "title": str(def["title"]),
		"passive": def["passive"].duplicate(),
		"wired": bool(def["wired"])}

## Prestige compatibility: prestige.gd reset_plan keeps
## "farm_storage" and "heirlooms" — exactly this state's keys, so
## a prestige cycle carries heirloom history untouched.
static func prestige_keep_keys() -> Array:
	return ["farm_storage", "heirlooms"]

## Serialize for meta to persist: same shape, deep-copied.
static func serialize(state: Dictionary) -> Dictionary:
	return {"farm_storage": state.get("farm_storage", {}).duplicate(),
		"heirlooms": state.get("heirlooms", []).duplicate()}

## Clean a loaded state: known families only, positive counts,
## forged list deduped. A forged heirloom whose count is below
## need is kept (forge is forever; counts are a record).
static func clean(raw: Variant) -> Dictionary:
	var state := new_state()
	if not (raw is Dictionary):
		return state
	if raw.get("farm_storage") is Dictionary:
		for family in raw["farm_storage"]:
			var n := int(raw["farm_storage"][family])
			if str(family) in FAMILIES and n > 0:
				state["farm_storage"][str(family)] = n
	if raw.get("heirlooms") is Array:
		for family in raw["heirlooms"]:
			if str(family) in FAMILIES \
					and str(family) not in state["heirlooms"]:
				state["heirlooms"].append(str(family))
	return state
