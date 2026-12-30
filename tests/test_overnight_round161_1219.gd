extends SceneTree
## Round one hundred sixty-one (Micheal 2026-12-29):
## Scavenger alignment slice one. Catalog moved since
## the round157/160 syncs; countdown_ring,
## fat_scrollbar, and game_clock re-sync byte-identical
## from the clean catalog. Junk guards land, shipped
## defaults and call-site behavior stay pinned:
## transition countdown arc, fat bars on panels and
## settings, game clock pause and deadlines.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const CountdownRing := preload(
	"res://addons/countdown_ring/countdown_ring.gd")
const FatScrollbar := preload(
	"res://addons/fat_scrollbar/fat_scrollbar.gd")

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

## Typed entry points script-error on junk and abort
## the caller, so junk blocks only run once the sync
## lands Variant params; before that the gate check
## itself is the counted red.
func _takes_variant(script: GDScript,
		method: String) -> bool:
	for m in script.get_script_method_list():
		if m["name"] == method:
			for a in m["args"]:
				if int(a["type"]) != TYPE_NIL:
					return false
			return true
	return false

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var clock_api: Variant = GameClock
	var fat_api: Variant = FatScrollbar
	# --- game_clock settled: pause law, deadlines ---
	var saved_now: float = GameClock.now()
	GameClock._now = 100.0
	GameClock.tick(0.5)
	check("clock tick advances game time",
		GameClock.now() == 100.5)
	check("clock frozen without tick (pause law)",
		GameClock.now() == 100.5)
	var dl := GameClock.deadline(2.0)
	check("deadline remaining honest, not ready",
		GameClock.remaining(dl) == 2.0
		and not GameClock.ready(dl))
	GameClock.tick(2.0)
	check("deadline ready after game time passes",
		GameClock.ready(dl)
		and GameClock.remaining(dl) == 0.0)
	check("nan/inf deadline fail closed",
		not GameClock.ready(GameClock.deadline(NAN))
		and is_inf(GameClock.remaining(NAN))
		and not GameClock.ready(INF))
	check("negative deadline clamps to now",
		GameClock.ready(GameClock.deadline(-5.0)))
	GameClock.tick(NAN)
	GameClock.tick(-1.0)
	GameClock.tick(INF)
	check("junk numeric tick moves nothing",
		GameClock.now() == 102.5)
	var clock_junk := _takes_variant(GameClock, "tick") \
		and _takes_variant(GameClock, "deadline")
	check("clock junk entry points take Variant",
		clock_junk)
	if clock_junk:
		_clock_junk(clock_api)
	GameClock._now = saved_now

	# --- countdown_ring settled: transition arc ---
	var ring = CountdownRing.new()
	root.add_child(ring)
	ring.set_left(5.0, 5.0)
	check("countdown full at start exact",
		ring.fraction() == 1.0)
	ring.set_left(2.5, 5.0)
	check("countdown half arc exact",
		ring.fraction() == 0.5)
	ring.set_left(0.0, 5.0)
	check("countdown empty at end exact",
		ring.fraction() == 0.0)
	ring.set_left(2.5, 5.0)
	ring.set_left(NAN, 5.0)
	ring.set_left(1.0, INF)
	check("nan/inf feed holds last honest arc",
		ring.fraction() == 0.5)
	check("palette defaults are shipped look",
		ring.gold == Color(0.92, 0.72, 0.28)
		and ring.gem == Color(0.62, 0.3, 0.95)
		and ring.disc == Color(0.05, 0.02, 0.12, 0.72))
	var ring_junk := _takes_variant(
		CountdownRing, "set_left")
	check("ring junk entry point takes Variant",
		ring_junk)
	if ring_junk:
		_ring_junk(ring)
	ring.queue_free()

	# --- fat_scrollbar settled: panels/settings ---
	check("fat width and gutter shipped",
		FatScrollbar.WIDTH == 48.0
		and FatScrollbar.GUTTER == 56)
	var scroll := ScrollContainer.new()
	root.add_child(scroll)
	var bar := FatScrollbar.apply(scroll)
	var grabber := bar.get_theme_stylebox(
		"grabber") as StyleBoxFlat
	var track := bar.get_theme_stylebox(
		"scroll") as StyleBoxFlat
	check("apply default bar 48px shipped colors",
		bar.custom_minimum_size.x == 48.0
		and grabber.bg_color
			== Color(0.55, 0.62, 0.75, 0.95)
		and track.bg_color
			== Color(0.10, 0.11, 0.15, 0.9))
	check("apply default corner and margin shipped",
		grabber.corner_radius_top_left == 12
		and grabber.content_margin_left == 6.0)
	bar = FatScrollbar.apply(scroll, 48.0, {
		"grabber": Color(0.2, 0.8, 0.4, 1.0),
		"corner": 8})
	grabber = bar.get_theme_stylebox(
		"grabber") as StyleBoxFlat
	check("caller opts colors and corner land",
		grabber.bg_color == Color(0.2, 0.8, 0.4, 1.0)
		and grabber.corner_radius_top_left == 8)
	var wrap_scroll := ScrollContainer.new()
	root.add_child(wrap_scroll)
	var rows := VBoxContainer.new()
	check("wrap reserves gutter, bar always shown",
		FatScrollbar.wrap(wrap_scroll, rows)
		and wrap_scroll.vertical_scroll_mode
			== ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		and wrap_scroll.horizontal_scroll_mode
			== ScrollContainer.SCROLL_MODE_DISABLED
		and (wrap_scroll.get_child(0)
			as MarginContainer).get_theme_constant(
				"margin_right") == 56)
	var fat_junk := _takes_variant(FatScrollbar, "apply") \
		and _takes_variant(FatScrollbar, "wrap")
	check("fat junk entry points take Variant",
		fat_junk)
	if fat_junk:
		_fat_junk(fat_api, scroll)

	print("round161: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)

func _clock_junk(clock_api: Variant) -> void:
	clock_api.call("tick", true)
	clock_api.call("tick", "junk")
	clock_api.call("tick", null)
	check("bool/string/null tick moves nothing",
		GameClock.now() == 102.5, GameClock.now())
	clock_api.call("tick", "0.5")
	check("string seconds tick lands",
		GameClock.now() == 103.0, GameClock.now())
	clock_api.call("tick", [0.25])
	clock_api.call("tick", {"seconds": 0.25})
	check("container seconds tick lands",
		GameClock.now() == 103.5, GameClock.now())
	var junk_dl: Variant = clock_api.call(
		"deadline", "junk")
	var bool_dl: Variant = clock_api.call(
		"deadline", true)
	check("junk deadline fails closed inf",
		typeof(junk_dl) == TYPE_FLOAT
		and is_inf(junk_dl)
		and typeof(bool_dl) == TYPE_FLOAT
		and is_inf(bool_dl), [junk_dl, bool_dl])
	var str_dl: Variant = clock_api.call(
		"deadline", "2")
	check("string deadline lands honest",
		typeof(str_dl) == TYPE_FLOAT
		and str_dl == 105.5, str_dl)
	check("junk ready false, junk remaining inf",
		clock_api.call("ready", "junk") == false
		and is_inf(clock_api.call(
			"remaining", true)))

func _ring_junk(ring: Variant) -> void:
	ring.call("set_left", true, 5.0)
	ring.call("set_left", "junk", 5.0)
	check("bool/junk feed holds arc",
		ring.fraction() == 0.5, ring.fraction())
	ring.call("set_left", "1.25", "5")
	check("string feed lands",
		ring.fraction() == 0.25, ring.fraction())
	ring.call("set_left", [2.5], {"total": 5.0})
	check("container feed lands",
		ring.fraction() == 0.5, ring.fraction())
	ring.call("set_left", 43200.0, 864000.0)
	check("huge total caps, fraction kept",
		is_equal_approx(ring.fraction(), 0.05),
		ring.fraction())
	ring.set("gold", "junk")
	ring.fraction()
	check("junk palette reads shipped",
		ring.gold == Color(0.92, 0.72, 0.28),
		ring.gold)
	ring.set("gem", Color(NAN, 0.3, 0.95))
	ring.fraction()
	check("nan palette channel reads shipped",
		ring.gem == Color(0.62, 0.3, 0.95), ring.gem)
	ring.set("gold", "red")
	ring.fraction()
	check("named palette color honors",
		ring.gold == Color(1, 0, 0, 1), ring.gold)

func _fat_junk(fat_api: Variant,
		scroll: ScrollContainer) -> void:
	var junk_bar: Variant = fat_api.call(
		"apply", scroll, "junk", {})
	check("junk width reads shipped 48",
		junk_bar != null
		and junk_bar.custom_minimum_size.x == 48.0)
	var bool_bar: Variant = fat_api.call(
		"apply", scroll, true, {})
	check("bool width reads shipped 48",
		bool_bar != null
		and bool_bar.custom_minimum_size.x == 48.0)
	var str_bar: Variant = fat_api.call(
		"apply", scroll, "64", {})
	check("string width lands",
		str_bar != null
		and str_bar.custom_minimum_size.x == 64.0)
	var huge_bar: Variant = fat_api.call(
		"apply", scroll, 10000.0, {})
	check("huge width clamps",
		huge_bar != null
		and huge_bar.custom_minimum_size.x == 256.0)
	check("junk scroll refused null",
		fat_api.call("apply", "junk") == null
		and FatScrollbar.apply(null) == null)
	var opts_bar: Variant = fat_api.call(
		"apply", scroll, 48.0,
		{"grabber": "junk", "corner": "junk"})
	var opts_grabber: StyleBoxFlat = null
	if opts_bar != null:
		opts_grabber = (opts_bar as VScrollBar) \
			.get_theme_stylebox("grabber") \
			as StyleBoxFlat
	check("junk opts read shipped",
		opts_grabber != null
		and opts_grabber.bg_color
			== Color(0.55, 0.62, 0.75, 0.95)
		and opts_grabber.corner_radius_top_left == 12)
	var pad_bar: Variant = fat_api.call(
		"apply", scroll, 48.0,
		{" grabber ": Color(0, 0, 1, 1)})
	var pad_grabber: StyleBoxFlat = null
	if pad_bar != null:
		pad_grabber = (pad_bar as VScrollBar) \
			.get_theme_stylebox("grabber") \
			as StyleBoxFlat
	check("padded opts key lands",
		pad_grabber != null
		and pad_grabber.bg_color == Color(0, 0, 1, 1))
	var holder := Control.new()
	root.add_child(holder)
	var parented := VBoxContainer.new()
	holder.add_child(parented)
	var wrap2 := ScrollContainer.new()
	root.add_child(wrap2)
	check("wrap refuses parented content unmoved",
		fat_api.call("wrap", wrap2, parented) == false
		and parented.get_parent() == holder)
	var wrap3 := ScrollContainer.new()
	root.add_child(wrap3)
	var rows3 := VBoxContainer.new()
	var wrapped: Variant = fat_api.call(
		"wrap", wrap3, rows3, "junk")
	check("junk gutter reads shipped 56",
		wrapped == true
		and (wrap3.get_child(0)
			as MarginContainer).get_theme_constant(
				"margin_right") == 56)
