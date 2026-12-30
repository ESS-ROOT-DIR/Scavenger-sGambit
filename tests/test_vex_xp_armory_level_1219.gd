extends SceneTree
## Micheal 2026-12-19: Vex invisible most times, relic at
## 4:30 XP orbs did not magnet, tier-3 weapons/armor gated
## behind The Armory, premium/shards own fancy panels,
## level choices removed, auto-leveling only.
const CW := preload("res://game/class_weapons.gd")
const HudToolkit := preload("res://addons/hud_toolkit/hud_toolkit.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _ranges(body: Node, acc: Array) -> void:
	if body is GeometryInstance3D:
		acc.append((body as GeometryInstance3D).visibility_range_end)
	for c in body.get_children():
		_ranges(c, acc)

func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 900:
		if main._transition_stage < 0 and main._rivals.size() > 0:
			break
		await process_frame
	# Vex: silhouette range 72, detail ranges preserved,
	# creatures keep the flat 44 cull (positive control).
	var vex: Node = null
	for r in main._rivals:
		if str(r.rival_name) == "Vex":
			vex = r
	check("vex in normal roster", vex != null, main._rivals.size())
	var vr: Array = []
	if vex:
		_ranges(vex, vr)
	check("vex silhouette draws to 72m", vr.has(72.0), vr.max())
	check("vex detail ranges preserved",
		vr.has(20.0) or vr.has(32.0), vr)
	check("no rival part culled at old 44m", not vr.has(44.0))
	var cr: Array = []
	if main._creatures.size() > 0:
		_ranges(main._creatures[0], cr)
	check("creature cull stays 44m positive control",
		cr.has(44.0), cr.max() if not cr.is_empty() else -1)
	# XP: far orbs do not magnet normally (control), but
	# act completion collects every orb before relic panel.
	main._xp = 0
	main._level = 1
	var far: Vector3 = main._player.global_position + Vector3(30, 0, 0)
	main._gain_xp(20, far)
	var orbs_before: int = main._xp_orbs.size()
	main._tick_orbitals(0.016)
	check("far orb does not magnet before portal",
		main._xp == 0 and main._xp_orbs.size() == orbs_before,
		[main._xp, main._xp_orbs.size()])
	main._complete_act()
	check("relic moment collects all xp orbs",
		main._xp_orbs.is_empty() and main._xp >= 20,
		[main._xp, main._xp_orbs.size()])
	check("relic panel opens after collect",
		main._panel.visible and main._panel_id == "relic",
		main._panel_id)
	# Armory gate: every tier-3 weapon + top armor gated
	# without it, tier-2/first armor open, all open with it.
	main._meta.unlocks.erase("armory")
	var gated_all := true
	var open_t2 := true
	for class_id in CW.LINES:
		var line: Array = CW.LINES[class_id]
		gated_all = gated_all and main._armory_gated_weapon(str(line[2]))
		open_t2 = open_t2 and not main._armory_gated_weapon(str(line[1]))
	check("every tier3 weapon armory gated", gated_all)
	check("repeater crossbow gated by name",
		main._armory_gated_weapon("repeater_crossbow"))
	check("tier2 weapons open without armory", open_t2)
	var armor_gated := true
	var armor_open := true
	for class_id in CW.ARMOR_LINES:
		var aline: Array = CW.ARMOR_LINES[class_id]
		armor_gated = armor_gated and main._armory_gated_armor(aline.size() - 1, aline)
		armor_open = armor_open and not main._armory_gated_armor(0, aline)
	check("top armor armory gated every class", armor_gated)
	check("first armor open without armory", armor_open)
	main._meta.unlocks.append("armory")
	check("armory purchase opens tier3 and top armor",
		not main._armory_gated_weapon("repeater_crossbow")
		and not main._armory_gated_armor(1, CW.ARMOR_LINES["shield"]))
	main._meta.unlocks.erase("armory")
	# Auto-leveling only: no points, no flash, no choice
	# toast; craft light still wired, skill light dark.
	main._level = 3
	main._xp = 0
	main._collect_xp(65 * 3)
	check("level up auto only no points",
		main._level == 4 and main._skill_tree.points == 0,
		[main._level, main._skill_tree.points])
	check("level toast no skill choice signalling",
		"Level 4:" in main._toast and "Full HP." in main._toast
		and "choose" not in main._toast
		and "skill point" not in main._toast, main._toast)
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	main._touch.cooldowns["skill"] = 1.0
	main._update_phase(false, 0.0)
	check("bag and skill lights never highlight",
		'_touch.cooldowns["craft"] = 0.0' in src
		and float(main._touch.cooldowns["skill"]) == 0.0
		and float(main._touch.cooldowns["craft"]) == 0.0,
		main._touch.cooldowns["skill"])
	# Wallet panels: two separated fancy panels top right.
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var shard_icon := TextureRect.new()
	shard_icon.name = "SoulShardIcon"
	shard_icon.texture = load("res://assets/icons/soul_shard.png")
	shard_icon.custom_minimum_size = Vector2(40, 40)
	var kit = HudToolkit.new()
	var nodes: Dictionary = kit.build(layer,
		Control.new(), Control.new(), shard_icon)
	var pp: PanelContainer = nodes["wallet_a_panel"]
	var sp: PanelContainer = nodes["wallet_b_panel"]
	check("premium and shards own separated panels",
		pp != sp and pp.get_parent() == nodes["wallet_box"]
		and sp.get_parent() == nodes["wallet_box"]
		and pp.get_index() < sp.get_index())
	var pstyle := pp.get_theme_stylebox("panel") as StyleBoxFlat
	var sstyle := sp.get_theme_stylebox("panel") as StyleBoxFlat
	check("wallet panels fancy gold and cyan borders",
		pstyle != null and sstyle != null
		and pstyle.border_color != sstyle.border_color
		and pstyle.corner_radius_top_left >= 12
		and sstyle.corner_radius_top_left >= 12)
	check("shard icon and count inside shard panel",
		shard_icon.get_parent().get_parent() == sp
		and nodes["currency_b_hud"].get_parent().get_parent() == sp
		and nodes["currency_a_hud"].get_parent().get_parent() == pp)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
