extends SceneTree
## Round one hundred thirty: Claude match perf patch
## (rook-match-perf.patch on 51d4ea4). Shared Orby
## tracer mesh, cached companion beeps, particle amount
## written only on change, match fps cap on phones.
## One fix on apply: the cap pulled Micheal's own 30
## setting up to 60; only uncapped Max is pulled down.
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

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = load("res://game/main.gd").new()
	var mesh_a = main._orby_tracer_mesh()
	var mesh_b = main._orby_tracer_mesh()
	check("orby tracer mesh shared",
		mesh_a != null and mesh_a == mesh_b)
	check("orby tracer mesh shape kept",
		is_equal_approx(mesh_a.top_radius, 0.035)
		and is_equal_approx(mesh_a.bottom_radius, 0.035)
		and is_equal_approx(mesh_a.height, 1.0)
		and mesh_a.material != null,
		[mesh_a.top_radius, mesh_a.height])
	main._beep(440.0, 0.1)
	var first = main._beep_cache.get(Vector2(440.0, 0.1))
	main._beep(440.0, 0.1)
	main._beep(880.0, 0.1)
	check("beep synthesized once per note",
		first != null and main._beep_cache.size() == 2
		and main._beep_cache.get(Vector2(440.0, 0.1)) \
			== first,
		main._beep_cache.size())
	check("beep stream shape kept",
		first != null
		and first.format == AudioStreamWAV.FORMAT_16_BITS
		and first.mix_rate == 22050
		and first.data.size() == int(22050 * 0.1) * 2,
		first.data.size() if first != null else -1)
	var src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("fps cap only pulls uncapped down",
		"_prior_max_fps == 0 or _prior_max_fps > 60" in src
		and "Engine.max_fps = 60" in src)
	check("fps cap restored on exit",
		"if _fps_capped and Engine.max_fps == 60:" in src
		and "Engine.max_fps = _prior_max_fps" in src)
	var vfx_src := FileAccess.get_file_as_string(
		"res://addons/anim/vfx_pool.gd")
	check("particle amount written only on change",
		"if node.amount != spawned:" in vfx_src)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
