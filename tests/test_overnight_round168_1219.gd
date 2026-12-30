extends SceneTree
## Round one hundred sixty-eight (Micheal 2026-12-29):
## Scavenger alignment slice eight. services, skills,
## crafting shared .gd and README re-sync byte-identical
## from the clean catalog; junk guards land, shipped
## behavior stays: leaderboard seam and arcade filing,
## relic grant/revoke through the skill tree, tier
## crafting consumes the lower tier. Catalog-only
## achievement/achievements, skill_tree_ui, and
## crafting_ui/station omitted with exact manifest
## diverged-approved reasons, no dead UI for count.
var Leaderboard = load(
	"res://addons/services/leaderboard.gd")
var Skill = load("res://addons/skills/skill.gd")
var SkillTree = load("res://addons/skills/skill_tree.gd")
var Crafting = load("res://addons/crafting/crafting.gd")
var Recipe = load("res://addons/crafting/recipe.gd")

var failures := 0
var passes := 0

class Backend:
	extends RefCounted
	var got: Array = []
	func submit_score(board: Variant,
			score: Variant) -> void:
		got.append([board, score])

class WrongBackend:
	extends RefCounted
	func submit_score(board: Variant) -> void:
		pass

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _variant_args(script: Variant,
		method: String) -> bool:
	if script == null:
		return false
	for m in script.get_script_method_list():
		if m["name"] == method:
			for a in m["args"]:
				if int(a["type"]) != TYPE_NIL:
					return false
			return true
	return false

func _skill(id: String, pool: String = "tree",
		cost: int = 1, effects: Dictionary = {}) -> Resource:
	var s: Resource = Skill.new()
	s.id = id
	s.pool = pool
	s.cost = cost
	s.effects = effects
	return s

func _manifest() -> Dictionary:
	var f := FileAccess.open(
		"res://docs/COMPLIANCE_MANIFEST.json",
		FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(
		f.get_as_text())
	return parsed if parsed is Dictionary else {}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	# --- services: leaderboard ---
	check("leaderboard variant entry points",
		_variant_args(Leaderboard, "submit")
		and _variant_args(Leaderboard, "top")
		and _variant_args(Leaderboard, "best"))
	var board: Node = Leaderboard.new()
	root.add_child(board)
	var bname := "round168_pin_%d" \
		% OS.get_process_id()
	for i in 12:
		board.call("submit", bname, 100 + i, "P%d" % i)
	var top5: Array = board.call("top", bname)
	var desc := top5.size() == 5
	for i in range(1, top5.size()):
		desc = desc and int(top5[i - 1]["score"]) \
			>= int(top5[i]["score"])
	check("leaderboard top five descending best",
		desc and int(board.call("best", bname)) >= 111,
		top5)
	var lb_junk := _variant_args(Leaderboard, "submit")
	if lb_junk:
		board.call("submit", "", 999, "Ghost")
	board.call("submit", bname, 500, "")
	var names: Array = board.call("top", bname, 10) \
		.map(func(e): return str(e.get("name", "")))
	check("leaderboard empty board nowhere empty name you",
		"Ghost" not in names and "You" in names, names)
	if lb_junk:
		board.call("submit", bname, "450", "Stringy")
		board.call("submit", bname, true, "Boolish")
	var names2: Array = board.call("top", bname, 10) \
		.map(func(e): return str(e.get("name", "")))
	check("leaderboard string score lands bool refused",
		"Stringy" in names2
		and "Boolish" not in names2, names2)
	check("leaderboard negative top empty junk top five",
		lb_junk
		and (board.call("top", bname, -3) as Array)
			.is_empty()
		and (board.call("top", bname, "junk") as Array)
			.size() == 5)
	var backend := Backend.new()
	board.set("backend", backend)
	if lb_junk:
		board.call("submit", " " + bname + " ",
			700, " Seam ")
	check("leaderboard backend forwards cleaned",
		backend.got.size() == 1
		and str(backend.got[0][0]) == bname
		and int(backend.got[0][1]) == 700, backend.got)
	board.set("backend", WrongBackend.new())
	board.call("submit", bname, 701, "WrongShape")
	var names3: Array = board.call("top", bname, 10) \
		.map(func(e): return str(e.get("name", "")))
	check("leaderboard wrong shape backend nowhere lands",
		"WrongShape" in names3, names3)
	if lb_junk:
		board.set("_boards", {bname: [
			{"score": "900", "name": " Kept "},
			{"name": "NoScore"}, "junk", 42,
			{"score": NAN, "name": "Nanish"},
			{"score": 800, "name": "Also"}]})
	var cleaned: Array = board.call("top", bname, 10)
	check("leaderboard junk persisted rows clean subset",
		lb_junk and cleaned.size() == 2
		and int(cleaned[0]["score"]) == 900
		and str(cleaned[0]["name"]) == "Kept"
		and int(cleaned[1]["score"]) == 800, cleaned)
	# --- skills: skill + tree ---
	var probe: Resource = Skill.new()
	check("skill proc hooks default plain",
		probe.get("tags") is Array
		and str(probe.get("trigger")) == "none"
		and str(probe.get("trigger_effect")) == ""
		and absf(float(probe.get("trigger_chance"))
			- 1.0) < 0.001)
	var tree: Node = SkillTree.new()
	root.add_child(tree)
	var good := _skill("good", "tree", 1,
		{"damage": 2.0})
	var bare := Resource.new()
	bare.set_meta("id", "bare")
	var sk_junk: bool = probe.get("tags") is Array
	if sk_junk:
		tree.call("load_skills",
			[null, _skill(""), bare, "junk", good])
	else:
		tree.call("load_skills", [good])
	check("skill tree junk rows skipped good loads",
		sk_junk
		and int(tree.call("skill_count")) == 1
		and tree.call("skill", "good") == good,
		tree.call("skill_count"))
	var impostor := _skill("good", "shrine", 0,
		{"damage": 99.0})
	check("skill tree impostor grant refused exact grants",
		sk_junk
		and not bool(tree.call("grant", impostor))
		and bool(tree.call("grant", good))
		and bool(tree.call("is_unlocked", "good")))
	tree.set("points", -5)
	tree.call("add_points", -3)
	var pts_after_junk := int(tree.get("points"))
	tree.call("add_points", 4)
	check("skill tree negative points inert self heal",
		sk_junk and pts_after_junk == -5
		and int(tree.get("points")) == 4,
		[pts_after_junk, tree.get("points")])
	var free := _skill("free", "tree", -2, {})
	tree.call("load_skills", [free])
	var pts_before := int(tree.get("points"))
	check("skill tree negative cost reads zero unlocks",
		sk_junk
		and bool(tree.call("unlock", free))
		and int(tree.get("points")) == pts_before)
	var relic := _skill("relic_x", "shrine", 0,
		{"damage": 1.0})
	tree.call("load_skills", [relic])
	check("skill tree shrine never bought always granted",
		not bool(tree.call("can_unlock", relic))
		and bool(tree.call("grant", relic)))
	var junk_fx := _skill("junk_fx", "shrine", 0,
		{"damage": NAN, "speed": INF, "flat": "x"})
	tree.call("load_skills", [junk_fx])
	tree.call("grant", junk_fx)
	check("skill tree effect total junk zero real sums",
		sk_junk
		and absf(float(tree.call("effect_total",
			"damage"))
			- 3.0) < 0.001
		and absf(float(tree.call("effect_total",
			"speed"))) < 0.001
		and absf(float(tree.call("effect_total",
			"flat"))) < 0.001,
		tree.call("effect_total", "damage"))
	if sk_junk:
		(tree.get("_unlocked") as Array).assign(
			["good", "good", "missing_id", "relic_x"])
	check("skill tree duplicate missing unlocked reads safe",
		sk_junk
		and absf(float(tree.call("effect_total",
			"damage"))
			- 3.0) < 0.001
		and (tree.call("unlocked_skills") as Array)
			.size() == 2
		and bool(tree.call("revoke", "good"))
		and not bool(tree.call("is_unlocked", "good"))
		and not bool(tree.call("revoke", "nope")),
		[tree.call("effect_total", "damage"),
			(tree.call("unlocked_skills") as Array)
				.size(), tree.get("_unlocked")])
	# --- crafting ---
	var rprobe: Resource = Recipe.new()
	check("recipe station fields default instant",
		str(rprobe.get("station")) == ""
		and absf(float(rprobe.get("craft_time")))
			< 0.001)
	var crafting: Node = Crafting.new()
	root.add_child(crafting)
	var body: Node = load("res://game/rival.gd").new()
	body.setup("Pin", Color.WHITE, "vulcan", 0)
	root.add_child(body)
	var abilities: Resource = body.abilities
	abilities.weapons.clear()
	var bag: Node = body.bag
	bag.max_slots = 0
	for id in ["wood", "stone", "iron_ore", "mithril",
			"herb", "hide", "heartwood", "ironwood",
			"rope"]:
		bag.add(load("res://data/items/%s.tres" % id), 99)
	var station_recipe: Resource = load(
		"res://data/recipes/bomb.tres").duplicate()
	station_recipe.set("station", "oven")
	var cr_junk: bool = crafting.has_method(
		"required_weapon_ids")
	check("crafting station recipe never instant",
		cr_junk
		and not bool(crafting.call("can_craft",
			station_recipe, bag, body)))
	var cluster: Resource = load(
		"res://data/recipes/cluster_bomb.tres")
	check("crafting cluster requires iron bomb slug",
		"iron_bomb" in cluster.requires_weapon_any,
		cluster.requires_weapon_any)
	abilities.weapons.append(load(
		"res://data/weapons/bomb.tres"))
	abilities.weapons.append(load(
		"res://data/weapons/bomb.tres"))
	var mithril_before := int(bag.count("mithril"))
	check("crafting cluster consumes exactly one lower",
		bool(crafting.call("craft", cluster, bag, body))
		and abilities.weapons.size() == 2
		and int(bag.count("mithril"))
			== mithril_before - 1,
		abilities.weapons.size())
	var item_recipe: Resource = Recipe.new()
	item_recipe.output = load(
		"res://data/items/rope.tres")
	item_recipe.requires_weapon_any = ["iron_bomb"]
	check("crafting item recipe weapon gate refuses",
		cr_junk
		and not bool(crafting.call("can_craft",
			item_recipe, bag, body)))
	var junk_gate: Resource = Recipe.new()
	junk_gate.output = load(
		"res://data/items/rope.tres")
	junk_gate.requires_weapon_any = [42, "", null]
	check("crafting all junk weapon gate is no gate",
		cr_junk
		and bool(crafting.call("can_craft",
			junk_gate, bag, body)))
	var bow_body: Node = load(
		"res://game/rival.gd").new()
	bow_body.setup("Pin", Color.WHITE, "artemis", 0)
	root.add_child(bow_body)
	bow_body.abilities.weapons.clear()
	bow_body.bag.max_slots = 0
	for id in ["wood", "ironwood", "rope", "hide", "herb"]:
		bow_body.bag.add(load(
			"res://data/items/%s.tres" % id), 99)
	bow_body.abilities.weapons.append(load(
		"res://data/weapons/bow.tres"))
	var ironwood_bow: Resource = load(
		"res://data/recipes/ironwood_bow.tres")
	check("crafting bow tier consumes bow settled",
		bool(crafting.call("craft", ironwood_bow,
			bow_body.bag, bow_body))
		and bow_body.abilities.weapons.size() == 1
		and str(bow_body.abilities.weapons[0].title)
			== "Ironwood Bow")
	var poor: Node = load("res://game/rival.gd").new()
	poor.setup("Pin", Color.WHITE, "atlas", 0)
	root.add_child(poor)
	poor.abilities.weapons.clear()
	var sword: Resource = load(
		"res://data/recipes/sword.tres")
	check("crafting cannot craft spends nothing",
		not bool(crafting.call("can_craft", sword,
			poor.bag, poor))
		and not bool(crafting.call("craft", sword,
			poor.bag, poor))
		and poor.abilities.weapons.is_empty())
	check("crafting sling refund path shipped default",
		cr_junk
		and str(crafting.get("sling_refund_item_path"))
			== "res://data/items/rope.tres")
	# --- manifest omissions and ratchet ---
	var manifest := _manifest()
	var addons: Dictionary = manifest.get("addons", {})
	for addon in ["services", "skills", "crafting"]:
		var entry: Dictionary = addons.get(addon, {})
		var reason := str(entry.get("reason", ""))
		var named := false
		if addon == "services":
			named = "achievement" in reason
		elif addon == "skills":
			named = "skill_tree_ui" in reason
		else:
			named = "crafting_ui" in reason \
				and "station" in reason
		check("manifest " + addon
				+ " approved omission named",
			str(entry.get("status", ""))
				== "diverged-approved" and named,
			entry)
	var omitted := [
		"res://addons/services/achievement.gd",
		"res://addons/services/achievements.gd",
		"res://addons/skills/skill_tree_ui.gd",
		"res://addons/crafting/crafting_ui.gd",
		"res://addons/crafting/station.gd"]
	var any_present := false
	for path in omitted:
		any_present = any_present \
			or FileAccess.file_exists(path)
	check("catalog only surfaces omitted no dead ui",
		not any_present)
	var shells := true
	for addon in ["services", "skills", "crafting"]:
		shells = shells and FileAccess.file_exists(
			"res://addons/%s/plugin.cfg" % addon) \
			and FileAccess.file_exists(
				"res://addons/%s/plugin.gd" % addon) \
			and FileAccess.file_exists(
				"res://addons/%s/README.md" % addon)
	check("plugin shells and readmes present", shells)
	var ratchet := -1
	var rf := FileAccess.open(
		"res://tests/compliance_debt.txt",
		FileAccess.READ)
	if rf != null:
		for line in rf.get_as_text().split("\n"):
			var t := line.strip_edges()
			if t != "" and not t.begins_with("#"):
				ratchet = int(t)
	check("compliance ratchet measured twenty six",
		ratchet == 26, ratchet)
	print("FAILURES ", failures)
	quit(1 if failures else 0)
