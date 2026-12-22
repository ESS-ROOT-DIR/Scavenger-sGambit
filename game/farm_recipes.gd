extends RefCounted
## Farm recipes (Micheal 2026-12-19): elixirs, foods,
## bread, and one recipe for each synergy. Crafted from
## crop stock at the farm, eaten/drunk at the farm, one
## recipe buff at a time: meals 20 min, elixirs 60 min
## (Micheal 2026-12-19), persist death, tick closed.
##
## Synergy, class, relic: every recipe carries one
## synergy tag (storm/auto/dash/blood/crit). If the
## class you play reaches for that tag, or your kept
## relic for that class carries it, the recipe lands
## harder: effect x1.25 and duration x1.5. One each,
## never stacked, toast names the synergy when it fires.
##
## Numbers are shaping for Micheal's feel call. Pure
## logic: farm.gd crafts and eats, main.gd applies the
## buff, meta persists stock and the active clock.

const BASE_DURATION_SEC := 1200 ## meal 20 min
const ELIXIR_DURATION_SEC := 3600 ## elixir 60 min
const SYNERGY_EFFECT_MULT := 1.25
const SYNERGY_DURATION_MULT := 1.5
## Elixir ladder (Micheal 2026-12-21 07:33 EST):
## cauldron brews elixirs only, no herbs in any
## elixir, embers scaled 1-4 common to legendary,
## real ingredients scaled by act drops: Act 2
## uncommon (ironwood mushroom), Act 3 rare (ember
## pepper, shadow cap), Act 4 legendary (frost
## mint). Common rides Act 1 berry and tree spice.
const ELIXIR_EMBERS := {"common": 1, "uncommon": 2,
	"rare": 3, "legendary": 4}
const ELIXIR_TIER_ACT := {"common": 1, "uncommon": 2,
	"rare": 3, "legendary": 4}
## Battle elixir is the common rung; its row lives in
## farm.gd (potion stock), recipe single-sourced here.
const BATTLE_TIER := "common"
const BATTLE_INGREDIENTS := {"berry": 2, "spice": 1}
## Elixir rarity ladder (Claude round 103): totals step
## up every tier, common 16 / uncommon 26 / rare 32 /
## legendary 40. Battle was +15/+15 (30) hardcoded in
## main, beating every higher tier; single-sourced here.
## Shaping numbers, Micheal feel call. Battle keeps its
## drink heal identity in main.
const BATTLE_EFFECT := {"damage": 0.08, "heal": 0.0,
	"haste": 0.08}

static func tier_ember_cost(tier: String) -> int:
	return int(ELIXIR_EMBERS.get(tier, 1))
## Fishing meal (Micheal 2026-12-20 06:25 EST): fish,
## berries, swift mint, +2 fungi (Micheal 09:48). Ember
## cost removed round sixty-one: foods don't cost
## embers, that's elixirs. Same 20 min timer.
## Small wait reducer, better fish. Shaping numbers.
const FISHING_MEAL_WAIT_MULT := 0.85
const FISHING_MEAL_RARE_MULT := 1.5

static func ember_cost(recipe_id: String) -> int:
	# Ember law (Micheal round sixty-one): foods and
	# bread never cost embers, elixirs only. A stray
	# "embers" field on a food recipe is ignored here.
	var r := recipe(recipe_id)
	if str(r.get("kind", "")) != "elixir":
		return 0
	return tier_ember_cost(str(r.get("tier", "common")))

## ingredients are crop_stock kinds; farm_herbs count as
## "herb". effect keys are the consumable seams main
## already applies: damage, heal, haste fractions.
const RECIPES := {
	"golden_loaf": {"title": "Golden Loaf", "icon": "🍞",
		"kind": "bread", "tag": "blood",
		"ingredients": {"gold_wheat": 2, "herb": 1,
			"berry": 1},
		"effect": {"damage": 0.04, "heal": 0.14, "haste": 0.03},
		"blurb": "Real bread, not bait. Warm, gold, filling."},
	"herb_meal": {"title": "Herb Meal", "icon": "🥗",
		"kind": "food", "tag": "blood",
		"ingredients": {"herb": 2, "gold_wheat": 1,
			"berry": 1},
		"effect": {"damage": 0.05, "heal": 0.12, "haste": 0.05},
		"blurb": "Garden food that keeps you standing."},
	"storm_tea": {"title": "Storm Tea Elixir",
		"icon": "🍵", "kind": "elixir", "tag": "storm",
		"station": "cauldron", "tier": "uncommon",
		"ingredients": {"swift_mint": 2,
			"mushroom": 1},
		"effect": {"damage": 0.10, "heal": 0.0, "haste": 0.16},
		"blurb": "Mint lightning in a cup."},
	"ember_stew": {"title": "Ember Skewer", "icon": "🍢",
		"kind": "food", "tag": "auto", "station": "grill",
		"ingredients": {"ember_pepper": 2, "gold_wheat": 1,
			"herb": 1},
		"effect": {"damage": 0.14, "heal": 0.05, "haste": 0.0},
		"blurb": "Peppers and wheat blistered on skewers."},
	"shadow_broth": {"title": "Shadow Broth Elixir",
		"icon": "🍵", "kind": "elixir", "tag": "dash",
		"station": "cauldron", "tier": "rare",
		"ingredients": {"shadow_cap": 2,
			"swift_mint": 1, "spice": 1},
		"effect": {"damage": 0.12, "heal": 0.0, "haste": 0.20},
		"blurb": "Dark, quick, gone."},
	"fishing_meal": {"title": "Fishing Meal", "icon": "🎣",
		"kind": "food", "tag": "auto", "station": "grill",
		"ingredients": {"grilled_fish_grey": 1,
			"berry": 1, "swift_mint": 1,
			"shadow_cap": 2},
		"effect": {"damage": 0.0, "heal": 0.0, "haste": 0.0},
		"blurb": "Grilled fish, berries, mint, fungi."},
	"pepper_skewer": {"title": "Pepper Skewer", "icon": "🍢",
		"kind": "food", "tag": "crit", "station": "grill",
		"ingredients": {"ember_pepper": 1, "herb": 1,
			"gold_wheat": 1},
		"effect": {"damage": 0.10, "heal": 0.0, "haste": 0.06},
		"blurb": "Peppers blistered over open flame."},
	"fire_elixir": {"title": "Fire Elixir", "icon": "🧪",
		"kind": "elixir", "tag": "crit", "tier": "rare",
		"ingredients": {"ember_pepper": 2,
			"shadow_cap": 1, "spice": 1},
		"effect": {"damage": 0.24, "heal": 0.0, "haste": 0.08},
		"blurb": "Bottled pepper fire."},
	"frost_ward": {"title": "Frost Ward Elixir",
		"icon": "⚗️", "kind": "elixir", "tag": "storm",
		"tier": "legendary",
		"ingredients": {"frost_mint": 2,
			"shadow_cap": 2, "spice": 1},
		"effect": {"damage": 0.0, "heal": 0.30, "haste": 0.10},
		"blurb": "Cold that holds you together."},
}
## Rarity affixes (Micheal): grey 0, green 1, rare 2,
## legendary 3 affixes. Diablo basic lineup, all usable
## through effect(): damage/heal/haste seams.
const RARITIES := {"grey": 0, "green": 1, "rare": 2,
	"legendary": 3}
const RARITY_COLORS := {"grey": Color(0.62, 0.62, 0.62),
	"green": Color(0.35, 0.9, 0.4), "rare": Color(0.35, 0.6, 1.0),
	"legendary": Color(1.0, 0.62, 0.15)}
const AFFIXES := [
	{"id": "of_the_bear", "title": "of the Bear", "heal": 0.04},
	{"id": "of_the_wolf", "title": "of the Wolf", "damage": 0.03},
	{"id": "of_haste", "title": "of Haste", "haste": 0.03},
	{"id": "of_the_fox", "title": "of the Fox", "haste": 0.02, "damage": 0.02},
	{"id": "of_vigor", "title": "of Vigor", "heal": 0.03, "haste": 0.01},
	{"id": "of_ruin", "title": "of Ruin", "damage": 0.05},
	{"id": "of_the_owl", "title": "of the Owl", "heal": 0.02, "damage": 0.02},
	{"id": "of_storms", "title": "of Storms", "haste": 0.04},
]
const RARITY_ODDS := [["grey", 55], ["green", 27],
	["rare", 13], ["legendary", 5]] ## shaping odds
## Odds disclosure for craft panels, single-sourced from
## the roll table so the panel can never lie about odds.
static func odds_text() -> String:
	var bits: Array[String] = []
	for row in RARITY_ODDS:
		bits.append("%s %d%%" % [str(row[0]).capitalize(),
			int(row[1])])
	return "Affix roll: " + " · ".join(bits)

static func roll_rarity(rng: RandomNumberGenerator) -> String:
	var pick := rng.randi_range(1, 100)
	for row in RARITY_ODDS:
		pick -= int(row[1])
		if pick <= 0:
			return str(row[0])
	return "grey"
static func affix_by_id(affix_id: String) -> Dictionary:
	for a in AFFIXES:
		if str(a["id"]) == affix_id:
			return a.duplicate()
	return {}
static func clean_affixes(raw: Variant, rarity: String) -> Array:
	var out: Array = []
	if raw is Array:
		for value in raw:
			var a := affix_by_id(str(value.get("id", value)) if value is Dictionary else str(value))
			if not a.is_empty() and a not in out:
				out.append(a)
	return out.slice(0, int(RARITIES.get(rarity, 0)))
static func clean_item(raw: Variant, id_key: String) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var rarity := str(raw.get("rarity", "grey"))
	if not RARITIES.has(rarity):
		rarity = "grey"
	return {id_key: str(raw.get(id_key, "")), "rarity": rarity,
		"affixes": clean_affixes(raw.get("affixes", []), rarity)}
static func make_item(id_key: String, item_id: String,
		rng: RandomNumberGenerator) -> Dictionary:
	var rarity := roll_rarity(rng)
	return {id_key: item_id, "rarity": rarity,
		"affixes": roll_affixes(rarity, rng)}
static func item_label(item: Dictionary) -> String:
	var rarity := str(item.get("rarity", "grey")).capitalize()
	var titles := affix_titles(item.get("affixes", []))
	return rarity + (" " + titles if titles != "" else "")
static func effect_text(e: Dictionary) -> String:
	var bits: Array[String] = []
	for key in ["damage", "heal", "haste"]:
		if float(e.get(key, 0.0)) > 0.0:
			bits.append("+%d%% %s" % [roundi(float(e[key]) * 100.0),
				"healing" if key == "heal" else key])
	return ", ".join(bits)
static func roll_affixes(rarity: String,
		rng: RandomNumberGenerator) -> Array:
	var count := int(RARITIES.get(rarity, 0))
	var pool := AFFIXES.duplicate()
	var out: Array = []
	for i in count:
		if pool.is_empty(): break
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out
static func affix_titles(affixes: Array) -> String:
	var bits: Array[String] = []
	for a in affixes:
		bits.append(str(a.get("title", "")))
	return " ".join(bits)

const ORDER := ["golden_loaf", "herb_meal", "fishing_meal",
	"storm_tea", "ember_stew", "shadow_broth",
	"pepper_skewer", "fire_elixir", "frost_ward"]

## Station roles (Micheal 2026-12-21 05:55 EST):
## grill grills, oven bakes meals and bread, cauldron
## brews elixirs only (Micheal 2026-12-21 07:33). Explicit "station" wins,
## kind is the fallback.
static func station_of(recipe_id: String) -> String:
	var r := recipe(recipe_id)
	if r.has("station"):
		return str(r["station"])
	return "cauldron" \
		if str(r.get("kind", "")) == "elixir" else "oven"

static func recipe(recipe_id: String) -> Dictionary:
	return RECIPES.get(recipe_id, {})

static func stock_of(crop_stock: Dictionary, farm_herbs: int,
		kind: String) -> int:
	if kind == "herb":
		# Single home: farm_herbs. Harvest used to
		# credit crop_stock too, doubling every
		# yield (round twenty-three); legacy crop
		# herb folds into farm_herbs on load.
		return farm_herbs
	return int(crop_stock.get(kind, 0))

static func can_craft(recipe_id: String,
		crop_stock: Dictionary, farm_herbs: int,
		embers: int = 999999, fish: int = 999999) -> bool:
	var r := recipe(recipe_id)
	if r.is_empty() or embers < ember_cost(recipe_id) \
			or fish < int(r.get("fish", 0)):
		return false
	for kind in r["ingredients"]:
		if stock_of(crop_stock, farm_herbs, kind) \
				< int(r["ingredients"][kind]):
			return false
	return true

## Spend ingredients from crop_stock / farm_herbs.
## Returns the new farm_herbs count; crop_stock mutates.
## Refusal spends nothing.
static func spend(recipe_id: String,
		crop_stock: Dictionary, farm_herbs: int) -> int:
	if not can_craft(recipe_id, crop_stock, farm_herbs):
		return farm_herbs
	for kind in recipe(recipe_id)["ingredients"]:
		var need := int(recipe(recipe_id)["ingredients"][kind])
		if kind == "herb":
			farm_herbs -= need
			need = 0
		if need > 0:
			crop_stock[kind] = int(crop_stock.get(kind, 0)) - need
	return farm_herbs

static func ingredients_text(recipe_id: String) -> String:
	var parts: Array[String] = []
	if int(recipe(recipe_id).get("fish", 0)) > 0:
		parts.append("%d fish (any tier, koi never cooks)"
			% int(recipe(recipe_id)["fish"]))
	const PRETTY := {
		"grilled_fish_grey": "grilled grey fish",
		"grilled_fish_green": "grilled green fish",
		"grilled_fish_blue": "grilled blue fish"}
	for kind in recipe(recipe_id).get("ingredients", {}):
		var need := int(
			recipe(recipe_id)["ingredients"][kind])
		# One name (Micheal 2026-12-21): herb/herbs,
		# never grasses.
		var label := ("herb" if need == 1
			else "herbs") if kind == "herb" \
			else str(PRETTY.get(kind,
				str(kind).replace("_", " ")))
		parts.append("%d %s" % [need, label])
	if ember_cost(recipe_id) > 0:
		parts.append("%d embers" % ember_cost(recipe_id))
	return ", ".join(parts)

## Synergy fires when the class archetype tag or the
## kept relic tag matches the recipe tag.
static func synergy_fires(recipe_id: String,
		class_tag: String, kept_relic_tag: String) -> bool:
	var tag := str(recipe(recipe_id).get("tag", ""))
	return tag != "" and (tag == class_tag
		or tag == kept_relic_tag)

static func effect(recipe_id: String,
		synergy: bool = false, affixes: Array = []) -> Dictionary:
	var e: Dictionary = recipe(recipe_id).get("effect", {})
	var mult := SYNERGY_EFFECT_MULT if synergy else 1.0
	var out := {"damage": float(e.get("damage", 0.0)) * mult,
		"heal": float(e.get("heal", 0.0)) * mult,
		"haste": float(e.get("haste", 0.0)) * mult}
	for a in affixes:
		for key in out:
			out[key] = float(out[key]) + float(a.get(key, 0.0))
	return out

static func duration_sec(synergy: bool = false,
		recipe_id: String = "") -> int:
	var base := ELIXIR_DURATION_SEC \
		if str(recipe(recipe_id).get("kind", "")) == "elixir" \
		else BASE_DURATION_SEC
	return int(base
		* (SYNERGY_DURATION_MULT if synergy else 1.0))

## Succinct menu row (Micheal 2026-12-20 09:10 EST):
## what you are making, no owned-ingredient counts.
## Grey/lit coloring says whether you can make it.
static func menu_text(recipe_id: String) -> String:
	var r := recipe(recipe_id)
	if r.is_empty():
		return "no recipe"
	var bits: Array[String] = []
	var e := effect(recipe_id)
	if float(e["damage"]) > 0.0:
		bits.append("+%d%% damage" % roundi(float(e["damage"]) * 100.0))
	if float(e["heal"]) > 0.0:
		bits.append("+%d%% healing" % roundi(float(e["heal"]) * 100.0))
	if float(e["haste"]) > 0.0:
		bits.append("+%d%% haste" % roundi(float(e["haste"]) * 100.0))
	if recipe_id == "fishing_meal":
		bits.append("bites quicker, better fish")
	var tier_bit := ""
	if str(r.get("kind", "")) == "elixir":
		tier_bit = " (%s, %d ember%s)" % [
			str(r.get("tier", "common")),
			ember_cost(recipe_id),
			"s" if ember_cost(recipe_id) != 1 else ""]
	return "%s %s%s — %s %s · %d min [%s]" % [
		str(r["icon"]), str(r["title"]), tier_bit,
		str(r["blurb"]),
		", ".join(bits), duration_sec(false, recipe_id) / 60,
		str(r["tag"])]

static func describe(recipe_id: String,
		synergy: bool = false, item: Dictionary = {}) -> String:
	var r := recipe(recipe_id)
	if r.is_empty():
		return "no recipe"
	var e := effect(recipe_id, synergy, item.get("affixes", []))
	var bits: Array[String] = []
	if float(e["damage"]) > 0.0:
		bits.append("+%d%% damage" % roundi(float(e["damage"]) * 100.0))
	if float(e["heal"]) > 0.0:
		bits.append("+%d%% healing" % roundi(float(e["heal"]) * 100.0))
	if float(e["haste"]) > 0.0:
		bits.append("+%d%% haste" % roundi(float(e["haste"]) * 100.0))
	if recipe_id == "fishing_meal":
		bits.append("fishing: bites quicker, better fish")
	return "%s %s %s: %s, %d min%s" % [str(r["icon"]),
		item_label(item) if not item.is_empty() else "Grey",
		str(r["title"]), ", ".join(bits),
		duration_sec(synergy, recipe_id) / 60,
		" (synergy!)" if synergy else ""]
