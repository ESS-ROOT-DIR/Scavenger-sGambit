extends RefCounted
## Biome sky/phase palettes as data + pure helpers, consistent
## with biome_identity.gd (fog_mult) and biome_surfaces.gd.
## Per-biome day/dusk/night/eclipse sky, fog, sun, ambient.
##
## Shipped truth today is biome-blind: main.gd PHASE_LIGHT +
## PHASE_FOG drive every act, sky_top = bg.darkened(0.25),
## sky_horizon = bg.lightened(0.2), fog colour = bg. Those values
## are copied exactly into BASE_PHASE and pinned in
## tests/test_biome_sky.gd. palette("meadow", phase) reproduces
## the shipped snapshot exactly. Other biomes apply BIOME_TINT
## shifts on top; those shifts are new design data, not shipped
## behaviour, until schema wires palette() into _phase_snapshot.
##
## KNOWN MISMATCHES flagged, not invented over:
## 1. Boot sky colours in main _ready (top 0.25,0.5,0.9 horizon
##    0.75,0.85,0.95) differ from day-phase derived sky
##    (bg 0.35,0.5,0.68 darkened/lightened). First _update_phase
##    overwrites them, so boot colours are dead after frame one.
## 2. Boot fog_density 0.005 differs from day PHASE_FOG 0.003;
##    same overwrite story.
## 3. background_color is set every phase but background_mode is
##    BG_SKY, so bg never shows directly; it only feeds fog
##    colour and sky derivation.

const BiomeIdentity := preload("res://game/biome_identity.gd")

const PHASES := ["day", "dusk", "night", "eclipse"]
## Exact copy of main.gd PHASE_LIGHT.
const BASE_PHASE := {
	"day": {"sun": 1.05, "sun_color": Color(1.0, 0.97, 0.9), "sun_rot": Vector3(-32, -30, 0),
		"bg": Color(0.35, 0.5, 0.68), "ambient": Color(0.45, 0.5, 0.6), "ambient_energy": 0.85},
	"dusk": {"sun": 0.55, "sun_color": Color(1.0, 0.62, 0.38), "sun_rot": Vector3(-22, -55, 0),
		"bg": Color(0.32, 0.2, 0.28), "ambient": Color(0.42, 0.32, 0.4), "ambient_energy": 0.7},
	"night": {"sun": 0.16, "sun_color": Color(0.55, 0.68, 1.0), "sun_rot": Vector3(-65, 40, 0),
		"bg": Color(0.03, 0.05, 0.12), "ambient": Color(0.22, 0.28, 0.45), "ambient_energy": 0.65},
	"eclipse": {"sun": 0.35, "sun_color": Color(0.85, 0.45, 0.55), "sun_rot": Vector3(-80, 0, 0),
		"bg": Color(0.10, 0.04, 0.10), "ambient": Color(0.35, 0.22, 0.32), "ambient_energy": 0.6},
}
## Exact copy of main.gd PHASE_FOG.
const PHASE_FOG := {"day": 0.003, "dusk": 0.006, "night": 0.009, "eclipse": 0.012}
## Boot values from main _ready, recorded for the mismatch pins.
const BOOT_SKY := {"sky_top": Color(0.25, 0.5, 0.9),
	"sky_horizon": Color(0.75, 0.85, 0.95),
	"ground_bottom": Color(0.2, 0.25, 0.2),
	"ground_horizon": Color(0.6, 0.7, 0.65), "fog": 0.005}
## Sky derivation constants from main _apply_phase_light.
const SKY_TOP_DARKEN := 0.25
const SKY_HORIZON_LIGHTEN := 0.2

## Per-biome palette shift. bg_tint/ambient_tint multiply the base
## colours, sun_mult scales sun energy, fog_mult comes from
## biome_identity CHARACTER (not restated here). Meadow is neutral
## so palette("meadow") equals shipped values exactly.
const BIOME_TINT := {
	"meadow": {"bg_tint": Color(1, 1, 1), "ambient_tint": Color(1, 1, 1), "sun_mult": 1.0},
	"forest": {"bg_tint": Color(0.82, 0.95, 0.85), "ambient_tint": Color(0.85, 1.0, 0.88), "sun_mult": 0.9},
	"desert": {"bg_tint": Color(1.12, 0.98, 0.8), "ambient_tint": Color(1.1, 0.95, 0.78), "sun_mult": 1.12},
	"snow": {"bg_tint": Color(0.92, 0.98, 1.12), "ambient_tint": Color(0.95, 1.0, 1.12), "sun_mult": 1.05},
	"ruin": {"bg_tint": Color(0.78, 0.88, 0.8), "ambient_tint": Color(0.8, 0.92, 0.84), "sun_mult": 0.82},
	"wastes": {"bg_tint": Color(1.05, 0.82, 0.72), "ambient_tint": Color(1.02, 0.8, 0.7), "sun_mult": 0.95},
	"sanctum": {"bg_tint": Color(0.88, 0.94, 1.15), "ambient_tint": Color(0.9, 0.96, 1.15), "sun_mult": 1.08},
}

static func _mul(c: Color, t: Color) -> Color:
	return Color(c.r * t.r, c.g * t.g, c.b * t.b, c.a)

## Full palette snapshot for biome + phase, same keys main.gd
## _phase_snapshot returns plus derived sky colours.
static func palette(biome: String, phase: String) -> Dictionary:
	var base: Dictionary = BASE_PHASE.get(phase, BASE_PHASE["day"])
	var tint: Dictionary = BIOME_TINT.get(biome, BIOME_TINT["meadow"])
	var bg := _mul(base["bg"], tint["bg_tint"])
	var fog_mult: float = BiomeIdentity.character(biome)["fog_mult"]
	return {"sun": base["sun"] * tint["sun_mult"],
		"sun_color": base["sun_color"], "sun_rot": base["sun_rot"],
		"bg": bg, "ambient": _mul(base["ambient"], tint["ambient_tint"]),
		"ambient_energy": base["ambient_energy"],
		"fog": PHASE_FOG.get(phase, 0.005) * fog_mult,
		"sky_top": bg.darkened(SKY_TOP_DARKEN),
		"sky_horizon": bg.lightened(SKY_HORIZON_LIGHTEN),
		"fog_color": bg}

## Smoothstep blend, pure math identical to main.gd _blend_phase
## (plus sky keys). t clamps 0..1; endpoints exact.
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var tc := clampf(t, 0.0, 1.0)
	var e := tc * tc * (3.0 - 2.0 * tc)
	var out := {"sun": lerpf(a["sun"], b["sun"], e),
		"sun_color": a["sun_color"].lerp(b["sun_color"], e),
		"sun_rot": a["sun_rot"].lerp(b["sun_rot"], e),
		"bg": a["bg"].lerp(b["bg"], e),
		"ambient": a["ambient"].lerp(b["ambient"], e),
		"ambient_energy": lerpf(a["ambient_energy"], b["ambient_energy"], e),
		"fog": lerpf(a["fog"], b["fog"], e)}
	if a.has("sky_top") and b.has("sky_top"):
		out["sky_top"] = a["sky_top"].lerp(b["sky_top"], e)
		out["sky_horizon"] = a["sky_horizon"].lerp(b["sky_horizon"], e)
		out["fog_color"] = a["fog_color"].lerp(b["fog_color"], e)
	return out

## Blend between two phases of one biome, the wiring-lane entry.
static func blend_phases(biome: String, from_phase: String,
		to_phase: String, t: float) -> Dictionary:
	return blend(palette(biome, from_phase), palette(biome, to_phase), t)

## Perceived luminance, for darkness ordering checks.
static func luminance(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
