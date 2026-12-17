extends SceneTree
## All-8 flagship regression: boots from DOS, back hides,
## game over records BEST, lower score never overwrites.
const Scores := preload("res://game/cartridge_scores.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")

const GAMES := [
	["bubble_trappers", "BubbleFlagship"],
	["brick_paddle", "BrickFlagship"],
	["formation_strike", "FormationFlagship"],
	["rockfall_blaster", "RockfallFlagship"],
	["stack_chef", "StackFlagship"],
	["serpent_trail", "SerpentFlagship"],
	["river_crossing", "RiverFlagship"],
	["paddle_duel", "PaddleFlagship"],
]

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 25:
		await process_frame
	for pair in GAMES:
		var id: String = pair[0]
		scene.farm_pc.open_terminal()
		scene.farm_pc.launch_game(id)
		var loading = scene.farm_pc.get_node(
			"PcOverlay/CartridgeLoading")
		loading.skip()
		loading.skip()
		for i in 8:
			await process_frame
		var game = scene.farm_pc.get_node(
			"PcOverlay/" + pair[1])
		check(id + " boots flagship", game.visible
			and scene.farm_pc.mode == "game",
			scene.farm_pc.mode)
		var others_visible := 0
		for other in GAMES:
			if other[1] != pair[1] and scene.farm_pc 					.get_node("PcOverlay/" + other[1]).visible:
				others_visible += 1
		check(id + " wrong cartridge not visible",
			others_visible == 0, others_visible)
		# Game over records score.
		game.game_finished.emit(
			{"game_id": id, "score": 500})
		for i in 5:
			await process_frame
		check(id + " back hides flagship", not game.visible
			and scene.farm_pc.mode == "terminal")
		check(id + " BEST recorded",
			Scores.best_of(scene.farm_pc.scores_state, id)
				== 500)
		# Lower score must not overwrite.
		scene.farm_pc._on_game_finished(
			{"game_id": id, "score": 100})
		check(id + " lower keeps BEST",
			Scores.best_of(scene.farm_pc.scores_state, id)
				== 500)
		scene.farm_pc.back()
		for i in 5:
			await process_frame
	# Brick expectation pin: created AND added to overlay.
	var src := FileAccess.get_file_as_string(
		"res://game/farm_pc.gd")
	check("brick added to overlay (schema one-liner)",
		"layer.add_child(_brick)" in src)
	check("bubble added positive control",
		"layer.add_child(_bubble)" in src)
	for var_name in ["_formation", "_rockfall", "_stack",
			"_serpent", "_river", "_paddle"]:
		check(var_name + " added to overlay",
			("layer.add_child(%s)" % var_name) in src)
	# ESDF + WASD fallback both move.
	var esdf: Dictionary = ArcadeInput.normalize(
		{"esdf_right": true})
	var wasd: Dictionary = ArcadeInput.normalize(
		{"wasd_right": true})
	check("ESDF right moves", esdf["dir"] == Vector2i.RIGHT)
	check("WASD fallback right moves",
		wasd["dir"] == Vector2i.RIGHT)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
