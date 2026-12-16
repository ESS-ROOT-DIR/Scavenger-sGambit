extends RefCounted
## Farm hut interior visuals: bed, table, forge-side shelf, and
## the PC desk slot. The PC is an epic friend gift: before it
## arrives the desk holds an empty outlined slot, after, a
## glowing setup. Plain string inputs; unknown pc_state falls
## back to empty, unknown phase to day. Open-front room shell so
## the interior camera zoom can see in; bounds() gives the
## framing data that zoom needs.
##
## The one call in farm.gd later:
##   var interior := FarmInteriorVisuals.build(self,
##       {"pc_state": "installed" if meta.has_home_pc else "empty",
##        "phase": phase})
##   # per frame: FarmInteriorVisuals.animate(interior, t)

const Textures := preload("res://addons/skins/textures.gd")

const PC_STATES := ["empty", "installed"]
const PHASES := ["dawn", "day", "dusk", "night"]
const ROOM_SIZE := Vector3(6.0, 3.4, 6.0)  # fits hut walls at +-3

static func normalize_pc_state(state: String) -> String:
	return state if state in PC_STATES else "empty"

static func normalize_phase(phase: String) -> String:
	return phase if phase in PHASES else "day"

## Interior framing data for the camera zoom: center and size of
## the room volume, in the same space build() places it.
static func bounds(origin: Vector3 = Vector3.ZERO) -> Dictionary:
	return {"center": origin + Vector3(0, ROOM_SIZE.y * 0.5, 0),
		"size": ROOM_SIZE}

static func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.set_meta("part", part_name)
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

static func _cone(r_bottom: float, r_top: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = height
	c.radial_segments = 10
	return c

static func _ball(radius: float, squash: float = 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 12
	s.rings = 8
	return s

static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

## Build the interior. opts: pc_state, phase, origin, seed.
## Returns {root, pc_state, phase, lamp, screen, bounds}.
static func build(parent: Node, opts: Dictionary = {}) -> Dictionary:
	Textures.set_quality("ultra")
	var pc_state := normalize_pc_state(str(opts.get("pc_state", "empty")))
	var phase := normalize_phase(str(opts.get("phase", "day")))
	var origin: Vector3 = opts.get("origin", Vector3.ZERO)
	var root := Node3D.new()
	root.name = "HutInterior"
	root.position = origin
	# Rotate with the hut shell: open front faces the door,
	# furniture fits inside instead of spun across walls.
	root.rotation.y = float(opts.get("yaw", 0.0))
	parent.add_child(root)
	var refs := {"root": root, "pc_state": pc_state, "phase": phase,
		"lamp": null, "screen": null, "bounds": bounds(origin)}
	if bool(opts.get("shell", true)):
		_shell(root, phase) # farm hut already has walls: no double room
	_bed(root)
	_table(root, refs)
	_shelf(root)
	_pc_desk(root, refs, pc_state)
	return refs

## Lamp flicker and PC screen glow. Deterministic in t; safe in
## the empty-slot state (screen is null, lamp still flickers).
static func animate(refs: Dictionary, t: float) -> void:
	var lamp: MeshInstance3D = refs.get("lamp")
	if lamp:
		var mat := lamp.material_override as StandardMaterial3D
		if mat:
			mat.emission_energy_multiplier = 1.7 \
				+ sin(t * 11.0) * 0.12 + sin(t * 23.7) * 0.08
	var screen: MeshInstance3D = refs.get("screen")
	if screen:
		var mat := screen.material_override as StandardMaterial3D
		if mat:
			mat.emission_energy_multiplier = 1.35 + sin(t * 2.2) * 0.3

static func _shell(root: Node3D, phase: String) -> void:
	var plank := Textures.material("plank", Color(0.6, 0.45, 0.29), 0.8)
	var wall := Textures.material("plaster", Color(0.86, 0.78, 0.66), 0.8)
	var hw := ROOM_SIZE.x * 0.5
	var hd := ROOM_SIZE.z * 0.5
	_mesh(root, _box(Vector3(ROOM_SIZE.x, 0.16, ROOM_SIZE.z)), plank,
		Vector3(0, -0.08, 0), "Floor")
	_mesh(root, _box(Vector3(ROOM_SIZE.x, ROOM_SIZE.y, 0.18)), wall,
		Vector3(0, ROOM_SIZE.y * 0.5, -hd), "BackWall")
	_mesh(root, _box(Vector3(0.18, ROOM_SIZE.y, ROOM_SIZE.z)), wall,
		Vector3(-hw, ROOM_SIZE.y * 0.5, 0), "LeftWall")
	_mesh(root, _box(Vector3(0.18, ROOM_SIZE.y, ROOM_SIZE.z)), wall,
		Vector3(hw, ROOM_SIZE.y * 0.5, 0), "RightWall")
	var rug := _mesh(root, _cone(1.7, 1.7, 0.04),
		Textures.material("cloth", Color(0.62, 0.3, 0.34), 0.8),
		Vector3(0.25, 0.03, 0.35), "Rug")
	rug.scale = Vector3(1.25, 1.0, 0.9)
	# Window on the back wall, sky color by phase.
	var sky := {"dawn": Color(0.98, 0.72, 0.5), "day": Color(0.62, 0.82, 0.98),
		"dusk": Color(0.9, 0.52, 0.42), "night": Color(0.12, 0.16, 0.34)}
	var frame := Textures.material("bark", Color(0.42, 0.3, 0.18), 0.8)
	_mesh(root, _box(Vector3(1.5, 1.3, 0.1)), frame,
		Vector3(-2.2, 2.05, -hd + 0.08), "WindowFrame")
	_mesh(root, _box(Vector3(1.28, 1.08, 0.06)),
		_glow(sky[phase], 0.85 if phase == "night" else 1.25),
		Vector3(-2.2, 2.05, -hd + 0.12), "WindowGlass")
	_mesh(root, _box(Vector3(0.07, 1.08, 0.07)), frame,
		Vector3(-2.2, 2.05, -hd + 0.15), "WindowBar")

static func _bed(root: Node3D) -> void:
	var bark := Textures.material("bark", Color(0.44, 0.31, 0.19), 0.8)
	var at := Vector3(-1.95, 0, -1.15)
	_mesh(root, _box(Vector3(1.3, 0.32, 2.6)), bark,
		at + Vector3(0, 0.3, 0), "BedFrame")
	_mesh(root, _box(Vector3(1.5, 0.95, 0.14)), bark,
		at + Vector3(0, 0.72, -1.28), "BedHeadboard")
	_mesh(root, _box(Vector3(1.18, 0.26, 2.45)),
		Textures.material("cloth", Color(0.92, 0.88, 0.8), 0.8),
		at + Vector3(0, 0.58, 0), "Mattress")
	var blanket := _mesh(root, _box(Vector3(1.24, 0.14, 1.7)),
		Textures.material("cloth", Color(0.34, 0.5, 0.72), 0.8),
		at + Vector3(0, 0.74, 0.42), "Blanket")
	blanket.rotation.x = 0.03
	var pillow := _mesh(root, _ball(0.42, 0.42),
		Textures.material("cloth", Color(0.96, 0.94, 0.9), 0.8),
		at + Vector3(0, 0.78, -0.95), "Pillow")
	pillow.scale = Vector3(1.35, 1.0, 0.85)

static func _table(root: Node3D, refs: Dictionary) -> void:
	var plank := Textures.material("plank", Color(0.58, 0.42, 0.26), 0.8)
	var at := Vector3(-1.55, 0, 1.45)
	_mesh(root, _box(Vector3(1.7, 0.12, 1.0)), plank,
		at + Vector3(0, 0.92, 0), "TableTop")
	for dx in [-0.72, 0.72]:
		for dz in [-0.38, 0.38]:
			_mesh(root, _cone(0.06, 0.05, 0.9), plank,
				at + Vector3(dx, 0.45, dz), "TableLeg")
	for side in [-1.0, 1.0]:
		var chair_at := at + Vector3(side * 1.15, 0, 0)
		_mesh(root, _box(Vector3(0.55, 0.09, 0.55)), plank,
			chair_at + Vector3(0, 0.52, 0), "ChairSeat")
		_mesh(root, _box(Vector3(0.55, 0.8, 0.08)), plank,
			chair_at + Vector3(side * 0.26, 0.95, 0), "ChairBack")
	# Oil lamp on the table: the flicker source.
	var metal := Textures.material("metal", Color(0.5, 0.42, 0.3), 0.8)
	_mesh(root, _cone(0.17, 0.11, 0.16), metal,
		at + Vector3(-0.7, 1.06, -0.2), "LampBase")
	refs["lamp"] = _mesh(root, _ball(0.13, 1.35),
		_glow(Color(1.0, 0.76, 0.42), 1.7),
		at + Vector3(-0.7, 1.3, -0.2), "LampFlame")
	_mesh(root, _cone(0.09, 0.08, 0.2),
		Textures.material("cloth", Color(0.85, 0.4, 0.3), 0.8),
		at + Vector3(0.55, 1.08, 0.25), "Mug")
	var book := _mesh(root, _box(Vector3(0.5, 0.09, 0.36)),
		Textures.material("cloth", Color(0.45, 0.28, 0.55), 0.8),
		at + Vector3(0.15, 1.03, -0.3), "Book")
	book.rotation.y = 0.4

static func _shelf(root: Node3D) -> void:
	# Forge-side shelf: right wall, jars and potion bottles.
	var plank := Textures.material("plank", Color(0.55, 0.4, 0.25), 0.8)
	var x := 2.45
	for level in 3:
		var y := 0.85 + float(level) * 0.78
		_mesh(root, _box(Vector3(0.55, 0.09, 2.6)), plank,
			Vector3(x, y, 0.35), "ShelfBoard")
		for i in 4:
			var z := -0.65 + float(i) * 0.62 + float(level) * 0.14
			if (i + level) % 2 == 0:
				_mesh(root, _cone(0.16, 0.13, 0.42),
					Textures.material("cloth",
						Color(0.75, 0.6, 0.42), 0.8),
					Vector3(x, y + 0.26, z), "ShelfJar")
			else:
				var bottle_colors := [Color(0.4, 0.85, 0.5),
					Color(0.95, 0.5, 0.2), Color(0.45, 0.65, 0.98)]
				_mesh(root, _ball(0.15, 1.15),
					_glow(bottle_colors[(i + level) % 3], 0.7),
					Vector3(x, y + 0.24, z), "ShelfPotion")
				_mesh(root, _cone(0.045, 0.06, 0.18),
					Textures.material("bark", Color(0.6, 0.45, 0.28), 0.8),
					Vector3(x, y + 0.48, z), "ShelfCork")
	for side in [-1.25, 1.25]:
		_mesh(root, _box(Vector3(0.6, 2.5, 0.1)), plank,
			Vector3(x, 1.25, 0.35 + side), "ShelfSide")

static func _pc_desk(root: Node3D, refs: Dictionary, pc_state: String) -> void:
	var plank := Textures.material("plank", Color(0.5, 0.38, 0.24), 0.8)
	var at := Vector3(1.55, 0, -2.15)
	_mesh(root, _box(Vector3(1.9, 0.11, 0.9)), plank,
		at + Vector3(0, 0.95, 0), "DeskTop")
	for dx in [-0.85, 0.85]:
		_mesh(root, _box(Vector3(0.12, 0.95, 0.95)), plank,
			at + Vector3(dx, 0.48, 0), "DeskSide")
	if pc_state == "empty":
		# The slot waits: ghost outline where the gift will land,
		# a coiled cable, nothing glowing. Reads as promised space.
		var ghost := StandardMaterial3D.new()
		ghost.albedo_color = Color(0.75, 0.85, 1.0, 0.22)
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mesh(root, _box(Vector3(1.15, 0.72, 0.06)), ghost,
			at + Vector3(-0.25, 1.5, -0.28), "PcSlotGhost")
		_mesh(root, _box(Vector3(1.0, 0.05, 0.36)), ghost,
			at + Vector3(-0.25, 1.03, 0.18), "PcSlotGhostKeys")
		var coil_mesh := TorusMesh.new()
		coil_mesh.inner_radius = 0.16
		coil_mesh.outer_radius = 0.24
		coil_mesh.rings = 20
		coil_mesh.ring_segments = 6
		var coil := _mesh(root, coil_mesh,
			Textures.material("metal", Color(0.25, 0.25, 0.3), 0.8),
			at + Vector3(0.78, 1.06, 0.1), "PcCableCoil")
		coil.rotation.x = PI * 0.5
		return
	# Installed: the epic gift, glowing.
	var dark := Textures.material("metal", Color(0.16, 0.16, 0.2), 0.8)
	_mesh(root, _box(Vector3(1.2, 0.76, 0.07)), dark,
		at + Vector3(-0.25, 1.52, -0.28), "MonitorFrame")
	refs["screen"] = _mesh(root, _box(Vector3(1.08, 0.64, 0.04)),
		_glow(Color(0.45, 0.78, 1.0), 1.35),
		at + Vector3(-0.25, 1.52, -0.23), "PcScreen")
	for i in 3:
		_mesh(root, _box(Vector3(0.85 - float(i) * 0.18, 0.07, 0.02)),
			_glow(Color(0.9, 0.97, 1.0), 1.1),
			at + Vector3(-0.32, 1.7 - float(i) * 0.18, -0.2), "ScreenLine")
	_mesh(root, _box(Vector3(0.14, 0.42, 0.14)), dark,
		at + Vector3(-0.25, 1.18, -0.3), "MonitorStand")
	var keyboard := _mesh(root, _box(Vector3(1.0, 0.05, 0.36)), dark,
		at + Vector3(-0.25, 1.03, 0.18), "Keyboard")
	keyboard.rotation.x = 0.06
	_mesh(root, _box(Vector3(0.42, 0.95, 0.85)), dark,
		at + Vector3(0.82, 0.48, -0.05), "PcTower")
	_mesh(root, _box(Vector3(0.05, 0.8, 0.06)),
		_glow(Color(0.65, 0.4, 1.0), 1.8),
		at + Vector3(0.82, 0.5, 0.4), "TowerLightStrip")
	_mesh(root, _ball(0.09, 0.55), dark,
		at + Vector3(0.45, 1.04, 0.2), "Mouse")
	var chair_at := at + Vector3(-0.25, 0, 0.85)
	_mesh(root, _box(Vector3(0.62, 0.1, 0.6)),
		Textures.material("cloth", Color(0.3, 0.3, 0.38), 0.8),
		chair_at + Vector3(0, 0.55, 0), "DeskChairSeat")
	_mesh(root, _box(Vector3(0.62, 0.85, 0.1)),
		Textures.material("cloth", Color(0.3, 0.3, 0.38), 0.8),
		chair_at + Vector3(0, 1.05, 0.3), "DeskChairBack")
	_mesh(root, _cone(0.05, 0.05, 0.55),
		Textures.material("metal", Color(0.4, 0.4, 0.46), 0.8),
		chair_at + Vector3(0, 0.28, 0), "DeskChairPost")
