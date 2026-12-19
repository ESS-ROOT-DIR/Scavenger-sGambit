extends SceneTree
## Farm status panels (Micheal 2026-12-19): compact
## cozy panel top-left on the farm, homestead colors,
## small home button in the header, need-to-know +
## buffs on you; hub Play/Classes stay top, live farm
## panel bottom-right under them with the Farm button.
const FarmStatus := preload("res://game/farm_status.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0
var passes := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	var now := int(Time.get_unix_time_from_system())
	# Pure data: buffs named with effects and clocks.
	var meta = Meta.new()
	meta.season_start_unix = now - 3600
	meta.world_seed = 12345
	meta.mail = [{"read": false}, {"read": false},
		{"read": true}]
	meta.active_food = "basic"
	meta.active_food_until = now + 1500
	meta.active_food_death_only = false
	meta.active_elixir_until = now + 900
	meta.active_elixir_death_only = false
	meta.active_recipe = "storm_tea"
	meta.active_recipe_until = now + 600
	meta.active_recipe_synergy = true
	var lines: Array = FarmStatus.buff_lines(meta, now)
	var joined := "\n".join(lines)
	check("meal buff named with effect and clock",
		"Basic Meal" in joined and "+8% damage" in joined
		and "25m left" in joined, joined)
	check("elixir buff named with effect and clock",
		"Battle Elixir" in joined
		and "+15% damage" in joined
		and "15m left" in joined, joined)
	check("recipe buff synergy effect clock",
		"Storm Tea" in joined and "✦" in joined
		and "+10% damage" in joined
		and "10m left" in joined, joined)
	var cal := FarmStatus.calendar_line(meta, now,
		"rain", "night")
	check("calendar season day clock phase weather mail",
		"Day " in cal and "Night" in cal
		and "Rain" in cal and cal.ends_with("Mail 2"), cal)
	# Positive/negative: expired clocks never list.
	meta.active_food_until = now - 1
	meta.active_elixir_until = now - 1
	meta.active_recipe_until = now - 1
	check("expired buffs list nothing",
		FarmStatus.buff_lines(meta, now).is_empty(),
		FarmStatus.buff_lines(meta, now))
	meta.active_food_death_only = true
	check("death-only meal still lists until death",
		"until death" in "\n".join(
			FarmStatus.buff_lines(meta, now)),
		FarmStatus.buff_lines(meta, now))

	# Live farm: panel top-left, home button, buffs in it.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var panel = farm.find_child("FarmStatusPanel", true, false)
	check("farm status panel exists top left",
		panel != null and panel.anchor_left == 0.0
		and panel.anchor_top == 0.0
		and panel.offset_left == 12
		and panel.offset_top == 12,
		panel)
	var home_b = panel.find_child("FarmPanelButton",
		true, false) if panel else null
	check("farm panel small home button",
		home_b != null and home_b.text == "⌂ Home",
		home_b.text if home_b else "none")
	# Compact and cozy (Micheal 2026-12-19): narrow
	# panel, button hugs its text in the header row,
	# moss and bark, never gold on purple.
	await process_frame
	var panel_w: float = panel.size.x if panel else 9999.0
	var btn_rect: Rect2 = home_b.get_global_rect() \
		if home_b else Rect2()
	check("farm panel shrunk narrow",
		panel_w <= 308.0, panel_w)
	check("home button small not panel wide",
		btn_rect.size.y <= 34.0
		and btn_rect.size.x < panel_w * 0.4,
		btn_rect)
	var panel_style: StyleBoxFlat = \
		panel.get_theme_stylebox("panel") if panel else null
	check("farm panel homestead colors moss bark",
		panel_style != null
		and panel_style.bg_color.g \
			> panel_style.bg_color.b
		and panel_style.border_color.r \
			> panel_style.border_color.g
		and panel_style.border_color.g \
			> panel_style.border_color.b,
		[panel_style.bg_color,
			panel_style.border_color]
			if panel_style else "none")
	check("old top right buff cluster gone",
		farm.find_child("BuffCluster", true, false) == null)
	farm.meta.active_food = "basic"
	farm.meta.active_food_until = now + 1500
	farm.meta.active_food_death_only = false
	farm.meta.active_elixir_until = 0
	farm.meta.active_recipe = ""
	farm._refresh_hud()
	var farm_buffs = panel.find_child("FarmBuffsLabel",
		true, false) if panel else null
	check("farm panel shows buff on you with effect",
		farm_buffs != null
		and "Basic Meal" in farm_buffs.text
		and "+8% damage" in farm_buffs.text,
		farm_buffs.text if farm_buffs else "none")
	var farm_cal = panel.find_child("FarmCalendarLabel",
		true, false) if panel else null
	check("farm panel calendar mail line",
		farm_cal != null and "Mail " in farm_cal.text
		and "Day " in farm_cal.text,
		farm_cal.text if farm_cal else "none")
	farm.queue_free()
	await process_frame

	# Live hub: Play/Classes top, farm panel bottom right.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	var vp: Vector2 = hub.get_viewport_rect().size
	var primary = hub.get_node_or_null("HubPrimaryButtons")
	var primaries: Array = []
	for b in primary.get_children():
		primaries.append(b.text)
	check("hub play classes stay up top only",
		primaries == ["Play", "Classes"], primaries)
	var hub_panel = hub.find_child("HubFarmPanel",
		true, false)
	check("hub farm panel exists bottom right",
		hub_panel != null and hub_panel.anchor_left == 1.0
		and hub_panel.anchor_top == 1.0
		and hub_panel.anchor_right == 1.0
		and hub_panel.anchor_bottom == 1.0,
		hub_panel)
	var prect: Rect2 = hub_panel.get_global_rect() \
		if hub_panel else Rect2()
	check("hub farm panel justified bottom right edge",
		prect.end.x == vp.x and prect.end.y <= vp.y
		and prect.end.y >= vp.y - 20
		and prect.position.y > vp.y * 0.5,
		[prect, vp])
	var farm_b = hub_panel.find_child("FarmPanelButton",
		true, false) if hub_panel else null
	check("farm button inside hub farm panel",
		farm_b != null and farm_b.text == "Farm",
		farm_b.text if farm_b else "none")
	hub._meta.active_food = "basic"
	hub._meta.active_food_until = now + 1500
	hub._meta.active_food_death_only = false
	hub._meta.active_elixir_until = now + 900
	hub._meta.active_elixir_death_only = false
	hub._meta.active_recipe = ""
	hub._refresh_farm_panel()
	var hub_buffs = hub_panel.find_child("FarmBuffsLabel",
		true, false) if hub_panel else null
	check("hub farm panel live buffs on you",
		hub_buffs != null
		and "Basic Meal" in hub_buffs.text
		and "Battle Elixir" in hub_buffs.text,
		hub_buffs.text if hub_buffs else "none")
	var hub_cal = hub_panel.find_child("FarmCalendarLabel",
		true, false) if hub_panel else null
	check("hub farm panel live calendar mail",
		hub_cal != null and "Day " in hub_cal.text
		and "Mail " in hub_cal.text,
		hub_cal.text if hub_cal else "none")
	# Live tick: clearing buffs updates the panel.
	hub._meta.active_food = ""
	hub._meta.active_elixir_until = 0
	hub._process(1.0)
	check("hub farm panel ticks live to no buffs",
		hub_buffs != null
		and hub_buffs.text == "No battle buffs on you.",
		hub_buffs.text if hub_buffs else "none")

	print("FARM STATUS PANEL ", passes, " PASS ",
		failures, " FAIL")
	quit(1 if failures else 0)
