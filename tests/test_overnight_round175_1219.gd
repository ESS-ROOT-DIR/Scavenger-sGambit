extends SceneTree
## Round175 alignment slice15: duplicate invented
## tools beam_stack_pips, loot_chest_toolkit,
## crafting_hotbar_toolkit synced byte-identical.
## Shipped stack counts, chest contents and kit
## law, bag lines, panel geometry exact through
## named adapters outside the synced files.
var BeamPips: Variant = load(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")
var LootKit: Variant = load(
	"res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")
var CraftKit: Variant = load(
	"res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")

var passes := 0
var failures := 0
var rows: Array = []

class FakeBag:
	extends RefCounted
	var items := {}
	func count(id: String) -> int:
		return int(items.get(id, 0))

class JunkBag:
	extends RefCounted
	var items := {}
	func count(id: String) -> Variant:
		return items.get(id, 0)

class WrongBag:
	extends RefCounted
	func count(_a: Variant, _b: Variant) -> int:
		return 9

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _texts(box: Node) -> Array:
	var out: Array = []
	for child in box.get_children():
		if child is Label or child is Button:
			out.append(str(child.text))
	return out

func _panel_button(text: String, enabled: bool,
		_action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	rows.append([text, enabled])
	return button

func _manifest_row(addon: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	if parsed is Dictionary:
		var addons: Variant = parsed.get("addons", {})
		if addons is Dictionary:
			var row: Variant = addons.get(addon, {})
			if row is Dictionary:
				return row
	return {}

func _identical_row(addon: String) -> bool:
	var row := _manifest_row(addon)
	return str(row.get("status", "")) == "identical" \
		and str(row.get("vendored_from", "")) == "b1d69a3" \
		and FileAccess.file_exists(
			"res://addons/%s/plugin.cfg" % addon)

func _init() -> void:
	var has_shell := FileAccess.file_exists(
		"res://addons/beam_stack_pips/plugin.cfg") \
		and FileAccess.file_exists(
			"res://addons/loot_chest_toolkit/plugin.cfg") \
		and FileAccess.file_exists(
			"res://addons/crafting_hotbar_toolkit/plugin.cfg")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	var loot_adapter: Variant = null
	if FileAccess.file_exists(
			"res://game/loot_chest_adapter.gd"):
		loot_adapter = load(
			"res://game/loot_chest_adapter.gd")
	var loot_policy: Variant = loot_adapter \
		if loot_adapter != null else LootKit

	# Beam pips: shipped counts and geometry.
	var pips: Node3D = BeamPips.new()
	root.add_child(pips)
	await process_frame
	var positions: Array = []
	for pip in pips.get_children():
		positions.append(snappedf(pip.position.x, 0.001))
	check("beam pip cap hold row geometry exact",
		BeamPips.MAX_PIPS == 5
		and BeamPips.HOLD_SECONDS == 0.3
		and pips.get_child_count() == 5
		and positions == [-0.56, -0.28, 0.0, 0.28, 0.56]
		and pips.process_mode == Node.PROCESS_MODE_PAUSABLE,
		positions)
	pips.show_stacks(Vector3(1, 2, 3), 3)
	var three_lit: bool = pips.lit_count() == 3 \
		and pips.global_position == Vector3(1, 2, 3)
	pips.show_stacks(Vector3(1, 2, 3), 9)
	var cap_lit: bool = pips.lit_count() == 5
	pips.show_stacks(Vector3(1, 2, 3), 0)
	check("beam stack counts three cap dark exact",
		three_lit and cap_lit and pips.lit_count() == 0)
	pips.show_stacks(Vector3(1, 2, 3), 3)
	pips.show_stacks(Vector3(NAN, 0, 0), 5)
	pips._process(NAN)
	pips._process(INF)
	pips._process(-1.0)
	var held: bool = pips.lit_count() == 3 \
		and pips.global_position == Vector3(1, 2, 3)
	pips._process(0.1)
	var still_lit: bool = pips.lit_count() == 3
	pips._process(0.25)
	check("beam hold pausable junk delta nan target",
		held and still_lit and pips.lit_count() == 0)
	var pip_mesh: MeshInstance3D = pips.get_child(0)
	var pip_mat: StandardMaterial3D = \
		pip_mesh.material_override
	var sphere: SphereMesh = pip_mesh.mesh
	var emission_ok: bool
	if has_shell:
		emission_ok = pip_mat.emission == pip_mat.albedo_color \
			and main_src.find("_make_beam_pips") >= 0 \
			and main_src.find("Color(0.4, 0.8, 1.0)") >= 0 \
			and main_src.find("_beam_pips.configure") < 0
	else:
		emission_ok = pip_mat.emission == Color(0.4, 0.8, 1.0)
	check("beam pip material shipped emission adapter",
		_near(sphere.radius, 0.11) and _near(sphere.height, 0.22)
		and pip_mat.albedo_color == Color(0.55, 0.88, 1.0)
		and pip_mat.emission_energy_multiplier == 2.0
		and pip_mat.shading_mode \
			== BaseMaterial3D.SHADING_MODE_UNSHADED
		and pip_mesh.cast_shadow \
			== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		and emission_ok,
		[pip_mat.albedo_color, pip_mat.emission])
	if has_shell:
		var tuned: Node3D = BeamPips.new()
		root.add_child(tuned)
		await process_frame
		tuned.configure({"max_pips": 3, "hold_seconds": 1.0})
		tuned.show_stacks(Vector3.ZERO, 9)
		var tuned_lit: bool = tuned.lit_count() == 3 \
			and tuned.get_child_count() == 3
		tuned._process(0.5)
		var tuned_held: bool = tuned.lit_count() == 3
		tuned.clear()
		check("beam catalog configure clear exact",
			tuned_lit and tuned_held
			and tuned.lit_count() == 0)
		tuned.show_stacks(Vector2(1, 2), "3")
		var string_lit: bool = tuned.lit_count() == 3 \
			and tuned.global_position == Vector3(1, 0, 2)
		tuned.show_stacks(Vector3(1000000000, 0, 0), 2.9)
		var clamped: bool = tuned.lit_count() == 2 \
			and tuned.global_position.x == 100000.0
		tuned.show_stacks(Vector3.ZERO, true)
		check("beam junk stacks targets inert clamped",
			string_lit and clamped
			and tuned.lit_count() == 0)
		var junk_cfg: Node3D = BeamPips.new()
		root.add_child(junk_cfg)
		await process_frame
		junk_cfg.configure({" max_pips ": 2,
			"max_pips": 4, "color": "red",
			"hold_seconds": NAN})
		junk_cfg.show_stacks(Vector3.ZERO, 9)
		var junk_lit: bool = junk_cfg.lit_count() == 4 \
			and junk_cfg.get_child_count() == 4
		junk_cfg._hold_left = NAN
		junk_cfg._process(0.01)
		var poison_cleared: bool = junk_cfg.lit_count() == 0
		junk_cfg.max_pips = 500
		junk_cfg.configure({})
		junk_cfg.show_stacks(Vector3.ZERO, 99)
		check("beam junk config direct vars sanitized",
			junk_lit and poison_cleared
			and junk_cfg.get_child_count() == 64
			and junk_cfg.lit_count() == 64,
			[junk_cfg.get_child_count(),
				junk_cfg.lit_count()])
	else:
		for n in ["beam catalog configure clear exact",
				"beam junk stacks targets inert clamped",
				"beam junk config direct vars sanitized"]:
			check(n, false, "catalog form absent")
	check("beam manifest identical plugin shell",
		_identical_row("beam_stack_pips"))

	# Loot chest: spawn, contents, channel, paint exact.
	check("chest expected counts shipped exact",
		_near(loot_policy.expected_count(0.0), 0.25)
		and _near(loot_policy.expected_count(0.005), 0.8)
		and _near(loot_policy.expected_count(0.01), 1.35)
		and _near(loot_policy.expected_count(0.02), 2.45))
	var count_rng := _rng(42)
	var counts: Array = []
	for i in 12:
		counts.append(loot_policy.roll_count(0.02, 9,
			count_rng))
	check("chest seeded count stream exact",
		counts == [3, 2, 3, 3, 2, 3, 2, 3, 3, 2, 3, 3]
		and loot_policy.roll_count(0.10, 3, count_rng) <= 3
		and loot_policy.roll_count(0.02, 0, count_rng) == 0,
		counts)
	var loot_rng := _rng(777)
	var loot0: Dictionary = loot_policy.roll_loot(0, loot_rng)
	var next_roll := loot_rng.randf()
	var loot3: Dictionary = loot_policy.roll_loot(3,
		_rng(777))
	var loot_seed: Dictionary = loot_policy.roll_loot(0,
		_rng(12345))
	check("chest loot contents seeded stream exact",
		loot0 == {"gold": 290, "shards": 16, "jewels": 3,
			"mithril": 1, "bandage": 2, "cooked_meat": 1,
			"relic_event": false, "adorn_event": false}
		and _near(next_roll, 0.42997443675995)
		and loot3 == {"gold": 515, "shards": 28,
			"jewels": 4, "mithril": 1, "bandage": 2,
			"cooked_meat": 1, "relic_event": false,
			"adorn_event": false}
		and loot_seed == {"gold": 253, "shards": 15,
			"jewels": 2, "mithril": 1, "bandage": 1,
			"cooked_meat": 1, "relic_event": true,
			"adorn_event": true},
		[loot0, next_roll, loot3, loot_seed])
	var channel := {"progress": 0.0, "opened": false}
	var channel_steps: Array = []
	channel_steps.append(LootKit.channel_tick(
		channel, 1.0, 2.4, false))
	channel_steps.append(float(channel["progress"]))
	channel_steps.append(LootKit.channel_tick(
		channel, 0.1, 1.0, true))
	channel_steps.append(float(channel["progress"]))
	channel["progress"] = 0.5
	channel_steps.append(LootKit.channel_tick(
		channel, 0.2, 9.0, false))
	channel_steps.append(float(channel["progress"]))
	channel["progress"] = 0.99
	channel_steps.append(LootKit.channel_tick(
		channel, 0.1, 1.0, false))
	channel_steps.append(LootKit.channel_tick(
		channel, 0.1, 9.0, true))
	check("chest channel five second sequence exact",
		channel_steps == ["channeling", 0.2,
			"interrupted", 0.0, "interrupted", 0.4,
			"opened", "opened"]
		and bool(channel["opened"]), channel_steps)
	var parts: Dictionary = LootKit.build_chest()
	var chest_root: Node3D = parts["root"]
	root.add_child(chest_root)
	await process_frame
	loot_policy.paint_channel(parts, 0.25, false)
	var paint25: Array = [(parts["bar"] as Node3D).scale.x,
		(parts["lid"] as Node3D).rotation.x,
		(parts["lid"] as Node3D).position.y]
	loot_policy.paint_channel(parts, 0.75, false)
	var paint75: Array = [(parts["bar"] as Node3D).scale.x,
		(parts["lid"] as Node3D).rotation.x,
		(parts["lid"] as Node3D).position.y]
	loot_policy.paint_channel(parts, 1.0, true)
	check("chest depleting paint rattle lid exact",
		_near(paint25[0], 0.75)
		and _near(paint25[1], -0.09158)
		and _near(paint25[2], 0.57)
		and _near(paint75[0], 0.25)
		and _near(paint75[1], -0.28473)
		and _near(paint75[2], 0.61)
		and not (parts["bar"] as Node3D).visible
		and _near((parts["lid"] as Node3D).rotation.x, -1.9)
		and _near((parts["lid"] as Node3D).position.y, 0.55),
		[paint25, paint75])
	var names: Array = []
	var stack: Array = [chest_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		names.append(str(node.name))
		for child in node.get_children():
			stack.append(child)
	var glow: OmniLight3D = chest_root.get_node("ChestGlow")
	var body: MeshInstance3D = chest_root.get_node("ChestBody")
	var body_mat: StandardMaterial3D = body.material_override
	check("chest visual parts colors glow exact",
		"ChestLidTrim" in names and "ChestGem" in names
		and "ChestLock" in names and "ChestBand" in names
		and "ChestCorner" in names
		and body_mat.albedo_color == Color(0.20, 0.06, 0.38)
		and glow.light_color == Color(0.65, 0.35, 1.0)
		and _near(glow.light_energy, 1.4)
		and glow.omni_range == 4.5,
		[names, body_mat.albedo_color, glow.light_color, glow.light_energy, glow.omni_range])
	if has_shell:
		check("chest junk spawn loot inert",
			loot_policy.roll_loot(0, null).is_empty()
			and LootKit.roll_loot("junk", _rng(1)).is_empty()
			and LootKit.roll_loot(func(_a, _b): return {},
				_rng(1)).is_empty()
			and _near(loot_policy.expected_count(NAN), 0.25)
			and LootKit.roll_count(NAN, 9, _rng(1)) == 0
			and LootKit.pick_spots([1, 2], 2, null) == [1, 2])
		var junk_state := {"progress": NAN,
			"opened": "yes"}
		var junk_tick: String = LootKit.channel_tick(
			junk_state, NAN, NAN, false)
		var fresh: Dictionary = LootKit.new_state(
			{"seconds": "junk", "radius": -1})
		check("chest junk channel state defaults inert",
			junk_tick == "idle"
			and float(junk_state["progress"]) == 0.0
			and fresh["seconds"] == 5.0
			and fresh["radius"] == 2.4
			and fresh["decay_per_second"] == 0.5
			and fresh["interrupt_decay_multiplier"] == 4.0,
			[junk_state, fresh])
		var impostor := {"bar": Node3D.new(),
			"bar_bg": "junk", "lid": Node3D.new()}
		(impostor["bar"] as Node3D).visible = false
		loot_policy.paint_channel(impostor, NAN, false)
		var junk_parts: Dictionary = LootKit.build_chest(
			{"body_color": "junk", "glow_energy": INF,
				"light_range": NAN, "bar_height": 999})
		var junk_root: Node3D = junk_parts["root"]
		root.add_child(junk_root)
		var junk_glow: OmniLight3D = \
			junk_root.get_node("ChestGlow")
		check("chest junk paint build config inert",
			not (impostor["bar"] as Node3D).visible
			and junk_glow.omni_range == 4.5
			and (junk_parts["bar"] as Node3D).position.y <= 100.0,
			[(impostor["bar"] as Node3D).visible,
				junk_glow.omni_range,
				(junk_parts["bar"] as Node3D).position.y])
		junk_root.free()
	else:
		for n in ["chest junk spawn loot inert",
				"chest junk channel state defaults inert",
				"chest junk paint build config inert"]:
			check(n, false, "catalog form absent")
	check("chest manifest adapter kit law exact",
		_identical_row("loot_chest_toolkit")
		and loot_adapter != null
		and main_src.find("LootChestAdapter.roll_count") >= 0
		and main_src.find("LootChestAdapter.roll_loot") >= 0
		and main_src.find("LootChestAdapter.paint_channel") >= 0
		and main_src.find("no random") >= 0
		and main_src.find("never removes or replaces") >= 0
		and main_src.find("+2 jewels (relic kit full)") >= 0)

	# Crafting hotbar panels: defaults and shipped rows.
	var craft: Variant = CraftKit.new() if has_shell else CraftKit
	var table: Array = craft.get("bag_item_names") \
		if has_shell else CraftKit.BAG_ITEM_NAMES
	check("craft defaults table empty relics font exact",
		table.size() == 23
		and table[0] == ["wood", "Pine Wood"]
		and table[5] == ["mithril", "Mithril"]
		and table[7] == ["herb", "Herbs"]
		and table[-1] == ["fang", "Fang"]
		and (not has_shell or (craft.empty_text == "Empty"
			and craft.collection_label == "Relics"
			and craft.font_size == 20)),
		table)
	var bag := FakeBag.new()
	bag.items = {"wood": 3, "stone": 0, "herb": 5,
		"bandage": 2, "cooked_meat": 1, "mithril": 1,
		"cooked_venison": 2, "fang_amulet": 1}
	var lines: Array = craft.bag_lines(bag)
	check("craft bag lines materials only exact",
		lines == ["Pine Wood x3", "Mithril x1",
			"Herbs x5"]
		and craft.bag_lines(FakeBag.new()).is_empty()
		and craft.bag_lines(null).is_empty(), lines)
	var box := VBoxContainer.new()
	root.add_child(box)
	craft.build_craft_panel(box, lines, "Atlas",
		["Blood Pact", "Dash Nova"])
	var tally: Label = box.get_child(0)
	var bare := VBoxContainer.new()
	root.add_child(bare)
	craft.build_craft_panel(bare, [], "Atlas", [])
	check("craft backpack tally relics empty exact",
		_texts(box) == ["\n".join(PackedStringArray(lines)),
			"Atlas Relics: Blood Pact, Dash Nova"]
		and _texts(bare) == ["Empty"]
		and tally.get_theme_font_size("font_size") == 20
		and tally.autowrap_mode \
			== TextServer.AUTOWRAP_WORD_SMART,
		[_texts(box), _texts(bare)])
	rows.clear()
	craft.build_bag_panel(lines, _panel_button)
	var bag_rows: Array = rows.duplicate()
	rows.clear()
	craft.build_bag_panel([], _panel_button)
	check("craft bag panel rows disabled empty exact",
		bag_rows == [["Pine Wood x3", false],
			["Mithril x1", false], ["Herbs x5", false]]
		and rows == [["Empty", false]],
		[bag_rows, rows])
	if has_shell:
		var junk_bag := JunkBag.new()
		junk_bag.items = {"wood": "3", "mithril": NAN,
			"herb": true, "stone": 10000000000}
		var junk_lines: Array = craft.bag_lines(junk_bag)
		check("craft junk bag counts cleaned capped",
			junk_lines == ["Pine Wood x3",
				"Stone x1000000000"]
			and craft.bag_lines(WrongBag.new()).is_empty()
			and craft.bag_lines("junk").is_empty(),
			junk_lines)
		var junk_box := VBoxContainer.new()
		root.add_child(junk_box)
		craft.build_craft_panel(junk_box,
			["", "  Pine Wood x3  ", 7], "", ["", "Relic"])
		rows.clear()
		craft.build_bag_panel(["", 7], _panel_button)
		var junk_rows: Array = rows.duplicate()
		craft.build_bag_panel(lines, Callable())
		craft.build_craft_panel(null, lines, "Atlas", [])
		check("craft junk lines factory box inert",
			_texts(junk_box) == ["  Pine Wood x3  \n7",
				"Relics: Relic"]
			and junk_rows == [["7", false]],
			[_texts(junk_box), junk_rows])
		var tuned_craft: Variant = CraftKit.new()
		tuned_craft.bag_item_names = [["junk"],
			["wood", "Caller Wood"]]
		tuned_craft.empty_text = "  "
		tuned_craft.collection_label = ""
		tuned_craft.font_size = NAN
		var tuned_box := VBoxContainer.new()
		root.add_child(tuned_box)
		tuned_craft.build_craft_panel(tuned_box, [],
			"Atlas", ["Relic"])
		var tuned_label: Label = tuned_box.get_child(0)
		check("craft junk vars table defaults restored",
			tuned_craft.bag_lines(bag) == ["Caller Wood x3"]
			and _texts(tuned_box) == ["Empty",
				"Atlas: Relic"]
			and tuned_label.get_theme_font_size("font_size") == 20,
			_texts(tuned_box))
	else:
		for n in ["craft junk bag counts cleaned capped",
				"craft junk lines factory box inert",
				"craft junk vars table defaults restored"]:
			check(n, false, "catalog form absent")
	check("craft manifest adapter instance exact",
		_identical_row("crafting_hotbar_toolkit")
		and main_src.find("var _crafting_hotbar :=") >= 0
		and main_src.find("_crafting_hotbar.bag_lines(_bag)") >= 0
		and main_src.find(
			"_crafting_hotbar.build_craft_panel(_panel_box") >= 0
		and main_src.find(
			"_crafting_hotbar.build_bag_panel(") >= 0)
	var hotbar_src := FileAccess.get_file_as_string(
		"res://addons/ui/hotbar.gd")
	var touch_src := FileAccess.get_file_as_string(
		"res://game/touch_controls.gd")
	check("hotbar square action round geometry pinned",
		hotbar_src.find(
			"custom_minimum_size = Vector2(56, 56)") >= 0
		and hotbar_src.find("button.size = Vector2(slot, slot)") >= 0
		and hotbar_src.find("set_corner_radius_all(12)") >= 0
		and touch_src.find("func _draw_round_button") >= 0
		and touch_src.find("draw_circle(at") >= 0
		and touch_src.find("\"attack\": {\"label\": \"Attack\", \"radius\": 62.0") >= 0)

	print("failures: ", failures)
	quit(1 if failures else 0)
