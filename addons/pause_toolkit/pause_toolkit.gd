class_name PauseToolkit
extends RefCounted
## Pause toolkit: generic pause/settings wiring, caller-applies.
## Owns the origin a subpanel was opened from (Back/Close
## returns there, never the wrong menu), shapes the pause
## button list, and hosts a caller-supplied settings surface.
## The game owns panels and scene changes; this owns the
## pause contract. Zero dependencies.
##
##   var pause := PauseToolkit.new()
##   var entries := pause.pause_entries(actions, subpanels)
##   pause.build_settings_ui(layer, my_settings_control,
##       settings_res, on_applied, on_closed, on_controls, rows)
##   pause.open_settings(settings_res)
##
## The settings control is duck-typed: bind(res), open(),
## and add_extra_row(row) are called only when the control
## has those methods, and applied / closed /
## controls_requested are connected only when it has those
## signals. A bare Control is a legal settings surface.
## Round 150: Variant entry points and caller vars,
## padded/StringName action/row keys land first-wins,
## single-string forced lists and single rows land,
## junk visibility reads visible, junk settings
## surfaces read closed, never aborts the caller.
## Round 189: padded/cased keys land exact-first;
## wrapped/keyed/pair origin, ids, forced lists,
## controls, nodes, settings seams, hooks, label
## text, and entry rows/actions land. Visibility
## stays explicit bool only (junk reads visible),
## bool is not text, wrong-arity hooks stay inert.
## Junk is inert, never a script error: origin and panel
## ids normalize, wrong-arity actions and duck-typed seams
## (bind/open/load/add_extra_row/label/entry) are skipped,
## freed/junk panels read closed, rebuilding settings never
## double-connects controls_requested, blank button names
## read shipped, junk label returns keep the old label
## (numbers stringify), and junk entry labels/keys skip.

## Panel a subpanel was opened from: "pause", "main", "hub",
## or "" for no origin (Close resumes play).
var origin: Variant = ""
var settings_ui: Variant = null
var _controls_host: Variant = null
var _controls_fn := Callable()

## Raw text lands wrapped/keyed, padding preserved
## (label text keeps its shipped spacing).
static func _raw_textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v)
	if v is PackedStringArray and v.size() == 1:
		return _raw_textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _raw_textv(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _raw_textv(v[1], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "name", "label"]:
			if _has_key(v, key):
				return _raw_textv(_lookup(v, key),
					depth + 1)
	return ""


static func _live(v: Variant) -> bool:
	return typeof(v) == TYPE_OBJECT and is_instance_valid(v)


static func _hook(v: Variant) -> Variant:
	return _unwrap(v,
		["value", "fn", "hook", "callable", "action"])


static func _callable0(action: Variant) -> bool:
	var inner: Variant = _hook(action)
	return inner is Callable and inner.is_valid() \
		and inner.get_argument_count() == 0


static func _hook0(action: Variant) -> Callable:
	var inner: Variant = _hook(action)
	if inner is Callable and inner.is_valid() \
			and inner.get_argument_count() == 0:
		return inner
	return Callable()


## A list lands bare, wrapped, keyed, or as one entry.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if _live(v):
		return [v]
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return [v]
	if v is PackedStringArray:
		return Array(v)
	if v is Array:
		if v.size() == 1 and (v[0] is Array
				or v[0] is Dictionary):
			var inner: Array = _listv(v[0], depth + 1)
			if not inner.is_empty():
				return inner
		return v
	if v is Dictionary:
		if v.is_empty():
			return []
		if v.size() == 1:
			for key in ["value", "items", "list",
					"entries", "controls", "forced",
					"rows", "panels"]:
				if _has_key(v, key):
					return _listv(_lookup(v, key),
						depth + 1)
		var out: Array = []
		for k in v:
			out.append(k)
		return out
	return []
static func _method_arity(obj: Object, method: String) -> int:
	if obj == null or not obj.has_method(method):
		return -1
	return Callable(obj, method).get_argument_count()


static func _signal_arity(obj: Object, sig: String) -> int:
	for entry in obj.get_signal_list():
		if entry["name"] == sig:
			return entry["args"].size()
	return -1


## Connect only when the callable can take the signal's
## arguments; fewer is fine, more would error on emit.
static func _connectable(obj: Object, sig: String,
		action: Callable) -> bool:
	return action.is_valid() and obj.has_signal(sig) \
		and action.get_argument_count() <= _signal_arity(obj, sig) \
		and not obj.is_connected(sig, action)
static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Variant, key: String) -> bool:
	if d is Dictionary:
		if d.has(key):
			return true
		for k in d:
			if _key_name(k) == _key_name(key):
				return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _lookup(d: Variant, key: String,
		fallback: Variant = null) -> Variant:
	if d is Dictionary:
		if d.has(key):
			return d[key]
		for k in d:
			if _key_name(k) == _key_name(key):
				return d[k]
	return fallback


## Text lands bare, single-wrapped, packed, or keyed;
## junk, numbers, and bool read empty.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _textv(v[1], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "name", "label", "id",
                "key", "origin", "panel"]:
			if _has_key(v, key):
				return _textv(_lookup(v, key), depth + 1)
	return ""


static func _clean(v: Variant) -> String:
	return _textv(v)


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant, depth: int = 0) -> float:
	if depth > 4:
		return NAN
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v if is_finite(v) else NAN
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			var f := s.to_float()
			return f if is_finite(f) else NAN
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v), depth + 1)
	if v is Array and v.size() == 1:
		return _numv(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _numv(v[1], depth + 1)
	if v is Dictionary:
		for key in ["value", "count", "n", "amount"]:
			if _has_key(v, key):
				return _numv(_lookup(v, key), depth + 1)
	return NAN


static func _put(out: Dictionary, k: Variant,
		value: Variant) -> void:
	var norm := _key_name(k)
	if norm == "":
		return
	for old in out.keys():
		if _key_name(old) == norm:
			if typeof(k) in [TYPE_STRING,
					TYPE_STRING_NAME] \
					and String(k) == norm \
					and String(old) != norm:
				out.erase(old)
				out[k] = value
			return
	out[k] = value


## A table lands bare, wrapped, keyed, as one
## [key, value] pair, or as pair entries.
static func _dictv(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Dictionary:
		if v.size() == 1:
			for key in ["opts", "options", "row",
					"entry", "item", "value", "data",
					"config", "choice", "rival",
					"actions", "save", "result"]:
				if _has_key(v, key):
					var inner: Variant = _lookup(v, key)
					if inner is Dictionary \
							or inner is Array:
						return _dictv(inner, depth + 1)
		return v
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _dictv(v[0], depth + 1)
		if v.size() == 2 and _key_name(v[0]) != "" \
				and not (v[1] is Dictionary) \
				and not (v[1] is Array
					and v[1].size() >= 1
					and v[1][0] is Array):
			return {v[0]: v[1]}
		var out := {}
		for entry in v:
			if entry is Array and entry.size() >= 2 \
					and _key_name(entry[0]) != "":
				_put(out, entry[0], entry[1])
			elif entry is Dictionary:
				for k in entry:
					_put(out, k, entry[k])
		return out
	return {}


static func _is_pair_row(v: Variant) -> bool:
	if not (v is Array) or v.is_empty():
		return false
	for entry in v:
		if not (entry is Array) or entry.size() < 2 \
				or _key_name(entry[0]) == "":
			return false
	return true


## A row list lands bare, wrapped, keyed, as a keyed
## map, or as one row. A lone string stays junk.
static func _rows(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is PackedStringArray:
		return Array(v)
	if v is Array:
		if _is_pair_row(v):
			return [v]
		if v.size() == 2 \
				and _key_name(v[0]) in ["label", "key"] \
				and not (v[1] is Dictionary) \
				and not (v[1] is Array):
			return [v]
		if v.size() == 1 and v[0] is Array:
			if _is_pair_row(v[0]):
				return v
			if v[0].size() == 2 \
					and _key_name(v[0][0]) in ["label", "key"]:
				return v
			return _rows(v[0], depth + 1)
		return v
	if v is Dictionary:
		if v.is_empty():
			return []
		if v.size() == 1:
			for key in ["rows", "items", "list",
					"entries", "value", "catalog",
					"choices", "roster", "pool",
					"rivals"]:
				if _has_key(v, key):
					var inner: Variant = _lookup(v, key)
					if inner is Array \
							or inner is Dictionary \
							or inner is PackedStringArray:
						return _rows(inner, depth + 1)
		for key in ["label", "key"]:
			if _has_key(v, key):
				return [v]
		var mapped: Array = []
		for k in v:
			var row: Variant = v[k]
			if row is Dictionary:
				var copy: Dictionary = row.duplicate()
				if not _has_key(copy, "id"):
					copy["id"] = _clean(k)
				mapped.append(copy)
			elif row is Array:
				mapped.append(row)
			else:
				return [v]
		return mapped
	return []


## A value lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) in keys:
		return _unwrap(v[1], keys, depth + 1)
	if v is Dictionary and v.size() == 1:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_lookup(v, key),
					keys, depth + 1)
	return v


static func _nodev(v: Variant) -> Variant:
	var inner: Variant = _unwrap(v,
		["value", "node", "parent", "host",
			"layer", "control", "panel"])
	if typeof(inner) == TYPE_OBJECT \
			and is_instance_valid(inner) \
			and inner is Node:
		return inner
	return null


static func _objv(v: Variant) -> Variant:
	var inner: Variant = _unwrap(v,
		["value", "res", "resource", "settings",
			"node", "control"])
	if typeof(inner) == TYPE_OBJECT \
			and is_instance_valid(inner):
		return inner
	return null
func open_from(from: Variant, action: Variant = Callable()) -> void:
	origin = _clean(from)
	var hook := _hook0(action)
	if hook.is_valid():
		hook.call()


## Consume the origin: where Back/Close should return.
func take_origin() -> String:
	var taken := _clean(origin)
	origin = ""
	return taken


func clear_origin() -> void:
	origin = ""


func settings_open() -> bool:
	var ui: Variant = _nodev(settings_ui)
	return ui != null and ui is CanvasItem and ui.visible


static func any_open(controls: Variant) -> bool:
	for control in _listv(controls):
		var node: Variant = _nodev(control)
		if node != null and node is CanvasItem \
				and node.visible:
			return true
	return false
## Forced-choice panels: a choice the game is waiting on.
## User toggles (pause/bag/settings, Esc, Android back)
## must never replace one, or the choice and its
## continuation are lost. Internal flow still advances
## forced to forced through the game's own open calls;
## this gate is user entry. The forced list is caller
## data: panel ids the caller cannot afford to lose.
static func is_forced(panel_id: Variant,
		forced: Variant) -> bool:
	var clean := _clean(panel_id)
	if clean == "":
		return false
	for entry in _listv(forced):
		if _clean(entry) == clean:
			return true
	return false
## True when a user toggle may open next_id over the
## current panel. Ordinary panels switch freely; a
## hidden or same-id current panel never blocks.
static func can_user_replace(current_id: Variant,
		current_visible: Variant, next_id: Variant,
		forced: Variant) -> bool:
	# Explicit false only: junk visibility reads visible,
	# so a forced panel is never replaced on a guess.
	var visible_now: bool = current_visible \
		if typeof(current_visible) == TYPE_BOOL else true
	if not visible_now \
			or (_clean(current_id) != ""
				and _clean(current_id) == _clean(next_id)):
		return true
	return not is_forced(current_id, forced)


## Freeze a spawned subtree in pause even when its host
## is PROCESS_MODE_ALWAYS: projectiles, arcs and dust
## parented to an always-live host otherwise fly and
## hit behind panels. Returns the node for chaining;
## null in, null out.
static func freeze(node: Variant) -> Variant:
	var target: Variant = _nodev(node)
	if target == null:
		return null
	target.process_mode = Node.PROCESS_MODE_PAUSABLE
	for child in target.get_children():
		freeze(child)
	return target

## Host the caller's settings control once: parent it, keep it
## live while the tree is paused, give its panel a dark style
## (a transparent default panel floats sliders over the world),
## then wire whatever duck-typed surface it offers. Save/Back
## semantics live in the control; the caller applies and
## returns to origin. Extra rows are the caller's controls.
func build_settings_ui(layer: Variant, control: Variant,
		settings_res: Variant = null,
		on_applied: Variant = Callable(),
		on_closed: Variant = Callable(),
		on_controls: Variant = Callable(),
		extra_rows: Variant = []) -> Variant:
	control = _nodev(control)
	if control == null or not (control is Control):
		settings_ui = null
		return null
	settings_ui = control
	layer = _nodev(layer)
	settings_res = _objv(settings_res)
	on_applied = _hook(on_applied)
	if not (on_applied is Callable):
		on_applied = Callable()
	on_closed = _hook(on_closed)
	if not (on_closed is Callable):
		on_closed = Callable()
	on_controls = _hook(on_controls)
	extra_rows = _listv(extra_rows)
	if settings_ui.name == "" or settings_ui.name.begins_with("@"):
		settings_ui.name = "SettingsUI"
	settings_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	if layer != null and settings_ui.get_parent() == null:
		layer.add_child(settings_ui)
	_style_dark_panel(settings_ui)
	if settings_res != null \
			and _method_arity(settings_ui, "bind") == 1:
		settings_ui.call("bind", settings_res)
	if _connectable(settings_ui, "applied", on_applied):
		settings_ui.connect("applied", on_applied)
	if _connectable(settings_ui, "closed", on_closed):
		settings_ui.connect("closed", on_closed)
	if _callable0(on_controls) \
			and settings_ui.has_signal("controls_requested") \
			and _signal_arity(settings_ui,
				"controls_requested") >= 0:
		if not (_controls_host == settings_ui
				and _controls_fn.is_valid()):
			if _controls_host != null \
					and is_instance_valid(_controls_host) \
					and _controls_fn.is_valid() \
					and _controls_host.has_signal(
						"controls_requested") \
					and _controls_host.is_connected(
						"controls_requested", _controls_fn):
				_controls_host.disconnect(
					"controls_requested", _controls_fn)
			var hosted := settings_ui
			_controls_host = settings_ui
			_controls_fn = func() -> void:
				hosted.visible = false
				on_controls.call()
			settings_ui.connect("controls_requested", _controls_fn)
	if _method_arity(settings_ui, "add_extra_row") == 1:
		for row in extra_rows:
			settings_ui.call("add_extra_row", row)
	return settings_ui


func _style_dark_panel(control: Control) -> void:
	var panels: Array = []
	if control is PanelContainer:
		panels.append(control)
	for child in control.get_children():
		if child is PanelContainer:
			panels.append(child)
	for panel in panels:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.05, 0.09, 0.94)
		style.border_color = Color(0.85, 0.65, 0.2)
		style.set_border_width_all(2)
		style.set_corner_radius_all(14)
		style.content_margin_left = 18
		style.content_margin_right = 18
		style.content_margin_top = 14
		style.content_margin_bottom = 14
		panel.add_theme_stylebox_override("panel", style)


## Load before bind, every open: sliders show saved values,
## never stale defaults. Duck-typed like build_settings_ui;
## a control with no open() is simply shown.
func open_settings(settings_res: Variant = null) -> bool:
	var ui: Variant = _nodev(settings_ui)
	if ui == null or not (ui is Control):
		return false
	settings_ui = ui
	settings_res = _objv(settings_res)
	if settings_res != null \
			and _method_arity(settings_res, "load_settings") == 0:
		settings_res.call("load_settings")
	if settings_res != null \
			and _method_arity(settings_ui, "bind") == 1:
		settings_ui.call("bind", settings_res)
	if _method_arity(settings_ui, "open") == 0:
		settings_ui.call("open")
	else:
		settings_ui.visible = true
	return true


## A settings extra-row button whose press returns its new
## label (texture quality and the like).
func label_button(button_name: Variant, text: Variant,
		on_press: Variant = Callable()) -> Button:
	var button := Button.new()
	var clean_name := _clean(button_name)
	button.name = clean_name if clean_name != "" else "LabelButton"
	button.text = _raw_textv(text)
	var hook := _hook0(on_press)
	button.pressed.connect(func() -> void:
		if hook.is_valid():
			var next: Variant = hook.call()
			var raw := _raw_textv(next)
			if raw.strip_edges() != "":
				button.text = raw
			else:
				var n := _numv(next)
				if not is_nan(n) and is_finite(n):
					button.text = str(
						int(n) if n == int(n) else n))
	return button
## Pause entries in order: Resume first, then the caller's
## subpanels wrapped with origin "pause" so their Back
## returns here, then the exits clearing origin. Entries are
## [label, Callable] pairs. subpanels and exits are arrays of
## {"label": ..., "key": ...} dicts naming keys in actions;
## exits defaults to Main Menu / Exit to Home. Rows whose
## action is missing or not a Callable are skipped, so a
## game wires only the panels it has.
func pause_entries(actions: Variant, subpanels: Variant = [],
		exits: Variant = []) -> Array:
	var entries: Array = []
	var table := _dictv(actions)
	_append_entry(entries, "Resume", _lookup(table, "resume"))
	for row in _rows(subpanels):
		var label := _row_label(row)
		var action: Variant = _lookup(table, _row_key(row))
		if label == "" or not _callable0(action):
			continue
		var sub_action := _hook0(action)
		entries.append([label, func() -> void:
			open_from("pause", sub_action)])
	var exit_rows := _rows(exits)
	if exit_rows.is_empty():
		exit_rows = [
			{"label": "Main Menu", "key": "main_menu"},
			{"label": "Exit to Home", "key": "exit"},
		]
	for row in exit_rows:
		var label := _row_label(row)
		var action: Variant = _lookup(table, _row_key(row))
		if label == "" or not _callable0(action):
			continue
		var exit_action := _hook0(action)
		entries.append([label, func() -> void:
			clear_origin()
			exit_action.call()])
	return entries
func _append_entry(entries: Array, label: String,
		action: Variant) -> void:
	var hook := _hook0(action)
	if hook.is_valid():
		entries.append([label, hook])


static func _row_label(row: Variant) -> String:
	if row is Array and not _is_pair_row(row) \
			and row.size() >= 1:
		return _clean(row[0])
	return _clean(_lookup(_dictv(row), "label", ""))


static func _row_key(row: Variant) -> String:
	if row is Array and not _is_pair_row(row) \
			and row.size() >= 2:
		return _clean(row[1])
	return _clean(_lookup(_dictv(row), "key", ""))
