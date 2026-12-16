extends RefCounted
## Pond context: where you stand decides what the button does.
## Micheal's ruling 2026-12-16: the bottom buttons are gone, so
## position is the interface. Standing in the water, Interact fills the watering can. Standing on the dock is the
## only way to fish. Shore and everywhere else do neither.
##
## Pure functions over farm_layout geometry. The farm passes the
## player position and its layout dictionary; this answers the
## context, the action, and the prompt text. No nodes, no meta.
## Pinned in tests/test_pond_context.gd.

const FarmLayout := preload("res://game/farm_layout.gd")

const DOCK_MARGIN := 0.6 ## forgiving edge so the dock feels wide
const WADE_DEPTH := 0.4 ## feet this far under waterline = in water

## "dock" | "water" | "shore" | "away" for a player position.
## Dock wins over water: the pier stands over the pond, and
## standing on it is fishing ground, never can-filling ground.
static func context_at(pos: Vector3, layout: Dictionary) -> String:
	var flat := Vector2(pos.x, pos.z)
	if _on_dock(flat, layout):
		return "dock"
	var water_r := float(layout.get("water_r", 0.0))
	var dist := flat.distance_to(FarmLayout.POND_AT)
	if dist < water_r and pos.y <= FarmLayout.WATER_Y + WADE_DEPTH:
		return "water"
	if dist < water_r + 2.0:
		return "shore"
	return "away"

static func _on_dock(flat: Vector2, layout: Dictionary) -> bool:
	var pier: Dictionary = layout.get("pier", {})
	if pier.is_empty():
		return false
	var landing: Vector2 = pier.get("landing", Vector2.ZERO)
	var dir: Vector2 = pier.get("dir", Vector2(-1, 0))
	var length := float(pier.get("length", 0.0))
	var width := float(pier.get("width", 0.0))
	var rel := flat - landing
	var along := rel.dot(dir)
	var across := absf(rel.dot(Vector2(-dir.y, dir.x)))
	return along >= -DOCK_MARGIN and along <= length + DOCK_MARGIN \
		and across <= width * 0.5 + DOCK_MARGIN

## What a button press means here. Single center Action does
## all use/interact (Micheal 2026-12-16); "Use" stays as a
## legacy alias so old callers/tests mean the same press.
## Mid-cast, Interact is the timing tap wherever drifted.
static func action_for(context: String, button: String,
		fishing_active: bool = false) -> Dictionary:
	if button in ["Use", "Action"]:
		button = "Interact"
	if fishing_active:
		if button == "Interact":
			return {"action": "fish_press", "context": context}
		return {"action": "none", "context": context}
	match context:
		"water":
			if button == "Interact":
				return {"action": "fill_can", "context": context}
		"dock":
			if button == "Interact":
				return {"action": "fish_press", "context": context}
		"shore":
			if button == "Interact":
				return {"action": "none", "context": context,
					"hint": "Wade in to fill the can, dock to fish"}
	return {"action": "none", "context": context}

## Prompt line for the HUD, empty when there is nothing to say.
static func prompt_for(context: String, can_full: bool = false,
		fishing_active: bool = false) -> String:
	if fishing_active:
		return ""
	match context:
		"water":
			return "Can full" if can_full else "Action: fill watering can"
		"dock":
			return "Action: fish"
		"shore":
			return "Wade in to fill the can, dock to fish"
	return ""
