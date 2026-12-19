extends SceneTree
## Mailbox truth: MAIL label, mail panel, digest today/tomorrow,
## input live. 7-day forecast panel is dormant by design.
## Headless: text/state only, no eyes on render.
const Digest := preload("res://game/mailbox_digest.gd")
const Forecast := preload("res://game/farm_forecast.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.player.position = farm.mailbox_pos + Vector3(0.5, 0, 0)
	check(farm._action_label() == "MAIL", "mailbox MAIL only")
	farm._on_button("Action")
	await process_frame
	var text := ""
	for n in farm.bag_panel.find_children("*", "", true, false):
		if n is Label or n is Button:
			text += n.text + "\n"
	check(farm.bag_panel.visible and farm.bag_panel_mode == "mail"
		and "Mailbox" in text, "mail panel header present")
	# Live forecast rides the digest: exactly today + tomorrow
	# (Forecast.rows 2), rendered from the farm's seed/day/state.
	var digest := Digest.digest(farm.meta.rival_state,
		int(farm.meta.world_seed), farm.farm_day)
	var rows := Forecast.rows(int(farm.meta.world_seed),
		farm.farm_day, 2)
	var lines: Array = digest.lines
	check(rows.size() == 2 and lines.size() >= 2
		and str(digest.weather) == str(rows[0].weather)
		and str(digest.tomorrow_weather) == str(rows[1].weather)
		and ("Tomorrow: %s. %s" % [str(digest.tomorrow_weather),
			str(digest.tomorrow_hint)]) in lines,
		"digest today and tomorrow lines present")
	# Input still live after mailbox read.
	var touch = farm.touch
	touch.press_at(3, touch.buttons()["interact"][0])
	check(touch.interact_held, "farm input live after mailbox")
	touch.lift(3)
	check(not touch.interact_held, "input release clean")
	# Wrong-line positive control.
	check(not ("7-day forecast" in text)
		and not ("8-day forecast:" in text),
		"positive control dormant forecast absent from panel")
	print("failures: ", failures)
	quit(1 if failures else 0)
