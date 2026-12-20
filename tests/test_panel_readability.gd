extends SceneTree
## Panel readability pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_panel_readability.gd

const PanelReadability := preload("res://game/panel_readability.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Shipped alpha read from title/hub sources, not restated blind.
	# Round forty-nine title restyle: menu alpha raised
	# to 0.85/0.92, above shipped 0.82. Hub unchanged.
	var title_src := FileAccess.get_file_as_string(
		"res://game/title.gd")
	check("shipped alpha in res://game/title.gd",
		title_src.contains("Color(0.05, 0.03, 0.12, 0.85)"))
	var hub_src := FileAccess.get_file_as_string(
		"res://game/hub.gd")
	check("shipped alpha in res://game/hub.gd",
		"Color(0.05, 0.03, 0.12, 0.82)" in hub_src)
	var settings := FileAccess.get_file_as_string(
		"res://game/settings_state.gd")
	check("no reduced transparency setting yet (flagged)",
		not settings.contains("reduced_transparency"))
	# Positive controls: secondary actually more opaque, all tiers
	# above shipped, artwork still shows through.
	check("secondary more opaque than primary",
		PanelReadability.alpha_for("hub_secondary")
		> PanelReadability.alpha_for("hub_primary"))
	for kind in PanelReadability.PANELS:
		check(kind + " above shipped alpha",
			PanelReadability.alpha_for(kind) > PanelReadability.SHIPPED_ALPHA)
		check(kind + " artwork shows through",
			PanelReadability.alpha_for(kind) < 0.96)
		# Contrast floor over worst-case white artwork.
		check(kind + " contrast floor met",
			PanelReadability.passes(kind),
			PanelReadability.worst_contrast(kind))
	# Contrast helper sanity: black/white is 21, same color is 1.
	check("contrast black white 21",
		absf(PanelReadability.contrast(Color.BLACK, Color.WHITE) - 21.0) < 0.1)
	check("contrast same color 1",
		absf(PanelReadability.contrast(Color.RED, Color.RED) - 1.0) < 0.001)
	# Reduced transparency raises alpha and contrast everywhere.
	for kind in PanelReadability.PANELS:
		check(kind + " reduced transparency respected",
			PanelReadability.alpha_for(kind, true) == 0.98
			and PanelReadability.worst_contrast(kind, true)
			> PanelReadability.worst_contrast(kind))
	# Shipped 0.82 for comparison: new tiers beat it worst-case.
	var shipped := PanelReadability.contrast(Color.WHITE,
		PanelReadability.composite(
			Color(0.05, 0.03, 0.12, PanelReadability.SHIPPED_ALPHA),
			PanelReadability.WORST_ARTWORK))
	check("new tiers beat shipped worst contrast",
		PanelReadability.worst_contrast("title") > shipped,
		[PanelReadability.worst_contrast("title"), shipped])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
