extends Node
## Archetype unlock reveal, as data: silhouette fills to color,
## shard motes orbit inward, banner settles. Pairs with archetype
## gating: locked archetype shows as silhouette until earned.
## Scene wiring in main.gd / hub panel:
##   var reveal := UnlockReveal.new(); add_child(reveal)
##   reveal.trigger("starfall", "Starfall Arcanist")
##   # per frame: portrait.modulate = reveal.tint(class_color)
##   #   banner.scale = Vector2.ONE * reveal.banner_scale()
##   #   banner.modulate.a = reveal.banner_alpha()
##   #   shards i: pos = center + reveal.shard_offset(i), a = reveal.shard_alpha(i)
##   reveal.finished.connect(enable_archetype_button)

signal finished

const DURATION := 2.2
const SILHOUETTE_HOLD := 0.45
const COLOR_TIME := 1.0
const SHARDS := 24

var reduced_motion := false
var archetype_id := ""
var display_name := ""
var _elapsed := -1.0
var _shard_seeds: Array = []
var _stats := {"triggers": 0, "finishes": 0}

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 987654
	for i in SHARDS:
		_shard_seeds.append([rng.randf_range(0.0, TAU),
			rng.randf_range(0.7, 1.3), rng.randf_range(0.0, 0.5)])

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["elapsed"] = _elapsed
	out["reveal"] = reveal_progress()
	out["done"] = done()
	return out

func trigger(id: String, name: String) -> void:
	archetype_id = id
	display_name = name
	_elapsed = 0.0
	_stats["triggers"] += 1
	if reduced_motion:
		_elapsed = DURATION
		_finish()

func active() -> bool:
	return _elapsed >= 0.0 and not done()

func done() -> bool:
	return _elapsed >= DURATION

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if not active():
		return
	_elapsed = minf(_elapsed + delta, DURATION)
	if done():
		_finish()

func _finish() -> void:
	_stats["finishes"] += 1
	finished.emit()

## 0 = pure silhouette, 1 = full color. Holds dark, then fills.
func reveal_progress() -> float:
	if _elapsed < 0.0:
		return 0.0
	if reduced_motion:
		return 1.0
	var t := clampf((_elapsed - SILHOUETTE_HOLD) / COLOR_TIME, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Portrait tint: near-black silhouette lerping to the class color.
func tint(class_color: Color) -> Color:
	var silhouette := Color(0.04, 0.04, 0.07, 1.0)
	return silhouette.lerp(class_color, reveal_progress())

## Rim glow peaks mid-reveal, gone at both ends.
func rim_glow() -> float:
	var p := reveal_progress()
	return sin(p * PI)

## Banner rises and settles, no overshoot: unlocks feel weighty.
func banner_scale() -> float:
	if _elapsed < 0.0:
		return 0.0
	if reduced_motion:
		return 1.0
	var t := clampf((_elapsed - SILHOUETTE_HOLD) / 0.6, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	return lerpf(0.9, 1.0, eased)

func banner_alpha() -> float:
	if _elapsed < 0.0:
		return 0.0
	if reduced_motion:
		return 1.0
	return clampf((_elapsed - SILHOUETTE_HOLD) / 0.5, 0.0, 1.0)

func shard_count() -> int:
	return 0 if reduced_motion else SHARDS

## Shards start wide, spiral inward as color fills, then settle.
func shard_offset(index: int) -> Vector3:
	if reduced_motion or _elapsed < 0.0 or index < 0 or index >= SHARDS:
		return Vector3.ZERO
	var seed_data: Array = _shard_seeds[index]
	var t := clampf((_elapsed - float(seed_data[2])) / 1.6, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 2.0)
	var angle := float(seed_data[0]) + eased * 2.4
	var radius := float(seed_data[1]) * lerpf(2.6, 0.55, eased)
	return Vector3(cos(angle) * radius, lerpf(0.2, 1.5, eased),
		sin(angle) * radius)

func shard_alpha(index: int) -> float:
	if reduced_motion or _elapsed < 0.0 or index < 0 or index >= SHARDS:
		return 0.0
	var seed_data: Array = _shard_seeds[index]
	var t := clampf((_elapsed - float(seed_data[2])) / 1.6, 0.0, 1.0)
	return sin(t * PI)
