extends RefCounted
## First nemesis (Micheal 2026-12-19): until first
## prestige, your nemesis is your MIRROR, the farm
## character themselves. The loophole in the gambit: a
## mantle with nobody inside it copies the one scavenger
## who keeps walking in wearing borrowed gods: your farm
## skin and face exactly, no class skin, fighting with
## the archetype of your worst enemy (2026-12-22).
## After prestige the mirror lets go and the nemesis is a
## named rival again, rerolled weekly like friendships.
##
## Pure policy: meta/main hand in prestige, rival state,
## scoreboard and vessel; identity comes back as data.

const LORE_TITLE := "The loophole"
const LORE := "Every run leaves a you behind. The " \
	+ "gambit makes you fight the one who stayed: your " \
	+ "farm skin, no god suit, fighting like the worst " \
	+ "enemy you made " \
	+ "this run. Prestige closes the loophole; after " \
	+ "that, the nemesis is a person again, rerolled " \
	+ "every week."

## Mirror until first prestige (tier 0). Bundle/Endless
## unlocks do not close the loophole; prestige does.
static func mirror_active(prestige_tier: int) -> bool:
	return prestige_tier <= 0

## Worst enemy archetype: this run's scoreboard first,
## the rival who dealt the player the most damage (kills
## break toward the killer). Lifetime damage is the next
## read. Fallback: the class the player did most damage
## with (class_stats), then the player's current class.
static func worst_enemy_archetype(rival_state: Dictionary,
		name_to_archetype: Dictionary, scoreboard: Dictionary,
		player_class: String,
		class_damage: Dictionary = {}) -> Dictionary:
	var best_arch := ""
	var best_score := 0.0
	for act_key in scoreboard:
		var rivals: Dictionary = scoreboard[act_key].get(
			"rivals", {})
		for archetype in rivals:
			var score := float(rivals[archetype].get(
				"taken", 0.0)) + float(rivals[archetype].get(
				"kills", 0)) * 100.0
			if score > best_score:
				best_score = score
				best_arch = str(archetype)
	if best_arch != "":
		return {"archetype": best_arch, "source": "scoreboard",
			"name": "", "damage": best_score}
	var best_name := ""
	var best_damage := 0.0
	for name in rival_state:
		var dealt := float(rival_state[name].get(
			"damage_to_player", 0))
		if dealt > best_damage and name_to_archetype.has(name):
			best_damage = dealt
			best_name = str(name)
	if best_name != "":
		return {"archetype": str(name_to_archetype[best_name]),
			"source": "lifetime", "name": best_name,
			"damage": best_damage}
	var best_class := ""
	best_damage = 0.0
	for class_id in class_damage:
		var dealt := float(class_damage[class_id].get(
			"damage", 0.0)) if class_damage[class_id] is Dictionary \
			else float(class_damage[class_id])
		if dealt > best_damage:
			best_damage = dealt
			best_class = str(class_id)
	if best_class != "":
		return {"archetype": best_class,
			"source": "player_damage_class", "name": "",
			"damage": best_damage}
	return {"archetype": player_class, "source": "player_class",
		"name": "", "damage": 0.0}

## Full nemesis identity. Pre-prestige: mirror, farm skin
## (the vessel exactly as made), worst-enemy archetype.
## Post-prestige: the weekly named nemesis disposition.
static func identity(prestige_tier: int,
		rival_state: Dictionary, name_to_archetype: Dictionary,
		scoreboard: Dictionary, player_class: String,
		vessel_data: Dictionary,
		class_damage: Dictionary = {}) -> Dictionary:
	if mirror_active(prestige_tier):
		var worst := worst_enemy_archetype(rival_state,
			name_to_archetype, scoreboard, player_class,
			class_damage)
		return {"mirror": true, "name": "Mirror",
			"archetype": str(worst["archetype"]),
			"archetype_source": str(worst["source"]),
			"vessel": vessel_data.duplicate(true),
			"weekly_reroll": false}
	var names: Array = rival_state.keys()
	names.sort()
	for name in names:
		if str(rival_state[name].get("disposition", "")) \
				== "nemesis":
			return {"mirror": false, "name": str(name),
				"archetype": str(name_to_archetype.get(
					name, player_class)),
				"archetype_source": "weekly",
				"vessel": {}, "weekly_reroll": true}
	return {"mirror": false, "name": "",
		"archetype": player_class,
		"archetype_source": "player_class", "vessel": {},
		"weekly_reroll": true}
