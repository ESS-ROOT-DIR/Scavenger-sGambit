extends SceneTree
## Round178 held_weapon alignment: catalog synced
## byte-identical, shipped signature weapons exact
## through game/held_weapon_adapter.gd (tables,
## WeaponVisual detailed seam, Textures material
## seam). Red first: shipped rows green on the old
## consumer file, catalog rows red until sync.
## Run: godot --headless -s \
##   tests/test_round178_held_weapon.gd
var Adapter: Variant = load(
	"res://game/held_weapon_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/held_weapon_adapter.gd") else null
var Held: Variant = Adapter if Adapter != null else load(
	"res://addons/held_weapon/held_weapon.gd")
var Kit: Variant = load(
	"res://addons/held_weapon/held_weapon.gd")

var passes := 0
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func make_held() -> Variant:
	return Adapter.make() if Adapter != null else Held.new()

func rig() -> Node3D:
	var root_node := Node3D.new()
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
		root_node.add_child(arm)
	return root_node

func held_nodes(root_node: Node) -> Array:
	var out: Array = []
	var stack: Array = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if str(n.name).begins_with("Weapon_") \
				or str(n.name).begins_with("Held_"):
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _init() -> void:
	# Shipped tables exact through the adapter statics.
	check("detailed family map exact",
		Held.detailed_id("Repeater Crossbow") == "crossbow"
		and Held.detailed_id("Mithril Rocket") == "bomb"
		and Held.detailed_id("Firecracker") == "bomb"
		and Held.detailed_id("Iron Bomb") == "bomb"
		and Held.detailed_id("Mithril Double Daggers") \
			== "mithril_double_daggers"
		and Held.detailed_id("Pickaxe") == "pickaxe"
		and Held.detailed_id("Sword") == "")
	check("styles tier titles no punch fallthrough",
		Held.style_for("Hunting Bow") == "bow"
		and Held.style_for("Ironwood Bow") == "bow"
		and Held.style_for("Heartwood Staff") == "staff_thrust"
		and Held.style_for("Arc Staff") == "staff_thrust"
		and Held.style_for("Mithril Chakram") == "spin_throw"
		and Held.style_for("Greatsword") == "heavy_cleave"
		and Held.style_for("Mithril Double Daggers") \
			== "double_stab"
		and Held.style_for("Claws") == "swipe"
		and Held.style_for("Turret") == "recoil"
		and Held.style_for("Bear Bite") == "blow")
	check("punch titles and unknown punch",
		Held.style_for("Iron Knuckles") == "punch"
		and Held.style_for("Leather Gloves") == "punch"
		and Held.style_for("Fists") == "punch"
		and Held.style_for("No Such Weapon") == "punch"
		and Held.style_for("") == "punch")
	check("hand bow left rest right",
		Held.hand_side("Hunting Bow") == "L"
		and Held.hand_side("Shortbow") == "L"
		and Held.hand_side("Sword") == "R"
		and Held.hand_side("No Such Weapon") == "R")

	var root_node := rig()
	get_root().add_child(root_node)
	var held: Variant = make_held()
	# Detailed signature: one node at the Hand, no box twin.
	var node: Variant = held.show(root_node, "Dagger")
	check("dagger detailed mesh not example box",
		node != null and str(node.name) == "Weapon_dagger"
		and held_nodes(root_node).size() == 1
		and node.get_parent().name == "Hand",
		node.name if node != null else "null")
	held.show(root_node, "Mithril Double Daggers")
	await process_frame
	check("swap detailed still one node",
		held_nodes(root_node).size() == 1
		and str(held_nodes(root_node)[0].name) \
			== "Weapon_mithril_double_daggers")
	# Box signature geometry and material exact.
	held.show(root_node, "Greatsword")
	await process_frame
	var box_mesh: MeshInstance3D = held.node.get_child(0)
	var box: BoxMesh = box_mesh.mesh
	var mat: StandardMaterial3D = box_mesh.material_override
	check("greatsword box geometry exact",
		box.size == Vector3(0.09, 1.1, 0.14)
		and box_mesh.position == Vector3(0, -0.55, 0)
		and held.node.position == Vector3.ZERO
		and box_mesh.cast_shadow == GeometryInstance3D \
			.SHADOW_CASTING_SETTING_OFF,
		str(box.size) + " " + str(box_mesh.position))
	check("greatsword metal material seam exact",
		mat.albedo_color == Color(0.75, 0.77, 0.82)
		and absf(mat.metallic - 0.3) < 0.001
		and mat.albedo_texture != null,
		str(mat.albedo_color) + " " + str(mat.metallic))
	held.show(root_node, "Heartwood Staff")
	await process_frame
	var staff_mesh: MeshInstance3D = held.node.get_child(0)
	var staff_mat: StandardMaterial3D = \
		staff_mesh.material_override
	check("heartwood staff green plank exact",
		(staff_mesh.mesh as BoxMesh).size \
			== Vector3(0.06, 1.1, 0.06)
		and staff_mesh.position == Vector3(0, -0.4, 0)
		and staff_mat.albedo_color == Color(0.4, 1.0, 0.55)
		and staff_mat.metallic == 0.0)
	held.show(root_node, "Hunting Bow")
	await process_frame
	check("bow one node left hand",
		held_nodes(root_node).size() == 1
		and held.node.get_parent().get_parent() \
			.get_parent().name == "ArmL")
	# Catalog example Staff must not leak: shipped law
	# has no bare Staff title, punch and empty hand.
	check("bare staff example killed",
		Held.style_for("Staff") == "punch"
		and held.show(root_node, "Staff") == null)
	await process_frame
	check("staff and fists empty hand",
		held_nodes(root_node).is_empty()
		and held.show(root_node, "Fists") == null)
	# Stealth fade stored, re-applied on swap, clears.
	held.set_fade(0.65)
	held.show(root_node, "Stone Dagger")
	var faded := held.node != null
	for mesh in held.node.find_children(
			"*", "MeshInstance3D", true, false):
		if absf((mesh as MeshInstance3D).transparency \
				- 0.65) > 0.001:
			faded = false
	check("fade re-applied on swap", faded)
	held.set_fade(0.0)
	var cleared := true
	for mesh in held.node.find_children(
			"*", "MeshInstance3D", true, false):
		if (mesh as MeshInstance3D).transparency != 0.0:
			cleared = false
	check("fade clears", cleared)
	held.clear()
	await process_frame

	# Catalog form landed: plugin shell, register API,
	# junk guards. Red before the sync.
	check("plugin shell gained",
		FileAccess.file_exists(
			"res://addons/held_weapon/plugin.cfg")
		and FileAccess.file_exists(
			"res://addons/held_weapon/plugin.gd"))
	var kit: Variant = Kit.new()
	check("catalog register api present",
		kit.has_method("register")
		and kit.has_method("register_family")
		and kit.has_method("set_detailed_builder")
		and kit.has_method("set_material_maker"))
	if kit.has_method("register"):
		kit.register("Laser Axe", {"style": "chop",
			"hand": "L", "boxes": [[Vector3(0.08, 0.9, 0.12),
				Vector3(0, -0.45, 0), Color(0.9, 0.3, 0.3)]]})
		check("catalog register custom title",
			kit.style_for("Laser Axe") == "chop"
			and kit.hand_side("Laser Axe") == "L"
			and kit.has_title("Laser Axe"))
		kit.set_fade(0.65)
		kit.set_fade(NAN)
		check("catalog nan fade inert",
			absf(kit.fade() - 0.65) < 0.001, kit.fade())
	else:
		check("catalog register custom title", false, "no api")
		check("catalog nan fade inert", false, "no api")
	check("adapter present catalog instance",
		Adapter != null
		and make_held().has_method("register"))
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
