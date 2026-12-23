extends SceneTree
## Round one hundred forty-four (Micheal
## 2026-12-22 20:01 EST): Lilith buttons black
## and red styled, new images, vanish red mist,
## shadow step a goodnight kiss with the
## teleport, sexy images, black square still
## there. The black square was jump_phantom.png
## itself: opaque black corners drawn as a rect
## while every other medallion is transparent
## in the corners. Both new medallions are
## black/red painted art with transparent
## corners, so no square can ride the button.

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

func stats(path: String) -> Dictionary:
	var img := Image.new()
	if img.load_png_from_buffer(
			FileAccess.get_file_as_bytes(path)) != OK:
		return {}
	if img == null:
		return {}
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var corners := [
		img.get_pixel(0, 0).a,
		img.get_pixel(w - 1, 0).a,
		img.get_pixel(0, h - 1).a,
		img.get_pixel(w - 1, h - 1).a]
	var red := 0
	var purple := 0
	var opaque := 0
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			opaque += 1
			if c.r > 0.45 and c.r > c.b + 0.18:
				red += 1
			if c.b > 0.35 and c.b > c.g + 0.12 \
					and c.r > 0.12 and c.r < c.b:
				purple += 1
	return {"size": Vector2i(w, h),
		"corners": corners, "red": red,
		"purple": purple, "opaque": opaque}

func _init() -> void:
	var touch = load(
		"res://game/touch_controls.gd").new()
	touch.skill_class = "phantom"
	touch.dash_class_unlocked = true
	touch.jump_class_unlocked = true
	var dash: Texture2D = touch.icon_for("dash")
	var jump: Texture2D = touch.icon_for("jump")
	check("lilith dash and jump icons distinct",
		dash != null and jump != null
		and dash.resource_path != jump.resource_path,
		[dash.resource_path if dash else "",
			jump.resource_path if jump else ""])
	for pair in [["vanish", dash], ["shadow step", jump]]:
		var label: String = pair[0]
		var tex: Texture2D = pair[1]
		var s := stats(tex.resource_path)
		check(label + " icon 512 medallion",
			s.get("size", Vector2i.ZERO) \
				== Vector2i(512, 512), s)
		var corners: Array = s.get("corners", [1, 1, 1, 1])
		check(label + " corners transparent no black square",
			corners.all(func(a: float) -> bool:
				return a < 0.05), corners)
		check(label + " black and red styled",
			int(s.get("red", 0)) > 2500
			and int(s.get("purple", 99999)) < 400,
			[s.get("red", 0), s.get("purple", 0),
				s.get("opaque", 0)])
	print("passes: ", passes)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
