extends RefCounted
static var _totals_cache := {}
## Auto-level passives, levels 2-10, all nine classes.
## Micheal 2026-12-19: every passive has a sexy name, the
## sheet click shows the guts (numbers, caps, cooldowns),
## and the law is strength only, never weakness mitigation:
## no speed for Atlas, no tank stats for the squishy, no
## melee rescue for Merlin. L3 is the class dash, L5 the
## class jump, L7 buffs BOTH dash and jump cooldowns by
## 20%, L9 is the HoT tier (HP regen per second), L10 is
## the signature. EFFECTS is the applied twin of TABLE:
## every named line has a real effect dict, totals() sums
## levels 2..level, main folds totals into _effect() for
## the player and the rival stat block for rivals, same
## table both sides. No hollow lines: the pin asserts
## name, detail, and effects for every class/level, and
## that no weakness-mitigation key sneaks back in.
const NAMES := {
	"shield": ["Hardened", "Shield Bash", "Crippling Strength",
		"Heroic Leap", "Mountain", "Seismic", "Executioner",
		"Mountain's Blood", "Bulwark"],
	"archer": ["Deadeye", "Disengage", "Huntress",
		"Scatter Volley", "Apex", "Slipstream", "Snaremaster",
		"Relentless", "Deadeye Perfected"],
	"climber": ["Mercury", "Grapple", "Razor Wind",
		"Double Jump", "Elusive", "Skyhook",
		"Terminal Velocity", "Mercury Ascendant",
		"Fan of Knives"],
	"bomber": ["Powder Keg", "Rocket Dash", "Forgebuilt",
		"Big Bomb", "Napalm", "Rocket Science", "Demolition",
		"Living Fuse", "Auto-Cracker"],
	"mage": ["Staffbound", "Blink", "Latent Ward",
		"Frost Nova", "Chain Lightning", "Phasewalker",
		"Staffbound Greater", "Arcane Renewal", "Arcane Nova"],
	"healer": ["Hearthkeeper", "Hearth Burst", "Shepherd",
		"Princess", "Sanctuary", "Princess Ascendant",
		"Lifegiver", "Hearthblood", "Revive Grace"],
	"phantom": ["Bloodletter", "Vanish", "Thirst",
		"Shadow Step", "Elusive", "Nightstep", "Exsanguinate",
		"Crimson Renewal", "Nightmare Veil"],
	"monk": ["Iron Fists", "Serpent Kick", "Retaliator",
		"Fists of Fury", "Born Leather Greater", "Serpent King",
		"Monkey King", "Stone Monkey",
		"Fists of Fury Perfected"],
	"starfall": ["Solar", "Blink", "Eclipse Cycle",
		"Flash of Light", "Corona", "Lightstep",
		"Solar Greater", "Eclipse Heart", "Eclipse Artillery"],
}
const TABLE := {
	"shield": ["+40 HP, +1 armor", "Bash stun +1s",
		"+1 armor, bleed cap 10", "+25% damage",
		"+60 HP, +1 armor", "Dash and jump cooldowns -20%",
		"+25% damage", "Regen 5 HP/s, bleed cap 20",
		"50 HP bubble, refills 10s clean"],
	"archer": ["+15% crit", "+4% speed", "+25% damage",
		"Vines + scatter volley", "+20% crit",
		"Dash and jump cooldowns -20%, trap cooldown -15%",
		"+25% damage", "Trap cooldown -15%, regen 3 HP/s",
		"Deadeye: back shots x4"],
	"climber": ["+4% speed", "Grapple dash, +4% speed",
		"+25% damage", "Double jump landing slam",
		"+25% damage, Elusive +10% dodge",
		"Skyhook grapple, dash and jump cooldowns -20%",
		"Landing slam x3", "Elusive +10% dodge (45% cap), regen 3 HP/s",
		"Knives fan every 30s"],
	"bomber": ["Blast resistance +25%", "Fire trail +25%",
		"+40 HP, +1 armor", "Big bomb +50% radius",
		"Fire trail +50%", "Dash and jump cooldowns -20%",
		"Blast resistance +25%",
		"+40 HP, regen 4 HP/s, back-hit reflect",
		"Auto-Cracker 5s, death drops bomb double"],
	"mage": ["+25% damage", "Blink phase +0.25s",
		"Latent bubble 20% max HP, steady refill", "Frost Nova freeze +1s", "+15% crit",
		"Dash and jump cooldowns -20%, blink phase +0.25s",
		"+25% damage", "Regen 5 HP/s", "Nova proc, staff-fed"],
	"healer": ["Heal +50%", "+25% damage", "Heal +25%",
		"Ascent + sanctuary bubble", "+25% damage",
		"Dash and jump cooldowns -20%, +4% speed",
		"Bandage +50%", "Regen 5 HP/s", "Revive Grace"],
	"phantom": ["Lifesteal +5%", "+4% speed", "+25% damage",
		"Veil strike x2", "+25% damage, Elusive +10% dodge",
		"Dash and jump cooldowns -20%, lifesteal +5%",
		"+15% crit", "Elusive +10% dodge (45% cap), regen 3 HP/s",
		"Stealth kill resets vanish"],
	"monk": ["+25% damage", "+4% speed", "+40 HP",
		"FoF jump, roundhouse kick", "+25% damage",
		"Dash and jump cooldowns -20%, +4% speed",
		"+15% crit", "Stomp shockwave, regen 4 HP/s",
		"Fists of Fury x2"],
	"starfall": ["+25% damage", "+4% speed", "+15% crit",
		"Starfall barrage", "+25% damage",
		"Dash and jump cooldowns -20%, blink +50% distance",
		"+15% crit", "Regen 3 HP/s, crit damage +25%",
		"Barrage, biggest stars"],
}
## Click detail: the guts behind the name, numbers, caps,
## cooldowns, written for a player deciding nothing (it is
## already applied) but wanting to know exactly what they
## carry. Same order as NAMES/TABLE (level-2 index).
const DETAIL := {
	"shield": [
		"+40 max HP and +1 flat armor. Tankier, never faster.",
		"Class dash unlocked: shield bash. Slam stuns last +1s (bash and leap slam).",
		"+1 flat armor. Bleed cap 5 to 10 stacks; sword slow stays 15% per stack, capped at 3 stacks. Bleed is double base from level 1: 20% weapon damage per stack per second.",
		"Class jump unlocked: Heroic Leap. +25% weapon damage. The leap gives the ally bubble on landing, never himself.",
		"+60 max HP and +1 flat armor. The mountain does not move for anybody.",
		"Shield bash and Heroic Leap cooldowns both -20%.",
		"+25% weapon damage. Slow swing, huge hit.",
		"Regenerate 5 HP every second, in and out of combat. Bleed cap 10 to 20 stacks, so retaliation applying max stacks scales with the run. Retaliation: back attacks only, 5s internal cooldown, back damage immunity stands.",
		"His own 50 HP bubble passive. Soaks before health, refills to 50 after 10s without taking damage."],
	"archer": [
		"+15% crit chance. Squishy stays squishy.",
		"Class dash unlocked: disengage, backward scatter. +4% move speed. Rabbits are attracted, never run.",
		"+25% weapon damage. Rabbit bond: +4% move and attack speed per rabbit, cap 3 (cap 4 at L6, cap 5 at L9, scaled up).",
		"Class jump button: entangling vines, and scatter volley arms. Traps stay visible while armed, ensnare on trigger, one-time use. Vines cooldown 15s, rope trap 20s before passive cuts.",
		"+20% crit chance. Rabbit cap 4 at +6% each.",
		"Disengage and trap/vines cooldowns -20% from the passive, trap cooldown another -15% on top.",
		"+25% weapon damage. Snares, vines, and arrows all hit like they mean it.",
		"Trap cooldown another -15% (30% total with Slipstream). Regenerate 3 HP every second. Rabbit cap 5 at +7% each.",
		"Back attacks hit x4 total. The trap resets on a trapped kill."],
	"climber": [
		"+4% move speed. The fastest gets faster.",
		"Class dash unlocked: grapple. +4% move speed. Walls only until Skyhook.",
		"+25% dagger damage. Razor wind: landing slam hits harder.",
		"Class jump unlocked: double jump. Landing from double-jump height slams 3x weapon damage; a higher drop is 5x.",
		"+25% damage. Elusive dodge 25% to 35% (45% hard cap with L9).",
		"Skyhook: the grapple can target an enemy and pulls Zephyr TO the enemy, never the enemy to Zephyr. Wall grapple still works. Dash and jump cooldowns both -20%.",
		"Landing slam x3 becomes the floor; the high drop 5x stays.",
		"Elusive dodge +10%, 45% total cap. Regenerate 3 HP every second.",
		"Periodic fan of knives around Zephyr every 30s. Never rats, never rabbits, only real threats."],
	"bomber": [
		"Blast resistance +25%. No crit, base damage. Firecracker, bomb, and rocket aim at terrain, explode on any terrain, unscaled AoE, fire DoT 3s.",
		"Class dash unlocked: rocket dash. Fire trail radius and burn +25%.",
		"+40 max HP and +1 flat armor. Tanky stays tanky.",
		"Class jump button: big bomb, radius +50%, 24s cooldown before passive cuts.",
		"Fire trail another +50% (75% total).",
		"Rocket dash and big bomb cooldowns both -20%.",
		"Blast resistance another +25%. Demolition is a love language.",
		"+40 max HP. Regenerate 4 HP every second. Back attack only, rival within melee range, any hit type, 60s internal cooldown: Vulcan takes 0 damage, the hit reflects onto the attacker as fire damage over 3s, and the attacker is stunned 3s. The death explosion is armed and waiting.",
		"Auto-Cracker: every 5s a firecracker at every rival within 20m, nothing else, never neutral or friendly. Below level 10 it autos only the nearest rabbit or rat within 20m. On death drops the same big bomb, 3s death fuse, double damage, no instant explode. Player and rival Vulcan both."],
	"mage": [
		"+25% staff damage. Weak hands, terrifying staff: the first staff still hits soft, tiers carry him.",
		"Class dash unlocked: blink. Phase through buildings +0.25s longer.",
		"Latent bubble: 20% of max HP, refills steady in combat or out, no clean timer. It is always coming back.",
		"Class jump button: Frost Nova, freeze and slow +1s, 20s cooldown before passive cuts.",
		"+15% crit chance. The beam stacks +10% damage per stack, cap 5, decaying one stack per second off-beam.",
		"Blink and Frost Nova cooldowns both -20%. Blink phase another +0.25s (0.5s total).",
		"+25% staff damage. Staff scaling up hard.",
		"Regenerate 5 HP every second while the bubble holds and after it breaks.",
		"Periodic arcane nova proc around Merlin; staff hits feed it, 5 beam stacks make it sing."],
	"healer": [
		"Healing +50%. Beam, bandage, and hearth all drink from the same well.",
		"Class dash unlocked: hearth burst. +25% beam damage.",
		"Healing another +25% (75% total). Charmed beasts fight for her; rats never hurt her.",
		"Jump button is Princess ascent, no jump: rises to bat roost height, 5s out of combat, no damage taken, slow fall. 30s cooldown before passive cuts (L7 cuts it 20%). Sanctuary Grace arms: 1 bubble heal, 10s cooldown.",
		"+25% beam damage. Bubble heal grants bubble and knockback.",
		"Hearth burst and Princess ascent cooldowns both -20%. +4% move speed.",
		"Bandage healing +50%, on top of Hearthkeeper and Shepherd healing.",
		"Regenerate 5 HP every second, her own hearthblood.",
		"Once per run, death becomes a 50% HP revive instead."],
	"phantom": [
		"Lifesteal +5%, and it applies to bleed damage. Bleed cap 10 stacks at double scale: 20% weapon damage per stack per second.",
		"Class dash unlocked: vanish. +4% move speed. Stealth breaks on damage dealt or taken, farming exempt.",
		"+25% dagger damage. Thirsty work.",
		"Class jump button: shadow step behind a foe, stun, armed stab window, stealth stays. Veil strike hits x2. 45s cooldown before passive cuts.",
		"+25% damage. Elusive dodge to 40% (45% hard cap with L9).",
		"Vanish and shadow step cooldowns both -20%. Lifesteal another +5% (10% total).",
		"+15% crit chance. Bleed ticks feed lifesteal at full rate.",
		"Elusive dodge +10%, 45% total cap. Regenerate 3 HP every second on top of the drinking.",
		"Stealth kill resets vanish. First swing from stealth keeps full backstab and crit: 5.5x backstab before crit math."],
	"monk": [
		"+25% fist damage. Instant tree farming: whole trees in one swing. Carried wood scales him, graded and capped at 1.5x damage, +20% crit rate, +50% crit damage.",
		"Class dash unlocked: flying serpent kick. +4% move speed. Swing stays 0.15s, always retaliates in melee range.",
		"+40 max HP. Melee slow stays 30% movement and attack, stacking multiplicatively.",
		"Class jump unlocked: Fists of Fury, 3.6m radius. Roundhouse kick damage doubles its bonus in the corridor.",
		"+25% fist damage. Born leather, greater: the armor is inherent, slot 4 stays passive.",
		"Serpent kick and Fists of Fury cooldowns both -20%. +4% move speed.",
		"+15% crit chance. Swing stays 0.15s.",
		"Fists of Fury radius +50%. Regenerate 4 HP every second, stone monkey in the melee.",
		"Fists of Fury uppercut damage x2, stun up."],
	"starfall": [
		"+25% chakram and starfall damage. The iron chakram is inherent from level 1, no fists, no stone tier.",
		"Class dash unlocked: blink, 8m, cannot cross structures. +4% move speed.",
		"+15% crit chance. Chakram slows 20% for 0.5s per connected hit, stacking, outbound and return.",
		"Class jump unlocked: Flash of Light. Starfall barrage arms. Flash heals and bubbles 20% max HP, stuns enemies 10m for 5s, 30s cooldown before passive cuts.",
		"+25% damage. Glass artillery, brighter.",
		"Blink and Flash of Light cooldowns both -20%. Blink distance +50%.",
		"+15% crit chance (30% total from passives). Return pass damage up.",
		"Regenerate 3 HP every second. Crit damage +25%. Eclipse numbers are the floor at dusk and night.",
		"Eclipse artillery: starfall barrage, biggest stars, widest radius, 10m flash stun stays 5s."],
}
## Bulwark note: Micheal's ruling is L10 Bulwark is Atlas's
## OWN 50 HP bubble passive, refills after 10s clean (the
## shield refill delay in main). Heroic Leap gives the ally
## the 20 bubble, not himself. The earlier friend-only
## reading left L10 Atlas with no bubble at all (his
## 2026-12-19 level-ten report); shield effect is the fix.
## L7 keys: passive_dash_cd / passive_jump_cd are the
## passive-only cooldown cuts, folded for every class
## (gear dash_cooldown keeps its own exclusion list).
## L9 hp_regen is HP per second, ticked for the player
## in main and for rivals in the rival tick, same rate.
const EFFECTS := {
	"shield": [{"max_health": 40.0, "armor": 1.0},
		{"slam_stun": 1.0}, {"armor": 1.0},
		{"damage": 0.25}, {"max_health": 60.0, "armor": 1.0},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20},
		{"damage": 0.25}, {"hp_regen": 5.0},
		{"shield": 50.0}],
	"archer": [{"crit_chance": 0.15}, {"move_speed": 0.04},
		{"damage": 0.25}, {"scatter_volley": 1.0},
		{"crit_chance": 0.20},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20,
			"trap_cooldown": -0.15},
		{"damage": 0.25},
		{"trap_cooldown": -0.15, "hp_regen": 3.0},
		{"deadeye_back": 2.0}],
	"climber": [{"move_speed": 0.04}, {"move_speed": 0.04},
		{"damage": 0.25}, {"grapple_slam": 1.0},
		{"damage": 0.25, "elusive_bonus": 0.10},
		{"skyhook": 1.0, "passive_dash_cd": -0.20,
			"passive_jump_cd": -0.20},
		{"landing_slam_bonus": 2.0},
		{"elusive_bonus": 0.10, "hp_regen": 3.0},
		{"fan_of_knives": 1.0}],
	"bomber": [{"blast_resist": 0.25}, {"fire_trail": 0.25},
		{"max_health": 40.0, "armor": 1.0},
		{"big_bomb_radius": 0.50}, {"fire_trail": 0.50},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20},
		{"blast_resist": 0.25},
		{"max_health": 40.0, "hp_regen": 4.0,
			"back_reflect": 1.0},
		{"death_boom": 1.0, "auto_cracker": 1.0}],
	"mage": [{"damage": 0.25}, {"blink_phase": 0.25},
		{"shield": 20.0}, {"frost_freeze": 1.0},
		{"crit_chance": 0.15},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20,
			"blink_phase": 0.25},
		{"damage": 0.25}, {"hp_regen": 5.0},
		{"auto_nova": 1.0}],
	"healer": [{"heal_mult": 0.50}, {"damage": 0.25},
		{"heal_mult": 0.25}, {"sanctuary_grace": 1.0},
		{"damage": 0.25},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20,
			"move_speed": 0.04},
		{"bandage_mult": 0.50}, {"hp_regen": 5.0},
		{"revive_grace": 1.0}],
	"phantom": [{"lifesteal_bonus": 0.05},
		{"move_speed": 0.04}, {"damage": 0.25},
		{"veil_strike": 1.0},
		{"damage": 0.25, "elusive_bonus": 0.10},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20,
			"lifesteal_bonus": 0.05},
		{"crit_chance": 0.15},
		{"elusive_bonus": 0.10, "hp_regen": 3.0},
		{"nightmare_veil": 1.0}],
	"monk": [{"damage": 0.25}, {"move_speed": 0.04},
		{"max_health": 40.0}, {"roundhouse": 1.0},
		{"damage": 0.25},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20,
			"move_speed": 0.04},
		{"crit_chance": 0.15},
		{"stomp_shockwave": 1.0, "hp_regen": 4.0},
		{"fists_of_fury": 1.0}],
	"starfall": [{"damage": 0.25}, {"move_speed": 0.04},
		{"crit_chance": 0.15}, {"auto_volley": 1.0},
		{"damage": 0.25},
		{"passive_dash_cd": -0.20, "passive_jump_cd": -0.20,
			"blink_distance": 0.50},
		{"crit_chance": 0.15},
		{"hp_regen": 3.0, "crit_mult": 0.25},
		{"auto_bigshot": 1.0}],
}
const CLASSES := ["shield", "archer", "climber", "bomber", "mage",
	"healer", "phantom", "monk", "starfall"]

## Sexy name on the sheet for one level's passive.
static func passive_name(class_id: String, level: int) -> String:
	if level < 2 or level > 10: return ""
	var row: Array = NAMES.get(class_id, [])
	return str(row[level - 2]) if level - 2 < row.size() else ""

## Short applied line, name first: toast and sheet row.
static func boost(class_id: String, level: int) -> String:
	if level < 2 or level > 10: return ""
	var row: Array = TABLE.get(class_id, [])
	if level - 2 >= row.size(): return ""
	return "%s: %s" % [passive_name(class_id, level),
		str(row[level - 2])]

## Click detail for one level's passive: the guts.
static func detail(class_id: String, level: int) -> String:
	if level < 2 or level > 10: return ""
	var row: Array = DETAIL.get(class_id, [])
	return str(row[level - 2]) if level - 2 < row.size() else ""

## Applied effects of one level's boost ({} outside 2-10).
static func effects_at(class_id: String, level: int) -> Dictionary:
	if level < 2 or level > 10: return {}
	var row: Array = EFFECTS.get(class_id, [])
	return row[level - 2] if level - 2 < row.size() else {}

## Summed applied effects for every boost earned up to level.
## Level 1 (and unknown classes) total empty: no free power.
static func totals(class_id: String, level: int) -> Dictionary:
	# Immutable class/level table (round 148):
	# frame-rate folds share one cached dictionary.
	# Callers must not mutate the returned table.
	var cache_key := class_id + ":" + str(clampi(level, 1, 10))
	if _totals_cache.has(cache_key):
		return _totals_cache[cache_key]
	var out := {}
	for lv in range(2, clampi(level, 1, 10) + 1):
		var row := effects_at(class_id, lv)
		for key in row:
			out[key] = float(out.get(key, 0.0)) + float(row[key])
	_totals_cache[cache_key] = out
	return out

static func effect(class_id: String, level: int, name: String) -> float:
	return float(totals(class_id, level).get(name, 0.0))

## Inherent self bubble from level 1. Merlin only: his
## bubble is identity. Atlas gets NO early self bubble
## (Micheal 2026-12-19, Iris/Atlas bubble report): his
## own bubble is Bulwark at L10 through the shield
## effect above, never before.
## Artemis and everyone else: zero. Relic/affix shield
## effects still apply on top through _effect.
static func base_bubble(class_id: String) -> float:
	return 20.0 if class_id == "mage" else 0.0
