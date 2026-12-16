extends RefCounted
## DOS terminal model for the farm house PC. Pure text:
## boot lines, C:\> prompt, flashing block cursor, DIR-style
## cartridge list. The UI draws render() lines in green
## monochrome; this module owns what the lines say.
##
## Entries: {"id", "title", "owned": bool, "playable": bool,
## "detail": String}. Unowned cartridges list as ????????
## slots so the shelf shows what is still out there.
## Playable = a first-wave sim exists; owned but not yet
## playable reads INSERTED... NO PROGRAM, honest DOS.

const Catalog := preload("res://game/arcade_catalog.gd")
const Cartridges := preload("res://game/cartridges.gd")

const PLAYABLE := ["bubble_trappers", "serpent_trail",
	"brick_paddle", "paddle_duel", "river_crossing"]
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
		free_play := false) -> Array:
	var out: Array = []
	for id in PLAYABLE:
		var game: Dictionary = Catalog.GAMES[id]
		var owned: bool = id in owned_ids or free_play
		out.append({"id": id, "title": str(game["title"]),
			"owned": owned, "playable": owned,
			"detail": "%s  %s" % [str(game["input"]),
				"2P CO-OP" if id == "bubble_trappers"
					else "1P"]})
	for id in Cartridges.CATALOG:
		var owned: bool = id in owned_ids
		out.append({"id": id,
			"title": str(Cartridges.CATALOG[id]["title"]),
			"owned": owned, "playable": false,
			"detail": str(Cartridges.CATALOG[id]["rarity"])
				.to_upper()})
	return out

static func new_state(owned_ids: Array,
		free_play := false) -> Dictionary:
	return {"entries": entries(owned_ids, free_play),
		"cursor": 0, "boot": 0.0, "message": "",
		"free_play": free_play}

static func move(state: Dictionary, delta: int) -> void:
	var n: int = state["entries"].size()
	if n == 0:
		return
	state["cursor"] = wrapi(int(state["cursor"]) + delta,
		0, n)

static func selected(state: Dictionary) -> Dictionary:
	var list: Array = state["entries"]
	if list.is_empty():
		return {}
	return list[clampi(int(state["cursor"]), 0,
		list.size() - 1)]

## Enter on the cursor row. Returns {"action": "launch"|
## "message", ...}; the UI acts, the model stays pure.
static func activate(state: Dictionary) -> Dictionary:
	var entry := selected(state)
	if entry.is_empty():
		return {"action": "message", "message": "NO CARTRIDGES"}
	if not entry["owned"]:
		state["message"] = "CARTRIDGE NOT FOUND. " \
			+ "KEEP SCAVENGING."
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
	var list: Array = state["entries"]
	for i in list.size():
		var entry: Dictionary = list[i]
		var marker := ">" if i == int(state["cursor"]) else " "
		if entry["owned"]:
			lines.append("%s %s .CRT  %s" % [marker,
				_dos_name(str(entry["title"])),
				str(entry["detail"])])
		else:
			lines.append("%s ????????     .CRT  --" % marker)
	var owned_count := 0
	for entry in list:
		if entry["owned"]:
			owned_count += 1
	lines.append("")
	lines.append("     %d CARTRIDGE(S)  %d OWNED%s" % [
		list.size(), owned_count,
		"  [FREE PLAY SHELF]" if state["free_play"] else ""])
	if str(state["message"]) != "":
		lines.append("")
		lines.append(str(state["message"]))
	lines.append("")
	var entry := selected(state)
	var command := ""
	if not entry.is_empty() and entry["owned"]:
		command = "RUN " + _dos_name(
			str(entry["title"])).strip_edges()
	lines.append("C:\\>" + command
		+ ("█" if cursor_visible(time) else " "))
	lines.append("")
	lines.append("[E/D OR TAP] SELECT   [ENTER/RUN] PLAY" \
		+ "   [ESC/BACK] LEAVE PC")
	return lines
