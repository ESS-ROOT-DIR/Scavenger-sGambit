extends RefCounted
## Crafting/hotbar panels toolkit: modular chunk 3,
## caller-applies. Data in, render out, consumable use out
## as hook calls. This owns the bag display lines and the
## Backpack (craft) and Bag panel bodies that feed the
## hotbar consumable slots. The game owns panel open/close
## state, inventory mutation, relic ownership, and healing;
## hotbar construction itself lives in the HUD toolkit
## (chunk 2). Bag counts, seed/bait stock, class title,
## relic lines, the panel button factory, and consumable
## actions arrive as arguments/hooks, so the addon never
## reaches into main or game data. No main-scene mass.

## Bag display names: proper names, collected only. Empty
## and zero entries never list (Micheal bag screenshot: raw
## ids at x0 clutter, ironwood/heartwood/seeds missing).
const BAG_ITEM_NAMES := [["wood", "Pine Wood"],
	["ironwood", "Ironwood"], ["heartwood", "Heartwood"],
	["stone", "Stone"], ["iron_ore", "Iron Ore"],
	["mithril", "Mithril"], ["gold_ore", "Gold Ore"],
	["herb", "Grasses"], ["rope", "Rope"], ["hide", "Hide"],
	["cloth", "Cloth"], ["bandage", "Bandage"],
	["meat", "Raw Meat"], ["cooked_meat", "Cooked Meat"],
	["rabbit_foot", "Rabbit Foot"], ["sinew", "Sinew"],
	["bat_wing", "Bat Wing"], ["guano", "Guano"],
	["tallow", "Tallow"], ["venison", "Venison"],
	["boar_meat", "Boar Meat"], ["tusk", "Tusk"],
	["antler", "Antler"], ["wolf_pelt", "Wolf Pelt"],
	["fang", "Fang"], ["cooked_venison", "Cooked Venison"],
	["boar_feast", "Boar Feast"],
	["tallow_candle", "Tallow Candle"],
	["bat_wing_elixir", "Bat Wing Elixir"],
	["rabbit_foot_charm", "Rabbit Foot Charm"],
	["antler_tonic", "Antler Tonic"],
	["wolf_pelt_cloak", "Wolf Pelt Cloak"],
	["guano_fertilizer", "Guano Fertilizer"],
	["sinew_bowstring", "Sinew Bowstring"],
	["tusk_dagger", "Tusk Dagger"],
	["fang_amulet", "Fang Amulet"]]
const SEED_NAMES := {"herb": "Herb Seed",
	"swift_mint": "Swift Mint Seed",
	"shadow_cap": "Shadow Cap Seed",
	"ember_pepper": "Ember Pepper Seed",
	"frost_mint": "Frost Mint Seed",
	"gold_wheat": "Gold Wheat Seed"}

## Bag display lines in display order: bag items first,
## then seed stock, bait, fertilizer. Zero counts never
## list. A null bag reads as empty; unknown seed kinds
## fall back to a capitalized name.
static func bag_lines(bag: Variant, seed_stock: Dictionary,
		bait_stock: Dictionary, fertilizer: int) -> Array[String]:
	var lines: Array[String] = []
	for row in BAG_ITEM_NAMES:
		var count := 0
		if bag != null and bag.has_method("count"):
			count = int(bag.count(str(row[0])))
		if count > 0:
			lines.append("%s x%d" % [str(row[1]), count])
	for kind in seed_stock:
		var seed_count := int(seed_stock[kind])
		if seed_count > 0:
			var seed_name := str(SEED_NAMES.get(kind,
				str(kind).replace("_", " ").capitalize()
				+ " Seed"))
			lines.append("%s x%d" % [seed_name, seed_count])
	if int(bait_stock.get("worm", 0)) > 0:
		lines.append("Worm Bait x%d"
			% int(bait_stock["worm"]))
	if int(bait_stock.get("glow_grub", 0)) > 0:
		lines.append("Glow Grub Bait x%d"
			% int(bait_stock["glow_grub"]))
	if fertilizer > 0:
		lines.append("Fertilizer x%d" % fertilizer)
	return lines

static func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	return label

## Backpack (craft) panel body: bag tally label, then the
## class relic titles label only when any are owned. The
## caller opened the panel and appends Back/Close after.
static func build_craft_panel(box: Container,
		lines: Array, class_title: String,
		relic_titles: Array) -> void:
	var tally := _label("\n".join(PackedStringArray(lines))
		if not lines.is_empty() else "Empty")
	box.add_child(tally)
	if not relic_titles.is_empty():
		box.add_child(_label("%s Relics: %s"
			% [class_title, ", ".join(PackedStringArray(relic_titles))]))

## Bag panel body (rows land wherever the factory
## puts them, the panel box in game): relic header/lines as disabled rows,
## Empty only when bag and relics are both empty, bag
## lines as disabled rows, then bandage/cooked meat use
## rows when stocked. panel_button(text, enabled, action)
## is the caller's button factory; consumable hooks apply
## the heal in the game. Missing hooks render inert rows.
static func build_bag_panel(lines: Array,
		class_title: String, relic_lines: Array,
		bandage_count: int, cooked_meat_count: int,
		panel_button: Callable, on_bandage: Callable,
		on_cooked_meat: Callable) -> void:
	if not panel_button.is_valid():
		return
	var inert := func() -> void: pass
	if not relic_lines.is_empty():
		panel_button.call("%s Relics (%d):"
			% [class_title, relic_lines.size()], false, inert)
		for line in relic_lines:
			panel_button.call(str(line), false, inert)
	if lines.is_empty() and relic_lines.is_empty():
		panel_button.call("Empty", false, inert)
	for line in lines:
		panel_button.call(str(line), false, inert)
	if bandage_count > 0:
		panel_button.call(
			"Use bandage: instant 20%% heal (x%d)"
				% bandage_count, true,
			on_bandage if on_bandage.is_valid() else inert)
	if cooked_meat_count > 0:
		panel_button.call(
			"Eat cooked meat: 50%% heal over 12s (x%d)"
				% cooked_meat_count, true,
			on_cooked_meat if on_cooked_meat.is_valid()
				else inert)
