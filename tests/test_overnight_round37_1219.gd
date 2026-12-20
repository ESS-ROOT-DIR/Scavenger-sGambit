extends SceneTree
## Round thirty-seven (Micheal 2026-12-20): shadow bats
## hunt and lifesteal, shield/HP stacking rework, Atlas
## leap-bash synergy, iron node yield vs recipes.
const Health := preload("res://addons/combat/health.gd")
const Creature := preload("res://game/creature.gd")
const Player := preload("res://game/player.gd")
const ClassWeapons := preload("res://game/class_weapons.gd")
const RivalGlue := preload("res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	root.size = Vector2i(1280, 720)
	# Shield stacking: total bubble capped 50% max HP.
	var h = Health.new(); h.max_health = 100.0; h.health = 100.0
	root.add_child(h)
	h.add_shield(200.0)
	check("shield cap half max", h.shield <= 50.0, h.shield)
	h.grant_bubble(200.0); h.add_bubble_no_regen(200.0); h.top_up_bubble(200.0)
	check("proc bubbles same cap", h.shield <= 50.0, h.shield)
	h.add_overheal(200.0)
	check("shield plus overheal cap half", h.bubble_total() <= 50.0, h.bubble_total())
	check("shield still works control", h.shield > 0.0, h.shield)
	# HP stacking diminishing in rival stat block.
	var block: Dictionary = RivalGlue.stat_block(100.0, 1.0, 1.0,
		{"max_health": 200.0, "max_health_pct": 1.0}, {}, 0.0, {})
	check("hp stacking diminished", float(block["max_health"]) < 300.0, block)
	check("hp bonus still counts control", float(block["max_health"]) > 150.0, block)
	# Atlas geometry: leap landing inside bash radius.
	var air := Player.LEAP_SPEED / Player.LEAP_GRAVITY_RISE \
		+ sqrt(2.0 * 4.0 / Player.LEAP_GRAVITY_FALL)
	var leap_dist: float = Player.SPEED * Player.LEAP_DISTANCE_MULT * air
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check("bash radius const", main_src.find("SHIELD_BASH_RADIUS := 8.0") >= 0)
	check("leap lands inside bash", leap_dist <= 8.0, leap_dist)
	# Shadow bat kind: red, no HP bar, owner cannot hurt it.
	check("shadow bat spec", Creature.SPECS.has("shadow_bat"))
	if Creature.SPECS.has("shadow_bat"):
		var c = Creature.new(); c.setup("shadow_bat"); root.add_child(c)
		await process_frame
		check("shadow bat red", Color(Creature.SPECS.get("shadow_bat", {}).get("color", Color.BLACK)).r > 0.7)
		check("shadow bat no hp bar", not c._hp_bg.visible and not c._hp_fg.visible)
		var owner := Node3D.new(); root.add_child(owner)
		c.set_meta("summon_owner", owner); c.set_meta("summoned", true)
		var before: float = c.health_node.health
		c.health_node.take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "player", "from": owner})
		check("owner cannot kill shadow bat", c.health_node.health == before, c.health_node.health)
		var foe := Node3D.new(); root.add_child(foe)
		c.health_node.take_hit({"damage": 10.0, "kind": "slash", "mode": "melee", "team": "rival", "from": foe})
		check("enemy can hurt shadow bat control", c.health_node.health < before, c.health_node.health)
	check("shadow hunt sight mapwide", main_src.find("shadow_bat") >= 0 and main_src.find("brain.sight = 999.0") >= 0)
	check("shadow lifesteal wired", main_src.find("SHADOW_BAT_LIFESTEAL") >= 0)
	# Iron yield: 2 per Act2 tier1 node, sword 4 = 2 nodes,
	# armor 3 = roughly 2 more. Recipes untouched.
	var sword = load("res://data/recipes/sword.tres")
	check("sword recipe 4 iron control", int(sword.inputs.get("iron_ore", 0)) == 4, sword.inputs)
	check("armor recipe 3 iron control", int(ClassWeapons.ARMOR_RECIPES["iron_armor"]["iron_ore"]) == 3)
	check("iron node 2 yield", main_src.find("\"iron\": 4") >= 0 and main_src.find("per_yield = 1 if node.kind == \"iron\"") >= 0)
	check("relic display union earned plus run", main_src.find("Display union") >= 0)
	var creature_seg := main_src.substr(main_src.find("func _on_creature_died"), 2500)
	check("animal kill no class kill stat", creature_seg.find('ClassStats.record(_meta.class_stats, _class_id, "kills"') < 0)
	check("rival kill records control", main_src.find('func _record_rival_kill') >= 0 and main_src.find('"kills_by_player"') >= 0)
	check("relics always act1 restore grants", main_src.find("All relics stay on character always") >= 0)
	check("act2 grant wired", main_src.find("_grant_kept_relic()") >= 0)
	print("round37: %d FAIL" % failures)
	quit(1 if failures > 0 else 0)
