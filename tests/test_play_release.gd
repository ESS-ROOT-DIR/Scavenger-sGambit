extends SceneTree
## Play Store release path pin. The AAB preset, signing hygiene,
## exclusions, and CI workflow must stay release-shaped; a silent
## drift back to debug-APK-only is the diagnostic P0 returning.
## Run: godot --headless --fixed-fps 60 -s tests/test_play_release.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var release_at := presets.find('name="Android Release"')
	check("android release preset exists", release_at >= 0)
	var release := presets.substr(release_at) if release_at >= 0 else ""
	check("release is gradle aab signed",
		"gradle_build/use_gradle_build=true" in release
		and "gradle_build/export_format=1" in release
		and "package/signed=true" in release
		and release.find(".aab") >= 0)
	check("release target sdk 36 min 24",
		'gradle_build/target_sdk="36"' in release
		and 'gradle_build/min_sdk="24"' in release)
	check("release arm64 only package id",
		"architectures/arm64-v8a=true" in release
		and "architectures/armeabi-v7a=false" in release
		and 'package/unique_name="com.essrootdir.scavengersgambit"' in release)
	check("release excludes tests docs dev index",
		"tests/*" in release and "docs/*" in release
		and "addons/dev_tools/*" in release
		and "INDEX.json" in release)
	check("no keystore secret in presets",
		'keystore/release=""' in release
		and 'keystore/release_password=""' in release)
	check("release permissions vibrate no internet",
		"permissions/vibrate=true" in release
		and "permissions/internet=false" in release)
	check("launcher icon 512 exists",
		FileAccess.file_exists("res://assets/icon_512.png")
		and "assets/icon_512.png" in release)
	var project := FileAccess.get_file_as_string("res://project.godot")
	check("boot splash and version set",
		"boot_splash/image=" in project
		and 'config/version="' in project)
	var gitignore := FileAccess.get_file_as_string("res://.gitignore")
	check("gitignore blocks signing secrets",
		"*.keystore" in gitignore and "*.jks" in gitignore)
	var workflow := FileAccess.get_file_as_string(
		"res://.github/workflows/release.yml")
	check("ci release workflow secrets gated",
		"workflow_dispatch" in workflow
		and "ANDROID_KEYSTORE_BASE64" in workflow
		and "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" in workflow
		and "--export-release" in workflow)
	check("play store runbook exists",
		FileAccess.file_exists("res://docs/PLAY_STORE.md"))
	# Round eight: the template install flag only works
	# riding an export; standalone it installs nothing
	# and the old grep step would fail the first CI run.
	check("template install rides export not standalone",
		"--install-android-build-template --export-release" in workflow
		and "--install-android-build-template --quit" not in workflow
		and "android_source.zip config.gradle" in workflow)
	check("ci installs template ndk and verifies aab",
		"ndk;29.0.14206865" in workflow
		and "Verify AAB contents" in workflow
		and "lib/arm64-v8a/" in workflow)
	var listing := FileAccess.get_file_as_string(
		"res://docs/PLAY_LISTING.md")
	check("listing copy honest v1",
		"Race rivals, farm the wilds, keep your relics." in listing
		and "No account. No ads. No purchases. No internet." in listing
		and "docs/play_listing/" in listing)
	var shots := ["01_hub.png", "02_farm.png", "03_match.png",
		"04_landmark.png", "05_relic_draft.png", "06_creator.png"]
	var shots_ok := true
	for shot in shots:
		var path: String = "res://docs/play_listing/" + str(shot)
		if not FileAccess.file_exists(path):
			shots_ok = false
			break
		var img := Image.load_from_file(
			ProjectSettings.globalize_path(path))
		if img == null or img.get_width() < 1280 \
				or img.get_width() <= img.get_height():
			shots_ok = false
			break
	check("listing screenshots six landscape", shots_ok)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
