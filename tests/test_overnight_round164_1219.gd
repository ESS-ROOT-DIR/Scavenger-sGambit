extends SceneTree
## Round one hundred sixty-four (Micheal 2026-12-29):
## Scavenger alignment slice four. fat_slider,
## ui_scale, release_gate re-sync byte-identical from
## the clean catalog. Junk guards land; shipped
## defaults, pinned geometry, release hiding law, and
## privacy/terms/contact/summary/profile text stay
## byte-exact in the shipped surfaces (catalog
## genericized the profile line and dropped the
## contact const, so call sites pass the shipped
## texts and title owns the contact).
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")
const UiScaleLeaf := preload(
	"res://addons/ui_scale/ui_scale.gd")
const UiScaleShim := preload(
	"res://addons/ui/ui_scale.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")

const SUMMARY := "Privacy: no account, no ads, " \
	+ "no tracking. Your progress is saved only on this " \
	+ "device and is never sent anywhere. Uninstalling " \
	+ "the game deletes it."
const CONTACT := "littlextra.llc@gmail.com"
const LOCAL_LINE := \
	"Local scavenger · progress stays on this device"
const SIGNED_LINE := "Google Play · Signed in"
const UNSIGNED_LINE := "Google Play · Not signed in"

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

## Typed entry points script-error on junk and abort
## the caller, so junk blocks only run once the sync
## lands Variant params; before that the gate check
## itself is the counted red.
func _takes_variant(script: GDScript,
		method: String) -> bool:
	for m in script.get_script_method_list():
		if m["name"] == method:
			for a in m["args"]:
				if int(a["type"]) != TYPE_NIL:
					return false
			return true
	return false

func _count_class_name(dir_path: String) -> int:
	var found := 0
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return 0
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var path := dir_path + "/" + entry
		if dir.current_is_dir():
			if entry not in [".", "..", "dev_tools"]:
				found += _count_class_name(path)
		elif entry.ends_with(".gd"):
			for line in FileAccess.get_file_as_string(
					path).split("\n"):
				if line.begins_with("class_name UiScale"):
					found += 1
		entry = dir.get_next()
	dir.list_dir_end()
	return found

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# --- fat_slider settled: defaults/geometry ---
	var slider := HSlider.new()
	root.add_child(slider)
	FatSlider.apply(slider)
	check("fat slider default height 56",
		slider.custom_minimum_size.y == 56.0,
		slider.custom_minimum_size.y)
	var track := slider.get_theme_stylebox("slider") \
		as StyleBoxFlat
	check("fat slider default track shipped",
		track != null
		and track.bg_color == Color(0.10, 0.11, 0.15, 0.9)
		and track.corner_radius_top_left == 8
		and track.content_margin_top == 8.0)
	var area := slider.get_theme_stylebox("grabber_area") \
		as StyleBoxFlat
	check("fat slider default area shipped",
		area != null
		and area.bg_color == Color(0.55, 0.62, 0.45, 0.95))
	var grab := slider.get_theme_icon("grabber")
	check("fat slider grabber disc 44",
		grab != null and grab.get_width() == 44
		and grab.get_height() == 44,
		grab.get_size() if grab else "null")
	# ui_kit shape: custom colors land exact.
	var kit_slider := HSlider.new()
	root.add_child(kit_slider)
	FatSlider.apply(kit_slider, 56.0, {
		"fill": Color(0.2, 0.8, 0.8, 1.0),
		"rim": Color(0.3, 0.3, 0.3, 1.0),
		"hot_fill": Color(0.4, 0.9, 0.9, 1.0),
		"hot_rim": Color(0.2, 0.8, 0.8, 1.0),
		"track": Color(0.1, 0.1, 0.2, 1.0),
		"area": Color(0.2, 0.8, 0.8, 1.0),
		"area_hot": Color(0.4, 0.9, 0.9, 1.0),
		"corner": 6})
	var kit_area := kit_slider.get_theme_stylebox(
		"grabber_area") as StyleBoxFlat
	check("fat slider ui_kit opts land exact",
		kit_area != null
		and kit_area.bg_color == Color(0.2, 0.8, 0.8, 1.0)
		and kit_area.corner_radius_top_left == 6)
	# --- ui_scale settled geometry ---
	check("ui_scale factor portrait landscape square",
		UiScaleLeaf.factor(Vector2(1080, 2400)) == 1.0
		and UiScaleLeaf.factor(Vector2(2400, 1080)) == 2.0
		and UiScaleLeaf.factor(Vector2(720, 720)) == 1.0)
	check("ui_scale layout_factor shipped values",
		is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(2400, 1080)), 1.5)
		and is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(1080, 2400)), 1.5)
		and is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(360, 640)), 0.55)
		and is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(4000, 3000)), 1.6))
	check("ui_scale shim geometry identical to leaf",
		UiScaleShim.factor(Vector2(2400, 1080))
			== UiScaleLeaf.factor(Vector2(2400, 1080))
		and UiScaleShim.layout_factor(Vector2(2400, 1080))
			== UiScaleLeaf.layout_factor(
				Vector2(2400, 1080)))
	check("exactly one class_name UiScale",
		_count_class_name("res://addons")
			+ _count_class_name("res://game") == 1)
	# --- release_gate settled law + shipped text ---
	check("release hides unwired, debug shows",
		not ReleaseGate.cash_store_visible(true)
		and ReleaseGate.cash_store_visible(false)
		and not ReleaseGate.ad_rewards_visible(true)
		and ReleaseGate.ad_rewards_visible(true, true)
		and ReleaseGate.ad_rewards_visible(false))
	var safety: Dictionary = ReleaseGate.data_safety()
	check("data safety nothing wired local only",
		not bool(safety["collects_data"])
		and not bool(safety["shares_data"])
		and bool(safety["local_save_only"]))
	var title = load("res://game/title.gd")
	var compliance: Dictionary = title.COMPLIANCE
	check("title privacy text byte shipped",
		str(compliance.get("Privacy", "")) ==
		"Privacy Policy\n\n"
		+ "Scavenger's Gambit collects nothing. There is "
		+ "no account, no advertising, no analytics, and "
		+ "no tracking, and this version does not connect "
		+ "to the internet.\n\nYour progress, settings, "
		+ "and character are saved only on this device, "
		+ "in the app's private storage, and are never "
		+ "sent anywhere. Uninstalling the game deletes "
		+ "that data. Starting a New Game wipes progress "
		+ "back to day one.\n\nIf a future version adds "
		+ "accounts, purchases, ads, or any data "
		+ "collection, this policy will be updated before "
		+ "that version is released.\n\nContact: "
		+ CONTACT)
	check("title terms text byte shipped",
		str(compliance.get("Terms", "")) ==
		"Terms of Use\n\n"
		+ "Scavenger's Gambit is provided as-is for your "
		+ "personal, non-commercial play. Your progress "
		+ "lives on this device; back it up by keeping "
		+ "the app installed, because uninstalling "
		+ "deletes it.\n\nDo not redistribute, sell, or "
		+ "pass off the game, its art, or its music as "
		+ "your own. Purchases you paid for, where "
		+ "offered, are kept through a New Game wipe.\n\n"
		+ "Play fair, be kind to your rivals, and mind "
		+ "the nemesis.")
	var settings = load("res://game/settings.tscn") \
		.instantiate()
	root.add_child(settings)
	await process_frame
	await process_frame
	var privacy = settings.find_child(
		"PrivacySummary", true, false)
	check("settings privacy row byte shipped",
		privacy != null and privacy.text == SUMMARY,
		privacy.text if privacy else "missing")
	settings.queue_free()
	var hub_src := FileAccess.get_file_as_string(
		"res://game/hub.gd")
	check("hub passes shipped profile texts",
		LOCAL_LINE in hub_src and SIGNED_LINE in hub_src
		and UNSIGNED_LINE in hub_src)
	# --- junk: red until the sync lands ---
	check("ui_scale junk size reads portrait",
		UiScaleLeaf.factor(Vector2(INF, 1080)) == 1.0
		and UiScaleLeaf.factor(Vector2(NAN, 1080)) == 1.0
		and UiScaleLeaf.factor(Vector2(0, 1080)) == 1.0
		and UiScaleLeaf.factor(Vector2(-5, -9)) == 1.0)
	check("ui_scale junk tuning reads shipped",
		is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(2400, 1080), NAN), 1.5)
		and is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(NAN, NAN)), 1.0)
		and is_equal_approx(UiScaleLeaf.layout_factor(
			Vector2(INF, INF)), 1.6))
	var fat_variant := _takes_variant(
		FatSlider, "apply")
	check("fat_slider entry takes Variant", fat_variant)
	if fat_variant:
		check("fat_slider junk slider refused",
			Callable(FatSlider, "apply").call( null) == null
			and Callable(FatSlider, "apply").call( "junk") == null
			and Callable(FatSlider, "apply").call( 42) == null)
		var junk_slider := HSlider.new()
		root.add_child(junk_slider)
		Callable(FatSlider, "apply").call( junk_slider, NAN,
			{"grabber": "huge", "corner": INF,
				"fill": "not-a-color"})
		check("fat_slider junk opts read shipped",
			junk_slider.custom_minimum_size.y == 56.0
			and junk_slider.get_theme_icon(
				"grabber").get_width() == 44)
		var str_slider := HSlider.new()
		root.add_child(str_slider)
		Callable(FatSlider, "apply").call( [str_slider], "64",
			{" grabber ": "52"})
		check("fat_slider wrapped/string numerics land",
			str_slider.custom_minimum_size.y == 64.0
			and str_slider.get_theme_icon(
				"grabber").get_width() == 52)
	var gate_variant := _takes_variant(
		ReleaseGate, "cash_store_visible")
	check("release_gate entry takes Variant",
		gate_variant)
	if gate_variant:
		check("release_gate junk flags never wire",
			not Callable(ReleaseGate, "cash_store_visible").call( true, "yes")
			and not Callable(ReleaseGate, "ad_rewards_visible").call( true, 1, "ads")
			and Callable(ReleaseGate, "cash_store_visible").call( "junk"))
		check("release_gate junk profile text shipped",
			Callable(ReleaseGate, "profile_state_text").call( 
				false, true, false, 42, null, true)
				== "Local profile"
					+ " · progress stays on this device"
			and Callable(ReleaseGate, "profile_state_text").call(
				true, false, false, "", ["Wrapped"], "")
				== "Wrapped"
			and Callable(ReleaseGate, "profile_state_text").call(
				true, false, false, "", 42, "")
				== "Online profile · Signed in")
		check("release_gate caller texts land exact",
			Callable(ReleaseGate, "profile_state_text").call( 
				false, true, false,
				LOCAL_LINE, SIGNED_LINE, UNSIGNED_LINE)
				== LOCAL_LINE
			and Callable(ReleaseGate, "profile_state_text").call( 
				true, false, true,
				LOCAL_LINE, SIGNED_LINE, UNSIGNED_LINE)
				== SIGNED_LINE
			and Callable(ReleaseGate, "profile_state_text").call( 
				false, false, false,
				LOCAL_LINE, SIGNED_LINE, UNSIGNED_LINE)
				== UNSIGNED_LINE)
		check("privacy_summary byte shipped unwired",
			Callable(ReleaseGate, "privacy_summary").call() == SUMMARY)
	print("PASSES ", passes)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
