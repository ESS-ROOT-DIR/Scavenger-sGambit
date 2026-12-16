extends SceneTree
## Art audit: texture tier measurements + contact sheets.
## Run: godot --headless -s tests/art_audit.gd
## Writes /tmp/art_audit_<tier>.png and prints measurements.

const Textures := preload("res://addons/skins/textures.gd")

func _init() -> void:
	for tier in ["normal", "best", "ultra", "maximum"]:
		Textures.set_quality(tier)
		var t0 := Time.get_ticks_msec()
		var sheet := Image.create(1024, 960, false, Image.FORMAT_RGB8)
		sheet.fill(Color(0.08, 0.08, 0.1))
		var kinds: Array = Textures.KINDS
		for i in kinds.size():
			var tex: Texture2D = Textures.texture(kinds[i])
			var img := tex.get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(240, 240, Image.INTERPOLATE_NEAREST)
			var x := (i % 4) * 256 + 8
			var y := (i / 4) * 192 + 8
			# Tint swatch so greyscale pattern reads as in game.
			var tint := Color.from_hsv(float(i) / kinds.size(), 0.45, 0.95)
			for py in 176:
				for px in 240:
					var c := img.get_pixel(px, py)
					sheet.set_pixel(x + px, y + py,
						Color(c.r * tint.r, c.g * tint.g, c.b * tint.b))
		sheet.save_png("/tmp/art_audit_" + tier + ".png")
		# Detail metric: mean absolute neighbour difference on stone.
		var stone := Textures.texture("stone").get_image()
		var detail := 0.0
		var n := 0
		for y in range(0, stone.get_height(), 4):
			for x in range(0, stone.get_width() - 4, 4):
				detail += absf(stone.get_pixel(x, y).r
					- stone.get_pixel(x + 4, y).r)
				n += 1
		print("TIER ", tier, " size=", Textures.texture("stone").get_width(),
			" warm_ms=", Time.get_ticks_msec() - t0,
			" stone_detail=", snappedf(detail / maxi(n, 1), 0.0001))
	quit(0)
