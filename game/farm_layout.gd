extends RefCounted
## Farm layout: the homestead ground, built on the shared Heightmap.
## Pure, no scene: farm.gd asks for a layout and dresses it, the suite
## pins it without instancing a Node. Every built thing sits on a
## flattened pad at DATUM (world y 0), the same trick Platform.terrain_for
## uses, so structure y offsets are zero and nothing floats. The pond is
## a pad too, just a negative one: the heightmap carves the basin, water
## is a disc at WATER_Y, and the pier landing is a small dry pad above it.

const Heightmap := preload("res://addons/heightmap/heightmap.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

const SIZE := 80.0
const DATUM := 0.0
const SPAWN_AT := Vector2(0, 8)
# Mailbox at the edge of driveway/road (Micheal
# round 131): beside the dirt driveway (half width
# 1.5), just south of the paved road edge (z 21.9).
const MAILBOX_AT := Vector2(2.3, 20.7)
const FIELD_AT := Vector2(12, -8)
const PLOT_SPACING := 2.0
const PLOT_SIZE := 1.4
const STRUCT_PAD_R := 14.0  ## covers the 12.7m/13.1m ramp tips behind each anchor
const STRUCT_PAD_FEATHER := 6.0
const POND_AT := Vector2(-18, -14)
const POND_PAD_R := 4.5
const POND_FEATHER := 5.0
const POND_FLOOR := -1.3
const WATER_Y := -0.35
const PIER_TOP := -0.25
const PIER_LENGTH := 5.5
const PIER_WIDTH := 1.8

# --- plot grid -----------------------------------------------------

const FIELD2_AT := Vector2(21, -8) ## second fenced area, gift expansion
const RING := [Vector2(-1,-1), Vector2(0,-1), Vector2(1,-1),
	Vector2(-1,0), Vector2(1,0),
	Vector2(-1,1), Vector2(0,1), Vector2(1,1)] ## 3x3 minus center

static func field_centers() -> Array:
	return [FIELD2_AT, FIELD_AT]

## New game: only right fenced area from spawn exists. Left area is
## gifted later as centerpiece, hidden until gift unlock.
## Even existing saves: left hidden until gifted, no exception.
static func visible_field_centers(gift_unlocked: bool,
		plot_count: int) -> Array:
	if gift_unlocked:
		return [FIELD2_AT, FIELD_AT]
	return [FIELD2_AT]

## Plot centers: new area ring first eight; grandfathered next.
## Center of each eight is decoration/gadget, never a plot.
static func plot_positions(plot_count: int,
		gift_unlocked: bool = false) -> Array:
	var out: Array = []
	var n := clampi(plot_count, 0,
		15 if gift_unlocked else 8)
	for i in n:
		var center: Vector2 = FIELD2_AT if i < 8 else FIELD_AT
		out.append(center + RING[i % 8] * PLOT_SPACING)
	return out

static func field_half(_plot_count: int) -> float:
	return PLOT_SPACING + PLOT_SIZE * 0.5 + 0.1

# --- terrain -------------------------------------------------------

static func hut_at() -> Vector2:
	return FarmVisuals.HUT_AT

static func forge_at() -> Vector2:
	return FarmVisuals.FORGE_AT

static func tiki_at() -> Vector2:
	return FarmVisuals.TIKI_AT

## Terrain plus everything that must be true of it. Returns
## {terrain, plots, field_half, water_r, pier, pads, keepouts}.
static func build(seed_value: int, plot_count: int,
		gift_unlocked: bool = false) -> Dictionary:
	var t := Heightmap.new(seed_value, SIZE, "meadow")
	# Gentle country: the farm is a place to walk around, not climb.
	t.set_shaping(1.3, 30.0, 4)
	t.set_features(0.1, 0.1, 3.0, 1.0)
	var pads: Array = []
	var half := field_half(plot_count)
	var field_r := half * 1.42 + 1.5
	_pad(t, pads, FIELD_AT, field_r, 6.0, DATUM)
	_pad(t, pads, FIELD2_AT, field_r, 6.0, DATUM)
	_pad(t, pads, hut_at(), STRUCT_PAD_R, STRUCT_PAD_FEATHER, DATUM)
	_pad(t, pads, forge_at(), STRUCT_PAD_R, STRUCT_PAD_FEATHER, DATUM)
	# Tiki cooking yard way back center: its own flat pad,
	# separate from the house (Micheal 2026-12-19).
	_pad(t, pads, tiki_at(), 7.0, 5.0, DATUM)
	_pad(t, pads, SPAWN_AT + Vector2(0, 2.0), 6.0, 6.0, DATUM)
	_pad(t, pads, MAILBOX_AT, 2.5, 3.0, DATUM)
	# Wide level apron first so the basin always sits in flat country
	# and the waterline stays a bounded, measurable ring.
	_pad(t, pads, POND_AT, 9.0, 6.0, DATUM)
	_pad(t, pads, POND_AT, POND_PAD_R, POND_FEATHER, POND_FLOOR)
	# Pier landing sits just inside the first measured shoreline.
	var shore := _water_radius(t)
	var landing := POND_AT + Vector2(shore + 0.4, 0.0)
	_pad(t, pads, landing, 1.5, 2.5, PIER_TOP)
	var water_r := _water_radius(t)
	var keepouts: Array = []
	for p in pads:
		keepouts.append([p["center"], float(p["radius"]) + float(p["feather"]) * 0.5])
	return {"terrain": t, "plots": plot_positions(plot_count, gift_unlocked), "field_half": half,
		"water_r": water_r, "pads": pads, "keepouts": keepouts,
		"pier": {"landing": landing, "dir": Vector2(-1, 0),
			"length": PIER_LENGTH, "width": PIER_WIDTH}}

static func _pad(t: RefCounted, pads: Array, center: Vector2, radius: float,
		feather: float, height: float) -> void:
	t.add_pad(center, radius, feather, height)
	pads.append({"center": center, "radius": radius, "feather": feather, "height": height})

## Radius where the basin climbs back above the waterline, worst
## case over eight bearings, so the water disc never leaves a dry
## hole inside it and never floods far past the shore.
static func _water_radius(t: RefCounted) -> float:
	var worst := 0.0
	for k in 8:
		var a := TAU * float(k) / 8.0
		var dir := Vector2(cos(a), sin(a))
		var r := 0.0
		while r < 20.0:
			var p := POND_AT + dir * r
			if t.height_at(p.x, p.y) >= WATER_Y:
				break
			r += 0.25
		worst = maxf(worst, r)
	return worst

# --- scatter -------------------------------------------------------

static func _keepout(keepouts: Array, p: Vector2) -> bool:
	for k in keepouts:
		if p.distance_to(k[0]) < float(k[1]):
			return true
	return false

## Seeded trees and rocks on walkable dry ground, clear of every pad.
## [{kind, at: Vector3, scale, yaw}]. Same seed, same farm.
static func scatter(t: RefCounted, seed_value: int, keepouts: Array,
		trees: int = 16, rocks: int = 10) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0xFA12
	var out: Array = []
	var want := {"tree": trees, "rock": rocks}
	var have := {"tree": 0, "rock": 0}
	var lim := SIZE * 0.5 - 6.0
	var tries := 0
	while (have["tree"] < want["tree"] or have["rock"] < want["rock"]) and tries < 600:
		tries += 1
		var kind := "tree" if have["tree"] < want["tree"] and (
			have["rock"] >= want["rock"] or rng.randf() < 0.6) else "rock"
		var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
		if _keepout(keepouts, p) or not t.placeable(p.x, p.y, 0.35, 3.0):
			continue
		var h: float = t.height_at(p.x, p.y)
		if h < WATER_Y + 0.4:
			continue
		have[kind] += 1
		out.append({"kind": kind, "at": Vector3(p.x, h, p.y),
			"scale": rng.randf_range(0.8, 1.35), "yaw": rng.randf() * TAU})
	return out
