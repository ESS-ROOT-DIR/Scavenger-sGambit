extends RefCounted
## Team Synergy beta (Micheal 2026-12-18): every class has an
## inherent way to help a friend, and a friend helps back.
## Pure policy only: main.gd owns bodies, movement, and effects.
##
## Team rule: disposition decides the team. A friend rival's
## ally is the player. Every other rival's allies are the other
## rivals (the peer team), never the player. One explicit
## exception, Micheal's beta example: Vesta prefers to heal
## injured rivals in 20 m, not the player, so her heal target
## is always a rival even when she is the friend.
##
## Atlas rule: heroic leap onto the closest friend by death
## and distance: near-death weighs more than raw metres, so a
## dying ally farther away beats a scratched ally at his feet.

const ARCHETYPES := ["shield", "archer", "climber", "bomber",
	"mage", "healer", "phantom", "monk", "starfall"]

## One inherent synergy per class. Cooldowns match the class
## ability cadence the player version already uses where one
## exists (trap 20, hearth 10, leap 10, veil 30).
const SYNERGIES := {
	"shield": {"action": "shield_leap", "cooldown": 10.0,
		"range": 24.0, "hp_below": 0.75,
		"desc": "Heroic leap onto the closest friend by death and distance, give shield, slam foes around them."},
	"archer": {"action": "cover_trap", "cooldown": 20.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Drop a rope trap on the pursuer chasing a hurt ally."},
	"climber": {"action": "grapple_peel", "cooldown": 12.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Grapple to the foe on a hurt ally and knock it off them."},
	"bomber": {"action": "blast_peel", "cooldown": 10.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Blast foes away from a hurt ally, never the ally."},
	"mage": {"action": "frost_peel", "cooldown": 20.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Frost nova the foes around a hurt ally."},
	"healer": {"action": "heal_rival", "cooldown": 10.0,
		"range": 20.0, "hp_below": 0.85,
		"desc": "Heal the most injured rival within 20 m, not the player, and bubble them."},
	"phantom": {"action": "backstab_peel", "cooldown": 30.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Shadow step behind the foe on a hurt ally and stab it off."},
	"monk": {"action": "roundhouse_peel", "cooldown": 10.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Roundhouse the foes off a hurt ally."},
	"starfall": {"action": "light_peel", "cooldown": 12.0,
		"range": 20.0, "hp_below": 0.70,
		"desc": "Blink to a hurt ally and light-cone stun their foes."},
}

const VESTA_RANGE := 20.0
const ATLAS_SHIELD := 20.0
const VESTA_HEAL_FRAC := 0.20
const VESTA_BUBBLE := 50.0
## A peel also fires for a healthy ally with a foe this close:
## help is about the threat, not only the health bar.
const THREAT_RADIUS := 6.0


static func synergy_for(archetype: String) -> Dictionary:
	return SYNERGIES.get(archetype, {})


static func is_friend_disposition(disposition: String) -> bool:
	return disposition in ["friend", "friendly"]


## Atlas teammate bubble cap by disposition. Saved state
## writes "friendly" (rival_state.FRIENDLY); main once
## checked the dead string "friend" and the bubble never
## fired. One policy, grant and cleanup both read it.
static func atlas_friend_bubble_cap(disposition: String) -> float:
	return ATLAS_SHIELD if is_friend_disposition(disposition) else 0.0


## Tag-team team label: the friendly rival fights on the
## player's team. Attacker skips same-team bodies, so one
## shared "rival" label made every non-friend rival unable
## to weapon-hit each other (Micheal 2026-12-21: they try,
## HP never moves; only kit trickle landed). Each
## non-friend rival is its own team; targeting still
## respects rival_foe, delivery now agrees.
static func rival_team(disposition: String,
		rival_name: String = "") -> String:
	if is_friend_disposition(disposition):
		return "player"
	return "rival:" + rival_name if rival_name != "" else "rival"


## Who a rival may hunt among rivals. The teammate tag
## -teams enemy/nemesis only and spares neutrals; enemies
## fight the teammate back; neutrals leave the teammate
## alone unprovoked. Rival ecosystem otherwise stands.
static func rival_foe(my_disposition: String,
		their_disposition: String) -> bool:
	if is_friend_disposition(my_disposition):
		return their_disposition in ["enemy", "nemesis", "aggressive"]
	if my_disposition == "neutral":
		return not is_friend_disposition(their_disposition)
	return true


## Whose side a rival actor helps. Returns "player" for a
## friend, "rivals" for everyone else. Vesta always heals
## rivals, friend or not (explicit beta rule).
static func ally_side(archetype: String, disposition: String) -> String:
	if archetype == "healer":
		return "rivals"
	return "player" if is_friend_disposition(disposition) else "rivals"


## Death-and-distance score, higher wins. Death risk is worth
## up to 60, each metre costs 1: a 10%-HP ally at 18 m (36)
## beats a 50%-HP ally at 3 m (27), and between two equally
## hurt allies the closer one wins.
static func ally_score(hp_frac: float, dist: float) -> float:
	return (1.0 - clampf(hp_frac, 0.0, 1.0)) * 60.0 - dist


## Pick the ally to help from candidate facts
## [{node, hp_frac, dist}]. Only allies inside range and
## hurt enough (or threatened, when threat_dist is given)
## qualify. Returns the winning fact dict, or {}.
static func pick_ally(archetype: String, candidates: Array) -> Dictionary:
	var row: Dictionary = synergy_for(archetype)
	if row.is_empty():
		return {}
	var best: Dictionary = {}
	var best_score := -1e9
	for cand in candidates:
		var dist := float(cand.get("dist", 1e9))
		if dist > float(row["range"]):
			continue
		var hp_frac := float(cand.get("hp_frac", 1.0))
		var threatened := float(cand.get("threat_dist", 1e9)) \
			<= THREAT_RADIUS
		if hp_frac > float(row["hp_below"]) and not threatened:
			continue
		# Peel classes need a foe to peel; shield/heal do not.
		if str(row["action"]).ends_with("_peel") \
				and float(cand.get("threat_dist", 1e9)) > THREAT_RADIUS \
				and hp_frac > 0.45:
			continue
		var score := ally_score(hp_frac, dist)
		if score > best_score:
			best_score = score
			best = cand
	return best
