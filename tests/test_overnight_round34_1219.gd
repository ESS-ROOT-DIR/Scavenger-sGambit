extends SceneTree
## Round thirty-four (Micheal 2026-12-20 04:27):
## Rivals button under Classes, active rivals and
## their stats, tracked always game to farm.
## Prestige gate lock comes later, when he loves it.
## Dagger hits zero bleed final 04:36, Artemis
## accident included, sword bleed control stays.
const RivalState := preload("res://game/rival_state.gd")
const RivalKit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func button_with(node: Node, text: String) -> Button:
	for b in node.find_children("*", "Button",
			true, false):
		if text in b.text:
			return b
	return null

func all_text(node: Node) -> String:
	var out: Array = []
	for l in node.find_children("*", "Label",
			true, false):
		out.append(l.text)
	for b in node.find_children("*", "Button",
			true, false):
		out.append(b.text)
	return "\n".join(out)

func _init() -> void:
	root.size = Vector2i(1280, 720)
	# Lifetime keys exist, persist through build
	# (save reload) and weekly carry.
	var saved := {"Iris": {"disposition": "enemy",
		"deaths": 3, "kills_of_player": 2,
		"acts": 7, "farmed": 41,
		"gold_earned": 120, "shards_earned": 15,
		"kills_by_player": 4,
		"damage_to_player": 90,
		"damage_from_player": 80,
		"healing_done": 12}}
	var built := RivalState.build(12345, saved)
	var iris: Dictionary = built["Iris"]
	check("rival deaths persist save reload",
		int(iris.get("deaths", -1)) == 3, iris)
	check("rival kills of player persist",
		int(iris.get("kills_of_player", -1)) == 2)
	check("rival acts farmed gold shards persist",
		int(iris.get("acts", -1)) == 7
		and int(iris.get("farmed", -1)) == 41
		and int(iris.get("gold_earned", -1)) == 120
		and int(iris.get("shards_earned", -1)) == 15)
	var fresh := RivalState.build(999, {})
	RivalState.carry_lifetime(fresh, built)
	check("weekly carry keeps rival lifetime stats",
		int(fresh["Iris"].get("deaths", -1)) == 3
		and int(fresh["Iris"].get("acts", -1)) == 7
		and int(fresh["Iris"].get("farmed", -1)) == 41)
	# Hub: Rivals under Classes, panel opens.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._meta.nightmare_nemesis_wins = 1
	hub._refresh_hub_buttons()
	var classes_b := button_with(hub, "Classes")
	var rivals_b := button_with(hub, "Rivals")
	check("positive control Classes button present",
		classes_b != null)
	check("Rivals button present prestige unlocked",
		rivals_b != null and rivals_b.visible
		and not rivals_b.disabled)
	check("Rivals sits under Classes",
		classes_b != null and rivals_b != null
		and rivals_b.get_global_rect().position.y
			> classes_b.get_global_rect().position.y
		and absf(rivals_b.get_global_rect().position.x
			- classes_b.get_global_rect().position.x)
			<= 2.0)
	check("Rivals fat target",
		rivals_b != null
		and rivals_b.custom_minimum_size.y >= 48)
	if rivals_b:
		rivals_b.pressed.emit()
		await process_frame
		await process_frame
	var panel = hub.find_child("RivalsPanel",
		true, false)
	check("Rivals panel opens", panel != null
		and panel.visible)
	var t := all_text(panel) if panel else ""
	for person in ["Iris", "Mara", "Vex", "Bram",
			"Koda", "Sable", "Nyx", "Jin", "Sol",
			"Orin"]:
		check("panel lists " + person,
			person in t, t.left(200))
	check("panel shows disposition words",
		"Enemy" in t or "Neutral" in t
		or "Friendly" in t or "Nemesis" in t)
	check("panel shows hearts", "♥" in t or "♡" in t)
	check("panel shows table stat rows",
		"Kills" in t and "Deaths" in t
		and "Healing" in t and "Lifetime" not in t
		and "Tracked" not in t, t.left(400))
	check("panel fully on screen",
		panel != null and Rect2(Vector2.ZERO,
			hub.get_viewport().get_visible_rect().size).encloses(
			panel.get_global_rect()),
		panel.get_global_rect() if panel else null)
	hub.queue_free()
	await process_frame
	# Artemis dagger bleed: happy accident, intended.
	var attacker := Node3D.new()
	root.add_child(attacker)
	var enemy := Node3D.new()
	root.add_child(enemy)
	var health: Node = load(
		"res://addons/combat/health.gd").new()
	health.name = "Health"
	health.team = "player"
	health.max_health = 10000.0
	health.health = 10000.0
	enemy.add_child(health)
	var dagger: Resource = load(
		"res://data/weapons/stone_dagger.tres").duplicate()
	dagger.damage_variance = 0.0
	health.take_hit({"damage": 6.0, "kind": "slash",
		"mode": "melee", "team": "rival",
		"from": attacker, "weapon": dagger})
	var se: Node = enemy.get_node_or_null("StatusEffects")
	check("Artemis stone dagger zero bleed final",
		se == null or float(se._dps.get("bleed", 0.0)) == 0.0)
	check("dagger bleed still no slow",
		is_equal_approx(float(
			enemy.get_meta("slow_mult", 1.0)), 1.0))
	# Zephyr stun OUT entirely (Micheal 04:35
	# final, killed him again): no path stuns.
	var main_script: GDScript = load("res://game/main.gd")
	check("zephyr grapple stun constant gone",
		not main_script.get_script_constant_map()
			.has("GRAPPLE_STUN_RADIUS"))
	check("rival grapple plan still travels",
		str(RivalKit.plan("climber", 3, 4.0, 1.0,
			"enemy").get("action", "")) == "grapple")
	check("positive control Hyperion flash plan stuns",
		str(RivalKit.plan("starfall", 5, 5.0, 0.5,
			"enemy").get("action", "")) == "flash")
	print("failures: ", failures)
	quit(1 if failures else 0)
