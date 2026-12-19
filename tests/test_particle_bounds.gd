extends SceneTree
## Micheal: flying particles farming/bleeding causing lag.
## Bounds: bleed splatter reused per body, burst pool capped,
## ambient smoke/sparkle caps cut.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var body := Node3D.new()
	root.add_child(body)
	var se: Node = load("res://addons/status_effects/status_effects.gd").new()
	body.add_child(se)
	for i in 12:
		se._tick_feedback("bleed", 1)
	var splatters := 0
	for ch in body.get_children():
		if ch.name == "BloodSplatter": splatters += 1
	check("bleed splatter one reused system", splatters == 1, splatters)
	check("bleed splatter amount bounded", se._splatter.amount <= 10,
		se._splatter.amount)
	check("bleed splatter lifetime bounded", se._splatter.lifetime <= 0.35,
		se._splatter.lifetime)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	for i in 30:
		main._burst(Vector3(i, 1, 0), Color.RED, 80, 8.0)
	var burst_stats: Dictionary = main._ensure_vfx_pool().stats()
	check("burst pool capped 12", int(burst_stats["live_burst"]) <= 12,
		burst_stats)
	var max_amount := 0
	var max_life := 0.0
	for child in main._ensure_vfx_pool().get_children():
		if child is GPUParticles3D:
			max_amount = maxi(max_amount, child.amount)
			max_life = maxf(max_life, child.lifetime)
	check("burst amount tiered cap 48", max_amount == 48, max_amount)
	check("burst lifetime capped", max_life <= 0.45, max_life)
	var platform = load("res://addons/procgen/platform.gd")
	var host := Node3D.new()
	root.add_child(host)
	platform._smoke_count = 8
	platform._smoke(host, Vector3.ZERO, 0)
	check("ambient smoke cap 8", host.get_child_count() == 0,
		host.get_child_count())
	platform._sparkle_count = 12
	platform._sparkle(host, Vector3.ZERO)
	check("ambient sparkle cap 12", host.get_child_count() == 0,
		host.get_child_count())
	platform._smoke_count = 0
	platform._sparkle_count = 0
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
