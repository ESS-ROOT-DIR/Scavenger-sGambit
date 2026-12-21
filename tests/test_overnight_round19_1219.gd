extends SceneTree
## Overnight round nineteen (2026-12-19): promises
## kept across boundaries. Weekly gates keyed off a
## stale season_week in-match (double upgrade /
## double nemesis premium across the boundary),
## unknown relic ids stole kept slots and crashed
## forced swap/retain panels, the nemesis main-
## ability reward was session-only while its claim
## ends the run, lifetime stats rounded per tick so
## bleed and meat HoT recorded zero and overkill
## recorded whole, synergy peels threatened friends
## and burned cooldown on no-ops, rival dodge /
## secondary / back bonus / lifesteal parity was
## dropped, big-bomb fuses detonated in the next
## act, shadow step burned 45s with no foe, turrets
## shot own summons and neutral traps rooted
## friends, pending orbital hits landed on the wrong
## foe, safe area missed buff chips/hotbar/arcade,
## fat rows sat under 44px, the main panel scrollbar
## reflowed rows mid-tap, eat rows truncated, and
## pause settings carried a lying texture row.
## Positive controls paired throughout.
const Meta := preload("res://game/meta.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const ClassStats := preload("res://game/class_stats.gd")
const Synergy := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
const RivalGlue := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
const ArcadeTouch := preload("res://game/arcade_touch.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var shield := 0.0
	var shield_max := 0.0
	var team := ""
	var hits: Array = []
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)
	func add_bubble_no_regen(amount: float, _source: String = "") -> void:
		shield += amount

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var facing := Vector3(0, 0, -1)
	var rival_name := ""
	var health_node := FakeHealth.new()

func _body(kind: String, team: String, pos: Vector3) -> Node3D:
	var b := FakeBody.new()
	b.position = pos
	b.kind = kind
	b.health_node.team = team
	root.add_child(b)
	return b

func _init() -> void:
	await process_frame
	SeasonClock.set_spring_start(0)
	var now := SeasonClock.ANCHOR + 10 * SeasonClock.WEEK_SEC + 3600

	# --- Weekly seam: stale stored week, boundary crossed.
	var meta = Meta.new()
	meta.season_week = "season_9"
	meta.shards = 500
	var key := ""
	if meta.has_method("week_key_now"):
		key = str(meta.week_key_now(now))
	check("week key reads boundary without mutating",
		key == "season_10" and meta.season_week == "season_9"
		and meta.shards == 500, [key, meta.season_week])
	meta.relic_upgrade_week = "season_9"
	check("control: same-week spent upgrade still refuses",
		not meta.weekly_upgrade_available("season_9"))
	check("new week frees the upgrade slot",
		meta.weekly_upgrade_available(key))
	meta.season_week = "season_11"
	var rollback := ""
	if meta.has_method("week_key_now"):
		rollback = str(meta.week_key_now(now))
	check("control: clock rollback never rekeys backward",
		rollback == "season_11", rollback)

	# --- Unknown relic/class ids purged, valid kept.
	var m2 = Meta.new()
	m2.apply_parsed({
		"kept_relics_by_class": {
			"shield": {"id": "keen_edge", "level": 3},
			"archer": {"id": "not_a_relic", "level": 2},
			"not_a_class": {"id": "keen_edge", "level": 1}},
		"class_relics": {"shield": ["keen_edge", "junk_id"],
			"phantom": ["also_junk"]},
		"drafted_relics": ["keen_edge", "junk_id"],
		"adorned_armor": ["shield", "not_a_class"],
		"relic_affixes": {"shield": {}, "not_a_class": {}},
	}, 12345)
	check("unknown kept relic and class purged",
		m2.kept_relics_by_class.size() == 1
		and str(m2.kept_relics_by_class["shield"]["id"])
			== "keen_edge"
		and int(m2.kept_relics_by_class["shield"]["level"]) == 3,
		m2.kept_relics_by_class)
	check("unknown archive/drafted/adorned/affix ids purged",
		m2.class_relics.get("shield", []) == ["keen_edge"]
		and m2.drafted_relics == ["keen_edge"]
		and m2.adorned_armor == ["shield"]
		and not m2.relic_affixes.has("not_a_class"),
		[m2.class_relics, m2.drafted_relics, m2.adorned_armor])
	m2.migrate_legacy_relics("shield")
	check("control: migration never promotes unknown archive id",
		not m2.kept_relics_by_class.has("phantom"),
		m2.kept_relics_by_class)

	# --- Nemesis main-ability mult persists in meta.
	var m3 = Meta.new()
	var mult_ok := false
	if "main_ability_mult" in m3:
		m3.main_ability_mult = 1.5
		var m4 = Meta.new()
		m4.apply_parsed(m3.to_dict(), 999)
		mult_ok = is_equal_approx(
			float(m4.get("main_ability_mult")), 1.5)
	check("main ability mult survives save roundtrip", mult_ok)
	var m5 = Meta.new()
	check("control: fresh meta main ability mult is 1.0",
		"main_ability_mult" in m5
		and is_equal_approx(float(m5.get("main_ability_mult")), 1.0))

	# --- Lifetime stats fractional carry.
	var state := {}
	for i in 60:
		ClassStats.record(state, "shield", "healing", 0.07)
	check("meat HoT ticks accumulate into lifetime healing",
		int(state["shield"]["healing"]) == 4,
		state.get("shield", {}))
	var state2 := {}
	ClassStats.record(state2, "shield", "damage", 1.0)
	check("control: whole damage records immediately",
		int(state2["shield"]["damage"]) == 1)
	ClassStats.record(state2, "shield", "damage", 0.4)
	check("control: sub-unit alone carries, does not round up",
		int(state2["shield"]["damage"]) == 1)

	# --- Overkill records actual HP lost.
	var host := Node3D.new()
	root.add_child(host)
	var health = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	host.add_child(health)
	health.max_health = 100.0
	health.health = 3.0
	health.armor = 0.0
	var seen := [0.0]
	health.damaged.connect(func(amount: float, _hit: Dictionary) -> void:
		seen[0] = amount)
	var dealt: float = health.take_hit(
		{"damage": 200.0, "kind": "slash", "mode": "melee"})
	check("overkill emits actual HP lost only",
		is_equal_approx(seen[0], 3.0)
		and is_equal_approx(dealt, 3.0), [seen[0], dealt])
	health.health = 100.0
	dealt = health.take_hit(
		{"damage": 30.0, "kind": "slash", "mode": "melee"})
	check("control: ordinary hit records whole amount",
		is_equal_approx(dealt, 30.0), dealt)

	# --- Synergy threats: disposition-aware, boar counts.
	var actor := _body("", "rival", Vector3.ZERO)
	var ally := _body("", "player", Vector3(2, 0, 0))
	var neutral := _body("", "rival", Vector3(3, 0, 0))
	neutral.set_meta("archetype", "archer")
	var boar := _body("boar", "wild", Vector3(4, 0, 0))
	var own_bat := _body("bat", "player", Vector3(3, 0, 1))
	own_bat.set_meta("summoned", true)
	var hooks := {
		"player": func() -> Node3D: return ally,
		"player_health": func() -> Variant: return ally.health_node,
		"rivals": [actor, neutral],
		"creatures": [boar, own_bat],
		"disposition": func(body: Node3D) -> String:
			return "neutral" if body == neutral else "friendly",
		"is_friend_disposition": func(d: String) -> bool:
			return d in ["friendly", "friend"],
	}
	var threat_list: Array = Synergy.threats(actor, ally, [ally], hooks)
	check("boar mauling ally is a synergy threat",
		boar in threat_list, threat_list)
	check("neutral rival and own summon are not threats to player",
		neutral not in threat_list and own_bat not in threat_list,
		threat_list)

	# --- Rival parity stat block carries dropped keys.
	var block: Dictionary = RivalGlue.stat_block(70.0, 1.0, 1.0,
		{"secondary_damage": 0.15, "deadeye_back": 2.0,
			"elusive_bonus": 0.20, "lifesteal_bonus": 0.10},
		{}, 0.05, {})
	check("rival stat block carries secondary/back/elusive/lifesteal",
		is_equal_approx(float(block.get("secondary_damage_scale", 0.0)), 1.15)
		and is_equal_approx(float(block.get("deadeye_back", 0.0)), 2.0)
		and is_equal_approx(float(block.get("elusive_bonus", 0.0)), 0.20)
		and is_equal_approx(float(block.get("lifesteal_bonus", 0.0)), 0.10),
		block)

	# --- Arcade d-pad never clips the screen edge.
	var touch = ArcadeTouch.new()
	root.add_child(touch)
	var btns: Dictionary = touch.buttons(Vector2(1280, 720))
	var left_edge: float = btns["left"][0].x - float(btns["left"][1])
	var bottom_edge: float = btns["down"][0].y + float(btns["down"][1])
	check("arcade d-pad arms stay on screen",
		left_edge >= 0.0 and bottom_edge <= 720.0,
		[left_edge, bottom_edge])

	# --- Live main staging for behavior checks.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 240:
		await process_frame
		if main._rivals.size() >= 3:
			break
	check("main staged with rivals", main._rivals.size() >= 3,
		main._rivals.size())

	# Shadow step with no foe burns no cooldown.
	main._class_id = "phantom"
	main._level = 5
	main.set_meta("lilith_blink_cd", 0.0)
	var saved_rivals: Array = main._rivals.duplicate()
	var saved_creatures: Array = main._creatures.duplicate()
	main._rivals.clear()
	main._creatures.clear()
	main._on_jump()
	var cd_after: float = float(main.get_meta("lilith_blink_cd", 0.0))
	main._rivals = saved_rivals
	main._creatures = saved_creatures
	check("shadow step with no foe burns no cooldown",
		cd_after <= 0.0, cd_after)

	# Turret spares own summons, still targets enemy rival.
	var turret := _body("turret", "player", Vector3.ZERO)
	main._creatures.append(turret)
	var summon := _body("bat", "player", Vector3(2, 0, 0))
	summon.set_meta("summoned", true)
	main._creatures.append(summon)
	var foes: Array = main._foe_candidates(turret)
	check("turret spares own summoned bat",
		summon not in foes, foes.size())
	check("control: turret still targets enemy rivals",
		foes.any(func(f): return f in main._rivals))
	main._creatures.erase(turret)
	main._creatures.erase(summon)

	# Player-team summon spares friendly rival.
	var friend: Node3D = main._rivals[0]
	var entry: Dictionary = main._rival_entry(
		main._rival_name_of(friend))
	var old_disp := str(entry.get("disposition", "enemy"))
	entry["disposition"] = "friendly"
	var summon2 := _body("bat", "player", Vector3(2, 0, 0))
	summon2.set_meta("summoned", true)
	main._creatures.append(summon2)
	var sfoes: Array = main._foe_candidates(summon2)
	check("player summon spares friendly rival",
		friend not in sfoes)
	entry["disposition"] = old_disp
	main._creatures.erase(summon2)

	# Main panel scrollbar gutter reserved: SHOW_ALWAYS.
	var scroll: ScrollContainer = null
	for child in main._panel.get_children():
		if child is ScrollContainer:
			scroll = child
	check("main panel scrollbar gutter always reserved",
		scroll != null and scroll.vertical_scroll_mode
			== ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)

	print("round19: %d FAIL" % failures)
	quit(1 if failures > 0 else 0)
