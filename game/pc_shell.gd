extends RefCounted
## The home PC: shell state machine for the cartridge shelf.
## Pure caller-applies module, ready to lift into the assets
## repo (addons/arcade/). The scene layer renders the desk,
## monitor, and shelf; this module owns what state the PC is
## in and which transitions are legal. Illegal transitions
## refuse without mutating state, so mashing buttons at the
## desk can never corrupt a session or a save.
##
## States: off -> boot -> shelf <-> attract
##         shelf -> playing <-> paused -> game_over -> shelf
##         shelf -> settings -> shelf
## A cartridge must be owned (collection layer decides) and
## inserted before it can launch. Ejecting mid-game files the
## credit first; the caller applies the returned outcome.

const STATES := ["off", "boot", "shelf", "attract", "playing",
	"paused", "game_over", "settings"]
const BOOT_SECONDS := 1.6
const ATTRACT_IDLE_SECONDS := 45.0
const PALETTES := ["phosphor", "amber", "paper", "midnight"]

static func new_state() -> Dictionary:
	return {"state": "off", "inserted": "", "cursor": 0,
		"idle": 0.0, "boot_left": 0.0,
		"settings": {"volume": 0.8, "crt": true,
			"scanlines": 0.35, "palette": "phosphor",
			"reduce_motion": false}}

static func _go(state: Dictionary, next: String) -> Dictionary:
	state["state"] = next
	state["idle"] = 0.0
	return {"applied": true, "state": next}

static func _refuse(reason: String) -> Dictionary:
	return {"applied": false, "reason": reason}

static func power_on(state: Dictionary) -> Dictionary:
	if state.get("state") != "off":
		return _refuse("already on")
	state["boot_left"] = BOOT_SECONDS
	return _go(state, "boot")

## Power off from anywhere. Mid-game power-off files the
## credit as abandoned; the caller passes the session summary
## so nothing is silently lost.
static func power_off(state: Dictionary,
		summary: Dictionary = {}) -> Dictionary:
	if state.get("state") == "off":
		return _refuse("already off")
	var filed := {}
	if state.get("state") in ["playing", "paused"] \
			and not summary.is_empty():
		filed = summary.duplicate()
		filed["outcome"] = "abandoned"
	state["inserted"] = ""
	var out := _go(state, "off")
	out["file_credit"] = filed
	return out

## Tick the shell clock: boot finishes into the shelf, an
## idle shelf falls into attract mode, any input wakes it.
## Returns an event Dictionary, {} when nothing changed.
static func tick(state: Dictionary, dt: float,
		any_input: bool) -> Dictionary:
	match str(state.get("state", "off")):
		"boot":
			state["boot_left"] = float(
				state.get("boot_left", 0.0)) - maxf(0.0, dt)
			if float(state["boot_left"]) <= 0.0:
				return _go(state, "shelf")
		"shelf":
			if any_input:
				state["idle"] = 0.0
			else:
				state["idle"] = float(state.get("idle", 0.0)) \
					+ maxf(0.0, dt)
				if float(state["idle"]) \
						>= ATTRACT_IDLE_SECONDS:
					return _go(state, "attract")
		"attract":
			if any_input:
				return _go(state, "shelf")
	return {}

## Insert a cartridge. owned_ids is the collection layer's
## word (cartridges.gd in this game); the shell never invents
## ownership. Inserting over an inserted cart swaps it.
static func insert(state: Dictionary, game_id: String,
		owned_ids: Array) -> Dictionary:
	if state.get("state") not in ["shelf", "attract"]:
		return _refuse("not at the shelf")
	if game_id not in owned_ids:
		return _refuse("cartridge not owned")
	var swapped := str(state.get("inserted", ""))
	state["inserted"] = game_id
	var out := _go(state, "shelf")
	out["inserted"] = game_id
	out["swapped_out"] = swapped
	return out

static func eject(state: Dictionary) -> Dictionary:
	if state.get("state") not in ["shelf", "attract",
			"game_over"]:
		return _refuse("finish or abandon the credit first")
	var was := str(state.get("inserted", ""))
	state["inserted"] = ""
	var out := _go(state, "shelf")
	out["ejected"] = was
	return out

static func launch(state: Dictionary) -> Dictionary:
	if state.get("state") != "shelf":
		return _refuse("not at the shelf")
	if str(state.get("inserted", "")).is_empty():
		return _refuse("no cartridge inserted")
	var out := _go(state, "playing")
	out["game_id"] = state["inserted"]
	return out

static func pause_toggle(state: Dictionary) -> Dictionary:
	match str(state.get("state", "")):
		"playing":
			return _go(state, "paused")
		"paused":
			return _go(state, "playing")
	return _refuse("nothing to pause")

## Session ended (arcade_session summary). The shell parks on
## game_over for initials entry, then back_to_shelf files it.
static func game_over(state: Dictionary,
		summary: Dictionary) -> Dictionary:
	if state.get("state") not in ["playing", "paused"]:
		return _refuse("no credit running")
	var out := _go(state, "game_over")
	out["summary"] = summary
	return out

static func back_to_shelf(state: Dictionary) -> Dictionary:
	if state.get("state") not in ["game_over", "settings",
			"attract"]:
		return _refuse("already there or mid-game")
	return _go(state, "shelf")

static func open_settings(state: Dictionary) -> Dictionary:
	if state.get("state") not in ["shelf", "paused"]:
		return _refuse("settings open from shelf or pause")
	var out := _go(state, "settings")
	out["return_to"] = "shelf"
	return out

## Shelf cursor over presentation rows, wrapping. Locked rows
## are selectable (to read the silhouette) but insert()
## refuses them; the cursor is navigation, not permission.
static func move_cursor(state: Dictionary, delta: int,
		row_count: int) -> int:
	if row_count <= 0:
		state["cursor"] = 0
		return 0
	state["cursor"] = posmod(
		int(state.get("cursor", 0)) + delta, row_count)
	state["idle"] = 0.0
	return int(state["cursor"])

## Settings with clamping; unknown keys refuse.
static func set_setting(state: Dictionary, key: String,
		value: Variant) -> Dictionary:
	var settings: Dictionary = state.get("settings", {})
	match key:
		"volume":
			settings[key] = clampf(float(value), 0.0, 1.0)
		"scanlines":
			settings[key] = clampf(float(value), 0.0, 1.0)
		"crt", "reduce_motion":
			settings[key] = bool(value)
		"palette":
			if str(value) not in PALETTES:
				return _refuse("unknown palette")
			settings[key] = str(value)
		_:
			return _refuse("unknown setting")
	state["settings"] = settings
	return {"applied": true, "key": key,
		"value": settings[key]}

static func serialize(state: Dictionary) -> Dictionary:
	return {"settings": clean(state)["settings"].duplicate()}

## Only settings persist. Power state, inserted cart, and
## cursor are session furniture; a loaded PC starts off.
static func clean(raw: Variant) -> Dictionary:
	var out := new_state()
	if not (raw is Dictionary):
		return out
	var incoming: Variant = raw.get("settings", {})
	if incoming is Dictionary:
		for key in incoming:
			set_setting(out, str(key), incoming[key])
	return out
