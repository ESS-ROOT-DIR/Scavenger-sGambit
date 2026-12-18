extends SceneTree
## Relic draft panels toolkit pin (modular chunk 4,
## 2026-12-18): extraction from main.gd, no behavior
## change. Fixture rows in, panel render out: synergy
## alignment, draft pool, owned titles/lines, draft
## cards with Delete/Continue, swap rows, retain rows
## and empty Continue, weekly upgrade rows, choice
## hooks, missing-hook safety, main dispatch only.
const Toolkit := preload(
	"res://addons/relic_draft_toolkit/relic_draft_toolkit.gd")

var failures := 0
var chosen: Array = []
var rows: Array = []
var box: VBoxContainer

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func panel_button(text: String, enabled: bool,
		action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.pressed.connect(action)
	rows.append([text, enabled])
	box.add_child(button)
	return button

func press(text: String) -> void:
	for child in box.get_children():
		if child is Button and child.text == text:
			child.pressed.emit()
			return

func reset() -> void:
	rows.clear()
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func _init() -> void:
	box = VBoxContainer.new()
	root.add_child(box)
	var blood := Toolkit.row("blood_pact", "Blood Pact",
		"blood", "hits heal", 2, true)
	var dash := Toolkit.row("dash_nova", "Dash Nova",
		"dash", "dash blasts", 1, false)
	# Alignment: class tag or owned tag, nothing else.
	check("aligned class tag or owned tag",
		Toolkit.is_aligned("blood", "blood", {})
		and Toolkit.is_aligned("dash", "blood", {"dash": 1})
		and not Toolkit.is_aligned("dash", "blood",
			{"blood": 2}))
	# Draft pool: catalog order, owned excluded.
	check("draft pool excludes owned keeps order",
		Toolkit.draft_pool(["a", "b", "c", "d"], ["b", "d"])
			== ["a", "c"])
	# Owned titles catalog order; lines owned order,
	# empty rows never list.
	check("owned titles catalog order",
		Toolkit.owned_titles([blood, dash], ["dash_nova",
			"blood_pact"]) == ["Blood Pact", "Dash Nova"])
	check("owned lines format empty skipped",
		Toolkit.owned_lines([dash, {}, blood])
			== ["Dash Nova Lv1 [dash]: dash blasts",
				"Blood Pact Lv2 [blood]: hits heal"],
		Toolkit.owned_lines([dash, {}, blood]))
	# Panel titles exact.
	check("panel titles exact",
		Toolkit.draft_title(2, 5)
			== "Relic 2/5 - choose one"
		and Toolkit.swap_title("Dash Nova", "dash blasts")
			== "Five relics - swap one for Dash Nova\ndash blasts"
		and Toolkit.retain_title("Atlas")
			== "Victory - retain ONE relic for Atlas"
		and Toolkit.upgrade_title("Blood Pact", 2)
			== "Weekly upgrade: one relic, one class, once a week.\nBlood Pact Lv2 -> Lv3: stats +25%, behavior grows at Lv3 and Lv5.")
	# Draft panel: cards synergy-marked, tall, Delete
	# both / Continue after, hooks fire by index/finish.
	reset()
	var cards: Array = Toolkit.build_draft_panel(
		[blood, dash], panel_button,
		func(i: int) -> void: chosen.append(i),
		func() -> void: chosen.append("finish"))
	check("draft cards rows order text",
		rows == [["Blood Pact [blood] synergy\nhits heal",
				true],
			["Dash Nova [dash]\ndash blasts", true],
			["Delete both", true], ["Continue", true]]
		and cards.size() == 2
		and cards[0].custom_minimum_size.y == 84, rows)
	press("Dash Nova [dash]\ndash blasts")
	press("Delete both")
	check("draft choose and finish hooks",
		chosen == [1, "finish"], chosen)
	# Swap panel: Swap out rows with level/tag, Delete
	# the new relic, Continue; hook carries the old id.
	reset()
	chosen.clear()
	Toolkit.build_swap_panel([blood, dash], "Storm Crown",
		panel_button,
		func(id: String) -> void: chosen.append(id),
		func() -> void: chosen.append("finish"))
	check("swap panel rows",
		rows == [["Swap out Blood Pact Lv2 [blood]", true],
			["Swap out Dash Nova Lv1 [dash]", true],
			["Delete Storm Crown", true],
			["Continue", true]], rows)
	press("Swap out Blood Pact Lv2 [blood]")
	check("swap hook old id", chosen == ["blood_pact"], chosen)
	# Retain panel: Retain rows; empty run lone Continue.
	reset()
	chosen.clear()
	Toolkit.build_retain_panel([blood], panel_button,
		func(id: String) -> void: chosen.append(id),
		func() -> void: chosen.append("continue"))
	check("retain panel rows",
		rows == [["Retain Blood Pact Lv2 [blood]\nhits heal",
			true]], rows)
	press("Retain Blood Pact Lv2 [blood]\nhits heal")
	reset()
	Toolkit.build_retain_panel([], panel_button,
		func(id: String) -> void: chosen.append(id),
		func() -> void: chosen.append("continue"))
	check("retain empty lone continue",
		rows == [["Continue", true]], rows)
	press("Continue")
	check("retain hooks", chosen == ["blood_pact",
		"continue"], chosen)
	# Weekly upgrade panel: OK / Delete / Continue, skip
	# hook shared by Delete and Continue.
	reset()
	chosen.clear()
	Toolkit.build_upgrade_panel("Blood Pact", panel_button,
		func() -> void: chosen.append("upgrade"),
		func() -> void: chosen.append("skip"))
	check("upgrade panel rows",
		rows == [["OK - upgrade Blood Pact", true],
			["Delete - save upgrade for another class",
				true],
			["Continue", true]], rows)
	press("Delete - save upgrade for another class")
	press("OK - upgrade Blood Pact")
	check("upgrade hooks", chosen == ["skip", "upgrade"],
		chosen)
	# Missing factory/hooks safe: nothing renders, inert
	# rows press without error.
	reset()
	var dead: Array = Toolkit.build_draft_panel(
		[blood], Callable(), Callable(), Callable())
	Toolkit.build_swap_panel([blood], "X", Callable(),
		Callable(), Callable())
	Toolkit.build_retain_panel([blood], Callable(),
		Callable(), Callable())
	Toolkit.build_upgrade_panel("X", Callable(),
		Callable(), Callable())
	check("missing factory renders nothing",
		dead.is_empty() and rows.is_empty(), rows)
	reset()
	Toolkit.build_draft_panel([blood], panel_button,
		Callable(), Callable())
	press("Blood Pact [blood] synergy\nhits heal")
	press("Continue")
	check("missing hooks inert rows", rows.size() == 3, rows)
	# Main dispatch only: no panel render mass left.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main dispatches, addon owns panels",
		"RelicDraftToolkit.build_draft_panel(" in main_text
		and "RelicDraftToolkit.build_swap_panel("
			in main_text
		and "RelicDraftToolkit.build_retain_panel("
			in main_text
		and "RelicDraftToolkit.build_upgrade_panel("
			in main_text
		and "Delete both" not in main_text
		and "Swap out %s" not in main_text
		and "Weekly upgrade: one relic" not in main_text)
	print("failures: ", failures)
	quit(1 if failures else 0)
