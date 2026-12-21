extends SceneTree
## Round fifty-two (Micheal 2026-12-20 10:08 EST):
## "click on grey thing, that can't be crafted, right?
## click on it and a pop-up with the recipe, just the
## recipe (we can look in our bags as needed) is shown,
## click anywhere else to close. hoeing elbow bending
## wrong way."
const HoeTendAnim := preload(
	"res://addons/hoe_tend_anim/hoe_tend_anim.gd")
const FishingPose := preload(
	"res://addons/fishing_pose/fishing_pose.gd")
const WateringPose := preload(
	"res://addons/watering_pose/watering_pose.gd")

class FakePlayer:
	extends CharacterBody3D
	var facing_yaw := 0.0

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# --- Hoe elbow: elbows point back, never forward.
	var player := FakePlayer.new()
	root.add_child(player)
	var rig := Node3D.new()
	rig.name = "Character"
	player.add_child(rig)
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
		rig.add_child(joint)
		if joint_name != "Head":
			var knee := Node3D.new()
			knee.name = "Knee"
			joint.add_child(knee)
	var hoe := Node3D.new()
	root.add_child(hoe)
	var anim = HoeTendAnim.new()
	anim.setup(root, player)
	for phase in [0.0, 0.30, 0.46, 0.68, 0.92]:
		anim.apply(player, hoe,
			HoeTendAnim.PERIOD * phase, 0.016, 0.42)
		await process_frame
		# Body front after the 90 degree turn.
		var front: Vector3 = -rig.global_transform.basis.z
		front.y = 0.0
		front = front.normalized()
		for side_name in ["ArmL", "ArmR"]:
			var arm := player.find_child(side_name,
				true, false) as Node3D
			var elbow := arm.find_child("Elbow",
				true, false) as Node3D
			var hand := arm.find_child("Hand",
				true, false) as Node3D
			var mid: Vector3 = (arm.global_position
				+ hand.global_position) * 0.5
			var fwd: float = (elbow.global_position
				- mid).dot(front)
			check("phase %.2f %s elbow bends back"
					% [phase, side_name],
				fwd < 0.02,
				[fwd, elbow.global_position, mid, front])
			check("phase %.2f %s hand still on grip"
					% [phase, side_name],
				hand.global_position.distance_to(
					hoe.to_global(Vector3(0,
						HoeTendAnim.GRIP_FAR_Y, 0))) < 0.14
				or hand.global_position.distance_to(
					hoe.to_global(Vector3(0,
						HoeTendAnim.GRIP_LOW_Y, 0))) < 0.14,
				hand.global_position)
	# Walk away: clear hands the body back, no stuck
	# hoeing arms (Micheal 10:09 EST).
	anim.clear()
	await process_frame
	for side_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(side_name,
			true, false) as Node3D
		var elbow := arm.find_child("Elbow",
			true, false) as Node3D
		check("clear releases " + side_name,
			arm.rotation.length() < 0.01
			and elbow.rotation.length() < 0.01,
			[arm.rotation, elbow.rotation])
	var head := player.find_child("Head",
		true, false) as Node3D
	check("clear releases head and rig",
		head.rotation.length() < 0.01
		and rig.rotation.length() < 0.01,
		[head.rotation, rig.rotation])
	# Fishing + watering: elbows back, clear releases
	# (Micheal 10:09 EST: same weird fishing arms).
	var pole := Node3D.new()
	pole.position = Vector3(0.35, 0.92, -0.55)
	root.add_child(pole)
	var fish_pose = FishingPose.new()
	fish_pose.apply(player, pole, "reeling", true, 0.016)
	await process_frame
	for side_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(side_name,
			true, false) as Node3D
		var elbow := arm.find_child("Elbow",
			true, false) as Node3D
		var hand := arm.find_child("Hand",
			true, false) as Node3D
		var mid: Vector3 = (arm.global_position
			+ hand.global_position) * 0.5
		check("fishing %s elbow bends back" % side_name,
			(elbow.global_position - mid).z > -0.02,
			[elbow.global_position, mid])
	fish_pose.clear()
	await process_frame
	for side_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(side_name,
			true, false) as Node3D
		check("fishing clear releases " + side_name,
			arm.rotation.length() < 0.01, arm.rotation)
	var can := Node3D.new()
	can.position = Vector3(0, 1.02, -0.58)
	root.add_child(can)
	var water_pose = WateringPose.new()
	water_pose.apply(player, can, 0.5, 1.0)
	await process_frame
	for side_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(side_name,
			true, false) as Node3D
		var elbow := arm.find_child("Elbow",
			true, false) as Node3D
		var hand := arm.find_child("Hand",
			true, false) as Node3D
		var mid: Vector3 = (arm.global_position
			+ hand.global_position) * 0.5
		check("watering %s elbow bends back" % side_name,
			(elbow.global_position - mid).z > -0.02,
			[elbow.global_position, mid])
	water_pose.clear()
	await process_frame
	for side_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(side_name,
			true, false) as Node3D
		check("watering clear releases " + side_name,
			arm.rotation.length() < 0.01, arm.rotation)
	pole.queue_free()
	can.queue_free()
	player.queue_free()
	hoe.queue_free()
	await process_frame

	# --- Grey cooking row: recipe popup, click closes.
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 12:
		await process_frame
	farm.meta.crop_stock = {}
	farm.meta.farm_herbs = 0
	farm.meta.embers = 0
	farm.meta.fish_stock = {}
	farm._show_bag("grill", true)
	for i in 4:
		await process_frame
	var grey: Button = farm.find_child(
		"RecipeCraftButton_fishing_meal", true, false)
	check("grey fishing meal row present", grey != null)
	if grey != null:
		check("row is grey uncraftable",
			grey.modulate == farm.READY_GREY,
			grey.modulate)
		grey.pressed.emit()
		for i in 3:
			await process_frame
		var overlay: Control = farm.find_child(
			"RecipePopupOverlay", true, false)
		check("grey tap opens recipe popup",
			overlay != null and overlay.visible)
		var label: Label = farm.find_child(
			"RecipePopupText", true, false)
		check("popup shows just the recipe",
			label != null
			and "fishing meal" in label.text.to_lower()
			and "swift mint" in label.text
			and "shadow cap" in label.text
			and "have" not in label.text.to_lower(),
			label.text if label else "missing")
		if overlay != null:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = Vector2(10, 10)
			overlay.gui_input.emit(click)
			for i in 3:
				await process_frame
			check("click anywhere else closes popup",
				not is_instance_valid(overlay)
				or not overlay.visible)
	# Positive control: craftable row crafts, no popup.
	farm.meta.crop_stock = {"berry": 9, "swift_mint": 9,
		"shadow_cap": 9, "grilled_fish_grey": 9}
	farm.meta.farm_herbs = 9
	farm.meta.embers = 9
	farm.meta.fish_stock = {"chub": 9}
	farm._show_bag("grill", true)
	for i in 4:
		await process_frame
	var lit: Button = farm.find_child(
		"RecipeCraftButton_fishing_meal", true, false)
	check("control row lit when craftable",
		lit != null and lit.modulate == farm.READY_GREEN,
		lit.modulate if lit else "missing")
	if lit != null:
		var before: int = farm.meta.recipe_stock.size()
		lit.pressed.emit()
		for i in 3:
			await process_frame
		check("control lit tap crafts, no popup",
			farm.find_child("RecipePopupOverlay",
				true, false) == null
			and farm.meta.recipe_stock.size() > before,
			[farm.meta.recipe_stock, before])
	# Hub: guy+editor in Google Play card only, farm
	# panel shrunk, no duplicate (Micheal 10:12 EST).
	farm.queue_free()
	await process_frame
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 15:
		await process_frame
	check("hub profile guy and editor kept",
		hub.find_child("ProfileFace", true, false) != null
		and hub.find_child("ProfileEditButton",
			true, false) != null)
	check("hub farm panel duplicate removed",
		hub.find_child("HomesteadPortraitRow",
			true, false) == null
		and hub.find_child("HomesteadEditButton",
			true, false) == null)
	var fp: Control = hub.find_child("HubFarmPanel",
		true, false)
	check("hub farm panel shrunk inside border",
		fp != null and fp.size.x <= 340.0
		and fp.get_global_rect().end.x <= 2400.0 - 40.0
		and fp.get_global_rect().end.y <= 1080.0 - 40.0,
		fp.get_global_rect() if fp else "missing")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
