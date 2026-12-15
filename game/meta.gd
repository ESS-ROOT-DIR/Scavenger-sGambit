extends RefCounted
## Meta progression: Soul Shards persist between runs in
## user://meta.json. Horizontal unlocks only: starting supplies,
## a sturdier body, a faster dash. Skill and map knowledge decide
## runs; meta widens options, it does not buy wins.

const PATH := "user://meta.json"
const SAVE_VERSION := 3
const RivalState := preload("res://game/rival_state.gd")
const Fishing := preload("res://game/fishing.gd")

const UNLOCKS := {
	"supply_cache": {"title": "Supply Cache", "cost": 180,
		"desc": "Start each run with 3 wood and 2 stone."},
	"iron_skin": {"title": "Iron Skin", "cost": 300,
		"desc": "+15 max health every run."},
	"swift_boots": {"title": "Swift Boots", "cost": 300,
		"desc": "Dash cooldown 30% shorter."},
	"herbalist": {"title": "Herbalist", "cost": 75,
		"desc": "Start each run with 2 herbs and a bandage."},
	"armory": {"title": "The Armory", "cost": 180,
		"desc": "Unlock epic blueprints: Arc Staff, Greatsword, Chakram, Repeater."},
	"companion": {"title": "Companion Forge", "cost": 240,
		"desc": "An orbiting familiar auto-fires at nearby foes."},
	"class_climber": {"title": "Unlock Climber", "cost": 120, "desc": "Playable Climber Stalker class."},
	"class_mage": {"title": "Unlock Mage", "cost": 180, "desc": "Playable Mage Arcanist class."},
	"class_bomber": {"title": "Unlock Bomber", "cost": 150, "desc": "Playable Bomber Sapper class."},
	"class_monk": {"title": "Unlock Monk", "cost": 300, "desc": "Playable Monk class. Fists only, mob farmer."},
	"shrine_mastery": {"title": "Shrine Mastery", "cost": 150,
		"desc": "Reroll a relic draft once per act."},
}

var shards := 0
var runs := 0
var best_act := 0
var unlocks: Array = []
var last_class := "shield"
var difficulty := 0
var farm_herbs := 0
var potions := 0
var fish_stock: Dictionary = {}
var fish_casts := 0
var meals := 0
var furnace := false
var loadout: Array = []
var farm_timestamp := 0
var meal_affix := ""
var world_seed := 0
var rival_state: Dictionary = {}

func load_meta() -> void:
	if not FileAccess.file_exists(PATH):
		ensure_rivals()
		save_meta()
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		apply_parsed(parsed)
		if int(parsed.get("version", 0)) < SAVE_VERSION:
			save_meta()
	else:
		ensure_rivals()
func ensure_rivals(roll: int = 0) -> void:
	if world_seed == 0:
		world_seed = roll if roll != 0 else maxi(1, randi())
	rival_state = RivalState.build(world_seed, rival_state)
func rival(name: String) -> Dictionary:
	if rival_state.is_empty():
		ensure_rivals()
	return rival_state.get(name, {})

## Restores every field from a parsed save. Split out of load_meta so the
## migration can be tested without touching disk.
func apply_parsed(parsed: Dictionary, roll: int = 0) -> void:
	shards = int(parsed.get("shards", 0))
	runs = int(parsed.get("runs", 0))
	best_act = int(parsed.get("best_act", 0))
	var raw_unlocks: Variant = parsed.get("unlocks", [])
	unlocks = raw_unlocks if raw_unlocks is Array else []
	last_class = str(parsed.get("last_class", "shield"))
	difficulty = clampi(int(parsed.get("difficulty", 0)), 0, 3)
	farm_herbs = int(parsed.get("farm_herbs", 0))
	potions = int(parsed.get("potions", 0))
	fish_stock = _clean_stock(parsed.get("fish_stock", null), int(parsed.get("fish", 0)))
	fish_casts = int(parsed.get("fish_casts", 0))
	meals = int(parsed.get("meals", 0))
	furnace = bool(parsed.get("furnace", false))
	var raw_loadout: Variant = parsed.get("loadout", [])
	loadout = (raw_loadout if raw_loadout is Array else []).slice(0, 3)
	farm_timestamp = int(parsed.get("farm_timestamp", 0))
	meal_affix = str(parsed.get("meal_affix", ""))
	if last_class not in ["shield", "archer", "climber", "mage", "bomber", "monk"]:
		last_class = "shield"
	world_seed = int(parsed.get("world_seed", 0))
	var raw_state: Variant = parsed.get("rival_state", null)
	rival_state = raw_state if raw_state is Dictionary else {}
	ensure_rivals(roll)

## Keeps only known species with a positive count. A save from before the
## fishing pass has an untyped "fish" count; those catches become minnows.
func _clean_stock(raw: Variant, legacy_count: int) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in raw:
			if str(id) in Fishing.ORDER and int(raw[id]) > 0:
				out[str(id)] = int(raw[id])
		return out
	if legacy_count > 0:
		out["minnow"] = legacy_count
	return out

func wipe(roll: int = 0, persist: bool = true) -> void:
	shards = 0
	runs = 0
	best_act = 0
	unlocks = []
	difficulty = 0
	farm_herbs = 0
	potions = 0
	fish_stock = {}
	meals = 0
	furnace = false
	loadout = []
	meal_affix = ""
	world_seed = 0
	rival_state = {}
	ensure_rivals(roll)
	if persist:
		save_meta()

func to_dict() -> Dictionary:
	return {"shards": shards, "runs": runs, "best_act": best_act, "unlocks": unlocks, "last_class": last_class, "difficulty": difficulty, "farm_herbs": farm_herbs, "potions": potions, "fish": fish_total(), "fish_stock": fish_stock, "fish_casts": fish_casts, "version": SAVE_VERSION, "meals": meals, "furnace": furnace, "loadout": loadout, "farm_timestamp": farm_timestamp, "meal_affix": meal_affix, "world_seed": world_seed, "rival_state": rival_state}
func save_meta() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_dict()))

func earn(amount: int) -> void:
	shards += amount
	save_meta()

func has_unlock(id: String) -> bool:
	return id in unlocks

func buy_unlock(id: String) -> bool:
	if has_unlock(id) or not UNLOCKS.has(id):
		return false
	var cost := int(UNLOCKS[id]["cost"])
	if shards < cost:
		return false
	shards -= cost
	unlocks.append(id)
	save_meta()
	return true

func fish_total() -> int:
	var n := 0
	for id in fish_stock:
		n += int(fish_stock[id])
	return n

func add_fish(id: String) -> void:
	if id in Fishing.ORDER:
		fish_stock[id] = int(fish_stock.get(id, 0)) + 1

## Takes one fish in pond order. Choosing a species is a later pass.
func take_fish() -> String:
	for id in Fishing.ORDER:
		if int(fish_stock.get(id, 0)) > 0:
			fish_stock[id] = int(fish_stock[id]) - 1
			if int(fish_stock[id]) == 0:
				fish_stock.erase(id)
			return id
	return ""

## Each cast draws from a seed derived from save state, so the same save
## and the same cast count always reproduce the same catch.
func next_cast_rng() -> RandomNumberGenerator:
	fish_casts += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = runs * 7919 + fish_casts * 104729
	return rng
