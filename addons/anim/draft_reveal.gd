extends Node
## Shrine relic draft card reveal, as data. Three cards stagger in,
## hover/selected lift, pick pulses then the hand dismisses.
## Scene wiring in main.gd draft panel:
##   var reveal := DraftReveal.new(); add_child(reveal)
##   reveal.start(3)
##   # per frame per card i: card.modulate.a = reveal.alpha(i)
##   #   card.scale = Vector2.ONE * reveal.card_scale(i)
##   #   card.position.y = base_y - reveal.lift(i)
##   # hover/tap: reveal.set_hover(i); pick: reveal.pick(i)
##   reveal.dismissed.connect(close_draft_panel)

signal card_revealed(index: int)
signal picked(index: int)
signal dismissed

const STAGGER := 0.16
const REVEAL_TIME := 0.38
const PULSE_TIME := 0.32
const DISMISS_TIME := 0.3
const HOVER_LIFT := 14.0
const SELECT_LIFT := 22.0

var reduced_motion := false
var _count := 0
var _elapsed := -1.0
var _hover := -1
var _picked := -1
var _pick_elapsed := -1.0
var _revealed := {}
var _stats := {"starts": 0, "reveals": 0, "picks": 0, "dismissals": 0}

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["revealed"] = _revealed.size()
	out["picked"] = _picked
	out["done"] = done()
	return out

func start(card_count: int = 3) -> void:
	_count = maxi(card_count, 1)
	_elapsed = 0.0
	_hover = -1
	_picked = -1
	_pick_elapsed = -1.0
	_revealed.clear()
	_stats["starts"] += 1
	if reduced_motion:
		_elapsed = reveal_total()
		_reveal_due()
	else:
		tick(0.0)

func reveal_total() -> float:
	return STAGGER * float(_count - 1) + REVEAL_TIME

func all_revealed() -> bool:
	return _count > 0 and _revealed.size() >= _count

func set_hover(index: int) -> void:
	if _picked >= 0:
		return
	_hover = index if index >= 0 and index < _count else -1

func hover() -> int:
	return _hover

## Pick is only accepted once every card has revealed, so a tap
## during the stagger cannot choose a card not yet seen.
func pick(index: int) -> bool:
	if _picked >= 0 or not all_revealed() or index < 0 or index >= _count:
		return false
	_picked = index
	_pick_elapsed = 0.0
	_stats["picks"] += 1
	picked.emit(index)
	if reduced_motion:
		_pick_elapsed = PULSE_TIME + DISMISS_TIME
		_finish_dismiss()
	return true

func picked_index() -> int:
	return _picked

func done() -> bool:
	return _picked >= 0 and _pick_elapsed >= PULSE_TIME + DISMISS_TIME

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if _elapsed < 0.0:
		return
	if _picked >= 0:
		if done():
			return
		_pick_elapsed = minf(_pick_elapsed + delta, PULSE_TIME + DISMISS_TIME)
		if done():
			_finish_dismiss()
		return
	_elapsed = minf(_elapsed + delta, reveal_total())
	_reveal_due()

func _reveal_due() -> void:
	for i in _count:
		if not _revealed.has(i) and _elapsed >= STAGGER * float(i):
			_revealed[i] = true
			_stats["reveals"] += 1
			card_revealed.emit(i)

func _finish_dismiss() -> void:
	_stats["dismissals"] += 1
	dismissed.emit()

func _ease(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)

## Per-card reveal progress 0..1.
func progress(index: int) -> float:
	if _elapsed < 0.0:
		return 0.0
	return _ease((_elapsed - STAGGER * float(index)) / REVEAL_TIME)

func alpha(index: int) -> float:
	var base := progress(index)
	if _picked >= 0:
		if index == _picked:
			return 1.0 - _dismiss_t()
		return base * (1.0 - _dismiss_t())
	return base

## Scale: cards grow in, picked card pulses, then all shrink out.
func card_scale(index: int) -> float:
	var base := lerpf(0.82, 1.0, progress(index))
	if index == _hover and _picked < 0:
		base *= 1.05
	if _picked >= 0:
		if index == _picked:
			var pulse := sin(clampf(_pick_elapsed / PULSE_TIME, 0.0, 1.0) * PI)
			base *= 1.0 + pulse * 0.16
		base *= 1.0 - _dismiss_t() * 0.25
	return base

## Vertical lift in pixels: hover/selected rise, reveal rises in.
func lift(index: int) -> float:
	var rise := (1.0 - progress(index)) * -26.0
	if _picked >= 0:
		return rise + (SELECT_LIFT if index == _picked else 0.0)
	if index == _hover:
		return rise + HOVER_LIFT
	return rise

func _dismiss_t() -> float:
	if _picked < 0:
		return 0.0
	return _ease((_pick_elapsed - PULSE_TIME) / DISMISS_TIME)
