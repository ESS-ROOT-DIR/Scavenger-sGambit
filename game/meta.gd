extends RefCounted
## Meta progression: Soul Shards persist between runs in
## user://meta.json. Horizontal unlocks only: starting supplies,
## a sturdier body, a faster dash. Skill and map knowledge decide
## runs; meta widens options, it does not buy wins.

const PATH := "user://meta.json"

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
var fish := 0
var meals := 0
var furnace := false
var loadout: Array = []
var farm_timestamp := 0
var meal_affix := ""

func load_meta() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		shards = int(parsed.get("shards", 0))
		runs = int(parsed.get("runs", 0))
		best_act = int(parsed.get("best_act", 0))
		var raw_unlocks: Variant = parsed.get("unlocks", [])
		unlocks = raw_unlocks if raw_unlocks is Array else []
		last_class = str(parsed.get("last_class", "shield"))
		difficulty = clampi(int(parsed.get("difficulty", 0)), 0, 3)
		farm_herbs = int(parsed.get("farm_herbs", 0))
		potions = int(parsed.get("potions", 0))
		fish = int(parsed.get("fish", 0))
		meals = int(parsed.get("meals", 0))
		furnace = bool(parsed.get("furnace", false))
		var raw_loadout: Variant = parsed.get("loadout", [])
		loadout = (raw_loadout if raw_loadout is Array else []).slice(0, 3)
		farm_timestamp = int(parsed.get("farm_timestamp", 0))
		meal_affix = str(parsed.get("meal_affix", ""))
		if last_class not in ["shield", "archer", "climber", "mage", "bomber", "monk"]:
			last_class = "shield"

func wipe() -> void:
	shards = 0
	runs = 0
	best_act = 0
	unlocks = []
	difficulty = 0
	farm_herbs = 0
	potions = 0
	fish = 0
	meals = 0
	furnace = false
	loadout = []
	meal_affix = ""
	save_meta()

func save_meta() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({
			"shards": shards, "runs": runs, "best_act": best_act,
			"unlocks": unlocks, "last_class": last_class, "difficulty": difficulty, "farm_herbs": farm_herbs, "potions": potions, "fish": fish, "meals": meals, "furnace": furnace, "loadout": loadout, "farm_timestamp": farm_timestamp, "meal_affix": meal_affix}))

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
