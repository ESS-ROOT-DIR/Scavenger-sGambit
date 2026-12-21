extends Control
## Minimap: round, borderless, blends into the scene. Player pinned
## dead center; the world turns with the camera, camera-forward is
## always up. Rival dots by disposition (Micheal 2026-12-20):
## friendly/teammate green, neutral amber (never red), enemy and
## nemesis red. Beasts orange, deer sky, boar magenta
## (round eighty-seven: prey and the tusked hostile each
## read at a glance), portal gold at map center.
## Landmarks teal diamonds sized by row scale (2026-12-18).
var main: Node

## World meters shown from center to rim: a third of the 120m map
## across, never the whole map.
const VIEW_RADIUS := 20.0

## Center relic icon purple (Micheal 2026-12-21
## 10:17 EST): faceted purple diamond, gold trim.
const RELIC_PURPLE := Color(0.62, 0.25, 1.0)
const DOT_RED := Color(1.0, 0.25, 0.25)
const DOT_GREEN := Color(0.35, 1.0, 0.45)
const DOT_AMBER := Color(1.0, 0.75, 0.2)
const DOT_DEER := Color(0.45, 0.8, 1.0)
const DOT_BOAR := Color(0.9, 0.3, 0.65)
const DOT_BEAST := Color(1.0, 0.55, 0.2)

## Creature dot colour by kind, pinned round
## eighty-seven. Transparent = no dot (small fry).
static func creature_dot_color(kind: String) -> Color:
	match kind:
		"stag", "fawn":
			return DOT_DEER
		"boar":
			return DOT_BOAR
		"beast", "wolf":
			return DOT_BEAST
	return Color(0, 0, 0, 0)

## Pure disposition color, pinned round forty-four. Ally
## (nemesis ally / teammate side) reads green whatever the
## saved disposition says; unknown reads red.
static func rival_dot_color(disposition: String,
		ally: bool = false) -> Color:
	if ally or disposition in ["friend", "friendly"]:
		return DOT_GREEN
	if disposition == "neutral":
		return DOT_AMBER
	return DOT_RED

## Live dot color for one rival body: saved disposition
## through main's one entry lookup.
func dot_color_for(rival: Node) -> Color:
	if main == null:
		return DOT_RED
	var disp := str(main._rival_entry(
		main._rival_name_of(rival)).get("disposition", "enemy"))
	return rival_dot_color(disp,
		bool(rival.get_meta("nemesis_ally", false)))

func _ready() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

var _t := 0.0
func _process(delta: float) -> void:
	_t += delta
	if _t > 0.05:
		_t = 0.0
		queue_redraw()

## World offset (x,z relative to player) to minimap offset, rotated
## so camera-forward points up. Pure, pinned by test_minimap_round.
static func world_to_map(rel: Vector2, cam_yaw: float, scale_f: float) -> Vector2:
	var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
	var rgt := Vector2(cos(cam_yaw), -sin(cam_yaw))
	return Vector2(rel.dot(rgt), -rel.dot(fwd)) * scale_f

## Live view radius: base 20m. No recipe sight buffs
## in matches (Micheal 2026-12-20 03:51).
func view_radius() -> float:
	return VIEW_RADIUS

func _diamond(center: Vector2, offset: Vector2, radius: float, color: Color) -> void:
	var rim := size.x * 0.5 - 4.0
	if offset.length() > rim:
		offset = offset.normalized() * rim
		color.a *= 0.55
	var at := center + offset
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0)]), color)

func _dot(center: Vector2, offset: Vector2, radius: float, color: Color) -> void:
	var rim := size.x * 0.5 - 4.0
	if offset.length() > rim:
		# Beyond view: ride the rim as a direction cue, dimmer.
		offset = offset.normalized() * rim
		color.a *= 0.55
	draw_circle(center + offset, radius, color)

func _draw() -> void:
	var center := size * 0.5
	var rim := size.x * 0.5
	# Soft radial shade, strongest at center, gone at the rim.
	# No border stroke: it melts into the scene.
	var rings := 30
	for i in rings:
		var f := float(rings - i) / float(rings)
		draw_circle(center, rim * f, Color(0.02, 0.01, 0.05, 0.013))
	if main == null or main._player == null:
		return
	var scale_f := rim / view_radius()
	var yaw: float = main._cam_yaw
	var pp := Vector2(main._player.global_position.x, main._player.global_position.z)
	# Center relic: purple faceted diamond with
	# gold trim and bright core, pulse so it reads
	# as the prize, not a dot.
	var relic_off := world_to_map(Vector2.ZERO - pp,
		yaw, scale_f)
	var rim_c := size.x * 0.5 - 4.0
	if relic_off.length() > rim_c:
		relic_off = relic_off.normalized() * rim_c
	var relic_at := center + relic_off
	var pulse := 1.0 + sin(Time.get_ticks_msec()
		* 0.004) * 0.12
	var rr := 7.0 * pulse
	draw_colored_polygon(PackedVector2Array([
		relic_at + Vector2(0, -rr - 2.0),
		relic_at + Vector2(rr * 0.72 + 2.0, 0),
		relic_at + Vector2(0, rr + 2.0),
		relic_at + Vector2(-rr * 0.72 - 2.0, 0)]),
		Color(1.0, 0.85, 0.3))
	draw_colored_polygon(PackedVector2Array([
		relic_at + Vector2(0, -rr),
		relic_at + Vector2(rr * 0.72, 0),
		relic_at + Vector2(0, rr),
		relic_at + Vector2(-rr * 0.72, 0)]),
		RELIC_PURPLE)
	draw_circle(relic_at, 2.2, Color(0.92, 0.8, 1.0))
	for rival in main._rivals:
		if rival.alive and not bool(rival.get_meta("stealthed", false)) \
				and not bool(rival.get_meta("arena_bystander", false)) \
				and not bool(rival.get_meta("respawn_settling", false)):
			var rp := Vector2(rival.global_position.x, rival.global_position.z)
			_dot(center, world_to_map(rp - pp, yaw, scale_f), 3.5,
				dot_color_for(rival))
	for row in main._landmarks:
		var lp: Vector2 = row["position"]
		_diamond(center, world_to_map(lp - pp, yaw, scale_f),
			3.0 * float(row["scale"]), Color(0.35, 0.95, 0.85))
	for creature in main._creatures:
		var dot := creature_dot_color(creature.kind)
		if creature.alive and dot.a > 0.0:
			var cp := Vector2(creature.global_position.x, creature.global_position.z)
			_dot(center, world_to_map(cp - pp, yaw, scale_f), 3.0, dot)
	# Player: dead center, arrow up the camera's nose.
	var arrow := PackedVector2Array([
		center + Vector2(0, -8), center + Vector2(5, 5),
		center + Vector2(0, 2), center + Vector2(-5, 5)])
	draw_colored_polygon(arrow, Color.WHITE)
