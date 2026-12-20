extends SceneTree
## Micheal 2026-12-18: rival farm stat cards tied to the
## scoreboard. Tap a rival, their card opens: neutrals and
## nemesis tracked, friendship, disposition, kills, damage,
## healing, farm state. Lifetime stats record through the
## same point as the scoreboard so card and board agree.
## Run: godot --headless -s tests/test_rival_card.gd

const RivalCard := preload("res://game/rival_card.gd")
const RivalState := preload("res://game/rival_state.gd")
const Roster := preload("res://game/rival_roster.gd")
const Mailbox := preload("res://game/mailbox.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func find_button(root_node: Node, needle: String) -> Button:
	var stack: Array = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Button and needle in node.text:
			return node
		stack.append_array(node.get_children())
	return null

func label_text(root_node: Node) -> String:
	var bits: Array[String] = []
	var stack: Array = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Label:
			bits.append(node.text)
		stack.append_array(node.get_children())
	return "\n".join(bits)

func _init() -> void:
	# Every match rival has state; split is two neutrals exact.
	var names_ok := true
	for entry in Roster.ENTRIES:
		if str(entry["name"]) not in RivalState.NAMES:
			names_ok = false
	check("all nine match names in rival state", names_ok
		and "Orin" in RivalState.NAMES, RivalState.NAMES)
	var split_ok := true
	for s in range(1, 201):
		var counts := {"friendly": 0, "neutral": 0,
			"enemy": 0, "nemesis": 0}
		for kind in RivalState.assign(s).values():
			counts[kind] += 1
		if counts != {"friendly": 1, "neutral": 2,
				"enemy": 6, "nemesis": 1}:
			split_ok = false
	check("split 1 friendly 2 neutral 6 enemy 1 nemesis", split_ok)
	check("new rivals have mailbox voices",
		Mailbox.body_for("Nyx", {"disposition": "nemesis"}, 3) != "..."
		and Mailbox.body_for("Jin", {"disposition": "enemy"}, 3) != "..."
		and Mailbox.body_for("Sol", {"disposition": "enemy"}, 3) != "...")

	# Disposition vocabulary normalized, both spellings.
	check("disposition labels normalized",
		RivalCard.disposition_label({"disposition": "friend"}) == "Friendly"
		and RivalCard.disposition_label({"disposition": "aggressive"}) == "Enemy"
		and RivalCard.disposition_label({"disposition": "neutral"}) == "Neutral"
		and RivalCard.disposition_label({"disposition": "nemesis"}) == "Nemesis"
		and RivalCard.disposition_label({}) == "Enemy")

	# Card data: neutral tracked, farm stocked only, run totals
	# aggregate across acts in player words.
	var state := RivalState.fresh("neutral", 7)
	state["friendship"] = 450
	state["met"] = true
	state["kills_by_player"] = 3
	state["grudge"] = 3
	state["damage_to_player"] = 210
	state["damage_from_player"] = 340
	state["healing_done"] = 55
	state["herbs"] = 12
	state["meals"] = 2
	state["fish_stock"] = {"koi": 1, "perch": 4}
	state["furnace"] = true
	state["plot_tier"] = 2
	state["shards_banked"] = 90
	var board := {
		"Act 1": {"rivals": {"phantom": {"dealt": 40.0,
			"taken": 25.0, "kills": 1}}},
		"Act 2": {"rivals": {"phantom": {"dealt": 10.0,
			"taken": 5.0, "kills": 0},
			"monk": {"dealt": 99.0, "taken": 99.0, "kills": 9}}},
	}
	var card := RivalCard.build(Roster.entry_for("phantom"), state, {})
	check("card neutral tracked", bool(card["is_neutral"])
		and not bool(card["is_nemesis"])
		and str(card["name"]) == "Nyx" and str(card["title"]) == "Lilith")
	check("card friendship hearts tier cap",
		int(card["hearts"]) == 4 and str(card["tier"]) == "truce"
		and int(card["friendship_cap"]) == 1000, card)
	check("card has no run section", not card.has("run")
		and not card.has("lifetime"), card.keys())
	var text := "\n".join(RivalCard.lines(card))
	check("card table carries every stat family",
		"Disposition: Neutral" in text and "Grudge: 3" in text
		and "Damage to you: 210" in text
		and "Damage from you: 340" in text
		and "Deaths:" in text and "Healing: 55" in text
		and "Herbs: 12" in text and "Fish: 5" in text
		and "Furnace: built" in text and "Plots: tier 2" in text
		and "Shards: 90" in text
		and "This run" not in text and "Lifetime" not in text
		and "Tracked" not in text, text)
	check("card farm stock rows plain",
		"Elixirs: 0" in text and "Pond" not in text)
	var empty := RivalCard.build(Roster.entry_for("monk"),
		RivalState.fresh("nemesis", 1), {})
	check("nemesis card, empty stock reads zero",
		bool(empty["is_nemesis"])
		and "Herbs: 0" in "\n".join(RivalCard.lines(empty)))

	# Lifetime keys survive a save-shaped build round trip.
	var saved := {"Nyx": {"friendship": 450, "damage_to_player": 210,
		"damage_from_player": 340, "healing_done": 55,
		"kills_by_player": 3, "met": true}}
	var built := RivalState.build(4242, saved)
	check("lifetime stats preserved in build",
		int(built["Nyx"]["damage_to_player"]) == 210
		and int(built["Nyx"]["healing_done"]) == 55
		and bool(built["Nyx"]["met"]), built["Nyx"])

	# Live: scoreboard tap opens the card, Back returns, and
	# recording paths feed lifetime stats.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main._meta.difficulty = 2
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	var nyx: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype", "")) == "phantom":
			nyx = rival
	check("live nyx body at hell", nyx != null)
	var entry: Dictionary = main._rival_entry("Nyx")
	entry["disposition"] = "neutral"
	entry["friendship"] = 450
	entry["herbs"] = 12
	var before_to := int(entry.get("damage_to_player", 0))
	var before_from := int(entry.get("damage_from_player", 0))
	var before_heal := int(entry.get("healing_done", 0))
	main._score_damage(25.0, {"from": nyx}, main._player)
	main._score_damage(40.0, {"from": main._player}, nyx)
	main._on_rival_healed(18.0, nyx)
	check("damage recorded, self heal not recorded",
		int(entry["damage_to_player"]) == before_to + 25
		and int(entry["damage_from_player"]) == before_from + 40
		and int(entry["healing_done"]) == before_heal
		and bool(entry["met"]), entry)
	var kills_before := int(entry.get("kills_by_player", 0))
	var cap_before: int = RivalState.cap_of(entry)
	main._record_rival_kill(nyx)
	# Betrayal law: neutral drops one step to enemy.
	# Same cap law: cap and friendship stay.
	check("kill records grudge and betrayal at truce",
		int(entry["kills_by_player"]) == kills_before + 1
		and int(entry["betrayals"]) >= 1
		and cap_before == 1000
		and str(entry["disposition"]) == "enemy"
		and RivalState.cap_of(entry) == 1000
		and int(entry["friendship"]) == 450, entry)
	main._run_over = false
	main._player_dying = true
	main._end_run(false)
	await process_frame
	var btn := find_button(main._panel_box, "Nyx")
	check("scoreboard rival row is tappable", btn != null)
	if btn != null:
		btn.pressed.emit()
		await process_frame
		check("tap opens rival card over board",
			main._rival_card_panel != null
			and main._rival_card_panel.visible
			and main._panel.visible)
		var card_text := label_text(main._rival_card_panel)
		check("live card shows betrayed enemy friendship farm",
			"Nyx" in card_text and "Lilith" not in card_text
			and "ENEMY" in card_text
			and "450/1000" in card_text and "Herbs" in card_text and "12" in card_text
			and "Damage to you" in card_text, card_text)
		var back := find_button(main._rival_card_panel,
			"Back to scoreboard")
		check("card has back button", back != null)
		if back != null:
			back.pressed.emit()
			await process_frame
			check("back closes card, board untouched",
				main._rival_card_panel == null and main._panel.visible)
	print("FAILURES ", failures)
	quit(1 if failures else 0)
