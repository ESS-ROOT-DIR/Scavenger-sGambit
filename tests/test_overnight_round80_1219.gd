extends SceneTree
## Round eighty: all-characters hopping/stuck matrix.
## Walking Acts 1-4 every archetype tracked clean
## (round80 matrix probe); the hop is displacement
## landings, class by class: Merlin blink phases
## through structures and could land inside one,
## knockback teleports tunneled into walls and
## uphill terrain, Blink Strike/backstab peel kept
## foe Y + 0.5 with no terrain read (the twin
## round seventy-eight fixed for shadow step).
const Blink := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
var failures := 0
func check(n: String, ok: bool, d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _inside(p: Vector3, anchors: Array) -> bool:
	for a in anchors:
		if Vector2(p.x, p.z).distance_to(a) \
				< Blink.FOOTPRINT_RADIUS:
			return true
	return false
func _init() -> void:
	var anchors := [Vector2(0, 0)]
	# Merlin phase: dest inside footprint extends
	# through to clear ground on the far side.
	var dest := Blink.resolve(Vector3(6, 0, 0),
		Vector3(0, 0, 0), anchors, true)
	check("phase landing never inside structure",
		not _inside(dest, anchors) and dest.x < -3.9, dest)
	# Phase landing already clear beyond: unchanged.
	dest = Blink.resolve(Vector3(6, 0, 0),
		Vector3(-6, 0, 0), anchors, true)
	check("phase through clear landing unchanged",
		dest == Vector3(-6, 0, 0), dest)
	# Knockback: dest inside stops at the wall face.
	dest = Blink.resolve(Vector3(6, 0, 0),
		Vector3(0, 0, 0), anchors, false)
	check("knockback stops outside structure",
		not _inside(dest, anchors) and dest.x > 3.9, dest)
	# Knockback through the whole hut: no tunneling.
	dest = Blink.resolve(Vector3(6, 0, 0),
		Vector3(-6, 0, 0), anchors, false)
	check("knockback never tunnels structure",
		not _inside(dest, anchors) and dest.x > 3.9, dest)
	# Starting inside is an escape, never a trap.
	dest = Blink.resolve(Vector3(0, 0, 0),
		Vector3(-6, 0, 0), anchors, false)
	check("inside start escapes unchanged",
		dest == Vector3(-6, 0, 0), dest)
	# Clear displacement unchanged either mode.
	dest = Blink.resolve(Vector3(10, 0, 10),
		Vector3(12, 0, 10), anchors, false)
	check("clear displacement unchanged",
		dest == Vector3(12, 0, 10), dest)
	# Live main landing: terrain-aware Y and
	# footprint resolve together (blink strike,
	# shadow step, knockbacks ride this seam).
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	main.run_seed = 4242
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(2)
	main._structure_anchors = [Vector2(0, 0)]
	var from := Vector3(6, 0, 0)
	from.y = main._terrain.height_at(6, 0) + 0.1
	var land: Vector3 = main._landing(from,
		Vector3(0, from.y, 0), false, from.y)
	check("live landing outside footprint",
		not _inside(land, main._structure_anchors), land)
	check("live landing terrain clear",
		land.y >= main._terrain.height_at(land.x, land.z)
			+ 0.09, land)
	# Uphill knockback: dest ground higher than the
	# body, landing Y must clear it, never bury.
	var hi := Vector3.ZERO
	var lo := Vector3.ZERO
	var best := -1e9
	for i in 40:
		var x := -50.0 + i * 2.5
		var h: float = main._terrain.height_at(x, 20.0)
		if h > best:
			best = h
			hi = Vector3(x, h, 20.0)
	lo = hi + Vector3(8, 0, 0)
	lo.y = main._terrain.height_at(lo.x, lo.z) + 0.1
	main._structure_anchors = []
	land = main._landing(lo, Vector3(hi.x, lo.y, hi.z),
		false, lo.y)
	check("uphill displacement never buried",
		land.y >= main._terrain.height_at(land.x, land.z)
			+ 0.09, "%s ground %.2f" % [land,
			main._terrain.height_at(land.x, land.z)])
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
