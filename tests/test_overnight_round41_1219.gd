extends SceneTree
## Round forty-one (Micheal 2026-12-20 06:51 EST):
## rival talk popups runic unintelligible, ? !, emoji
## surprise/confusion/laugh, speech bubble shape.
## Torches red center, fire not lava lamp. Watering
## can animation love. Hoe untouched.
const TalkBubble := preload(
	"res://addons/talk_bubble/talk_bubble.gd")
const CookingStations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
const Meta := preload("res://game/meta.gd")
const Session := preload("res://game/fishing_session.gd")
const WateringPose := preload(
	"res://addons/watering_pose/watering_pose.gd")
var failures := 0
func _has(src: String, needle: String) -> bool:
	return src.find(needle) >= 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	# Content classes: runic, symbols, emoji moods.
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var seen := {}
	var unique_texts := {}
	for n in 600:
		var c := TalkBubble.roll_content(rng)
		seen[str(c.get("kind", ""))] = true
		unique_texts[str(c.get("text", ""))] = true
		var text := str(c.get("text", ""))
		if text == "" or text.find("blabba") >= 0 \
				or text.find("sulsul") >= 0:
			check("no intelligible gibberish", false, c)
			break
	for kind in ["runic", "question", "exclaim",
			"surprise", "confusion", "laugh"]:
		check("content class " + kind, seen.has(kind), seen.keys())
	# Runic text is runes only, unintelligible.
	var runic_ok := true
	for n in 200:
		var t := TalkBubble.runic_line(rng)
		for ch in t:
			if ch != " " and TalkBubble.RUNES.find(ch) < 0:
				runic_ok = false
	check("runic line runes only", runic_ok)
	check("runic line length sane",
		TalkBubble.runic_line(rng).length() >= 3)
	check("variety rare repeat", unique_texts.size() > 300,
		unique_texts.size())
	# Emoji moods recognizable.
	check("surprise emoji", TalkBubble.EMOJI["surprise"] != "")
	check("confusion emoji", TalkBubble.EMOJI["confusion"] != "")
	check("laugh emoji", TalkBubble.EMOJI["laugh"] != "")
	# Bubble build: shape sprite + tail + label, pop/fade.
	var host := Node3D.new()
	root.add_child(host)
	var bubble := TalkBubble.build(host)
	check("bubble built", bubble != null
		and bubble.get_node_or_null("BubbleShape") != null
		and bubble.get_node_or_null("BubbleText") != null)
	var shape := bubble.get_node_or_null("BubbleShape") as Sprite3D
	check("bubble shape textured billboard", shape != null
		and shape.texture != null
		and shape.billboard == BaseMaterial3D.BILLBOARD_ENABLED)
	TalkBubble.show_content(bubble, {"kind": "laugh",
		"text": TalkBubble.EMOJI["laugh"]}, 10.0)
	check("bubble shows content", bubble.visible
		and (bubble.get_node("BubbleText") as Label3D).text
			== TalkBubble.EMOJI["laugh"])
	# Pop scale grows then settles; fade at end of life.
	TalkBubble.tick(bubble, 10.05)
	var pop_scale: float = bubble.scale.x
	TalkBubble.tick(bubble, 10.6)
	check("bubble pop settles", pop_scale > 0.5
		and absf(bubble.scale.x - 1.0) < 0.05,
		[pop_scale, bubble.scale.x])
	TalkBubble.tick(bubble, 10.0 + TalkBubble.LIFE_SEC - 0.1)
	check("bubble fades near end",
		(bubble.get_node("BubbleText") as Label3D).modulate.a < 1.0)
	TalkBubble.tick(bubble, 10.0 + TalkBubble.LIFE_SEC + 0.1)
	check("bubble hides after life", not bubble.visible)
	# Main wiring: talk tick uses toolkit, no old gibberish.
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main talk bubble toolkit wired",
		_has(main_src, "TalkBubble") and _has(main_src, "roll_content"))
	check("old gibberish gone", not _has(main_src, "blabba nub"))
	# Torch flames: red core, layered tongues, flicker.
	var yard := Node3D.new()
	root.add_child(yard)
	var refs := {"roots": {}, "spots": {}, "flames": [],
		"bubbles": [], "lights": [], "brew": null}
	CookingStations._flames(yard, Vector3.ZERO, 0.7, refs)
	var names := {}
	var red_core := false
	for f in refs["flames"]:
		var node: MeshInstance3D = f["node"]
		names[node.name] = true
		var mat := node.material_override as StandardMaterial3D
		if node.name == "FlameCore" and mat != null \
				and mat.albedo_color.r > 0.8 \
				and mat.albedo_color.g < 0.25:
			red_core = true
	check("flame red core center", red_core, names.keys())
	check("flame layered tongues", names.has("FlameOuter")
		and names.has("FlameInner") and names.has("FlameCore")
		and refs["flames"].size() >= 5, names.keys())
	# Flicker: scale/rotation vary over time, not smooth
	# lava lamp sine only: tongue sway differs per tongue.
	var scales_a := []
	CookingStations.animate(refs, 1.0)
	for f in refs["flames"]:
		scales_a.append((f["node"] as Node3D).scale.y)
	CookingStations.animate(refs, 1.23)
	var changed := false
	var sway := false
	for i in refs["flames"].size():
		var node: Node3D = refs["flames"][i]["node"]
		if absf(node.scale.y - float(scales_a[i])) > 0.01:
			changed = true
		if absf(node.rotation.z) > 0.01:
			sway = true
	check("flame flickers", changed)
	check("flame tongues sway", sway)
	# Watering pose states: lift, pour tilt, stream, settle.
	check("watering lift state",
		WateringPose.state_at(0.05) == "lift")
	check("watering pour state",
		WateringPose.state_at(0.5) == "pour")
	check("watering settle state",
		WateringPose.state_at(0.95) == "settle")
	check("pour tilt deeper than lift",
		WateringPose.tilt_at(0.5) > WateringPose.tilt_at(0.05) + 0.3,
		[WateringPose.tilt_at(0.05), WateringPose.tilt_at(0.5)])
	check("stream only while pouring",
		WateringPose.stream_at(0.5) > 0.5
		and WateringPose.stream_at(0.05) == 0.0
		and WateringPose.stream_at(0.97) == 0.0)
	# Farm wiring: stream droplets node + pose apply.
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm watering pose wired",
		_has(farm_src, "watering_pose") and _has(farm_src, "WaterStream"))
	check("hoe untouched marker", _has(farm_src, "hoe_anim"))
	# Crafting button deleted (06:55): cooking tiki only.
	var touch_src := FileAccess.get_file_as_string(
		"res://game/touch_controls.gd")
	check("farm crafting button deleted",
		not _has(touch_src, "crafting_pressed")
		and not _has(touch_src, "\"crafting\":")
		and not _has(farm_src, "_on_button(\"Crafting\")"))
	check("cooking stations remain",
		_has(farm_src, "_nearest_cooking_station")
		and _has(farm_src, "CookingStations.ORDER"))
	check("talk fully random no hp gate",
		not _has(main_src, "talk_player_hp"))
	# HUD contexts immediate (06:56): fence area, pier
	# any point, per-frame change refresh, bait in bag.
	check("fence area trigger", _has(farm_src, "_in_fenced_area"))
	check("pier any point trigger", _has(farm_src, "_on_pier"))
	check("hud context per frame", _has(farm_src, "_last_hud_ctx"))
	check("bait selectable in bag", _has(farm_src, "BagBaitButton_"))
	check("top bait display only",
		_has(farm_src, "MOUSE_FILTER_IGNORE")
		and not _has(farm_src, "tap to change"))
	# Cast bar hides on press, word timed (06:58).
	check("cast bar sweeping only",
		_has(farm_src, 'cast_bar.visible = st == "sweeping"'))
	check("cast word timed hide",
		_has(farm_src, "tween_interval(1.4)"))
	# Cast word colors exact + center (06:59/07:00).
	check("cast colors exact", _has(farm_src, "0.62, 0.62, 0.66")
		and _has(farm_src, "1.0, 0.85, 0.15")
		and _has(farm_src, "0.25, 0.9, 0.35")
		and _has(farm_src, "0.62, 0.25, 0.95")
		and _has(farm_src, "PRESET_CENTER"))
	# Perfect catch ember (07:01): any fish +1, koi
	# table separate, lost nothing.
	for spec in [["chub", "perfect", true, 1],
			["chub", "great", true, 0],
			["chub", "perfect", false, 0]]:
		var sess = Session.new(RandomNumberGenerator.new())
		sess.fish_id = spec[0]
		sess.quality = spec[1]
		var out: Dictionary = sess._resolve(spec[2])
		check("perfect ember %s %s caught=%s" % spec.slice(0, 3),
			int(out.get("perfect_ember", -1)) == int(spec[3])
			and int(out.get("embers_gained", -1)) == int(spec[3]), out)
	var koi_sess = Session.new(RandomNumberGenerator.new())
	koi_sess._rng.seed = 7
	koi_sess.fish_id = "ember_koi"
	koi_sess.quality = "perfect"
	var koi_out: Dictionary = koi_sess._resolve(true)
	check("koi perfect table plus one",
		int(koi_out.get("perfect_ember", 0)) == 1
		and int(koi_out.get("embers_gained", 0)) > 1
		and int(koi_out.get("embers_gained", 0)) % 2 == 1, koi_out)
	check("perfect ember ding wired no text",
		_has(farm_src, "_perfect_ember_ding")
		and not _has(farm_src, "+1 ember"))
	check("caught banner coin distinct",
		_has(farm_src, "_caught_banner")
		and _has(farm_src, "coin_caught")
		and _has(farm_src, "FISH_RARITY_COLORS")
		and not _has(farm_src, "CaughtWord"))
	var fish_src := FileAccess.get_file_as_string(
		"res://addons/fishing_pose/fishing_pose.gd")
	var fish_pose = load(
		"res://addons/fishing_pose/fishing_pose.gd").new()
	check("left hand reels close",
		_has(fish_src, "grip_left = center")
		and fish_pose.crank_radius == 0.055)
	var m = Meta.new()
	check("brought capacity one", m.brought_meal_capacity() == 1)
	check("bring meal", m.bring_meal({"kind": "food", "tier": "basic", "rarity": "grey", "affixes": []}))
	check("bring over capacity refused", not m.bring_meal({"kind": "food", "tier": "basic"}))
	m.endless_meal_capacity = true
	check("endless capacity two", m.brought_meal_capacity() == 2
		and m.bring_meal({"kind": "food", "tier": "basic", "rarity": "grey", "affixes": []}))
	m.active_food = "basic"
	m.active_food_until = 2000000000
	check("no auto eat over buff", m.eat_brought_meal(1000).is_empty()
		and m.brought_meals.size() == 2)
	m.active_food = ""
	m.active_food_until = 0
	var eaten: Dictionary = m.eat_brought_meal(1000)
	check("auto eat when no buff", not eaten.is_empty()
		and m.active_food == "basic" and m.active_food_until > 1000
		and m.brought_meals.size() == 1, eaten)
	check("bring buttons bag", _has(farm_src, "BringFoodButton_")
		and _has(farm_src, "BringRecipeButton_"))
	var hot_src := FileAccess.get_file_as_string("res://addons/ui/hotbar.gd")
	check("third consumable spot meal",
		_has(hot_src, '"bandage", "cooked_meat", "brought_meal"'))
	check("buff chips flask no diamond",
		_has(main_src, "chip_icon") and not _has(main_src, '" ✦"'))
	check("blink facing cone", _has(main_src, "Facing cone only")
		and _has(main_src, "facing.dot(to_foe.normalized()) <= 0.5"))
	var dash_at := main_src.find("func _on_dash()")
	var blink_at := main_src.find("_blink_strike_first()", dash_at)
	var tech_at := main_src.find("_class_dash_tech()", dash_at)
	check("blink before dash ability", blink_at > dash_at
		and tech_at > blink_at)
	print("ROUND41 failures=", failures)
	quit(1 if failures > 0 else 0)
