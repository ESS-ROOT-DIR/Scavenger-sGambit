extends SceneTree
## Pins for the pure interior camera framing.
## Positive controls included: entering actually zooms in,
## exiting actually restores the player's outdoor zoom, and
## hysteresis actually prevents doorway flicker.
## Run: godot --headless --fixed-fps 60 -s tests/test_camera_framing.gd

const CameraFraming := preload("res://game/camera_framing.gd")
const SettingsState := preload("res://game/settings_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _settle(framing: RefCounted) -> Dictionary:
	var out: Dictionary = {}
	for i in 60:
		out = framing.tick(1.0 / 60.0)
	return out

func _init() -> void:
	var hut := {"id": "hut", "bounds": Rect2(-3, -3, 6, 6), "roof": true}
	var framing = CameraFraming.new()

	# Outside: shipped outdoor framing, roof fully visible.
	var out: Dictionary = framing.update(Vector3(20, 0, 20), [hut])
	check("outside keeps shipped framing",
		out.mode == "outside" and out.dist == 6.0 and out.pitch == 0.55
		and out.roof_alpha == 1.0 and not out.entered, out)

	# Positive control: entering zooms in, steepens, fades roof.
	framing.set_outdoor(12.0, 0.4)  # player pinched out first
	out = framing.update(Vector3(0, 0, 0), [hut])
	check("entering hut fires entered", out.entered
		and out.mode == "inside" and out.building == "hut", out)
	var mid: Dictionary = framing.tick(0.1)
	check("transition is smooth, not a snap",
		mid.transitioning and mid.dist < 12.0 and mid.dist > 2.7
		and mid.roof_alpha < 1.0 and mid.roof_alpha > 0.0, mid)
	out = _settle(framing)
	check("settled inside zooms to interior dist",
		is_equal_approx(out.dist, 2.7) and is_equal_approx(out.pitch, 0.9)
		and out.roof_alpha == 0.0 and not out.roof_visible
		and out.target_height == 1.0, out)

	# Positive control: exiting restores the player's exact
	# outdoor zoom and pitch, roof back.
	out = framing.update(Vector3(20, 0, 0), [hut])
	check("exiting fires exited", out.exited and out.mode == "outside", out)
	out = _settle(framing)
	check("exit restores player outdoor zoom",
		out.dist == 12.0 and out.pitch == 0.4 and out.roof_alpha == 1.0
		and out.roof_visible and out.target_height == 1.6, out)

	# Positive control: hysteresis. Oscillate across the doorway
	# boundary (bounds edge x=3) inside the exit margin: mode
	# must not flip. Only beyond margin does it exit.
	framing.update(Vector3(0, 0, 0), [hut])
	_settle(framing)
	var flips := 0
	var last_mode: String = framing.mode
	for i in 20:
		var x := 3.4 if i % 2 == 0 else 2.6  # out of bounds, in margin / in
		out = framing.update(Vector3(x, 0, 0), [hut])
		if out.mode != last_mode:
			flips += 1
			last_mode = out.mode
	check("doorway oscillation never flickers", flips == 0
		and framing.mode == "inside", flips)
	out = framing.update(Vector3(3.9, 0, 0), [hut])  # beyond 3 + 0.8
	check("beyond exit margin exits", out.exited
		and framing.mode == "outside", out)
	out = framing.update(Vector3(3.4, 0, 0), [hut])  # margin alone no re-enter
	check("exit margin does not re-enter", not out.entered
		and framing.mode == "outside", out)

	# Overlapping buildings: smallest containing room wins.
	var hall := {"id": "hall", "bounds": Rect2(-10, -10, 20, 20), "roof": true}
	out = framing.update(Vector3(0, 0, 0), [hall, hut])
	check("smallest containing building wins", out.building == "hut", out)
	framing.update(Vector3(50, 0, 50), [hall, hut])
	_settle(framing)

	# Roofless building: zoom still happens, no roof fade.
	var pen := {"id": "pen", "bounds": Rect2(-4, -4, 8, 8), "roof": false}
	framing.update(Vector3(0, 0, 0), [pen])
	out = _settle(framing)
	check("roofless interior keeps roof_alpha 1",
		out.mode == "inside" and out.roof_alpha == 1.0 and out.dist < 12.0, out)
	framing.update(Vector3(50, 0, 50), [pen])
	_settle(framing)

	# Building overrides and interior dist derivation.
	check("interior dist derives from room size",
		CameraFraming.interior_dist_for(Rect2(0, 0, 6, 6)) == 2.7
		and CameraFraming.interior_dist_for(Rect2(0, 0, 40, 40)) == 5.0
		and CameraFraming.interior_dist_for(Rect2(0, 0, 2, 2)) == 2.2)
	var shop := {"id": "shop", "bounds": Rect2(-5, -5, 10, 10),
		"roof": true, "interior_dist": 4.5, "interior_pitch": 0.7}
	framing.update(Vector3(0, 0, 0), [shop])
	out = _settle(framing)
	check("building interior overrides apply",
		out.dist == 4.5 and out.pitch == 0.7, out)
	framing.update(Vector3(50, 0, 50), [shop])
	_settle(framing)

	# Settings respected read-only: sensitivity scales drag,
	# reduced motion cuts the transition.
	var settings = SettingsState.new()
	settings.set_value("camera_sensitivity", 2.0)
	framing.set_settings(settings)
	check("sensitivity scales drag delta",
		framing.drag_delta(Vector2(100, 0)) == Vector2(0.5, 0),
		framing.drag_delta(Vector2(100, 0)))
	settings.set_value("reduced_motion", true)
	framing.set_settings(settings)
	out = framing.update(Vector3(0, 0, 0), [hut])
	check("reduced motion snaps inside, no transition",
		out.blend == 1.0 and not out.transitioning
		and is_equal_approx(out.dist, 2.7), out)
	out = framing.update(Vector3(50, 0, 50), [hut])
	check("reduced motion snaps back outside",
		out.blend == 0.0 and out.dist == 12.0, out)
	framing.set_settings({"camera_sensitivity": 0.5,
		"reduced_motion": false})
	check("settings dict form accepted",
		framing.drag_delta(Vector2(100, 0)) == Vector2(0.125, 0))

	# Outdoor zoom clamps to shipped range.
	framing.set_outdoor(100.0, 9.0)
	check("outdoor clamps to shipped range",
		framing.outdoor_dist == 30.0 and framing.outdoor_pitch == 1.35)
	framing.set_outdoor(1.0, -1.0)
	check("outdoor clamps at shipped minimum",
		framing.outdoor_dist == 6.0 and framing.outdoor_pitch == 0.08)

	# Serialize round trip and sanitizing load.
	framing.set_outdoor(9.0, 0.6)
	framing.update(Vector3(0, 0, 0), [hut])
	framing.tick(0.2)
	var saved: Dictionary = framing.to_dict()
	var restored = CameraFraming.new()
	restored.from_dict(saved)
	check("round trip restores framing state",
		restored.mode == "inside" and restored.building_id == "hut"
		and restored.outdoor_dist == 9.0, saved)
	restored.from_dict({"mode": "inside", "building": "",
		"blend": 7.0, "outdoor_dist": 100.0})
	check("load sanitizes", restored.mode == "outside"
		and restored.blend == 1.0 and restored.outdoor_dist == 30.0,
		restored.to_dict())
	restored.from_dict(null)
	check("load malformed restores defaults",
		restored.mode == "outside" and restored.outdoor_dist == 6.0)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
