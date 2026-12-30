class_name CleanseToolkit
extends RefCounted
## Cleanse toolkit: shed crowd control and damage
## over time in three tiers, one call each.
## clear_cc(body) sheds movement locks only (stun
## clock, the shared/stacking slow slots, plus any
## caller-named CC timer/array meta); damage over
## time keeps ticking. clear_cc(body, true) is the
## full cleanse: DoTs go too. clear_dots(body) sheds
## DoTs only, CC stays, so a vanish/stealth break
## cannot be undone by the next tick.
## A slow published by a DoT is CC riding damage:
## CC-only cleanse unpublishes it (clear_slow when
## the status node offers it, slow_mult/slow_stacks
## meta reset) and keeps the damage.
## Status node is duck-typed: a child named
## node_name with clear_all() (and optionally
## clear_slow()). No singleton. Install: one
## preload line; depends on slow_toolkit only.
##
## Junk is inert, never a script error: StringName
## caller keys clear like strings, junk key
## entries stay inert, a freed brain never breaks
## the cleanse.
## Round 149: wrong-arity clear_all/clear_slow
## seams are inert (they errored inside and aborted
## clear_cc before the slow reset and brain wake),
## single-string CC key containers land as one key,
## wildcard status names find nothing.
## Round 137: entry points take Variant (typed args
## script-errored on junk), dots/wake_brain count
## only as explicit bool, padded node/key names
## strip and match their clean twins, junk key
## containers are inert.
## Round 176: body/node/key/brain single, wrapped,
## keyed, and array-entry containers land, string/
## container alive lands (bool is not a number);
## dots/wake_brain stay explicit bool only and cased
## node/meta names stay distinct.
## Round 188: text/label-keyed node and key names and
## pair/array-entry bodies and brains land; the rest
## of the round-176 surface probed clean, no change.
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")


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
## number, junk and non-finite read NAN.
static func _numv(v: Variant) -> float:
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
		for key in ["value", "count", "n", "amount",
				"seconds", "duration", "freedom",
				"delta", "time", "left", "need"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _clean_name(v: Variant) -> String:
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _clean_name(v[0])
	if v is Array and v.size() == 1:
		return _clean_name(v[0])
	if v is Dictionary:
		for key in ["name", "node_name", "key",
				"value", "stun_key", "id", "text",
				"label"]:
			if _has_key(v, key):
				return _clean_name(_fetch(v, key))
	return ""


static func _body(v: Variant) -> Node:
	if v is Node and is_instance_valid(v):
		return v
	if v is Array and v.size() == 1:
		return _body(v[0])
	if v is Array and v.size() >= 2:
		if _key_name(v[0]) in ["body", "node",
				"target", "owner", "value"]:
			return _body(v[1])
		return _body(v[0])
	if v is Dictionary:
		for key in ["body", "node", "target",
				"owner", "value"]:
			if _has_key(v, key):
				return _body(_fetch(v, key))
		if v.size() == 1:
			return _body(v.values()[0])
	return null


static func _add_key(out: Array, name: String) -> void:
	if name.is_valid_identifier() and name not in out:
		out.append(name)


static func _keys_into(v: Variant, out: Array) -> void:
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		_add_key(out, _clean_name(v))
	elif typeof(v) == TYPE_PACKED_STRING_ARRAY:
		for key in v:
			_add_key(out, String(key).strip_edges())
	elif typeof(v) == TYPE_ARRAY:
		for entry in v:
			if entry is Array and entry.size() >= 2 \
					and typeof(entry[0]) in [TYPE_STRING,
						TYPE_STRING_NAME] \
					and typeof(entry[1]) not in [TYPE_ARRAY,
						TYPE_DICTIONARY,
						TYPE_PACKED_STRING_ARRAY]:
				_add_key(out, _clean_name(entry[0]))
			elif entry is Dictionary:
				_keys_into(entry, out)
			else:
				_add_key(out, _clean_name(entry))
	elif typeof(v) == TYPE_DICTIONARY:
		var named := false
		for key in ["key", "name", "id", "text",
				"label"]:
			if _has_key(v, key):
				_add_key(out, _clean_name(_fetch(v, key)))
				named = true
				break
		for key in ["keys", "cc_timer_keys",
				"cc_array_keys", "items", "value"]:
			if _has_key(v, key):
				_keys_into(_fetch(v, key), out)
				named = true
				break
		for k in v:
			if _key_name(k) not in ["key", "name", "id",
					"text", "label", "keys",
					"cc_timer_keys", "cc_array_keys",
					"items", "value"]:
				_add_key(out, _clean_name(k))
		if not named and v.is_empty():
			pass


static func _keys(v: Variant) -> Array:
	var out := []
	_keys_into(v, out)
	return out


static func _brain(v: Variant) -> Variant:
	if typeof(v) == TYPE_OBJECT and is_instance_valid(v) \
			and "enabled" in v:
		return v
	if v is Array and v.size() == 1:
		return _brain(v[0])
	if v is Array and v.size() >= 2:
		if _key_name(v[0]) in ["brain", "node",
				"value"]:
			return _brain(v[1])
		return _brain(v[0])
	if v is Dictionary:
		if _has_key(v, "enabled"):
			return v
		for key in ["brain", "node", "value"]:
			if _has_key(v, key):
				return _brain(_fetch(v, key))
		if v.size() == 1:
			return _brain(v.values()[0])
	return null


static func _alive(v: Variant) -> bool:
	if typeof(v) == TYPE_BOOL:
		return v
	var n := _numv(v)
	return not is_nan(n) and n != 0.0
## The status node is a plain child name only: a
## path ("../Victim/StatusEffects", "/root/...",
## "%Unique") must never reach another body's
## status node, so anything but a bare child name
## finds nothing.
static func _status_node(body: Node,
		node_name: Variant) -> Node:
	var name := _clean_name(node_name)
	if name == "" or name in [".", ".."] \
			or "/" in name or ":" in name \
			or "*" in name or "?" in name \
			or name.begins_with("%"):
		return null
	return body.get_node_or_null(name)


## Duck-typed seam, exact arity only: a clear_all
## that wants an argument is not the seam, and
## calling it errored inside the cleanse.
static func _call0(node: Node, method: String) -> bool:
	if node == null or not node.has_method(method):
		return false
	if Callable(node, method).get_argument_count() != 0:
		return false
	node.call(method)
	return true


## Shed DoTs only. True when a status node with
## clear_all() was found and cleared.
static func clear_dots(body: Variant,
		node_name: Variant = "StatusEffects") -> bool:
	var b := _body(body)
	if b == null:
		return false
	var se: Node = _status_node(b, node_name)
	return _call0(se, "clear_all")


## Shed CC; dots=true also sheds DoTs. Caller CC
## clocks ride cc_timer_keys (zeroed) and caller
## CC stack lists ride cc_array_keys (emptied);
## junk entries are inert. A brain property, when
## present and the body is alive, wakes back up:
## stun had it off, cleanse turns it back on.
static func clear_cc(body: Variant,
		dots: Variant = false,
		cc_timer_keys: Variant = [],
		cc_array_keys: Variant = [],
		stun_key: Variant = "stun_left",
		node_name: Variant = "StatusEffects",
		wake_brain: Variant = true) -> bool:
	var b := _body(body)
	if b == null:
		return false
	var stun_name := _clean_name(stun_key)
	if stun_name.is_valid_identifier():
		b.set_meta(stun_name, 0.0)
	SlowToolkit.clear(b)
	for tname in _keys(cc_timer_keys):
		b.set_meta(tname, 0.0)
	for aname in _keys(cc_array_keys):
		b.set_meta(aname, [])
	var se: Node = _status_node(b, node_name)
	if typeof(dots) == TYPE_BOOL and dots:
		_call0(se, "clear_all")
	else:
		_call0(se, "clear_slow")
		b.set_meta("slow_mult", 1.0)
		b.set_meta("slow_stacks", 0)
	if b.get("slow_mult") != null:
		b.set("slow_mult", 1.0)
	if typeof(wake_brain) == TYPE_BOOL and wake_brain:
		var brain: Variant = _brain(b.get("brain"))
		if _alive(b.get("alive")) and brain != null:
			brain.enabled = true
	return true
