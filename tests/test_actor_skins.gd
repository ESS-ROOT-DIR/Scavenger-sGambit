extends SceneTree
## Micheal 2026-12-18: character creator pantheon presets
## integrated as actor skins, all nine classes, player and
## rivals. Difficulty buttons just difficulty, no rival
## count, roster is the surprise.
## Run: godot --headless -s tests/test_actor_skins.gd

const ActorSkin := preload("res://game/actor_skin.gd")
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")
const Roster := preload("res://game/rival_roster.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# All nine presets exist in the vendored creator and map
	# one to one from archetypes.
	var map_ok := ActorSkin.PRESET_FOR.size() == 9
	for entry in Roster.ENTRIES:
		var preset := ActorSkin.preset_for(str(entry["archetype"]))
		if preset != str(entry["title"]).to_lower() \
				or preset not in Creator.PRESETS:
			map_ok = false
	check("nine archetypes map to nine creator presets", map_ok,
		ActorSkin.PRESET_FOR)
	check("grunt has no mantle preset, plain vessel wears",
		ActorSkin.preset_for("grunt") == "")

	# Every preset builds a rigged body inside lag bounds:
	# low tier mesh count, shadows off, joints with rest meta.
	for archetype in ActorSkin.PRESET_FOR:
		var visual := Node3D.new()
		visual.position.y = 0.85
		root.add_child(visual)
		var body := ActorSkin.apply(visual, archetype, "low")
		var joints_ok := body != null
		for joint in ["ArmL", "ArmR", "LegL", "LegR", "Head"]:
			var j := body.get_node_or_null("Rig/" + joint) \
				if body else null
			if j == null or not j.has_meta("rest"):
				joints_ok = false
		var shadow_on := 0
		var stack: Array = [body]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			if node is MeshInstance3D and (node as MeshInstance3D) \
					.cast_shadow != GeometryInstance3D \
					.SHADOW_CASTING_SETTING_OFF:
				shadow_on += 1
			stack.append_array(node.get_children())
		check("preset body %s rigged bounded" % archetype,
			joints_ok and shadow_on == 0
			and ActorSkin.mesh_count(body) <= 130
			and str(body.get_meta("actor_preset"))
				== ActorSkin.preset_for(archetype),
			[ActorSkin.mesh_count(body), shadow_on])
		visual.queue_free()

	# Live bodies: player medium, rivals low, limb anim poses
	# creator joints, held weapon lands in the creator hand,
	# death fall takes the whole body and reset restores it.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("phantom")
	main._transition_stage = -1
	main._meta.difficulty = 3
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	var player_body: Node = main._player.get_node_or_null(
		"Visual/Character") if main._player.has_node("Visual") else null
	if player_body == null:
		for child in main._player.get_children():
			if child is Node3D and child.has_node("Character"):
				player_body = child.get_node("Character")
	check("player wears lilith preset medium",
		player_body != null
		and str(player_body.get_meta("actor_preset")) == "lilith"
		and str(player_body.get_meta("actor_tier")) == "medium",
		player_body)
	var rivals_ok: bool = main._rivals.size() == 9
	var presets_seen := {}
	for rival in main._rivals:
		var b: Node = rival._visual.get_node_or_null("Character")
		if b == null or str(b.get_meta("actor_tier")) != "low":
			rivals_ok = false
		else:
			presets_seen[str(b.get_meta("actor_preset"))] = true
	check("nine rivals wear nine presets low",
		rivals_ok and presets_seen.size() == 9, presets_seen.keys())
	var iris: Node3D = main._rivals[0]
	var anim: Node = iris.get_node_or_null("LimbAnim")
	var arm: Node3D = iris._visual.get_node_or_null(
		"Character/Rig/ArmR")
	anim.pose(5.0, 1.2, "punch", 0.5, false, false)
	check("limb anim poses creator joints",
		arm != null and absf(arm.rotation.x) > 0.01,
		arm.rotation if arm else null)
	iris.refresh_weapon_visual()
	anim.show_weapon("Sword")
	# Held rides the Hand joint so elbow bend carries it
	# (gait knees slice); count meshes under Hand, not Arm.
	var hand: Node3D = arm.get_node_or_null("Elbow/Hand")
	var held := 0
	if hand != null:
		for child in hand.get_children():
			if child is MeshInstance3D:
				held += 1
	check("held weapon in creator hand", held > 0, held)
	var body_node: Node3D = iris._visual.get_node("Character")
	# Pose above ran at sprint speed: body sits at stride-bob
	# height, so the true base is the anim's captured base.
	var base_y: float = anim._rig_base_y
	var base_scale := body_node.scale
	anim.start_death_fall(0.45)
	for i in 10:
		anim._process(0.05)
	check("death fall rotates whole creator body",
		absf(body_node.rotation.x) > 0.5, body_node.rotation)
	anim.reset_pose()
	iris.visible = true
	check("reset restores creator body base",
		body_node.rotation == Vector3.ZERO
		and is_equal_approx(body_node.position.y, base_y)
		and body_node.scale == base_scale,
		[body_node.position.y, body_node.scale])

	# Difficulty fat slider: Normal/Nightmare ends only,
	# no count surprise, middle stops unlabeled.
	var matches_src := FileAccess.get_file_as_string(
		"res://game/matches.gd")
	check("difficulty slider ends only no rival count",
		"%d rivals" not in matches_src
		and "Rivals: " not in matches_src
		and '"Normal"' in matches_src
		and '"Nightmare"' in matches_src
		and "diff_slider" in matches_src)
	print("FAILURES ", failures)
	quit(1 if failures else 0)
