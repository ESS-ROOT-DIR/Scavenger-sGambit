extends SceneTree
## Cooldown config round-trip pins. Positive controls: a
## changed value really reloads changed, off survives,
## corrupt/alpha-0/invalid fall back plainly.
## Run: godot --headless -s tests/test_cooldown_config.gd
const CooldownConfig := preload("res://game/cooldown_config.gd")
const CooldownSettingsRow := preload("res://game/cooldown_settings_row.gd")
const TouchControls := preload("res://game/touch_controls.gd")

var _pass := 0
var _fail := 0
const TMP := "user://cooldown_test.json"

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func _init() -> void:
	await process_frame
	# Round trip with changed values.
	var cfg = CooldownConfig.new()
	cfg.style = "arc"
	cfg.ready_color = Color(0.1, 0.2, 0.9, 1.0)
	cfg.charging_color = Color(0.9, 0.1, 0.9, 0.8)
	check("save ok", cfg.save(TMP))
	var loaded = CooldownConfig.load_config(TMP)
	check("style reloads changed", loaded.style == "arc")
	check("ready color reloads changed",
		loaded.ready_color.is_equal_approx(Color(0.1, 0.2, 0.9, 1.0)))
	check("charging color reloads changed",
		loaded.charging_color.is_equal_approx(Color(0.9, 0.1, 0.9, 0.8)))

	# Off state survives.
	cfg.style = "off"
	cfg.save(TMP)
	check("off survives round trip",
		CooldownConfig.load_config(TMP).style == "off")

	# Corrupt file falls back to defaults plainly.
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("{not json!!")
	f.close()
	var corrupt = CooldownConfig.load_config(TMP)
	check("corrupt falls back both", corrupt.style == "both")
	check("corrupt colors default",
		corrupt.ready_color == CooldownConfig.DEFAULT_READY)

	# Invalid style + alpha-0 in file fall back.
	f = FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(JSON.stringify({"style": "bogus",
		"ready": [0.0, 1.0, 0.0, 0.0], "charging": "not-a-color"}))
	f.close()
	var bad = CooldownConfig.load_config(TMP)
	check("invalid style in file -> off", bad.style == "off")
	check("alpha-0 ready in file -> default",
		bad.ready_color == CooldownConfig.DEFAULT_READY)
	check("garbage charging in file -> default",
		bad.charging_color == CooldownConfig.DEFAULT_CHARGING)

	# Missing file defaults.
	check("missing file defaults",
		CooldownConfig.load_config("user://nope_missing.json").style == "both")

	# Apply to touch controls + read back.
	var tc: Control = TouchControls.new()
	root.add_child(tc)
	cfg.style = "fill"
	cfg.apply_to(tc)
	check("apply sets touch style", tc.cooldown_style == "fill")
	check("from_touch reads back",
		CooldownConfig.from_touch(tc).style == "fill")

	# Settings row: 44px floor, pick emits changed config.
	var row: HBoxContainer = CooldownSettingsRow.new()
	root.add_child(row)
	await process_frame
	check("row height >=44", row.custom_minimum_size.y >= 44.0)
	var got: Array = []
	row.changed.connect(func(c): got.append(c.style))
	row._on_pick(CooldownConfig.STYLES.find("off"))
	check("row pick emits off", got == ["off"])

	print("test_cooldown_config: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
