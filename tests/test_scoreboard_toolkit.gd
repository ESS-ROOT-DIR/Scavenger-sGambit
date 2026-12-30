extends SceneTree
## Scoreboard toolkit pin (modular chunk 1, 2026-12-18):
## extraction from main.gd, no behavior change. Fixture dict
## in, render out: per-act rows, rival person-only rows,
## zero acts/rivals omitted, TOTAL sums, rival tap hook,
## missing hooks safe, empty board header only.
const Toolkit := preload(
	"res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")

var failures := 0
var tapped: Array = []

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func fixture() -> Dictionary:
	return {
		"Act 1": {"rival_damage": 86.0, "player_damage": 412.0,
			"healing": 64.0, "rival_kills": 2, "rivals": {
				"climber": {"dealt": 188.0, "taken": 41.0,
					"kills": 1, "archetype": "climber",
					"name": "Vex", "title": "Zephyr"},
				"phantom": {"dealt": 0.0, "taken": 0.0,
					"kills": 0, "archetype": "phantom",
					"name": "Nyx", "title": "Lilith"}}},
		"Act 2": {"rival_damage": 0.0, "player_damage": 0.0,
			"healing": 0.0, "rival_kills": 0, "rivals": {}},
		"Act 3": {"rival_damage": 154.0, "player_damage": 621.0,
			"healing": 128.0, "rival_kills": 2, "rivals": {
				"monk": {"dealt": 244.0, "taken": 57.0,
					"kills": 1, "archetype": "monk",
					"name": "Jin", "title": "Wukong"}}},
	}

func texts(box: Node) -> Array:
	var out: Array = []
	for child in box.find_children("*", "", true, false):
		if child is Label or child is Button:
			out.append(str(child.text))
	return out

func _init() -> void:
	var board := fixture()
	# Round166: catalog kit instance, portrait template
	# is caller config at the shipped default.
	var kit = Toolkit.new()
	kit.icon_path_template = \
		"res://assets/icons/portrait_%s.png"
	# Pure sums the panel renders.
	var totals: Dictionary = kit.totals(board)
	check("totals sum live and zero acts",
		float(totals["rival_damage"]) == 240.0
		and float(totals["player_damage"]) == 1033.0
		and float(totals["healing"]) == 192.0
		and int(totals["rival_kills"]) == 4, totals)
	check("row_live zero act dead, live act live",
		not kit.row_live(board["Act 2"])
		and kit.row_live(board["Act 1"])
		and not kit.row_live({}))
	# Render: header, live acts, person-only rival, TOTAL.
	var box := VBoxContainer.new()
	root.add_child(box)
	kit.build(box, board, "Atlas",
		func(arch: String) -> void: tapped.append(arch),
		func(arch: String) -> Dictionary:
			return {"name": "Roster" + arch, "title": "Zephyr"})
	var shown := texts(box)
	check("header player archetype",
		shown.has("SCOREBOARD · You, Atlas"), shown)
	check("live acts render, zero act omitted",
		shown.has("Act 1") and shown.has("Act 3")
		and not shown.has("Act 2"), shown)
	check("rival person only, zero rival omitted",
		shown.has("    Vex  ›") and shown.has("    Jin  ›")
		and not shown.has("    Nyx  ›"), shown)
	check("total row sums rendered",
		shown.has("TOTAL") and shown.has("1033")
		and shown.has("240") and shown.has("192"), shown)
	# Tap hook: name button fires archetype, nothing else.
	for child in box.find_children("*", "Button", true, false):
		if str(child.text) == "    Vex  ›":
			child.pressed.emit()
	check("rival tap hook archetype", tapped == ["climber"], tapped)
	# Missing hooks safe: recorded name/title still render.
	var bare := VBoxContainer.new()
	root.add_child(bare)
	kit.build(bare, board, "Atlas", Callable(), Callable())
	check("missing hooks render recorded rows",
		texts(bare).has("    Vex  ›")
		and texts(bare).has("TOTAL"), texts(bare))
	# Empty board: header + column titles, no TOTAL.
	var empty := VBoxContainer.new()
	root.add_child(empty)
	kit.build(empty, {}, "Atlas", Callable(), Callable())
	check("empty board header only",
		texts(empty).has("SCOREBOARD · You, Atlas")
		and not texts(empty).has("TOTAL"), texts(empty))
	# Main dispatch only: no scoreboard render mass left.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main dispatches, addon owns render",
		"_scoreboard_toolkit.build(_panel_box" in main_text
		and "func _score_label" not in main_text
		and "func _score_icon" not in main_text)
	print("failures: ", failures)
	quit(1 if failures else 0)
