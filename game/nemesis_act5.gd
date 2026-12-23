extends RefCounted
## Nemesis Act 5 pure state (Micheal locked design).
## Apex Champion removed 2026-12-19: Act 4 progression
## itself is the gambit. Clearing Act 4 offers Extract
## vs Face Nemesis.
## Shards bank instantly; death loses loadout only.
const RivalState := preload("res://game/rival_state.gd")
const Meta := preload("res://game/meta.gd")
const REWARDS := ["kept_relic_upgrade", "main_ability_upgrade", "epic_cartridge"]
## Player-facing reward text (round one hundred
## thirty-three): the panel showed raw ids and
## Micheal had no clue what each choice paid.
## Button text says the reward and the pay in
## plain words; ids stay internal.
const REWARD_LABELS := {
	"kept_relic_upgrade":
		"Upgrade kept relic\n+1 level for this class",
	"main_ability_upgrade":
		"Main ability upgrade\n+0.5 damage multiplier, permanent",
	"epic_cartridge":
		"Epic cartridge: Bubble Trappers\nA new game for the farm PC",
}

static func reward_label(choice: String) -> String:
	if REWARD_LABELS.has(choice):
		return str(REWARD_LABELS[choice])
	# Unknown id never reaches the player raw.
	return choice.replace("_", " ").capitalize()

static func offer(state: Dictionary) -> Dictionary:
	var cleared: bool = bool(state.get("act4_cleared",
		state.get("apex_dead", false))) \
		and int(state.get("act", 0)) >= 3
	return {"offered": cleared, "choices": ["extract", "face_nemesis"] if cleared else [],
		"ally": ally_for(state), "scaling": scaling(state)}

static func ally_for(state: Dictionary) -> Dictionary:
	# Befriended friend rival allies, downed not killed. Else solo.
	for name in state.get("rivals", {}):
		var r: Dictionary = state["rivals"][name]
		if str(r.get("disposition", "")) == RivalState.FRIENDLY and int(r.get("friendship", 0)) >= 500:
			return {"name": name, "mode": "ally", "death": "downed"}
	return {"name": "", "mode": "solo", "death": "none"}

## Total nemesis scaling versus the unscaled roster
## body: difficulty table plus farm growth. This is
## a total, never an arena multiplier by itself.
static func scaling(state: Dictionary) -> Dictionary:
	var difficulty := clampi(int(state.get("difficulty", 0)), 0, 3)
	var farm := clampf(float(state.get("nemesis_farm_growth", 0.0)), 0.0, 1.0)
	return {"hp_mult": Meta.enemy_hp_mult(difficulty) + 0.50 * farm,
		"damage_mult": Meta.enemy_damage_mult(difficulty) + 0.30 * farm,
		"farm_growth_capped": farm}

## Arena bonus versus the same Act Four rival
## (round one hundred forty-seven): the arena body
## already carries difficulty HP/damage from rival
## placement and relic application, so applying
## scaling() again double-stacked Nightmare at
## HP x2.4 and damage x1.4 over Act Four. The
## bonus is the ratio back to the total table,
## times the named strength multiplier on HP.
## Nightmare, farm growth zero: HP x1.5, damage
## x1.0 over the Act Four body. Relic top-up,
## companion, and wolves ride on top of this.
static func arena_bonus(state: Dictionary) -> Dictionary:
	var difficulty := clampi(int(state.get("difficulty", 0)), 0, 3)
	var total := scaling(state)
	return {
		"hp_mult": strength_mult() \
			* float(total["hp_mult"]) \
			/ Meta.enemy_hp_mult(difficulty),
		"damage_mult": float(total["damage_mult"]) \
			/ Meta.enemy_damage_mult(difficulty),
		"farm_growth_capped": total["farm_growth_capped"]}

static func choose(state: Dictionary, choice: String) -> Dictionary:
	if not offer(state)["offered"]:
		return {"ok": false, "reason": "act4_not_cleared"}
	if choice == "extract":
		return {"ok": true, "ended": true, "banked_shards": int(state.get("banked_shards", 0)),
			"loadout_kept": true, "next": "hub"}
	if choice == "face_nemesis":
		return {"ok": true, "ended": false, "act": 5, "ally": ally_for(state),
			"scaling": scaling(state), "next": "nemesis_arena"}
	return {"ok": false, "reason": "unknown_choice"}

static func resolve_kill(state: Dictionary) -> Dictionary:
	var week := str(state.get("season_week", ""))
	var first: bool = str(state.get("nemesis_reward_week", "")) != week
	return {"won": true, "reward_choices": REWARDS.duplicate() if first else [],
		"reward_week": week if first else str(state.get("nemesis_reward_week", "")),
		"repeat_reward": {} if first else {"shards": 25, "gems": 1}}

static func resolve_death(state: Dictionary) -> Dictionary:
	return {"died": true, "banked_shards_kept": int(state.get("banked_shards", 0)),
		"loadout_lost": true, "ally_death": ally_for(state)["death"]}

static func strength_mult() -> float:
	return 1.5

static func aggression_reduction(disposition: String) -> float:
	match disposition:
		"friend": return 0.30
		"neutral": return 0.15
		_: return 0.05
