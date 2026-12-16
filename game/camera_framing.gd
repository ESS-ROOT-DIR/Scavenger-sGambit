extends RefCounted
## Interior camera framing, pure: no nodes, no rendering.
## Micheal's ask: entering a building zooms to inside, anywhere
## in the game including farm. The scene feeds player position
## and building bounds as data; this derives target zoom, pitch,
## target height, and roof fade, smoothed by tick(delta), and
## the scene applies the outcome. The existing ray pull-in in
## main/farm stays as the collision backstop under this.
##
## Shipped camera values it respects: outdoor distance default
## 6 clamped 6..30, pitch default 0.55 clamped 0.08..1.35, drag
## 0.0025 rad/px scaled by settings camera_sensitivity.
## Reduced motion cuts the transition instead of animating it.
##
## Hysteresis: enter the moment the player is inside bounds,
## exit only once they are EXIT_MARGIN beyond bounds, so
## standing in a doorway never flickers the framing.

const OUTDOOR_DIST_DEFAULT := 6.0
const OUTDOOR_DIST_MIN := 6.0
const OUTDOOR_DIST_MAX := 30.0
const PITCH_DEFAULT := 0.55
const PITCH_MIN := 0.08
const PITCH_MAX := 1.35
const INTERIOR_PITCH := 0.9  # steeper, see the room not the wall
const TARGET_HEIGHT_OUT := 1.6  # shipped main target offset
const TARGET_HEIGHT_IN := 1.0
const EXIT_MARGIN := 0.8
const BLEND_RATE := 2.5  # full transition in ~0.4s

var mode := "outside"  # outside | inside
var building_id := ""
var blend := 0.0  # 0 outdoor framing, 1 interior framing
var outdoor_dist := OUTDOOR_DIST_DEFAULT
var outdoor_pitch := PITCH_DEFAULT
var _interior_dist := 3.2
var _interior_pitch := INTERIOR_PITCH
var _has_roof := true
var _sensitivity := 1.0
var _reduced_motion := false

## Read settings_state values read-only (duck-typed get_value),
## or pass a plain dict of the same keys.
func set_settings(settings: Variant) -> void:
	if settings is Dictionary:
		_sensitivity = clampf(float(settings.get(
			"camera_sensitivity", 1.0)), 0.25, 3.0)
		_reduced_motion = bool(settings.get("reduced_motion", false))
	elif settings != null and settings.has_method("get_value"):
		_sensitivity = clampf(float(settings.get_value(
			"camera_sensitivity")), 0.25, 3.0)
		_reduced_motion = bool(settings.get_value("reduced_motion"))

## Scene reports the player's chosen outdoor zoom/pitch (pinch,
## wheel, drag) so exiting restores exactly what they had.
func set_outdoor(dist: float, pitch: float) -> void:
	outdoor_dist = clampf(dist, OUTDOOR_DIST_MIN, OUTDOOR_DIST_MAX)
	outdoor_pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)

## Drag look with settings sensitivity, shipped base rate.
func drag_delta(relative: Vector2) -> Vector2:
	return relative * 0.0025 * _sensitivity

## Interior distance derived from room size unless the building
## overrides: small hut pulls close, big hall stays wider.
static func interior_dist_for(bounds: Rect2) -> float:
	return clampf(minf(bounds.size.x, bounds.size.y) * 0.45, 2.2, 5.0)

## Feed player position and building data each frame:
## buildings = [{id, bounds: Rect2 (xz), roof: bool,
## interior_dist/pitch optional}]. Returns the framing outcome.
func update(player_pos: Vector3, buildings: Array) -> Dictionary:
	var xz := Vector2(player_pos.x, player_pos.z)
	var entered := false
	var exited := false
	if mode == "inside":
		var current := _find(buildings, building_id)
		if current.is_empty() or not (current["bounds"] as Rect2) \
				.grow(EXIT_MARGIN).has_point(xz):
			mode = "outside"
			building_id = ""
			exited = true
	if mode == "outside":
		var best: Dictionary = {}
		var best_area := INF
		for building in buildings:
			var bounds: Rect2 = building["bounds"]
			if bounds.has_point(xz) and bounds.get_area() < best_area:
				best = building
				best_area = bounds.get_area()
		if not best.is_empty():
			mode = "inside"
			building_id = str(best["id"])
			_has_roof = bool(best.get("roof", true))
			_interior_dist = clampf(float(best.get("interior_dist",
				interior_dist_for(best["bounds"]))), 1.8, 8.0)
			_interior_pitch = clampf(float(best.get("interior_pitch",
				INTERIOR_PITCH)), PITCH_MIN, PITCH_MAX)
			entered = true
	if _reduced_motion:
		blend = 1.0 if mode == "inside" else 0.0
	return _outcome(entered, exited)

func _find(buildings: Array, id: String) -> Dictionary:
	for building in buildings:
		if str(building.get("id", "")) == id:
			return building
	return {}

## Advance the transition. Reduced motion already snapped in
## update(); otherwise blend eases toward the mode target.
func tick(delta: float) -> Dictionary:
	var target := 1.0 if mode == "inside" else 0.0
	if _reduced_motion:
		blend = target
	else:
		blend = move_toward(blend, target, BLEND_RATE * maxf(delta, 0.0))
	return _outcome(false, false)

func _outcome(entered: bool, exited: bool) -> Dictionary:
	var eased := blend * blend * (3.0 - 2.0 * blend)  # smoothstep
	return {
		"mode": mode, "building": building_id, "blend": blend,
		"entered": entered, "exited": exited,
		"transitioning": blend > 0.0 and blend < 1.0,
		"dist": lerpf(outdoor_dist, _interior_dist, eased),
		"pitch": lerpf(outdoor_pitch, _interior_pitch, eased),
		"target_height": lerpf(TARGET_HEIGHT_OUT, TARGET_HEIGHT_IN, eased),
		"roof_alpha": (1.0 - eased) if _has_roof else 1.0,
		"roof_visible": not _has_roof or eased < 0.98,
	}

func to_dict() -> Dictionary:
	return {"mode": mode, "building": building_id, "blend": blend,
		"outdoor_dist": outdoor_dist, "outdoor_pitch": outdoor_pitch}

func from_dict(data: Variant) -> void:
	mode = "outside"
	building_id = ""
	blend = 0.0
	outdoor_dist = OUTDOOR_DIST_DEFAULT
	outdoor_pitch = PITCH_DEFAULT
	if not (data is Dictionary):
		return
	if str(data.get("mode", "")) == "inside" \
			and str(data.get("building", "")) != "":
		mode = "inside"
		building_id = str(data["building"])
	blend = clampf(float(data.get("blend", 0.0)), 0.0, 1.0)
	set_outdoor(float(data.get("outdoor_dist", OUTDOOR_DIST_DEFAULT)),
		float(data.get("outdoor_pitch", PITCH_DEFAULT)))
