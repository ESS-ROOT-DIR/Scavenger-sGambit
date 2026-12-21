extends SceneTree
## Bubble sources (Micheal 2026-12-19): Artemis bubble,
## attacking Iris bubble, Atlas early bubble. Atlas gets
## no early self bubble, Bulwark is his own 50 bubble
## at L10 only, friend bubble capped with no regen,
## Merlin keeps his inherent
## bubble, rival shield comes only from relic totals.
const AutoLevels := preload("res://game/auto_levels.gd")
const Health := preload("res://addons/combat/health.gd")
const Synergy := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
const RivalGlue := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Early self bubble: Atlas and Artemis zero, every
	# class zero except Merlin (positive control).
	var zero_ok := true
	for id in AutoLevels.CLASSES:
		if id != "mage" and AutoLevels.base_bubble(id) != 0.0:
			zero_ok = false
	check("atlas artemis no early self bubble", zero_ok)
	check("merlin inherent bubble positive control",
		AutoLevels.base_bubble("mage") == 20.0)
	# Auto-level shield effects: Atlas self shield is
	# Bulwark 50 at L10 only, Artemis never, Merlin L4.
	check("atlas bulwark shield level10 only",
		AutoLevels.effect("shield", 9, "shield") == 0.0
		and AutoLevels.effect("shield", 10, "shield") == 50.0)
	check("artemis auto levels grant no shield",
		AutoLevels.effect("archer", 10, "shield") == 0.0
		and AutoLevels.effect("mage", 4, "shield") == 20.0)
	# Rival stat block: Iris with no relic shield totals
	# gets zero bubble; crimson totals are the source.
	var plain := RivalGlue.stat_block(140.0, 1.0, 1.0,
		{}, AutoLevels.totals("shield", 1), 0.05, {})
	var crimson := RivalGlue.stat_block(140.0, 1.0, 1.0,
		{"shield": 15.0}, {}, 0.05, {})
	check("iris no bubble without relic shield",
		float(plain["shield"]) == 0.0
		and float(crimson["shield"]) == 15.0,
		[plain["shield"], crimson["shield"]])
	# Synergy/Bulwark bubble: tops up to cap, never
	# stacks past it, shield_max untouched, no regen
	# after damage and a long wait.
	var body := Node3D.new()
	root.add_child(body)
	var health := Health.new()
	health.name = "Health"
	health.max_health = 100.0
	body.add_child(health)
	health.health = 100.0
	var hooks := {"player": func() -> Node3D: return body,
		"player_health": func() -> Variant: return health}
	Synergy.shield(body, 20.0, hooks)
	check("friend bubble tops up to cap",
		health.shield == 20.0 and health.shield_max == 0.0,
		[health.shield, health.shield_max])
	Synergy.shield(body, 20.0, hooks)
	check("friend bubble never stacks past cap",
		health.shield == 20.0, health.shield)
	health.take_hit({"damage": 12.0, "kind": "blunt",
		"mode": "melee", "team": "enemy", "from": null})
	var after_hit := health.shield
	health._physics_process(30.0)
	check("friend bubble does not regen",
		after_hit < 20.0 and health.shield == after_hit,
		[after_hit, health.shield])
	# Positive control: a real shield_max bubble does
	# regen, so the no-regen check can tell the apart.
	health.add_shield(10.0)
	# Own pools: synergy bubble never regens, the
	# inherent pool regens itself. Drain both, then
	# only inherent comes back.
	health.shield = 0.0
	var regen_before := health.shield
	health._physics_process(30.0)
	check("shield_max bubble regens positive control",
		health.shield > regen_before,
		[regen_before, health.shield])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
