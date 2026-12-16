extends SceneTree
## Pins for the pure touch layout presets.
## Positive controls included: lefty actually mirrors, safe-area
## insets actually move anchors, no layout overlaps the hotbar.
## Run: godot --headless --fixed-fps 60 -s tests/test_touch_layout.gd

const TouchLayout := preload("res://game/touch_layout.gd")
const SettingsState := preload("res://game/settings_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var land := Vector2(1280, 720)
	var port := Vector2(720, 1280)
	var layout = TouchLayout.new()

	# Default preset is shipped geometry at 720p landscape.
	var out: Dictionary = layout.layout(land)
	check("default scale 1 at 720p", out.scale == 1.0, out.scale)
	check("default attack center shipped offset",
		out.buttons.attack.center == Vector2(1040, 610)
		and out.buttons.attack.radius == 62.0, out.buttons.attack)
	check("default jump and skill shipped offsets",
		out.buttons.jump.center == Vector2(1170, 610)
		and out.buttons.skill.center == Vector2(910, 480))
	check("default stick left half, radius 95",
		out.stick.side == "left" and out.stick.radius == 95.0
		and out.stick.zone.position.x == 0.0
		and out.stick.zone.size.x == 640.0, out.stick)
	check("match profile six buttons", out.buttons.size() == 6)

	# Positive control: lefty actually mirrors buttons and stick.
	layout.set_preset("lefty")
	var lefty: Dictionary = layout.layout(land)
	check("lefty mirrors attack center",
		lefty.buttons.attack.center == Vector2(240, 610), lefty.buttons.attack)
	check("lefty mirrors jump to left corner",
		lefty.buttons.jump.center == Vector2(110, 610))
	check("lefty stick moves right",
		lefty.stick.side == "right"
		and lefty.stick.zone.position.x == 640.0, lefty.stick)
	check("lefty hotbar zone mirrors right",
		lefty.hotbar_zone.position.x > out.hotbar_zone.position.x,
		[lefty.hotbar_zone, out.hotbar_zone])

	# Compact pulls tighter and smaller.
	layout.set_preset("compact")
	var compact: Dictionary = layout.layout(land)
	check("compact buttons smaller and closer to corner",
		compact.buttons.attack.radius < out.buttons.attack.radius
		and compact.buttons.attack.center.x > out.buttons.attack.center.x
		and compact.buttons.attack.center.y > out.buttons.attack.center.y,
		compact.buttons.attack)
	layout.set_preset("default")
	check("bad preset refused", not layout.set_preset("wild")
		and layout.preset == "default")

	# Positive control: safe-area insets actually move anchors.
	var insets := {"left": 40.0, "top": 0.0, "right": 40.0, "bottom": 30.0}
	var safe: Dictionary = layout.layout(land, insets)
	check("safe insets shift button cluster inward",
		safe.buttons.jump.center == Vector2(1130, 580), safe.buttons.jump)
	check("safe rect reflects insets",
		safe.safe_rect == Rect2(40, 0, 1200, 690), safe.safe_rect)
	check("safe insets shift stick zone",
		safe.stick.zone.position.x == 40.0, safe.stick.zone)
	layout.set_preset("lefty")
	var safe_lefty: Dictionary = layout.layout(land, insets)
	check("safe insets mirror inside safe rect",
		safe_lefty.buttons.jump.center == Vector2(150, 580),
		safe_lefty.buttons.jump)
	layout.set_preset("default")

	# Farm profile: single center Interact, right Bag + Crafting.
	layout.set_profile("farm")
	var farm: Dictionary = layout.layout(land)
	check("farm profile center Interact right Bag Crafting",
		farm.buttons.size() == 3
		and farm.buttons.interact.label == "Interact"
		and farm.buttons.bag.label == "Bag"
		and farm.buttons.crafting.label == "Crafting"
		and farm.buttons.interact.center.x < farm.buttons.bag.center.x
		and farm.buttons.crafting.center.x == farm.buttons.bag.center.x
		and farm.buttons.crafting.center.y < farm.buttons.bag.center.y
		and farm.buttons.interact.radius > farm.buttons.bag.radius,
		farm.buttons)
	layout.set_profile("match")
	var match_lay: Dictionary = layout.layout(land)
	check("farm Interact is attack-size, Bag/Craft small",
		farm.buttons.interact.radius == match_lay.buttons.attack.radius
		and farm.buttons.interact.center == match_lay.buttons.attack.center
		and farm.buttons.bag.radius == farm.buttons.crafting.radius
		and farm.buttons.bag.radius < farm.buttons.interact.radius,
		[farm.buttons, match_lay.buttons.attack])

	# Positive control: no preset/profile/orientation overlaps
	# the hotbar zone, and buttons never overlap each other.
	for preset_name in TouchLayout.PRESETS:
		for profile_name in TouchLayout.PROFILES:
			for view in [land, port]:
				layout.set_preset(preset_name)
				layout.set_profile(profile_name)
				var lay: Dictionary = layout.layout(view)
				check("no hotbar overlap %s %s %s" % [preset_name,
					profile_name, view], not lay.overlaps_hotbar, lay.hotbar_zone)
				var names: Array = lay.buttons.keys()
				var clash := false
				for i in names.size():
					for j in range(i + 1, names.size()):
						if lay.buttons[names[i]].rect.intersects(
								lay.buttons[names[j]].rect):
							clash = true
				check("buttons disjoint %s %s %s" % [preset_name,
					profile_name, view], not clash)
	layout.set_preset("default")
	layout.set_profile("match")

	# Portrait hotbar lifts above the cluster instead of under it.
	var portrait: Dictionary = layout.layout(port)
	var cluster_top := INF
	for name in portrait.buttons:
		cluster_top = minf(cluster_top, portrait.buttons[name].rect.position.y)
	check("portrait hotbar zone above cluster",
		portrait.hotbar_zone.end.y <= cluster_top,
		[portrait.hotbar_zone, cluster_top])

	# Settings choice read-only mapping.
	var settings = SettingsState.new()
	check("settings standard maps default",
		layout.apply_settings(settings) and layout.preset == "default")
	settings.set_value("touch_layout", "mirrored")
	check("settings mirrored maps lefty",
		layout.apply_settings(settings) and layout.preset == "lefty")
	check("settings dict form accepted",
		layout.apply_settings({"touch_layout": "standard"})
		and layout.preset == "default")

	# Scale clamps shipped range.
	check("scale clamps shipped range",
		TouchLayout.scale_for(Vector2(320, 240)) == 0.55
		and TouchLayout.scale_for(Vector2(3840, 2160)) == 1.6)

	# Serialize round trip and sanitizing load.
	layout.set_preset("compact")
	layout.set_profile("farm")
	var saved: Dictionary = layout.to_dict()
	var restored = TouchLayout.new()
	restored.from_dict(saved)
	check("round trip restores preset profile",
		restored.preset == "compact" and restored.profile == "farm", saved)
	restored.from_dict({"preset": "wild", "profile": "wild"})
	check("load sanitizes", restored.preset == "default"
		and restored.profile == "match")
	restored.from_dict(null)
	check("load malformed defaults", restored.preset == "default")

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
