extends SceneTree
## Cartridge saves pins: single-source ids, save actually
## fills, overwrite actually replaces, delete actually
## empties, empty reads empty not zero-progress, DOS rows,
## serialize/clean tamper clamping, unknown ids dropped.
## Run: godot --headless -s tests/test_cartridge_saves.gd

const Saves := preload("res://game/cartridge_saves.gd")
const Cartridges := preload("res://game/cartridges.gd")
const Catalog := preload("res://game/arcade_catalog.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_ids()
	_save_load_delete()
	_dos_rows()
	_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _ids() -> void:
	var known := Saves.known_ids()
	check("known ids cover both catalogs, no dupes",
		known.size() == Catalog.GAMES.size()
			+ Cartridges.CATALOG.size()
		and known.size() == known.duplicate().size(),
		known.size())
	var all_known := true
	for id in Catalog.GAMES:
		all_known = all_known and Saves.is_known(id) \
			and Saves.title_of(id) != ""
	for id in Cartridges.CATALOG:
		all_known = all_known and Saves.is_known(id) \
			and Saves.title_of(id) != ""
	check("every catalog id known with a title", all_known)
	check("invented id is not known",
		not Saves.is_known("bubble_trappers_2"))

func _save_load_delete() -> void:
	var state := Saves.new_state()
	# Empty reads empty, not zero-progress.
	var empty := Saves.load_slot(state, "bubble_trappers", 0)
	check("empty slot reads empty, no fake save",
		not empty["applied"] and empty["empty"]
		and not empty.has("progress")
		and Saves.is_empty(state, "bubble_trappers", 0))
	# Save actually fills.
	var saved := Saves.save(state, "bubble_trappers", 0,
		{"label": "level 3 run", "playtime": 3725.0,
			"progress": 42, "updated_day": 17,
			"data": {"level": 3, "score": 2500}})
	check("save actually fills the slot",
		saved["applied"] and not saved["overwrote"]
		and not Saves.is_empty(state, "bubble_trappers", 0)
		and Saves.filled_count(state, "bubble_trappers")
			== 1, saved)
	var loaded := Saves.load_slot(state, "bubble_trappers", 0)
	check("load returns what was saved",
		loaded["applied"] and not loaded["empty"]
		and loaded["label"] == "LEVEL 3 RUN"
		and loaded["progress"] == 42
		and loaded["updated_day"] == 17
		and int(loaded["data"]["level"]) == 3, loaded)
	# Overwrite actually replaces.
	var over := Saves.save(state, "bubble_trappers", 0,
		{"label": "boss door", "playtime": 5400.0,
			"progress": 87, "updated_day": 19,
			"data": {"level": 6}})
	var reloaded := Saves.load_slot(state,
		"bubble_trappers", 0)
	check("overwrite actually replaces slot contents",
		over["applied"] and over["overwrote"]
		and over["previous_label"] == "LEVEL 3 RUN"
		and reloaded["label"] == "BOSS DOOR"
		and reloaded["progress"] == 87
		and int(reloaded["data"]["level"]) == 6
		and Saves.filled_count(state, "bubble_trappers")
			== 1, over)
	# Other slots untouched; three slots independent.
	Saves.save(state, "bubble_trappers", 2,
		{"label": "coop", "progress": 10,
			"updated_day": 19, "data": {}})
	check("slots are independent",
		Saves.filled_count(state, "bubble_trappers") == 2
		and Saves.is_empty(state, "bubble_trappers", 1)
		and Saves.load_slot(state, "bubble_trappers", 2)
			["label"] == "COOP")
	# Delete actually empties.
	var deleted := Saves.delete_slot(state,
		"bubble_trappers", 0)
	check("delete actually empties the slot",
		deleted["applied"]
		and deleted["deleted_label"] == "BOSS DOOR"
		and Saves.is_empty(state, "bubble_trappers", 0)
		and Saves.filled_count(state, "bubble_trappers")
			== 1)
	var again := Saves.delete_slot(state,
		"bubble_trappers", 0)
	check("deleting empty reports empty, no crash",
		not again["applied"] and again["empty"])
	# Bad slot and unknown cart drop, mutate nothing.
	var before := JSON.stringify(Saves.serialize(state))
	check("bad slot index refused",
		not Saves.save(state, "bubble_trappers", 3,
			{"progress": 1})["applied"]
		and not Saves.save(state, "bubble_trappers", -1,
			{"progress": 1})["applied"]
		and not Saves.load_slot(state, "bubble_trappers",
			9)["applied"])
	check("unknown cart dropped, state untouched",
		not Saves.save(state, "hacked_cart", 0,
			{"progress": 100})["applied"]
		and JSON.stringify(Saves.serialize(state)) == before)
	# Clamping on save.
	var clamped := Saves.save(state, "serpent_trail", 1,
		{"label": "a very long label indeed!!",
			"playtime": -50.0, "progress": 250,
			"updated_day": -3, "data": {}})
	var clamped_slot := Saves.slot(state, "serpent_trail", 1)
	check("save clamps label, progress, time, day",
		clamped["applied"]
		and str(clamped_slot["label"]).length()
			<= Saves.LABEL_LEN
		and clamped_slot["progress"] == 100
		and clamped_slot["playtime"] == 0.0
		and clamped_slot["updated_day"] == 0,
		clamped_slot)

func _dos_rows() -> void:
	var state := Saves.new_state()
	Saves.save(state, "bubble_trappers", 0,
		{"label": "boss door", "playtime": 5400.0,
			"progress": 87, "updated_day": 19, "data": {}})
	var rows := Saves.slot_rows(state, "bubble_trappers")
	check("slot rows: one per slot, in order",
		rows.size() == Saves.SLOTS
		and rows[0]["slot"] == 0 and rows[2]["slot"] == 2)
	check("filled row is DOS-formatted data",
		not rows[0]["empty"] and rows[0]["progress"] == 87
		and "SLOT 1" in str(rows[0]["text"])
		and "BOSS DOOR" in str(rows[0]["text"])
		and "87%" in str(rows[0]["text"])
		and "01:30" in str(rows[0]["text"])
		and "DAY 19" in str(rows[0]["text"]),
		rows[0]["text"])
	check("empty row reads EMPTY, progress -1 not 0",
		rows[1]["empty"] and rows[1]["progress"] == -1
		and "EMPTY" in str(rows[1]["text"]),
		rows[1]["text"])
	check("unknown cart has no slot rows",
		Saves.slot_rows(state, "hacked_cart").is_empty())
	var cards := Saves.card_rows(state,
		["bubble_trappers", "serpent_trail", "hacked_cart"])
	check("card rows skip unknown, summarize card",
		cards.size() == 2
		and cards[0]["filled"] == 1
		and cards[0]["best_progress"] == 87
		and "CARD 1/3" in str(cards[0]["text"])
		and cards[1]["filled"] == 0
		and cards[1]["best_progress"] == -1
		and "---" in str(cards[1]["text"]),
		cards)

func _clean() -> void:
	var dirty := {"cards": {
		"bubble_trappers": {
			"0": {"label": "ok!! save", "playtime": -5.0,
				"progress": 999, "updated_day": -1,
				"data": {"level": 2}},
			"7": {"label": "bad slot", "progress": 50},
			"1": "junk"},
		"hacked_cart": {"0": {"label": "hax",
			"progress": 100}},
		"pond_hopper": "junk"}}
	var cleaned := Saves.clean(dirty)
	check("clean drops unknown carts and bad slots",
		"hacked_cart" not in cleaned["cards"]
		and "pond_hopper" not in cleaned["cards"]
		and Saves.filled_count(cleaned, "bubble_trappers")
			== 1)
	var entry := Saves.slot(cleaned, "bubble_trappers", 0)
	check("clean clamps slot fields",
		entry["label"] == "OK SAVE"
		and entry["progress"] == 100
		and entry["playtime"] == 0.0
		and entry["updated_day"] == 0
		and int(entry["data"]["level"]) == 2, entry)
	check("garbage clean reads empty card",
		Saves.clean("junk")["cards"].is_empty()
		and Saves.clean(null)["cards"].is_empty())
	var state := Saves.new_state()
	Saves.save(state, "river_crossing", 2,
		{"label": "bay 4", "playtime": 600.0,
			"progress": 55, "updated_day": 8,
			"data": {"homes": [1, 4, 7]}})
	var round_trip := Saves.clean(JSON.parse_string(
		JSON.stringify(Saves.serialize(state))))
	var loaded := Saves.load_slot(round_trip,
		"river_crossing", 2)
	check("serialize/clean JSON round trip keeps save",
		loaded["applied"] and loaded["progress"] == 55
		and loaded["data"]["homes"].size() == 3)
