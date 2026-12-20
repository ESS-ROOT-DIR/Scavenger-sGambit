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

## Bag display names: raw materials found this run only
## (Micheal 2026-12-19: Bag only materials found this run,
## never recipes). Crafted recipe outputs, bandage/cooked
## meat, seeds, bait, and fertilizer never list here:
## consumables live on the hotbar, recipes in Backpack,
## farm stock on the farm. Proper names, collected only;
## empty and zero entries never list.
const BAG_ITEM_NAMES := [["wood", "Pine Wood"],
	["ironwood", "Ironwood"], ["heartwood", "Heartwood"],
	["stone", "Stone"], ["iron_ore", "Iron Ore"],
	["mithril", "Mithril"], ["gold_ore", "Gold Ore"],
	["herb", "Grasses"], ["rope", "Rope"], ["hide", "Hide"],
	["cloth", "Cloth"], ["meat", "Raw Meat"],
	["rabbit_foot", "Rabbit Foot"], ["sinew", "Sinew"],
	["bat_wing", "Bat Wing"], ["guano", "Guano"],
	["tallow", "Tallow"], ["venison", "Venison"],
	["boar_meat", "Boar Meat"], ["tusk", "Tusk"],
	["antler", "Antler"], ["wolf_pelt", "Wolf Pelt"],
	["fang", "Fang"]]

## Bag display lines in display order: this run's raw
## materials only. Zero counts never list. A null bag
## reads as empty.
static func bag_lines(bag: Variant) -> Array[String]:
	var lines: Array[String] = []
	for row in BAG_ITEM_NAMES:
		var count := 0
		if bag != null and bag.has_method("count"):
			count = int(bag.count(str(row[0])))
		if count > 0:
			lines.append("%s x%d" % [str(row[1]), count])
	return lines

static func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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

## Bag panel body: this run's materials as disabled rows,
## Empty when nothing found yet. No relics, no recipe
## outputs, no use rows (Micheal 2026-12-19). The caller
## appends Back/Close after.
static func build_bag_panel(lines: Array,
		panel_button: Callable) -> void:
	if not panel_button.is_valid():
		return
	var inert := func() -> void: pass
	if lines.is_empty():
		panel_button.call("Empty", false, inert)
	for line in lines:
		panel_button.call(str(line), false, inert)
