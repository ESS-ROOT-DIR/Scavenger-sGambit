extends RefCounted
## Input adapter (round179 alignment): catalog
## input is vendored byte-identical in
## addons/input (bindings, bindings_ui,
## gamepad_layout, gamepad_bindings_ui,
## input_compliance); this named adapter outside
## the synced files holds shipped law the catalog
## cannot express. Catalog pad/compliance add
## hotbar_prev/hotbar_next (lb/rb) and a
## hotbar_cycle InputMap action on Q; shipped
## law is no weapon cycle, always-best, nine pad
## actions, thirteen schema actions. ESDF
## primary with WASD fallback, touch tab, and
## gamepad defaults stay exact through the
## game/ surfaces that delegate here.
##
## Catalog controls_panel is omitted: two tabs,
## no touch tab, no touch_cfg bind argument, no
## touch_ui()/touch_config(); game/controls_panel
## composes catalog keyboard/gamepad panels with
## shipped TouchBindingsUI instead. Catalog
## input_buffer is omitted: no shipped surface
## preloads it (match dash/jump buffering is
## main meta plus hero jump_logic), so vendoring
## it would be dead code.

const HOTBAR_ACTIONS := ["hotbar_cycle", "hotbar_prev",
	"hotbar_next"]
const PAD_ACTIONS := ["attack", "jump", "dash",
	"interact", "craft", "bag", "pause", "skills",
	"shards"]
const PAD_DEFAULT_BINDINGS := {
	"attack": "rt", "jump": "a", "dash": "b",
	"interact": "x", "craft": "y", "bag": "back",
	"pause": "start", "skills": "dpad_up",
	"shards": "dpad_down",
}

static func is_hotbar(action: String) -> bool:
	return action in HOTBAR_ACTIONS

## Shipped pad bindings only, in shipped order.
static func prune_pad_bindings(
		bindings: Dictionary) -> Dictionary:
	var out := {}
	for action in PAD_ACTIONS:
		if bindings.has(action):
			out[action] = bindings[action]
	return out

static func prune_pad_dict(data: Dictionary) -> Dictionary:
	var out := data.duplicate()
	var raw: Variant = out.get("bindings", {})
	out["bindings"] = prune_pad_bindings(raw) \
		if raw is Dictionary else {}
	return out

## Catalog apply_all registers hotbar_cycle and
## hotbar_prev; shipped InputMap has neither.
## Erase both actions and their summary rows so
## the applied surface is the shipped thirteen.
static func strip_hotbar(summary: Dictionary) -> Dictionary:
	for action in ["hotbar_cycle", "hotbar_prev"]:
		summary.erase(action)
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	return summary
