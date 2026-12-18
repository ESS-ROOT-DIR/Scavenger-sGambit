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
	check("burst pool capped 10", main._burst_pool.size() <= 10,
		main._burst_pool.size())
	var max_amount := 0
	var max_life := 0.0
	for e in main._burst_pool:
		max_amount = maxi(max_amount, e["node"].amount)
		max_life = maxf(max_life, e["node"].lifetime)
	check("burst amount capped 24", max_amount <= 24, max_amount)
	check("burst lifetime capped", max_life <= 0.45, max_life)
	var platform_src := FileAccess.get_file_as_string(
		"res://addons/procgen/platform.gd")
	check("ambient smoke cap 8", "_smoke_count >= 8" in platform_src)
	check("ambient sparkle cap 12", "_sparkle_count >= 12" in platform_src)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
