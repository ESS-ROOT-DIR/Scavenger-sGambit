extends SceneTree
## Rival relic procs + heirloom consumers + safe area +
## dormant quarantine pin (2026-12-18). Rivals draft real
## relics and the relics fire; all ten heirloom effects
## have consumers; touch cluster and HUD anchor inside
## the display safe rect; dormant modules are registered,
## callerless in shipped code, and excluded from exports.
## Run: godot --headless --fixed-fps 60 -s tests/test_rival_procs_heirlooms_safe_dormant.gd

const Procs := preload("res://addons/rival_relic_procs/rival_relic_procs.gd")
const Glue := preload("res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
const Heirlooms := preload("res://game/heirlooms.gd")
const SafeArea := preload("res://game/safe_area_cluster.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Timed procs: fresh draft never fires instantly, fires
	# on cooldown, resets, Overcharge doubles the rate.
	var owned := ["stormcallers_crown", "auto_nova"]
	var tick: Dictionary = Procs.tick_timers(owned, {}, 0.1)
	check("timed procs start on full cooldown",
		tick["fired"].is_empty()
		and absf(float(tick["timers"]["storm_crown"]) - 2.9) < 0.001)
	tick = Procs.tick_timers(owned, tick["timers"], 2.9)
	check("storm crown fires at 3s and resets",
		tick["fired"] == ["storm_crown"]
		and float(tick["timers"]["storm_crown"]) == 3.0, tick)
	var fast: Dictionary = Procs.tick_timers(
		["auto_lance", "proc_doubler"], {}, 3.0)
	check("overcharge doubles rival proc rate",
		fast["fired"] == ["auto_lance"], fast)
	check("stat-only relics schedule nothing",
		Procs.tick_timers(["keen_edge"], {}, 99.0)["fired"].is_empty())

	# Hit procs at player numbers; chain never re-procs.
	var plan := Procs.hit_plan(
		["blood_pact", "static_core", "crit_explosion",
			"stormglass_lens", "deadeye_lens", "crit_cascade",
			"tempest_heart"], 40.0, true, false, 4)
	check("hit plan lifesteal chain blast slows tempest dash",
		float(plan["lifesteal"]) == 3.0
		and int(plan["chain_bounces"]) == 4
		and bool(plan["crit_blast"])
		and float(plan["slow_seconds"]) == 2.0
		and bool(plan["tempest_strike"])
		and bool(plan["dash_refresh"]), plan)
	var chained := Procs.hit_plan(
		["blood_pact", "static_core", "tempest_heart"],
		20.0, false, true, 4)
	check("chain hits never re-proc",
		float(chained["lifesteal"]) == 0.0
		and int(chained["chain_bounces"]) == 0
		and not bool(chained["tempest_strike"]), chained)
	check("dash and kill plans",
		bool(Procs.dash_plan(["dash_nova", "blink_strike"])["nova"])
		and bool(Procs.dash_plan(["blink_strike"])["blink_strike"])
		and float(Procs.dash_plan(["dash_aegis"])["aegis_shield"]) == 12.0
		and float(Procs.kill_plan(
			["bloodrush", "vampiric_swarm", "crimson_aegis"])["heal"]) == 7.0
		and bool(Procs.kill_plan(["vampiric_swarm"])["summon_bat"])
		and Procs.orbital_blades(["orbiting_blades"]) == 3)

	# Stat relic effects fold into the rival stat block.
	var block := Glue.stat_block(100.0, 1.0, 1.0,
		{"crit_mult": 0.25, "projectile_speed": 0.2,
			"dash_cooldown": -0.2, "dash_chance": 0.1,
			"ambush": 1.5, "shield": 15.0}, {}, 0.05, {})
	check("stat block consumes crit projectile dash ambush shield",
		absf(float(block["crit_mult_bonus"]) - 0.25) < 0.001
		and absf(float(block["projectile_speed_mult"]) - 1.2) < 0.001
		and absf(float(block["dash_cooldown_scale"]) - 0.8) < 0.001
		and absf(float(block["dash_chance"]) - 0.1) < 0.001
		and absf(float(block["back_attack_bonus"]) - 0.5) < 0.001
		and float(block["shield"]) == 15.0, block)

	# Main dispatch is wired, not just planned. The
	# applying mass lives in the toolkit now; main keeps
	# thin wrappers and the call sites.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	var procs_text := FileAccess.get_file_as_string(
		"res://addons/rival_relic_procs/rival_relic_procs.gd")
	var damage_text := FileAccess.get_file_as_string(
		"res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
	check("rival proc dispatch wired in main",
		"_tick_rival_relic_procs(delta)" in main_text
		and "rival.dashed.connect(_on_rival_dashed" in main_text
		and "\"_rival_relic_hit_procs\"" in main_text
		and "[dealer, body, amount, hit])" in damage_text
		and "_rival_relic_kill(rival.health_node.last_attacker"
			in main_text
		and "RivalRelicProcs.tick_all" in main_text
		and "tick_orbitals(rival, owned, delta, hooks)"
			in procs_text)

	# Heirlooms: all ten wired, every consumer site present.
	var all := Heirlooms.new_state()
	for family in Heirlooms.FAMILIES:
		for i in int(Heirlooms.FAMILIES[family]["need"]):
			Heirlooms.bring_home(all, [family], true)
	check("all ten heirlooms forged and wired",
		all["heirlooms"].size() == 10
		and Heirlooms.progress(all).filter(
			func(r: Dictionary) -> bool: return r["wired"]).size() == 10)
	var projectile_text := FileAccess.get_file_as_string(
		"res://addons/combat/projectile.gd")
	check("heirloom consumers present",
		'has_heirloom("wooden_sword")' in main_text
		and '["dagger"]' in damage_text
		and 'has_heirloom("sword")' in main_text
		and 'has_heirloom("bow")' in main_text
		and 'has_heirloom("axe")' in main_text
		and 'has_heirloom("pickaxe")' in main_text
		and '["arc_staff"]' in damage_text
		and '["greatsword"]' in damage_text
		and 'has_heirloom("chakram")' in main_text
		and 'has_heirloom("repeater_crossbow")' in main_text
		and '"projectile_pierce"' in projectile_text
		and '"explosive_bolt"' in projectile_text)

	# Safe area: zero insets are the approved geometry,
	# insets move the anchor, rect math is exact.
	var specs := {"attack": {"radius": 62.0,
		"offset": Vector2(-240, -110)}}
	var vp := Vector2(1280, 720)
	var zero := SafeArea.anchored_buttons(specs, vp,
		{"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0})
	check("zero insets keep approved cluster geometry",
		zero["attack"][0] == vp + Vector2(-240, -110)
		and float(zero["attack"][1]) == 62.0, zero)
	var inset := SafeArea.anchored_buttons(specs, vp,
		{"left": 0.0, "top": 0.0, "right": 80.0, "bottom": 40.0})
	check("right bottom insets move cluster inside safe rect",
		inset["attack"][0] == vp + Vector2(-320, -150), inset)
	var derived := SafeArea.insets_from_safe_rect(vp,
		Rect2(80, 0, 1120, 680))
	check("insets derive from safe rect",
		float(derived["left"]) == 80.0
		and float(derived["right"]) == 80.0
		and float(derived["bottom"]) == 40.0, derived)
	var touch_text := FileAccess.get_file_as_string(
		"res://game/touch_controls.gd")
	check("touch cluster and hud wired to safe area",
		"SafeAreaCluster.anchored_buttons" in touch_text
		and "get_display_safe_area" in touch_text
		and "func _apply_safe_area()" in main_text
		and "NOTIFICATION_WM_SIZE_CHANGED" in main_text
		and "NOTIFICATION_RESIZED" in touch_text)

	# Dormant quarantine: registry, callerless, excluded.
	var registry := FileAccess.get_file_as_string(
		"res://docs/DORMANT_QUARANTINE.md")
	var quarantined: Array = []
	for line in registry.split("\n"):
		if line.begins_with("| `"):
			quarantined.append(line.split("`")[1])
	check("quarantine registry lists 60 modules",
		quarantined.size() == 60, quarantined.size())
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	var excluded_everywhere := true
	for path in quarantined:
		if presets.count(path + "*") < 3:
			excluded_everywhere = false
	check("quarantined modules excluded from every preset",
		excluded_everywhere)
	var shipped := _shipped_sources(quarantined)
	var callerless := true
	var offenders: Array = []
	for path in quarantined:
		for source_path in shipped:
			# Exact preload path: gear_affixes.gd is not
			# the quarantined affixes.gd. Same-directory
			# relative preload counts too (round fourteen:
			# preload("affixes.gd") from game/ revives the
			# quarantined file while excluded from export).
			var exact: bool = ("res://" + str(path)) in shipped[source_path]
			var same_dir := str(source_path).get_base_dir() == str(path).get_base_dir()
			var rel_needle := 'preload("' + str(path).get_file() + '")'
			var relative: bool = same_dir and rel_needle in shipped[source_path]
			if exact or relative:
				callerless = false
				offenders.append(path + " <- " + source_path)
	check("quarantined modules have no shipped caller",
		callerless, offenders)
	check("safe area module revived out of quarantine",
		"game/safe_area_cluster.gd" not in quarantined
		and "safe_area_cluster.gd" in touch_text)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

## Shipped source text by path, quarantined files excluded
## (a quarantined module referencing another is still
## dormant). Tests and docs are not shipped callers.
func _shipped_sources(quarantined: Array) -> Dictionary:
	var out := {}
	for root in ["res://game", "res://addons", "res://data"]:
		_collect(root, quarantined, out)
	out["project.godot"] = FileAccess.get_file_as_string(
		"res://project.godot")
	return out

func _collect(dir_path: String, quarantined: Array,
		out: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var path := dir_path + "/" + entry
		if dir.current_is_dir():
			if entry not in [".", ".."]:
				_collect(path, quarantined, out)
		elif entry.ends_with(".gd") or entry.ends_with(".tscn") \
				or entry.ends_with(".tres") \
				or entry.ends_with(".cfg"):
			var rel := path.trim_prefix("res://")
			if rel not in quarantined:
				out[rel] = FileAccess.get_file_as_string(path)
		entry = dir.get_next()
	dir.list_dir_end()
