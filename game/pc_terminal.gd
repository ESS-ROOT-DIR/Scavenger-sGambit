extends RefCounted
## DOS terminal model for the farm house PC. Pure text:
## boot lines, C:\> prompt, flashing block cursor, DIR-style
## cartridge list. The UI draws render() lines in green
## monochrome; this module owns what the lines say.
##
## Entries: {"id", "title", "owned": bool, "playable": bool,
## "detail": String}. The DOS list populates from owned
## cartridges only: a cartridge appears when it is acquired,
## never before. Playable = a first-wave sim exists; owned
## but not yet playable reads INSERTED... NO PROGRAM.
## Typing (physical or mock on-screen keyboard) filters the
## list by title; the typed text rides after C:\>.

const Catalog := preload("res://game/arcade_catalog.gd")
const Cartridges := preload("res://game/cartridges.gd")

const PLAYABLE := ["bubble_trappers", "formation_strike",
	"rockfall_blaster", "stack_chef", "serpent_trail",
	"brick_paddle", "paddle_duel", "river_crossing",
	"pellet_maze"]
const BOOT_LINES := [
	"SCAVENGER BIOS v2.11  MEMORY TEST .... 640K OK",
	"CARTRIDGE DRIVE C: .... READY",
	"",
	"C:\\>DIR /CARTS",
	"",
]
const CURSOR_PERIOD := 1.06  # classic DOS blink, seconds

## Build the entry list: playable catalog games first (the
## ones that run today), then collectible cartridges.
## owned_ids marks what the player actually has; playable
## games are always runnable once owned OR when free_play
## (the demo / first-wave shelf). Keep honest: free_play is
## a caller decision, named in the listing footer.
static func entries(owned_ids: Array,
		free_play := false,
		scores: Dictionary = {}) -> Array:
	var out: Array = []
	for id in PLAYABLE:
		var game: Dictionary = Catalog.GAMES[id]
		var owned: bool = id in owned_ids or free_play
		if not owned:
			continue
		out.append({"id": id, "title": str(game["title"]),
			"owned": true, "playable": true,
			"detail": "%s  %s  BEST %d" % [
				str(game["input"]),
				"2P CO-OP" if id == "bubble_trappers"
					else "1P",
				int(scores.get("carts", {}).get(
					id, {}).get("best", 0))]})
	for id in Cartridges.CATALOG:
		if id not in owned_ids:
			continue
		out.append({"id": id,
			"title": str(Cartridges.CATALOG[id]["title"]),
			"owned": true, "playable": false,
			"detail": str(Cartridges.CATALOG[id]["rarity"])
				.to_upper()})
	return out

static func new_state(owned_ids: Array,
		free_play := false,
		scores: Dictionary = {}) -> Dictionary:
	return {"entries": entries(owned_ids, free_play, scores),
		"cursor": 0, "boot": 0.0, "message": "",
		"free_play": free_play, "typed": "",
		"total": PLAYABLE.size() + Cartridges.CATALOG.size()}

## Entries matching the typed filter, in list order.
static func visible_entries(state: Dictionary) -> Array:
	var typed := str(state.get("typed", "")).to_upper() \
		.replace(" ", "_")
	if typed.is_empty():
		return state["entries"]
	var out: Array = []
	for entry in state["entries"]:
		if typed in _dos_name(str(entry["title"])):
			out.append(entry)
	return out

static func type_char(state: Dictionary, ch: String) -> void:
	if ch.length() != 1:
		return
	var up := ch.to_upper()
	if up not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_ ":
		return
	state["typed"] = (str(state["typed"]) + up).left(16)
	state["cursor"] = 0
	state["message"] = ""

static func backspace(state: Dictionary) -> void:
	var typed := str(state["typed"])
	if not typed.is_empty():
		state["typed"] = typed.left(typed.length() - 1)
		state["cursor"] = 0

static func move(state: Dictionary, delta: int) -> void:
	var n: int = visible_entries(state).size()
	if n == 0:
		return
	state["cursor"] = wrapi(int(state["cursor"]) + delta,
		0, n)

static func selected(state: Dictionary) -> Dictionary:
	var list: Array = visible_entries(state)
	if list.is_empty():
		return {}
	return list[clampi(int(state["cursor"]), 0,
		list.size() - 1)]

## Enter on the cursor row. Returns {"action": "launch"|
## "message", ...}; the UI acts, the model stays pure.
static func activate(state: Dictionary) -> Dictionary:
	var entry := selected(state)
	if entry.is_empty():
		state["message"] = "NO CARTRIDGES FOUND. " \
			+ "INSERT CARTRIDGE."
		return {"action": "message",
			"message": state["message"]}
	if not entry["playable"]:
		state["message"] = "INSERTED... NO PROGRAM. " \
			+ "THIS ONE IS FOR THE SHELF."
		return {"action": "message",
			"message": state["message"]}
	state["message"] = ""
	return {"action": "launch", "game_id": entry["id"],
		"title": entry["title"]}

static func cursor_visible(time: float) -> bool:
	return fmod(time, CURSOR_PERIOD) < CURSOR_PERIOD * 0.5

static func _dos_name(title: String) -> String:
	var clean := ""
	for ch in title.to_upper():
		if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
			clean += ch
		elif ch == " " and not clean.ends_with("_"):
			clean += "_"
	return clean.left(12).rpad(12)

## The whole screen as text lines. time drives boot reveal
## and the flashing cursor after C:\>.
static func render(state: Dictionary, time: float) -> Array:
	var lines: Array = []
	var boot_shown := clampi(int(time / 0.35) + 1, 0,
		BOOT_LINES.size())
	for i in boot_shown:
		lines.append(BOOT_LINES[i])
	if boot_shown < BOOT_LINES.size():
		lines.append("C:\\>" + ("█" if cursor_visible(time)
			else " "))
		return lines
	var list: Array = visible_entries(state)
	if list.is_empty():
		lines.append("  NO CARTRIDGES FOUND.")
		lines.append("  INSERT CARTRIDGE.")
	for i in list.size():
		var entry: Dictionary = list[i]
		var marker := ">" if i == int(state["cursor"]) else " "
		lines.append("%s %s .CRT  %s" % [marker,
			_dos_name(str(entry["title"])),
			str(entry["detail"])])
	lines.append("")
	lines.append("     %d OF %d CARTRIDGE(S)%s" % [
		state["entries"].size(), int(state["total"]),
		"  [FREE PLAY SHELF]" if state["free_play"] else ""])
	if str(state["message"]) != "":
		lines.append("")
		lines.append(str(state["message"]))
	lines.append("")
	var entry := selected(state)
	var command := str(state.get("typed", ""))
	if command.is_empty() and not entry.is_empty():
		command = "RUN " + _dos_name(
			str(entry["title"])).strip_edges()
	lines.append("C:\\>" + command
		+ ("█" if cursor_visible(time) else " "))
	lines.append("")
	lines.append("[ARROWS/TAP] SELECT  [TYPE] FILTER" \
		+ "  [ENTER/RUN] PLAY  [ESC/BACK] LEAVE")
	return lines
