extends Control
const SettingsRes := preload("res://addons/save/settings.gd")
const SettingsUI := preload("res://addons/save/settings_ui.gd")
func _ready() -> void:
	var ui = SettingsUI.new()
	add_child(ui)
	ui.bind(SettingsRes.new())
	ui.closed.connect(func() -> void: get_tree().change_scene_to_file("res://game/hub.tscn"))
	ui.open()
