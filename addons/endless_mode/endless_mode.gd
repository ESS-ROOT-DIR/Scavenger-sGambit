extends RefCounted
## Endless mode rules (Micheal 2026-12-21 15:29-15:51
## EST): one act that never transitions, all animals
## and all rivals from the start, center relic and
## shrine, shard shop and gem sinks at the center,
## three turrets once unlocked, leave or die and keep
## what you got. Five days are like five acts: the
## morning after day five pays, then every five
## mornings after. Pure data and decisions; main.gd
## owns bodies, panels, and settlement.

## One Endless day is one act clock: 4:30.
const DAY_SECONDS := 270.0
## Center safe zone. Hard protection while the player
## stands inside and has not attacked from inside;
## attacking drops it for SAFE_DROP_SECONDS so the
## shrine is never a free firing step.
const SAFE_RADIUS := 10.0
const SAFE_EXPANDED_RADIUS := 14.0
const SAFE_DROP_SECONDS := 10.0
const SAFE_EXPAND_SECONDS := 60.0
## One enemy slot each morning may secretly be the
## nemesis (Micheal 2026-12-23): chance grades 1%
## day one to a 20% cap from day 21, one roll, one
## secret nemesis at a time. Random creator skin
## like every Endless rival, no announcement, no
## minimap tell.
const NEMESIS_CHANCE := 0.20
const NEMESIS_CHANCE_DAY_ONE := 0.01
const NEMESIS_HP_MULT := 1.6
const NEMESIS_DAMAGE_MULT := 1.3
const NEMESIS_RELIC_CAP := 5
const TURRET_COUNT := 3
const TURRET_RING_RADIUS := 7.5
## Morning ladder (Micheal): day 6 turrets forever,
## day 11 second brought meal, day 16 something cool
## and near-useless, day 21 fifth relic slot, day 26
## onward cosmetics and materials for the week.
const LADDER := {
	6: "turrets",
	11: "second_meal",
	16: "fireworks",
	21: "fifth_relic",
}
const COSMETIC_FIRST_MORNING := 26
const COSMETIC_STEP := 5
## Gem sinks: gems buy staying alive longer, never
## permanent match power. Shaping prices, Micheal's
## feel call. Turret rebuild rises per rebuild in a
## run so a rich bank still feels the siege.
const GEM_PRICES := {
	"shrine_heal": 25,
	"turret_repair": 20,
	"turret_rebuild_base": 40,
	"turret_rebuild_step": 20,
	"relic_reroll": 30,
	"respawn_delay": 35,
	"safe_expand": 30,
	"companion_revive": 25,
}
## Shard stock at the center shop: in-run staying
## power bought with the run currency.
const SHARD_PRICES := {
	"bandage": 15,
	"cooked_meat": 25,
	"shrine_charge": 60,
}

## Every animal, every morning, no act or season gate.
## Wolves travel as a pack in Endless too.
static func spawn_plan() -> Dictionary:
	return {"rabbit": 6, "rat": 8, "bat": 8, "beast": 5,
		"stag": 2, "fawn": 2, "boar": 4, "wolf": 10}

## All nine rivals whatever the difficulty dial says.
static func roster_difficulty() -> int:
	return 3

## Scaling rides the day counter: the old loop table
## (+15% HP, +10% damage per loop, cap 10) with one
## loop per five days, so a morning ladder step and a
## difficulty step land together.
static func scale_loop(day: int) -> int:
	return clampi((maxi(day, 1) - 1) / 5, 0, 10)

static func morning_reward(day: int) -> String:
	if LADDER.has(day):
		return str(LADDER[day])
	if day >= COSMETIC_FIRST_MORNING \
			and (day - COSMETIC_FIRST_MORNING) \
				% COSMETIC_STEP == 0:
		return "cosmetics"
	return ""

static func next_morning(day: int) -> int:
	var probe := maxi(day, 1)
	while morning_reward(probe) == "":
		probe += 1
	return probe

static func turret_rebuild_cost(rebuilds: int) -> int:
	return int(GEM_PRICES["turret_rebuild_base"]) \
		+ maxi(rebuilds, 0) \
			* int(GEM_PRICES["turret_rebuild_step"])

static func safe_radius(expanded: bool) -> float:
	return SAFE_EXPANDED_RADIUS if expanded \
		else SAFE_RADIUS

## Hard protection: inside the ring and the attack
## drop has expired. Distance is flat map distance
## from the shrine at the origin.
static func safe_protected(flat_dist: float,
		now: float, drop_until: float,
		expanded: bool = false) -> bool:
	return flat_dist <= safe_radius(expanded) \
		and now >= drop_until

static func nemesis_chance(day: int) -> float:
	var d := maxi(day, 1)
	return minf(NEMESIS_CHANCE, NEMESIS_CHANCE_DAY_ONE
		+ float(d - 1) * ((NEMESIS_CHANCE
			- NEMESIS_CHANCE_DAY_ONE) / 20.0))

static func nemesis_roll(rng: RandomNumberGenerator,
		day: int = 21) -> bool:
	return rng != null \
		and rng.randf() < nemesis_chance(day)
