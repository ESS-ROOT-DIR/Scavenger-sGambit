extends RefCounted
## Crop, cooking, and alchemy progression. Pure logic, no nodes,
## no meta writes: callers own state and persistence.
##
## Design law (Micheal, via schema): plant on a weekly rhythm,
## crops NEVER sour or rot, harvest when you get there. A crop
## left standing a month is still a full harvest; patience past
## ready only adds a small capped bonus, never a penalty.
## Seed rarity lineage: harvested seeds carry generation and can
## climb rarity, so a line you tend gets better over weeks.

const PlotStages := preload("res://game/plot_stage_visuals.gd")
const HOUR := 3600
const DAY := 24 * HOUR
const WEEK := 7 * DAY

const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
## Yield and potency multiplier per rarity tier.
const RARITY_MULT := [1.0, 1.35, 1.8, 2.5, 3.6]
## Chance a returned seed climbs one rarity tier, by parent
## tier, halved 2026-12-20 07:44 (rarer crops halved).
## Legendary lines hold their tier; they never fall.
const UPGRADE_CHANCE := [0.11, 0.08, 0.055, 0.035, 0.0]
## Patience bonus halved 2026-12-20 07:44: +2% yield per
## full day past ready, cap +20%.
const PATIENCE_PER_DAY := 0.02
const PATIENCE_CAP := 0.20

## Six crops, same kinds as farm_visuals palettes.
## Base yields and seed returns halved 2026-12-20 07:44;
## fractional seed return rolls its fraction in harvest.
## favored_season matches season_clock names; it never
## changes the clock. Crop clock law (Micheal
## 2026-12-19): exactly 24 hours for every crop and
## season, one source in plot_stage_visuals
## HALF_GROW_SECONDS. No per-crop grow_hours here.
const CROPS := {
	"herb": {"display": "Herb", "base_yield": 1.0,
		"favored_season": "spring", "seed_return": 1.0,
		"cooking": "seasoning for any meal",
		"alchemy": "battle elixir base"},
	"swift_mint": {"display": "Swift Mint",
		"base_yield": 1.0, "favored_season": "spring", "seed_return": 1.0,
		"cooking": "haste tea", "alchemy": "haste draught"},
	"frost_mint": {"display": "Frost Mint",
		"base_yield": 1.5, "favored_season": "winter", "seed_return": 1.0,
		"cooking": "cooling stew", "alchemy": "frost ward potion"},
	"gold_wheat": {"display": "Gold Wheat",
		"base_yield": 2.0, "favored_season": "summer", "seed_return": 1.5,
		"cooking": "golden loaf, meal value up",
		"alchemy": "fortune tincture"},
	"ember_pepper": {"display": "Ember Pepper",
		"base_yield": 1.5, "favored_season": "summer", "seed_return": 1.0,
		"cooking": "ember stew, damage meal",
		"alchemy": "fire elixir"},
	"shadow_cap": {"display": "Shadow Cap",
		"base_yield": 1.5, "favored_season": "autumn", "seed_return": 0.5,
		"cooking": "shadow broth, stealth meal",
		"alchemy": "rogue poison, damage over time"},
}

## Recipes: legacy affix-source table (meal_affix_roll
## reads station + primary ingredient). Recipe truth is
## farm_recipes.gd / foods.gd; shared ids below carry the
## same ingredients as farm_recipes (round 103, Claude
## found Herb Meal disagreeing). Do not craft from here.
const RECIPES := {
	"herb_meal": {"station": "cooking", "display": "Herb Meal",
		"ingredients": {"herb": 2, "gold_wheat": 1,
			"berry": 1},
		"effect": {"meal_value": 2}},
	"haste_tea": {"station": "cooking", "display": "Haste Tea",
		"ingredients": {"swift_mint": 2},
		"effect": {"haste": 0.10, "duration_acts": 1}},
	"ember_stew": {"station": "cooking", "display": "Ember Stew",
		"ingredients": {"ember_pepper": 2, "gold_wheat": 1},
		"effect": {"damage": 0.12, "duration_acts": 1}},
	"shadow_broth": {"station": "alchemy", "display": "Shadow Broth",
		"ingredients": {"shadow_cap": 2,
			"swift_mint": 1, "spice": 1},
		"effect": {"stealth": 0.25, "duration_acts": 1}},
	"battle_elixir": {"station": "alchemy", "display": "Battle Elixir",
		"ingredients": {"herb": 3},
		"effect": {"damage": 0.10, "haste": 0.10}},
	"frost_ward": {"station": "alchemy", "display": "Frost Ward",
		"ingredients": {"frost_mint": 2,
			"shadow_cap": 2, "spice": 1},
		"effect": {"ward": 0.30}},
	"fire_elixir": {"station": "alchemy", "display": "Fire Elixir",
		"ingredients": {"ember_pepper": 2,
			"shadow_cap": 1, "spice": 1},
		"effect": {"burn_dps": 6}},
	"rogue_poison": {"station": "alchemy", "display": "Rogue Poison",
		"ingredients": {"shadow_cap": 2, "swift_mint": 1},
		"effect": {"poison_dps": 8}},
	"fortune_tincture": {"station": "alchemy",
		"display": "Fortune Tincture",
		"ingredients": {"gold_wheat": 3},
		"effect": {"shard_bonus": 0.15}},
}

static func crop_kinds() -> Array:
	return CROPS.keys()

static func crop(kind: String) -> Dictionary:
	return CROPS.get(kind, {})

static func rarity_tier(rarity: String) -> int:
	var tier := RARITIES.find(rarity)
	return tier if tier >= 0 else 0

static func rarity_name(tier: int) -> String:
	return RARITIES[clampi(tier, 0, RARITIES.size() - 1)]

## A seed: {kind, rarity, generation}. Generation 0 is found or
## bought seed; harvested seed is generation + 1.
static func make_seed(kind: String, rarity: String = "common",
		generation: int = 0) -> Dictionary:
	if kind not in CROPS:
		kind = "herb"
	return {"kind": kind, "rarity": rarity_name(rarity_tier(rarity)),
		"generation": maxi(0, generation)}

## Seconds from planting to ready: exactly 24 hours
## for every crop and season (Micheal 2026-12-19),
## single-sourced from plot_stage_visuals. Season and
## kind never move it.
static func grow_seconds(_kind: String,
		_season: String = "") -> int:
	return PlotStages.HALF_GROW_SECONDS

## Growth state at a moment. progress caps at 1 and stays there:
## ready forever, no souring, no rot, however late the harvest.
static func growth(kind: String, planted_at: int, now: int,
		season: String = "") -> Dictionary:
	var span := grow_seconds(kind, season)
	var elapsed := maxi(0, now - planted_at)
	var progress := clampf(float(elapsed) / float(span), 0.0, 1.0)
	var ready := elapsed >= span
	var patience_days := 0
	if ready:
		patience_days = (elapsed - span) / DAY
	return {"progress": progress, "ready": ready,
		"stage": int(progress * 4.0) if not ready else 4,
		"ready_at": planted_at + span,
		"patience_days": patience_days,
		"patience_bonus": minf(PATIENCE_CAP,
			float(patience_days) * PATIENCE_PER_DAY)}

## Weekly rhythm helper: the next weekly plant moment at or after
## now, anchored to a weekday (0 Sunday .. 6 Saturday, Friday=5).
## Unix epoch was a Thursday; day index math only, no timezone.
static func next_plant_moment(now: int, weekday: int = 5) -> int:
	var day_index := now / DAY
	var today_weekday := (day_index + 4) % 7
	var delta := (weekday - today_weekday + 7) % 7
	var candidate := (day_index + delta) * DAY
	if candidate < now:
		candidate += WEEK
	return candidate

## Harvest a ready crop. Returns {} plainly if not ready yet.
## Deterministic when rng_seed is given: same seed line, same
## roll, every time. Yield scales with rarity and patience.
## Returned seeds carry the lineage forward a generation, each
## with a chance to climb one rarity tier, never to fall.
static func harvest(seed: Dictionary, planted_at: int, now: int,
		season: String = "", rng_seed: int = 0,
		fertilized: bool = false) -> Dictionary:
	var kind := str(seed.get("kind", "herb"))
	if kind not in CROPS:
		kind = "herb"
	var state := growth(kind, planted_at, now, season)
	if not state["ready"]:
		return {}
	var tier := rarity_tier(str(seed.get("rarity", "common")))
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed if rng_seed != 0 else planted_at * 31 + tier
	# 1-3 all crops, 0-2 seeds all, fertilized
	# doubles output (Micheal 2026-12-21 06:03 EST).
	# Weather/season growth effects intact: clock only.
	var amount := rng.randi_range(1, 3)
	var seed_count := rng.randi_range(0, 2)
	if fertilized:
		amount *= 2
		seed_count *= 2
	var seeds: Array = []
	for i in seed_count:
		var child_tier := tier
		if rng.randf() < UPGRADE_CHANCE[tier]:
			child_tier = mini(tier + 1, RARITIES.size() - 1)
		seeds.append(make_seed(kind, rarity_name(child_tier),
			int(seed.get("generation", 0)) + 1))
	return {"kind": kind, "amount": amount, "rarity": rarity_name(tier),
		"patience_bonus": state["patience_bonus"], "seeds": seeds}

## What is missing to craft, {} when craftable. Unknown recipe
## reports itself missing, plainly.
static func missing(recipe_id: String, inventory: Dictionary) -> Dictionary:
	if recipe_id not in RECIPES:
		return {"recipe": recipe_id}
	var out := {}
	var ingredients: Dictionary = RECIPES[recipe_id]["ingredients"]
	for kind in ingredients:
		var short := int(ingredients[kind]) - int(inventory.get(kind, 0))
		if short > 0:
			out[kind] = short
	return out

## Craft if possible. Pure: input inventory is not mutated.
## Returns {ok, inventory, product} or {ok=false, missing}.
## Potency scales with the best ingredient rarity supplied in
## rarities ({kind: rarity}); common when unspecified.
static func craft(recipe_id: String, inventory: Dictionary,
		rarities: Dictionary = {}) -> Dictionary:
	var short := missing(recipe_id, inventory)
	if not short.is_empty():
		return {"ok": false, "missing": short}
	var recipe: Dictionary = RECIPES[recipe_id]
	var next := inventory.duplicate()
	var best_tier := 0
	var ingredients: Dictionary = recipe["ingredients"]
	for kind in ingredients:
		next[kind] = int(next.get(kind, 0)) - int(ingredients[kind])
		best_tier = maxi(best_tier,
			rarity_tier(str(rarities.get(kind, "common"))))
	var effect := {}
	var base_effect: Dictionary = recipe["effect"]
	for key in base_effect:
		var value: Variant = base_effect[key]
		if value is float:
			effect[key] = snappedf(value * RARITY_MULT[best_tier], 0.001)
		elif value is int and key != "duration_acts" and key != "meal_value":
			effect[key] = int(round(float(value) * RARITY_MULT[best_tier]))
		else:
			effect[key] = value
	return {"ok": true, "inventory": next,
		"product": {"id": recipe_id, "station": recipe["station"],
			"display": recipe["display"],
			"rarity": rarity_name(best_tier), "effect": effect}}

static func recipes_for(station: String) -> Array:
	var out: Array = []
	for recipe_id in RECIPES:
		if RECIPES[recipe_id]["station"] == station:
			out.append(recipe_id)
	return out
