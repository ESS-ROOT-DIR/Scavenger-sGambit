extends SceneTree
## Round176 alignment slice16: duplicate invented
## tools armor_toolkit, music_loop,
## hero_controller_2d synced byte-identical.
## Shipped armor numbers, music selection and
## loop state, and 2D route exact through named
## adapters outside the synced files. Audio is
## inaudible here: loop points, gaps, and track
## selection are proved by timing and state;
## the ear verdict is Micheal's.
var ArmorKit: Variant = load(
	"res://addons/armor_toolkit/armor_toolkit.gd")
var MusicKit: Variant = load(
	"res://addons/music_loop/music_loop.gd")
var Armor: Variant = load(
	"res://game/armor_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/armor_adapter.gd") else ArmorKit
var Music: Variant = load(
	"res://game/music_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/music_adapter.gd") else MusicKit
var Health: Variant = load(
	"res://addons/combat/health.gd")

var passes := 0
var failures := 0

class FakeBag:
	extends RefCounted
	var items := {}
	func count(id: String) -> int:
		return int(items.get(id, 0))
	func remove(id: String, n: int) -> void:
		items[id] = int(items.get(id, 0)) - n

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

func _initialize() -> void:
	# Armor shipped law through the adapter.
	check("worn values 0/2/4/6/8",
		_near(Armor.worn_value(""), 0.0)
		and _near(Armor.worn_value("cloth_armor"), 2.0)
		and _near(Armor.worn_value("leather_armor"), 4.0)
		and _near(Armor.worn_value("iron_armor"), 6.0)
		and _near(Armor.worn_value("mithril_armor"), 8.0))
	check("effective worn replaces base only higher",
		_near(Armor.effective_armor("shield", 0.0, ""), 5.0)
		and _near(Armor.effective_armor(
			"shield", 0.0, "cloth_armor"), 5.0)
		and _near(Armor.effective_armor(
			"mage", 0.0, "cloth_armor"), 2.0)
		and _near(Armor.effective_armor(
			"shield", 1.5, "mithril_armor"), 9.5))
	check("fresh state unworn, monk born leather",
		Armor.fresh_state("mage") == {
			"armor_id": "", "armor_step": 0}
		and Armor.fresh_state("monk") == {
			"armor_id": "leather_armor",
			"armor_step": 2}
		and Armor.next_armor("monk", 2) == "")
	var bag := FakeBag.new()
	bag.items = {"iron_ore": 3, "hide": 1}
	var crafted: Dictionary = Armor.try_craft(
		bag, "shield", 0)
	check("craft spends exact recipe, step walks",
		bool(crafted["crafted"])
		and str(crafted["armor_id"]) == "iron_armor"
		and int(crafted["armor_step"]) == 1
		and bag.items == {"iron_ore": 0, "hide": 0}
		and Armor.next_armor("shield", 1)
			== "mithril_armor")
	var poor := FakeBag.new()
	poor.items = {"mithril": 4}
	check("unaffordable craft spends nothing",
		not bool(Armor.try_craft(
			poor, "shield", 1)["crafted"])
		and poor.items == {"mithril": 4})
	check("blast frac tiers and resist exact",
		_near(Armor.blast_frac(
			"shield", "mithril_armor"), 0.0975)
		and _near(Armor.blast_frac(
			"shield", "mithril_armor", 0.5), 0.04875)
		and _near(Armor.blast_frac("mage", ""), 1.0))
	check("titles and cost text plain",
		Armor.title_of("") == "No armor"
		and Armor.title_of("mithril_armor")
			== "Mithril Armor"
		and Armor.cost_text(
			Armor.costs_for("mithril_armor"))
			== "4 Mithril, 2 Iron Ore, 2 Hide")
	var rng := RandomNumberGenerator.new()
	rng.seed = 176
	check("affix plain below tier3, roll at tier3",
		str(Armor.roll_affix(
			"leather_armor", rng).get(
				"rarity", "")) == "grey"
		and not Armor.roll_affix(
			"iron_armor", rng).is_empty())
	# Shield armor law lives in health, untouched.
	var health: Node = Health.new()
	health.max_health = 100.0
	health.health = 100.0
	health.armor = 8.0
	root.add_child(health)
	var plain_armor: float = health.effective_armor()
	health.set_inherent_bubble("bulwark", 20.0, 0.0)
	health.set_inherent_bubble("wisp", 20.0, 0.0)
	check("any shield +5 flat, pools never stack",
		_near(plain_armor, 8.0)
		and _near(health.effective_armor(), 13.0),
		health.effective_armor())
	health.queue_free()
	var bare: Node = Health.new()
	bare.max_health = 100.0
	bare.health = 100.0
	bare.armor = 100.0
	root.add_child(bare)
	bare.take_hit({"damage": 3.0, "kind": "slash"})
	check("minimum one damage through armor",
		_near(bare.health, 99.0), bare.health)
	bare.queue_free()
	# Catalog form: instance tables, junk inert.
	var kit: Variant = ArmorKit.new()
	if "lines" in kit:
		kit.lines = {"mage": ["cloth_armor"]}
		kit.recipes = {"cloth_armor": {"herb": 6}}
		kit.tier_order = ["cloth_armor"]
		kit.values = {"cloth_armor": 2.0}
		kit.base_armor = {"mage": 1.0}
	check("catalog armor is table-passing instance",
		"lines" in kit
		and kit.next_armor("mage", 0) == "cloth_armor"
		and _near(kit.worn_value("cloth_armor"), 2.0)
		and _near(kit.effective_armor(
			"mage", 0.0, "cloth_armor"), 2.0))
	check("armor junk never crafts free",
		not Armor.can_afford(bag, "no_such_armor")
		and not Armor.can_afford(null, "iron_armor")
		and not bool(Armor.try_craft(
			bag, "shield", "junk")["crafted"]))
	check("armor junk passive and ids inert",
		_near(Armor.effective_armor(
			"shield", -50.0, ""), 5.0)
		and _near(Armor.worn_value(" junk "), 0.0)
		and _near(Armor.effective_armor(
			"shield", NAN, ""), 5.0))
	# Music selection, loop state, gaps by state.
	var host := Node.new()
	root.add_child(host)
	var acts: AudioStreamPlayer = Music.make(host,
		"res://assets/audio/SG_Acts.mp3",
		"Music", false, false)
	check("fight track loaded, breath shape, not started",
		acts != null and acts.stream is AudioStreamMP3
		and not (acts.stream as AudioStreamMP3).loop
		and acts.stream.get_length() > 200.0
		and not acts.playing
		and acts.bus == "Music"
		and str(acts.get_meta("music_path", ""))
			== "res://assets/audio/SG_Acts.mp3"
		and acts.get_meta("music_looped", true) == false)
	var menu: AudioStreamPlayer = Music.make(host,
		"res://assets/audio/SG_Main.mp3")
	check("menu track loops on the stream itself",
		menu != null and menu.stream is AudioStreamMP3
		and (menu.stream as AudioStreamMP3).loop
		and menu.stream.get_length() > 10.0)
	var kept: AudioStream = acts.stream
	check("missing track keeps the old stream",
		not Music.set_track(acts,
			"res://assets/audio/SG_Nope.mp3", false)
		and acts.stream == kept)
	check("endless swap lands, still breath shape",
		Music.set_track(acts,
			"res://assets/audio/SG_Endless.mp3", false)
		and str(acts.get_meta("music_path", ""))
			== "res://assets/audio/SG_Endless.mp3"
		and not (acts.stream as AudioStreamMP3).loop)
	var farm_stream: AudioStream = load(
		"res://assets/audio/SG_Farm.mp3")
	check("farm track present for farm load",
		farm_stream != null
		and farm_stream.get_length() > 10.0)
	var catalog_music: bool = "default_bus" in MusicKit.new()
	var junk_auto: AudioStreamPlayer = Music.make(host,
		"res://assets/audio/SG_Wait.mp3",
		"Music", "yes", true) if catalog_music else null
	check("junk autostart never plays",
		junk_auto != null and not junk_auto.playing)
	var blank_bus: AudioStreamPlayer = Music.make(host,
		"res://assets/audio/SG_Wait.mp3", "", false, true)
	check("blank bus reads shipped Music, none created",
		blank_bus != null and blank_bus.bus == "Music"
		and AudioServer.get_bus_index("") < 0)
	var mkit: Variant = MusicKit.new()
	check("catalog music is instance kit, defaults shipped",
		str(mkit.get("default_bus")) == "Music"
		and str(mkit.get("path_meta")) == "music_path"
		and str(mkit.get("looped_meta")) == "music_looped")
	# Hero 2D known route, before numbers exact.
	var gym: Node = load(
		"res://game/arcade_gym_2d.gd").new()
	root.add_child(gym)
	for i in 30:
		await physics_frame
	gym.input.set_physics_process(false)
	var hero: CharacterBody2D = gym.hero
	check("2d hero settles on gym floor",
		hero.is_on_floor()
		and _near(hero.position.x, 100.0)
		and absf(hero.position.y - 531.9805) < 0.01,
		hero.position)
	hero.move_input = Vector2(1, 0)
	for i in 60:
		await physics_frame
	check("2d run route 60 frames exact",
		absf(hero.position.x - 436.0) < 0.01
		and _near(hero.velocity.x, 360.0),
		hero.position)
	hero.press_jump()
	var peak := hero.position.y
	var air := 0
	for i in 90:
		await physics_frame
		peak = minf(peak, hero.position.y)
		if not hero.is_on_floor():
			air += 1
	check("2d jump peak and airtime exact",
		absf(peak - 398.0215) < 0.01 and air == 40
		and absf(hero.position.x - 976.0004) < 0.01,
		[peak, air, hero.position])
	hero.move_input = Vector2(-1, 0)
	for i in 30:
		await physics_frame
	check("2d back route and facing exact",
		absf(hero.position.x - 898.0004) < 0.01
		and _near(hero.velocity.x, -360.0)
		and _near(hero.facing, -1.0),
		hero.position)
	# Catalog junk guards in the 2D kit.
	var room: Node2D = load(
		"res://addons/hero_controller_2d/room_kit.gd").new()
	root.add_child(room)
	if room.has_method("solid_count"):
		room.build([Rect2(0, 0, 100, 20),
			Rect2(0, 0, 0, 0), "junk",
			Rect2(NAN, 0, 10, 10)])
	check("room skips junk and degenerate rects",
		room.has_method("solid_count")
		and room.solid_count() == 1,
		room.solid_count() if room.has_method(
			"solid_count") else "no solid_count")
	var cam: Camera2D = load(
		"res://addons/hero_controller_2d/camera_2d.gd").new()
	cam.target = hero
	cam.follow_speed = NAN
	root.add_child(cam)
	cam.position = hero.position
	for i in 10:
		await process_frame
	check("camera junk follow never poisons position",
		is_finite(cam.position.x)
		and is_finite(cam.position.y), cam.position)
	# Shells and manifest.
	for addon in ["armor_toolkit", "music_loop",
			"hero_controller_2d"]:
		check(addon + " plugin shell present",
			FileAccess.file_exists(
				"res://addons/" + addon + "/plugin.cfg")
			and FileAccess.file_exists(
				"res://addons/" + addon + "/plugin.gd"))
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var addons: Dictionary = manifest.get("addons", {})
	for addon in ["armor_toolkit", "music_loop",
			"hero_controller_2d"]:
		var row: Dictionary = addons.get(addon, {})
		check(addon + " manifest identical, adapter named",
			str(row.get("status", "")) == "identical"
			and str(row.get("reason", "")).length() > 20,
			row)
	print("round176: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
