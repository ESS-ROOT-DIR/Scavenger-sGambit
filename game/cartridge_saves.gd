extends RefCounted
## Cartridge memory-card saves. Pure caller-applies module
## over arcade_catalog + cartridges: single-source ids, a
## save can only land on a known cartridge, unknown ids
## drop everywhere including clean() on a tampered card.
##
## Per cartridge: 3 slots. A slot is either EMPTY (no entry
## at all, reads empty, never zero-progress) or filled:
## {"label", "playtime", "progress", "updated_day",
## "data"} where data is the game's own plain save dict,
## carried opaque and size-capped. save/load/delete return
## outcomes; the caller applies them (DOS flash, scene
## swap, disk write via serialize()).

const Cartridges := preload("res://game/cartridges.gd")
const Catalog := preload("res://game/arcade_catalog.gd")

const SLOTS := 3
const LABEL_LEN := 16
const MAX_PLAYTIME := 3600000.0  # 1000 hours, tamper cap
const MAX_DATA_KEYS := 64
const MAX_DAY := 100000

static func known_ids() -> Array:
	var out: Array = []
	for id in Catalog.GAMES:
		out.append(id)
	for id in Cartridges.CATALOG:
		if id not in out:
			out.append(id)
	return out

static func is_known(id: String) -> bool:
	return id in Catalog.GAMES or id in Cartridges.CATALOG

static func title_of(id: String) -> String:
	if id in Catalog.GAMES:
		return str(Catalog.GAMES[id]["title"])
	if id in Cartridges.CATALOG:
		return str(Cartridges.CATALOG[id]["title"])
	return ""

static func new_state() -> Dictionary:
	return {"cards": {}}  # id -> {slot_index: slot dict}

static func clean_label(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 _-":
			out += ch
	return out.strip_edges().left(LABEL_LEN)

static func _slots(state: Dictionary, id: String) -> Dictionary:
	return state.get("cards", {}).get(id, {})

static func slot(state: Dictionary, id: String,
		index: int) -> Dictionary:
	if not is_known(id) or index < 0 or index >= SLOTS:
		return {}
	return _slots(state, id).get(str(index), {})

static func is_empty(state: Dictionary, id: String,
		index: int) -> bool:
	return slot(state, id, index).is_empty()

static func _clean_data(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var out := {}
	for key in raw:
		if out.size() >= MAX_DATA_KEYS:
			break
		var value: Variant = raw[key]
		# Plain JSON-shaped data only; anything else drops
		# so a save can never smuggle a live object.
		if value is bool or value is int or value is float \
				or value is String or value is Array \
				or value is Dictionary:
			out[str(key).left(32)] = value
	return out

## Save into a slot. Overwriting a filled slot actually
## replaces it; outcome names what was there before so the
## caller can confirm-then-apply or flash OVERWROTE.
## payload: {"label", "playtime", "progress" 0..100,
## "updated_day" int (season day), "data" Dictionary}.
static func save(state: Dictionary, id: String, index: int,
		payload: Dictionary) -> Dictionary:
	if not is_known(id):
		return {"applied": false, "reason": "unknown cartridge",
			"id": id}
	if index < 0 or index >= SLOTS:
		return {"applied": false, "reason": "no such slot",
			"id": id, "slot": index}
	if not (state.get("cards") is Dictionary):
		state["cards"] = {}
	if not (state["cards"].get(id) is Dictionary):
		state["cards"][id] = {}
	var before: Dictionary = _slots(state, id).get(
		str(index), {})
	var entry := {
		"label": clean_label(str(payload.get("label",
			title_of(id)))),
		"playtime": clampf(
			float(payload.get("playtime", 0.0)),
			0.0, MAX_PLAYTIME),
		"progress": clampi(
			int(payload.get("progress", 0)), 0, 100),
		"updated_day": clampi(
			int(payload.get("updated_day", 0)), 0, MAX_DAY),
		"data": _clean_data(payload.get("data", {})),
	}
	if entry["label"].is_empty():
		entry["label"] = clean_label(title_of(id))
	state["cards"][id][str(index)] = entry
	return {"applied": true, "id": id, "title": title_of(id),
		"slot": index, "overwrote": not before.is_empty(),
		"previous_label": str(before.get("label", "")),
		"label": entry["label"],
		"progress": entry["progress"],
		"updated_day": entry["updated_day"]}

## Load a slot. Empty reads empty: applied=false,
## empty=true, no fabricated zero-progress save.
static func load_slot(state: Dictionary, id: String,
		index: int) -> Dictionary:
	if not is_known(id):
		return {"applied": false, "reason": "unknown cartridge",
			"id": id, "empty": true}
	if index < 0 or index >= SLOTS:
		return {"applied": false, "reason": "no such slot",
			"id": id, "slot": index, "empty": true}
	var entry := slot(state, id, index)
	if entry.is_empty():
		return {"applied": false, "empty": true, "id": id,
			"title": title_of(id), "slot": index}
	return {"applied": true, "empty": false, "id": id,
		"title": title_of(id), "slot": index,
		"label": str(entry["label"]),
		"playtime": float(entry["playtime"]),
		"progress": int(entry["progress"]),
		"updated_day": int(entry["updated_day"]),
		"data": entry["data"].duplicate(true)}

## Delete a slot. Deleting actually empties it; deleting
## an empty slot reports empty and changes nothing.
static func delete_slot(state: Dictionary, id: String,
		index: int) -> Dictionary:
	if not is_known(id):
		return {"applied": false, "reason": "unknown cartridge",
			"id": id, "empty": true}
	if index < 0 or index >= SLOTS:
		return {"applied": false, "reason": "no such slot",
			"id": id, "slot": index, "empty": true}
	var entry := slot(state, id, index)
	if entry.is_empty():
		return {"applied": false, "empty": true, "id": id,
			"slot": index}
	state["cards"][id].erase(str(index))
	if state["cards"][id].is_empty():
		state["cards"].erase(id)
	return {"applied": true, "empty": true, "id": id,
		"title": title_of(id), "slot": index,
		"deleted_label": str(entry["label"])}

static func filled_count(state: Dictionary, id: String) -> int:
	return _slots(state, id).size()

static func _dos_name(title: String) -> String:
	var clean := ""
	for ch in title.to_upper():
		if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
			clean += ch
		elif ch == " " and not clean.ends_with("_"):
			clean += "_"
	return clean.left(12).rpad(12)

static func _clock(playtime: float) -> String:
	var total := int(playtime)
	return "%02d:%02d" % [total / 3600, (total % 3600) / 60]

## DOS-formatted slot rows as data for the terminal, one
## row per slot in order. Empty slots read EMPTY, never a
## fake 0% save.
static func slot_rows(state: Dictionary, id: String) -> Array:
	var out: Array = []
	if not is_known(id):
		return out
	for index in SLOTS:
		var entry := slot(state, id, index)
		if entry.is_empty():
			out.append({"id": id, "slot": index,
				"empty": true, "label": "", "progress": -1,
				"text": "SLOT %d  -------- EMPTY --------"
					% (index + 1)})
		else:
			out.append({"id": id, "slot": index,
				"empty": false,
				"label": str(entry["label"]),
				"progress": int(entry["progress"]),
				"playtime": float(entry["playtime"]),
				"updated_day": int(entry["updated_day"]),
				"text": "SLOT %d  %s  %3d%%  %s  DAY %d" % [
					index + 1,
					str(entry["label"]).rpad(LABEL_LEN),
					int(entry["progress"]),
					_clock(float(entry["playtime"])),
					int(entry["updated_day"])]})
	return out

## One DOS row per cartridge summarizing its card, for the
## terminal list: filled slots out of 3, best progress.
static func card_rows(state: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for raw_id in ids:
		var id := str(raw_id)
		if not is_known(id):
			continue
		var best := -1
		for index in SLOTS:
			var entry := slot(state, id, index)
			if not entry.is_empty():
				best = maxi(best, int(entry["progress"]))
		out.append({"id": id, "title": title_of(id),
			"filled": filled_count(state, id),
			"best_progress": best,
			"text": "%s .CRT  CARD %d/%d  %s" % [
				_dos_name(title_of(id)),
				filled_count(state, id), SLOTS,
				"%3d%%" % best if best >= 0 else "---"]})
	return out

static func serialize(state: Dictionary) -> Dictionary:
	return clean(state)

## Tamper clamping: unknown cart ids dropped, slot indices
## 0..2 only, label/playtime/progress/day clamped, data
## plain-shaped and key-capped. A slot that cleans to
## nothing recognizable still keeps its clamped fields;
## emptiness is absence, never a stored marker.
static func clean(raw: Variant) -> Dictionary:
	var out := new_state()
	if not (raw is Dictionary):
		return out
	if not (raw.get("cards") is Dictionary):
		return out
	for raw_id in raw["cards"]:
		var id := str(raw_id)
		var slots_in: Variant = raw["cards"][raw_id]
		if not is_known(id) or not (slots_in is Dictionary):
			continue
		for raw_index in slots_in:
			var index := int(raw_index)
			var entry_in: Variant = slots_in[raw_index]
			if index < 0 or index >= SLOTS \
					or not (entry_in is Dictionary):
				continue
			if not (out["cards"].get(id) is Dictionary):
				out["cards"][id] = {}
			out["cards"][id][str(index)] = {
				"label": clean_label(
					str(entry_in.get("label", ""))),
				"playtime": clampf(
					float(entry_in.get("playtime", 0.0)),
					0.0, MAX_PLAYTIME),
				"progress": clampi(
					int(entry_in.get("progress", 0)),
					0, 100),
				"updated_day": clampi(
					int(entry_in.get("updated_day", 0)),
					0, MAX_DAY),
				"data": _clean_data(entry_in.get("data", {})),
			}
	return out
