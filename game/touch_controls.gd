extends Control
## Touch controls: left floating move stick, right drag to look,
## two-finger pinch to zoom, and a thumb cluster bottom-right.
## Attack is the largest button, justified right under the thumb;
## jump next, then dash, craft, and interact. Mouse works too:
## the project emulates touch from mouse, so PC testing clicks the
## same controls the phone touches.
##
## The game owns what buttons do. This node only reports: stick
## vector, held attack, and press signals. Craft and interact are
## hooks until those systems land, not dead controls.

signal jump_pressed
signal dash_pressed
signal attack_pressed
signal craft_pressed
signal interact_pressed
signal skill_pressed
signal bag_pressed
signal look_dragged(relative: Vector2, at: Vector2)
signal zoom_changed(amount: float)
signal world_dragged(at: Vector2)
signal world_lifted
## World pick hook (farm decorations, Micheal 2026-12-22):
## farm sets this; a press it claims becomes a "world"
## finger that drags the prop, never look/stick/buttons.
var world_pick: Callable

const SafeAreaCluster := preload("res://game/safe_area_cluster.gd")
## Display safe-area insets (notch/gesture bar), refreshed
## on ready and resize so flipping the phone upside down
## moves the cluster with the notch. Zero insets return
## exactly the approved geometry.
var safe_insets := {"left": 0.0, "top": 0.0,
	"right": 0.0, "bottom": 0.0}

var stick := Vector2.ZERO  ## x strafe, y down-screen; game converts
var attack_held := false
var interact_held := false
var cooldowns := {"dash": 1.0, "attack": 1.0}
## Dash/jump are never locked: normal dash and normal jump
## work from level 1 with generic icons. At level 3 the dash
## icon swaps to class art, at level 5 the jump icon does.
var locked := {}
var dash_class_unlocked := false
var jump_class_unlocked := false
var profile := "match"
## Editable touch layout (round 115): preset mirrors or
## compacts the cluster, size scales buttons, opacity
## fades the whole cluster. Defaults are approved
## geometry exactly. Set by touch_controls_config.
var layout_preset := "default":
	set(value):
		layout_preset = value if value in [
			"default", "lefty", "compact"] else "default"
		queue_redraw()
var button_scale := 1.0:
	set(value):
		button_scale = clampf(value, 0.8, 1.3)
		queue_redraw()
var button_opacity := 1.0:
	set(value):
		button_opacity = clampf(value, 0.35, 1.0)
		self_modulate.a = button_opacity
		queue_redraw()
## Farm Action task label, set by farm each frame.
var action_label := "JUMP"
var _bag_icon: Texture2D = preload("res://assets/icons/bag_duffle.png")
var _craft_icon: Texture2D = preload("res://assets/icons/bag_duffle.png")
var _action_icons := {
	"FILL": preload("res://assets/icons/action_fill.png"),
	"WATER": preload("res://assets/icons/action_water.png"),
	"PLANT": preload("res://assets/icons/action_plant.png"),
	"JUMP": preload("res://assets/icons/action_jump.png"),
	"TEND": preload("res://assets/icons/action_tend.png"),
	"PICK": preload("res://assets/icons/action_pick.png"),
	"CAST": preload("res://assets/icons/action_cast.png"),
	"SET": preload("res://assets/icons/action_set.png"),
	"REEL": preload("res://assets/icons/action_reel.png"),
	"DRAG": preload("res://assets/icons/action_drag.png"),
	"BOOT": preload("res://assets/icons/action_boot.png"),
	"READ": preload("res://assets/icons/action_read.png"),
	# Mailbox label is MAIL; read art, never jump art.
	"MAIL": preload("res://assets/icons/action_read.png"),
	# Cooking stations: painted art matches the station
	# you are standing at (Micheal 2026-12-19).
	"GRILL": preload("res://assets/icons/action_grill.png"),
	"CAULDRON": preload("res://assets/icons/action_cauldron.png"),
	"OVEN": preload("res://assets/icons/action_oven.png"),
}
var _skills_icon: Texture2D = preload("res://assets/icons/skills_button.png")
var _jump_icon: Texture2D = preload("res://assets/icons/jump_button.png")
## Atlas heroic leap art: leaping titan, NOT the shield-bash
## skill medallion (Micheal: jump icon changed to shield bash).
var _jump_shield_icon: Texture2D = preload("res://assets/icons/jump_shield.png")
## Hyperion icons (Micheal): jump spin cone is better, dash
## goes back to the previous starfall skill medallion he
## prefers, attack is the past round chakram donut itself
## (crossed swords was the issue; the recent dash card reads
## movement, not a thrown chakram).
var _jump_starfall_icon: Texture2D = preload("res://assets/icons/jump_starfall.png")
## Wukong icons (Micheal): dash flying serpent kick, jump
## fists-of-fury uppercut; distinct, neither is the skill
## medallion both buttons used to share.
var _dash_monk_icon: Texture2D = preload("res://assets/icons/dash_monk.png")
var _jump_monk_icon: Texture2D = preload("res://assets/icons/jump_monk.png")
## Vulcan dash is the rocket boost, jump is the big
## bomb (Micheal 2026-12-21 20:48 EST): dash read the
## skill_bomber bomb medallion, so both buttons were
## bombs. Round ninety-one: "was a rocket boost, not
## boots" -- twin-nozzle booster pack art for dash,
## bomb stays jump.
var _dash_bomber_icon: Texture2D = preload("res://assets/icons/dash_rocket_boost.png")
var _attack_icon: Texture2D = preload("res://assets/icons/attack_button.png")
var _attack_mage_icon: Texture2D = preload("res://assets/icons/attack_mage.png")
var _attack_healer_icon: Texture2D = preload("res://assets/icons/attack_healer.png")
## Distinct attack medallions per class (icon reuse
## sweep): no class shares the generic crossed swords
## or another class's art on attack/dash/jump.
var _attack_icons := {
	"shield": preload("res://assets/icons/attack_shield.png"),
	"archer": preload("res://assets/icons/attack_archer.png"),
	"climber": preload("res://assets/icons/attack_climber.png"),
	"bomber": preload("res://assets/icons/attack_bomber.png"),
	"mage": preload("res://assets/icons/attack_mage.png"),
	"healer": preload("res://assets/icons/attack_healer.png"),
	"phantom": preload("res://assets/icons/attack_phantom.png"),
	"monk": preload("res://assets/icons/attack_monk.png"),
	"starfall": preload("res://assets/icons/chakram.png"),
}
var _jump_climber_icon: Texture2D = preload("res://assets/icons/jump_climber.png")
## Lilith buttons black and red (Micheal
## 2026-12-22): dash vanish is red mist and
## bats (skill_phantom), jump shadow step is
## the goodnight kiss through the portal
## (jump_phantom). Both medallions transparent
## in the corners; the old jump art carried
## opaque black corners, the black square.
var _jump_phantom_icon: Texture2D = preload("res://assets/icons/jump_phantom.png")
var _dash_icon: Texture2D = preload("res://assets/icons/dash_button.png")
## Dash button image is the class dash replacement, purple
## border really faded/melded like farm. Skill button generic
## craft/bag style. Farm-action
## painted style, craft/bag dark gold-rim family.
var skill_class := "shield"
var _skill_icons := {
	"shield": preload("res://assets/icons/skill_shield.png"),
	"archer": preload("res://assets/icons/skill_archer.png"),
	"mage": preload("res://assets/icons/skill_mage.png"),
	"monk": preload("res://assets/icons/skill_monk.png"),
	"climber": preload("res://assets/icons/skill_climber.png"),
	"bomber": preload("res://assets/icons/skill_bomber.png"),
	"healer": preload("res://assets/icons/skill_healer.png"),
	"starfall": preload("res://assets/icons/skill_starfall.png"),
	"phantom": preload("res://assets/icons/skill_phantom.png"),
}
## arc, fill, both, off (configurable). Invalid style reads
## as off, plainly: no arc, no fill, no ready ring, no dim.
var cooldown_style := "both":
	set(value):
		cooldown_style = value if value in ["arc", "fill", "both", "off"] else "off"
## Alpha-0 (or near) colors fall back to defaults instead of
## silently hiding cooldowns.
var cooldown_ready_color := Color(0.4, 1.0, 0.5, 0.95):
	set(value):
		cooldown_ready_color = value if value.a >= 0.05 else Color(0.4, 1.0, 0.5, 0.95)
var cooldown_charging_color := Color(1.0, 0.75, 0.3, 0.95):
	set(value):
		cooldown_charging_color = value if value.a >= 0.05 else Color(1.0, 0.75, 0.3, 0.95)

var _fingers := {}  # touch index -> role
var _finger_pos := {}
var _origin := Vector2.ZERO
var _pinch_dist := 0.0

const STICK_RADIUS := 95.0
## Farm profile: single center Action does all
## use/interact; right side Bag only. Crafting button
## deleted 2026-12-20: cooking lives at the tiki hut.
const FARM_BUTTONS := {
	"interact": {"label": "Action", "radius": 84.0, "offset": Vector2(-286, -146)},
	"bag": {"label": "Bag", "radius": 48.0, "offset": Vector2(-110, -110)},
}
const BUTTONS := {
	"attack": {"label": "Attack", "radius": 62.0, "offset": Vector2(-240, -110)},
	"jump": {"label": "Jump", "radius": 48.0, "offset": Vector2(-240, -240)},
	"dash": {"label": "Dash", "radius": 48.0, "offset": Vector2(-370, -110)},
	"craft": {"label": "Backpack", "radius": 48.0, "offset": Vector2(-110, -240)},
	"skill": {"label": "Skills", "radius": 48.0, "offset": Vector2(-110, -110)},
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_safe_insets()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_refresh_safe_insets()
		queue_redraw()

func _refresh_safe_insets() -> void:
	safe_insets = SafeAreaCluster.insets_from_display(
		get_viewport_rect().size,
		Rect2(DisplayServer.get_display_safe_area()),
		Vector2(DisplayServer.window_get_size()))

## Layout scale: buttons are authored for a 720p landscape thumb
## reach and scale with the short side of the viewport.
func _scale() -> float:
	var s := get_viewport_rect().size
	return UiScale.layout_factor(s)

func buttons() -> Dictionary:
	var specs := FARM_BUTTONS if profile == "farm" else BUTTONS
	var vp := get_viewport_rect().size
	var out := SafeAreaCluster.anchored_buttons(specs,
		vp, safe_insets)
	if layout_preset == "default" and button_scale == 1.0:
		return out
	var compact := 0.8 if layout_preset == "compact" else 1.0
	var anchor := vp - Vector2(
		float(safe_insets.get("right", 0.0)),
		float(safe_insets.get("bottom", 0.0)))
	var left := float(safe_insets.get("left", 0.0))
	for name in out:
		var center: Vector2 = anchor + (out[name][0]
			as Vector2 - anchor) * compact
		if layout_preset == "lefty":
			center.x = left + (anchor.x - center.x)
		out[name] = [center,
			float(out[name][1]) * compact * button_scale]
	return out

## Menu buttons never highlight (Micheal 2026-12-19: Bag
## double green highlight, never highlighted; Skills
## never). No green ring, no cooldown arc, no dim: plain
## medallion, press tint only. Action buttons keep their
## ready ring exactly as before.
const NEVER_HIGHLIGHT := ["craft", "skill", "bag"]
static func highlight_for(name: String, frac: float,
		is_locked: bool) -> bool:
	return name not in NEVER_HIGHLIGHT and frac >= 1.0 \
		and not is_locked

## Round medallion button: soft shadow so it melds into the
## scene, art, then cooldown fader and locked gray ON TOP
## (drawing them first hid them under the opaque art).
func _draw_round_button(at: Vector2, r: float, f: float, name: String,
		icon: Texture2D, pressed: bool) -> void:
	var is_locked: bool = bool(locked.get(name, false))
	var frac: float = clampf(float(cooldowns.get(name, 1.0)), 0.0, 1.0)
	var menu: bool = name in NEVER_HIGHLIGHT
	var ready: bool = highlight_for(name, frac, is_locked)
	draw_circle(at + Vector2(0, 3.0 * f), r * 0.98, Color(0, 0, 0, 0.35))
	var tint := Color(1.0, 1.0, 1.0, 0.97) if menu else Color(1.12, 1.12, 1.0, 0.97) if ready else Color(0.62, 0.62, 0.66, 0.9)
	if is_locked:
		tint = Color(0.42, 0.42, 0.46, 0.72)
	if pressed and not is_locked:
		tint = Color(1.3, 1.3, 1.1, 1.0)
	draw_texture_rect(icon, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)
	if not menu and cooldown_style != "off" and cooldowns.has(name):
		if cooldown_style in ["fill", "both"] and not ready and not is_locked:
			draw_circle(at, r * (1.0 - frac) * 0.92, Color(0, 0, 0, 0.38))
		if cooldown_style in ["arc", "both"] and not is_locked:
			draw_arc(at, r - 5.0 * f, -PI / 2.0, -PI / 2.0 + TAU * frac, 48,
				cooldown_ready_color if ready else cooldown_charging_color, 6.0 * f)
		# One ready ring only, action buttons only: the old
		# second outer arc on Bag/Skills was the double
		# green highlight Micheal called out.
	if is_locked:
		draw_circle(at, r * 0.92, Color(0.08, 0.08, 0.1, 0.42))
		draw_arc(at, r - 5.0 * f, 0, TAU, 48, Color(0.75, 0.75, 0.8, 0.55), 4.0 * f)

## Button medallion for a name, class-aware. Hyperion: dash
## previous skill medallion, jump spin cone, attack chakram
## donut; all three distinct (Micheal).
func icon_for(name: String) -> Texture2D:
	if name == "craft":
		return _craft_icon
	if name == "skill":
		return _skills_icon
	if name == "attack":
		return _attack_icons.get(skill_class, _attack_icon)
	if name == "jump":
		if not jump_class_unlocked:
			return _jump_icon
		match skill_class:
			"archer":
				return preload("res://assets/icons/trap.png")
			"bomber":
				return preload("res://assets/icons/big_bomb.png")
			"mage":
				return preload("res://assets/icons/frost_nova.png")
			"healer":
				return preload("res://assets/icons/jump_healer.png")
			"shield":
				return _jump_shield_icon
			"starfall":
				return _jump_starfall_icon
			"monk":
				return _jump_monk_icon
			"climber":
				return _jump_climber_icon
			"phantom":
				return _jump_phantom_icon
		return _jump_icon
	if name == "dash":
		if not dash_class_unlocked:
			return _dash_icon
		if skill_class == "monk":
			return _dash_monk_icon
		if skill_class == "bomber":
			return _dash_bomber_icon
		return _skill_icons.get(skill_class, _dash_icon)
	return _dash_icon

func _draw() -> void:
	var font := get_theme_default_font()
	var f := _scale()
	var all := buttons()
	for name in all:
		var at: Vector2 = all[name][0]
		var r: float = all[name][1]
		var pressed: bool = name in _fingers.values()
		if profile != "farm" and name not in ["craft", "skill", "jump", "attack", "dash"]:
			draw_circle(at, r, Color(0, 0, 0, 0.45))
			draw_circle(at, r - 3.0 * f, Color(1, 1, 1, 0.32 if pressed else 0.15))
			draw_arc(at, r - 6.0 * f, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.5 * f)
		var specs: Dictionary = FARM_BUTTONS if profile == "farm" else BUTTONS
		var label: String = specs[name]["label"]
		if profile != "farm" and name in ["craft", "skill", "jump", "attack", "dash"]:
			# Round painted medallion art, no text label.
			var icon2: Texture2D = icon_for(name)
			_draw_round_button(at, r, f, name, icon2, pressed)
			if name == "jump" and skill_class == "climber" \
					and jump_class_unlocked:
				# Zephyr jump icon reads double jump: twin
				# chevrons over the medallion.
				for k in 2:
					var cy := at.y - r * 0.52 + float(k) * r * 0.34
					draw_polyline(PackedVector2Array([
						at + Vector2(-r * 0.34, cy + r * 0.16),
						at + Vector2(0, cy - r * 0.16),
						at + Vector2(r * 0.34, cy + r * 0.16)]),
						Color(0.65, 0.95, 1.0), 5.0 * f)
			continue
		if profile == "farm" and name == "bag":
			_draw_round_button(at, r, f, name, _bag_icon, pressed)
			continue
		if profile == "farm" and name == "interact":
			label = action_label
			var aicon: Texture2D = _action_icons.get(label, _action_icons["JUMP"])
			_draw_round_button(at, r, f, name, aicon, pressed)
			continue
		draw_string(font, at + Vector2(-r, r * 0.18), label,
			HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(24 * f),
			Color(1, 1, 1, 0.95))
	if "move" in _fingers.values():
		var sr := STICK_RADIUS * f
		draw_arc(_origin, sr + 2.0 * f, 0, TAU, 40, Color(0, 0, 0, 0.45), 5.0 * f)
		draw_arc(_origin, sr, 0, TAU, 40, Color(1, 1, 1, 0.35), 3.0 * f)
		draw_circle(_origin + stick * sr, 38.0 * f + 3.0 * f, Color(0, 0, 0, 0.45))
		draw_circle(_origin + stick * sr, 38.0 * f, Color(1, 1, 1, 0.32))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			press_at(event.index, event.position)
		else:
			lift(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		drag_at(event.index, event.position, event.relative)
		queue_redraw()

## Fat-finger hit pad: thumbs land beside medallions, not
## on their exact rim. Hit area grows past the art, nearest
## button wins where pads overlap; visuals never move.
func _hit_pad() -> float:
	return maxf(10.0, 18.0 * _scale())

func _button_at(at: Vector2) -> String:
	var best := ""
	var best_ratio := INF
	var all := buttons()
	for name in all:
		var reach: float = float(all[name][1]) + _hit_pad()
		var ratio: float = at.distance_to(all[name][0]) / reach
		if ratio <= 1.0 and ratio < best_ratio:
			best_ratio = ratio
			best = name
	return best

## Held state is derived from live fingers, never toggled
## by one lift: two thumbs on attack keep it held until
## the last one leaves.
func _sync_held() -> void:
	attack_held = "attack" in _fingers.values()
	interact_held = "interact" in _fingers.values()

## Public so tests can drive the controls without a touchscreen.
func press_at(index: int, at: Vector2) -> void:
	# Hidden controls take no presses: settings/bindings
	# and farm panels hide the cluster, but _input kept
	# firing Action/Bag behind the panel (round fifteen).
	if not visible:
		return
	# Finger index reuse mid-hold must not leave the old role
	# stuck (attack_held with no finger on attack).
	if _fingers.has(index):
		lift(index)
	_finger_pos[index] = at
	var name := _button_at(at)
	if name != "":
		_fingers[index] = name
		_sync_held()
		match name:
			"jump":
				jump_pressed.emit()
			"dash":
				dash_pressed.emit()
			"attack":
				attack_held = true
				attack_pressed.emit()
			"craft":
				craft_pressed.emit()
			"interact":
				interact_held = true
				interact_pressed.emit()
			"skill":
				skill_pressed.emit()
			"bag":
				bag_pressed.emit()
		return
	if world_pick.is_valid() and bool(world_pick.call(at)):
		_fingers[index] = "world"
		return
	var size := get_viewport_rect().size
	var stick_side: bool = at.x > size.x * 0.5 \
		if layout_preset == "lefty" else at.x < size.x * 0.5
	if stick_side and at.y > size.y * 0.35 and not "move" in _fingers.values():
		_fingers[index] = "move"
		_origin = at
		stick = Vector2.ZERO
	else:
		_fingers[index] = "look"

func drag_at(index: int, at: Vector2, relative: Vector2) -> void:
	if not visible:
		return
	_finger_pos[index] = at
	var look_fingers: Array[int] = []
	for i in _fingers:
		if _fingers[i] == "look":
			look_fingers.append(i)
	if look_fingers.size() == 2 and index in look_fingers:
		var d: float = _finger_pos[look_fingers[0]].distance_to(_finger_pos[look_fingers[1]])
		if _pinch_dist > 0.0:
			zoom_changed.emit((_pinch_dist - d) * 0.03)
		_pinch_dist = d
		return
	# Slide-off: a thumb dragged well off its button lets go
	# (held releases, pressed visual clears) and becomes a
	# look finger instead of sticking the action forever.
	var role: String = str(_fingers.get(index, ""))
	var all := buttons()
	if role in all:
		var reach: float = float(all[role][1]) + _hit_pad() \
			+ 36.0 * _scale()
		if at.distance_to(all[role][0]) > reach:
			_fingers[index] = "look"
			_sync_held()
	match _fingers.get(index):
		"world":
			world_dragged.emit(at)
		"move":
			stick = ((at - _origin) / (STICK_RADIUS * _scale())).limit_length(1.0)
			if stick.length() < 0.12:
				stick = Vector2.ZERO
		"look":
			look_dragged.emit(relative, at)

## Device switch / panel close: drop every held role so no
## movement or action sticks. Call site packet for main:
## on aim device change away from touch, _touch.release_all().
func release_all() -> void:
	_fingers.clear()
	_finger_pos.clear()
	_pinch_dist = 0.0
	stick = Vector2.ZERO
	attack_held = false
	interact_held = false
	queue_redraw()

func lift(index: int) -> void:
	if _fingers.get(index) == "world":
		world_lifted.emit()
	_finger_pos.erase(index)
	_pinch_dist = 0.0
	if _fingers.get(index) == "move":
		stick = Vector2.ZERO
	_fingers.erase(index)
	_sync_held()
