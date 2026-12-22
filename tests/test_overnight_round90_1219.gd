extends SceneTree
## Round ninety (Micheal 2026-12-21 20:58 EST):
## "Vulcan starting HP 120."
##
## Audit: player Vulcan started at 65 (100 - 35),
## class text said Con: -35 HP, Bram the rival
## Vulcan started at 55, ten under the player like
## most rival bodies, and the character sheet said
## 65 HP. Starting HP is level 1 before passives,
## relics, Iron Skin, gear, or difficulty scaling.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _run() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._level = 1
	main._run_relics.clear()
	main._run_relic_affixes.clear()
	main._armor_affix = {}
	if main._meta.has_unlock("iron_skin"):
		main._meta.unlocks.erase("iron_skin")

	main._class_id = "bomber"
	main._recompute_stats(true)
	check("player vulcan starting HP 120",
		main._max_health == 120.0
			and main._health == 120.0
			and main._player_health.max_health == 120.0
			and main._player_health.health == 120.0,
		[main._max_health, main._health])
	var desc := str(main.CLASSES["bomber"]["desc"])
	check("vulcan class text says +20 HP",
		desc == "Demolitionist. +20 HP. Dash rocket-jumps, places turret/traps. Beat Normal, unlock 550 shards.",
		desc)

	# Positive controls: neighbouring class bases
	# did not move with Vulcan.
	main._class_id = "shield"
	main._recompute_stats(true)
	check("atlas starting HP still 140",
		main._max_health == 140.0, main._max_health)
	main._class_id = "mage"
	main._recompute_stats(true)
	check("merlin starting HP 80 round119",
		main._max_health == 80.0, main._max_health)

	# Bram keeps the established rival offset, ten
	# under the player body, before difficulty and
	# level scaling. Nemesis and Endless read this
	# same roster base.
	var Roster := load("res://game/rival_roster.gd")
	var bram: Dictionary = Roster.entry_for("bomber")
	check("rival vulcan base HP 110",
		float(bram.get("hp", 0.0)) == 110.0, bram)
	check("rival vulcan is bram",
		str(bram.get("name", "")) == "Bram", bram)

	var sheet := FileAccess.get_file_as_string(
		"res://docs/PANTHEON_CHARACTER_SHEETS.md")
	check("character sheet says vulcan 120 HP",
		sheet.split("\n").has(
			"- Stats: 120 HP, speed x0.80 (4.8), crit 10% x2.0."))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()
