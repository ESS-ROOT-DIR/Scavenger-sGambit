extends RefCounted
## Cleanse toolkit (Micheal 2026-12-22): Atlas
## heroic leap clears CC, Vesta ascension and
## Merlin blink cleanse CC and all DoTs.
## CC is every movement lock the game stamps:
## stun, root/slow slot, stacking slows (trap,
## disengage, beam, fire), monk slows, chakram
## slow stacks, sword-bleed slow publish.
## clear_cc(body) sheds CC only; bleed/poison
## damage keeps ticking. clear_cc(body, true)
## is the full cleanse: DoTs go too.
## clear_dots(body) sheds DoTs only, CC stays:
## Lilith dash vanish (round 125), so a tick
## cannot instantly break her stealth.
## No autoload; one preload line installs it.
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")

static func clear_dots(body: Node) -> void:
	if body == null:
		return
	var se: Node = body.get_node_or_null(
		"StatusEffects")
	if se != null and se.has_method("clear_all"):
		se.clear_all()

static func clear_cc(body: Node,
		dots: bool = false) -> void:
	if body == null:
		return
	body.set_meta("stun_left", 0.0)
	SlowToolkit.clear(body)
	body.set_meta("monk_kick_slow_left", 0.0)
	body.set_meta("monk_melee_slow_left", 0.0)
	body.set_meta("chakram_slow_stacks", [])
	var se: Node = body.get_node_or_null(
		"StatusEffects")
	if dots:
		if se != null and se.has_method("clear_all"):
			se.clear_all()
	else:
		# Sword-bleed slow is CC riding a DoT:
		# unpublish the slow, keep the bleed.
		if se != null and se.has_method("clear_slow"):
			se.clear_slow()
		body.set_meta("slow_mult", 1.0)
		body.set_meta("slow_stacks", 0)
	if body.get("slow_mult") != null:
		body.set("slow_mult", 1.0)
	# Brain back on if stun had it off.
	var brain: Variant = body.get("brain")
	if brain != null and bool(body.get("alive")):
		brain.enabled = true
