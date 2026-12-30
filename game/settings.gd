extends Control
## Main HUD settings scene (title + hub Settings buttons land
## here). Hero SettingsUI for sliders/quality, Hero BindingsUI
## for configurable key bindings, applied live through
## game/input_compliance.gd. While bindings are open the
## settings panel underneath is hidden: nothing outside the
## open panel may be hit.
const SettingsRes := preload("res://addons/save/settings.gd")
const SettingsUI := preload("res://addons/save/settings_ui.gd")
const ControlsPanel := preload("res://game/controls_panel.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const CooldownSettingsRow := preload("res://game/cooldown_settings_row.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")

## Where Close returns: set by title (home) or hub before the
## scene change. Default home, never always matches/hub.
static var origin_path := "res://game/title.tscn"

var _ui: Control
var _settings: Resource
var _bindings_ui: Control
var _bindings: Resource
var _pad: RefCounted

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _ui:
		_ui.close()

func _ready() -> void:
	get_tree().quit_on_go_back = false
	_bindings = InputCompliance.load_bindings()
	_pad = InputCompliance.load_pad()
	InputCompliance.apply_all(_bindings, _pad)
	_settings = SettingsRes.new()
	_settings.load_settings()  # load BEFORE bind: sliders show saved values
	_ui = SettingsUI.new()
	add_child(_ui)
	_ui.bind(_settings)
	_ui.applied.connect(func() -> void: _settings.apply())
	_ui.closed.connect(func() -> void: get_tree().change_scene_to_file(origin_path))
	_ui.controls_requested.connect(_open_controls)
	_bindings_ui = ControlsPanel.new()
	add_child(_bindings_ui)
	_bindings_ui.bind(_bindings, _pad)
	_bindings_ui.changed.connect(func() -> void: InputCompliance.apply_all(_bindings, _pad))
	_bindings_ui.closed.connect(_close_controls)
	var cd_row := CooldownSettingsRow.new()
	# Bind the saved config or the row shows the
	# default style and a pick wipes saved colors.
	cd_row.bind(load("res://game/cooldown_config.gd").load_config())
	cd_row.changed.connect(func(cfg): cfg.save())
	_ui.add_extra_row(cd_row)
	# Privacy, plainly, where players look for it. The full
	# policy draft is docs/PRIVACY_POLICY.md, hosted before
	# any service wires in (docs/PLAY_STORE.md).
	var privacy := Label.new()
	privacy.name = "PrivacySummary"
	privacy.text = ReleaseGate.privacy_summary()
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy.custom_minimum_size.y = 56.0
	privacy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ui.add_extra_row(privacy)
	_ui.open()

func _open_controls() -> void:
	_ui.visible = false
	_bindings_ui.open()

func _close_controls() -> void:
	# BindingsUI saves each rebind at once; apply so the new
	# keys are live before the player leaves settings.
	InputCompliance.apply_all(_bindings, _pad)
	_ui.visible = true
	_ui.open()
