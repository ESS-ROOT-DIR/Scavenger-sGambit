extends RefCounted
## Act biome farm seeds (Micheal 2026-12-16): each act has its
## own farm seed additional to herb, by biome, gated through
## acts only, never difficulty. Difficulty brings affixes and
## better ones later. Act seeds are farmable like any seed and
## drop their crop plus occasional seeds on the farm.
## Farm plot herbs/resources wait until Act 3 (Micheal
## 2026-12-20): no seed drops before Act 3, seed kinds
## unlock from Act 3 reached. The herb node itself stays
## Act 1 crafting material, named in GAPS_ROUND31.
## Pure data/rolls; main and farm apply outcomes to meta.

## Act index 0..3 (meadow, ruin, wastes, sanctum) to seed kind.
## Existing farm kinds, biome-matched: swift mint meadow,
## shadow cap ruin dark, ember pepper ash wastes, frost mint
## sanctum snow. Herb drops in every act; gold wheat stays
## shop/farm stock, not an act drop.
const ACT_SEED := ["swift_mint", "shadow_cap", "ember_pepper",
	"frost_mint"]
const ACT_BIOME := ["meadow", "ruin", "wastes", "sanctum"]
const HERB_SEED_CHANCE := 0.25
const ACT_SEED_CHANCE := 0.20

static func seed_for_act(act: int) -> String:
	return ACT_SEED[clampi(act, 0, ACT_SEED.size() - 1)]

static func biome_for_act(act: int) -> String:
	return ACT_BIOME[clampi(act, 0, ACT_BIOME.size() - 1)]

## Act that gates a kind, 1-based to match meta.best_act
## (reaching act 2 sets best_act 2). Farm plot seeds
## unlock from Act 3 reached (Micheal 2026-12-20);
## frost mint keeps its Act 4 biome gate. Herb seed
## kind and gold wheat ride the same Act 3 farm gate
## for planting; herb material nodes are separate.
static func act_required(kind: String) -> int:
	var i := ACT_SEED.find(kind)
	if i >= 0:
		return maxi(3, i + 1)
	return 3 if kind == "herb" else 1

## Gate is acts reached only. Difficulty never unlocks a kind.
static func unlocked(kind: String, best_act: int) -> bool:
	return best_act >= act_required(kind)

## One match herb harvest: occasional herb seed, occasional
## act seed, Act 3 onward only (Micheal 2026-12-20 farm
## plot gate). Rolls are caller-supplied floats in [0,1).
static func drop_roll(act: int, herb_roll: float,
		act_roll: float) -> Dictionary:
	if act < 2:
		return {"herb_seed": 0,
			"act_kind": seed_for_act(act), "act_seed": 0}
	return {
		"herb_seed": 1 if herb_roll < HERB_SEED_CHANCE else 0,
		"act_kind": seed_for_act(act),
		"act_seed": 1 if act_roll < ACT_SEED_CHANCE else 0,
	}

## Difficulty brings affixes: higher difficulty, better affix
## tier odds on a dropped act seed. Tier 0 none, 1, 2 best.
## Kind availability above never reads difficulty.
## Rarer-seed odds halved 2026-12-20 07:44. Match seed
## chances stay per yield; vegetation yields halved, so
## seed drops halve with them, never quarter.
static func affix_tier(difficulty: int, roll: float) -> int:
	var odds: Array = [[0.0, 0.05], [0.025, 0.15], [0.075, 0.275],
		[0.15, 0.375]][clampi(difficulty, 0, 3)]
	if roll < float(odds[0]):
		return 2
	if roll < float(odds[1]):
		return 1
	return 0
