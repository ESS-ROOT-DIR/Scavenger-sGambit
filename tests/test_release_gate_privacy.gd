extends SceneTree
## Release gate + privacy/data-safety pin. A release build
## must not show placeholder purchase/ad/sign-in UI for
## services that do not exist; debug builds keep every
## surface. Data-safety answers derive from the wired flags
## so the Play form cannot drift from the build.
## Run: godot --headless --fixed-fps 60 -s tests/test_release_gate_privacy.gd

const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Nothing is wired yet; that is the whole premise.
	check("no service wired yet",
		not ReleaseGate.BILLING_WIRED
		and not ReleaseGate.ADS_WIRED
		and not ReleaseGate.SIGN_IN_WIRED)
	# Debug/editor (Micheal's phone, the pins): all visible.
	check("debug build shows cash store",
		ReleaseGate.cash_store_visible(false))
	check("debug build shows ad rewards",
		ReleaseGate.ad_rewards_visible(false))
	check("debug profile keeps google play line",
		ReleaseGate.profile_state_text(false, false,
			false,
			"Local scavenger · progress stays on this device",
			"Google Play · Signed in",
			"Google Play · Not signed in") \
			== "Google Play · Not signed in")
	# Release build: unwired surfaces hidden, honestly.
	check("release build hides cash store",
		not ReleaseGate.cash_store_visible(true))
	check("release build hides ad rewards",
		not ReleaseGate.ad_rewards_visible(true))
	check("release profile says local progress",
		ReleaseGate.profile_state_text(false, true,
			false,
			"Local scavenger · progress stays on this device",
			"Google Play · Signed in",
			"Google Play · Not signed in") \
			== "Local scavenger · progress stays on this device")
	# Positive controls: wiring a service shows its surface
	# again, and Remove Ads entitlement keeps the real
	# no-ad claim visible in release.
	check("wired billing shows cash store in release",
		ReleaseGate.cash_store_visible(true, true))
	check("wired ads show rewards in release",
		ReleaseGate.ad_rewards_visible(true, false, true))
	check("remove ads keeps rewards visible in release",
		ReleaseGate.ad_rewards_visible(true, true))
	check("wired play games restores sign-in line",
		ReleaseGate.profile_state_text(true, true, true,
			"Local scavenger · progress stays on this device",
			"Google Play · Signed in",
			"Google Play · Not signed in") \
			== "Google Play · Signed in")
	# Data safety: today nothing collected/shared, local only.
	var safety: Dictionary = ReleaseGate.data_safety()
	check("data safety collects and shares nothing",
		not bool(safety["collects_data"])
		and not bool(safety["shares_data"])
		and not bool(safety["account_required"])
		and not bool(safety["internet_required"])
		and not bool(safety["ads"])
		and not bool(safety["in_app_purchases"])
		and bool(safety["local_save_only"])
		and bool(safety["data_deleted_on_uninstall"]), safety)
	# Positive control: wiring flips the derived answers.
	var wired: Dictionary = ReleaseGate.data_safety_for(
		true, true, false)
	check("data safety derives from wired flags",
		bool(wired["collects_data"]) and bool(wired["shares_data"])
		and bool(wired["ads"]) and bool(wired["in_app_purchases"])
		and not bool(wired["local_save_only"]), wired)
	# Privacy summary is plain and true.
	check("privacy summary says local only",
		"no account" in ReleaseGate.privacy_summary()
		and "only on this device" in ReleaseGate.privacy_summary()
		and "never sent anywhere" in ReleaseGate.privacy_summary())
	# Settings scene carries the summary where players look.
	var settings = load("res://game/settings.tscn").instantiate()
	root.add_child(settings)
	await process_frame
	await process_frame
	var privacy = settings.find_child("PrivacySummary", true, false)
	check("settings shows privacy summary",
		privacy != null
		and privacy.text == ReleaseGate.privacy_summary())
	settings.queue_free()
	# Text contracts: preset, docs, call sites. A wired flag
	# may never flip while the preset says internet=false.
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	var release := presets.substr(
		presets.find('name="Android Release"'))
	check("unwired flags match internet off preset",
		"permissions/internet=false" in release
		and "permissions/vibrate=true" in release
		and "user_data_backup/allow=false" in release
		and "package/retain_data_on_uninstall=false" in release)
	check("adaptive icon background wired",
		FileAccess.file_exists(
			"res://assets/icon_adaptive_bg.png")
		and "icon_adaptive_bg.png" in release)
	var project := FileAccess.get_file_as_string(
		"res://project.godot")
	check("version name in step project and preset",
		'config/version="0.1.0"' in project
		and 'version/name="0.1.0"' in release)
	check("privacy policy draft and data safety doc exist",
		FileAccess.file_exists("res://docs/PRIVACY_POLICY.md")
		and "Data safety" in FileAccess.get_file_as_string(
			"res://docs/PLAY_STORE.md"))
	var sites_ok := true
	for path in ["res://game/hub.gd", "res://game/farm.gd",
			"res://game/main.gd", "res://game/settings.gd"]:
		sites_ok = sites_ok and "ReleaseGate" in \
			FileAccess.get_file_as_string(path)
	check("release gate wired at hub farm results settings",
		sites_ok)
	# No network/identifier surface in shipped code. Positive
	# control first so a blind scan cannot pass as clean.
	var tokens := ["HTTPRequest", "HTTPClient", "WebSocketPeer",
		"PacketPeerUDP", "OS.get_unique_id", "get_advertising"]
	var control := 0
	for token in tokens:
		if token in "xx HTTPRequest yy":
			control += 1
	var found: Array = []
	for dir_path in ["res://game", "res://addons"]:
		_scan(dir_path, tokens, found)
	check("no network or identifier code shipped",
		control == 1 and found.is_empty(), found)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _scan(dir_path: String, tokens: Array, found: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var path := dir_path + "/" + entry
		if dir.current_is_dir():
			if entry not in [".", "..", "dev_tools"]:
				_scan(path, tokens, found)
		elif entry.ends_with(".gd"):
			var text := FileAccess.get_file_as_string(path)
			for token in tokens:
				if token in text:
					found.append(path + ":" + token)
		entry = dir.get_next()
	dir.list_dir_end()
