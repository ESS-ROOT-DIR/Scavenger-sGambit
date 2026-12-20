extends SceneTree
## Diagnostic P1 batch pin (2026-12-18): New Game wipe
## survivors, farm ESDF/WASD, settings dead fields wired,
## extract retain screen, endless loop reset + scaling,
## Android back never quits mid-match/farm.
## Run: godot --headless --fixed-fps 60 -s tests/test_diagnostic_p1.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Wipe survivors: day 1 means day 1, entitlements survive.
	var m = load("res://game/meta.gd").new()
	m.run_endless = true
	m.death_return = true
	m.last_class = "starfall"
	m.fish_casts = 99
	m.adorned_armor = ["iron"]
	m.gift_field_unlocked = true
	m.seed_affix_tier = {"herb": 3}
	m.berry_picked = {"0": 123}
	m.season_accum = {"season": "winter"}
	m.farm_hotbar = ["meal"]
	m.remove_ads = true
	m.starter_pack_owned = true
	m.wipe(4242, false)
	check("wipe resets run flags and last class",
		not m.run_endless and not m.death_return
		and m.last_class == "shield")
	check("wipe resets fish casts gift field affixes berries",
		m.fish_casts == 0 and not m.gift_field_unlocked
		and m.seed_affix_tier.is_empty()
		and m.berry_picked.is_empty()
		and m.season_accum.is_empty()
		and m.adorned_armor.is_empty())
	check("wipe resets farm hotbar entitlements survive",
		m.farm_hotbar == ["seed", "water", "meal"]
		and m.remove_ads and m.starter_pack_owned)

	# Farm keyboard: same InputCompliance schema as matches,
	# ESDF primary with WASD fallback actually bound.
	var ic = load("res://game/input_compliance.gd")
	var summary: Dictionary = ic.apply_all(
		ic.load_bindings(), ic.load_pad())
	var fwd: Array = summary["move_forward"]["keys"]
	var left: Array = summary["move_left"]["keys"]
	check("esdf primary wasd fallback bound",
		KEY_E in fwd and KEY_W in fwd and KEY_S in left)
	var farm := FileAccess.get_file_as_string("res://game/farm.gd")
	check("farm applies schema and merges keys",
		"InputCompliance.apply_all" in farm
		and 'Input.get_action_strength("move_forward")' in farm)

	# Settings dead fields have consumers; pinned defaults hold.
	var s = load("res://addons/save/settings.gd").new()
	check("settings defaults pinned zoom quality",
		s.camera_distance == 9.0 and s.quality == 1)
	var main := FileAccess.get_file_as_string("res://game/main.gd")
	check("settings quality camera wired",
		"_apply_live_settings" in main
		and '["best", "ultra", "maximum"]' in main
		and "_settings_res.camera_distance" in main)
	check("settings sensitivity reduce motion wired",
		"_settings_res.sensitivity" in main
		and "_settings_res.reduce_motion" in main)

	# Extract: draft then retain, _extracted live, no bare end.
	check("extract routes draft gambit",
		"func _extract_run()" in main
		and "_extracted = true" in main
		and "_show_relic_screen(_show_gambit_relic_upgrade)" in main)

	# Endless: loop resets per run and actually scales rivals.
	var glue = load("res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
	var zero: Dictionary = glue.endless_mult(0)
	var three: Dictionary = glue.endless_mult(3)
	var capped: Dictionary = glue.endless_mult(99)
	check("endless mult base exact loop scales capped",
		zero["hp"] == 1.0 and zero["damage"] == 1.0
		and absf(float(three["hp"]) - 1.45) < 0.001
		and absf(float(three["damage"]) - 1.30) < 0.001
		and absf(float(capped["hp"]) - 2.5) < 0.001)
	check("endless loop reset and applied",
		main.count("_endless_loop = 0") >= 2
		and "endless_mult" in main)

	# Android back: pause/hub/title/close, never quit.
	check("back button handled everywhere",
		"NOTIFICATION_WM_GO_BACK_REQUEST" in main
		and "NOTIFICATION_WM_GO_BACK_REQUEST" in farm
		and "quit_on_go_back = false" in main
		and "quit_on_go_back = false" in farm)
	for path in ["res://game/hub.gd", "res://game/matches.gd",
			"res://game/settings.gd"]:
		var text := FileAccess.get_file_as_string(path)
		check("back handled " + path.get_file(),
			"NOTIFICATION_WM_GO_BACK_REQUEST" in text
			and "quit_on_go_back = false" in text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
