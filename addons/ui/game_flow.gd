extends Node
## Menu, playing, paused, and over states. Owns the menus, the HUD,
## and the death screen. It never quits, saves, or respawns itself;
## it emits signals and the game acts. Only pause and resume check
## the current state; start_game(), game_over(), respawn(), and
## quit_to_menu() run from any state, and setup() called twice
## duplicates every signal connection. The death screen is a
## separate control so a game can show it or skip it by calling
## game_over() or not.

signal save_requested
signal continue_requested
signal quit_requested
signal respawn_requested
signal game_started
signal returned_to_menu

## Auto respawn: when the hero dies, respawn straight back in with no
## death screen and no pause. When false, the death screen shows and
## the Respawn button (respawn_requested) is the way back in. The
## button wiring stays, behind this flag, so it can be brought back
## or reconfigured later.
@export var auto_respawn := true

var state := "menu"
var hud: Control
var main_menu: Control
var pause_menu: Control
var death_screen: Control

func setup(p_hud: Control, p_main: Control, p_pause: Control, p_death: Control = null) -> void:
	hud = p_hud
	main_menu = p_main
	pause_menu = p_pause
	death_screen = p_death
	# The menu is a safe room: pause the tree so nothing in the world
	# runs, and no enemy can attack the hero, while the menu is up.
	get_tree().paused = true
	main_menu.play_pressed.connect(start_game)
	main_menu.continue_pressed.connect(func(): continue_requested.emit())
	main_menu.quit_pressed.connect(func(): quit_requested.emit())
	pause_menu.resume_pressed.connect(resume_game)
	pause_menu.save_pressed.connect(func(): save_requested.emit())
	pause_menu.quit_pressed.connect(quit_to_menu)
	if death_screen:
		death_screen.respawn_pressed.connect(func(): respawn_requested.emit())
		death_screen.quit_pressed.connect(quit_to_menu)
	_show_only(main_menu)

func start_game() -> void:
	state = "playing"
	get_tree().paused = false
	_show_only(hud)
	game_started.emit()

func pause_game() -> void:
	if state != "playing":
		return
	state = "paused"
	get_tree().paused = true
	_show_only(pause_menu)

func resume_game() -> void:
	if state != "paused":
		return
	state = "playing"
	get_tree().paused = false
	_show_only(hud)

## The hero died. Show the death screen when one is set, or fall
## back to the pause menu titled GAME OVER when there is none. In
## the fallback the Resume button is dead (resume needs the paused
## state) while Save still works.
func game_over() -> void:
	state = "over"
	get_tree().paused = true
	if death_screen:
		_show_only(death_screen)
	else:
		pause_menu.set_title_key("GAME_OVER")
		_show_only(pause_menu)

## Back into the game after a death. The game respawns the hero first
## (position, health), then calls this to unpause and show the HUD.
func respawn() -> void:
	state = "playing"
	get_tree().paused = false
	_show_only(hud)
	game_started.emit()

func quit_to_menu() -> void:
	state = "menu"
	# Back to the safe room: pause again, so the world freezes and no
	# enemy can attack while the menu is up.
	get_tree().paused = true
	returned_to_menu.emit()
	pause_menu.set_title_key("PAUSED")
	_show_only(main_menu)

func toggle_pause() -> void:
	if state == "playing":
		pause_game()
	elif state == "paused":
		resume_game()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()

func _show_only(node: Control) -> void:
	for n in [hud, main_menu, pause_menu, death_screen]:
		if n != null:
			n.visible = (n == node)
