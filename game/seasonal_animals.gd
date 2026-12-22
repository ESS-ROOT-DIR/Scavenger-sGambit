extends RefCounted
## Seasonal animals as pure data + helpers. Certain animals only
## appear in certain seasons, drop meats and reagents, and feed
## cooking and alchemy uses.
##
## Wired 2026-12-18: main.gd spawns spawn_plan for the live
## season, creature.gd carries the seasonal kinds, player kills
## roll reagent_drops_for, and USES craft into bag consumables
## whose act buffs main.gd applies. Shipped hide law and the
## generic meat baseline stay in main.gd; drops_for below is
## the old design baseline kept for its pin, never the death
## path (it would overpay hide).

const SeasonClock := preload("res://game/season_clock.gd")
const ActGating := preload("res://game/act_gating.gd")

const SEASONS := ["spring", "summer", "autumn", "winter"]
## Shipped spawn plan base counts (main.gd _spawn_creatures);
## beast scales +act. Turret/raiders are not animals, excluded.
const SHIPPED_PLAN := {"bat": 5, "rat": 8, "rabbit": 6, "beast": 2}
const SHIPPED_DROP := {"hide": 1, "meat": 1, "shards": 2}

## Animal table. skin must be an existing toolbox skin name from
## creature SPECS (critter/beast/bat). seasons = spawn weight
## multiplier per season, 0 = absent that season. drops beyond
## the shipped hide+meat baseline; chance is per kill.
const ANIMALS := {
	"rabbit": {"title": "Rabbit", "skin": "critter", "hp": 12.0,
		"seasons": {"spring": 1.6, "summer": 1.2, "autumn": 1.0, "winter": 0.5},
		"drops": [{"item": "rabbit_foot", "chance": 0.08, "count": 1}]},
	"rat": {"title": "Rat", "skin": "critter", "hp": 30.0,
		"seasons": {"spring": 1.0, "summer": 1.1, "autumn": 1.3, "winter": 0.9},
		"drops": [{"item": "sinew", "chance": 0.25, "count": 1},
			{"item": "rat_poison", "chance": 0.5, "count": 1}]},
	"bat": {"title": "Bat", "skin": "bat", "hp": 25.0,
		"seasons": {"spring": 1.0, "summer": 1.4, "autumn": 1.2, "winter": 0.3},
		"drops": [{"item": "bat_wing", "chance": 0.4, "count": 1},
			{"item": "guano", "chance": 0.2, "count": 1}]},
	"beast": {"title": "Beast", "skin": "beast", "hp": 160.0,
		"seasons": {"spring": 0.9, "summer": 1.0, "autumn": 1.2, "winter": 1.1},
		"drops": [{"item": "tallow", "chance": 0.6, "count": 1},
			{"item": "meat", "chance": 1.0, "count": 1}]},
	# Seasonal-only animals: one signature per season.
	"fawn": {"title": "Fawn", "skin": "critter", "hp": 20.0,
		"seasons": {"spring": 1.0, "summer": 0.0, "autumn": 0.0, "winter": 0.0},
		"drops": [{"item": "venison", "chance": 1.0, "count": 1},
			{"item": "sinew", "chance": 0.3, "count": 1}]},
	"boar": {"title": "Boar", "skin": "beast", "hp": 110.0,
		"seasons": {"spring": 0.0, "summer": 1.0, "autumn": 0.4, "winter": 0.0},
		"drops": [{"item": "boar_meat", "chance": 1.0, "count": 2},
			{"item": "tallow", "chance": 0.5, "count": 1},
			{"item": "tusk", "chance": 0.35, "count": 1}]},
	"stag": {"title": "Stag", "skin": "beast", "hp": 90.0,
		"seasons": {"spring": 0.0, "summer": 0.0, "autumn": 1.0, "winter": 0.2},
		"drops": [{"item": "venison", "chance": 1.0, "count": 2},
			{"item": "antler", "chance": 0.7, "count": 1}]},
	"wolf": {"title": "Wolf", "skin": "beast", "hp": 80.0,
		"seasons": {"spring": 0.0, "summer": 0.0, "autumn": 0.3, "winter": 1.0},
		"drops": [{"item": "wolf_pelt", "chance": 0.8, "count": 1},
			{"item": "fang", "chance": 0.4, "count": 1}]},
}
const SEASONAL_ONLY := ["fawn", "boar", "stag", "wolf"]
const REAGENT_ITEMS := ["rabbit_foot", "sinew", "bat_wing", "guano",
	"tallow", "venison", "boar_meat", "tusk", "antler",
	"wolf_pelt", "fang", "rat_poison"]
const CRAFTED_ITEMS := ["cooked_venison", "boar_feast",
	"tallow_candle", "bat_wing_elixir", "rabbit_foot_charm",
	"antler_tonic", "wolf_pelt_cloak", "guano_fertilizer",
	"sinew_bowstring", "tusk_dagger", "fang_amulet",
	"venom_elixir"]
const ITEM_TITLES := {
	"rabbit_foot": "Rabbit Foot", "sinew": "Sinew",
	"bat_wing": "Bat Wing", "guano": "Guano", "tallow": "Tallow",
	"venison": "Venison", "boar_meat": "Boar Meat", "tusk": "Tusk",
	"antler": "Antler", "wolf_pelt": "Wolf Pelt", "fang": "Fang",
	"rat_poison": "Rat Poison",
	"cooked_venison": "Cooked Venison", "boar_feast": "Boar Feast",
	"tallow_candle": "Tallow Candle",
	"bat_wing_elixir": "Bat Wing Elixir",
	"rabbit_foot_charm": "Rabbit Foot Charm",
	"antler_tonic": "Antler Tonic",
	"wolf_pelt_cloak": "Wolf Pelt Cloak",
	"guano_fertilizer": "Guano Fertilizer",
	"sinew_bowstring": "Sinew Bowstring",
	"tusk_dagger": "Tusk Dagger", "fang_amulet": "Fang Amulet",
	"venom_elixir": "Venom Elixir",
}
## Act-buff caps: stacking uses is real but bounded, so a bag
## full of charms never becomes infinite damage.
const BUFF_CAPS := {"damage": 0.25, "speed": 0.25,
	"dash_cd": -0.40, "shard_find": 0.30, "max_hp": 0.20,
	"sight": 0.50, "cold_resist": 0.75}
const EXISTING_ITEMS := ["wood", "stone", "iron_ore", "herb", "rope",
	"hide", "bandage", "meat", "cooked_meat"]

## Cooking and alchemy uses: Backpack recipes craft these into
## bag consumables; using one applies its effect for the act
## (guano fertilizer banks farm fertilizer instead). Percent
## numbers in the existing meal-affix style.
const USES := {
	"cooked_venison": {"kind": "cooking", "title": "Cooked Venison",
		"inputs": {"venison": 1, "wood": 1},
		"effect": {"heal_pct": 35, "speed_pct": 10}},
	"boar_feast": {"kind": "cooking", "title": "Boar Feast",
		"inputs": {"boar_meat": 2, "herb": 1, "wood": 1},
		"effect": {"heal_pct": 50, "damage_pct": 12}},
	"tallow_candle": {"kind": "cooking", "title": "Tallow Candle",
		"inputs": {"tallow": 1, "rope": 1},
		"effect": {"sight_pct": 25}},
	"bat_wing_elixir": {"kind": "alchemy", "title": "Bat Wing Elixir",
		"inputs": {"bat_wing": 1, "herb": 2},
		"effect": {"dash_cd_pct": -20, "speed_pct": 8}},
	"rabbit_foot_charm": {"kind": "alchemy", "title": "Rabbit Foot Charm",
		"inputs": {"rabbit_foot": 1, "rope": 1},
		"effect": {"shard_find_pct": 15}},
	"antler_tonic": {"kind": "alchemy", "title": "Antler Tonic",
		"inputs": {"antler": 1, "herb": 1},
		"effect": {"max_hp_pct": 10}},
	"wolf_pelt_cloak": {"kind": "alchemy", "title": "Wolf Pelt Cloak",
		"inputs": {"wolf_pelt": 2, "sinew": 1},
		"effect": {"cold_resist_pct": 50, "sight_pct": 10}},
	"guano_fertilizer": {"kind": "alchemy", "title": "Guano Fertilizer",
		"inputs": {"guano": 1},
		"effect": {"growth_pct": 50}},
	"sinew_bowstring": {"kind": "alchemy", "title": "Sinew Bowstring",
		"inputs": {"sinew": 2, "wood": 1},
		"effect": {"damage_pct": 8}},
	"tusk_dagger": {"kind": "alchemy", "title": "Tusk Dagger",
		"inputs": {"tusk": 1, "wood": 1, "rope": 1},
		"effect": {"damage_pct": 10}},
	"fang_amulet": {"kind": "alchemy", "title": "Fang Amulet",
		"inputs": {"fang": 1, "iron_ore": 1},
		"effect": {"fight_pct": 10}},
	# Rat poison's use: brewed venom, +10% damage this act
	# through the same capped reagent buff fold as every
	# other use (damage cap in BUFF_CAPS).
	"venom_elixir": {"kind": "alchemy", "title": "Venom Elixir",
		"inputs": {"rat_poison": 1},
		"effect": {"damage_pct": 10}},
}

static func season_weight(kind: String, season: String) -> float:
	if not ANIMALS.has(kind):
		return 0.0
	return float(ANIMALS[kind]["seasons"].get(season, 0.0))

static func present_in(kind: String, season: String) -> bool:
	return season_weight(kind, season) > 0.0

## Animals present in a season, seasonal signature first.
static func animals_for_season(season: String) -> Array:
	var out: Array = []
	for kind in SEASONAL_ONLY:
		if present_in(kind, season):
			out.append(kind)
	for kind in ANIMALS:
		if kind not in SEASONAL_ONLY and present_in(kind, season):
			out.append(kind)
	return out

## Spawn counts for a season: shipped plan scaled by seasonal
## weight (rounded, min 0), seasonal-only at base 3 scaled.
## Beast keeps its shipped +act scaling via act param.
static func spawn_plan(season: String, act: int = 0,
		rng: RandomNumberGenerator = null) -> Dictionary:
	var plan := {}
	for kind in ANIMALS:
		var base := float(SHIPPED_PLAN.get(kind, 3))
		if kind == "beast":
			base += float(act)
		var count := int(round(base * season_weight(kind, season)))
		if count > 0:
			plan[kind] = count
	# Act gating (Micheal 2026-12-19): Act 1 no beasts,
	# deer/rats Act 3, boar Act 4, wolves in packs nemesis
	# only, wild bats floor five every act (+5 nemesis).
	# rng rides in so the wolf pack actually rolls
	# its range; null pinned it at the minimum.
	return ActGating.gate_spawn_plan(plan, act, rng)

## Deterministic drops for a kill: shipped baseline always,
## reagent rolls seeded by (seed, kind) so a kill is replayable.
static func drops_for(kind: String, seed_value: int) -> Dictionary:
	var out := {"hide": 1, "meat": 1, "shards": 2}
	if not ANIMALS.has(kind):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ hash(kind)
	for drop in ANIMALS[kind]["drops"]:
		if rng.randf() < float(drop["chance"]):
			out[drop["item"]] = int(out.get(drop["item"], 0)) + int(drop["count"])
	return out

## Uses consuming an item, for tooltips and recipe discovery.
static func uses_for(item: String) -> Array:
	var out: Array = []
	for use_id in USES:
		if USES[use_id]["inputs"].has(item):
			out.append(use_id)
	return out

static func season_at(unix_sec: int) -> String:
	return SeasonClock.season_of(unix_sec)

## Reagent-only drops for the shipped death path: no hide, no
## generic meat, no shards (main.gd owns those laws). Venison
## and boar meat ride here and replace generic meat there.
static func reagent_drops_for(kind: String, seed_value: int) -> Dictionary:
	var out := {}
	if not ANIMALS.has(kind):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ hash(kind)
	for drop in ANIMALS[kind]["drops"]:
		var item := str(drop["item"])
		if item == "meat":
			continue
		if rng.randf() < float(drop["chance"]):
			out[item] = int(out.get(item, 0)) + int(drop["count"])
	return out

static func title_for(item: String) -> String:
	return str(ITEM_TITLES.get(item, item))

## One use effect as fractions main.gd can apply directly.
## fight_pct is damage; cold_resist cuts cold (frost) slow
## amount on the player, capped in BUFF_CAPS.
static func effect_for(use_id: String) -> Dictionary:
	var raw: Dictionary = USES.get(use_id, {}).get("effect", {})
	return {
		"heal": float(raw.get("heal_pct", 0)) / 100.0,
		"damage": (float(raw.get("damage_pct", 0))
			+ float(raw.get("fight_pct", 0))) / 100.0,
		"speed": float(raw.get("speed_pct", 0)) / 100.0,
		"dash_cd": float(raw.get("dash_cd_pct", 0)) / 100.0,
		"shard_find": float(raw.get("shard_find_pct", 0)) / 100.0,
		"max_hp": float(raw.get("max_hp_pct", 0)) / 100.0,
		"sight": float(raw.get("sight_pct", 0)) / 100.0,
		"cold_resist": float(raw.get("cold_resist_pct", 0)) / 100.0,
		"fertilizer": 1 if raw.has("growth_pct") else 0,
	}

## Merge one use into the act buffs, capped per BUFF_CAPS.
static func merge_buffs(current: Dictionary, use_id: String) -> Dictionary:
	var out := current.duplicate()
	var effect := effect_for(use_id)
	for key in BUFF_CAPS:
		var cap := float(BUFF_CAPS[key])
		var merged := float(out.get(key, 0.0)) + float(effect[key])
		out[key] = maxf(merged, cap) if cap < 0.0 else minf(merged, cap)
	return out

static func empty_buffs() -> Dictionary:
	var out := {}
	for key in BUFF_CAPS:
		out[key] = 0.0
	return out
