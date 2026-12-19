extends SceneTree
## Micheal 2026-12-19: realistic crop growth stages after
## watering, wheat/peppers/etc distinct, not reskins.
const Plots := preload("res://game/plot_stage_visuals.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _count(root_node: Node, part: String) -> int:
	var n := 0
	var stack: Array = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if str(node.get_meta("part", "")) == part:
			n += 1
		for c in node.get_children():
			stack.append(c)
	return n
func _build(kind: String, stage: String) -> Node:
	var host := Node3D.new()
	root.add_child(host)
	var refs: Dictionary = Plots.build(host, stage, Vector3.ZERO, kind)
	return refs["root"]
func _init() -> void:
	var wheat_half := _build("gold_wheat", "half")
	var wheat_full := _build("gold_wheat", "full")
	check("wheat is stalks and grain heads",
		_count(wheat_full, "WheatStalk") == 9
		and _count(wheat_full, "WheatHead") == 9
		and _count(wheat_full, "Canopy") == 0
		and _count(wheat_full, "Bud") == 0)
	check("wheat half green no awns full awned",
		_count(wheat_half, "WheatAwn") == 0
		and _count(wheat_full, "WheatAwn") == 27)
	var pep_half := _build("ember_pepper", "half")
	var pep_full := _build("ember_pepper", "full")
	check("pepper bush broad leaves hanging fruit",
		_count(pep_full, "PepperLeaf") >= 24
		and _count(pep_full, "PepperFruit") == 15
		and _count(pep_full, "Canopy") == 0)
	check("pepper half flowers green fruit",
		_count(pep_half, "PepperFlower") == 9
		and _count(pep_half, "PepperFruit") == 6)
	var herb_full := _build("herb", "full")
	check("herb rosette with flowers",
		_count(herb_full, "HerbLeaf") == 30
		and _count(herb_full, "HerbFlower") == 15)
	var swift_full := _build("swift_mint", "full")
	var frost_full := _build("frost_mint", "full")
	check("mint runners paired leaves",
		_count(swift_full, "MintRunner") == 3
		and _count(swift_full, "MintLeaf") == 30
		and _count(swift_full, "MintTip") == 15)
	check("frost mint crystals distinct from swift",
		_count(frost_full, "FrostCrystal") == 15
		and _count(frost_full, "MintTip") == 0)
	var cap_half := _build("shadow_cap", "half")
	var cap_full := _build("shadow_cap", "full")
	check("shadow cap mushroom cluster",
		_count(cap_full, "CapStem") == 7
		and _count(cap_full, "CapTop") == 7
		and _count(cap_full, "Canopy") == 0)
	check("cap half closed full gills and spots",
		_count(cap_half, "CapGills") == 0
		and _count(cap_full, "CapGills") == 7
		and _count(cap_full, "CapSpot") == 21)
	# Watered sprouts already shaped like the species.
	check("watered wheat blades not generic sprout",
		_count(_build("gold_wheat", "watered"), "WheatBlade") == 9)
	check("watered pepper cotyledons",
		_count(_build("ember_pepper", "watered"), "PepperLeaf") == 6)
	check("watered cap pins",
		_count(_build("shadow_cap", "watered"), "CapTop") == 3)
	# Positive controls: empty bare, full ring, clock law.
	check("empty positive control bare",
		_count(_build("gold_wheat", "empty"), "WheatStalk") == 0)
	check("full ready ring every kind",
		_count(wheat_full, "ReadyRing") == 1
		and _count(cap_full, "ReadyRing") == 1)
	check("crop clock still exactly 24h",
		Plots.HALF_GROW_SECONDS == 24 * 3600
		and Plots.normalized_grow_span({}) == 24 * 3600)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
