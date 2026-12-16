extends SceneTree
## Crit table pins, standalone.
## Run: godot --headless -s tests/test_crit_table.gd

const Crit := preload("res://game/crit_table.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("base 10 percent 2x",
		Crit.row("player", "shield") == {"chance": 0.10, "mult": 2.0})
	check("dagger plus 5 actually adds",
		absf(Crit.row("player", "shield", "Dagger")["chance"]
			- 0.15) < 0.0001)
	check("archer 25 phantom 20 climber monk starfall 15",
		absf(Crit.row("player", "archer")["chance"] - 0.25) < 0.0001
		and absf(Crit.row("player", "phantom")["chance"] - 0.20) < 0.0001
		and absf(Crit.row("player", "climber")["chance"] - 0.15) < 0.0001
		and absf(Crit.row("player", "monk")["chance"] - 0.15) < 0.0001
		and absf(Crit.row("player", "starfall")["chance"] - 0.15) < 0.0001)
	check("crit damage per class",
		Crit.row("player", "archer")["mult"] == 2.5
		and Crit.row("player", "phantom")["mult"] == 2.5
		and Crit.row("player", "climber")["mult"] == 2.25
		and Crit.row("player", "mage")["mult"] == 2.0)
	check("rivals plus 10 capped 35",
		absf(Crit.row("rival", "shield")["chance"] - 0.20) < 0.0001
		and absf(Crit.row("rival", "archer")["chance"] - 0.35) < 0.0001)
	check("creatures low turret never",
		Crit.row("creature", "beast")["chance"] == 0.15
		and Crit.row("creature", "critter")["chance"] == 0.05
		and Crit.row("creature", "turret")["chance"] == 0.0)
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var rival := FileAccess.get_file_as_string("res://game/rival.gd")
	var creature := FileAccess.get_file_as_string(
		"res://game/creature.gd")
	check("wired player rival creature",
		main_text.contains('CritTable.row("player"')
		and rival.contains('CritTable.row("rival"')
		and creature.contains('CritTable.row("creature"'))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
