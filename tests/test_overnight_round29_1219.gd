extends SceneTree
## Round twenty-nine: Micheal awake feedback.
## Farm rows greyed when gated or short, lit only
## when actionable. Hoe body turned 90 degrees,
## hands on the handle, far hand at the end, low
## hand stretched down the handle. Driveway touches
## the paved road border, never into it. Home
## homestead buttons same style, sizes swapped,
## edit pencil by the face portrait. Play screen
## shard shop + difficulty and Acts classes present
## even if meta is a stale build without
## effective_shards (screen amputation guard).
## Positive controls paired throughout.
const Paths := preload(
	"res://addons/farm_paths/farm_paths.gd")
const Layout := preload("res://game/farm_layout.gd")
const HoeTendAnim := preload(
	"res://addons/hoe_tend_anim/hoe_tend_anim.gd")

const GREY := Color(0.45, 0.45, 0.48)
const GREEN := Color(0.55, 1.0, 0.6)

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakePlayer:
	extends CharacterBody3D
	var facing_yaw := 0.0

class StaleMeta:
	extends RefCounted
	var shards := 7

func _find(root_node: Node, node_name: String) -> Node:
	return root_node.find_child(node_name, true, false)

func _run() -> void:
	await process_frame

	# --- Farm rows: grey gated/short, green actionable.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm.meta.gold = 0
	farm.meta.shards = 0
	farm.meta.embers = 0
	farm.meta.best_act = 1
	farm.meta.victories = 0
	farm.meta.can_tier = 0
	farm.meta.hoe_tier = 0
	farm.meta.has_epic_hoe = false
	farm._show_bag("shop", true)
	for i in 4:
		await process_frame
	var seed_b := _find(farm, "SeedBuyButton_herb") as Button
	var locked_b := _find(farm,
		"SeedBuyButton_shadow_cap") as Button
	var bucket_b := _find(farm, "BucketButton") as Button
	var fert_b := _find(farm, "FertilizerButton") as Button
	check("poor seed row greyed not lit",
		seed_b != null and seed_b.modulate == GREY,
		seed_b.modulate if seed_b else "missing")
	check("act-gated seed row greyed rich or poor",
		locked_b != null and locked_b.modulate == GREY,
		locked_b.modulate if locked_b else "missing")
	check("beat-Normal gated can row greyed",
		bucket_b != null and bucket_b.modulate == GREY,
		bucket_b.modulate if bucket_b else "missing")
	check("short fertilizer row greyed",
		fert_b != null and fert_b.modulate == GREY,
		fert_b.modulate if fert_b else "missing")
	check("greyed rows still tap to explain",
		seed_b != null and not seed_b.disabled
		and bucket_b != null and not bucket_b.disabled)
	# Positive control: rich and ungated lights green.
	farm.meta.gold = 99999
	farm.meta.shards = 9999
	farm.meta.embers = 999
	farm.meta.best_act = 4
	farm.meta.victories = 3
	farm._show_bag("shop", true)
	for i in 4:
		await process_frame
	seed_b = _find(farm, "SeedBuyButton_herb") as Button
	bucket_b = _find(farm, "BucketButton") as Button
	fert_b = _find(farm, "FertilizerButton") as Button
	check("control affordable seed row lit green",
		seed_b != null and seed_b.modulate == GREEN,
		seed_b.modulate if seed_b else "missing")
	check("control ungated can row lit green",
		bucket_b != null and bucket_b.modulate == GREEN,
		bucket_b.modulate if bucket_b else "missing")
	check("control affordable fertilizer lit green",
		fert_b != null and fert_b.modulate == GREEN,
		fert_b.modulate if fert_b else "missing")
	# Craft rows: ingredients in hand but bag full at
	# the consumable cap is not actionable, stays grey.
	farm.meta.farm_herbs = 99
	farm.meta.potion_items = []
	for i in 999:
		farm.meta.potion_items.append({"tier": "battle_elixir"})
	farm._show_bag("craft", true)
	for i in 4:
		await process_frame
	var brew_b := _find(farm, "BrewElixirButton") as Button
	check("brew greyed when elixir bag full",
		brew_b != null and brew_b.modulate == GREY,
		brew_b.modulate if brew_b else "missing")
	farm.meta.potion_items = []
	farm._show_bag("craft", true)
	for i in 4:
		await process_frame
	brew_b = _find(farm, "BrewElixirButton") as Button
	check("control brew lit with herbs and room",
		brew_b != null and brew_b.modulate == GREEN,
		brew_b.modulate if brew_b else "missing")
	farm.queue_free()
	await process_frame

	# --- Driveway touches road border, never into it.
	var anchors := {
		"hut": Layout.hut_at(),
		"forge": Layout.forge_at(),
		"mailbox": Layout.MAILBOX_AT,
		"spawn": Layout.SPAWN_AT,
		"tiki": Vector2(0, -16),
		"dock": Vector2(-18, -6),
	}
	var routes := Paths.routes(anchors)
	var road: Array = routes["road"]["points"]
	var drive: Array = routes["driveway"]["points"]
	var road_z: float = road[0].y
	var half := Paths.ROAD_WIDTH * 0.5
	check("driveway starts at road border",
		absf(absf(drive[0].y - road_z) - half) < 0.05,
		[drive[0], road_z, half])
	var inside := false
	for p in drive:
		if absf(p.y - road_z) < half - 0.01:
			inside = true
	check("no driveway point inside paved road", not inside,
		drive[0])
	check("control road still full width paved",
		routes["road"]["kind"] == "paved"
		and absf(float(routes["road"]["width"])
			- Paths.ROAD_WIDTH) < 0.001)

	# --- Hoe: body 90 degrees, hands on handle.
	var pose := HoeTendAnim.pose_at(
		HoeTendAnim.PERIOD * HoeTendAnim.BITE_PHASE)
	check("pose turns body ninety degrees",
		absf(absf(float(pose.get("body_yaw", 0.0)))
			- PI * 0.5) < 0.01,
		pose.get("body_yaw", "missing"))
	check("far grip at handle end low grip down handle",
		float(pose.get("grip_far_y", -9.0)) > 0.0
		and float(pose.get("grip_low_y", 9.0)) < -0.6,
		[pose.get("grip_far_y"), pose.get("grip_low_y")])
	var player := FakePlayer.new()
	root.add_child(player)
	var rig := Node3D.new()
	rig.name = "Character"
	# Real farm rig proportions (round 149): visual
	# offset 0.85, root at feet, hip joints 0.939 up,
	# shoulders 1.459.
	rig.position.y = -0.85
	var visual := Node3D.new()
	visual.position.y = 0.85
	player.add_child(visual)
	visual.add_child(rig)
	for side_name in ["ArmL", "ArmR"]:
		var arm := Node3D.new()
		arm.name = side_name
		arm.position = Vector3(
			-0.233 if side_name == "ArmL" else 0.233,
			1.459, 0)
		rig.add_child(arm)
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0, -0.336, 0)
		arm.add_child(elbow)
		var hand := Node3D.new()
		hand.name = "Hand"
		hand.position = Vector3(0, -0.3395, 0)
		elbow.add_child(hand)
	for joint_name in ["Head", "LegL", "LegR"]:
		var joint := Node3D.new()
		joint.name = joint_name
		if joint_name != "Head":
			joint.position = Vector3(
				-0.103 if joint_name == "LegL" else 0.103,
				0.939, 0)
		rig.add_child(joint)
		if joint_name != "Head":
			var knee := Node3D.new()
			knee.name = "Knee"
			knee.position = Vector3(0, -0.444, 0)
			joint.add_child(knee)
			var foot := Node3D.new()
			foot.name = "Foot"
			foot.position = Vector3(0, -0.470, 0)
			knee.add_child(foot)
	var hoe := Node3D.new()
	root.add_child(hoe)
	var anim = HoeTendAnim.new()
	anim.setup(root, player)
	anim.apply(player, hoe,
		HoeTendAnim.PERIOD * HoeTendAnim.BITE_PHASE,
		0.016, 0.42)
	await process_frame
	check("rig yawed ninety degrees to hoe",
		absf(absf(rig.rotation.y) - PI * 0.5) < 0.01,
		rig.rotation)
	var hand_l := _find(player, "Hand") as Node3D
	var arm_l := _find(player, "ArmL") as Node3D
	var arm_r := _find(player, "ArmR") as Node3D
	var hand_r := arm_r.find_child("Hand", true,
		false) as Node3D
	var grip_far := hoe.to_global(Vector3(0,
		float(pose.get("grip_far_y", 0.0)), 0))
	var grip_low := hoe.to_global(Vector3(0,
		float(pose.get("grip_low_y", 0.0)), 0))
	var d_l_far := hand_l.global_position.distance_to(grip_far)
	var d_l_low := hand_l.global_position.distance_to(grip_low)
	var d_r_far := hand_r.global_position.distance_to(grip_far)
	var d_r_low := hand_r.global_position.distance_to(grip_low)
	check("both hands on handle grips",
		minf(d_l_far, d_l_low) < 0.14
		and minf(d_r_far, d_r_low) < 0.14,
		[d_l_far, d_l_low, d_r_far, d_r_low])
	check("hands split end and low grips",
		(d_l_low < d_l_far) != (d_r_low < d_r_far),
		[d_l_far, d_l_low, d_r_far, d_r_low])
	var elbow_l := arm_l.find_child("Elbow", true,
		false) as Node3D
	var elbow_r := arm_r.find_child("Elbow", true,
		false) as Node3D
	var low_elbow := elbow_l if d_l_low < d_l_far \
		else elbow_r
	var far_elbow := elbow_r if d_l_low < d_l_far \
		else elbow_l
	check("low arm stretched less bent than far arm",
		absf(low_elbow.rotation.x)
			< absf(far_elbow.rotation.x),
		[low_elbow.rotation.x, far_elbow.rotation.x])
	anim.clear()
	check("clear restores rig yaw",
		rig.rotation == Vector3.ZERO, rig.rotation)
	player.queue_free()
	hoe.queue_free()
	await process_frame

	# --- Home homestead panel buttons + portrait edit.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 10:
		await process_frame
	var farm_b := _find(hub, "FarmPanelButton") as Button
	var scav_b := _find(hub, "YourScavengerButton") as Button
	check("home farm and scavenger buttons present",
		farm_b != null and scav_b != null)
	if farm_b and scav_b:
		check("box sizes swapped farm small scavenger big",
			absf(farm_b.custom_minimum_size.y - 48.0) < 0.1
			and absf(scav_b.custom_minimum_size.y
				- 52.0) < 0.1,
			[farm_b.custom_minimum_size,
				scav_b.custom_minimum_size])
		var fs := farm_b.get_theme_stylebox("normal") \
			as StyleBoxFlat
		var ss := scav_b.get_theme_stylebox("normal") \
			as StyleBoxFlat
		check("buttons similar style same family",
			fs != null and ss != null
			and fs.bg_color == ss.bg_color
			and fs.border_color == ss.border_color
			and farm_b.get_theme_font_size("font_size")
				== scav_b.get_theme_font_size("font_size"),
			[fs.bg_color if fs else "none",
				ss.bg_color if ss else "none"])
	var edit_b := _find(hub, "ProfileEditButton") as Button
	var avatar := _find(hub, "ProfileAvatar") as Control
	check("small edit icon by face portrait",
		edit_b != null and avatar != null
		and edit_b.custom_minimum_size.x <= 48.0
		and edit_b.custom_minimum_size.y <= 48.0,
		edit_b.custom_minimum_size if edit_b else "missing")
	hub.queue_free()
	await process_frame

	# --- Play / Acts screens never amputated.
	var matches = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 10:
		await process_frame
	var shop_found := false
	for node in matches.find_children("*", "Button",
			true, false):
		if (node as Button).text.begins_with("Shard Shop"):
			shop_found = (node as Button).visible
	var slider := _find(matches,
		"DifficultyNormal") as Control
	check("play screen shard shop present",
		shop_found)
	check("play screen difficulty present",
		slider != null and slider.visible)
	matches._show_classes(false)
	for i in 6:
		await process_frame
	var class_names := []
	for node in matches.find_children("*", "Button",
			true, false):
		class_names.append((node as Button).text)
	var classes_ok := true
	for title in ["Atlas", "Artemis", "Zephyr", "Vulcan",
			"Merlin", "Vesta", "Lilith", "Wukong",
			"Hyperion"]:
		if title not in class_names:
			classes_ok = false
	check("acts screen all nine classes present",
		classes_ok, class_names)
	# Stale meta guard: no effective_shards method,
	# shard count falls back instead of aborting.
	var stale := StaleMeta.new()
	matches._meta = stale
	var fallback_ok := false
	if matches.has_method("_shards"):
		fallback_ok = int(matches.call("_shards")) == 7
	check("stale meta shard count falls back",
		fallback_ok)
	matches.queue_free()
	await process_frame

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()
