extends SceneTree
## Round one hundred three: Claude findings. INDEX.md
## current law, farm cast/catch/prompt centered at any
## aspect, elixir rarity ladder steps up, recipe tables
## agree, cauldron cards with needs only (no owned
## counts, Micheal 2026-12-20 law stands).
const Recipes := preload("res://game/farm_recipes.gd")
const Crops := preload("res://game/crop_progression.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func total(e: Dictionary) -> float:
	return float(e.get("damage", 0.0)) \
		+ float(e.get("heal", 0.0)) \
		+ float(e.get("haste", 0.0))
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var index := FileAccess.get_file_as_string(
		"res://INDEX.md")
	check("INDEX difficulty buttons not slider",
		index.find("fat slider") < 0
		and index.find("difficulty buttons") >= 0)
	check("INDEX relics kept not one retained",
		index.find("one retained") < 0
		and index.find("keep the relic") >= 0)
	# Elixir ladder: common < uncommon < rare < legendary.
	var battle: Dictionary = Recipes.new() \
		.get_script().get_script_constant_map() \
		.get("BATTLE_EFFECT", {})
	var storm := total(Recipes.effect("storm_tea"))
	var shadow := total(Recipes.effect("shadow_broth"))
	var fire := total(Recipes.effect("fire_elixir"))
	var frost := total(Recipes.effect("frost_ward"))
	check("elixir ladder steps up by tier",
		not battle.is_empty()
		and total(battle) < storm and storm < shadow
		and absf(shadow - fire) < 0.001
		and fire < frost,
		[total(battle), storm, shadow, fire, frost])
	# Recipe tables agree on shared ids.
	var agree := true
	for rid in ["herb_meal", "shadow_broth",
			"fire_elixir", "frost_ward"]:
		var a: Dictionary = Recipes.recipe(rid) \
			.get("ingredients", {})
		var b: Dictionary = Crops.RECIPES[rid] \
			.get("ingredients", {})
		if a != b:
			agree = false
	check("recipe tables agree shared ids", agree)
	# Farm UI centered anchors + cauldron cards.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var cast: Control = farm.cast_bar
	check("cast bar center anchored",
		absf(cast.anchor_left - 0.5) < 0.01
		and absf(cast.offset_left + 300.0) < 0.01
		and absf(cast.offset_right - 300.0) < 0.01,
		[cast.anchor_left, cast.offset_left,
			cast.offset_right])
	var catch_l: Control = farm.catch_label
	check("catch label center anchored",
		absf(catch_l.anchor_left - 0.5) < 0.01
		and absf(catch_l.offset_left + 300.0) < 0.01
		and absf(catch_l.offset_right - 300.0) < 0.01)
	var prompt: Control = farm.hud_prompt
	check("hud prompt center anchored real width",
		absf(prompt.anchor_left - 0.5) < 0.01
		and prompt.offset_right > prompt.offset_left,
		[prompt.anchor_left, prompt.offset_left,
			prompt.offset_right])
	farm._show_bag("cauldron", true)
	await process_frame
	var cards := 0
	var owned_leak := false
	for node in farm.find_children("*", "PanelContainer",
			true, false):
		if str(node.name).begins_with("RecipeCard_"):
			cards += 1
			for label in node.find_children("*", "Label",
					true, false):
				if str(label.text).find(" / ") >= 0:
					owned_leak = true
	check("cauldron recipe cards five", cards == 5, cards)
	check("cards needs only no owned counts",
		not owned_leak)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
