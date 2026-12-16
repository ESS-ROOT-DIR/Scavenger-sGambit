extends RefCounted
## Farm <-> match loops (Micheal 2026-12-16): last hit of a
## match node occasionally pays farm stock. Ore turns up a
## worm for the pond, trees a rare glow grub, rock mineral
## fertilizer for plots. Herb seeds live in act_seeds.gd.
## Pure roll table; main applies outcomes to meta.

## kind -> [chance, drop_id, label]. Drop ids are meta stock:
## bait_stock worm/glow_grub, fertilizer bags.
const LAST_HIT := {
	"iron": [0.05, "worm", "worm bait"],
	"gold": [0.05, "worm", "worm bait"],
	"tree": [0.01, "glow_grub", "glow grub bait"],
	"rock": [0.03, "fertilizer", "fertilizer bag"],
}

static func chance_for(kind: String) -> float:
	return float(LAST_HIT[kind][0]) if LAST_HIT.has(kind) else 0.0

## Roll in [0,1). Empty dict means no drop this node.
static func last_hit_drop(kind: String, roll: float) -> Dictionary:
	if not LAST_HIT.has(kind) or roll >= chance_for(kind):
		return {}
	var row: Array = LAST_HIT[kind]
	return {"id": str(row[1]), "label": str(row[2]),
		"chance": float(row[0])}

## Ironwood (tier-3 tree) share of tier rolls by act: IS
## Act1, very low, Micheal never sees it (2026-12-16
## correction). Scatter also guarantees at least one.
const IRONWOOD_SHARE := [0.25, 0.10, 0.08, 0.06]
static func ironwood_share(act: int) -> float:
	return IRONWOOD_SHARE[clampi(act, 0, 3)]
