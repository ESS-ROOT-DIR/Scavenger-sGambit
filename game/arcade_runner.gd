extends Node2D
## Generic cartridge runner: renders any first-wave game's
## presentation draw list and feeds it canonical frames.
## P1 keys come through addons/input/bindings.gd (ESDF);
## P2 local keys are arrows + comma/period. Online clients
## send frames, the host runs this same tick and broadcasts
## bubble_trappers.snapshot() (docs/BUBBLE_TRAPPERS.md).
## The sims are authoritative; this node only draws.

const ArcadeInput := preload("res://game/arcade_input.gd")
const Session := preload("res://game/arcade_session.gd")
const Bindings := preload("res://addons/input/bindings.gd")

const GAMES := {
	"bubble_trappers": preload("res://game/bubble_trappers.gd"),
	"serpent_trail": preload("res://game/serpent_trail.gd"),
	"brick_paddle": preload("res://game/brick_paddle.gd"),
	"paddle_duel": preload("res://game/paddle_duel.gd"),
	"river_crossing": preload("res://game/river_crossing.gd"),
}
const COLORS := {
	"platform": Color(0.35, 0.45, 0.65),
	"player1": Color(0.35, 0.9, 0.45),
	"player2": Color(0.4, 0.65, 1.0),
	"enemy": Color(0.95, 0.45, 0.35),
	"angry": Color(1.0, 0.15, 0.15),
	"bubble": Color(0.75, 0.92, 1.0, 0.55),
	"trapped": Color(0.85, 0.95, 1.0, 0.8),
	"fruit": Color(1.0, 0.55, 0.2),
	"downed": Color(0.9, 0.9, 0.5, 0.7),
	"bank": Color(0.25, 0.5, 0.3),
	"water": Color(0.15, 0.35, 0.75),
	"road": Color(0.22, 0.22, 0.26),
	"log": Color(0.55, 0.38, 0.22),
	"car": Color(0.9, 0.75, 0.25),
	"brick0": Color(0.95, 0.3, 0.3),
	"brick1": Color(0.95, 0.55, 0.25),
	"brick2": Color(0.95, 0.85, 0.3),
	"brick3": Color(0.4, 0.9, 0.4),
	"brick4": Color(0.35, 0.6, 1.0),
	"brick5": Color(0.7, 0.45, 0.95),
}

var game_id := "bubble_trappers"
var players := 1
var ai_partner := false
var seed_value := 12345
var external_frames := false  # farm PC drives step()

var _game: GDScript
var _state: Dictionary
var _session: Dictionary
var _bindings: Resource
var _prev_frame: Dictionary
var _prev_frame2: Dictionary
var _board_size := Vector2(768, 624)

func _ready() -> void:
	_bindings = Bindings.new()
	_bindings.load_bindings()
	start(game_id, players, ai_partner, seed_value)

func start(id: String, p_players: int, p_ai: bool,
		p_seed: int) -> void:
	game_id = id if id in GAMES else "bubble_trappers"
	players = p_players
	ai_partner = p_ai
	seed_value = p_seed
	_game = GAMES[game_id]
	var d: Dictionary = _game.descriptor()
	_board_size = Vector2(d["board"][0], d["board"][1]) * 24.0
	if game_id == "paddle_duel":
		_board_size = Vector2(960, 720)
	elif game_id == "brick_paddle":
		_board_size = Vector2(576, 768)
	elif game_id == "river_crossing":
		_board_size = Vector2(720, 672)
	_session = Session.new_session(game_id, seed_value,
		"normal", int(d["lives"]))
	if game_id == "bubble_trappers":
		_state = _game.new_game(seed_value, "normal",
			players, ai_partner)
	elif game_id == "paddle_duel":
		_state = _game.new_game(seed_value, "normal", players)
	else:
		_state = _game.new_game(seed_value, "normal")
	_prev_frame = ArcadeInput.empty_frame()
	_prev_frame2 = ArcadeInput.empty_frame()
	queue_redraw()

func _p2_frame() -> Dictionary:
	var raw := {
		"left": Input.is_physical_key_pressed(KEY_LEFT),
		"right": Input.is_physical_key_pressed(KEY_RIGHT),
		"up": Input.is_physical_key_pressed(KEY_UP),
		"down": Input.is_physical_key_pressed(KEY_DOWN),
		"a": Input.is_physical_key_pressed(KEY_COMMA),
		"b": Input.is_physical_key_pressed(KEY_PERIOD),
	}
	var frame := ArcadeInput.with_edges(_prev_frame2,
		ArcadeInput.normalize(raw))
	_prev_frame2 = frame
	return frame

## One deterministic step; scene physics calls it, tests
## call it directly with scripted frames.
func step(frames: Array, dt: float) -> Array:
	if not Session.advance(_session, dt):
		return []
	var out: Dictionary = _game.tick(_state, frames, dt)
	_state = out["state"]
	var applied := Session.apply_events(_session,
		out["events"])
	queue_redraw()
	return applied

func _physics_process(delta: float) -> void:
	if external_frames:
		return
	var frame := ArcadeInput.frame_from_bindings(
		_prev_frame, _bindings)
	_prev_frame = frame
	if frame.get("pause_pressed", false):
		Session.set_paused(_session,
			not _session.get("paused", false))
	step([frame, _p2_frame()], delta)

func presentation() -> Dictionary:
	return _game.presentation(_state)

func _draw() -> void:
	var view := get_viewport_rect().size
	var scale_factor := minf(view.x / _board_size.x,
		(view.y - 48.0) / _board_size.y)
	var origin := Vector2(
		(view.x - _board_size.x * scale_factor) * 0.5, 48.0)
	draw_rect(Rect2(origin, _board_size * scale_factor),
		Color(0.08, 0.1, 0.16))
	var pres := presentation()
	for item in pres["draw"]:
		var color: Color = COLORS.get(
			str(item.get("color", "")), Color.WHITE)
		match str(item.get("kind", "")):
			"rect":
				draw_rect(Rect2(
					origin + Vector2(item["pos"])
						* scale_factor,
					Vector2(item["size"]) * scale_factor),
					color)
			"circle":
				draw_circle(origin + Vector2(item["pos"])
					* scale_factor,
					float(item["radius"]) * scale_factor,
					color)
			"ring":
				draw_arc(origin + Vector2(item["pos"])
					* scale_factor,
					float(item["radius"]) * scale_factor,
					0.0, TAU, 32, color, 2.5)
	var font: Font = ThemeDB.fallback_font
	var hud := "%s   SCORE %s   LEVEL %d%s" % [
		_game.descriptor()["title"],
		" / ".join(pres["scores"].map(
			func(s: Variant) -> String: return str(s))),
		int(pres["level"]),
		"   GAME OVER" if pres["over"] else ""]
	draw_string(font, Vector2(24, 32), hud,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
