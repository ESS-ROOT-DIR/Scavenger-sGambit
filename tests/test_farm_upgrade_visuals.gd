extends SceneTree
## Farm upgrade visuals pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_upgrade_visuals.gd

const Upgrades := preload("res://game/farm_upgrade_visuals.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _named(root: Node, part_name: String) -> int:
	var n := 1 if str(root.get_meta("part", "")) == part_name else 0
	for child in root.get_children():
		n += _named(child, part_name)
	return n

func _init() -> void:
	var host := Node3D.new()
	root.add_child(host)
	check("tier clamp plain", Upgrades.clamp_tier(-2) == 0
		and Upgrades.clamp_tier(9) == 3 and Upgrades.clamp_tier(2) == 2)
	var none := Upgrades.build(host, {})
	check("all tier zero builds nothing",
		FarmVisuals.count_meshes(none["root"]) == 0,
		FarmVisuals.count_meshes(none["root"]))
	Upgrades.animate(none, 1.0)
	check("animate tier zero safe", true)
	var counts := {}
	for tier in [1, 2, 3]:
		var refs := Upgrades.build(host,
			{"hut": tier, "forge": tier, "fence": tier, "pond": tier})
		counts[tier] = FarmVisuals.count_meshes(refs["root"])
		check("tier %d positive control" % tier, counts[tier] > 20, counts[tier])
		check("tier %d mesh budget" % tier, counts[tier] < 220, counts[tier])
	check("tiers cumulative growing",
		counts[1] < counts[2] and counts[2] < counts[3], counts)
	var maxed := Upgrades.build(host,
		{"hut": 3, "forge": 3, "fence": 3, "pond": 3})
	check("hut tier3 banner chimney windows",
		_named(maxed["root"], "HutBanner") == 1
		and _named(maxed["root"], "HutChimney") == 1
		and _named(maxed["root"], "HutWindow") == 2)
	check("forge tier3 core runes sparks",
		_named(maxed["root"], "EmberCore") == 1
		and _named(maxed["root"], "RuneStone") == 8
		and _named(maxed["root"], "ForgeSparks") == 1)
	check("fence tier3 rails gate pillars",
		_named(maxed["root"], "FenceRail") == 8
		and _named(maxed["root"], "GatePanel") == 1
		and _named(maxed["root"], "FencePillar") == 4)
	check("pond tier3 fountain koi jetty",
		_named(maxed["root"], "FountainBowl") == 1
		and _named(maxed["root"], "KoiStatue") == 2
		and _named(maxed["root"], "Jetty") == 1)
	var mixed := Upgrades.build(host,
		{"hut": 99, "forge": -5, "bogus": 3})
	check("out of range tiers clamp, unknown ignored",
		mixed["tiers"] == {"hut": 3, "forge": 0, "fence": 0, "pond": 0},
		mixed["tiers"])
	check("mixed build only hut dressing",
		_named(mixed["root"], "HutBanner") == 1
		and _named(mixed["root"], "Anvil") == 0)
	Upgrades.animate(maxed, 1.0)
	var banner_moved := false
	for node in maxed["sway"]:
		if absf(node.rotation.z) > 0.001:
			banner_moved = true
	check("animate sways banner and boat", banner_moved)
	host.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
