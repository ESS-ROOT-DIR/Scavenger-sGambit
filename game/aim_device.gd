extends RefCounted
## Aim device tracker: which input device last meant business,
## for AimSnap profile selection. Fixes two audit soft spots:
## 1. Mouse MOTION flipped device to mouse, so a keyboard
##    player nudging the mouse got exact-click aim until the
##    next key press. Now only a mouse BUTTON sets mouse;
##    motion only updates cursor position.
## 2. Pad axis jitter flipped device to pad. Now joypad motion
##    must clear PAD_AXIS_THRESHOLD; buttons always count.
##
## Integration (main.gd, schema lane): replace the device
## tracking block in _unhandled_input with
##   _aim.feed(event)
## and read _aim.device / _aim.mouse_pos in _player_aim.
## Touch attack button: _aim.set_touch() before _on_attack.
## Right-stick look: _aim.feed_stick(look) where look is the
## deadzoned Vector2; only real deflection flips to pad.

const PAD_AXIS_THRESHOLD := 0.35

var device := "touch"
var mouse_pos := Vector2.ZERO

## Feed one input event. Returns true when device changed.
func feed(event: InputEvent) -> bool:
	var before := device
	if event is InputEventMouseMotion:
		mouse_pos = event.position
	elif event is InputEventMouseButton:
		mouse_pos = event.position
		if event.pressed:
			device = "mouse"
	elif event is InputEventJoypadButton:
		if event.pressed:
			device = "pad"
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > PAD_AXIS_THRESHOLD:
			device = "pad"
	elif event is InputEventScreenTouch:
		if event.pressed:
			device = "touch"
	elif event is InputEventKey:
		if event.pressed and not event.echo:
			device = "keyboard"
	return device != before

## Right-stick look vector, already deadzoned by caller.
## Returns true when device changed.
func feed_stick(look: Vector2) -> bool:
	if look.length() > PAD_AXIS_THRESHOLD and device != "pad":
		device = "pad"
		return true
	return false

func set_touch() -> void:
	device = "touch"
