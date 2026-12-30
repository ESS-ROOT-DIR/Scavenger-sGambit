extends SceneTree
## HUD toolkit pin (modular chunk 2, 2026-12-18):
## extraction from main.gd, no behavior change. Fixture
## nodes/state in, render out: unit frame geometry, bubble
## overlay right-to-left, XP segments flanking badge, live
## gate, hotbar construction/hooks/refresh, main dispatch.
const Toolkit := preload("res://addons/hud_toolkit/hud_toolkit.gd")

var failures := 0
var consumables: Array = []
var slots: Array = []

class FakeBag:
	extends Node
	signal changed
	var items := {}
	func count(_id: String) -> int:
		return 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var minimap := Control.new()
	var kit = Toolkit.new()
	kit.portrait_path_template = \
		"res://assets/icons/portrait_%s.png"
	kit.default_title = "Atlas"
	var nodes: Dictionary = kit.build(layer, Control.new(), minimap)
	# Construction: names, order, pinned geometry.
	check("hud nodes built", nodes["hud"] != null
		and nodes["hp_bar"] != null and nodes["xp_bar"] != null
		and nodes["unit_nodes"].size() > 10, nodes.keys())
	check("layer order hud gem buffs minimap unit",
		layer.get_child(0) == nodes["hud"]
		and layer.get_child(1) == nodes["wallet_box"]
		and layer.get_child(2) == nodes["buff_box"]
		and layer.get_child(3) == minimap
		and layer.get_child(4) == nodes["unit_root"])
	var badge: Panel = nodes["unit_root"].get_node("level_badge")
	check("badge 50px centered xp",
		badge.size == Vector2(50, 50)
		and badge.position + badge.size * 0.5 == Vector2(296, 127)
		and nodes["xp_bar"].position.y + 5.0 == 127.0,
		[badge.position, badge.size, nodes["xp_bar"].position])
	check("shield hidden at build",
		not nodes["shield_overlay"].visible
		and not nodes["shield_gloss"].visible)
	# Update: state dict paints, bubble grows right-to-left.
	var applied: String = kit.update(nodes, {
		"health": 72.0, "max_health": 100.0, "bubble": 35.0,
		"started": true, "revealed": true, "run_over": false,
		"hub_mode": false, "class_title": "Atlas",
		"class_id": "shield", "portrait_class": "",
		"level": 3, "xp": 65, "xp_per_level": 65,
		"dash_frac": 0.5, "currency_a": 7,
		"hud_text": "Act 1  Meadow  3:31"})
	check("update hp bubble label", nodes["hp_bar"].value == 72.0
		and nodes["hp_label"].text == "72 / 100  +35"
		and nodes["class_label"].text == "Atlas"
		and nodes["xp_level_label"].text == "3",
		nodes["hp_label"].text)
	var overlay: Panel = nodes["shield_overlay"]
	check("bubble overlay right pinned grows left",
		overlay.visible and absf(overlay.size.x - 116.2) < 0.01
		and absf(overlay.position.x + overlay.size.x - 462.0) < 0.01,
		[overlay.position, overlay.size])
	check("xp segments flank badge",
		nodes["xp_fill"].size.x > 0.0
		and nodes["xp_fill"].position.x + nodes["xp_fill"].size.x == 271.0
		and nodes["xp_fill_r"].position.x == 321.0,
		[nodes["xp_fill"].position, nodes["xp_fill"].size])
	check("update gem dash hud portrait",
		nodes["currency_a_hud"].text == "7" and nodes["wallet_box"].visible
		and nodes["dash_bar"].value == 0.5
		and nodes["hud"].text == "Act 1  Meadow  3:31"
		and applied == "shield", applied)
	# Zero bubble hides overlay; portrait unchanged returns "".
	applied = kit.update(nodes, {
		"health": 100.0, "max_health": 100.0, "bubble": 0.0,
		"started": true, "revealed": true,
		"class_title": "Atlas", "class_id": "shield",
		"portrait_class": "shield", "level": 3, "xp": 0,
		"xp_per_level": 65, "currency_a": 7, "hud_text": "x"})
	check("zero bubble hides, portrait cached",
		not overlay.visible and applied == ""
		and nodes["hp_label"].text == "100 / 100", applied)
	# Live gate.
	var touch := Control.new()
	layer.add_child(touch)
	var pause_btn := Button.new()
	layer.add_child(pause_btn)
	var hotbar_stub := Control.new()
	layer.add_child(hotbar_stub)
	kit.set_live(nodes, hotbar_stub, touch, minimap, pause_btn,
		true, false, false, false, false)
	check("live gate shows hud hotbar unit",
		hotbar_stub.visible and nodes["hud"].visible
		and touch.visible and minimap.visible and pause_btn.visible
		and nodes["hp_bar"].visible and nodes["xp_bar"].visible)
	kit.set_live(nodes, hotbar_stub, touch, minimap, pause_btn,
		false, true, false, false, false)
	check("farm gate hud touch only",
		not hotbar_stub.visible and nodes["hud"].visible
		and touch.visible and not minimap.visible
		and not nodes["hp_bar"].visible)
	# Hotbar construction, hooks, refresh, touch on top.
	var bag := FakeBag.new()
	root.add_child(bag)
	var player := Node3D.new()
	root.add_child(player)
	await process_frame
	var hotbar: Control = kit.build_hotbar(layer, touch, bag,
		player,
		func(id: String) -> void: consumables.append(id),
		func(i: int, id: String) -> void: slots.append([i, id]))
	await process_frame
	check("hotbar built touch on top",
		hotbar.get_child_count() == 7
		and layer.get_child(layer.get_child_count() - 1) == touch,
		hotbar.get_child_count())
	hotbar.consumable_requested.emit("bandage")
	hotbar.slot_used.emit(0, "fists")
	check("hotbar hooks fire", consumables == ["bandage"]
		and slots == [[0, "fists"]], [consumables, slots])
	kit.refresh_hotbar(hotbar)
	kit.refresh_hotbar(null)
	check("hotbar refresh safe", true)
	# Main dispatch only: no HUD construction mass left.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main dispatches, addon owns hud",
		"_hud_toolkit.build(layer" in main_text
		and "_hud_toolkit.update(_hud_nodes" in main_text
		and "_hud_toolkit.set_live(_hud_nodes" in main_text
		and "_hud_toolkit.build_hotbar(layer" in main_text
		and "unit_frame_root" not in main_text
		and "shield_overlay_gloss" in main_text)
	print("failures: ", failures)
	quit(1 if failures else 0)
