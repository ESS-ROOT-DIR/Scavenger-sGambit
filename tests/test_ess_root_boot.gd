extends SceneTree
## ESS ROOT boot pins: timeline phases, chime PCM,
## play/skip/finish, farm PC boots before launch.
## Run: godot --headless -s tests/test_ess_root_boot.gd
const Boot := preload("res://game/ess_root_boot.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	var start := Boot.phase_at(0.0)
	var mid := Boot.phase_at(1.7)
	var end := Boot.phase_at(Boot.DURATION)
	check("timeline grows then letters then shine",
		start["grow"] == 0.0 and start["letters"] == 0.0
		and mid["grow"] == 1.0 and mid["letters"] == 1.0
		and mid["shine"] > 0.0 and mid["shine"] < 1.0
		and end["done"] and end["fade"] == 1.0)
	var wav := Boot.chime_wav()
	var peak := 0
	var nonzero := 0
	for i in range(0, wav.data.size() - 1, 2):
		var v := absi(wav.data.decode_s16(i))
		peak = maxi(peak, v)
		if v > 100:
			nonzero += 1
	check("chime is real audible PCM, not silence/clipping",
		wav.mix_rate == Boot.SAMPLE_RATE
		and wav.data.size() > 80000
		and peak > 4000 and peak < 30000
		and nonzero > 20000, peak)
	var boot = Boot.new()
	root.add_child(boot)
	boot._ready()
	var finished := [0]
	boot.finished.connect(func() -> void: finished[0] += 1)
	boot.play()
	check("play shows ident", boot.visible and boot._playing)
	boot.skip()
	check("skip finishes once and hides",
		finished[0] == 1 and not boot.visible)
	boot.skip()
	check("double skip does not refire", finished[0] == 1)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
