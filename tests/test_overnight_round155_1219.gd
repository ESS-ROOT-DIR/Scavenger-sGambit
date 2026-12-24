extends SceneTree
## Round one hundred fifty-five (Micheal 2026-12-24):
## adoption slice two, junk-input guards ported from
## Godot Spike into status_effects, stun_gate, and
## slow_toolkit. Guards only, never whole files:
## settled Scavenger behavior (kill credit, Ascension
## immunity, stun freedom ICD, beam decay, vines
## grade, trap/disengage/fire stacking) is pinned
## beside every junk refusal.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const Health := preload(
	"res://addons/combat/health.gd")
const StatusEffects := preload(
	"res://addons/status_effects/status_effects.gd")
const StunGate := preload(
	"res://addons/stun_gate/stun_gate.gd")
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func near(a: float, b: float, eps: float = 0.01) -> bool:
	return absf(a - b) < eps

func make_body(hp: float = 50.0) -> Node3D:
	var body := Node3D.new()
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 100.0
	root.add_child(body)
	body.add_child(health)
	health.health = hp
	var se: Node = StatusEffects.new()
	se.name = "StatusEffects"
	body.add_child(se)
	return body

func se_of(body: Node) -> Node:
	return body.get_node("StatusEffects")

func hp_of(body: Node) -> float:
	return float(body.get_node("Health").health)

func _init() -> void:
	var src := Node3D.new()
	root.add_child(src)
	var src2 := Node3D.new()
	root.add_child(src2)

	# --- status_effects junk ---
	var body := make_body()
	var se := se_of(body)
	se.apply_stack("poison", -5.0, 5.0, src, 5, false)
	se._process(1.0)
	check("negative dps refused, no heal",
		int(se.stacks.get("poison", 0)) == 0
		and near(hp_of(body), 50.0),
		[se.stacks, hp_of(body)])
	se.apply_stack("poison", NAN, 5.0, src, 5, false)
	se.apply_stack("poison", INF, 5.0, src, 5, false)
	se.apply_stack("poison", 5.0, NAN, src, 5, false)
	se.apply_stack("poison", 5.0, INF, src, 5, false)
	se.apply_stack("poison", 5.0, -1.0, src, 5, false)
	se.apply_stack("", 5.0, 5.0, src, 5, false)
	se.apply_stack("poison", 5.0, 5.0, src, 0, false)
	se._process(1.0)
	check("nan inf junk refused, health untouched",
		int(se.stacks.get("poison", 0)) == 0
		and near(hp_of(body), 50.0)
		and se.credit_source("poison") == null,
		[se.stacks, hp_of(body)])
	# Junk reapply changes nothing, credit included.
	se.apply_stack("poison", 2.0, 5.0, src, 5, false, "player")
	se.apply_stack("poison", NAN, 5.0, src2, 5, false)
	se.apply_stack("poison", -9.0, 5.0, src2, 5, false)
	check("junk reapply keeps stack and credit",
		int(se.stacks.get("poison", 0)) == 1
		and se.credit_source("poison") == src,
		se.stacks)
	# Zero-dps slow-only entry stays legal, credits nobody.
	var body2 := make_body()
	var se2 := se_of(body2)
	se2.apply_stack("bleed", 0.0, 5.0, src, 5, true)
	se2._process(1.0)
	check("zero dps slow-only legal, no damage no credit",
		int(se2.stacks.get("bleed", 0)) == 1
		and se2.slow_stacks("bleed") == 1
		and near(hp_of(body2), 50.0)
		and se2.credit_source("bleed") == null,
		[se2.stacks, hp_of(body2)])
	# Settled: real poison ticks, player stack wins credit.
	var body3 := make_body(10.0)
	var se3 := se_of(body3)
	se3.apply_stack("poison", 4.0, 5.0, src2, 5, false)
	se3.apply_stack("poison", 4.0, 5.0, src, 5, false, "player")
	se3._process(1.0)
	check("settled poison ticks, player credit wins",
		near(hp_of(body3), 2.0)
		and se3.credit_source("poison") == src,
		hp_of(body3))
	# Settled: Ascension immunity refuses DoT.
	var body4 := make_body()
	body4.set_meta("ascent_until", GameClock.now() + 60.0)
	se_of(body4).apply_stack("bleed", 5.0, 5.0, src, 5, true)
	check("ascension refuses status stack",
		int(se_of(body4).stacks.get("bleed", 0)) == 0)
	# Junk delta moves nothing.
	var body5 := make_body()
	var se5 := se_of(body5)
	se5.apply_stack("poison", 4.0, 5.0, src, 5, false)
	se5._process(NAN)
	se5._process(INF)
	se5._process(-1.0)
	check("junk delta ticks nothing",
		near(hp_of(body5), 50.0)
		and int(se5.stacks.get("poison", 0)) == 1,
		hp_of(body5))

	# --- stun_gate junk ---
	var b := Node3D.new()
	root.add_child(b)
	check("nan stun refused",
		not StunGate.apply(b, NAN)
		and float(b.get_meta("stun_left", 0.0)) == 0.0)
	check("inf stun refused, no permanent lock",
		not StunGate.apply(b, INF)
		and float(b.get_meta("stun_left", 0.0)) == 0.0
		and float(b.get_meta("stun_icd_left", 0.0)) == 0.0)
	check("negative stun refused",
		not StunGate.apply(b, -2.0))
	# Settled: one stun lands, ICD refuses refresh.
	check("settled stun lands with freedom icd",
		StunGate.apply(b, 2.0)
		and near(float(b.get_meta("stun_left", 0.0)), 2.0)
		and near(float(b.get_meta("stun_icd_left", 0.0)), 4.0))
	check("settled icd refuses refresh",
		not StunGate.apply(b, 5.0)
		and near(float(b.get_meta("stun_left", 0.0)), 2.0))
	StunGate.tick(b, NAN)
	StunGate.tick(b, -10.0)
	StunGate.tick(b, INF)
	check("junk tick moves no icd clock",
		near(float(b.get_meta("stun_icd_left", 0.0)), 4.0),
		b.get_meta("stun_icd_left", 0.0))
	StunGate.tick(b, 4.0)
	check("settled icd expiry frees next stun",
		StunGate.apply(b, 1.0))
	# Poisoned meta self-heals instead of locking.
	var b2 := Node3D.new()
	root.add_child(b2)
	b2.set_meta("stun_icd_left", NAN)
	b2.set_meta("stun_left", INF)
	check("poisoned stun meta self-heals",
		StunGate.apply(b2, 1.5)
		and near(float(b2.get_meta("stun_left", 0.0)), 1.5),
		b2.get_meta("stun_left", 0.0))
	# Settled: Ascension immunity refuses stun.
	var b3 := Node3D.new()
	root.add_child(b3)
	b3.set_meta("ascent_until", GameClock.now() + 60.0)
	check("ascension refuses stun",
		not StunGate.apply(b3, 2.0)
		and float(b3.get_meta("stun_left", 0.0)) == 0.0)

	# --- slow_toolkit junk ---
	var s := Node3D.new()
	root.add_child(s)
	check("nan slow refused",
		not SlowToolkit.apply(s, NAN, 0.5)
		and float(s.get_meta("slow_left", 0.0)) == 0.0)
	check("inf slow refused, no permanent slow",
		not SlowToolkit.apply(s, INF, 0.5)
		and float(s.get_meta("slow_left", 0.0)) == 0.0)
	check("nan amount refused",
		not SlowToolkit.apply(s, 2.0, NAN))
	check("zero amount refused, slot unstamped",
		not SlowToolkit.apply(s, 2.0, 0.0)
		and float(s.get_meta("slow_left", 0.0)) == 0.0)
	# Settled: stronger live slow outlasts weaker.
	check("settled slow stamps whole slot",
		SlowToolkit.apply(s, 5.0, 0.9, false, "cold")
		and near(float(s.get_meta("slow_amount", 0.0)), 0.9)
		and str(s.get_meta("slow_kind", "")) == "cold")
	check("settled weaker shorter slow refused",
		not SlowToolkit.apply(s, 2.0, 0.5)
		and near(float(s.get_meta("slow_amount", 0.0)), 0.9))
	check("settled longer slow replaces",
		SlowToolkit.apply(s, 9.0, 0.5)
		and near(float(s.get_meta("slow_left", 0.0)), 9.0))
	# Junk cannot erase a live slow by outlasting it.
	check("junk slow cannot erase live slow",
		not SlowToolkit.apply(s, INF, 0.1)
		and not SlowToolkit.apply(s, 99.0, NAN)
		and near(float(s.get_meta("slow_left", 0.0)), 9.0))
	# Stacking junk refused, settled stacking multiplies.
	var s2 := Node3D.new()
	root.add_child(s2)
	check("stacking junk refused",
		not SlowToolkit.apply_stacking(s2, "trap", NAN, 0.5)
		and not SlowToolkit.apply_stacking(s2, "trap", INF, 0.5)
		and not SlowToolkit.apply_stacking(s2, "trap", 2.0, NAN)
		and not SlowToolkit.apply_stacking(s2, "trap", 2.0, 0.0)
		and not SlowToolkit.apply_stacking(s2, "bogus", 2.0, 0.5))
	check("settled trap disengage fire stack",
		SlowToolkit.apply_stacking(s2, "trap", 5.0, 0.5)
		and SlowToolkit.apply_stacking(s2, "disengage", 5.0, 0.5)
		and SlowToolkit.apply_stacking(s2, "fire", 5.0, 0.5)
		and near(SlowToolkit.tick_stacking_mult(s2, 0.1),
			0.125, 0.001),
		SlowToolkit.tick_stacking_mult(s2, 0.0))
	# Beam decay settled: 5 stacks read 25% then decay.
	var s3 := Node3D.new()
	root.add_child(s3)
	SlowToolkit.apply_stacking(s3, "beam", 5.0, 0.25)
	check("settled beam decay grades down",
		near(SlowToolkit.tick_stacking_mult(s3, 0.1),
			0.75, 0.001)
		and near(SlowToolkit.tick_stacking_mult(s3, 2.0),
			0.85, 0.001))
	# Vines grade settled: decay slot 90 down to 10.
	var s4 := Node3D.new()
	root.add_child(s4)
	SlowToolkit.apply_stacking(s4, "trap", 5.0, 0.9, true)
	check("settled vines grade decays",
		near(SlowToolkit.tick_stacking_mult(s4, 0.1),
			0.118, 0.01)
		and SlowToolkit.tick_stacking_mult(s4, 4.0) > 0.7)
	# Junk delta / poisoned meta cannot poison the mult.
	var s5 := Node3D.new()
	root.add_child(s5)
	SlowToolkit.apply_stacking(s5, "trap", 5.0, 0.5)
	var m1 := SlowToolkit.tick_stacking_mult(s5, NAN)
	var m2 := SlowToolkit.tick_stacking_mult(s5, INF)
	s5.set_meta("fire_slow_left", NAN)
	s5.set_meta("fire_slow_amount", NAN)
	var m3 := SlowToolkit.tick_stacking_mult(s5, 0.1)
	check("junk delta and meta keep mult honest",
		near(m1, 0.5, 0.001) and near(m2, 0.5, 0.001)
		and near(m3, 0.5, 0.001), [m1, m2, m3])
	# Settled: Ascension immunity refuses slows.
	var s6 := Node3D.new()
	root.add_child(s6)
	s6.set_meta("ascent_until", GameClock.now() + 60.0)
	check("ascension refuses slow and stacking slow",
		not SlowToolkit.apply(s6, 2.0, 0.5)
		and not SlowToolkit.apply_stacking(
			s6, "trap", 2.0, 0.5))

	print("round155: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
