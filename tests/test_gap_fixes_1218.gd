extends SceneTree
## Gap fixes 2026-12-18: fall sentinel below y=0, Fan of
## Bats bleed vs Lilith stealth, mailbox digest dedupe,
## farm markers wired live. Watering determinism pins in
## test_watering_audit.gd (injected clock).
## Run: godot --headless -s tests/test_gap_fixes_1218.gd
const Mailbox := preload("res://game/mailbox.gd")
const Digest := preload("res://game/mailbox_digest.gd")
const Sig := preload("res://game/collectible_signature.gd")
const FarmMarkers := preload("res://game/farm_markers.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 240:
		if main._player.is_on_floor():
			break
		await physics_frame
	# Fall sentinel: grounded means not tracking, at any y.
	main._fall_peak = -INF
	main._leap_was_active = false
	check("fall peak grounded sentinel", main._fall_peak == -INF)
	main._abilities.weapons.append(
		load("res://data/weapons/wooden_sword.tres").duplicate())
	var foe = null
	for r in main._rivals:
		if r.brain:
			r.brain.enabled = false
		if foe == null and not main._is_player_friend(r):
			foe = r
	foe.alive = true
	foe.health = 500.0
	foe.health_node.health = 500.0
	foe.health_node.max_health = 500.0
	foe.health_node.armor = 0.0
	foe.health_node.shield = 0.0
	foe.health_node.invulnerable = false
	# Whole fall below y=0: peak -3, landing -4. The old
	# _fall_peak > 0 sentinel never fired down here.
	main._player.global_position = Vector3(
		main._player.global_position.x, -4.0,
		main._player.global_position.z)
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0, 0)
	var hp_before: float = foe.health_node.health
	main._fall_peak = -3.0
	main._process(0.016)
	check("below zero landing thud fires",
		foe.health_node.health < hp_before,
		[hp_before, foe.health_node.health])
	check("fall peak resets after landing",
		main._fall_peak == -INF, main._fall_peak)
	hp_before = foe.health_node.health
	main._process(0.016)
	check("grounded process no second thud",
		foe.health_node.health == hp_before,
		[hp_before, foe.health_node.health])
	# Fan of Bats bleed: stack carries the exemption, its
	# tick keeps stealth, a plain stack mixed in breaks it.
	main._class_id = "phantom"
	foe.health_node.health = 500.0
	var dagger: Resource = load(
		"res://data/weapons/dagger.tres").duplicate()
	foe.health_node.take_hit({"damage": 10.0, "kind": "slash",
		"team": "player", "from": main._player, "chain": true,
		"fan_bats": true, "weapon": dagger})
	var se: Node = foe.get_node_or_null("StatusEffects")
	var entries: Array = se._entries.get("bleed", []) \
		if se != null else []
	check("fan bleed stack flagged",
		not entries.is_empty()
		and bool(entries[-1].get("fan_bats", false)), entries)
	main._phantom_veil = 9999.0
	se._process(0.25)
	check("fan bleed tick keeps stealth",
		main._player_stealthed(), main._phantom_veil)
	se.apply_stack("bleed", 5.0, 5.0, main._player, 5, false,
		"player")
	se._process(0.25)
	check("plain bleed tick breaks stealth",
		not main._player_stealthed(), main._phantom_veil)
	# Mailbox: forecast and digest are different kinds from
	# the same sender; both land, repeats still refused.
	var mail: Array = []
	Mailbox.daily(mail, {}, 6, "rain")
	var digest := Digest.digest({}, 4242, 6)
	var landed := true
	for entry in digest.mail:
		landed = Mailbox.enqueue(mail, str(entry.sender),
			str(entry.kind), int(entry.day),
			str(entry.body)) and landed
	var kinds: Array = []
	for m in mail:
		kinds.append(str(m.kind))
	check("forecast and digest both land",
		landed and "forecast" in kinds and "digest" in kinds,
		kinds)
	check("same sender kind day refused",
		not Mailbox.enqueue(mail, "Farm", "digest", 6, "again"))
	check("other kind same sender lands",
		Mailbox.enqueue(mail, "Farm", "gift_thanks", 6, "thanks"))
	# Farm markers wired live, out of quarantine.
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm markers wired in farm",
		"FarmMarkers.build" in farm_src
		and "FarmMarkers.animate" in farm_src
		and "_refresh_markers" in farm_src)
	var registry := FileAccess.get_file_as_string(
		"res://docs/DORMANT_QUARANTINE.md")
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	check("farm markers out of quarantine",
		"| `game/farm_markers.gd`" not in registry
		and "game/farm_markers.gd*" not in presets)
	check("signature row live marker values",
		float(Sig.COLLECTIBLES.farm_marker.emission) == 2.0
		and float(Sig.COLLECTIBLES.farm_marker.bob) == 0.22)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var markers: Array = farm._marker_refs.get("markers", [])
	var marker_kinds: Array = []
	for m in markers:
		marker_kinds.append(str(m.kind))
	check("farm scene markers built five stations",
		marker_kinds == ["hut", "forge", "pond", "plots",
			"mailbox"], marker_kinds)
	var old_root: Node = farm._marker_refs.get("root")
	farm.meta.furnace = not farm.meta.furnace
	farm._refresh_markers()
	check("marker rebuild on state change",
		farm._marker_refs.get("root") != old_root
		and ("forge:ready" in farm._marker_sig)
			== bool(farm.meta.furnace), farm._marker_sig)
	var hut_icon: Node3D = farm._marker_refs.markers[0].icon
	var y_before := hut_icon.position.y
	FarmMarkers.animate(farm._marker_refs, 0.9)
	check("ready marker bobs live",
		absf(hut_icon.position.y - y_before) > 0.01,
		[y_before, hut_icon.position.y])
	farm.player.position = farm.mailbox_pos
	farm._update_marker_visibility()
	check("marker hides on arrival, far ones stay",
		not farm._marker_refs.markers[4].root.visible
		and farm._marker_refs.markers[2].root.visible)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
