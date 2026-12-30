class_name TalkBubbleToolkit
extends RefCounted
## Talk bubble: nearby non-fighting characters pop
## proper speech bubbles, runic and unintelligible,
## with noticeable ? and ! and a few emojis for
## surprise, confusion, laughing. No floating words:
## bubbles only, nothing readable inside.
## Caller: build(host) once, show_content(bubble,
## roll_content(rng), now), tick(bubble, now) per
## frame. Times are caller clock seconds.
## Install: one preload line.
##
## Junk is inert, never a script error: null rng
## reads a shipped runic line, null/freed host
## builds null, junk height shipped/clamped, junk
## or empty text never shows, text trims/caps,
## junk clock or shown meta hides, never sticks.
## Round 141: entry points take Variant (typed args
## script-errored on junk and aborted the caller),
## bool is not a height or a clock, content
## keys normalize, StringName text lands.
## Round 180: string/container height, host/bubble,
## content, text, clock, and shown meta land (bool
## is not a number, exact text key beats its padded
## twin); junk clock/content still hides.
const LIFE_SEC := 2.2
const POP_SEC := 0.18
const FADE_SEC := 0.45
const RUNES := "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ"
const EMOJI := {
	"surprise": "😲",
	"confusion": "🤔",
	"laugh": "🤣",
}
## Emoji pools per mood: a few each, combos procedural
## so repeats stay rare. Lots of types, no canned
## sayings, fully random, no context.
const EMOJI_POOLS := {
	"surprise": ["😲", "😮", "🫢", "😳", "🤯"],
	"confusion": ["🤔", "😕", "🫤", "😵‍💫", "🙃"],
	"laugh": ["🤣", "😂", "😆", "🤭", "😹"],
}
## Roll weights shaping: runic talk most of the time,
## symbols and emoji moods noticeable, never spammy.
const WEIGHTS := {
	"runic": 0.52, "question": 0.12, "exclaim": 0.12,
	"surprise": 0.08, "confusion": 0.08, "laugh": 0.08,
}

static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback
## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat32Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt32Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "height", "now", "time", "shown_at", "at", "seconds"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _num(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else n


## Node3D, or a single/wrapped/keyed shape holding it.
static func _node3d(v: Variant) -> Node3D:
	if v is Array and v.size() == 1:
		return _node3d(v[0])
	if v is Dictionary:
		for key in ["host", "bubble", "node", "value"]:
			if _has_key(v, key):
				return _node3d(_fetch(v, key))
		if v.size() == 1:
			return _node3d(v.values()[0])
		return null
	if not is_instance_valid(v):
		return null
	return v if v is Node3D else null


static func _rng(v: Variant) -> RandomNumberGenerator:
	if v is Array and v.size() == 1:
		return _rng(v[0])
	if v is Dictionary:
		for key in ["rng", "value"]:
			if _has_key(v, key):
				return _rng(_fetch(v, key))
		if v.size() == 1:
			return _rng(v.values()[0])
		return null
	if not is_instance_valid(v):
		return null
	return v if v is RandomNumberGenerator else null


static func _clean_height(height: Variant) -> float:
	var h := _num(height, NAN)
	return 2.55 if not is_finite(h) \
		else clampf(h, 0.0, 10.0)


## Text word, or a single/wrapped/keyed shape holding
## it; exact keys beat padded twins, junk reads "".
static func _clean_text(raw: Variant) -> String:
	if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(raw).strip_edges().left(48)
	if raw is Array and raw.size() == 1:
		return _clean_text(raw[0])
	if raw is Dictionary:
		for key in ["text", "value", "content", "line"]:
			if _has_key(raw, key):
				return _clean_text(_fetch(raw, key))
	return ""


static func runic_line(rng: Variant) -> String:
	rng = _rng(rng)
	if rng == null:
		return RUNES.substr(0, 3)
	var words: Array[String] = []
	for w in rng.randi_range(1, 4):
		var word := ""
		for i in rng.randi_range(2, 6):
			word += RUNES[rng.randi_range(0, RUNES.length() - 1)]
		words.append(word)
	return " ".join(words)

static func _symbol_cluster(rng: RandomNumberGenerator,
		base: String) -> String:
	# ?, ??, ?!, !?, !!! and friends, procedural.
	var out := base
	var extra := rng.randi_range(0, 3)
	for i in extra:
		out += "?" if rng.randf() < 0.5 else "!"
	return out

static func _emoji_combo(rng: RandomNumberGenerator,
		kind: String) -> String:
	var pool: Array = EMOJI_POOLS[kind]
	var out: String = pool[rng.randi_range(0, pool.size() - 1)]
	var roll: float = rng.randf()
	if roll < 0.22:
		out += pool[rng.randi_range(0, pool.size() - 1)]
	elif roll < 0.34:
		out += _symbol_cluster(rng,
			"?" if rng.randf() < 0.5 else "!")
	elif roll < 0.44:
		out = runic_line(rng) + " " + out
	return out

static func roll_content(rng: Variant) -> Dictionary:
	rng = _rng(rng)
	if rng == null:
		return {"kind": "runic", "text": runic_line(null)}
	var roll: float = rng.randf()
	var acc := 0.0
	var kind := "runic"
	for k in WEIGHTS:
		acc += float(WEIGHTS[k])
		if roll < acc:
			kind = k
			break
	match kind:
		"question":
			return {"kind": kind,
				"text": _symbol_cluster(rng, "?")}
		"exclaim":
			return {"kind": kind,
				"text": _symbol_cluster(rng, "!")}
		"surprise", "confusion", "laugh":
			return {"kind": kind,
				"text": _emoji_combo(rng, kind)}
		_:
			var text := runic_line(rng)
			# Punctuation rides the runes sometimes, so
			# the mood reads even when the words cannot.
			var tail: float = rng.randf()
			if tail < 0.16:
				text += _symbol_cluster(rng, "?")
			elif tail < 0.32:
				text += _symbol_cluster(rng, "!")
			elif tail < 0.40:
				var moods := ["surprise", "confusion", "laugh"]
				var mood: String = moods[
					rng.randi_range(0, moods.size() - 1)]
				text += " " + _emoji_combo(rng, mood)
			return {"kind": "runic", "text": text}

## Bubble shape texture drawn in code: cream rounded
## bubble, dark rim, tail pointing down at the head.
## One cached texture for every bubble.
static var _shape_tex: ImageTexture
static func shape_texture() -> ImageTexture:
	if _shape_tex != null:
		return _shape_tex
	var w := 256
	var h := 176
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cream := Color(0.99, 0.97, 0.90, 0.96)
	var rim := Color(0.16, 0.12, 0.22, 0.98)
	# Rounded rect body: x 8..248, y 8..124, radius 34.
	# Tail: triangle from (104,120) (150,120) to (118,168).
	for y in h:
		for x in w:
			var in_body := false
			var in_rim := false
			for inset in [0.0, 5.0]:
				var x0: float = 8.0 + float(inset)
				var x1: float = 248.0 - float(inset)
				var y0: float = 8.0 + float(inset)
				var y1: float = 124.0 - float(inset)
				var r: float = 34.0 - float(inset)
				var cx := clampf(float(x), x0 + r, x1 - r)
				var cy := clampf(float(y), y0 + r, y1 - r)
				var inside: bool = Vector2(x, y).distance_to(
					Vector2(cx, cy)) <= r \
					and x >= x0 and x <= x1 \
					and y >= y0 and y <= y1
				if inset == 0.0:
					in_rim = inside
				else:
					in_body = inside
			# Tail barycentric test, rim then cream inset.
			var tail := _in_triangle(Vector2(x, y),
				Vector2(100, 116), Vector2(154, 116),
				Vector2(116, 170))
			var tail_in := _in_triangle(Vector2(x, y),
				Vector2(108, 116), Vector2(146, 116),
				Vector2(118, 160))
			if in_body or tail_in:
				img.set_pixel(x, y, cream)
			elif in_rim or tail:
				img.set_pixel(x, y, rim)
	_shape_tex = ImageTexture.create_from_image(img)
	return _shape_tex

static func _in_triangle(p: Vector2, a: Vector2,
		b: Vector2, c: Vector2) -> bool:
	var d := (b.y - c.y) * (a.x - c.x) \
		+ (c.x - b.x) * (a.y - c.y)
	if absf(d) < 0.001:
		return false
	var u := ((b.y - c.y) * (p.x - c.x)
		+ (c.x - b.x) * (p.y - c.y)) / d
	var v := ((c.y - a.y) * (p.x - c.x)
		+ (a.x - c.x) * (p.y - c.y)) / d
	return u >= 0.0 and v >= 0.0 and u + v <= 1.0

## Build one bubble under host (the character body).
## Hidden until show_content. Billboard shape and
## text ride together above the head.
static func build(host: Variant,
		height: Variant = 2.55) -> Node3D:
	host = _node3d(host)
	if host == null:
		return null
	var bubble := Node3D.new()
	bubble.name = "TalkBubble"
	bubble.position = Vector3(0, _clean_height(height), 0)
	bubble.visible = false
	host.add_child(bubble)
	var shape := Sprite3D.new()
	shape.name = "BubbleShape"
	shape.texture = shape_texture()
	shape.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shape.pixel_size = 0.0042
	shape.no_depth_test = false
	shape.render_priority = 1
	bubble.add_child(shape)
	var label := Label3D.new()
	label.name = "BubbleText"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 72
	label.modulate = Color(0.14, 0.10, 0.20)
	label.outline_size = 10
	label.outline_modulate = Color(0.14, 0.10, 0.20)
	label.position = Vector3(0, 0.10, 0)
	label.render_priority = 2
	bubble.add_child(label)
	bubble.set_meta("talk_shown_at", -999.0)
	return bubble

static func show_content(bubble: Variant,
		content: Variant, now: Variant) -> void:
	bubble = _node3d(bubble)
	if bubble == null:
		return
	var text := _clean_text(content)
	var now_n := _num(now, NAN)
	var nan_now: bool = typeof(now) in \
			[TYPE_INT, TYPE_FLOAT] and is_nan(float(now))
	if text == "" or (is_nan(now_n) and not nan_now):
		bubble.visible = false
		return
	var label := bubble.get_node_or_null("BubbleText") as Label3D
	if label:
		label.text = text
		# Emoji keep their own colors; runes/symbols dark.
		var has_emoji := false
		for pool in EMOJI_POOLS.values():
			for e in pool:
				if label.text.find(e) >= 0:
					has_emoji = true
		label.modulate = Color(1, 1, 1) if has_emoji \
			else Color(0.14, 0.10, 0.20)
		# Long runic lines shrink to stay in the bubble.
		label.font_size = 72 if label.text.length() <= 4 \
			else 48 if label.text.length() <= 8 \
			else 36 if label.text.length() <= 13 else 30
	var shape := bubble.get_node_or_null("BubbleShape") as Sprite3D
	if shape:
		shape.modulate = Color(1, 1, 1, 1)
		# Bubble widens for long runic lines.
		var text_len := text.length()
		shape.scale.x = 1.0 if text_len <= 8 \
			else 1.35 if text_len <= 13 else 1.6
	bubble.set_meta("talk_shown_at",
		now_n if is_finite(now_n) else 0.0)
	bubble.scale = Vector3.ONE * 0.2
	bubble.visible = true

## Pop in with a little overshoot, hold, fade out.
static func tick(bubble: Variant, now: Variant) -> void:
	bubble = _node3d(bubble)
	if bubble == null or not bubble.visible:
		return
	var at := _num(now, NAN)
	var shown_n := _num(
		bubble.get_meta("talk_shown_at", at), NAN)
	if not is_finite(at) or not is_finite(shown_n):
		bubble.visible = false
		return
	var age := maxf(at - shown_n, 0.0)
	if age >= LIFE_SEC:
		bubble.visible = false
		return
	var s := 1.0
	if age < POP_SEC:
		var t := age / POP_SEC
		# Overshoot pop: 0.2 -> 1.12 -> 1.0.
		s = 0.2 + 0.92 * sin(t * PI * 0.5) \
			+ 0.12 * sin(t * PI)
	bubble.scale = Vector3.ONE * s
	var alpha := 1.0
	if age > LIFE_SEC - FADE_SEC:
		alpha = clampf((LIFE_SEC - age) / FADE_SEC, 0.0, 1.0)
	var label := bubble.get_node_or_null("BubbleText") as Label3D
	if label:
		label.modulate.a = alpha
	var shape := bubble.get_node_or_null("BubbleShape") as Sprite3D
	if shape:
		shape.modulate.a = alpha
