extends SceneTree
## Double held weapon pins: HeldWeapon is the single owner.
## One visual at the Hand (detailed mesh OR box, never both),
## tier titles map by family, attack styles by family (no
## tier 2/3 punch fallthrough), stealth fade re-applies on
## swap, fists show nothing, main/rival attach no second mesh.
## Run: godot --headless -s tests/test_held_weapon.gd
const HeldWeaponAdapter := preload(
	"res://game/held_weapon_adapter.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func rig() -> Node3D:
	var root := Node3D.new()
	for side in ["L", "R"]:
		var arm := Node3D.new()
		arm.name = "Arm" + side
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0, -0.3, 0)
		var hand := Node3D.new()
		hand.name = "Hand"
		hand.position = Vector3(0, -0.26, 0)
		elbow.add_child(hand)
		arm.add_child(elbow)
		root.add_child(arm)
	return root

func held_nodes(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if str(n.name).begins_with("Weapon_") \
				or str(n.name).begins_with("Held_"):
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _init() -> void:
	# Family mapping: detailed ids and styles for tier titles.
	check("crossbow family detailed",
		HeldWeaponAdapter.detailed_id("Repeater Crossbow") == "crossbow")
	check("bomb family detailed",
		HeldWeaponAdapter.detailed_id("Mithril Rocket") == "bomb"
		and HeldWeaponAdapter.detailed_id("Firecracker") == "bomb")
	check("dagger tiers detailed",
		HeldWeaponAdapter.detailed_id("Iron Dagger") == "iron_dagger")
	check("bow tiers style bow not punch",
		HeldWeaponAdapter.style_for("Hunting Bow") == "bow"
		and HeldWeaponAdapter.style_for("Ironwood Bow") == "bow")
	check("staff tiers style staff",
		HeldWeaponAdapter.style_for("Heartwood Staff") == "staff_thrust"
		and HeldWeaponAdapter.style_for("Acolyte Staff") == "staff_thrust")
	check("chakram tiers style spin",
		HeldWeaponAdapter.style_for("Mithril Chakram") == "spin_throw")
	check("greatsword heavy, gloves punch",
		HeldWeaponAdapter.style_for("Greatsword") == "heavy_cleave"
		and HeldWeaponAdapter.style_for("Iron Knuckles") == "punch")
	check("bow left hand, sword right",
		HeldWeaponAdapter.hand_side("Hunting Bow") == "L"
		and HeldWeaponAdapter.hand_side("Sword") == "R")

	var root := rig()
	get_root().add_child(root)
	var held = HeldWeaponAdapter.make()
	# Detailed title: exactly one node, under the Hand.
	var node: Node3D = held.show(root, "Iron Dagger")
	check("detailed one node at hand",
		node != null and held_nodes(root).size() == 1
		and node.get_parent().name == "Hand",
		held_nodes(root).size())
	# Same title no-op, swap clears old: still exactly one.
	held.show(root, "Iron Dagger")
	check("same title no double", held_nodes(root).size() == 1)
	held.show(root, "Sword")
	await process_frame
	check("swap to box still one node",
		held_nodes(root).size() == 1
		and str(held_nodes(root)[0].name) == "Held_Sword",
		held_nodes(root).map(func(n): return n.name))
	held.show(root, "Hunting Bow")
	await process_frame
	check("bow one node left hand",
		held_nodes(root).size() == 1
		and held_nodes(root)[0].get_parent().name == "Hand"
		and held_nodes(root)[0].get_parent().get_parent() \
			.get_parent().name == "ArmL")
	# Fists: nothing held.
	held.show(root, "Fists")
	await process_frame
	check("fists empty hand", held_nodes(root).is_empty())
	# Stealth fade survives a swap.
	held.set_fade(0.65)
	held.show(root, "Stone Dagger")
	var faded := true
	for mesh in held.node.find_children("*", "MeshInstance3D", true):
		if absf((mesh as MeshInstance3D).transparency - 0.65) > 0.001:
			faded = false
	check("fade re-applied on swap", faded and held.node != null)
	held.set_fade(0.0)
	var clear_ok := true
	for mesh in held.node.find_children("*", "MeshInstance3D", true):
		if (mesh as MeshInstance3D).transparency != 0.0:
			clear_ok = false
	check("fade clears", clear_ok)

	# LimbAnim delegates to the same owner (one owner per body:
	# clear the standalone instance first).
	held.clear()
	await process_frame
	var anim = LimbAnim.new()
	anim.rig = root
	anim.show_weapon("Axe")
	await process_frame
	check("limb anim one held node",
		held_nodes(root).size() == 1
		and anim.held.shown == "Axe", held_nodes(root).size())

	# No second owner left in main/rival.
	for path in ["res://game/main.gd", "res://game/rival.gd"]:
		var src := FileAccess.get_file_as_string(path)
		check(path.get_file() + " no WeaponVisual attach",
			not src.contains("WeaponVisual.attach"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
