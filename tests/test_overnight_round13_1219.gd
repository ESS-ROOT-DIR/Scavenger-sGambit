extends SceneTree
## Overnight round thirteen (2026-12-19): failure
## OPEN diagnostic gaps. Rival class anim flavor was
## dead (no class_id on rival bodies), monk crafted
## fist tiers were a forced downgrade, plot beds
## buried feet (mesh-only, no step-up), New Game
## text claimed purchases wipe, Hyperion blink
## refused landings beside structures, Merlin beam
## stacks paid invisibly. Positive controls paired.
const ClassWeapons := preload(
	"res://game/class_weapons.gd")
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
const BeamStackPips := preload(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")
const Pantheon := preload(
	"res://addons/anim/pantheon_identity.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	# Monk fist line monotonic per swing, fists stay 9.
	var titles := ["Fists", "Leather Gloves",
		"Iron Knuckles", "Mithril Knuckles"]
	var ids := ["fists", "leather_gloves",
		"iron_knuckles", "mithril_knuckles"]
	var swings: Array = []
	for i in titles.size():
		var w: Resource = load(
			"res://data/weapons/%s.tres" % ids[i])
		swings.append(float(w.damage) * (1.0
			+ ClassWeapons.monk_fist_bonus(titles[i])))
	check("monk fist tiers monotonic 9<10<12<15",
		swings == [9.0, 10.0, 12.0, 15.0], swings)
	check("control: non-fist title bonus zero",
		ClassWeapons.monk_fist_bonus("Sword") == 0.0)

	# Blink: beside lands, crossing cancels, escape out.
	var beside := BlinkToolkit.dest("starfall",
		Vector3(5, 0, 0), Vector3(0, 0, -1), 8.0,
		[Vector2(0, -8)])
	check("hyperion blink beside structure lands",
		beside == Vector3(5, 0, -8), beside)
	var crossing := BlinkToolkit.dest("starfall",
		Vector3(0, 0, 6), Vector3(0, 0, -1), 12.0,
		[Vector2(0, 0)])
	check("control: hyperion crossing still cancels",
		crossing == Vector3(0, 0, 6), crossing)
	var escape := BlinkToolkit.dest("starfall",
		Vector3.ZERO, Vector3(0, 0, -1), 8.0,
		[Vector2(0, 0)])
	check("hyperion blink out of footprint escapes",
		escape == Vector3(0, 0, -8), escape)
	var merlin := BlinkToolkit.dest("mage",
		Vector3(0, 0, 6), Vector3(0, 0, -1), 12.0,
		[Vector2(0, 0)])
	check("control: merlin phases through footprint",
		merlin == Vector3(0, 0, -6), merlin)

	# Beam pips: lit count follows stacks, zero hides.
	var pips: Node3D = BeamStackPips.new()
	root.add_child(pips)
	await process_frame
	pips.show_stacks(Vector3(0, 2.2, 0), 3)
	check("beam pips show three stacks",
		pips.lit_count() == 3, pips.lit_count())
	pips.show_stacks(Vector3(0, 2.2, 0), 9)
	check("beam pips cap at five",
		pips.lit_count() == 5, pips.lit_count())
	pips.show_stacks(Vector3(0, 2.2, 0), 0)
	check("control: zero stacks hides pips",
		pips.lit_count() == 0, pips.lit_count())
	pips.queue_free()

	# Plot bed: mesh only, no side hitbox (Micheal
	# 2026-12-21 round sixty-two supersedes SG3-10);
	# player walks through at ground height.
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var gshape := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(30, 1, 30)
	gshape.shape = gbox
	gshape.position.y = -0.5
	ground.add_child(gshape)
	root.add_child(ground)
	var refs := PlotStages.build(root, "seeded",
		Vector3.ZERO, "herb")
	var bed: Node = refs["root"].get_node_or_null(
		"BedCollision")
	check("plot bed carries no collision body", bed == null)
	var player: CharacterBody3D = load(
		"res://game/player.gd").new()
	player.position = Vector3(0, 0.05, 3.0)
	root.add_child(player)
	await physics_frame
	await physics_frame
	player.move_yaw = 0.0
	player.move_input = Vector2(0, 1)
	var max_y := 0.0
	for i in 90:
		await physics_frame
		max_y = maxf(max_y, player.position.y)
		if player.position.z < 0.2:
			break
	check("player walks through plot, no lift",
		max_y < 0.12 and player.position.z < 0.6,
		[max_y, player.position])
	player.move_input = Vector2(0, 1)
	for i in 120:
		await physics_frame
		if player.position.z < -2.0:
			break
	player.move_input = Vector2.ZERO
	for i in 30:
		await physics_frame
	check("control: walks off bed back to ground",
		player.position.z < -2.0
		and absf(player.position.y) < 0.15,
		player.position)
	player.queue_free()
	refs["root"].queue_free()
	ground.queue_free()

	# Live main: rival class_id flavor, new game text.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var flavored := 0
	var classes_seen := {}
	for rival in main._rivals:
		var cid := str(rival.get("class_id"))
		if cid != "" and not Pantheon.detail(cid).is_empty():
			flavored += 1
			classes_seen[cid] = true
	check("rivals carry class_id with anim flavor",
		flavored == main._rivals.size()
		and classes_seen.size() >= 3,
		[flavored, main._rivals.size(), classes_seen])
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("new game text keeps purchases, wipes rest",
		main_text.find(
			"Purchases you paid for are kept.") >= 0
		and main_text.find(
			"abilities, purchases, farm") < 0)
	# Wipe behavior: entitlement survives, progress dies.
	main._meta.shards = 500
	main._meta.remove_ads = true
	main._meta.wipe()
	check("control: wipe keeps entitlement, shards zero",
		bool(main._meta.remove_ads)
		and int(main._meta.shards) == 0,
		[main._meta.remove_ads, main._meta.shards])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
