extends SceneTree
## Hub profile panel pins: no Settings button, no portrait row,
## Google Play placeholder slot, shards/prestige/season readable.
var pass_count := 0
var fail_count := 0

func check(cond: bool, name: String) -> void:
	if cond:
		pass_count += 1
		print("PASS ", name)
	else:
		fail_count += 1
		print("FAIL ", name)

func _init() -> void:
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame

	var buttons: Array = []
	for b in hub.find_children("*", "Button", true, false):
		buttons.append(b.text)
	check(not buttons.has("Settings"), "no Settings button on hub")
	check(buttons == ["Play Matches", "Homestead Farm", "Gem Store",
		"Your Scavenger", "Back to Main Menu"], "hub buttons exact five")
	check(hub.get_node_or_null("RivalPanels") == null,
		"class portrait row gone")

	# Buttons small, bottom-justified, clear of the logo (Micheal
	# screenshot: too big, must fit left of Scavenger's Gambit).
	var box = hub.get_node_or_null("HubButtons")
	check(box != null and box.anchor_top == 1.0
		and box.anchor_bottom == 1.0, "buttons anchored bottom")
	var vp: Vector2 = hub.get_viewport_rect().size
	var rect: Rect2 = box.get_global_rect()
	check(rect.end.y >= vp.y - 30 and rect.end.y <= vp.y,
		"buttons justified to bottom edge")
	check(rect.position.x == 0 and rect.end.x == 250,
		"buttons left justified to screen edge, clear of logo")
	var exact := true
	for b in hub.find_children("*", "Button", true, false):
		if b.custom_minimum_size != Vector2(250, 42) \
				or b.size != Vector2(250, 42) \
				or b.alignment != HORIZONTAL_ALIGNMENT_LEFT:
			exact = false
	check(exact, "buttons exactly 250x42, text left justified")

	var panel = hub.get_node_or_null("ProfilePanel")
	check(panel != null, "profile panel exists")
	var pname = hub.find_child("ProfileName", true, false)
	check(pname != null and pname.text == "Guest Scavenger",
		"guest profile name placeholder")
	var pstate = hub.find_child("ProfileSignIn", true, false)
	check(pstate != null and pstate.text.contains("Google Play")
		and pstate.text.contains("Not signed in"),
		"google play sign-in state placeholder")
	var avatar = hub.find_child("ProfileAvatar", true, false)
	check(avatar != null and avatar.texture != null, "avatar slot filled")
	var shards = hub.find_child("ShardCount", true, false)
	check(shards != null and shards.text.is_valid_int(), "shard count shown")
	var prestige = hub.find_child("PrestigeLabel", true, false)
	check(prestige != null and prestige.text.begins_with("Prestige"),
		"prestige shown")
	var season = hub.find_child("SeasonLabel", true, false)
	check(season != null and season.text.contains("·"), "season shown")
	var featured = hub.find_child("FeaturedLabel", true, false)
	check(featured != null and featured.text.contains("featured"),
		"featured act shown")

	# Google Play hook actually swaps the slot (positive control).
	hub.set_google_play_profile("Micheal", true)
	check(pname.text == "Micheal", "hook sets display name")
	check(pstate.text.contains("Signed in")
		and not pstate.text.contains("Not"), "hook sets signed-in state")
	hub.set_google_play_profile("", false)
	check(pname.text == "Guest Scavenger", "hook restores guest")

	print("HUB PROFILE ", pass_count, " PASS ", fail_count, " FAIL")
	quit(1 if fail_count > 0 else 0)
