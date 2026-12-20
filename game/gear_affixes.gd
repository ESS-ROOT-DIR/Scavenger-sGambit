extends RefCounted
## Gear/relic affixes (Micheal 2026-12-19). DIFFERENT from
## food affixes (game/farm_recipes.gd, game/affixes.gd):
## food affixes are meal titles; these ride relics and
## permanent legendary gear.
##
## Rarity ladder, luck/grind: grey is the plain relic most
## rolls land on, green (uncommon) earns ONE defense affix
## pick, purple earns ONE offense affix, legendary earns
## exactly ONE build-changing synergy affix. Green always
## defense, purple always offense, legendary always synergy,
## never mixed, never two.
##
## Pure module: data in, affix dict out. Effects use the
## same stat keys _effect() consumers already read, so an
## affix is real numbers in the build, not display text.

const RARITIES := ["grey", "green", "purple", "legendary"]
const RARITY_TITLES := {"grey": "Grey", "green": "Uncommon",
	"purple": "Purple", "legendary": "Legendary"}
const RARITY_COLORS := {"grey": "9a9a9a", "green": "3ddc5a",
	"purple": "b45cff", "legendary": "ffb02e"}
## Shaping odds (flagged for Micheal): grey-heavy grind.
## Luck (0..1) shifts weight off grey onto the rest.
const BASE_WEIGHTS := {"grey": 55.0, "green": 27.0,
	"purple": 13.0, "legendary": 5.0}

## Green = defense only.
const DEFENSE := {
	"of_the_bulwark": {"title": "of the Bulwark",
		"effects": {"armor": 2.0}},
	"of_the_hearth": {"title": "of the Hearth",
		"effects": {"max_health": 20.0}},
	"of_the_ward": {"title": "of the Ward",
		"effects": {"shield": 15.0}},
	"of_the_elusive": {"title": "of the Elusive",
		"effects": {"elusive_bonus": 0.05}},
}
## Purple = offense only.
const OFFENSE := {
	"of_ruin": {"title": "of Ruin",
		"effects": {"damage": 0.10}},
	"of_the_keen_eye": {"title": "of the Keen Eye",
		"effects": {"crit_chance": 0.05}},
	"of_swiftness": {"title": "of Swiftness",
		"effects": {"move_speed": 0.06}},
	"of_the_executioner": {"title": "of the Executioner",
		"effects": {"crit_mult": 0.25}},
}
## Legendary = one build-changing synergy affix. Each one
## bends a whole tag line (storm/auto/dash/blood/crit):
## owning it counts as synergy tier pressure plus a stat
## that changes how the build plays, not a flat drip.
const SYNERGY := {
	"stormheart": {"title": "Stormheart", "tag": "storm",
		"effects": {"damage": 0.12, "projectile_speed": 0.20}},
	"clockwork_heart": {"title": "Clockwork Heart",
		"tag": "auto",
		"effects": {"damage": 0.10, "max_health": 15.0}},
	# Windstep rides its own key, not dash_cooldown: the
	# nimble/gear dash_cooldown exclusion (Atlas, Artemis,
	# Lilith) must not make a legendary affix dead on
	# three classes. Windstep cuts every dash, normal
	# dash included, whoever wears it.
	"windstep": {"title": "Windstep", "tag": "dash",
		"effects": {"move_speed": 0.10, "windstep_dash_cd": -0.20}},
	"bloodbound": {"title": "Bloodbound", "tag": "blood",
		"effects": {"max_health": 30.0, "heal_mult": 0.25}},
	"deadeye_crown": {"title": "Deadeye Crown", "tag": "crit",
		"effects": {"crit_chance": 0.08, "crit_mult": 0.40}},
}

static func pool_for(rarity: String) -> Dictionary:
	match rarity:
		"green": return DEFENSE
		"purple": return OFFENSE
		"legendary": return SYNERGY
	return {}

static func kind_for(rarity: String) -> String:
	match rarity:
		"green": return "defense"
		"purple": return "offense"
		"legendary": return "synergy"
	return "none"

## Luck/grind roll: luck 0 is the base table, luck 1 moves
## up to 20 weight off grey onto green/purple/legendary.
static func roll_rarity(rng: RandomNumberGenerator,
		luck: float = 0.0) -> String:
	var shift := clampf(luck, 0.0, 1.0) * 20.0
	var weights := {"grey": BASE_WEIGHTS["grey"] - shift,
		"green": BASE_WEIGHTS["green"] + shift * 0.5,
		"purple": BASE_WEIGHTS["purple"] + shift * 0.3,
		"legendary": BASE_WEIGHTS["legendary"] + shift * 0.2}
	var total := 0.0
	for rarity in RARITIES:
		total += float(weights[rarity])
	var pick := rng.randf() * total
	for rarity in RARITIES:
		pick -= float(weights[rarity])
		if pick < 0.0:
			return rarity
	return "grey"

## One affix for a rarity, or the empty grey affix. The
## uncommon (green) affix is a PICK: roll_affix_options
## offers choices and pick_affix validates the choice
## against the pool, so a tampered pick cannot invent one.
static func roll_affix(rng: RandomNumberGenerator,
		rarity: String) -> Dictionary:
	var pool := pool_for(rarity)
	if pool.is_empty():
		return {"rarity": "grey", "affix_id": "",
			"title": "", "kind": "none", "tag": "",
			"effects": {}}
	var ids: Array = pool.keys()
	ids.sort()
	return affix_of(rarity, str(ids[rng.randi_range(
		0, ids.size() - 1)]))

static func roll_affix_options(rng: RandomNumberGenerator,
		rarity: String, count: int = 3) -> Array:
	var pool := pool_for(rarity)
	var ids: Array = pool.keys()
	ids.sort()
	var out: Array = []
	while out.size() < mini(count, ids.size()):
		var id := str(ids[rng.randi_range(0, ids.size() - 1)])
		if id not in out:
			out.append(id)
	return out

static func pick_affix(rarity: String,
		affix_id: String) -> Dictionary:
	if not pool_for(rarity).has(affix_id):
		return {"ok": false, "reason": "not_in_pool"}
	var affix := affix_of(rarity, affix_id)
	affix["ok"] = true
	return affix

static func affix_of(rarity: String,
		affix_id: String) -> Dictionary:
	var pool := pool_for(rarity)
	if not pool.has(affix_id):
		return {"rarity": "grey", "affix_id": "",
			"title": "", "kind": "none", "tag": "",
			"effects": {}}
	var row: Dictionary = pool[affix_id]
	return {"rarity": rarity, "affix_id": affix_id,
		"title": str(row["title"]), "kind": kind_for(rarity),
		"tag": str(row.get("tag", "")),
		"effects": (row["effects"] as Dictionary).duplicate()}

## Full roll: rarity by luck, then its one affix.
static func roll(rng: RandomNumberGenerator,
		luck: float = 0.0) -> Dictionary:
	return roll_affix(rng, roll_rarity(rng, luck))

## Sum affix effects into one stat dict for _effect folds.
static func effect_totals(affixes: Array) -> Dictionary:
	var totals := {}
	for affix in affixes:
		if not affix is Dictionary:
			continue
		var effects: Dictionary = affix.get("effects", {})
		for stat in effects:
			totals[stat] = float(totals.get(stat, 0.0)) \
				+ float(effects[stat])
	return totals

## Clean a stored affix: rarity/kind/title/effects rebuild
## from the table, a tampered save cannot invent stats.
static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return affix_of("grey", "")
	return affix_of(str(raw.get("rarity", "grey")),
		str(raw.get("affix_id", "")))

## Numbers for one affix, plain words: "+2 armor",
## "+12% damage". Choices are never blind.
static func effect_text(affix: Dictionary) -> String:
	var names := {"armor": "armor", "max_health": "max HP",
		"shield": "shield", "damage": "damage",
		"crit_chance": "crit chance", "crit_mult": "crit damage",
		"move_speed": "move speed", "heal_mult": "healing",
		"projectile_speed": "projectile speed",
		"elusive_bonus": "dodge", "dash_cooldown": "dash cooldown",
		"windstep_dash_cd": "dash cooldown",
		"slipstream_dash_cd": "dash cooldown"}
	var flat := ["armor", "max_health", "shield"]
	var bits: Array[String] = []
	var effects: Dictionary = affix.get("effects", {})
	var keys: Array = effects.keys()
	keys.sort()
	for key in keys:
		var value := float(effects[key])
		var name := str(names.get(str(key), str(key)))
		if str(key) in flat:
			bits.append("%+d %s" % [roundi(value), name])
		else:
			bits.append("%+d%% %s" % [
				roundi(value * 100.0), name])
	return ", ".join(bits)


static func label(affix: Dictionary) -> String:
	if str(affix.get("affix_id", "")) == "":
		return "Grey"
	var text := effect_text(affix)
	return "%s %s%s" % [str(RARITY_TITLES.get(
		str(affix.get("rarity", "grey")), "Grey")),
		str(affix.get("title", "")),
		" (%s)" % text if text != "" else ""]
