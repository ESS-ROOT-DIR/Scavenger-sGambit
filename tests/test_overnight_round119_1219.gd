extends SceneTree
## Round one hundred nineteen (Micheal 2026-12-22):
## base HP Artemis 90, Vesta 105, Merlin 80,
## Hyperion 95, rival parity.
##
## Audit: player bases were Artemis 80, Vesta 75,
## Merlin 70, Hyperion 60 (100 plus class
## adjustment in _recompute_stats). Rival bases
## were Mara 70, Sable 75, Koda 65, Sol 50, an
## inconsistent offset under the player body.
## Parity here keeps the round ninety law: rival
## base ten under the player body before
## difficulty, level, relic, nemesis, and Endless
## scaling. Base HP is level 1 before passives,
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

	var want := {
		"archer": 90.0, "healer": 105.0,
		"mage": 80.0, "starfall": 95.0,
	}
	for class_id in want:
		main._class_id = class_id
		main._recompute_stats(true)
		check("player %s base HP %d" % [
				class_id, int(want[class_id])],
			main._max_health == want[class_id]
				and main._health == want[class_id]
				and main._player_health.max_health
					== want[class_id]
				and main._player_health.health
					== want[class_id],
			[main._max_health, main._health])

	# Positive controls: neighbouring bases did not
	# move with these four.
	main._class_id = "shield"
	main._recompute_stats(true)
	check("atlas base HP still 140",
		main._max_health == 140.0, main._max_health)
	main._class_id = "bomber"
	main._recompute_stats(true)
	check("vulcan base HP still 120",
		main._max_health == 120.0, main._max_health)

	# Rival parity: ten under the player body, the
	# round ninety offset, same for all four.
	# Nemesis and Endless read this roster base.
	var Roster := load("res://game/rival_roster.gd")
	for class_id in want:
		var entry: Dictionary = \
			Roster.entry_for(class_id)
		check("rival %s base HP %d parity" % [
				class_id, int(want[class_id]) - 10],
			float(entry.get("hp", 0.0))
				== want[class_id] - 10.0, entry)

	# Class select text carries the new adjustments
	# exactly; Vesta is above the 100 base now, so
	# HP is no longer her con.
	check("class text HP adjustments exact",
		str(main.CLASSES["archer"]["desc"]) == "Deadeye. Fast projectiles, +15% crit, instant-farms whole Herbs nodes, rope trap slows a chasing rival, entangling vines at level 5. Con: -10 HP, no jump."
		and str(main.CLASSES["mage"]["desc"]) == "Conduit. Dash blinks 3x distance, +30% damage, autos 40% faster, instant-farms vegetation that is not Herbs, never trees. Con: -20 HP. Beat Normal, unlock 910 shards."
		and str(main.CLASSES["healer"]["desc"]) == "Sanctuary. Dash leaves a healing kill-zone, bandages 50% stronger, kills there build Grace, instant-farms whole Herbs nodes. +5 HP. Con: -20% weapon damage. Beat Hard, unlock 1320 shards."
		and str(main.CLASSES["starfall"]["desc"]) == "Eclipse artillery. Stars fall on the toughest foe you face, blink 8m, +40% projectile. Con: -5 HP, -50% melee. Beat Hell + 3000 shards.")

	var sheet := FileAccess.get_file_as_string(
		"res://docs/PANTHEON_CHARACTER_SHEETS.md")
	var lines := sheet.split("\n")
	var sheet_ok := true
	for line in lines:
		if line.begins_with("- Stats: 80 HP, base speed") \
				or line.begins_with("- Stats: 75 HP") \
				or line.begins_with("- Stats: 70 HP, speed x1.0 (6.0)") \
				or line.begins_with("- Stats: 60 HP"):
			sheet_ok = false
	check("character sheet HP lines moved",
		sheet_ok
		and lines.has("- Stats: 90 HP, base speed x1.155, bow base attack speed -20% (repeater unaffected), crit 25% x2.5, projectile speed")
		and lines.has("- Stats: 80 HP, speed x1.0 (6.0), crit 10% x2.0, projectile speed")
		and lines.has("- Stats: 105 HP, speed x1.0, crit 10% x2.0, weapon damage -20%")
		and lines.has("- Stats: 95 HP, speed x1.15 (6.9), crit 15% x2.0, projectile speed"))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()
