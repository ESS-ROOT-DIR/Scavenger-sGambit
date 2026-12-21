extends SceneTree
## Round eighty-seven (2026-12-21): deer/boar visibility.
## Audit: counts correct and bodies visible=true, but
## fawn wore the rabbit skin, boar/stag wore the beast
## skin (no tusks/antlers, boar colour ~beast), spawns
## scattered 14-48m from arena centre (mean ~46m from
## the player ring) under a 44m cull, deer had no
## minimap dot and boar shared the beast dot, and the
## reveal creature loop never set visible. Pin: own
## silhouettes, one anchored pair per kind 16-26m from
## player spawn (boar still outside the 25m aggro
## window), own minimap colours, 72m cull parity, and
## reveal visible = alive.
const Creature := preload("res://game/creature.gd")
const BodySkin := preload("res://addons/skins/skin.gd")
const Minimap := preload("res://game/minimap.gd")

var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1

func live(kind: String) -> Node3D:
	var c: Node3D = Creature.new()
	c.setup(kind)
	root.add_child(c)
	return c

func mesh_count(body: Node) -> int:
	var n := 0
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			n += 1
		stack.append_array(node.get_children())
	return n

func world_top(body: Node3D) -> float:
	var top := -99.0
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			# HP bars ride at y 2.0 on every body;
			# silhouette means the skin, not the bar.
			var mat := mi.material_override \
				as BaseMaterial3D
			if mat and mat.billboard_mode \
					== BaseMaterial3D.BILLBOARD_ENABLED:
				stack.append_array(node.get_children())
				continue
			var aabb := mi.global_transform * mi.get_aabb()
			top = maxf(top, aabb.position.y + aabb.size.y)
		stack.append_array(node.get_children())
	return top

func cull_of(body: Node) -> float:
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			return (node as MeshInstance3D) \
				.visibility_range_end
		stack.append_array(node.get_children())
	return -1.0

func _init() -> void:
	await process_frame
	# Own silhouettes in the skin part lists (ultra is
	# what creature.gd applies): stag antler cones high
	# above the head, boar cream tusks at the snout,
	# fawn nothing tall (no rabbit ears) but cream spots.
	var stag_parts: Array = BodySkin.parts_ultra("stag")
	var antlers := 0
	for p in stag_parts:
		if p[0] == "cone" and p[2].y > 0.8:
			antlers += 1
	check("stag skin carries antlers", antlers >= 4,
		antlers)
	var boar_parts: Array = BodySkin.parts_ultra("boar")
	var tusks := 0
	for p in boar_parts:
		if p[0] == "cone" and p[2].z < -0.65 \
				and p[2].y < 0.0:
			tusks += 1
	check("boar skin carries tusks", tusks >= 2, tusks)
	var fawn_parts: Array = BodySkin.parts_ultra("fawn")
	var tallest := -9.0
	var spots := 0
	for p in fawn_parts:
		tallest = maxf(tallest, p[2].y)
		if p[0] == "ball" and p[3] is Color \
				and (p[3] as Color).r > 0.9 \
				and absf(p[2].x) > 0.15:
			spots += 1
	check("fawn no rabbit ears, has spots",
		tallest < 0.55 and spots >= 4,
		[tallest, spots])
	var boar_col: Color = Creature.SPECS["boar"]["color"]
	var beast_col: Color = Creature.SPECS["beast"]["color"]
	check("boar colour distinct from beast",
		Vector3(boar_col.r - beast_col.r,
			boar_col.g - beast_col.g,
			boar_col.b - beast_col.b).length() > 0.25,
		boar_col)
	# Live bodies: visible, meshed, stag tallest of the
	# set (antlers), fawn clearly below the stag.
	var stag := live("stag")
	var boar := live("boar")
	var fawn := live("fawn")
	var beast := live("beast")
	await process_frame
	await process_frame
	check("live deer boar visible meshed",
		stag.visible and boar.visible and fawn.visible
			and mesh_count(stag) > 12
			and mesh_count(boar) > 12
			and mesh_count(fawn) > 12,
		[mesh_count(stag), mesh_count(boar),
			mesh_count(fawn)])
	check("stag silhouette tallest, fawn small",
		world_top(stag) > world_top(beast) + 0.25
			and world_top(fawn) < world_top(stag) - 0.5,
		[world_top(stag), world_top(beast),
			world_top(fawn)])
	# Minimap: deer own colour, boar distinct from the
	# beast/wolf orange, prey/hostile both drawn kinds.
	var deer_dot: Color = Minimap.creature_dot_color("stag")
	check("minimap deer dot own colour",
		deer_dot == Minimap.creature_dot_color("fawn")
			and deer_dot != Minimap.creature_dot_color(
				"beast")
			and deer_dot.a > 0.9, deer_dot)
	check("minimap boar dot distinct",
		Minimap.creature_dot_color("boar")
			!= Minimap.creature_dot_color("beast")
			and Minimap.creature_dot_color("boar")
				!= deer_dot,
		Minimap.creature_dot_color("boar"))
	# Anchored pairs + cull + reveal on a live main.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	main.run_seed = 4242
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(3)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	# Anchor math against the real player spawn ring.
	main._creatures_state = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 87
	var anchor_ok := main.has_method(
		"_animal_anchor_pos")
	var dists: Array = []
	if anchor_ok:
		for kind in ["stag", "fawn", "boar"]:
			for ordinal in 2:
				var at: Vector2 = main \
					._animal_anchor_pos(
						kind, ordinal, rng)
				dists.append(at.distance_to(
					main._spawns[0]))
			var third: Vector2 = main \
				._animal_anchor_pos(kind, 2, rng)
			if not is_nan(third.x):
				anchor_ok = false
	check("anchored pairs 16-26m from player spawn",
		anchor_ok and dists.size() == 6
			and dists.all(func(d: float) -> bool:
				return d >= 16.0 and d <= 26.0),
		dists)
	check("boar anchor outside aggro window",
		dists.size() == 6 and dists[4] >= 25.0
			and dists[5] >= 25.0, dists)
	# Cull parity: deer/boar draw to 72m like rivals,
	# ordinary creatures keep the 44m trim.
	for c in [stag, boar, fawn, beast]:
		c.reparent(main)
		main._creatures.append(c)
	main._apply_render_culling()
	check("stag boar fawn cull 72m parity",
		cull_of(stag) == 72.0 and cull_of(boar) == 72.0
			and cull_of(fawn) == 72.0
			and cull_of(beast) == 44.0,
		[cull_of(stag), cull_of(boar), cull_of(fawn),
			cull_of(beast)])
	# Reveal: a hidden live creature comes back visible,
	# a dead one stays hidden.
	stag.visible = false
	fawn.visible = true
	fawn.health_node.health = 0.0
	main._revealed = false
	main._reveal_act()
	check("reveal creature visible equals alive",
		stag.visible and not fawn.visible,
		[stag.visible, fawn.visible, stag.alive,
			fawn.alive])
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
