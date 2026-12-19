extends SceneTree
## Loading screen pins: image stage 3s, skip to video,
## skip video finishes once, assets exist.
const Loading := preload("res://game/cartridge_loading.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	check("MDL image asset exists",
		ResourceLoader.exists(Loading.IMAGE_PATH))
	check("LX video asset exists (OGV for Godot)",
		ResourceLoader.exists(Loading.VIDEO_PATH))
	var screen = Loading.new()
	root.add_child(screen)
	# Let _ready run inside the tree; a manual _ready() in
	# _init leaves children off-tree and _start_video's
	# get_viewport_rect() / video play() error !is_inside_tree.
	await process_frame
	var finished := [0]
	screen.finished.connect(func() -> void: finished[0] += 1)
	screen.play()
	check("image stage first", screen.stage == "image"
		and screen.visible)
	screen._process(2.9)
	check("image holds under 3 seconds",
		screen.stage == "image")
	screen._process(0.2)
	check("video stage after 3 seconds",
		screen.stage == "video")
	screen.skip()
	check("skip video finishes and hides",
		screen.stage == "done" and finished[0] == 1
		and not screen.visible)
	screen.skip()
	check("double skip does not refire", finished[0] == 1)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
