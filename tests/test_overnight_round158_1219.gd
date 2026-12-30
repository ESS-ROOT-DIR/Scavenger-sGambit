extends SceneTree
## Round one hundred fifty-eight (Micheal
## 2026-12-24): adoption slice five. Heightmap
## pre-size + build_body + walkable junk guard,
## projectile swept_within predicate, cleanse
## identifier/brain guards, contact NaN guard.
## Settled law beside: pad-final timing,
## height_at_fast, 0.5/1.5 tolerance, monk and
## chakram cleanse keys, CONTACT_INTERVAL.

var failures := 0
var passes := 0

class FakeBody:
	extends Node3D
	var brain: Variant = null
	var alive: Variant = true
	var slow_mult := 0.5

class FakeBrain:
	extends RefCounted
	var enabled := false

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	_run.call_deferred()

func _mesh_arrays(body: Node) -> Array:
	var view: MeshInstance3D = body.get_node("Ground")
	return view.mesh.surface_get_arrays(0)

func _run() -> void:
	var Heightmap: Variant = load(
		"res://addons/heightmap/heightmap.gd")
	# --- walkable junk guard ---
	var hm: Variant = Heightmap.new(7, 60.0, "meadow", 2.0)
	var junk: Dictionary = hm.walkable_begin(NAN)
	check("walkable NaN step done true",
		bool(junk.get("done", false))
		and bool(junk.get("result", false)), junk)
	var junk2: Dictionary = hm.walkable_begin(0.0)
	var junk3: Dictionary = hm.walkable_begin(-2.0)
	check("walkable zero/negative step done",
		bool(junk2.get("done", false))
		and bool(junk3.get("done", false)))
	check("walkable real step still runs",
		hm.has_walkable_path(4.0))
	# --- build_body + mesh equality per seed ---
	var parent := Node3D.new()
	root.add_child(parent)
	var a: Variant = Heightmap.new(42, 40.0, "meadow", 2.0)
	a.add_pad(Vector2(5, -3), 4.0, 3.0, 1.25)
	a.add_path(Vector2(-10, 0), Vector2(10, 2), 1.8)
	check("build_body null before build",
		a.has_method("build_body")
		and a.build_body() == null)
	a.build_begin(parent)
	var guard := 0
	while not a.build_step(3) and guard < 10000:
		guard += 1
	check("build_body is finished body",
		a.has_method("build_body")
		and a.build_body() != null
		and a.build_body().get_parent() == parent)
	var b: Variant = Heightmap.new(42, 40.0, "meadow", 2.0)
	b.add_pad(Vector2(5, -3), 4.0, 3.0, 1.25)
	b.add_path(Vector2(-10, 0), Vector2(10, 2), 1.8)
	var body_b: Node = b.build(parent)
	var aa := _mesh_arrays(a.build_body())
	var bb := _mesh_arrays(body_b)
	check("mesh verts/indices equal per seed",
		aa[Mesh.ARRAY_VERTEX] == bb[Mesh.ARRAY_VERTEX]
		and aa[Mesh.ARRAY_INDEX] == bb[Mesh.ARRAY_INDEX])
	check("mesh normals/colors/uvs equal per seed",
		aa[Mesh.ARRAY_NORMAL] == bb[Mesh.ARRAY_NORMAL]
		and aa[Mesh.ARRAY_COLOR] == bb[Mesh.ARRAY_COLOR]
		and aa[Mesh.ARRAY_TEX_UV] == bb[Mesh.ARRAY_TEX_UV])
	var shape_a: HeightMapShape3D = a.build_body() \
		.get_node("GroundCollision").shape
	var shape_b: HeightMapShape3D = body_b \
		.get_node("GroundCollision").shape
	check("collision heights equal per seed",
		shape_a.map_data == shape_b.map_data)
	# height_at_fast invalidation on pad change
	var c: Variant = Heightmap.new(9, 40.0, "meadow", 2.0)
	var Fast = load("res://game/height_fast.gd")
	var before: float = Fast.height_at_fast(c, 0.0, 0.0)
	c.add_pad(Vector2.ZERO, 6.0, 2.0, before + 3.0)
	check("height_at_fast invalidates on pad",
		absf(Fast.height_at_fast(c, 0.0, 0.0)
			- (before + 3.0)) < 0.01,
		[before, Fast.height_at_fast(c, 0.0, 0.0)])
	# --- projectile swept_within ---
	var Projectile: Variant = load(
		"res://addons/combat/projectile.gd")
	check("swept_within predicate exists",
		Projectile.has_method("swept_within"))
	if Projectile.has_method("swept_within"):
		var from := Vector3(0, 1, 0)
		var to := Vector3(10, 1, 0)
		check("swept 0.5 tolerance in/out",
			Projectile.swept_within(
				Vector3(5, 0.4, 0), from, to, 0.5)
			and not Projectile.swept_within(
				Vector3(5, -0.6, 0), from, to, 0.5))
		check("swept chakram 1.5 tolerance",
			Projectile.swept_within(
				Vector3(5, -0.6, 0), from, to, 1.5))
		check("swept zero tolerance never counts",
			not Projectile.swept_within(
				Vector3(5, 0, 0), from, to, 0.0))
	check("tolerance consts settled 0.5/1.5",
		Projectile.DAMAGE_TOLERANCE == 0.5
		and Projectile.CHAKRAM_TOLERANCE == 1.5)
	# --- cleanse guards, monk/chakram keys kept ---
	var Cleanse: Variant = load(
		"res://addons/cleanse/cleanse.gd")
	var body := FakeBody.new()
	root.add_child(body)
	body.set_meta("stun_left", 2.0)
	body.set_meta("monk_kick_slow_left", 2.0)
	body.set_meta("monk_melee_slow_left", 2.0)
	body.set_meta("chakram_slow_stacks", [0.5, 0.5])
	var brain := FakeBrain.new()
	body.brain = brain
	Cleanse.clear_cc(body, false,
		["monk_kick_slow_left",
			"monk_melee_slow_left"],
		["chakram_slow_stacks"])
	check("cleanse stun/monk/chakram cleared",
		float(body.get_meta("stun_left")) == 0.0
		and float(body.get_meta(
			"monk_kick_slow_left")) == 0.0
		and float(body.get_meta(
			"monk_melee_slow_left")) == 0.0
		and (body.get_meta(
			"chakram_slow_stacks") as Array).is_empty())
	check("cleanse wakes living brain",
		brain.enabled and body.slow_mult == 1.0)
	var dead := FakeBody.new()
	root.add_child(dead)
	var brain2 := FakeBrain.new()
	dead.brain = brain2
	dead.alive = false
	Cleanse.clear_cc(dead, false,
		["monk_kick_slow_left",
			"monk_melee_slow_left"],
		["chakram_slow_stacks"])
	check("cleanse dead brain stays off",
		not brain2.enabled)
	var junk_body := FakeBody.new()
	root.add_child(junk_body)
	junk_body.brain = "not a brain"
	junk_body.alive = "yes"
	Cleanse.clear_cc(junk_body, false,
		["monk_kick_slow_left",
			"monk_melee_slow_left"],
		["chakram_slow_stacks"])
	check("cleanse junk brain/alive inert",
		float(junk_body.get_meta("stun_left")) == 0.0)
	Cleanse.clear_cc(null)
	Cleanse.clear_dots(null)
	check("cleanse null body inert", true)
	# --- contact gate NaN/junk guards ---
	var Gate: Variant = load(
		"res://addons/contact_gate/contact_gate.gd")
	var gate := {"k": 0.2}
	Gate.advance(gate, NAN)
	check("contact NaN delta moves nothing",
		absf(float(gate.get("k", -1.0)) - 0.2) < 0.001
		and not Gate.try_hit(gate, "k", 0.25), gate)
	Gate.advance(gate, INF)
	check("contact inf delta moves nothing",
		gate.has("k"))
	var gate2 := {"junk": "x", "nan": NAN, "inf": INF}
	Gate.advance(gate2, 0.1)
	check("contact junk erased, inf gate stands",
		not gate2.has("junk") and not gate2.has("nan")
		and gate2.has("inf"), gate2)
	var gate3 := {}
	check("contact NaN interval never blocks",
		Gate.try_hit(gate3, "k", NAN)
		and Gate.try_hit(gate3, "k", NAN))
	check("contact inf interval blocks for good",
		Gate.try_hit(gate3, "z", INF)
		and not Gate.try_hit(gate3, "z", 0.25))
	check("CONTACT_INTERVAL catalog name 0.25",
		Gate.CONTACT_INTERVAL == 0.25
		and Gate.ZONE_INTERVAL == 0.5)
	var gate4 := {}
	Gate.try_hit(gate4, "k", Gate.CONTACT_INTERVAL)
	Gate.advance(gate4, 0.24)
	var early: bool = Gate.try_hit(
		gate4, "k", Gate.CONTACT_INTERVAL)
	Gate.advance(gate4, 0.02)
	check("contact interval law unchanged",
		not early and Gate.try_hit(
			gate4, "k", Gate.CONTACT_INTERVAL))
	print("round158: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)
