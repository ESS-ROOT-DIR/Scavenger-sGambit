extends RefCounted
## Relic draft panels toolkit: modular chunk 4,
## caller-applies. Data rows in, render out, choices out
## as hook calls. This owns the end-of-act relic draft
## cards, the swap-at-five panel, the Act 4 retain panel,
## the weekly upgrade panel, and the owned-relic display
## lines/titles. The game owns drawing the options
## (seed, synergy policy), granting/swapping/removing
## relics, meta retain/upgrade writes, toasts, panel
## open/close state, and the reveal animation. Relic
## rows, the panel button factory, and choice actions
## arrive as arguments/hooks, so the addon never reaches
## into main or game data. No main-scene mass.
##
## A row is a plain Dictionary:
## {id, title, tag, description, level, aligned}.

## One relic row, the shape every panel below renders.
static func row(id: String, title: String, tag: String,
		description: String, level: int = 1,
		aligned: bool = false) -> Dictionary:
	return {"id": id, "title": title, "tag": tag,
		"description": description, "level": level,
		"aligned": aligned}

## Synergy alignment for a draft card: the relic's tag is
## the class tag, or a tag already owned this run.
static func is_aligned(tag: String, class_tag: String,
		owned_tag_counts: Dictionary) -> bool:
	return tag == class_tag \
		or int(owned_tag_counts.get(tag, 0)) >= 1

## Draft pool: catalog ids in catalog order, minus the
## relics already owned this run.
static func draft_pool(catalog_ids: Array,
		owned_ids: Array) -> Array:
	var pool: Array = []
	for id in catalog_ids:
		if id not in owned_ids:
			pool.append(id)
	return pool

## Owned titles in catalog order (rows are the catalog).
static func owned_titles(rows: Array,
		owned_ids: Array) -> Array:
	var out: Array = []
	for entry in rows:
		if str(entry.get("id", "")) in owned_ids:
			out.append(str(entry.get("title", "")))
	return out

## Owned display lines; rows arrive in owned order,
## empty rows (missing relics) never list.
static func owned_lines(rows: Array) -> Array:
	var out: Array = []
	for entry in rows:
		if not entry.is_empty():
			out.append(owned_line(entry))
	return out

static func owned_line(entry: Dictionary) -> String:
	return "%s Lv%d [%s]: %s" % [str(entry.get("title", "")),
		int(entry.get("level", 1)), str(entry.get("tag", "")),
		str(entry.get("description", ""))]

static func card_text(entry: Dictionary) -> String:
	return "%s [%s]%s\n%s" % [str(entry.get("title", "")),
		str(entry.get("tag", "")),
		" synergy" if bool(entry.get("aligned", false)) else "",
		str(entry.get("description", ""))]

static func swap_text(entry: Dictionary) -> String:
	return "Swap out %s Lv%d [%s]\n%s" % [
		str(entry.get("title", "")),
		int(entry.get("level", 1)), str(entry.get("tag", "")),
		str(entry.get("description", ""))]

static func retain_text(entry: Dictionary) -> String:
	return "Retain %s Lv%d [%s]\n%s" % [
		str(entry.get("title", "")),
		int(entry.get("level", 1)), str(entry.get("tag", "")),
		str(entry.get("description", ""))]

static func draft_title(owned_count: int, cap: int) -> String:
	return "Relic %d/%d - choose one" % [owned_count, cap]

static func swap_title(title: String,
		description: String) -> String:
	return "Five relics - swap one for %s\n%s" \
		% [title, description]

static func retain_title(class_title: String) -> String:
	return "Victory - retain ONE relic for %s" % class_title

static func upgrade_title(title: String, level: int) -> String:
	return "Weekly upgrade: one relic, one class, once a week.\n%s Lv%d -> Lv%d: stats +25%%, behavior grows at Lv3 and Lv5." \
		% [title, level, level + 1]

## End-of-act draft panel body: one animated card button
## per option (returned so the caller can drive the
## reveal), then Delete both / Continue. panel_button
## (text, enabled, action) is the caller's button
## factory; on_choose(index) and on_finish() apply the
## choice in the game. Missing hooks render inert rows.
static func build_draft_panel(rows: Array,
		panel_button: Callable, on_choose: Callable,
		on_finish: Callable) -> Array:
	var cards: Array = []
	if not panel_button.is_valid():
		return cards
	var inert := func() -> void: pass
	var inert_index := func(_index: int) -> void: pass
	var choose := on_choose if on_choose.is_valid() \
		else inert_index
	var finish := on_finish if on_finish.is_valid() else inert
	for i in rows.size():
		var card: Variant = panel_button.call(
			card_text(rows[i]), true, choose.bind(i))
		if card is Button:
			card.custom_minimum_size.y = 84
		cards.append(card)
	panel_button.call("Delete both", true, finish)
	panel_button.call("Continue", true, finish)
	return cards

## Swap-at-five panel body: one Swap out row per owned
## relic, then Delete the new relic / Continue.
## on_swap(old_id) and on_finish() apply in the game.
static func build_swap_panel(rows: Array, new_title: String,
		panel_button: Callable, on_swap: Callable,
		on_finish: Callable) -> void:
	if not panel_button.is_valid():
		return
	var inert := func() -> void: pass
	var inert_id := func(_id: String) -> void: pass
	var swap := on_swap if on_swap.is_valid() else inert_id
	var finish := on_finish if on_finish.is_valid() else inert
	for entry in rows:
		panel_button.call(swap_text(entry), true,
			swap.bind(str(entry.get("id", ""))))
	panel_button.call("Delete %s" % new_title, true, finish)
	panel_button.call("Continue", true, finish)

## Act 4 retain panel body: one Retain row per run
## relic, or a lone Continue when the run holds none.
## on_retain(id) and on_continue() apply in the game.
static func build_retain_panel(rows: Array,
		panel_button: Callable, on_retain: Callable,
		on_continue: Callable) -> void:
	if not panel_button.is_valid():
		return
	var inert := func() -> void: pass
	var inert_id := func(_id: String) -> void: pass
	var retain := on_retain if on_retain.is_valid() else inert_id
	for entry in rows:
		panel_button.call(retain_text(entry), true,
			retain.bind(str(entry.get("id", ""))))
	if rows.is_empty():
		panel_button.call("Continue", true,
			on_continue if on_continue.is_valid() else inert)

## Weekly upgrade panel body: OK upgrade, Delete (save
## the upgrade for another class), Continue. Both
## non-upgrade rows run on_skip in the game.
static func build_upgrade_panel(title: String,
		panel_button: Callable, on_upgrade: Callable,
		on_skip: Callable) -> void:
	if not panel_button.is_valid():
		return
	var inert := func() -> void: pass
	panel_button.call("OK - upgrade %s" % title, true,
		on_upgrade if on_upgrade.is_valid() else inert)
	var skip := on_skip if on_skip.is_valid() else inert
	panel_button.call("Delete - save upgrade for another class",
		true, skip)
	panel_button.call("Continue", true, skip)
