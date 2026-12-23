extends SceneTree
## Round eighty-eight (Micheal 2026-12-21 15:29-15:51
## EST): Endless built. One act, all animals, all
## rivals, center relic/shrine/shop, gem sinks,
## turrets day 6, second meal day 11, fireworks day
## 16, fifth relic day 21, cosmetics day 26 weekly,
## leave or die and keep, safe zone drops on attack,
## rival respawn 20% secret nemesis random skin.
const EndlessMode := preload(
	"res://addons/endless_mode/endless_mode.gd")
const Meta := preload("res://game/meta.gd")
const Health := preload("res://addons/combat/health.gd")
const Rival := preload("res://game/rival.gd")

var failures := 0
func check(n: String, ok: bool, d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1

func _init() -> void:
	# Morning ladder exactly as ruled.
	check("ladder days",
		EndlessMode.morning_reward(6) == "turrets"
		and EndlessMode.morning_reward(11) == "second_meal"
		and EndlessMode.morning_reward(16) == "fireworks"
		and EndlessMode.morning_reward(21) == "fifth_relic"
		and EndlessMode.morning_reward(26) == "cosmetics"
		and EndlessMode.morning_reward(31) == "cosmetics"
		and EndlessMode.morning_reward(5) == ""
		and EndlessMode.morning_reward(7) == ""
		and EndlessMode.next_morning(1) == 6
		and EndlessMode.next_morning(22) == 26)
	# All animals from day one, wolves included.
	var plan := EndlessMode.spawn_plan()
	var all_animals := true
	for kind in ["rabbit", "rat", "bat", "beast",
			"stag", "fawn", "boar", "wolf"]:
		all_animals = all_animals \
			and int(plan.get(kind, 0)) > 0
	check("all animals spawn plan", all_animals, plan)
	check("roster and scaling",
		EndlessMode.roster_difficulty() == 3
		and EndlessMode.scale_loop(1) == 0
		and EndlessMode.scale_loop(6) == 1
		and EndlessMode.scale_loop(51) == 10
		and EndlessMode.DAY_SECONDS == 270.0)
	# Safe zone: inside protected, outside not, attack
	# drop window unprotected, expansion widens.
	check("safe zone rules",
		EndlessMode.safe_protected(5.0, 100.0, 0.0)
		and not EndlessMode.safe_protected(11.0, 100.0, 0.0)
		and not EndlessMode.safe_protected(5.0, 100.0, 110.0)
		and EndlessMode.safe_protected(13.0, 100.0, 0.0, true)
		and EndlessMode.SAFE_DROP_SECONDS == 10.0)
	# Nemesis chance grades 1% day one to 20% cap day 21
	# (Micheal 2026-12-23); default roll reads day 21.
	var rng := RandomNumberGenerator.new()
	rng.seed = 881988
	var hits := 0
	for i in 2000:
		if EndlessMode.nemesis_roll(rng):
			hits += 1
	check("nemesis chance grades to 20",
		EndlessMode.NEMESIS_CHANCE == 0.20
		and is_equal_approx(
			EndlessMode.nemesis_chance(1), 0.01)
		and is_equal_approx(
			EndlessMode.nemesis_chance(21), 0.20)
		and hits > 320 and hits < 480, hits)
	# Gem sinks exist and rebuild rises.
	check("gem sinks",
		EndlessMode.turret_rebuild_cost(0) == 40
		and EndlessMode.turret_rebuild_cost(2) == 80
		and int(EndlessMode.GEM_PRICES["shrine_heal"]) > 0
		and int(EndlessMode.GEM_PRICES["relic_reroll"]) > 0
		and int(EndlessMode.GEM_PRICES["respawn_delay"]) > 0
		and int(EndlessMode.GEM_PRICES["safe_expand"]) > 0
		and int(EndlessMode.GEM_PRICES["companion_revive"]) > 0
		and EndlessMode.TURRET_COUNT == 3)
	# Meta morning grants land permanent flags.
	var meta = Meta.new()
	var line6: String = meta.apply_endless_morning(
		"turrets", 6)
	meta.apply_endless_morning("second_meal", 11)
	meta.apply_endless_morning("fireworks", 16)
	meta.apply_endless_morning("fifth_relic", 21)
	check("morning grants permanent",
		line6 != "" and meta.endless_turrets_unlocked
		and meta.endless_fireworks_unlocked
		and meta.brought_meal_capacity() == 2
		and meta.relic_cap() == 5
		and meta.endless_best_day == 21)
	check("morning grant once",
		meta.apply_endless_morning("turrets", 6) == "")
	# Cosmetics pay once per week.
	var before: int = meta.premium_decorations.size()
	var cos1: String = meta.apply_endless_morning(
		"cosmetics", 26)
	var cos2: String = meta.apply_endless_morning(
		"cosmetics", 31)
	check("cosmetics weekly once",
		cos1 != "" and cos2 == ""
		and meta.premium_decorations.size() == before + 1,
		[cos1, cos2])
	# Save dict carries the flags; wipe clears them.
	var saved: Dictionary = meta.to_dict()
	meta.wipe(0, false)
	check("save and wipe",
		bool(saved.get("endless_turrets_unlocked", false))
		and bool(saved.get("endless_fireworks_unlocked", false))
		and int(saved.get("endless_best_day", 0)) == 31
		and not meta.endless_turrets_unlocked
		and not meta.endless_relic_slot
		and meta.endless_best_day == 0)
	# Turrets: rivals can kill them, the player cannot.
	var turret := CharacterBody3D.new()
	turret.set_meta("endless_turret", true)
	var th: Node = Health.new()
	th.name = "Health"
	th.max_health = 120.0
	th.health = 120.0
	th.team = "player"
	turret.add_child(th)
	root.add_child(turret)
	var player_hit: float = th.take_hit({
		"damage": 50.0, "kind": "blunt", "mode": "melee",
		"team": "player"})
	var hp_after_player: float = th.health
	var rival_hit: float = th.take_hit({
		"damage": 50.0, "kind": "blunt", "mode": "melee",
		"team": "rival:Bram"})
	check("turret killable by rivals only",
		player_hit == 0.0 and hp_after_player == 120.0
		and rival_hit > 0.0 and th.health < 120.0,
		[player_hit, rival_hit, th.health])
	# Rival reskin: random creator skin swap rebuilds
	# the visual and re-points the anim rig.
	var rival: Node3D = Rival.new()
	rival.setup("Vex", Color.WHITE, "climber", 1001)
	root.add_child(rival)
	var kids_before: int = rival._visual.get_child_count()
	rival.reskin(424242)
	check("rival reskin rebuilds",
		kids_before > 0
		and rival._visual.get_child_count() > 0
		and rival._anim.rig != null
		and is_instance_valid(rival._anim.rig))
	# Main wiring: endless roster is all nine whatever
	# the difficulty dial says.
	var main_script: GDScript = load("res://game/main.gd")
	var main: Node = main_script.new()
	main._meta = Meta.new()
	main._meta.difficulty = 0
	main._endless = true
	var roster: Array = main._rival_roster()
	main._endless = false
	var normal_roster: Array = main._rival_roster()
	check("endless roster all nine",
		roster.size() == 9 and normal_roster.size() == 3,
		[roster.size(), normal_roster.size()])
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
