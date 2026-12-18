extends SceneTree
## Team Synergy beta (Micheal 2026-12-18): AI Brain class
## synergies, then team synergy. Atlas heroic leaps onto the
## closest friend by death and distance to give his shield.
## Vesta prefers to heal injured rivals within 20 m, not the
## player. Every class inherently helps a friend; a friend
## helps back. No synergy damages its ally.
## Run: godot --headless --fixed-fps 60 -s tests/test_team_synergy.gd

const TeamSynergy := preload("res://game/team_synergy.gd")

var failures := 0
var checks := 0
var main: Node

func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func rival_of(archetype: String) -> Node3D:
	for i in main._rivals.size():
		if main._rival_archetype(i) == archetype:
			return main._rivals[i]
	return null

func set_disp(rival: Node3D, disp: String) -> void:
	main._rival_entry(main._rival_name_of(rival))["disposition"] = disp

func place(body: Node3D, x: float, z: float) -> void:
	body.global_position = Vector3(x, 2.0, z)
	if body is CharacterBody3D:
		body.velocity = Vector3.ZERO

func set_frac(rival: Node3D, frac: float) -> void:
	rival.health_node.shield = 0.0
	rival.health_node.shield_max = 0.0
	rival.health = rival.max_health * frac

## Park everyone far away at full HP with synergy on cooldown,
## then arm only the actor under test.
func stage(actor: Node3D) -> void:
	var slot := 0
	for rival in main._rivals:
		set_frac(rival, 1.0)
		rival.brain.enabled = true
		rival.set_meta("synergy_cd", 999.0)
		rival.set_meta("synergy_leap_left", 0.0)
		rival.set_meta("stun_left", 0.0)
		rival.set_meta("slow_left", 0.0)
		place(rival, 40.0 + slot * 3.0, 40.0)
		slot += 1
	main._player_health.shield = 0.0
	main._player_health.shield_max = 0.0
	main._player_health.health = main._max_health
	main._health = main._max_health
	place(main._player, -40.0, -40.0)
	actor.set_meta("synergy_cd", 0.0)
	main._synergy_tick_left = 0.0

func tick() -> void:
	main._synergy_tick_left = 0.0
	main._tick_team_synergy(0.016)

func _init() -> void:
	# Pure policy: all nine classes, death-and-distance pick.
	check("nine class synergies defined",
		TeamSynergy.SYNERGIES.size() == 9
		and TeamSynergy.ARCHETYPES.all(func(a: String) -> bool:
			return not TeamSynergy.synergy_for(a).is_empty()))
	check("death beats distance in ally score",
		TeamSynergy.ally_score(0.10, 18.0)
			> TeamSynergy.ally_score(0.50, 3.0)
		and TeamSynergy.ally_score(0.50, 3.0)
			> TeamSynergy.ally_score(0.50, 9.0))
	var pick: Dictionary = TeamSynergy.pick_ally("shield", [
		{"node": "scratched_close", "hp_frac": 0.50, "dist": 3.0},
		{"node": "dying_far", "hp_frac": 0.10, "dist": 18.0},
		{"node": "healthy", "hp_frac": 1.0, "dist": 1.0}])
	check("atlas pick is dying far friend", pick.get("node") == "dying_far", pick)
	check("vesta range is 20m, ally side always rivals",
		TeamSynergy.VESTA_RANGE == 20.0
		and TeamSynergy.ally_side("healer", "friend") == "rivals"
		and TeamSynergy.ally_side("shield", "friend") == "player"
		and TeamSynergy.ally_side("shield", "enemy") == "rivals"
		and TeamSynergy.ally_side("shield", "neutral") == "rivals")
	check("vesta pick refuses past 20m",
		TeamSynergy.pick_ally("healer",
			[{"node": "far", "hp_frac": 0.2, "dist": 20.1}]).is_empty()
		and not TeamSynergy.pick_ally("healer",
			[{"node": "edge", "hp_frac": 0.2, "dist": 20.0}]).is_empty())

	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._run_over = false
	check("nightmare roster all nine for synergy proof",
		main._rivals.size() == 9, main._rivals.size())
	for rival in main._rivals:
		set_disp(rival, "enemy")

	# Atlas friend: leaps onto the player, shields, slams foe.
	var atlas := rival_of("shield")
	var mara := rival_of("archer")
	set_disp(atlas, "friend")
	stage(atlas)
	place(main._player, 0.0, 0.0)
	main._player_health.health = main._max_health * 0.30
	main._health = main._player_health.health
	place(atlas, 12.0, 0.0)
	place(mara, 3.0, 0.0)
	var mara_hp: float = mara.health
	tick()
	check("atlas friend leaps toward player",
		str(atlas.get_meta("synergy_last_action", "")) == "shield_leap"
		and atlas.get_meta("synergy_last_ally") == main._player
		and atlas.velocity.x < 0.0 and atlas.velocity.y > 0.0
		and float(atlas.get_meta("synergy_cd", 0.0)) > 9.0,
		[atlas.velocity, atlas.get_meta("synergy_cd", 0.0)])
	var player_hp: float = main._player_health.health
	main._tick_team_synergy(0.9)
	check("atlas landing shields player, slams foe, spares player",
		main._player_health.shield >= TeamSynergy.ATLAS_SHIELD
		and main._player_health.health == player_hp
		and mara.health < mara_hp
		and float(mara.get_meta("stun_left", 0.0)) > 0.0,
		[main._player_health.shield, mara.health, mara_hp])

	# Vesta enemy: heals injured rival in 20m, not the player.
	var vesta := rival_of("healer")
	var bram := rival_of("bomber")
	set_disp(atlas, "enemy")
	stage(vesta)
	place(vesta, 0.0, 20.0)
	place(bram, 10.0, 20.0)
	set_frac(bram, 0.40)
	place(main._player, 2.0, 20.0)
	main._player_health.health = main._max_health * 0.10
	var bram_before: float = bram.health
	var player_before: float = main._player_health.health
	tick()
	check("vesta heals injured rival not player",
		bram.health > bram_before + bram.max_health * 0.15
		and bram.health_node.shield >= TeamSynergy.VESTA_BUBBLE
		and main._player_health.health == player_before
		and str(vesta.get_meta("synergy_last_action", "")) == "heal_rival",
		[bram_before, bram.health, main._player_health.health])
	var bram_after: float = bram.health
	tick()
	check("vesta heal cooldown, no double heal",
		bram.health == bram_after
		and float(vesta.get_meta("synergy_cd", 0.0)) > 9.0)
	# Past 20m she does not reach.
	stage(vesta)
	place(vesta, 0.0, 20.0)
	place(bram, 25.0, 20.0)
	set_frac(bram, 0.40)
	bram_before = bram.health
	tick()
	check("vesta does not heal past 20m", bram.health == bram_before)

	# Every other class peels a foe off a hurt ally, ally safe.
	for archetype in ["archer", "climber", "bomber", "mage",
			"phantom", "monk", "starfall"]:
		var actor := rival_of(archetype)
		var ally := rival_of("shield") if archetype != "shield" \
			else rival_of("archer")
		stage(actor)
		place(ally, 0.0, -20.0)
		set_frac(ally, 0.50)
		place(main._player, 2.0, -20.0)
		main._player.set_meta("stun_left", 0.0)
		main._player.set_meta("slow_left", 0.0)
		place(actor, 8.0, -20.0)
		var ally_hp: float = ally.health
		var threat_hp: float = main._player_health.health
		tick()
		var peeled: bool = main._player_health.health < threat_hp \
			or float(main._player.get_meta("stun_left", 0.0)) > 0.0 \
			or float(main._player.get_meta("slow_left", 0.0)) > 0.0
		check(archetype + " synergy peels foe, ally unhurt",
			peeled and ally.health == ally_hp
			and str(actor.get_meta("synergy_last_action", "")) != ""
			and float(actor.get_meta("synergy_cd", 0.0)) > 0.0,
			[main._player_health.health, threat_hp,
				main._player.get_meta("stun_left", 0.0),
				main._player.get_meta("slow_left", 0.0),
				actor.get_meta("synergy_last_action", "")])
		# Brain must not immediately hunt the ally it just helped.
		check(archetype + " brain spares helped ally",
			ally not in main._foe_candidates(actor))

	# Player inherent, both directions of the proof pair.
	set_disp(atlas, "friend")
	stage(atlas)
	place(main._player, 0.0, 0.0)
	place(atlas, 3.0, 0.0)
	set_frac(atlas, 0.50)
	var friend_hp: float = atlas.health
	main._shield_slam()
	check("player atlas leap shields friend, no friendly slam",
		atlas.health == friend_hp
		and atlas.health_node.shield >= TeamSynergy.ATLAS_SHIELD,
		[atlas.health, friend_hp, atlas.health_node.shield])
	main._class_id = "healer"
	place(atlas, 3.0, 0.0)
	set_frac(atlas, 0.50)
	friend_hp = atlas.health
	main._class_dash_tech()
	check("player vesta hearth heals and bubbles friend",
		atlas.health > friend_hp
		and atlas.health_node.shield >= TeamSynergy.VESTA_BUBBLE,
		[atlas.health, friend_hp, atlas.health_node.shield])
	main._class_id = "shield"

	print("team synergy pin: %d PASS %d FAIL" % [checks - failures, failures])
	quit(1 if failures > 0 else 0)
