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

const Interior := preload(
	"res://game/farm_interior_visuals.gd")
const Interactable := preload(
	"res://addons/quest/interactable.gd")
const TerminalUi := preload("res://game/pc_terminal_ui.gd")
const Runner := preload("res://game/arcade_runner.gd")
const Touch := preload("res://game/arcade_touch.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")
const Bindings := preload("res://addons/input/bindings.gd")

## Desk position inside farm_interior_visuals.
const DESK := Vector3(2.35, 1.2, -2.75)

var mode := "farm"  # farm | terminal | game
var owned_ids: Array = []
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

func setup(interior_refs: Variant = null,
		p_owned: Array = [], p_free_play := false,
		p_acquired := false) -> void:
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
	_prompt.text = "[G] Use PC"
	_prompt.position = DESK + Vector3(0, 1.05, 0.4)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 48
	_prompt.modulate = Color(0.45, 1.0, 0.55)
	add_child(_prompt)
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
	add_child(layer)
	_runner = Runner.new()
	_runner.name = "ArcadeRunner"
	_runner.external_frames = true
	_runner.visible = false
	layer.add_child(_runner)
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

## Hidden until acquired: no prompt, no interact, and the
## interactable leaves the group so farm scans skip it.
func _apply_acquired() -> void:
	if _prompt:
		_prompt.visible = acquired and mode == "farm"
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

func open_terminal() -> void:
	if mode != "farm" or not acquired:
		return
	mode = "terminal"
	_prompt.visible = false
	_terminal.open(owned_ids, free_play)
	pc_opened.emit()

func launch_game(game_id: String) -> void:
	mode = "game"
	_terminal.visible = false
	_runner.visible = true
	_touch.visible = true
	_runner.start(game_id, players, ai_partner,
		int(Time.get_unix_time_from_system()) % 100000)
	game_launched.emit(game_id)

## BACK chain: game -> terminal -> farm.
func back() -> void:
	match mode:
		"game":
			mode = "terminal"
			_runner.visible = false
			_touch.visible = false
			_terminal.open(owned_ids, free_play)
		"terminal":
			_terminal.visible = false
			_on_terminal_closed()

func _on_terminal_closed() -> void:
	if mode == "farm":
		return
	mode = "farm"
	_prompt.visible = true
	pc_closed.emit()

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

func _unhandled_input(event: InputEvent) -> void:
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
