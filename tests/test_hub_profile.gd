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
	# Your Scavenger is literally the pencil by the
	# creator face (Micheal 2026-12-20 03:46), and
	# portrait plus pencil also live inside the
	# homestead panel (04:12).
	check(buttons == ["✎", "Play", "Classes",
		"🔒 Rivals" if hub._meta.prestige_tier() <= 0 else "⚔ Rivals",
		"📜 Quests", "Gem Store",
		"Back to Main Menu", "✎", "Save", "✎",
		"Farm"],
		"hub buttons exact, no Your Scavenger button")
	var farm_panel = hub.find_child("HubFarmPanel", true, false)
	var pencil = hub.find_child("ProfileEditButton", true, false)
	var face = hub.find_child("ProfileFace", true, false)
	check(farm_panel != null and pencil != null
		and face != null
		and absf(pencil.get_global_rect().position.x
			- face.get_global_rect().end.x) <= 24.0,
		"pencil beside creator face, Farm panel stays")
	check(hub.get_node_or_null("RivalPanels") == null,
		"class portrait row gone")

	# Primary Play/Classes top-right, same box; Farm in its
	# live bottom-right panel; secondary
	# actions bottom-left clear of the logo (Micheal screenshot).
	var primary_box = hub.get_node_or_null("HubPrimaryButtons")
	var box = hub.get_node_or_null("HubButtons")
	var vp: Vector2 = hub.get_viewport_rect().size
	var prect: Rect2 = primary_box.get_global_rect()
	check(primary_box != null and primary_box.anchor_left == 1.0
		and primary_box.anchor_top == 0.0
		and prect.position.y == 20 and prect.end.x == vp.x,
		"primary buttons top-right justified")
	check(box != null and box.anchor_top == 1.0
		and box.anchor_bottom == 1.0, "secondary anchored bottom")
	var rect: Rect2 = box.get_global_rect()
	check(rect.end.y >= vp.y - 30 and rect.end.y <= vp.y,
		"secondary justified to bottom edge")
	check(rect.position.x == 0 and rect.end.x == 250,
		"secondary left justified, clear of logo")
	var exact := true
	for b in hub.find_children("*", "Button", true, false):
		if b.text == "Farm":
			if b.custom_minimum_size.y != 48 \
					or b.alignment != HORIZONTAL_ALIGNMENT_LEFT:
				exact = false
		elif b.text in ["✎", "Save"]:
			pass
		elif b.custom_minimum_size != Vector2(250, 56 if b.text in ["Play", "Classes", "🔒 Rivals", "⚔ Rivals"] else 48) \
				or b.size != Vector2(250, 56 if b.text in ["Play", "Classes", "🔒 Rivals", "⚔ Rivals"] else 48) \
				or b.alignment != HORIZONTAL_ALIGNMENT_LEFT:
			exact = false
	check(exact, "primary three same 250x56, secondary 250x48, Farm panel button")

	var panel = hub.get_node_or_null("ProfilePanel")
	check(panel != null, "profile panel exists")
	var pname = hub.find_child("ProfileName", true, false)
	check(pname != null and pname.text == "Guest Scavenger",
		"guest profile name placeholder")
	var pstate = hub.find_child("ProfileSignIn", true, false)
	check(pstate != null and "Google Play" in pstate.text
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
