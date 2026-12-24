extends SceneTree
## Cooldown Settings wiring pre-wire state: integration not
## yet in shared files (expected, schema owns it), lane packet
## works by direct call. When schema wires it, the absence
## checks flip and this pin should be retired.
## Run: godot --headless -s tests/test_cooldown_prewire.gd
const CooldownConfig := preload("res://game/cooldown_config.gd")
const CooldownSettingsRow := preload("res://game/cooldown_settings_row.gd")
const TouchControls := preload("res://game/touch_controls.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func file_has(path: String, needle: String) -> bool:
	return FileAccess.get_file_as_string(path).contains(needle)

func _init() -> void:
	await process_frame
	# Pre-wire failure, right reason: row absent from shared
	# Settings surface, config not applied at touch creation.
	check("pre-wire: no cooldown row in settings_ui",
		not file_has("res://addons/save/settings_ui.gd", "CooldownSettingsRow"))
	check("pre-wire: no cooldown apply in main",
		not file_has("res://game/main.gd", "CooldownConfig"))
	check("pre-wire: no cooldown hook in settings scene",
		not file_has("res://game/settings.gd", "cooldown_changed"))
	# Anchors the packet inserts against still exist.
	check("anchor settings_ui FatScrollbar line",
		file_has("res://addons/save/settings_ui.gd",
			'const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")'))
	check("anchor reduce-motion row",
		file_has("res://addons/save/settings_ui.gd", "box.add_child(_motion)"))
	check("anchor touch creation in main",
		file_has("res://game/main.gd", "_touch = TouchControls.new()"))
	check("anchor settings scene controls hook",
		file_has("res://game/settings.gd", "_ui.controls_requested.connect"))

	# Direct-call positive control: packet works standalone.
	var row: HBoxContainer = CooldownSettingsRow.new()
	root.add_child(row)
	await process_frame
	check("row 56px target", row.custom_minimum_size.y == 56.0)
	var styles := []
	row.changed.connect(func(c): styles.append(c.style))
	for style in ["arc", "fill", "both", "off"]:
		row._on_pick(CooldownConfig.STYLES.find(style))
	check("all four styles emit distinct", styles == ["arc", "fill", "both", "off"])
	var cfg = CooldownConfig.new()
	cfg.style = "bogus"
	check("invalid style falls back off", cfg.style == "off")
	cfg.charging_color = Color(1, 0, 0, 0.0)
	check("alpha-0 falls back default",
		cfg.charging_color == CooldownConfig.DEFAULT_CHARGING)
	var tc: Control = TouchControls.new()
	root.add_child(tc)
	cfg.style = "arc"
	cfg.apply_to(tc)
	check("direct apply reaches touch", tc.cooldown_style == "arc")

	print("test_cooldown_prewire: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
