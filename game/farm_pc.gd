extends Node3D
## The farm house PC: interactable at the hut desk.
## Walk up, prompt shows, interact opens the DOS terminal
## (green monochrome, C:\> flashing cursor, cartridge DIR),
## RUN launches the cartridge in the arcade runner with
## touch controls, BACK returns game -> terminal -> farm.
##
## The PC is hidden until acquired (epic friend gift):
## before that the desk holds only the empty ghost slot,
## no interactable, no prompt, terminal unreachable.
## acquire() reveals it when the gift lands.
##
## One call from farm.gd when it wires the interior:
##   var pc := FarmPc.new()
##   add_child(pc)
##   pc.setup(interior_refs, owned_cart_ids, free_play,
##       meta.has_home_pc)
## setup(null, ...) builds its own interior for the demo
## scene game/farm_pc.tscn. farm.gd itself is Claude's
## lane; nothing here edits it.

signal pc_opened
signal pc_closed
signal game_launched(game_id: String)
signal pc_acquired
signal score_recorded(summary: Dictionary, outcome: Dictionary)

const Interior := preload(
	"res://game/farm_interior_visuals.gd")
const Interactable := preload(
	"res://addons/quest/interactable.gd")
const TerminalUi := preload("res://game/pc_terminal_ui.gd")
const Runner := preload("res://game/arcade_runner.gd")
const Touch := preload("res://game/arcade_touch.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")
const CartScores := preload("res://game/cartridge_scores.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const Boot := preload("res://game/cartridge_loading.gd")
const BubbleScene := preload(
	"res://game/bubble_trappers_scene.gd")
const BrickScene := preload(
	"res://game/brick_paddle_scene.gd")
const FormationScene := preload(
	"res://game/formation_strike_scene.gd")
const RockfallScene := preload(
	"res://game/rockfall_blaster_scene.gd")
const StackScene := preload(
	"res://game/stack_chef_scene.gd")
const SerpentScene := preload(
	"res://game/serpent_trail_scene.gd")
const PelletScene := preload(
	"res://game/pellet_maze_scene.gd")
const RiverScene := preload(
	"res://game/river_crossing_scene.gd")
const PaddleScene := preload(
	"res://game/paddle_duel_scene.gd")

## Desk position inside farm_interior_visuals.
const DESK := Vector3(1.55, 1.2, -2.15)

var mode := "farm"  # farm | terminal | boot | game
var owned_ids: Array = []
var scores_state: Dictionary = CartScores.new_state()
var free_play := false
var players := 1
var ai_partner := true
var acquired := false

var _interior: Dictionary
var _interactable: Node3D
var _prompt: Label3D
var _terminal: Control
var _runner: Node2D
var _touch: Control
var _bindings: Resource
var _prev_frame: Dictionary
var _prev_frame2: Dictionary
var _boot: Control
var _bubble: Node2D
var _brick: Node2D
var _formation: Node2D
var _rockfall: Node2D
var _stack: Node2D
var _serpent: Node2D
var _pellet: Node2D
var _river: Node2D
var _paddle: Node2D
var _backdrop: ColorRect
var _pending_game := ""
var _click_area: Area3D
var _ring: MeshInstance3D
var _use_button: Button
var _player: Node3D

func setup(interior_refs: Variant = null,
		p_owned: Array = [], p_free_play := false,
		p_acquired := false,
		p_scores: Dictionary = {}) -> void:
	if not p_scores.is_empty():
		scores_state = p_scores
	if _interactable != null:
		return
	owned_ids = p_owned
	free_play = p_free_play
	acquired = p_acquired
	if interior_refs is Dictionary \
			and not interior_refs.is_empty():
		_interior = interior_refs
	else:
		_interior = Interior.build(self,
			{"pc_state": "installed" if acquired
				else "empty", "phase": "night"})
	_make_screen_green()
	_interactable = Interactable.new()
	_interactable.name = "PcInteractable"
	_interactable.prompt = "Use PC"
	_interactable.range = 2.5
	_interactable.position = DESK
	add_child(_interactable)
	_interactable.interacted.connect(
		func(_by: Node3D) -> void: open_terminal())
	_prompt = Label3D.new()
	_prompt.name = "PcPrompt"
	_prompt.text = "[Click / G] Use PC"
	_prompt.position = DESK + Vector3(0, 1.05, 0.4)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.no_depth_test = true
	_prompt.font_size = 64
	_prompt.pixel_size = 0.0035
	_prompt.outline_size = 12
	_prompt.modulate = Color(0.45, 1.0, 0.55)
	add_child(_prompt)
	# Big click target on the desk: clicking the PC opens
	# it, no hunting for the interact key.
	_click_area = Area3D.new()
	_click_area.name = "PcClickArea"
	_click_area.input_ray_pickable = true
	_click_area.position = DESK + Vector3(0, 0.2, 0)
	var click_col := CollisionShape3D.new()
	var click_shape := BoxShape3D.new()
	click_shape.size = Vector3(2.6, 2.2, 1.8)
	click_col.shape = click_shape
	_click_area.add_child(click_col)
	add_child(_click_area)
	_click_area.input_event.connect(
		func(_cam: Node, event: InputEvent,
				_pos: Vector3, _n: Vector3,
				_i: int) -> void:
			if event is InputEventMouseButton \
					and event.pressed \
					and event.button_index \
						== MOUSE_BUTTON_LEFT:
				open_terminal())
	# Gold ring on the floor at the desk, findable.
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.name = "PcRing"
	_ring.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1, 0.85, 0.25)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1, 0.75, 0.2)
	ring_mat.emission_energy_multiplier = 1.6
	ring_mat.no_depth_test = true
	_ring.material_override = ring_mat
	_ring.position = DESK + Vector3(-0.25, -1.12, 0.9)
	add_child(_ring)
	_apply_acquired()
	_bindings = Bindings.new()
	_bindings.load_bindings()
	_prev_frame = ArcadeInput.empty_frame()
	_prev_frame2 = ArcadeInput.empty_frame()
	_build_overlays()

## The installed screen glows DOS green now, not blue.
func _make_screen_green() -> void:
	var screen: MeshInstance3D = _interior.get("screen")
	if screen == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.35, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 1.0, 0.4)
	mat.emission_energy_multiplier = 1.35
	screen.material_override = mat

func _build_overlays() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PcOverlay"
	layer.layer = 10  # above farm touch UI, taps land
	add_child(layer)
	# Full-screen opaque backdrop: PC takes the whole
	# screen, no farm showing behind it.
	_backdrop = ColorRect.new()
	_backdrop.name = "PcBackdrop"
	_backdrop.color = Color(0.01, 0.03, 0.02)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	layer.add_child(_backdrop)
	_runner = Runner.new()
	_runner.name = "ArcadeRunner"
	_runner.external_frames = true
	_runner.visible = false
	layer.add_child(_runner)
	_bubble = BubbleScene.new()
	_bubble.name = "BubbleFlagship"
	_bubble.visible = false
	layer.add_child(_bubble)
	_bubble.back_requested.connect(back)
	_bubble.game_finished.connect(
		_on_game_finished)
	_brick = BrickScene.new()
	_brick.name = "BrickFlagship"
	_brick.visible = false
	layer.add_child(_brick)
	_brick.back_requested.connect(back)
	_brick.game_finished.connect(
		_on_game_finished)
	_formation = FormationScene.new()
	_formation.name = "FormationFlagship"
	_formation.visible = false
	layer.add_child(_formation)
	_formation.back_requested.connect(back)
	_formation.game_finished.connect(
		_on_game_finished)
	_rockfall = RockfallScene.new()
	_rockfall.name = "RockfallFlagship"
	_rockfall.visible = false
	layer.add_child(_rockfall)
	_rockfall.back_requested.connect(back)
	_rockfall.game_finished.connect(
		_on_game_finished)
	_stack = StackScene.new()
	_stack.name = "StackFlagship"
	_stack.visible = false
	layer.add_child(_stack)
	_stack.back_requested.connect(back)
	_stack.game_finished.connect(
		_on_game_finished)
	_serpent = SerpentScene.new()
	_serpent.name = "SerpentFlagship"
	_serpent.visible = false
	layer.add_child(_serpent)
	_serpent.back_requested.connect(back)
	_serpent.game_finished.connect(_on_game_finished)
	_pellet = PelletScene.new()
	_pellet.name = "PelletFlagship"
	_pellet.visible = false
	layer.add_child(_pellet)
	_pellet.back_requested.connect(back)
	_pellet.game_finished.connect(_on_game_finished)
	_river = RiverScene.new()
	_river.name = "RiverFlagship"
	_river.visible = false
	layer.add_child(_river)
	_river.back_requested.connect(back)
	_river.game_finished.connect(_on_game_finished)
	_paddle = PaddleScene.new()
	_paddle.name = "PaddleFlagship"
	_paddle.visible = false
	layer.add_child(_paddle)
	_paddle.back_requested.connect(back)
	_paddle.game_finished.connect(_on_game_finished)
	_touch = Touch.new()
	_touch.name = "ArcadeTouch"
	_touch.visible = false
	layer.add_child(_touch)
	_touch.back_pressed.connect(back)
	_terminal = TerminalUi.new()
	_terminal.name = "PcTerminal"
	_terminal.visible = false
	layer.add_child(_terminal)
	_terminal.launch_requested.connect(launch_game)
	_terminal.closed.connect(_on_terminal_closed)
	# On-screen Use PC button: appears near the desk so
	# touch players always have a reachable way in.
	_use_button = Button.new()
	_use_button.name = "UsePcButton"
	_use_button.text = "Use PC"
	_use_button.custom_minimum_size = Vector2(280, 88)
	_use_button.add_theme_font_size_override("font_size", 30)
	_use_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_use_button.position = Vector2(-140, -210)
	_use_button.visible = false
	layer.add_child(_use_button)
	_use_button.pressed.connect(open_terminal)
	_use_button.button_down.connect(open_terminal)
	_boot = Boot.new()
	_boot.name = "CartridgeLoading"
	layer.add_child(_boot)
	_boot.finished.connect(_on_boot_finished)

## Hidden until acquired: no prompt, no interact, and the
## interactable leaves the group so farm scans skip it.
func _apply_acquired() -> void:
	if _prompt:
		_prompt.visible = acquired and mode == "farm"
	if _click_area:
		_click_area.input_ray_pickable = acquired
	if _ring:
		_ring.visible = acquired and mode == "farm"
	if _interactable:
		_interactable.visible = acquired
		if acquired:
			_interactable.add_to_group("interactables")
		else:
			_interactable.remove_from_group("interactables")

## The gift lands: swap the ghost slot for the real PC.
func acquire() -> void:
	if acquired:
		return
	acquired = true
	var old_root: Node = _interior.get("root")
	if old_root:
		old_root.queue_free()
	_interior = Interior.build(self,
		{"pc_state": "installed", "phase": "night"})
	_make_screen_green()
	_apply_acquired()
	pc_acquired.emit()

func _on_game_finished(summary: Dictionary) -> void:
	var outcome: Dictionary = CartScores.record(
		scores_state, summary, "YOU")
	score_recorded.emit(summary, outcome)
	back()

func open_terminal() -> void:
	if mode != "farm" or not acquired:
		return
	mode = "terminal"
	_prompt.visible = false
	_backdrop.visible = true
	_use_button.visible = false
	_terminal.open(owned_ids, free_play, scores_state)
	pc_opened.emit()

## Every cartridge boots through MDL image + LX video first.
func launch_game(game_id: String) -> void:
	if not free_play and game_id not in owned_ids:
		return
	mode = "boot"
	_pending_game = game_id
	_terminal.visible = false
	_boot.play()

func _on_boot_finished() -> void:
	if mode != "boot":
		return
	mode = "game"
	_backdrop.visible = true
	var seed_value := int(
		Time.get_unix_time_from_system()) % 100000
	if _pending_game == "bubble_trappers":
		# Flagship textured scene, full set.
		_bubble.visible = true
		_bubble.start(players, ai_partner, seed_value)
	elif _pending_game == "brick_paddle":
		_brick.visible = true
		_brick.start(seed_value)
	elif _pending_game == "formation_strike":
		_formation.visible = true
		_formation.start(seed_value)
	elif _pending_game == "rockfall_blaster":
		_rockfall.visible = true
		_rockfall.start(seed_value)
	elif _pending_game == "stack_chef":
		_stack.visible = true
		_stack.start(seed_value)
	elif _pending_game == "serpent_trail":
		_serpent.visible = true
		_serpent.start(seed_value)
	elif _pending_game == "pellet_maze":
		_pellet.visible = true
		_pellet.start(seed_value)
	elif _pending_game == "river_crossing":
		_river.visible = true
		_river.start(seed_value)
	elif _pending_game == "paddle_duel":
		_paddle.visible = true
		_paddle.start(seed_value)
	else:
		_runner.visible = true
		_touch.visible = true
		_runner.start(_pending_game, players,
			ai_partner, seed_value)
	game_launched.emit(_pending_game)

## BACK chain: game -> terminal -> farm.
func back() -> void:
	match mode:
		"game":
			mode = "terminal"
			_runner.visible = false
			_bubble.visible = false
			_brick.visible = false
			_formation.visible = false
			_rockfall.visible = false
			_stack.visible = false
			_serpent.visible = false
			_pellet.visible = false
			_river.visible = false
			_paddle.visible = false
			_touch.visible = false
			_terminal.open(owned_ids, free_play, scores_state)
		"terminal":
			_terminal.visible = false
			_on_terminal_closed()

func _on_terminal_closed() -> void:
	if mode == "farm":
		return
	mode = "farm"
	_backdrop.visible = false
	_bubble.visible = false
	_brick.visible = false
	_formation.visible = false
	_rockfall.visible = false
	_stack.visible = false
	_serpent.visible = false
	_river.visible = false
	_paddle.visible = false
	_prompt.visible = acquired
	if _ring:
		_ring.visible = acquired
	pc_closed.emit()

func _process(_delta: float) -> void:
	# Near-desk detection drives the Use PC button.
	if _use_button == null:
		return
	if mode != "farm" or not acquired:
		_use_button.visible = false
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(
			"player") as Node3D
		if _player == null and get_parent():
			for child in get_parent().get_children():
				if child is CharacterBody3D:
					_player = child
					break
	if _player == null:
		_use_button.visible = false
		return
	var desk_global := to_global(DESK)
	_use_button.visible = _player.global_position \
		.distance_to(desk_global) < 3.5

func _physics_process(delta: float) -> void:
	if mode != "game":
		return
	var keys := ArcadeInput.frame_from_bindings(
		_prev_frame, _bindings)
	_prev_frame = keys
	var touch_frame: Dictionary = _touch.frame()
	var merged := _merge(keys, touch_frame)
	var p2 := _p2_frame()
	_runner.step([merged, p2], delta)

func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	var dir := Vector2i(a["dir"]) + Vector2i(b["dir"])
	out["dir"] = Vector2i(clampi(dir.x, -1, 1),
		clampi(dir.y, -1, 1))
	out["axis"] = Vector2(out["dir"])
	for key in ["a", "b", "a_pressed", "b_pressed",
			"start", "start_pressed", "select",
			"select_pressed", "pause"]:
		out[key] = bool(a.get(key, false)) \
			or bool(b.get(key, false))
	return out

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

func _input(event: InputEvent) -> void:
	# No click-anywhere: PC opens only near desk via
	# Use PC button / interact key / clicking PC itself.
	if event is InputEventKey and event.pressed \
			and not event.echo:
		if mode == "game" and event.physical_keycode \
				in [KEY_ESCAPE, KEY_Q]:
			back()
		elif mode == "farm" and event.physical_keycode \
				== _bindings.key("interact"):
			# Demo scene has no hero body; farm.gd routes
			# its interact through the Interactable.
			open_terminal()

func _ready() -> void:
	# Demo scene entry; farm.gd calls setup() itself with
	# the real interior and owned cartridges.
	# Only the demo scene autostarts; farm setup() owns real wiring,
	# terminal loads hidden and stays hidden until interact.
	if _interactable == null and get_parent() is Window:
		setup(null, [], true, true)
