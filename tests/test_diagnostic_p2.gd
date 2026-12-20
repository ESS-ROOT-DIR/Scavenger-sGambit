extends SceneTree
## Diagnostic P2 2026-12-18: menu music loops, SG_Endless
## wired, rain/thunder on the SFX bus, atomic save,
## weekly reset not load-only, relic level behavior
## scoped to the kept relic, INDEX_HUMAN current.
## Run: godot --headless -s tests/test_diagnostic_p2.gd
const MusicLoop := preload("res://addons/music_loop/music_loop.gd")
const Meta := preload("res://game/meta.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const CooldownConfig := preload("res://game/cooldown_config.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Music loop: player looped on Music bus, cached import
	# untouched so looping cannot leak into rain.
	var host := Node.new()
	root.add_child(host)
	var player := MusicLoop.make(host,
		"res://assets/audio/SG_Home.mp3", "Music", false)
	check("menu music looped on music bus",
		player.bus == "Music" and player.stream is AudioStreamMP3
		and (player.stream as AudioStreamMP3).loop)
	var cached: AudioStream = load("res://assets/audio/SG_Home.mp3")
	check("cached import not mutated",
		cached is AudioStreamMP3
		and not (cached as AudioStreamMP3).loop)
	# Endless track swaps in; missing file keeps old track.
	check("endless track swaps in",
		MusicLoop.set_track(player,
			"res://assets/audio/SG_Endless.mp3", false)
		and str(player.get_meta("music_path")).ends_with(
			"SG_Endless.mp3"))
	var before: AudioStream = player.stream
	check("missing track keeps old stream",
		not MusicLoop.set_track(player,
			"res://assets/audio/SG_Nope.mp3", false)
		and player.stream == before)
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main endless music wired beep safe",
		"SG_Endless.mp3" in main_text
		and "_audio.stream = stream" not in main_text)
	for scene in ["title", "hub", "matches"]:
		var text := FileAccess.get_file_as_string(
			"res://game/" + scene + ".gd")
		check(scene + " music loops via toolkit",
			"MusicLoop.make" in text)
	# Rain/thunder on SFX bus, volume not baked twice.
	var farm = load("res://game/farm.tscn").instantiate()
	farm._build_weather_sfx()
	check("rain thunder on sfx bus unity base",
		farm._rain_sfx.bus == "SFX"
		and farm._rain_sfx_b.bus == "SFX"
		and farm._thunder_sfx.bus == "SFX"
		and farm._rain_base_db == 0.0,
		[farm._rain_sfx.bus, farm._thunder_sfx.bus,
			farm._rain_base_db])
	farm.free()
	# Atomic save: meta + bak parse, no tmp left behind.
	var meta = Meta.new()
	meta.shards = 123
	meta.save_meta()
	meta.shards = 124
	meta.save_meta()
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(Meta.PATH))
	var bak: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(Meta.PATH + ".bak"))
	# Previous-good rotation (round 21), not a mirror:
	# bak holds the save before latest.
	check("meta save atomic with bak previous good",
		parsed is Dictionary and int(parsed["shards"]) == 124
		and bak is Dictionary and int(bak["shards"]) == 123
		and not FileAccess.file_exists(Meta.PATH + ".tmp")
		and not FileAccess.file_exists(Meta.PATH + ".bak.tmp"))
	var cfg = CooldownConfig.new()
	check("cooldown save atomic",
		cfg.save("user://cooldown_pin.json")
		and FileAccess.file_exists("user://cooldown_pin.json")
		and not FileAccess.file_exists(
			"user://cooldown_pin.json.tmp"))
	# Weekly reset not load-only: boundary check fires
	# once, idempotent after, earn in new week survives.
	var now := int(Time.get_unix_time_from_system())
	meta.season_week = SeasonClock.progress_key(
		now - SeasonClock.WEEK_SEC)
	meta.shards = 500
	meta.weekly_friend = {"week": "old", "name": "Iris"}
	check("weekly boundary resets once",
		meta.apply_weekly_season(now) and meta.shards == 0
		and meta.weekly_friend.is_empty()
		and meta.season_week == SeasonClock.progress_key(now))
	check("weekly check idempotent same week",
		not meta.apply_weekly_season(now))
	meta.season_week = SeasonClock.progress_key(
		now - SeasonClock.WEEK_SEC)
	meta.shards = 500
	meta.earn(7)
	check("earn across boundary keeps new shards",
		meta.shards == 7, meta.shards)
	# Relic level behavior scoped to the kept relic only.
	var main: Node = load("res://game/main.tscn").instantiate()
	main._meta = Meta.new()
	main._class_id = "shield"
	main._meta.kept_relics_by_class = {
		"shield": {"id": "glass_cannon", "level": 5}}
	main._run_relics = ["glass_cannon", "auto_nova",
		"orbiting_blades", "static_core"]
	check("kept relic behavior full for itself",
		float(main._relic_behavior("glass_cannon")["proc_mult"]) == 2.0
		and int(main._relic_behavior("glass_cannon")["extra_targets"]) == 2)
	check("behavior does not leak to other relics",
		float(main._relic_behavior("auto_nova")["proc_mult"]) == 1.0
		and int(main._relic_behavior("orbiting_blades")["extra_blades"]) == 0
		and int(main._relic_behavior("static_core")["extra_targets"]) == 0
		and float(main._relic_behavior()["proc_mult"]) == 1.0)
	main.free()
	# INDEX_HUMAN current rulings, stale claims gone.
	var human := FileAccess.get_file_as_string(
		"res://docs/INDEX_HUMAN.md")
	check("index human current rulings",
		"labels at the ends only" in human
		and "3/5/7/9" in human
		and "four acts at 4:30" in human
		and "30 in the pool" in human
		and "Pellet Maze" in human
		and "Artemis starts with her stone" in human
		and "retain exactly" in human)
	check("index human stale claims gone",
		"seven rival" not in human
		and "16 in the pool" not in human
		and "8 flagship" not in human
		and "fists only" not in human
		and "Trust this page" not in human)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
