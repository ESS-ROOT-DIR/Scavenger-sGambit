extends SceneTree
## Heal rules pins, standalone.
## Run: godot --headless -s tests/test_heal_rules.gd

const Heal := preload("res://game/heal_rules.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("bandage instant 20 percent",
		Heal.bandage_heal(100.0) == 20.0
		and Heal.bandage_heal(140.0) == 28.0)
	check("healer bandage 50 percent stronger",
		Heal.bandage_heal(100.0, 1.5) == 30.0)
	check("meat 50 percent over 12s totals",
		Heal.meat_total(100.0) == 50.0
		and absf(Heal.meat_tick(100.0, 12.0) - 50.0) < 0.001
		and absf(Heal.meat_tick(100.0, 1.0) - 50.0 / 12.0) < 0.001)
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("wired bandage meat hot tick bag buttons",
		main_text.contains("HealRules.bandage_heal")
		and main_text.contains("_use_cooked_meat")
		and main_text.contains("_tick_meat_hot(delta)"))
	check("1s global consumable cooldown",
		Heal.GCD_SECONDS == 1.0)
	var hotbar := FileAccess.get_file_as_string(
		"res://addons/ui/hotbar.gd")
	check("green sweep on touch slots, meat delegates HoT",
		hotbar.contains("GcdSweep")
		and hotbar.contains("Color(0.2, 1.0, 0.35")
		and hotbar.contains("consumable_requested"))
	check("gcd gates bandage meat potion in main",
		main_text.contains("_start_consumable_gcd")
		and main_text.count("_consumable_ready()") >= 3)
	check("hot ticks physics frames, level full hp",
		main_text.contains("func _physics_process")
		and main_text.contains("Full HP, skill point"))
	var hud_text := FileAccess.get_file_as_string(
		"res://addons/hud_toolkit/hud_toolkit.gd")
	check("hp red xp purple bars distinct",
		hud_text.contains("hp_fill.bg_color = Color(0.82, 0.14, 0.18)")
		and hud_text.contains("xp_center_fill.color = Color(0.72, 0.38, 1.0)"))
	check("extract sells materials death risk only",
		main_text.contains("if victory or _extracted:"))
	var summary_at := main_text.find("_panel_box.add_child(summary)")
	var leave_at := main_text.find("Leave match - Hub")
	check("death summary label before buttons, not clipped",
		summary_at > 0 and leave_at > summary_at)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
