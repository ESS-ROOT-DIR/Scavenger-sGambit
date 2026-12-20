extends RefCounted
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
## Stateful rivals: the nine match names from rival_roster
## (Iris/Mara/Vex/Bram/Koda/Sable/Nyx/Jin/Sol) plus Orin, the
## farm neighbour who never enters matches. Cards opened from
## the scoreboard (game/rival_card.gd) read this state, so
## every match rival needs an entry here or their card has no
## disposition, friendship, or farm to show.
## Split (Micheal): exactly two neutrals, one friendly, one
## nemesis, the rest enemy. Ten names, 1/2/6/1.
const NAMES := ["Vex", "Mara", "Koda", "Iris", "Bram", "Sable",
	"Nyx", "Jin", "Sol", "Orin"]
const FRIENDLY := "friendly"
const NEUTRAL := "neutral"
const NEVER := "enemy"
const NEMESIS := "nemesis"
const KINDS := [FRIENDLY, NEUTRAL, NEVER, NEMESIS]
const SPLIT := {"friendly": 1, "neutral": 2, "enemy": 6, "nemesis": 1}
## Same cap law (Micheal 2026-12-20): every rival
## 1000 friendship, ten hearts, every disposition.
const FRIENDSHIP_CAP := 1000
const MAX_HEARTS := 10
## Neutral threshold: an enemy rival who reaches
## 1 heart (100 friendship) becomes neutral. They stop
## hunting the player and stop blocking the relic center.
## The nemesis never flips and never accepts gifts,
## but displays the same 0/1000, ten empty hearts.
const NEUTRAL_THRESHOLD := 100
const SALT := 48611
const TIERS := [[1000, "apex"], [800, "ally"], [600, "trade"], [400, "truce"], [200, "tint"], [0, "none"]]
const INT_KEYS := ["friendship", "betrayals", "grudge", "kills_by_player", "gifts_received", "quest_stage", "herbs", "potions", "meals", "plot_tier", "pond_tier", "shards_banked", "damage_to_player", "damage_from_player", "healing_done", "deaths",
	"kills_of_player", "acts", "farmed", "gold_earned",
	"shards_earned", "crops", "seeds_stock", "stock_gold",
	"stock_day", "interact_day"]
const BOOL_KEYS := ["furnace", "met", "discovered"]
## Sub-unit remainders for the damage/healing rows:
## bleed ticks round to zero per frame without them.
const CARRY_KEYS := ["carry_damage_to_player", "carry_damage_from_player", "carry_healing_done"]
static func assign(world_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 2654435761 + SALT
	var order: Array = NAMES.duplicate()
	for k in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var tmp: String = order[k]
		order[k] = order[j]
		order[j] = tmp
	var out := {}
	var idx := 0
	for kind in KINDS:
		for _n in int(SPLIT[kind]):
			out[order[idx]] = kind
			idx += 1
	return out
static func fresh(kind: String, sub_seed: int) -> Dictionary:
	return {"disposition": kind, "seed": sub_seed, "friendship": 0, "betrayals": 0, "grudge": 0, "kills_by_player": 0, "gifts_received": 0, "quest_stage": 0, "met": false, "discovered": false, "herbs": 0, "potions": 0, "meals": 0, "fish_stock": {}, "furnace": false, "plot_tier": 0, "pond_tier": 0, "shards_banked": 0, "crops": 0, "seeds_stock": 0, "stock_gold": 0, "stock_day": 0, "interact_day": 0, "damage_to_player": 0, "damage_from_player": 0, "healing_done": 0, "deaths": 0, "kills_of_player": 0, "acts": 0, "farmed": 0, "gold_earned": 0, "shards_earned": 0, "carry_damage_to_player": 0.0, "carry_damage_from_player": 0.0, "carry_healing_done": 0.0}
static func build(world_seed: int, saved: Variant) -> Dictionary:
	var kinds := assign(world_seed)
	var out := {}
	for i in NAMES.size():
		var name: String = NAMES[i]
		var e := fresh(str(kinds[name]), world_seed * 31 + i)
		if saved is Dictionary and saved.get(name) is Dictionary:
			var src: Dictionary = saved[name]
			# Disposition is weekly state, not a per-load seed
			# reroll: a saved friend/neutral (earned, betrayed,
			# or rolled) stands across reloads and match-seed
			# changes. Only an empty saved state (weekly
			# reset) rerolls the split. Tampered kinds fall
			# back to the seeded roll.
			if str(src.get("disposition", "")) in KINDS:
				e["disposition"] = str(src["disposition"])
			for key in INT_KEYS:
				e[key] = SaveClean.clamped_int(
					src.get(key, e[key]), 0, 999999999,
					int(e[key]))
			for key in CARRY_KEYS:
				var c: Variant = src.get(key, 0.0)
				e[key] = clampf(float(c), 0.0, 0.999) if typeof(c) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(c)) and not is_inf(float(c)) else 0.0
			for key in BOOL_KEYS:
				e[key] = bool(src.get(key, e[key])) \
					if typeof(src.get(key, e[key])) == TYPE_BOOL \
					else bool(e[key])
			e["fish_stock"] = SaveClean.count_map(
				src.get("fish_stock", {}))
		e["friendship"] = mini(int(e["friendship"]), cap_of(e))
		out[name] = e
	return out
## Weekly reroll carry (round twenty): disposition and
## friendship reroll, shards clear, everything else
## accumulates. Stats, rival farm stock, met/discovered,
## and gift count ride across by name. Grudge/betrayals
## are relationship state and reroll with friendship;
## shards_banked is shards and clears with them.
const LIFETIME_CARRY_KEYS := ["kills_by_player", "damage_to_player",
	"damage_from_player", "healing_done", "deaths",
	"kills_of_player", "acts", "farmed", "gold_earned",
	"shards_earned",
	"carry_damage_to_player", "carry_damage_from_player",
	"carry_healing_done", "gifts_received", "quest_stage",
	"met", "discovered", "herbs", "potions", "meals",
	"fish_stock", "furnace", "plot_tier", "pond_tier",
	"crops", "seeds_stock", "stock_gold", "stock_day",
	"interact_day"]
static func carry_lifetime(state: Dictionary,
		old: Dictionary) -> Dictionary:
	for name in state:
		if old.get(name) is Dictionary:
			for key in LIFETIME_CARRY_KEYS:
				if old[name].has(key):
					state[name][key] = old[name][key]
	return state
## Mirror law (Micheal 2026-12-19): before first prestige
## there is no named nemesis, the mirror is the nemesis.
## Demote any rolled nemesis to enemy so cards, mailbox
## and center-block never name a person as nemesis early.
static func demote_nemesis(state: Dictionary) -> Dictionary:
	for name in state:
		if str(state[name].get("disposition", "")) == NEMESIS:
			state[name]["disposition"] = NEVER
	return state

static func cap_of(_e: Dictionary) -> int:
	return FRIENDSHIP_CAP
static func add_friendship(e: Dictionary, amount: int) -> int:
	if amount <= 0:
		return 0
	if str(e["disposition"]) == NEMESIS:
		return 0
	var before := int(e["friendship"])
	e["friendship"] = mini(before + amount, cap_of(e))
	if str(e["disposition"]) == NEVER \
			and int(e["friendship"]) >= NEUTRAL_THRESHOLD:
		e["disposition"] = NEUTRAL
	return int(e["friendship"]) - before
## Betrayal drops one disposition step only. Same cap
## law: friendship and the 1000 cap never drop.
static func betray(e: Dictionary) -> void:
	e["betrayals"] = int(e["betrayals"]) + 1
	match str(e["disposition"]):
		FRIENDLY:
			e["disposition"] = NEUTRAL
		NEUTRAL:
			e["disposition"] = NEVER
	e["friendship"] = mini(int(e["friendship"]), cap_of(e))
static func hearts_of(e: Dictionary) -> int:
	return mini(10, int(e["friendship"]) / 100)
static func tier_of(e: Dictionary) -> String:
	for t in TIERS:
		if int(e["friendship"]) >= int(t[0]):
			return str(t[1])
	return "none"
