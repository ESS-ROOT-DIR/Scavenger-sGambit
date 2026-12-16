extends RefCounted
## Pond HUD prompt state: the one line and button meanings the
## phone shows, composed from pond_context (where you stand),
## fishing_selection (rod/bait picked), and the pond adapter
## (cast state, bait stock). Pure data, no nodes, no meta.
##
## Position is the interface (Micheal 2026-12-16), so the prompt
## always names the one thing this spot does. Negative bait is
## structurally impossible in every row: the fill action never
## spends bait, bait display clamps at zero, and zero bait on the
## dock is a plain blocked prompt, never a cast.
## Pinned in tests/test_pond_hud.gd.

const PondContext := preload("res://game/pond_context.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")

## context: dock|water|shore|away. adapter_state: idle|sweeping|
## waiting|bite. Returns {prompt, gear_line, use_label,
## interact_label, use_action, interact_action, blocked,
## bait_display, can_display}.
static func hud_state(context: String, can_charges: int,
		can_capacity: int, bait_count: int, rod_id: String,
		bait_id: String, adapter_state: String = "idle") -> Dictionary:
	var bait := maxi(bait_count, 0)
	var can := clampi(can_charges, 0, maxi(can_capacity, 0))
	var fishing_active := adapter_state != "idle"
	var use := PondContext.action_for(context, "Use", fishing_active)
	var interact := PondContext.action_for(context, "Interact",
		fishing_active)
	var out := {"context": context, "prompt": "",
		"gear_line": _gear_line(rod_id, bait_id, bait),
		"use_label": "", "interact_label": "",
		"use_action": str(use.get("action", "none")),
		"interact_action": str(interact.get("action", "none")),
		"blocked": false, "bait_display": bait,
		"can_display": can, "can_capacity": maxi(can_capacity, 0)}

	if fishing_active:
		match adapter_state:
			"sweeping":
				out["prompt"] = "Tap Use at the centre"
				out["use_label"] = "Lock cast"
			"waiting":
				out["prompt"] = "Waiting for a bite..."
				out["use_label"] = "Wait"
			"bite":
				out["prompt"] = "Bite! Tap Use!"
				out["use_label"] = "Hook!"
			"reeling":
				out["prompt"] = "Fish on! Hold Use to reel"
				out["use_label"] = "Reel"
		out["interact_label"] = "Reel in"
		return out

	match context:
		"water":
			if can >= maxi(can_capacity, 0) and can_capacity > 0:
				out["prompt"] = "Watering can full (%d/%d)" \
					% [can, can_capacity]
				out["use_action"] = "none"
				out["interact_action"] = "none"
				out["blocked"] = true
			else:
				out["prompt"] = "Use: fill watering can (%d/%d)" \
					% [can, can_capacity]
				out["use_label"] = "Fill can"
				out["interact_label"] = "Fill can"
		"dock":
			if bait <= 0:
				out["prompt"] = "No %s. Harvest plots or buy bait" \
					% _bait_title(bait_id)
				out["use_action"] = "none"
				out["blocked"] = true
				out["use_label"] = "No bait"
			else:
				out["prompt"] = "Use: fish (%s x%d)" \
					% [_bait_title(bait_id), bait]
				out["use_label"] = "Cast"
		"shore":
			out["prompt"] = PondContext.prompt_for("shore")
		_:
			out["prompt"] = ""
	return out

static func _gear_line(rod_id: String, bait_id: String,
		bait: int) -> String:
	var rod := str(Gear.RODS[rod_id]["title"]) \
		if Gear.RODS.has(rod_id) else "Twig Rod"
	return "%s · %s x%d" % [rod, _bait_title(bait_id), bait]

static func _bait_title(bait_id: String) -> String:
	return str(Bait.BAITS[bait_id]["title"]) \
		if Bait.BAITS.has(bait_id) else "Worm"
