extends SceneTree
## Round fifty-one (Micheal 09:55): hub page vine
## gem border meld, button lengths adjust, heights
## same per type, default Play popped.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _btns(hub: Node, box_name: String) -> Array:
	var box: Control = hub.find_child(box_name, true, false)
	var out: Array = []
	if box:
		for c in box.get_children():
			if c is Button:
				out.append(c)
	return out

func _run() -> void:
	for view in [Vector2i(1280, 720), Vector2i(2400, 1080)]:
		root.size = view
		var hub = load("res://game/hub.tscn").instantiate()
		root.add_child(hub)
		for i in 15:
			await process_frame
		var tag := "%dx%d" % [view.x, view.y]
		var border: Control = hub.find_child(
			"HubBorder", true, false)
		check(tag + " vine gem border present",
			border != null
			and border.mouse_filter
				== Control.MOUSE_FILTER_IGNORE)
		var frame := Rect2(Vector2(28, 28),
			Vector2(view) - Vector2(56, 56))
		var primary := _btns(hub, "HubPrimaryButtons")
		var secondary := _btns(hub, "HubButtons")
		check(tag + " primary three", primary.size() == 3,
			primary.size())
		if primary.size() == 3:
			var play: Button = primary[0]
			check(tag + " primary heights same",
				play.size.y == primary[1].size.y
				and play.size.y == primary[2].size.y,
				[play.size, primary[1].size,
					primary[2].size])
			check(tag + " play longer popped default",
				play.size.x > primary[1].size.x
				and play.size.x > primary[2].size.x,
				[play.size, primary[1].size])
			var st: StyleBoxFlat = play.get_theme_stylebox(
				"normal")
			check(tag + " play purple gold popped style",
				st != null and st.border_color.r > 0.9
				and st.bg_color.b > st.bg_color.r
				and st.shadow_size > 0,
				[st.border_color, st.bg_color] if st else "none")
			check(tag + " primary inside border",
				frame.encloses(play.get_global_rect())
				and frame.encloses(
					primary[2].get_global_rect()),
				[play.get_global_rect(), frame])
		if secondary.size() >= 2:
			var same_h := true
			for b in secondary:
				same_h = same_h and b.size.y == secondary[0].size.y
			check(tag + " secondary heights same", same_h)
			check(tag + " secondary inside border",
				frame.encloses(
					secondary[0].get_global_rect())
				and frame.encloses(secondary[
					secondary.size() - 1].get_global_rect()),
				secondary[0].get_global_rect())
		var profile: Control = hub.find_child(
			"ProfilePanel", true, false)
		check(tag + " google card inside border",
			profile != null
			and frame.encloses(profile.get_global_rect()),
			profile.get_global_rect() if profile else "missing")
		var farm_panel: Control = hub.find_child(
			"HubFarmPanel", true, false)
		check(tag + " farm panel inside border",
			farm_panel != null
			and frame.encloses(farm_panel.get_global_rect()),
			farm_panel.get_global_rect()
				if farm_panel else "missing")
		hub.queue_free()
		await process_frame
	print("round51: %s, failures: %d"
		% ["ok" if failures == 0 else "red", failures])
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run.call_deferred()
