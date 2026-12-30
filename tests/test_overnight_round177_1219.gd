extends SceneTree
## Round177 alignment slice17: duplicate invented
## tools audio, companions, farm_status_panel
## synced byte-identical. Shipped bus routing,
## volumes, companion numbers and seeded kinds,
## and farm panel geometry exact through named
## adapters outside the synced files. Audio is
## inaudible here: routing, selection, and
## volumes proved by state; ear verdict is
## Micheal's. No ducking exists shipped.
var AudioMgr: Variant = load(
	"res://addons/audio/audio_manager.gd")
var SoundBank: Variant = load(
	"res://addons/audio/sound_bank.gd")
var AudioAdapter: Variant = load(
	"res://game/audio_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/audio_adapter.gd") else null
var CompKit: Variant = load(
	"res://addons/companions/companions.gd")
var Comp: Variant = load(
	"res://game/companions_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/companions_adapter.gd") else CompKit
var PanelKit: Variant = load(
	"res://addons/farm_status_panel/farm_status_panel.gd")
var FarmPanel: Variant = load(
	"res://game/farm_status_panel_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/farm_status_panel_adapter.gd") \
	else PanelKit

var passes := 0
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001

func _has_prop(obj: Object, prop: String) -> bool:
	for p in obj.get_property_list():
		if str(p.get("name", "")) == prop:
			return true
	return false

func _initialize() -> void:
	# Audio shipped routing through the adapter.
	load("res://addons/save/settings.gd").ensure_buses()
	var audio: Node
	if AudioAdapter != null:
		audio = AudioAdapter.make(root)
	else:
		audio = AudioMgr.new()
		var bank0: Resource = SoundBank.new()
		bank0.make_placeholders()
		bank0.load_from_folder("res://data/sfx")
		audio.bank = bank0
		root.add_child(audio)
	await process_frame
	check("audio pools 16 sfx 8 spatial",
		audio._players.size() == 16
		and audio._spatial.size() == 8)
	var buses_ok: bool = audio._music.bus == "Music"
	for p in audio._players:
		buses_ok = buses_ok and p.bus == "SFX"
	for p in audio._spatial:
		buses_ok = buses_ok and p.bus == "SFX"
	check("audio buses SFX pools, Music player",
		buses_ok, audio._music.bus)
	check("spatial gradient 35 and 4 exact",
		_near(audio._spatial[0].max_distance, 35.0)
		and _near(audio._spatial[0].unit_size, 4.0),
		[audio._spatial[0].max_distance,
			audio._spatial[0].unit_size])
	var ids: Array = audio.bank.sounds.keys()
	check("bank 18 ids incl gem and coin",
		ids.size() == 18 and "gem_pickup" in ids
		and "coin_caught" in ids
		and "pickup" in ids, ids)
	audio.play("no_such_sound")
	check("unknown id is silence, no crash",
		audio.active_players() == 0)
	audio.set_sfx_volume(0.5)
	check("sfx volume law linear to db",
		_near(audio._players[0].volume_db,
			linear_to_db(0.5))
		and _near(audio._spatial[0].volume_db,
			linear_to_db(0.5)),
		audio._players[0].volume_db)
	audio.set_sfx_volume(2.0)
	check("sfx volume clamps at one",
		_near(audio._players[0].volume_db, 0.0))
	# Catalog audio guards.
	check("clean_bus falls back to Master",
		AudioMgr.has_method("clean_bus")
		and AudioMgr.clean_bus("") == "Master"
		and AudioMgr.clean_bus("Nope") == "Master"
		and AudioMgr.clean_bus("SFX") == "SFX")
	check("clean_spatial junk reads fallback",
		AudioMgr.has_method("clean_spatial")
		and _near(AudioMgr.clean_spatial(NAN, 30.0), 30.0)
		and _near(AudioMgr.clean_spatial(0.0, 30.0), 30.0)
		and _near(AudioMgr.clean_spatial(35.0, 30.0), 35.0))
	var empty_ok := false
	if AudioAdapter != null:
		var bare: Node = AudioMgr.new()
		bare.sfx_count = 0
		bare.spatial_count = 0
		bare.bank = audio.bank
		root.add_child(bare)
		await process_frame
		bare.play("pickup")
		bare.play_at("pickup", Vector3.ZERO)
		bare.stop_music()
		empty_ok = bare.active_players() == 0
		bare.queue_free()
	check("empty pools and pre-ready guards inert",
		empty_ok)
	# Companions shipped numbers and seeded kinds.
	check("companion numbers exact",
		_near(Comp.TALK_COOLDOWN, 30.0)
		and _near(Comp.ORBY_SHOT_PERIOD, 0.8)
		and _near(Comp.PET_STUN, 2.0)
		and _near(Comp.PET_ICD, 10.0)
		and _near(Comp.SPRITE_HEAL_FRAC, 0.05)
		and _near(Comp.SPRITE_BUBBLE_FRAC, 0.10)
		and _near(Comp.SPRITE_SHIELD_CAP_FRAC, 0.20)
		and _near(Comp.SPRITE_CD, 10.0)
		and _near(Comp.WISP_ALPHA, 0.45))
	check("kinds and cards exact",
		Comp.KINDS == ["orby", "pet", "sprite"]
		and str(Comp.CARDS["orby"]["title"]) == "Orby"
		and str(Comp.CARDS["pet"]["title"]) == "Pip"
		and str(Comp.CARDS["sprite"]["title"]) == "Wisp"
		and str(Comp.CARDS["pet"]["role"]) == "Guard"
		and str(Comp.CARDS["sprite"]["role"]) == "Mend")
	var roster: Array = []
	for i in 9:
		roster.append(Comp.rival_companion_kind(
			3, false, 42 + i * 131))
	check("seeded nightmare roster exact",
		roster == ["sprite", "orby", "sprite",
			"sprite", "pet", "pet", "orby",
			"sprite", "pet"], roster)
	check("rival gate and nemesis always",
		Comp.rival_companion_kind(0, false, 42) == ""
		and Comp.rival_companion_kind(2, false, 42) == ""
		and Comp.rival_companion_kind(0, true, 42)
			== Comp.rival_companion_kind(3, false, 42))
	check("only orby deals damage",
		Comp.deals_damage("orby")
		and not Comp.deals_damage("pet")
		and not Comp.deals_damage("sprite")
		and Comp.valid_kind("junk") == "orby")
	check("line and chirp seeded exact",
		Comp.line("orby", "danger", 0) == "Beep?!"
		and Comp.line("orby", "nope", 0) == ""
		and float(Comp.chirp("pet", "danger")[0][0]) < 300.0
		and float(Comp.chirp("sprite", "act")[0][0]) > 2000.0)
	var ex: Dictionary = Comp.expression("orby", "kill")
	check("expression kill row exact",
		_near(float(ex["lid"]), -0.15)
		and _near(float(ex["pupil"]), 1.45)
		and _near(float(ex["bubble"]), 1.25)
		and _near(float(Comp.expression(
			"pet", "kill")["pupil"]), 1.0), ex)
	check("follow offsets exact",
		Comp.follow_offset("pet", 0.0,
			Vector3.RIGHT, Vector3.BACK)
			== Vector3(1.0, 0.29, 0.5)
		and Comp.follow_offset("sprite", 0.0,
			Vector3.RIGHT, Vector3.BACK)
			== Vector3(0.95, 1.45, 0.0)
		and Comp.follow_offset("orby", 0.0,
			Vector3.RIGHT, Vector3.BACK)
			== Vector3(0.9, 2.1, 0.4))
	var step: Dictionary = Comp.pet_step(
		Vector3.ZERO, Vector3(3, 0, 0), 0.0, 0.016, 0.0)
	var snap: Dictionary = Comp.pet_step(
		Vector3.ZERO, Vector3(50, 0, 0), 1.0, 0.016, 0.0)
	check("pet step chase and snap exact",
		absf(step["pos"].x - 0.099) < 0.001
		and _near(step["pos"].y, 0.29)
		and absf(float(step["speed_frac"]) - 0.6875) < 0.001
		and snap["pos"] == Vector3(50, 1.29, 0),
		[step, snap])
	check("blink positive time exact",
		_near(Comp.blink_amount(0.0), 0.0)
		and _near(Comp.blink_amount(0.07), 1.0)
		and _near(Comp.blink_amount(1.5), 0.0)
		and _near(Comp.blink_amount(3.12), 0.7))
	# Catalog companion guards.
	var ckit: Object = CompKit.new()
	check("catalog companions instance defaults",
		_has_prop(ckit, "pet_stun")
		and _near(float(ckit.get("pet_stun")), 2.0)
		and _near(float(ckit.get("sprite_cd")), 10.0)
		and ckit.get("kinds") == ["orby", "pet", "sprite"])
	check("padded kind and event normalize",
		Comp.valid_kind(" PET ") == "pet"
		and Comp.line("orby", " DANGER ", 0) == "Beep?!")
	var ex2: Dictionary = Comp.expression("orby", "kill")
	var writable := not ex2.is_read_only()
	if writable:
		ex2["pupil"] = 99.0
	check("expression copy does not leak",
		writable and _near(float(Comp.expression(
			"orby", "kill")["pupil"]), 1.45))
	# Farm panel shipped geometry and message law.
	var host := Control.new()
	host.size = Vector2(1600, 720)
	root.add_child(host)
	var data := {
		"name": "Homestead Farm",
		"calendar": "Spring Day 12 Morning Clear Mail 2",
		"buffs": ["Basic Meal +8% damage 25m left"],
	}
	var farm_refs: Dictionary = FarmPanel.build_farm(
		host, func() -> void: pass)
	farm_refs["message"].text = "Buffs on you."
	FarmPanel.update(farm_refs, data)
	await process_frame
	var fp: Control = farm_refs["panel"]
	check("farm panel geometry and name exact",
		fp.name == "FarmStatusPanel"
		and _near(fp.offset_left, 12.0)
		and _near(fp.offset_top, 12.0)
		and _near(fp.offset_right, 356.0)
		and _near(fp.size.x, 344.0),
		[fp.name, fp.offset_right, fp.size])
	check("farm message survives update",
		farm_refs["message"].text == "Buffs on you.",
		farm_refs["message"].text)
	check("farm title calendar buffs exact",
		farm_refs["title"].text == "🌾 Homestead Farm"
		and farm_refs["calendar"].text
			== "Spring Day 12 Morning Clear Mail 2"
		and farm_refs["buffs"].text
			== "Basic Meal +8% damage 25m left"
		and farm_refs["button"].text == "⌂ Home")
	var hub_refs: Dictionary = FarmPanel.build_hub(
		host, func() -> void: pass,
		func(_n: String) -> void: pass)
	FarmPanel.update(hub_refs, {"name": "Homestead Farm",
		"calendar": "Spring", "buffs": []})
	await process_frame
	var hp: Control = hub_refs["panel"]
	check("hub panel geometry and name exact",
		hp.name == "HubFarmPanel"
		and _near(hp.offset_left, -372.0)
		and _near(hp.offset_right, 0.0)
		and _near(hp.offset_top, -16.0)
		and hub_refs["button"].text == "Farm",
		[hp.name, hp.offset_left])
	check("empty buffs read plain sage line",
		hub_refs["buffs"].text
			== "No battle buffs on you.",
		hub_refs["buffs"].text)
	check("shipped child names preserved",
		farm_refs["title"].name == "FarmPanelTitle"
		and farm_refs["button"].name == "FarmPanelButton"
		and farm_refs["calendar"].name
			== "FarmCalendarLabel"
		and farm_refs["buffs"].name == "FarmBuffsLabel"
		and farm_refs["message"].name
			== "FarmMessageLabel"
		and hub_refs["edit_button"].name
			== "FarmNameEditButton")
	# Catalog panel guards.
	var pkit: Object = PanelKit.new()
	check("catalog panel instance defaults",
		_has_prop(pkit, "corner_width")
		and _near(float(pkit.get("corner_width")), 356.0)
		and _near(float(pkit.get("hub_width")), 372.0)
		and str(pkit.get("title_text"))
			== "🌾 Homestead Farm")
	var junk_ok := false
	if FarmPanel != PanelKit:
		junk_ok = FarmPanel.build_farm(null,
			Callable()).is_empty()
		FarmPanel.update({}, {"buffs": "junk"})
		FarmPanel.update(farm_refs, {"buffs": "junk"})
		junk_ok = junk_ok and farm_refs["buffs"].text \
			== "No battle buffs on you."
	check("panel junk parent and data inert", junk_ok)
	# Shells and manifest.
	for addon in ["audio", "companions",
			"farm_status_panel"]:
		check(addon + " plugin shell present",
			FileAccess.file_exists(
				"res://addons/" + addon + "/plugin.cfg")
			and FileAccess.file_exists(
				"res://addons/" + addon + "/plugin.gd"))
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var addons: Dictionary = manifest.get("addons", {})
	for addon in ["audio", "companions",
			"farm_status_panel"]:
		var row: Dictionary = addons.get(addon, {})
		check(addon + " manifest identical, adapter named",
			str(row.get("status", "")) == "identical"
			and str(row.get("reason", "")).length() > 20,
			row)
	print("round177: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
