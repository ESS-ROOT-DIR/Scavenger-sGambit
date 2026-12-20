extends SceneTree
## Round fifty-five (Micheal 10:51 EST): Armory
## unlocked, rocking Atlas, hopefully he can see his
## new weapons and armor. Affixes on tier 3 and 4
## armor, already meant to happen. Tier 4 special
## stuff when permanent is later's problem, parked.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	var AT = load("res://addons/armor_toolkit/armor_toolkit.gd")
	var GA = load("res://game/gear_affixes.gd")
	# Armor tiers: cloth 1, leather 2, iron 3, mithril 4.
	check("armor tiers named",
		AT.tier_of("cloth_armor") == 1
		and AT.tier_of("leather_armor") == 2
		and AT.tier_of("iron_armor") == 3
		and AT.tier_of("mithril_armor") == 4
		and AT.tier_of("") == 0)
	# Tier 1/2 armor never rolls an affix.
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var low_clean := true
	for i in 200:
		for id in ["cloth_armor", "leather_armor"]:
			var a: Dictionary = AT.roll_affix(id, rng)
			if str(a.get("affix_id", "x")) != "":
				low_clean = false
	check("tier1-2 armor affix-free", low_clean)
	# Tier 3 and 4 roll the gear ladder: over many
	# seeded rolls, non-grey affixes land with real
	# effects, grey stays possible (grind, not gift).
	for id in ["iron_armor", "mithril_armor"]:
		var seen := {}
		var effects_ok := true
		for i in 400:
			var a: Dictionary = AT.roll_affix(id, rng)
			seen[str(a["rarity"])] = true
			if str(a["affix_id"]) != "" \
					and (a["effects"] as Dictionary).is_empty():
				effects_ok = false
			# Clean rebuild: a stored affix cannot
			# invent stats beyond the table.
			if GA.clean(a)["effects"] != a["effects"]:
				effects_ok = false
		check(id + " rolls affix ladder",
			seen.has("grey") and seen.has("green")
			and seen.has("purple") and effects_ok, seen)
	# Atlas line: iron (tier3) then mithril (tier4),
	# top armor Armory gated, first armor open.
	check("atlas armor line tier3-4",
		AT.line_for("shield") == ["iron_armor", "mithril_armor"])
	# Visibility text helpers: titles and costs read
	# plain, so Skills rows and craft toasts can name
	# the new weapon and armor and what they cost.
	check("armor title plain",
		AT.title_of("mithril_armor") == "Mithril Armor"
		and AT.title_of("iron_armor") == "Iron Armor")
	check("armor cost text plain",
		AT.cost_text(AT.costs_for("mithril_armor"))
			== "4 Mithril, 2 Iron Ore, 2 Hide",
		AT.cost_text(AT.costs_for("mithril_armor")))
	# Main wiring: craft toasts name weapon and armor,
	# armor affix folds into _effect, Skills shows
	# gear rows. Source checks, few and load-bearing.
	var src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("weapon craft toast wired",
		"Crafted %s" in src)
	check("armor affix stored and folded",
		"armor_affix" in src
		and "_armor_affix_total" in src)
	check("skills gear rows wired",
		"_gear_lines" in src and "GearLines" in src)
	check("fresh armor clears affix",
		src.count("armor_affix") >= 4, src.count("armor_affix"))
	# Seed row (10:57): each seed type sexy icon and
	# amount, no name, center above water can in fence.
	var icons_ok := true
	for kind in ["herb", "swift_mint", "frost_mint",
			"gold_wheat", "ember_pepper", "shadow_cap"]:
		if not ResourceLoader.exists(
				"res://assets/icons/seed_%s.png" % kind):
			icons_ok = false
	check("six seed icons painted", icons_ok)
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("seed row icon amount no name",
		"SeedRow" in farm_src and "SeedChip_" in farm_src
		and "hud_seed.text" not in farm_src)
	check("seed row fence gated",
		"hud_seed_row.visible = bool(ctx[\"in_fenced_plots\"])"
			in farm_src)
	# Countdown (11:01): ring fraction exact left/total,
	# border on the cover, number pop wired.
	var ring = load(
		"res://addons/countdown_ring/countdown_ring.gd").new()
	ring.set_left(2.5, 5.0)
	check("countdown ring accurate half",
		absf(ring.fraction() - 0.5) < 0.001, ring.fraction())
	ring.set_left(9.0, 5.0)
	check("countdown ring clamps full",
		ring.fraction() == 1.0, ring.fraction())
	check("countdown border and pop wired",
		"LoadingBorder" in src and "CountdownRing" in src
		and "_update_countdown" in src)
	# Brought meal icon painted set, file present.
	check("brought meal icon present",
		ResourceLoader.exists(
			"res://assets/icons/brought_meal.png"))
	print("round55: %s, failures: %d"
		% ["ok" if failures == 0 else "red", failures])
	quit(1 if failures > 0 else 0)
