extends RefCounted
## Healing slots truth: 3 consumable slots, 1s global cooldown
## sweep across all slots. Tap during GCD is refused and the
## slot is NOT consumed. Pure state, clock injected.
##
## Current main.gd _use_loadout (2333) removes the slot BEFORE
## the GCD check and meal bypasses GCD entirely: tap during
## cooldown eats the potion without healing. Schema packet:
## gate on HealSlots.try_use before remove_at, both kinds.

const HealRules := preload("res://game/heal_rules.gd")
const SLOT_COUNT := 3

var slots: Array = []  # kind strings, max SLOT_COUNT
var _ready_at_ms := 0

func load_slot(kind: String) -> bool:
	if slots.size() >= SLOT_COUNT:
		return false
	slots.append(kind)
	return true

func gcd_fraction(now_ms: int) -> float:
	var total := HealRules.GCD_SECONDS * 1000.0
	return clampf(1.0 - float(_ready_at_ms - now_ms) / total, 0.0, 1.0)

func ready(now_ms: int) -> bool:
	return now_ms >= _ready_at_ms

## Returns {ok, kind, reason}. Refusal never consumes.
func try_use(kind: String, now_ms: int) -> Dictionary:
	var at := slots.find(kind)
	if at < 0:
		return {"ok": false, "kind": kind, "reason": "not_loaded"}
	if not ready(now_ms):
		return {"ok": false, "kind": kind, "reason": "gcd"}
	slots.remove_at(at)
	_ready_at_ms = now_ms + int(HealRules.GCD_SECONDS * 1000.0)
	return {"ok": true, "kind": kind, "reason": ""}
