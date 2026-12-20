extends SceneTree
## Overnight round twenty-seven: slow system, proc
## recursion, sanctuary, dash procs, derived save gates,
## and blind choices. Rival/creature slows multiplied
## live velocity per physics tick while the motor
## accelerated back to full speed; slow writers stamped
## only slow_left and inherited stale amount/decay, and
## slow_kind cold was never written so wolf-cloak cold
## resist was dead; a weaker slow overwrote a freeze.
## Crit Explosion re-procced from its own chain hits
## both sides. Rival sanctuary burn read foe.health_node
## and broke on the player. Dash relics skipped normal
## L1-2 dash and Skyhook dash. Tampered last_class /
## difficulty auto-started locked content. buy_unlock
## ignored feat tiers. Eat-lowest described the best
## item. Swap rows hid the outgoing description, panel
## head clipped the incoming one, forge rows never
## refreshed, settings reopened scrolled down.
## Positive controls paired throughout.
const Meta := preload("res://game/meta.gd")
const RelicDraftToolkit := preload(
	"res://addons/relic_draft_toolkit/relic_draft_toolkit.gd")
const RivalProcs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")
const SettingsUI := preload(
	"res://addons/save/settings_ui.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame

	# --- Derived gates re-derive at load.
	var m: RefCounted = Meta.new()
	m.apply_parsed({"last_class": "starfall",
		"difficulty": 3, "unlocks": [],
		"difficulty_order_v2": true})
	check("locked last_class falls back to shield",
		m.last_class == "shield", m.last_class)
	check("locked difficulty ceiling is normal",
		m.max_difficulty() == 0, m.max_difficulty())
	var m2: RefCounted = Meta.new()
	m2.apply_parsed({"last_class": "starfall",
		"difficulty": 3, "bundle_owned": true,
		"unlocks": ["class_starfall"],
		"victories_by_difficulty":
			{"0": 1, "1": 1, "2": 1},
		"difficulty_order_v2": true})
	check("control owned hyperion nightmare preserved",
		m2.last_class == "starfall"
		and m2.difficulty == 3,
		[m2.last_class, m2.difficulty])

	# --- buy_unlock enforces feat tiers itself.
	var m3: RefCounted = Meta.new()
	m3.shards = 9000
	m3.season_week = m3.week_key_now()
	check("shrine refused without hell win",
		not m3.buy_unlock("shrine_mastery")
		and m3.shards == 9000, m3.shards)
	m3.bundle_owned = true
	check("control bundle bypass buys shrine",
		m3.buy_unlock("shrine_mastery")
		and m3.shards == 4000, m3.shards)

	# --- Slow toolkit stamps the whole slot; a weaker
	# slow never overwrites a stronger live one.
	var slow_kit: Variant = load(
		"res://addons/slow_toolkit/slow_toolkit.gd") \
		if ResourceLoader.exists(
			"res://addons/slow_toolkit/slow_toolkit.gd") \
		else null
	check("slow toolkit exists", slow_kit != null)
	var body := CharacterBody3D.new()
	root.add_child(body)
	if slow_kit != null:
		slow_kit.apply(body, 3.0, 1.0, false, "cold")
		check("slow apply stamps amount decay kind",
			float(body.get_meta("slow_amount", 0.0)) == 1.0
			and str(body.get_meta("slow_kind", "")) == "cold"
			and not bool(body.get_meta("slow_decay", true)),
			[body.get_meta("slow_amount", null),
			body.get_meta("slow_kind", null)])
		slow_kit.apply(body, 2.0, 0.5)
		check("weaker slow keeps the freeze",
			float(body.get_meta("slow_amount", 0.0)) == 1.0
			and float(body.get_meta("slow_left", 0.0)) == 3.0,
			[body.get_meta("slow_amount", null),
			body.get_meta("slow_left", null)])
		slow_kit.apply(body, 5.0, 0.5, true)
		check("control longer weaker slow replaces",
			float(body.get_meta("slow_amount", 0.0)) == 0.5
			and bool(body.get_meta("slow_decay", false)),
			body.get_meta("slow_amount", null))
	body.queue_free()
	await process_frame

	# --- Crit Explosion never re-procs from chain hits.
	var plan_chain: Dictionary = RivalProcs.hit_plan(
		["crit_explosion"], 20.0, true, true, 0)
	check("rival chain crit no crit blast",
		not bool(plan_chain["crit_blast"]), plan_chain)
	var plan_direct: Dictionary = RivalProcs.hit_plan(
		["crit_explosion"], 20.0, true, false, 0)
	check("control rival direct crit blasts",
		bool(plan_direct["crit_blast"]), plan_direct)

	# --- Swap rows show what you lose.
	var swap := RelicDraftToolkit.swap_text({
		"title": "Stormcaller Crown", "level": 2,
		"tag": "storm",
		"description": "Lightning strikes nearby foes. [green]"})
	check("swap row shows outgoing description",
		"Lightning strikes" in swap, swap)

	# --- Eat-lowest describes the grey, best the legendary.
	var farm: Node = load("res://game/farm.gd").new()
	farm.meta = Meta.new()
	root.add_child(farm)
	await process_frame
	# _ready loads meta; stage after it.
	farm.meta.food_items = [
		{"tier": "basic", "rarity": "grey",
			"affixes": []},
		{"tier": "basic", "rarity": "legendary",
			"affixes": []}]
	farm.meta.food_stock = {"basic": 2}
	farm._show_bag("bag", true)
	await process_frame
	var lowest_text := ""
	var best_text := ""
	for b in farm.bag_panel.find_children(
			"*", "Button", true, false):
		if "Eat lowest" in b.text:
			lowest_text = b.text
		elif "Eat " in b.text:
			best_text = b.text
	check("eat lowest describes grey item",
		lowest_text != ""
		and lowest_text.find("Legendary") < 0, lowest_text)
	check("control eat best describes legendary",
		best_text.find("Legendary") >= 0, best_text)
	farm._show_bag("bag", true)
	var visible_panels := 0
	for child in farm.ui.get_children():
		if child.name == "FarmPanel" and child.visible:
			visible_panels += 1
	check("bag rebuild leaves one visible panel",
		visible_panels == 1, visible_panels)
	farm.queue_free()
	await process_frame

	# --- Main scene behavior.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main._meta.victories_by_difficulty = {}
	main._meta._refresh_difficulty_ceiling()
	main._reset_run(false)
	main._start_run("shield")
	check("locked difficulty clamps at launch",
		main._meta.difficulty == 0, main._meta.difficulty)
	finish_transition(main)
	for i in 10:
		await physics_frame
	var iris: Node = null
	for r in main._rivals:
		r.global_position = Vector3(40, 1, 40)
		if r.brain:
			r.brain.enabled = false
		r.set_physics_process(false)
		if str(r.get_meta("archetype", "")) == "shield":
			iris = r
	main._player.set_physics_process(false)
	main._player.global_position = Vector3(0, 1, 0)
	check("shield rival present", iris != null)
	if iris != null:
		# Rival slow folds into motor target speed; live
		# velocity is not multiplied per tick.
		iris.global_position = Vector3(3, 1, 0)
		iris.velocity = Vector3(6, 0, 0)
		iris.set_meta("slow_left", 2.0)
		iris.set_meta("slow_amount", 0.5)
		iris.set_meta("slow_decay", false)
		iris.set_meta("slow_kind", "")
		main._tick_creatures(0.016)
		main._tick_creatures(0.016)
		check("rival slow sets motor slow_mult",
			absf(float(iris.get("slow_mult") if iris.get("slow_mult") != null else -1.0) - 0.5) < 0.01,
			iris.get("slow_mult"))
		check("rival velocity not multiplied per tick",
			absf(iris.velocity.x - 6.0) < 0.01,
			iris.velocity)
		# Expiry clears the whole slot.
		iris.set_meta("slow_left", 0.01)
		iris.set_meta("slow_amount", 1.0)
		iris.set_meta("slow_kind", "cold")
		main._tick_creatures(0.05)
		check("slow expiry clears slot and mult",
			float(iris.get_meta("slow_amount", 0.0)) == 0.0
			and str(iris.get_meta("slow_kind", "")) == ""
			and absf(float(iris.get("slow_mult")
				if iris.get("slow_mult") != null
				else -1.0) - 1.0) < 0.01,
			[iris.get_meta("slow_amount", null),
			iris.get_meta("slow_kind", null),
			iris.get("slow_mult")])
		# Frost stamps cold so cold resist can read it.
		iris.global_position = Vector3(2, 1, 0)
		iris.remove_meta("slow_kind")
		main._mage_frost_nova()
		check("frost stamps slow_kind cold",
			str(iris.get_meta("slow_kind", "")) == "cold",
			iris.get_meta("slow_kind", null))
		# Rival sanctuary burns the player, no error.
		main._meta.rival_state[iris.rival_name] = {
			"disposition": "enemy"}
		main._player_health.health = \
			main._player_health.max_health
		main._player_health.shield = 0.0
		main._player_health.shield_max = 0.0
		main._class_zones = [{
			"pos": main._player.global_position,
			"left": 6.0, "radius": 4.5,
			"kind": "sanctuary", "owner": "rival",
			"owner_body": iris}]
		main._zone_gate = {}
		var hp0: float = main._player_health.health
		main._tick_new_classes(0.5)
		check("rival sanctuary burns player",
			main._player_health.health < hp0,
			[hp0, main._player_health.health])
		main._class_zones = []

	# Dash relics proc on the normal L1-2 dash.
	var aegis: Resource = null
	for relic in main._relics:
		if str(relic.id) == "dash_aegis":
			aegis = relic
	check("dash aegis relic present", aegis != null)
	if aegis != null:
		main._grant_relic(aegis)
		main._level = 1
		main._player_health.shield = 0.0
		main._player_health.shield_max = 0.0
		main._player._dash_cooldown = 0.0
		main._on_dash()
		check("normal dash procs dash aegis",
			main._player_health.shield > 0.0,
			main._player_health.shield)
		main._player_health.shield = 0.0
		main._on_dash()
		check("control refused dash procs nothing",
			main._player_health.shield == 0.0,
			main._player_health.shield)

	# Panel head wraps long titles.
	main._open_panel(
		"Five relics - swap one for Stormcaller Crown\n"
		+ "Lightning strikes nearby foes every few "
		+ "seconds for heavy damage", "relic_swap")
	var head: Label = null
	for child in main._panel_box.get_children():
		if child is Label:
			head = child
			break
	check("panel head autowraps",
		head != null and head.autowrap_mode
			== TextServer.AUTOWRAP_WORD_SMART,
		head.autowrap_mode if head else "no head")
	main._panel.visible = false
	main._panel_id = ""

	# Forge refusal still refreshes the store rows.
	main._toggle_use_panel()
	var before_ids: Array = []
	for child in main._panel_box.get_children():
		before_ids.append(child.get_instance_id())
	main._forge_legendary("shield", "weapon")
	await process_frame
	var rebuilt := false
	for child in main._panel_box.get_children():
		if child.get_instance_id() not in before_ids:
			rebuilt = true
	check("forge refreshes store panel",
		rebuilt and main._panel.visible,
		[rebuilt, main._panel_id])

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
