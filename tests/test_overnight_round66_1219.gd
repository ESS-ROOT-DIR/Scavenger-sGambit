extends SceneTree
## Round sixty-six (Micheal 2026-12-21 08:18 EST):
## plot timers yellow with black border, same size.
## Meal that uses 3 fish needs a boost, too similar
## to just plain fish. What's spice, where to get,
## maybe expensive shop item if no source already.
const Foods := preload("res://game/foods.gd")
const Drops := preload("res://game/resource_drops.gd")
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	# Timer label: yellow fill, black border, same
	# size as round sixty-three (font 40, pixel 0.004).
	var host := Node3D.new()
	root.add_child(host)
	var refs := PlotStages.build_timer_bar(
		host, Vector3.ZERO)
	var label: Label3D = refs["label"]
	check("timer yellow", label.modulate.r > 0.9
		and label.modulate.g > 0.7
		and label.modulate.b < 0.35, label.modulate)
	check("timer black border",
		label.outline_modulate.r < 0.05
		and label.outline_modulate.g < 0.05
		and label.outline_modulate.b < 0.05
		and label.outline_size >= 8,
		[label.outline_modulate, label.outline_size])
	check("timer same size", label.font_size == 40
		and absf(label.pixel_size - 0.004) < 0.0001,
		[label.font_size, label.pixel_size])
	refs["span"] = 86400
	PlotStages.set_timer_bar(refs, 0.5)
	check("timer time only", label.text == "12:00 left",
		label.text)
	# 3-fish meal boost: basic clearly above the old
	# plain-fish-identical 8/8/5, ladder still steps.
	var b := Foods.effect("basic")
	var r := Foods.effect("rare")
	var l := Foods.effect("legendary")
	check("basic meal boosted", b.damage >= 0.14
		and b.heal >= 0.14 and b.haste >= 0.08, b)
	check("meal ladder steps", r.damage > b.damage
		and l.damage > r.damage
		and r.haste > b.haste
		and l.haste > r.haste, [b, r, l])
	# Spice source audit: tree table carries spice and
	# a seeded roll can pay it; ironwood and heartwood
	# tables carry it too.
	var tree_spice := false
	for d in Drops.DROPS["tree"]:
		if str(d["id"]) == "spice":
			tree_spice = true
	check("spice in tree drops", tree_spice)
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var got := ""
	for i in 2000:
		var roll := Drops.roll("tree", rng)
		if roll == "spice":
			got = roll
			break
	check("tree roll pays spice", got == "spice")
	# Expensive shop route: farm shop sells spice for
	# 500 gold into crop stock, ready-light law.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	farm.meta.gold = 600
	farm.meta.crop_stock["spice"] = 0
	farm._show_bag("shop", true)
	for i in 5:
		await process_frame
	var spice_b: Button = farm.find_child(
		"SpiceButton", true, false)
	check("spice shop row", spice_b != null
		and spice_b.text.find("500 gold") >= 0,
		spice_b.text if spice_b else "missing")
	if spice_b:
		spice_b.pressed.emit()
		for i in 3:
			await process_frame
	check("spice bought to stock",
		int(farm.meta.crop_stock.get("spice", 0)) == 1
		and farm.meta.gold == 100,
		[farm.meta.crop_stock.get("spice", 0),
			farm.meta.gold])
	# Stations separate, each own clean (08:19):
	# grill grilling only, oven oven only, cauldron
	# elixirs only, glow grub bait in the bag.
	farm._show_bag("grill", true)
	for i in 5:
		await process_frame
	check("grill no glow grub bait",
		farm.find_child("GlowGrubButton", true, false) == null
		and farm.find_child("GrillMealButton", true, false) != null)
	farm._show_bag("oven", true)
	for i in 5:
		await process_frame
	check("oven meals no grill rows",
		farm.find_child("MealCraftButton_basic", true, false) != null
		and farm.find_child("GrillMealButton", true, false) == null)
	farm._show_bag("cauldron", true)
	for i in 5:
		await process_frame
	check("cauldron elixirs no food rows",
		farm.find_child("BrewElixirButton", true, false) != null
		and farm.find_child("MealCraftButton_basic", true, false) == null)
	farm._show_bag("bag", true)
	for i in 5:
		await process_frame
	check("glow grub bait in bag",
		farm.find_child("GlowGrubButton", true, false) != null)
	# Companion flow (08:21): class page clean, own
	# bordered companion page after.
	var matches = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 10:
		await process_frame
	matches._meta.unlocks.append("companion")
	matches._show_classes(false)
	for i in 5:
		await process_frame
	check("class page no companion mess",
		matches.find_child("CompanionCard_orby",
			true, false) == null)
	matches._show_companions(false)
	for i in 5:
		await process_frame
	check("companion own bordered page",
		matches.find_child("CompanionCard_orby",
			true, false) != null
		and matches.find_child("MatchesBorder",
			true, false) != null)
	var Comp = load(
		"res://addons/companions/companions.gd")
	var pet_off: Vector3 = Comp.follow_offset(
		"pet", 1.0, Vector3.RIGHT, Vector3.BACK)
	var orby_off: Vector3 = Comp.follow_offset(
		"orby", 1.0, Vector3.RIGHT, Vector3.BACK)
	var wisp_a: Vector3 = Comp.follow_offset(
		"sprite", 0.0, Vector3.RIGHT, Vector3.BACK)
	var wisp_b: Vector3 = Comp.follow_offset(
		"sprite", 1.4, Vector3.RIGHT, Vector3.BACK)
	check("pip walks ground", pet_off.y < 0.4, pet_off)
	check("wheatley floats", orby_off.y > 1.8, orby_off)
	check("wisp circles body",
		wisp_a.distance_to(wisp_b) > 1.0
		and absf(Vector2(wisp_a.x, wisp_a.z).length()
			- 0.95) < 0.01, [wisp_a, wisp_b])
	check("wheatley blink cycle",
		Comp.blink_amount(0.07) > 0.9
		and Comp.blink_amount(1.5) == 0.0)
	var Main = load("res://game/main.gd")
	var dagger = load(
		"res://data/weapons/stone_dagger.tres")
	var bow = load("res://data/weapons/bow.tres")
	check("artemis dagger bow speed",
		absf(dagger.cooldown
			* Main._artemis_attack_cooldown_mult(
				dagger, 0)
			- bow.cooldown * 1.25) < 0.001,
		Main._artemis_attack_cooldown_mult(dagger, 0))
	print("round66: failures: %d" % failures)
	quit(1 if failures > 0 else 0)
