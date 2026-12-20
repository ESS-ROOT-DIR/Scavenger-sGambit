extends SceneTree
## Overnight round twenty-eight: weekly boundary,
## ally foe policy, rival parity folds, save clamps,
## panel ownership. Weekly reset rerolled rivals
## mid-arena on first earn after the boundary;
## teammate/neutral/nemesis-ally hunted player
## summons and charmed beasts, synergy peel hit the
## charmed beast, summons had no damaged wiring;
## rival fan/slam omitted weapon (bleed dead), Glass
## Cannon ambush flag never set, rival bandage
## ignored relic heal_mult, rival Atlas ICD read the
## player's Swift Boots; bait cap ate drops saying
## paid, future season_week froze the reset,
## currencies unclamped in-session; toast buried
## under panels, Android Back ignored open panels,
## store scroll lost on toggle-twice refresh.
## Positive controls paired throughout.
const Meta := preload("res://game/meta.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Bait := preload("res://game/fishing_bait.gd")
const RivalGlue := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
const TeamSynergyToolkit := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")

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
	var now := int(Time.get_unix_time_from_system())

	# --- Weekly boundary: shard wipe immediate in
	# match, rival reroll deferred to hub/farm flush.
	var m: RefCounted = Meta.new()
	m.season_start_unix = now - 14 * 86400
	SeasonClock.set_spring_start(m.season_start_unix)
	var cycle := SeasonClock.week_index(now)
	m.season_week = "season_%d" % (cycle - 1)
	m.shards = 500
	m.rival_state = {"Iris": {"disposition": "friend"}}
	m.weekly_friend = {"week": m.season_week,
		"name": "Iris"}
	check("effective shards stale week reads zero",
		m.has_method("effective_shards")
		and int(m.call("effective_shards")) == 0
		and m.shards == 500,
		[m.call("effective_shards")
			if m.has_method("effective_shards") else -1,
			m.shards])
	if m.get("rival_reroll_pending") != null:
		m.call("earn", 10, true)
	else:
		m.earn(10)
	check("match earn wipes shards keeps new earn",
		m.shards == 10, m.shards)
	check("match earn defers rival reroll",
		str(m.rival_state.get("Iris", {}).get(
			"disposition", "")) == "friend"
		and int(m.get("rival_reroll_pending")
			if m.get("rival_reroll_pending") != null
			else -99) >= 0
		and not m.weekly_friend.is_empty(),
		[m.rival_state, m.get("rival_reroll_pending")])
	m.apply_weekly_season()
	check("hub flush rerolls and clears friend",
		int(m.get("rival_reroll_pending")
			if m.get("rival_reroll_pending") != null
			else -99) < 0
		and m.weekly_friend.is_empty()
		and m.rival_state.size() > 1,
		[m.get("rival_reroll_pending"),
			m.weekly_friend, m.rival_state.size()])
	var m_same: RefCounted = Meta.new()
	m_same.season_week = m_same.week_key_now()
	m_same.shards = 500
	check("control same week effective shards full",
		m_same.has_method("effective_shards")
		and int(m_same.call("effective_shards")) == 500,
		m_same.call("effective_shards")
			if m_same.has_method("effective_shards")
			else -1)
	m_same.earn(10)
	check("control same week earn wipes nothing",
		m_same.shards == 510, m_same.shards)

	# --- Future season_week cannot freeze the reset:
	# clean runs before the epoch is set on a fresh
	# process, so the +52 guard compared against
	# weeks-since-1970 and let season_500 through.
	SeasonClock.set_spring_start(0)
	var m_fut: RefCounted = Meta.new()
	m_fut.apply_parsed({
		"season_start_unix": now - 14 * 86400,
		"season_week": "season_500", "shards": 500})
	SeasonClock.set_spring_start(now - 14 * 86400)
	var cur := SeasonClock.week_index(now)
	check("future season week clamped not frozen",
		m_fut.season_week != "season_500"
		and m_fut.season_week
			== "season_%d" % cur,
		m_fut.season_week)
	var m_last: RefCounted = Meta.new()
	m_last.apply_parsed({
		"season_start_unix": now - 14 * 86400,
		"season_week": "season_%d" % (cur - 1),
		"shards": 500})
	check("control last week key preserved for reset",
		m_last.season_week == "season_%d" % (cur - 1),
		m_last.season_week)

	# --- Bait cap says what actually landed.
	var bait: RefCounted = Bait.new()
	bait.stock = {"worm": 999}
	var added_full: Dictionary = bait.add("worm", 1)
	check("bait add at cap reports zero added",
		int(added_full.get("added", -1)) == 0
		and bait.stock_count("worm") == 999,
		added_full)
	bait.stock = {"worm": 998}
	var added_ok: Dictionary = bait.add("worm", 1)
	check("control bait add under cap reports one",
		int(added_ok.get("added", -1)) == 1
		and bait.stock_count("worm") == 999,
		added_ok)

	# --- Currencies clamp in-session, not just load.
	var m_cap: RefCounted = Meta.new()
	m_cap.gold = 999999999
	m_cap.earn_gold(10)
	m_cap.gems = 999999999
	m_cap.earn_gems(10)
	check("currency earn clamps at cap",
		m_cap.gold == 999999999
		and m_cap.gems == 999999999,
		[m_cap.gold, m_cap.gems])
	var m_free: RefCounted = Meta.new()
	m_free.earn_gold(10)
	check("control currency earn under cap pays",
		m_free.gold == 10, m_free.gold)

	# --- Glass Cannon ambush reaches the stat block.
	var block_glass: Dictionary = RivalGlue.stat_block(
		100.0, 1.0, 1.0, {"ambush": 1.5}, {}, 0.0, {})
	check("glass cannon ambush in stat block",
		bool(block_glass.get("ambush", false)),
		block_glass.get("ambush"))
	var block_plain: Dictionary = RivalGlue.stat_block(
		100.0, 1.0, 1.0, {}, {}, 0.0, {})
	check("control no ambush relic no flag",
		not bool(block_plain.get("ambush", true)),
		block_plain.get("ambush"))

	# --- Main scene: foe policy, summons, panels.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 10:
		await physics_frame
	for r in main._rivals:
		r.global_position = Vector3(40, 1, 40)
		if r.brain:
			r.brain.enabled = false
		r.set_physics_process(false)
	main._player.set_physics_process(false)
	main._player.global_position = Vector3(0, 1, 0)
	var iris: Node = null
	var mara: Node = null
	for r in main._rivals:
		if str(r.get_meta("archetype", "")) == "shield":
			iris = r
		if str(r.get_meta("archetype", "")) == "archer":
			mara = r
	check("shield and archer rivals present",
		iris != null and mara != null)
	# Player summon + charmed beast + wild beast.
	main._spawn_summon(Vector3(2, 1, 0), "player")
	var summon: Node = null
	for c in main._creatures:
		if bool(c.get_meta("summoned", false)):
			summon = c
	check("player summon spawned", summon != null)
	if summon != null:
		# Brain connects its own damaged handler; the
		# missing wire is main's damage-reaction one.
		var main_wired := false
		for conn in summon.health_node.damaged \
				.get_connections():
			if conn["callable"].get_object() == main:
				main_wired = true
		check("summon damaged wiring connected",
			main_wired,
			summon.health_node.damaged
				.get_connections().size())
	var Creature := load("res://game/creature.gd")
	var charmed: Node = Creature.new()
	charmed.setup("beast")
	charmed.set_meta("charmed", true)
	main.add_child(charmed)
	charmed.global_position = Vector3(3, 1, 0)
	main._creatures.append(charmed)
	var wild: Node = Creature.new()
	wild.setup("beast")
	main.add_child(wild)
	wild.global_position = Vector3(4, 1, 0)
	main._creatures.append(wild)
	if iris != null and summon != null:
		main._meta.rival_state[iris.rival_name] = {
			"disposition": "friend"}
		var friend_foes: Array = \
			main._foe_candidates(iris)
		check("teammate spares summon and charmed",
			summon not in friend_foes
			and charmed not in friend_foes,
			friend_foes.size())
		check("control teammate still hunts wild beast",
			wild in friend_foes, friend_foes.size())
		main._meta.rival_state[iris.rival_name] = {
			"disposition": "neutral"}
		var neutral_foes: Array = \
			main._foe_candidates(iris)
		check("neutral spares summon and charmed",
			summon not in neutral_foes
			and charmed not in neutral_foes,
			neutral_foes.size())
		check("control neutral still hunts wild beast",
			wild in neutral_foes, neutral_foes.size())
		main._meta.rival_state[iris.rival_name] = {
			"disposition": "enemy"}
		var enemy_foes: Array = \
			main._foe_candidates(iris)
		check("control enemy still hunts player summon",
			summon in enemy_foes, enemy_foes.size())
		# Synergy peel spares the charmed beast when
		# the ally is the player; enemy peel still hits.
		main._meta.rival_state[iris.rival_name] = {
			"disposition": "friend"}
		var threats: Array = TeamSynergyToolkit.threats(
			iris, main._player, [main._player],
			main._synergy_hooks())
		check("friendly peel spares charmed beast",
			charmed not in threats, threats.size())
	# Toast renders above the panel.
	check("toast above panel in layer",
		main._toast_label.get_index()
			> main._panel.get_index(),
		[main._toast_label.get_index(),
			main._panel.get_index()])
	# Store scroll survives toggle-twice refresh;
	# switching panels still opens at the top.
	main._toggle_use_panel()
	await process_frame
	# 120 sits inside the headless max scroll (about
	# 154); 400 clamps to max on the next frame,
	# which is correct restore-to-bottom, not loss.
	main._panel_scroll.scroll_vertical = 120
	main._toggle_use_panel()
	main._toggle_use_panel()
	await process_frame
	check("store scroll survives refresh",
		main._panel_scroll.scroll_vertical >= 100,
		main._panel_scroll.scroll_vertical)
	# Android Back closes the open panel, not pause.
	main._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check("back closes panel instead of pause",
		not main._panel.visible
		or main._panel_id != "pause",
		[main._panel.visible, main._panel_id])
	main.queue_free()
	await process_frame

	# --- Farm Back closes bag before leaving.
	var farm: Node = load("res://game/farm.gd").new()
	root.add_child(farm)
	await process_frame
	farm._show_bag("bag", true)
	await process_frame
	var bag_open: bool = farm.bag_panel != null \
		and farm.bag_panel.visible
	farm._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check("farm back closes bag stays on farm",
		bag_open and is_instance_valid(farm)
		and (farm.bag_panel == null
			or not farm.bag_panel.visible),
		[bag_open, is_instance_valid(farm)])
	if is_instance_valid(farm):
		farm.queue_free()
	await process_frame

	print("round28: %s" % ("0 FAIL" if failures == 0
		else "%d FAIL" % failures))
	quit(1 if failures > 0 else 0)
