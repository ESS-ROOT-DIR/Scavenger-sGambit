extends SceneTree
## Round one hundred two: current prices, gates,
## and relic cap law agree across README,
## INDEX_HUMAN, RELICS, and code constants.
const Meta := preload("res://game/meta.gd")
const Archetypes := preload("res://game/archetype_unlocks.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func has(doc: String, needle: String) -> bool:
	return doc.find(needle) >= 0
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var readme := FileAccess.get_file_as_string(
		"res://README.md")
	var human := FileAccess.get_file_as_string(
		"res://docs/INDEX_HUMAN.md")
	var relics := FileAccess.get_file_as_string(
		"res://docs/RELICS.md")
	var docs := readme + "\n" + human + "\n" + relics
	# Class prices and feat gates, code to docs.
	var class_rows := [
		["Zephyr", "climber", "340", "no feat gate"],
		["Vulcan", "bomber", "550", "beat Normal"],
		["Merlin", "mage", "910", "beat Normal"],
		["Vesta", "healer", "1320", "beat Hard"],
		["Lilith", "phantom", "1990", "beat Hard"],
		["Wukong", "monk", "2360", "beat Hell"],
		["Hyperion", "starfall", "3000", "beat Hell"],
	]
	var classes_ok := true
	for row in class_rows:
		classes_ok = classes_ok \
			and Archetypes.cost_of(row[1]) == int(row[2]) \
			and has(human, "| %s | %s shards | %s |" \
				% [row[0], row[2], row[3]])
	check("class prices and gates documented", classes_ok)
	# Shard shop prices and feat tiers.
	var shop_rows := [
		["supply_cache", "Supply Cache", "360", "no feat gate"],
		["iron_skin", "Iron Skin", "900", "no feat gate"],
		["swift_boots", "Swift Boots", "800", "beat Normal"],
		["herbalist", "Survivalist", "1000", "beat Normal"],
		["armory", "The Armory", "1200", "beat Hard"],
		["companion", "Companion Forge", "2000", "beat Hard"],
		["shrine_mastery", "Shrine Mastery", "5000", "beat Hell"],
	]
	var shop_ok := true
	for row in shop_rows:
		shop_ok = shop_ok \
			and int(Meta.UNLOCKS[row[0]]["cost"]) == int(row[2]) \
			and has(human, "| %s | %s shards | %s |" \
				% [row[1], row[2], row[3]])
	check("shard shop prices and gates documented", shop_ok)
	# Relic owned cap five, active cap progression.
	var meta = Meta.new()
	var caps := []
	for wins in [{}, {"0": 1}, {"1": 1}, {"2": 1}, {"3": 1}]:
		meta.victories_by_difficulty = wins
		meta.endless_relic_slot = false
		caps.append(meta.relic_cap())
	meta.endless_relic_slot = true
	var fifth := meta.relic_cap()
	check("relic cap progression documented",
		Meta.OWNED_RELIC_CAP == 5
		and caps == [1, 2, 3, 4, 4] and fifth == 5
		and has(docs, "Only five relics owned at a time per class")
		and has(docs, "1 until beat Normal, 2 after Normal, "
			+ "3 after Hard, 4 after Hell")
		and has(docs, "fifth slot unlocks on Endless day 21"),
		[caps, fifth])
	# Earned relics stay on character, no Act 2 join,
	# no retained-one loss gate, chest never rerolls.
	check("relic keeping law documented",
		has(docs, "earn the relic, keep the relic")
		and has(docs, "all earned relics stay on the character always")
		and has(docs, "Chests never reroll")
		and not has(docs, "join at Act 2")
		and not has(docs, "retain exactly")
		and not has(docs, "one retained"))
	# Difficulty and prestige gates current.
	check("difficulty and prestige gates documented",
		has(docs, "four difficulty buttons")
		and has(docs, "Beating Act Four unlocks the next difficulty")
		and has(docs, "only the Nightmare Nemesis kill opens prestige")
		and not has(docs, "fat slider")
		and not has(docs, "Beat Act\nFour on Nightmare to open prestige"))
	# Endless current single-act ladder, not act loops.
	check("endless shape documented",
		has(docs, "Endless is one act")
		and has(docs, "day 6 turrets")
		and has(docs, "day 11 second brought meal")
		and has(docs, "day 16 fireworks")
		and has(docs, "day 26 cosmetics")
		and not has(docs, "Endless loops the acts"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
