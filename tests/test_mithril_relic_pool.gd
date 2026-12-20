extends SceneTree
## Mithril smaller/prettier + relic pool doubled 15 -> 30,
## every tag doubled, stats/levels/behavior aligned.
const RelicSynergy := preload("res://game/relic_synergy.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	# Pool doubled, every tag doubled.
	check("pool 30", main._relics.size() == 30, main._relics.size())
	var ids: Array = []
	for r in main._relics: ids.append(r.id)
	var counts: Dictionary = RelicSynergy.count_tags(ids)
	check("every tag doubled",
		counts == {"storm": 6, "auto": 8, "dash": 6, "blood": 4, "crit": 6},
		counts)
	check("every relic tagged described effectful",
		main._relics.all(func(r: Resource) -> bool:
			return RelicSynergy.tag_of(r.id) != "" \
				and str(r.description).length() > 10 \
				and not r.effects.is_empty()))
	check("synergy tiers from new relics",
		RelicSynergy.synergy_tier(["keen_edge", "crit_cascade"], "crit") == 1
		and RelicSynergy.synergy_tier(
			["keen_edge", "crit_cascade", "deadeye_lens"], "crit") == 2)
	# Stats live through grant + recompute.
	var by_id: Dictionary = main._relics_by_id()
	for id in ["keen_edge", "slipstream", "crimson_aegis", "bloodrush",
			"auto_mend"]:  # five total cap is the law
		main._grant_relic(by_id[id])
	check("new stat effects live",
		absf(main._effect("crit_chance") - 0.08) < 0.001
		and absf(main._effect("slipstream_dash_cd") + 0.20) < 0.001
		and main._effect("shield") >= 8.0
		and main._effect("auto_mend") > 0.0,
		[main._effect("crit_chance"), main._effect("slipstream_dash_cd"),
			main._effect("shield")])
	# Kill behavior: crimson shield + bloodrush heal.
	main._player_health.health = main._max_health - 10.0
	var shield_before: float = main._player_health.shield
	var hp_before: float = main._player_health.health
	main._on_relic_kill(true) # rival kill: crimson pays
	check("kill relics shield and heal",
		main._player_health.shield > shield_before
		and main._player_health.health > hp_before,
		[shield_before, main._player_health.shield,
			hp_before, main._player_health.health])
	# Periodic behavior: auto_mend timer fires through orbital tick.
	main._player_health.health = main._max_health - 20.0
	hp_before = main._player_health.health
	main._auto_timers["auto_mend"] = 0.0
	main._tick_orbitals(0.1)
	check("auto mend periodic heal",
		main._player_health.health > hp_before,
		[hp_before, main._player_health.health])
	# Level scaling applies to new relics too (pure totals).
	var totals: Dictionary = RelicSynergy.effect_totals(
		by_id, ["keen_edge"], {"keen_edge": 5})
	check("new relic level stats double",
		absf(float(totals["crit_chance"]) - 0.16) < 0.001, totals)
	# Mithril: smaller tier scale, crystal cluster present.
	main.build_act(1)
	var mithril: Node3D = null
	for node in main._nodes:
		if node.has_meta("mithril"):
			mithril = node
			break
	check("mithril spawns", mithril != null)
	if mithril != null:
		var crystals := 0
		for child in mithril.get_children():
			if "mithril_crystal" in child.name: crystals += 1
		check("mithril smaller pretty cluster",
			absf(mithril.scale.x - 1.12) < 0.001 and crystals == 7,
			[mithril.scale, crystals])
		# Artemis rabbit stacks: 10m bonus, 25m attract, caps 3/4/5.
	check("artemis constants",
		absf(main.ARTEMIS_SPEED_MULT - 1.155) < 0.001
		and main.ARTEMIS_RABBIT_RADIUS == 10.0
		and main.ARTEMIS_RABBIT_BONUS == 0.04
		and main.ARTEMIS_RABBIT_MAX_STACKS == 3
		and main.ARTEMIS_RABBIT_MAX_STACKS_L9 == 5
		and main.RABBIT_ATTRACT_RADIUS == 25.0)
	var Projectile := load("res://addons/combat/projectile.gd")
	var body := Node3D.new()
	root.add_child(body)
	for i in 6: Projectile.apply_chakram_slow(body)
	check("chakram slow cap 3 stacks",
		body.get_meta("chakram_slow_stacks", []).size() == 3
		and absf(Projectile.tick_chakram_slow(body, 0.0) - 0.512) < 0.001,
		body.get_meta("chakram_slow_stacks", []))
	body.queue_free()
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
