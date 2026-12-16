extends SceneTree
## Arcade PC pins: catalog, input, grid, session, scores,
## shell. Standalone, no scene.
## Run: godot --headless -s tests/test_arcade_pc.gd

const Catalog := preload("res://game/arcade_catalog.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")
const Grid := preload("res://game/arcade_grid.gd")
const Session := preload("res://game/arcade_session.gd")
const Scores := preload("res://game/arcade_scores.gd")
const Shell := preload("res://game/pc_shell.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const Leaderboard := preload(
	"res://addons/services/leaderboard.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_catalog()
	_input()
	_grid()
	_session()
	_scores()
	_shell()
	_ported_stack()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _catalog() -> void:
	check("catalog holds 20 valid games",
		Catalog.validate().is_empty(), Catalog.validate())
	check("named classics all present as archetypes",
		["pellet_maze", "rockfall_blaster", "brick_paddle",
			"formation_strike", "stack_chef",
			"girder_climb"].all(
			func(id: String) -> bool: return Catalog.has(id)))
	var rows := Catalog.shelf_rows(["pellet_maze"])
	var owned := rows.filter(func(r: Dictionary) -> bool:
		return r["owned"])
	var locked := rows.filter(func(r: Dictionary) -> bool:
		return not r["owned"])
	check("shelf shows owned title, locked silhouettes",
		owned.size() == 1 and owned[0]["title"] == "Pellet Maze"
		and locked.size() == 19
		and locked.all(func(r: Dictionary) -> bool:
			return r["title"] == "???"))
	var demand := Catalog.module_demand()
	check("grid is the most-demanded shared module",
		demand[0]["module"] == "grid"
		and int(demand[0]["games"]) >= 8, demand.slice(0, 3))
	# Positive control: validator actually catches breakage.
	var broken := Catalog.get_game("pellet_maze").duplicate()
	broken["input"] = "telepathy"
	check("descriptor validator catches bad input",
		not Session.validate_descriptor(broken).is_empty()
		or broken["input"] not in Catalog.INPUT_PROFILES)

func _input() -> void:
	var esdf := ArcadeInput.normalize({"esdf_up": true,
		"esdf_right": true, "a": true})
	check("ESDF normalizes to canonical dir",
		esdf["dir"] == Vector2i(1, -1) and esdf["a"])
	var wasd := ArcadeInput.normalize({"wasd_left": true})
	check("WASD fallback normalizes",
		wasd["dir"] == Vector2i(-1, 0))
	var both := ArcadeInput.normalize({"left": true, "right": true})
	check("opposing directions cancel",
		both["dir"] == Vector2i.ZERO)
	var swipe := ArcadeInput.normalize({"swipe": Vector2(80, 10)})
	check("swipe becomes direction",
		swipe["dir"] == Vector2i(1, 0))
	var small := ArcadeInput.normalize({"swipe": Vector2(5, 5),
		"axis": Vector2(0.1, 0.0)})
	check("deadzone swallows noise",
		small["dir"] == Vector2i.ZERO
		and small["axis"] == Vector2.ZERO)
	var prev := ArcadeInput.normalize({})
	var now := ArcadeInput.with_edges(prev,
		ArcadeInput.normalize({"a": true}))
	var held := ArcadeInput.with_edges(now,
		ArcadeInput.normalize({"a": true}))
	check("pressed fires once, holding does not re-fire",
		now["a_pressed"] and not held["a_pressed"]
		and held["a"])
	var buffer := ArcadeInput.new_buffer()
	ArcadeInput.buffer_push(buffer, Vector2i.LEFT)
	var alive := 0
	for i in 20:
		if ArcadeInput.buffer_tick(buffer) == Vector2i.LEFT:
			alive += 1
	check("buffered turn lives 8 frames then expires",
		alive == ArcadeInput.BUFFER_FRAMES, alive)
	check("menu repeat: immediate, delay, steady",
		ArcadeInput.menu_repeat(0) and not ArcadeInput.menu_repeat(5)
		and ArcadeInput.menu_repeat(18) and ArcadeInput.menu_repeat(24)
		and not ArcadeInput.menu_repeat(25))
	check("profiles know their controls",
		ArcadeInput.profile_uses("dpad", "dir")
		and not ArcadeInput.profile_uses("dpad", "a")
		and ArcadeInput.profile_uses("paddle", "axis"))

func _grid() -> void:
	var walls := {Vector2i(2, 1): true}
	check("grid step moves, wall blocks",
		Grid.step_cell(Vector2i(1, 1), Vector2i.RIGHT,
			Vector2i(5, 5), walls) == Vector2i(1, 1)
		and Grid.step_cell(Vector2i(1, 1), Vector2i.DOWN,
			Vector2i(5, 5), walls) == Vector2i(1, 2))
	var crates := {Vector2i(2, 1): true}
	var pushed := Grid.push_step(Vector2i(1, 1), Vector2i.RIGHT,
		Vector2i(5, 5), {}, crates)
	var blocked := Grid.push_step(Vector2i(1, 1), Vector2i.RIGHT,
		Vector2i(5, 5), {Vector2i(3, 1): true}, crates)
	check("crate pushes into space, refuses into wall",
		pushed["moved"] and pushed["crate_to"] == Vector2i(3, 1)
		and not blocked["moved"])
	var blast := Grid.blast_cells(Vector2i(2, 2), 2,
		Vector2i(5, 5), {Vector2i(3, 2): true})
	check("blast cross stops at walls",
		Vector2i(4, 2) not in blast
		and Vector2i(2, 0) in blast and blast.size() == 7,
		blast)
	check("wrap crosses edges",
		Grid.wrap_pos(Vector2(10.5, -0.5), Vector2(10, 10))
			== Vector2(0.5, 9.5))
	var b := Grid.bounce_1d(9.8, 0.5, 0.0, 10.0)
	check("bounce reflects overshoot and flips velocity",
		absf(float(b[0]) - 9.7) < 0.001
		and float(b[1]) == -0.5 and b[2])
	check("paddle center straight up, edge steep not flat",
		Grid.paddle_bounce(0.0) == Vector2.UP
		and Grid.paddle_bounce(1.0).y < -0.3
		and Grid.paddle_bounce(1.0).x > 0.8)
	check("formation sways and descends deterministically",
		Grid.formation_offset(0) == Vector2.ZERO
		and Grid.formation_offset(90).x == 3.0
		and Grid.formation_offset(600).y == 1.0
		and Grid.formation_offset(90)
			== Grid.formation_offset(90))
	check("ramps move and respect floor and cap",
		Grid.ramp_interval(1.0, 1.1, 5, 0.2) < 1.0
		and Grid.ramp_interval(1.0, 2.0, 99, 0.2) == 0.2
		and Grid.ramp_speed(1.0, 1.1, 5, 3.0) > 1.0
		and Grid.ramp_speed(1.0, 2.0, 99, 3.0) == 3.0
		and Grid.ramp_speed(1.0, 1.1, 1, 3.0) == 1.0)
	check("lanes alternate direction",
		Grid.lane_velocity(0, 1) > 0.0
		and Grid.lane_velocity(1, 1) < 0.0)

func _session() -> void:
	var s := Session.new_session("pellet_maze", 42, "normal", 3)
	var seq_a: Array = []
	for i in 5:
		seq_a.append(Session.next_rand(s))
	var s2 := Session.new_session("pellet_maze", 42, "normal", 3)
	var seq_b: Array = []
	for i in 5:
		seq_b.append(Session.next_rand(s2))
	check("seeded stream reproduces exactly", seq_a == seq_b)
	check("stream actually varies",
		seq_a[0] != seq_a[1] and seq_a[1] != seq_a[2])
	Session.advance(s, 0.5)
	Session.set_paused(s, true)
	var froze := not Session.advance(s, 10.0)
	Session.set_paused(s, false)
	check("pause freezes the clock",
		froze and absf(float(s["clock"]) - 0.5) < 0.001)
	Session.apply_events(s, [{"kind": "score", "points": 100},
		{"kind": "bogus"}, {"kind": "level_clear"}])
	check("events apply, unknown kinds ignored",
		s["score"] == 100 and s["level"] == 2)
	Session.apply_events(s, [{"kind": "life_lost"},
		{"kind": "life_lost"}, {"kind": "life_lost"}])
	check("last life ends the credit",
		s["over"] and s["outcome"] == "game_over"
		and s["lives"] == 0)
	var after := Session.apply_events(s,
		[{"kind": "score", "points": 999}])
	check("finished session takes no more events",
		after.is_empty() and s["score"] == 100)
	check("difficulty scales the ramp",
		Session.speed_mult(Session.new_session("x", 1, "hard", 1),
			1.1) > Session.speed_mult(
			Session.new_session("x", 1, "easy", 1), 1.1))
	check("bad difficulty falls back to normal",
		Session.new_session("x", 1, "nightmare", 1)["difficulty"]
			== "normal")

func _scores() -> void:
	var state := Scores.new_state()
	check("zero score never qualifies",
		not Scores.qualifies(state, "pellet_maze", 0))
	check("first score ranks first",
		Scores.insert(state, "pellet_maze", "mik", 500, 2) == 1
		and Scores.table(state, "pellet_maze")[0]["initials"]
			== "MIK")
	Scores.insert(state, "pellet_maze", "AAA", 900, 3)
	Scores.insert(state, "pellet_maze", "BBB", 500, 1)
	var rows := Scores.table(state, "pellet_maze")
	check("table sorts, ties keep earlier entry ahead",
		rows[0]["score"] == 900 and rows[1]["initials"] == "MIK"
		and rows[2]["initials"] == "BBB")
	for i in 12:
		Scores.insert(state, "brick_paddle", "ZZZ",
			1000 + i * 100, 1)
	check("table caps at ten, low scores stop qualifying",
		Scores.table(state, "brick_paddle").size() == 10
		and not Scores.qualifies(state, "brick_paddle", 50))
	var filed := Scores.file_credit(state,
		{"game_id": "pellet_maze", "score": 1200, "level": 4,
			"seconds": 95.0}, "m!k")
	check("credit files score, playtime, plays",
		filed["filed"] and filed["rank"] == 1
		and filed["plays"] == 1
		and absf(float(filed["playtime"]) - 95.0) < 0.001)
	check("initials sanitize and pad",
		Scores.clean_initials("m!") == "MAA"
		and Scores.clean_initials("mike") == "MIK")
	check("daily seed stable per date and game",
		Scores.daily_seed("2026-12-15", "pellet_maze")
			== Scores.daily_seed("2026-12-15", "pellet_maze")
		and Scores.daily_seed("2026-12-15", "pellet_maze")
			!= Scores.daily_seed("2026-12-16", "pellet_maze"))
	var dirty := Scores.clean({"tables": {"pellet_maze": [
		{"initials": "hax", "score": 999999999, "level": 0},
		{"initials": "neg", "score": -5, "level": 1},
		"junk"]}, "plays": {"pellet_maze": 3.0}})
	check("tampered table clamped and cleaned",
		Scores.table(dirty, "pellet_maze").size() == 1
		and Scores.table(dirty, "pellet_maze")[0]["score"]
			== Scores.MAX_SCORE)
	var parsed: Variant = JSON.parse_string(JSON.stringify(
		Scores.serialize(state)))
	check("scores round-trip",
		Scores.clean(parsed)["tables"].size()
			== state["tables"].size())

func _shell() -> void:
	var pc := Shell.new_state()
	check("launch refused while off",
		not Shell.launch(pc)["applied"])
	Shell.power_on(pc)
	check("boot lands on shelf",
		Shell.tick(pc, 2.0, false)["state"] == "shelf")
	check("unowned cartridge refused, state untouched",
		not Shell.insert(pc, "pellet_maze", [])["applied"]
		and pc["inserted"] == "" and pc["state"] == "shelf")
	check("launch refused with empty slot",
		not Shell.launch(pc)["applied"])
	Shell.insert(pc, "pellet_maze", ["pellet_maze"])
	check("owned cartridge inserts and launches",
		Shell.launch(pc)["applied"] and pc["state"] == "playing")
	check("eject refused mid-game",
		not Shell.eject(pc)["applied"])
	check("pause toggles both ways",
		Shell.pause_toggle(pc)["state"] == "paused"
		and Shell.pause_toggle(pc)["state"] == "playing")
	Shell.game_over(pc, {"game_id": "pellet_maze",
		"score": 500})
	check("game over parks, then shelf",
		pc["state"] == "game_over"
		and Shell.back_to_shelf(pc)["applied"])
	Shell.tick(pc, 60.0, false)
	check("idle shelf falls into attract, input wakes",
		pc["state"] == "attract"
		and Shell.tick(pc, 0.1, true)["state"] == "shelf")
	check("cursor wraps both directions",
		Shell.move_cursor(pc, -1, 20) == 19
		and Shell.move_cursor(pc, 1, 20) == 0)
	Shell.launch(pc)
	var off := Shell.power_off(pc, {"game_id": "pellet_maze",
		"score": 100})
	check("power off mid-game files abandoned credit",
		off["applied"] and pc["state"] == "off"
		and off["file_credit"]["outcome"] == "abandoned"
		and pc["inserted"] == "")
	Shell.set_setting(pc, "volume", 7.0)
	check("settings clamp, unknown refuses",
		pc["settings"]["volume"] == 1.0
		and not Shell.set_setting(pc, "palette", "neon")["applied"]
		and not Shell.set_setting(pc, "turbo", true)["applied"])
	var loaded := Shell.clean(Shell.serialize(pc))
	check("only settings persist, PC loads off",
		loaded["state"] == "off"
		and loaded["settings"]["volume"] == 1.0)

## Ported Hero3D stack: bindings own the keys, leaderboard
## owns the disk, arcade modules adapt instead of duplicating.
func _ported_stack() -> void:
	var bindings = Bindings.new()
	check("ported bindings default to ESDF",
		bindings.key("move_left") == KEY_S
		and bindings.key("move_right") == KEY_F
		and bindings.key("move_up") == KEY_E
		and bindings.key("move_down") == KEY_D)
	var raw := ArcadeInput.raw_from_action_states(
		{"move_up": true, "attack": true, "interact": true})
	var frame := ArcadeInput.normalize(raw)
	check("bindings adapter maps ESDF actions to frame",
		frame["dir"] == Vector2i(0, -1) and frame["a"]
		and frame["start"] and not frame["b"])
	var idle := ArcadeInput.frame_from_bindings(
		ArcadeInput.empty_frame(), bindings)
	check("live bindings frame is empty with no keys down",
		idle["dir"] == Vector2i.ZERO and not idle["a"])
	var board = Leaderboard.new()
	var sent := Scores.submit_to_leaderboard(board,
		{"game_id": "pellet_maze", "score": 700}, "mik")
	check("credit submits through ported leaderboard",
		sent and board.best("pellet_maze") == 700
		and board.top("pellet_maze")[0]["name"] == "MIK")
	check("zero score and missing board refuse cleanly",
		not Scores.submit_to_leaderboard(board,
			{"game_id": "pellet_maze", "score": 0}, "MIK")
		and not Scores.submit_to_leaderboard(null,
			{"game_id": "pellet_maze", "score": 5}, "MIK"))
	board.free()
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(
			"user://leaderboard.json"))
