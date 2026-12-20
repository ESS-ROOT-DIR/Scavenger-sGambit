extends RefCounted
## Armor progression toolkit, extracted from main
## 2026-12-19 (overnight round twelve). One owner for
## the armor line walk: which armor is next, what it
## costs, whether a bag affords it, crafting it out
## of a bag, the worn flat value, and the fresh-run
## reset state. Player auto-craft and rival armor
## crafting both walk through here, so parity is
## structural, not two copies drifting apart.
##
## Data lives in game/class_weapons.gd (lines, values,
## recipes, base armor); this toolkit is the walk.
## No autoload, no scene tree. Install: one preload.
## Bags are duck-typed: count(id) and remove(id, n).

const CW := preload("res://game/class_weapons.gd")

## Wukong is born in leather (Micheal 2026-12-18):
## inherent, no armor crafting, step past his line.
const BORN_CLASS := "monk"
const BORN_ARMOR := "leather_armor"

static func line_for(class_id: String) -> Array:
	return CW.ARMOR_LINES.get(class_id, [])

## Fresh-run armor state. Every run starts unworn
## except Wukong's born leather. Round twelve root:
## reset never cleared armor_id/armor_step, so last
## run's mithril walked into the next run free and
## the step sat maxed, blocking all armor crafting.
static func fresh_state(class_id: String) -> Dictionary:
	if class_id == BORN_CLASS:
		return {"armor_id": BORN_ARMOR,
			"armor_step": line_for(class_id).size()}
	return {"armor_id": "", "armor_step": 0}

## Next armor id on the class line at this step,
## "" when the line is finished (or born-complete).
static func next_armor(class_id: String, step: int) -> String:
	var line := line_for(class_id)
	if step < 0 or step >= line.size():
		return ""
	return str(line[step])

static func costs_for(armor_id: String) -> Dictionary:
	return CW.ARMOR_RECIPES.get(armor_id, {})

static func can_afford(bag: Variant, armor_id: String) -> bool:
	if bag == null or armor_id == "":
		return false
	for cid in costs_for(armor_id):
		if int(bag.count(cid)) < int(costs_for(armor_id)[cid]):
			return false
	return true

## Craft the next armor on the line out of the bag.
## Spends exactly the recipe, returns the new state.
## Refuses (spending nothing) when the line is done
## or the bag cannot afford it. Callers own gates
## (Armory for the player; rivals are not gated).
static func try_craft(bag: Variant, class_id: String,
		step: int) -> Dictionary:
	var armor_id := next_armor(class_id, step)
	if armor_id == "" or not can_afford(bag, armor_id):
		return {"crafted": false, "armor_id": "",
			"armor_step": step}
	for cid in costs_for(armor_id):
		bag.remove(cid, int(costs_for(armor_id)[cid]))
	return {"crafted": true, "armor_id": armor_id,
		"armor_step": step + 1}

## Worn flat value: cloth 2, leather 4, iron 6,
## mithril 8 (Micheal 2026-12-19). Unworn is 0.
static func worn_value(armor_id: String) -> float:
	if armor_id in CW.ARMOR:
		return float(CW.ARMOR_VALUES[CW.ARMOR.find(armor_id) + 1])
	return 0.0

## Effective flat armor, one formula player and rival:
## worn replaces base only when higher; passive armor
## (relic/auto totals) rides both sides so it is never
## swallowed by the replace. Iron Skin +2 is player
## meta and stacks after this, in main.
static func effective_armor(class_id: String,
		passive_armor: float, armor_id: String) -> float:
	var base := CW.base_armor(class_id) + passive_armor
	var worn := worn_value(armor_id)
	if worn > 0.0:
		worn += passive_armor
	return maxf(base, worn)

static func blast_frac(class_id: String,
		armor_id: String) -> float:
	return CW.blast_taken_frac(class_id, armor_id)
