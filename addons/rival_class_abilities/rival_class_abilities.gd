extends RefCounted
## Rival class-ability parity toolkit, caller-applies.
## Pure plan: given archetype, level, nearest-foe
## distance, own HP fraction, and disposition toward
## the player, returns the class ability a rival fires
## now (or "" for none) with the player-matching
## cooldown. The game owns bodies, foes, VFX, damage,
## and applying the plan. No reach into game data.
##
## Parity law (same gates as the player): Artemis trap
## from level 1 (vines at 5), class dash tech at
## level 3, class jump tech at level 5. Below the gate
## a rival has only normal dash/jump, like the player.
## Jump tech is preferred when its range band is met
## and the class has one; otherwise dash tech.
## Cooldowns are the player's: dash table values and
## jump-ability values (leap 10, frost 20, big bomb
## 24, shadow step 45, flash 30, trap 20/vines 15).

const DASH_LEVEL := 3
const JUMP_LEVEL := 5

## plan(...) -> {action, cooldown} or {} for none.
## foe_dist is distance to the nearest foe candidate
## (disposition-gated by the caller), 1e9 when none.
## disposition only gates Lilith's veil: neutral and
## friendly Lilith never vanish to hunt.
static func plan(archetype: String, level: int,
		foe_dist: float, hp_frac: float,
		disposition: String) -> Dictionary:
	if foe_dist > 14.0:
		return {}
	match archetype:
		"archer":
			# Trap is her jump button from level 1.
			if foe_dist < 5.0:
				return {"action": "trap",
					"cooldown": 15.0 if level >= JUMP_LEVEL else 20.0}
			if level >= DASH_LEVEL and foe_dist < 6.0:
				return {"action": "scatter", "cooldown": 8.0}
		"shield":
			if level >= JUMP_LEVEL and foe_dist >= 4.0 \
					and foe_dist < 12.0:
				return {"action": "leap", "cooldown": 10.0}
			if level >= DASH_LEVEL and foe_dist < 7.5:
				return {"action": "bash", "cooldown": 3.0}
		"climber":
			if level >= DASH_LEVEL and foe_dist < 6.0:
				return {"action": "grapple", "cooldown": 6.0}
		"bomber":
			if level >= JUMP_LEVEL and foe_dist < 8.0:
				return {"action": "big_bomb", "cooldown": 24.0}
			if level >= DASH_LEVEL and foe_dist < 4.0:
				return {"action": "rocket", "cooldown": 8.0}
		"mage":
			if level >= JUMP_LEVEL and foe_dist < 4.0:
				return {"action": "frost", "cooldown": 20.0}
			if level >= DASH_LEVEL and foe_dist < 5.0:
				return {"action": "blink", "cooldown": 4.0}
		"healer":
			if level >= DASH_LEVEL \
					and (hp_frac < 0.7 or foe_dist < 4.5):
				return {"action": "hearth", "cooldown": 10.0}
		"phantom":
			if level >= JUMP_LEVEL and foe_dist >= 3.0 \
					and foe_dist < 12.0 \
					and disposition in ["enemy", "nemesis", "aggressive"]:
				return {"action": "shadow_step", "cooldown": 45.0}
			if level >= DASH_LEVEL \
					and disposition in ["enemy", "nemesis", "aggressive"]:
				return {"action": "veil", "cooldown": 30.0}
		"monk":
			if level >= JUMP_LEVEL and foe_dist < 3.6:
				return {"action": "fof", "cooldown": 6.0}
			if level >= DASH_LEVEL and foe_dist < 5.0:
				return {"action": "kick", "cooldown": 6.0}
		"starfall":
			if level >= JUMP_LEVEL and foe_dist < 10.0 \
					and hp_frac < 0.85:
				return {"action": "flash", "cooldown": 30.0}
			if level >= DASH_LEVEL and foe_dist < 6.0:
				return {"action": "blink_out", "cooldown": 4.0}
	return {}

## Every archetype with a class kit, for coverage pins.
static func archetypes() -> Array:
	return ["shield", "archer", "climber", "bomber",
		"mage", "healer", "phantom", "monk", "starfall"]
