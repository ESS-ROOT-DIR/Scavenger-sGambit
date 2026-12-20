extends SceneTree
## Round thirty-three (Micheal 2026-12-20): "Artemis
## always retaliates, but only from the front, can't
## retaliate back hits." Front arc = facing dot > 0.5,
## the same front gate generic retaliation already uses
## (within 60 degrees of facing; side and back excluded,
## shaping named in docs/GAPS_ROUND33.md).
const Kit := preload(
	"res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
var failures := 0

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	func take_hit(_hit: Dictionary) -> void: pass
class FakeBrain:
	extends RefCounted
	var enabled := true
	var _cached_foe: Variant = null
class FakeWeapon:
	extends Resource
	var title := ""
	var mode := "melee"
	var reach := 1.8
class FakeAttacker:
	extends Node3D
	var weapon: Resource
	var damage_scale := 1.0
	var next_hit_flags: Dictionary = {}
	var next_swing_resolve := Callable()
	var _wait := 0.0
	var swung_with: Array = []
	func attack(_to: Vector3) -> bool:
		swung_with.append(str(weapon.title) if weapon else "")
		return true
class FakeBody:
	extends CharacterBody3D
	var alive := true
	var kind := ""
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
	var attacker := FakeAttacker.new()
	var own_weapon: Resource
	var pressed := 0
	func press_attack() -> void: pressed += 1
	func best_weapon() -> Resource: return own_weapon

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func body_at(pos: Vector3) -> FakeBody:
	var b := FakeBody.new()
	b.position = pos
	get_root().add_child(b)
	return b

func _init() -> void:
	await process_frame
	var dagger := FakeWeapon.new()
	dagger.title = "Stone Dagger"
	var bow_w := FakeWeapon.new()
	bow_w.title = "Hunting Bow"
	bow_w.mode = "projectile"
	bow_w.reach = 16.0
	# Player Artemis faces -Z (facing_yaw 0).
	var player := body_at(Vector3.ZERO)
	var foe := body_at(Vector3(0, 0, -1.2))
	var p_attacker := FakeAttacker.new()
	p_attacker.weapon = bow_w
	p_attacker._wait = 5.0
	var rivals: Array = []
	var hooks := {
		"host": Node.new(),
		"player": func() -> Node3D: return player,
		"player_attacker": func() -> Node: return p_attacker,
		"rivals": rivals, "creatures": [],
		"best_weapon": func() -> Resource: return bow_w,
		"inherent_dagger": func() -> Resource: return dagger,
		"rival_inherent_dagger": func(_b: Node3D) -> Resource:
			return dagger,
		"damage_scale": func(_w: Resource) -> float: return 1.0,
		"is_friendly": func(_b: Node3D) -> bool: return false,
		"is_monk_body": func(_b: Node3D) -> bool: return false,
	}
	var state := {"started": true, "run_over": false,
		"class_id": "archer", "facing_yaw": 0.0,
		"cdr_mult": 1.0, "level": 1}
	# Front hit, bow in hand: dagger answers (control).
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("player Artemis front hit retaliates dagger",
		p_attacker.swung_with == ["Stone Dagger"],
		p_attacker.swung_with)
	# Front arc edge inside 60 degrees (dot 0.64): answers.
	p_attacker.swung_with.clear()
	foe.position = Vector3(0.92, 0, -0.77)
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("player Artemis front-arc edge retaliates",
		p_attacker.swung_with == ["Stone Dagger"],
		p_attacker.swung_with)
	# Side hit (dot 0): no retaliation.
	p_attacker.swung_with.clear()
	foe.position = Vector3(1.2, 0, 0)
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("player Artemis side hit no retaliation",
		p_attacker.swung_with.is_empty(), p_attacker.swung_with)
	# Back hit (dot -1): no retaliation, the ruling.
	foe.position = Vector3(0, 0, 1.2)
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("player Artemis back hit no retaliation",
		p_attacker.swung_with.is_empty(), p_attacker.swung_with)
	# Hit-attempted law holds from the front: zero-damage
	# attempt still counters.
	foe.position = Vector3(0, 0, -1.2)
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, state, hooks)
	check("front hit-attempted still counters at zero damage",
		p_attacker.swung_with == ["Stone Dagger"],
		p_attacker.swung_with)
	# Rival Artemis faces -Z.
	var mara := body_at(Vector3(10, 0, 0))
	mara.set_meta("archetype", "archer")
	mara.own_weapon = bow_w
	mara.attacker.weapon = bow_w
	mara.attacker._wait = 5.0
	rivals.append(mara)
	var striker := body_at(Vector3(10, 0, -1.2))
	Kit.react(0.0, {"from": striker, "mode": "melee"},
		mara, state, hooks)
	check("rival Artemis front hit retaliates dagger",
		mara.attacker.swung_with == ["Stone Dagger"],
		mara.attacker.swung_with)
	mara.attacker.swung_with.clear()
	striker.position = Vector3(11.2, 0, 0)
	Kit.react(0.0, {"from": striker, "mode": "melee"},
		mara, state, hooks)
	check("rival Artemis side hit no retaliation",
		mara.attacker.swung_with.is_empty(),
		mara.attacker.swung_with)
	striker.position = Vector3(10, 0, 1.2)
	Kit.react(0.0, {"from": striker, "mode": "melee"},
		mara, state, hooks)
	check("rival Artemis back hit no retaliation",
		mara.attacker.swung_with.is_empty(),
		mara.attacker.swung_with)
	# Control: Atlas back-only retaliation unchanged.
	var atlas_state := state.duplicate()
	atlas_state["class_id"] = "shield"
	var sword := FakeWeapon.new()
	sword.title = "Sword"
	hooks["best_weapon"] = func() -> Resource: return sword
	p_attacker.weapon = sword
	p_attacker.swung_with.clear()
	foe.position = Vector3(0, 0, 1.2)
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, atlas_state, hooks)
	check("control Atlas back hit still retaliates",
		p_attacker.swung_with == ["Sword"],
		p_attacker.swung_with)
	p_attacker.swung_with.clear()
	foe.position = Vector3(0, 0, -1.2)
	Kit.react(0.0, {"from": foe, "mode": "melee"},
		player, atlas_state, hooks)
	check("control Atlas front hit no retaliation",
		p_attacker.swung_with.is_empty(), p_attacker.swung_with)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
