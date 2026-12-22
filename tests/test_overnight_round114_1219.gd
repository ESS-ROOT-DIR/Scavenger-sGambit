extends SceneTree
## Round 114: Play About copy reveals no Easter eggs,
## device requirements read from the release preset,
## bundle decided for v1: not sold, hidden in release.
const Gate := preload("res://addons/release_gate/release_gate.gd")
var failures := 0
var passes := 0
func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
func _init() -> void:
	var listing := FileAccess.get_file_as_string(
		"res://docs/PLAY_LISTING.md")
	var player_copy := (listing.split("## Short description")[1]
		.split("## Category")[0]).to_lower()
	for term in ["cartridge", "victrola", "radio", "companion",
			"orby", "wisp", "easter", "eat anytime",
			"eat-anytime", "seed code", "home pc"]:
		check(term not in player_copy,
			"about copy hides " + term)
	check("## Requirements" in listing,
		"requirements section present")
	var preset := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	var release := preset.split('name="Android Release"')[1]
	check('gradle_build/min_sdk="24"' in release
		and "Android 7.0" in listing
		and "API 24" in listing,
		"min sdk 24 claimed true")
	check("architectures/arm64-v8a=true" in release
		and "architectures/armeabi-v7a=false" in release
		and "64-bit" in listing,
		"arm64 only claimed true")
	check("permissions/internet=false" in release
		and "permissions/vibrate=true" in release
		and "No internet" in listing,
		"offline vibrate only claimed true")
	check("landscape" in listing.to_lower(),
		"landscape requirement stated")
	check("unknown until" in listing.to_lower()
		and "download size" in listing.to_lower(),
		"no invented download size")
	var charter := FileAccess.get_file_as_string(
		"res://docs/STORE_CHARTER.md")
	check("decided for v1" in charter.to_lower()
		and "not sold" in charter.to_lower(),
		"bundle decided v1 not sold")
	check("under $8" in charter
		and "no power" in charter.to_lower(),
		"future bundle charter bounds named")
	check(not Gate.BILLING_WIRED and not Gate.ADS_WIRED
		and not Gate.cash_store_visible(true),
		"release hides bundle store")
	var play := FileAccess.get_file_as_string(
		"res://docs/PLAY_STORE.md")
	check("bundle is decided" in play.to_lower()
		and "not sold in v1" in play.to_lower(),
		"play runbook bundle decision aligned")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
