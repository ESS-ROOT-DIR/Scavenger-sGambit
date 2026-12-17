extends RefCounted
## Auto-level: 9 boosts levels2-10, level5 proper skill, level10 best.
const TABLE := {
	"shield": ["+25% damage", "+40 HP", "+5% speed", "Slam stun +1s", "+25% damage", "+60 HP", "Armor +2", "+5% speed", "Bulwark 50HP bubble"],
	"archer": ["+25% damage", "+15% crit", "+4% speed", "Scatter volley", "+25% damage", "+20% crit", "+4% speed", "Trap cooldown -30%", "Deadeye: back shots x4"],
	"climber": ["+25% damage", "+4% speed", "+30 HP", "Grapple slam", "+25% damage", "+4% speed", "Elusive 25% dodge+", "Landing slam x3", "Fan of Knives"],
	"bomber": ["+25% damage", "+40 HP", "+4% speed", "Big bomb +50% radius", "+25% damage", "Fire trail +50%", "+40 HP", "Rocket cooldown -25%", "Death boom x2"],
	"mage": ["+25% damage", "Bubble +20HP", "+4% speed", "Frost Nova freeze +1s", "+25% damage", "+15% crit", "Blink phase +0.5s", "+30 HP", "Arcane Nova"],
	"healer": ["+25% damage", "+40 HP", "Heal +50%", "Sanctuary Grace", "+25% damage", "+4% speed", "Bandage +50%", "+40 HP", "Revive Grace"],
	"phantom": ["+25% damage", "Lifesteal +5%", "+4% speed", "Veil strike x2", "+25% damage", "Lifesteal +5%", "Elusive 25% dodge+", "+30 HP", "Nightmare veil"],
	"monk": ["+25% damage", "+4% speed", "+40 HP", "Roundhouse", "+25% damage", "+15% crit", "+4% speed", "Stomp shockwave", "Fists of Fury x2"],
	"starfall": ["+25% damage", "+4% speed", "+15% crit", "Starfall barrage", "+25% damage", "+30 HP", "Blink +50% distance", "+15% crit", "Eclipse artillery"],
}
static func boost(class_id: String, level: int) -> String:
	if level < 2 or level > 10: return ""
	return TABLE.get(class_id, [])[level - 2]
