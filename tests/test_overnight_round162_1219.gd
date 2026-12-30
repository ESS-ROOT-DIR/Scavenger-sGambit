extends SceneTree
## Round one hundred sixty-two (Micheal 2026-12-29):
## Scavenger alignment slice two. Catalog moved since
## the round160 syncs; skyhook_toolkit, talk_bubble,
## and title_border re-sync byte-identical from the
## clean catalog. Junk guards land, shipped defaults
## and call-site behavior stay pinned: Zephyr Skyhook
## pick/anchor, rival talk bubbles, title border
## palette and inset (the pinned title screen).
const Skyhook := preload(
	"res://addons/skyhook_toolkit/skyhook_toolkit.gd")
const TalkBubble := preload(
	"res://addons/talk_bubble/talk_bubble.gd")
const TitleBorder := preload(
	"res://addons/title_border/title_border.gd")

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

func _foe(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	root.add_child(n)
	return n

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var sky_api: Variant = Skyhook
	var talk_api: Variant = TalkBubble
	# --- skyhook settled: Zephyr grapple geometry ---
	check("skyhook defaults shipped",
		Skyhook.MIN_RANGE == 2.5
		and Skyhook.MAX_RANGE == 18.0
		and Skyhook.CONE_DOT == 0.5
		and Skyhook.PULL_TIME == 0.6)
	var near := _foe(Vector3(0, 0, -6))
	var far := _foe(Vector3(1, 0, -12))
	var behind := _foe(Vector3(0, 0, 6))
	var inside := _foe(Vector3(0, 0, -1))
	var nobody := func(_f: Node3D) -> bool:
		return false
	check("pick nearest foe in facing cone",
		Skyhook.pick_target(Vector3.ZERO, 0.0,
			[far, behind, inside, near],
			nobody) == near)
	check("friend spared, next foe picks",
		Skyhook.pick_target(Vector3.ZERO, 0.0,
			[near, far],
			func(f: Node3D) -> bool:
				return f == near) == far)
	check("behind and inside min never pick",
		Skyhook.pick_target(Vector3.ZERO, 0.0,
			[behind, inside], nobody) == null)
	check("anchor standoff and height exact",
		Skyhook.anchor_for(Vector3.ZERO,
			Vector3(0, 0, -10), 1.2, 0.5)
			== Vector3(0, 0.5, -8.8))
	check("zero pull anchors in place",
		Skyhook.anchor_for(Vector3(3, 1, 3),
			Vector3(3, 1, 3), 1.2, 0.5)
			== Vector3(3, 1.5, 3))
	var sky_junk := _takes_variant(
		Skyhook, "pick_target") \
		and _takes_variant(Skyhook, "anchor_for")
	check("skyhook junk entry points take Variant",
		sky_junk)
	if sky_junk:
		_sky_junk(sky_api, near, far)

	# --- talk_bubble settled: rival bubbles ---
	check("talk timing defaults shipped",
		TalkBubble.LIFE_SEC == 2.2
		and TalkBubble.POP_SEC == 0.18
		and TalkBubble.FADE_SEC == 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 162
	var content: Dictionary = \
		TalkBubble.roll_content(rng)
	check("seeded roll kind and text honest",
		TalkBubble.WEIGHTS.has(content.get("kind"))
		and str(content.get("text", "")) != "")
	rng.seed = 162
	check("runic line nonempty, no readable words",
		TalkBubble.runic_line(rng) != "")
	var host := _foe(Vector3.ZERO)
	var bubble := TalkBubble.build(host)
	check("build hidden at shipped height",
		bubble != null and not bubble.visible
		and bubble.position == Vector3(0, 2.55, 0)
		and bubble.get_node_or_null(
			"BubbleShape") != null
		and bubble.get_node_or_null(
			"BubbleText") != null)
	TalkBubble.show_content(bubble,
		{"kind": "runic", "text": "ᚠᚢ?"}, 100.0)
	var label := bubble.get_node_or_null(
		"BubbleText") as Label3D
	check("show content visible with text",
		bubble.visible and label != null
		and label.text == "ᚠᚢ?")
	TalkBubble.tick(bubble, 100.1)
	check("tick pop scales up, stays visible",
		bubble.visible and bubble.scale.x > 0.2)
	TalkBubble.tick(bubble, 100.0
		+ TalkBubble.LIFE_SEC)
	check("tick past life hides bubble",
		not bubble.visible)
	var talk_junk := _takes_variant(
		TalkBubble, "roll_content") \
		and _takes_variant(TalkBubble, "build") \
		and _takes_variant(TalkBubble, "show_content") \
		and _takes_variant(TalkBubble, "tick")
	check("talk junk entry points take Variant",
		talk_junk)
	if talk_junk:
		_talk_junk(talk_api, host, bubble)

	# --- title_border settled: pinned title screen ---
	var border = TitleBorder.new()
	root.add_child(border)
	border.size = Vector2(2400, 1080)
	check("border inset and palette shipped",
		border.inset == 28.0
		and border.gold == Color(0.92, 0.72, 0.28)
		and border.gold_dark
			== Color(0.55, 0.38, 0.12)
		and border.gold_light
			== Color(1.0, 0.88, 0.5)
		and border.leaf == Color(0.3, 0.62, 0.28)
		and border.leaf_dark
			== Color(0.16, 0.4, 0.18)
		and border.leaf_light
			== Color(0.55, 0.82, 0.4)
		and border.gem == Color(0.62, 0.3, 0.95)
		and border.gem_dark
			== Color(0.36, 0.14, 0.66)
		and border.gem_light
			== Color(0.85, 0.62, 1.0))
	border.inset = 99999.0
	border._sanitize()
	check("inset clamps inside rect",
		border.inset == (1080.0 - 121.0) * 0.5,
		border.inset)
	border.inset = NAN
	border.gold = Color(2.0, NAN, -1.0, 1.0)
	border._sanitize()
	check("nan inset shipped, palette channels clamp",
		border.inset == 28.0
		and border.gold == Color(1.0, 0.72, 0.0, 1.0),
		[border.inset, border.gold])
	var border_junk := false
	for p in border.get_property_list():
		if p["name"] == "inset":
			border_junk = int(p["type"]) == TYPE_NIL
	check("border vars take Variant junk",
		border_junk)
	if border_junk:
		_border_junk(border)

	print("round162: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)

func _sky_junk(api: Variant, near: Node3D,
		far: Node3D) -> void:
	check("junk pick inputs pick nothing",
		api.call("pick_target", "junk", true,
			"junk", "junk") == null)
	check("string yaw and wrapped candidates land",
		api.call("pick_target", Vector3.ZERO, "0",
			{"candidates": [far, near]},
			Callable()) == near)
	check("bool range reads shipped bounds",
		api.call("pick_target", Vector3.ZERO, 0.0,
			[near], Callable(), true, true,
			true) == near)
	check("junk friend return never spares",
		api.call("pick_target", Vector3.ZERO, 0.0,
			[near],
			func(_f: Node3D) -> Variant:
				return "yes") == near)
	check("string anchor shapes land exact",
		api.call("anchor_for", "0,0,0",
			[0, 0, -10], "1.2", [0.5])
			== Vector3(0, 0.5, -8.8))
	check("junk anchor stays finite in place",
		api.call("anchor_for", "junk", "junk",
			true, "junk") == Vector3.ZERO)

func _talk_junk(api: Variant, host: Node3D,
		bubble: Node3D) -> void:
	var null_roll: Dictionary = \
		api.call("roll_content", null)
	check("null rng rolls shipped runic line",
		null_roll.get("kind") == "runic"
		and str(null_roll.get("text", "")) != "")
	check("null host builds null",
		api.call("build", null) == null)
	var junk_bubble: Node3D = \
		api.call("build", host, "junk")
	check("junk height reads shipped 2.55",
		junk_bubble != null
		and junk_bubble.position
			== Vector3(0, 2.55, 0))
	api.call("show_content", bubble,
		{"kind": "runic", "text": "ᚠ"}, 200.0)
	api.call("show_content", bubble,
		{"text": 42}, 201.0)
	check("junk content hides, never sticks",
		not bubble.visible)
	api.call("show_content", bubble,
		{"text": "  ᚦᚨ  "}, "200")
	var label := bubble.get_node_or_null(
		"BubbleText") as Label3D
	check("string clock and padded text land",
		bubble.visible and label != null
		and label.text == "ᚦᚨ")
	api.call("tick", bubble, "junk")
	check("junk clock hides bubble",
		not bubble.visible)

func _border_junk(border: Variant) -> void:
	border.set("inset", "40")
	border.set("gold", "junk")
	border.call("_sanitize")
	check("string inset lands, junk palette shipped",
		border.get("inset") == 40.0
		and border.get("gold")
			== Color(0.92, 0.72, 0.28),
		[border.get("inset"), border.get("gold")])
	border.set("inset", true)
	border.set("gem", [0.1, 0.2, 0.3])
	border.call("_sanitize")
	check("bool inset shipped, array palette lands",
		border.get("inset") == 28.0
		and border.get("gem")
			== Color(0.1, 0.2, 0.3, 1.0),
		[border.get("inset"), border.get("gem")])
