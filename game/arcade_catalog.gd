extends RefCounted
## Classic 2D cartridge catalog: the top-20 arcade archetypes as
## data, ready to lift into the assets repo (addons/arcade/).
## Pure data + lookups, no scene, no rendering, no game state.
##
## Titles are original. "inspired_by" names the classic whose
## loop the archetype studies; art, names, layouts, and sounds
## must be ours, never copied. The archetype is the reusable
## part: input profile, board shape, session length, lives and
## score model, and which shared pure modules the game needs.
##
## input profiles (see arcade_input.gd):
##   dpad      four-way direction only
##   dpad_a    direction + one action button
##   dpad_ab   direction + two action buttons
##   paddle    one axis + launch button
##   stick_a   free 2D axis + one action button

const INPUT_PROFILES := ["dpad", "dpad_a", "dpad_ab", "paddle",
	"stick_a"]
const ORIENTATIONS := ["portrait", "landscape", "square"]

## board is [width, height] in cells for grid games, or in
## logical pixels / 8 for free games. session is [min, max]
## minutes for one credit. ramp is the per-level speed or
## density multiplier the session applies (arcade_session.gd).
const GAMES := {
	"pellet_maze": {"title": "Pellet Maze",
		"inspired_by": "Pac-Man", "genre": "maze_chase",
		"input": "dpad", "orientation": "portrait",
		"board": [28, 31], "session": [2, 6], "lives": 3,
		"ramp": 1.04, "score_unit": 10,
		"modules": ["grid", "input_buffer", "ghost_ai"]},
	"rockfall_blaster": {"title": "Rockfall Blaster",
		"inspired_by": "Astro Smash", "genre": "falling_shooter",
		"input": "paddle", "orientation": "landscape",
		"board": [40, 30], "session": [2, 5], "lives": 3,
		"ramp": 1.08, "score_unit": 10,
		"modules": ["spawner", "projectiles", "bounce"]},
	"brick_paddle": {"title": "Brick Paddle",
		"inspired_by": "Brick Breaker", "genre": "paddle_bricks",
		"input": "paddle", "orientation": "portrait",
		"board": [24, 32], "session": [2, 6], "lives": 3,
		"ramp": 1.05, "score_unit": 10,
		"modules": ["bounce", "paddle_angle", "brick_grid"]},
	"formation_strike": {"title": "Formation Strike",
		"inspired_by": "Galaga", "genre": "formation_shooter",
		"input": "dpad_a", "orientation": "portrait",
		"board": [28, 36], "session": [2, 6], "lives": 3,
		"ramp": 1.07, "score_unit": 50,
		"modules": ["formation", "projectiles", "dive_paths"]},
	"stack_chef": {"title": "Stack Chef",
		"inspired_by": "BurgerTime", "genre": "ladder_stacker",
		"input": "dpad_a", "orientation": "landscape",
		"board": [32, 28], "session": [3, 7], "lives": 3,
		"ramp": 1.05, "score_unit": 50,
		"modules": ["grid", "ladders", "patrol_ai"]},
	"girder_climb": {"title": "Girder Climb",
		"inspired_by": "Donkey Kong", "genre": "girder_platformer",
		"input": "dpad_a", "orientation": "portrait",
		"board": [28, 32], "session": [2, 5], "lives": 3,
		"ramp": 1.06, "score_unit": 100,
		"modules": ["platforms", "barrel_paths", "ladders"]},
	"invader_rows": {"title": "Invader Rows",
		"inspired_by": "Space Invaders", "genre": "formation_shooter",
		"input": "dpad_a", "orientation": "portrait",
		"board": [28, 32], "session": [2, 6], "lives": 3,
		"ramp": 1.09, "score_unit": 10,
		"modules": ["formation", "projectiles", "shields"]},
	"drift_rocks": {"title": "Drift Rocks",
		"inspired_by": "Asteroids", "genre": "vector_shooter",
		"input": "stick_a", "orientation": "landscape",
		"board": [40, 30], "session": [2, 6], "lives": 3,
		"ramp": 1.08, "score_unit": 20,
		"modules": ["wrap", "thrust", "splitter"]},
	"segment_crawl": {"title": "Segment Crawl",
		"inspired_by": "Centipede", "genre": "garden_shooter",
		"input": "stick_a", "orientation": "portrait",
		"board": [30, 32], "session": [2, 6], "lives": 3,
		"ramp": 1.07, "score_unit": 10,
		"modules": ["grid", "segment_chain", "projectiles"]},
	"river_crossing": {"title": "River Crossing",
		"inspired_by": "Frogger", "genre": "lane_crosser",
		"input": "dpad", "orientation": "portrait",
		"board": [15, 14], "session": [1, 4], "lives": 3,
		"ramp": 1.10, "score_unit": 10,
		"modules": ["grid", "lanes", "carry_platforms"]},
	"pyramid_hopper": {"title": "Pyramid Hopper",
		"inspired_by": "Q*bert", "genre": "isometric_hopper",
		"input": "dpad", "orientation": "square",
		"board": [7, 7], "session": [2, 5], "lives": 3,
		"ramp": 1.06, "score_unit": 25,
		"modules": ["iso_grid", "tile_flip", "patrol_ai"]},
	"tunnel_digger": {"title": "Tunnel Digger",
		"inspired_by": "Dig Dug", "genre": "digging_chase",
		"input": "dpad_a", "orientation": "portrait",
		"board": [30, 34], "session": [2, 6], "lives": 3,
		"ramp": 1.06, "score_unit": 10,
		"modules": ["grid", "dig_tiles", "patrol_ai"]},
	"block_drop": {"title": "Block Drop",
		"inspired_by": "Tetris", "genre": "falling_blocks",
		"input": "dpad_ab", "orientation": "portrait",
		"board": [10, 20], "session": [3, 10], "lives": 1,
		"ramp": 1.12, "score_unit": 100,
		"modules": ["grid", "piece_bag", "line_clear"]},
	"serpent_trail": {"title": "Serpent Trail",
		"inspired_by": "Snake", "genre": "trail_grower",
		"input": "dpad", "orientation": "square",
		"board": [24, 24], "session": [1, 5], "lives": 1,
		"ramp": 1.05, "score_unit": 10,
		"modules": ["grid", "input_buffer", "trail"]},
	"paddle_duel": {"title": "Paddle Duel",
		"inspired_by": "Pong", "genre": "paddle_duel",
		"input": "paddle", "orientation": "landscape",
		"board": [40, 30], "session": [1, 4], "lives": 1,
		"ramp": 1.04, "score_unit": 1,
		"modules": ["bounce", "paddle_angle", "opponent_ai"]},
	"sky_shield": {"title": "Sky Shield",
		"inspired_by": "Missile Command", "genre": "defense_shooter",
		"input": "stick_a", "orientation": "landscape",
		"board": [40, 30], "session": [2, 6], "lives": 1,
		"ramp": 1.09, "score_unit": 25,
		"modules": ["spawner", "blast_radius", "cities"]},
	"lance_riders": {"title": "Lance Riders",
		"inspired_by": "Joust", "genre": "flap_arena",
		"input": "dpad_a", "orientation": "landscape",
		"board": [40, 28], "session": [2, 6], "lives": 3,
		"ramp": 1.06, "score_unit": 50,
		"modules": ["platforms", "flap_physics", "wrap"]},
	"bubble_trappers": {"title": "Bubble Trappers",
		"inspired_by": "Bubble Bobble", "genre": "single_screen_platformer",
		"input": "dpad_ab", "orientation": "landscape",
		"board": [32, 26], "session": [3, 8], "lives": 3,
		"ramp": 1.05, "score_unit": 10,
		"modules": ["platforms", "trap_projectiles", "patrol_ai"]},
	"blast_maze": {"title": "Blast Maze",
		"inspired_by": "Bomberman", "genre": "bomb_maze",
		"input": "dpad_a", "orientation": "square",
		"board": [15, 13], "session": [2, 5], "lives": 1,
		"ramp": 1.05, "score_unit": 100,
		"modules": ["grid", "blast_radius", "patrol_ai"]},
	"crate_keeper": {"title": "Crate Keeper",
		"inspired_by": "Sokoban", "genre": "push_puzzle",
		"input": "dpad", "orientation": "square",
		"board": [16, 14], "session": [2, 10], "lives": 1,
		"ramp": 1.0, "score_unit": 1,
		"modules": ["grid", "push_rules", "undo_stack"]},
}

static func ids() -> Array:
	var out := GAMES.keys()
	out.sort()
	return out

static func has(id: String) -> bool:
	return id in GAMES

static func get_game(id: String) -> Dictionary:
	return GAMES.get(id, {})

## Presentation rows for the PC shelf. owned_ids comes from the
## collection layer (cartridges.gd shelf rows in this game);
## unowned games show as locked silhouettes, never with a fake
## title the player has not earned seeing.
static func shelf_rows(owned_ids: Array) -> Array:
	var rows: Array = []
	for id in ids():
		var g: Dictionary = GAMES[id]
		var owned: bool = id in owned_ids
		rows.append({"id": id, "owned": owned,
			"title": g["title"] if owned else "???",
			"genre": g["genre"] if owned else "locked",
			"input": g["input"], "orientation": g["orientation"],
			"session": g["session"]})
	return rows

## Every shared module any archetype needs, counted. This is
## the build order for the assets repo: most-shared first.
static func module_demand() -> Array:
	var counts := {}
	for id in GAMES:
		for m in GAMES[id]["modules"]:
			counts[m] = int(counts.get(m, 0)) + 1
	var rows: Array = []
	for m in counts:
		rows.append({"module": m, "games": int(counts[m])})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["games"] != b["games"]:
			return a["games"] > b["games"]
		return str(a["module"]) < str(b["module"]))
	return rows

## Catalog integrity: returns a list of problems, empty = clean.
static func validate() -> Array:
	var problems: Array = []
	if GAMES.size() != 20:
		problems.append("catalog must hold 20 games")
	for id in GAMES:
		var g: Dictionary = GAMES[id]
		for field in ["title", "inspired_by", "genre", "input",
				"orientation", "board", "session", "lives",
				"ramp", "score_unit", "modules"]:
			if field not in g:
				problems.append(id + " missing " + field)
		if g.get("input", "") not in INPUT_PROFILES:
			problems.append(id + " bad input profile")
		if g.get("orientation", "") not in ORIENTATIONS:
			problems.append(id + " bad orientation")
		var board: Array = g.get("board", [0, 0])
		if board.size() != 2 or int(board[0]) < 4 \
				or int(board[1]) < 4:
			problems.append(id + " bad board")
		var session: Array = g.get("session", [0, 0])
		if session.size() != 2 or int(session[0]) < 1 \
				or int(session[1]) < int(session[0]):
			problems.append(id + " bad session")
		if int(g.get("lives", 0)) < 1:
			problems.append(id + " bad lives")
		if float(g.get("ramp", 0.0)) < 1.0:
			problems.append(id + " ramp below 1")
		if (g.get("modules", []) as Array).is_empty():
			problems.append(id + " needs no modules")
	return problems
