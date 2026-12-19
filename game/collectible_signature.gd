extends RefCounted
## Collectible vs scenery signature truth, single-sourced from
## live code (verified 2026-12-16):
## - main.gd shrine rune emission_energy 0.4 (line ~1004)
## - main.gd brazier flame emission_energy 2.2 (line ~1058)
## - farm_markers.gd ready state emission 2.0, bob 0.22,
##   wired live in farm.gd _refresh_markers (2026-12-18)
## Law (Micheal/assets front): bright and bobbing means
## collectible, flat and muted means scenery. Signature =
## emission >= EMISSION_FLOOR and bob amplitude > 0, or
## emission >= STRONG_EMISSION alone. Scenery must never
## carry it, in any biome: biome tint multiplies albedo,
## never emission, so signature is biome-invariant.

const EMISSION_FLOOR := 0.4 ## shrine rune, dimmest live glow
const STRONG_EMISSION := 1.5 ## reads at distance on its own
const BOB_MIN := 0.03 ## metres, visible at phone scale

const BIOMES := ["meadow", "forest", "desert", "snow",
	"ruin", "wastes", "sanctum"]

## Live collectible/interactive signatures.
const COLLECTIBLES := {
	"shrine_rune": {"emission": 0.4, "bob": 0.05},
	"brazier_flame": {"emission": 2.2, "bob": 0.0},
	"farm_marker": {"emission": 2.0, "bob": 0.22},
	"xp_orb": {"emission": 1.2, "bob": 0.10},
	"gem_drop": {"emission": 1.8, "bob": 0.06},
}
## Live scenery: flat, muted, no emission, no bob.
const SCENERY := {
	"structure": {"emission": 0.0, "bob": 0.0},
	"scatter": {"emission": 0.0, "bob": 0.0},
	"node_trunk": {"emission": 0.0, "bob": 0.0},
	"landmark": {"emission": 0.0, "bob": 0.0},
}

static func has_signature(row: Dictionary) -> bool:
	var emission := float(row.get("emission", 0.0))
	var bob := float(row.get("bob", 0.0))
	return emission >= STRONG_EMISSION \
		or (emission >= EMISSION_FLOOR and bob >= BOB_MIN)

## Audit rows {name: {emission, bob, collectible: bool}}.
## Returns violation names.
static func audit(rows: Dictionary) -> Array:
	var bad: Array = []
	for name in rows:
		var row: Dictionary = rows[name]
		var sig := has_signature(row)
		if bool(row.get("collectible", false)) and not sig:
			bad.append(name + " collectible without signature")
		if not bool(row.get("collectible", false)) and sig:
			bad.append(name + " scenery with collectible signature")
	return bad

static func live_rows() -> Dictionary:
	var rows := {}
	for name in COLLECTIBLES:
		var row: Dictionary = COLLECTIBLES[name].duplicate()
		row["collectible"] = true
		rows[name] = row
	for name in SCENERY:
		var row: Dictionary = SCENERY[name].duplicate()
		row["collectible"] = false
		rows[name] = row
	return rows
