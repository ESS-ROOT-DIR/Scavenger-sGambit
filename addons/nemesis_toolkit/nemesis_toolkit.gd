class_name NemesisToolkit
extends RefCounted
## Nemesis toolkit: generic arena-duel contract, caller-applies.
## Owns the arena identity lookup (the rival whose disposition
## is "nemesis", never an assumed roster slot), the once-only
## arena opening, and the one-claim premium reward state. The
## game owns bodies, panels, persistence, and scene flow; this
## owns the rules that must not drift or repeat. Reward and
## ally resolution are injected Callables, so no game rules
## live here. Zero dependencies.
##
##   var nemesis := NemesisToolkit.new()
##   plan = nemesis.begin_arena(roster_names, rival_state)
##   reward = nemesis.begin_reward(season_week, rewarded_week,
##       reward_resolver)
##   claim = nemesis.claim_premium(choice)  # ok exactly once
##
## reward_resolver(season_week, rewarded_week) returns
## {"reward_choices": [...], "repeat_reward": {...}}: choices
## offered means a first-in-period premium is claimable, empty
## choices means the repeat reward pays instead. The optional
## ally resolver(rival_state) returns {"name": ..., "mode": ...}
## Names, dispositions, weeks and choices normalize
## (padded/StringName match clean); choices cap finite.
## or a plain name; without one, the ally is whoever carries
## disposition "friend".

var _arena_open: Variant = false
var _reward_resolved: Variant = false
var _pending_choices: Variant = []
var _premium_claimed: Variant = false
## Hard cap: a premium offer never lists unbounded choices.
const MAX_CHOICES := 100

var nemesis_name: Variant = ""
var ally_name: Variant = ""
var nemesis_index: Variant = -1
var ally_index: Variant = -1


## Round 136: junk values are inert. Entry points take
## Variant (typed args script-errored on junk), names
## strip with case kept, ids normalize, numerics clamp
## finite before int conversion.
## Round 151: Variant caller vars, padded/StringName
## disposition/ally/reward keys land first-wins,
## plain-string dispositions, packed roster and
## single/packed choices land, arity-checked resolvers inert,
## bool is not a number, junk never aborts caller.
## Round 175: string numerics land and bool is not a
## number, padded/cased keys land exact-first with plain
## writes, single, wrapped, keyed, and array-entry
## containers and text containers land.
## Round 190: pair/wrapped state and roster, pair/
## packed numerics, wrapped ally/reward resolvers,
## wrapped/keyed/pair-entry resolved and repeat
## shapes land. Bool is not a number, explicit-bool
## flags only, lone string roster stays junk,
## wrong-arity resolvers stay inert.
static func _num(v: Variant, depth: int = 0) -> float:
	if depth > 4:
		return NAN
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v if is_finite(v) else NAN
	if typeof(v) == TYPE_STRING \
			or typeof(v) == TYPE_STRING_NAME:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			var f := s.to_float()
			return f if is_finite(f) else NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _num(Array(v), depth + 1)
	if v is Array and v.size() == 1:
		return _num(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _num(v[1], depth + 1)
	if v is Dictionary:
		for key in ["value", "count", "n", "index",
				"week", "fallback", "amount"]:
			if _has_key(v, key):
				return _num(_fetch(v, key), depth + 1)
	return NAN


static func _key_name(k: Variant) -> String:
	if typeof(k) == TYPE_STRING \
			or typeof(k) == TYPE_STRING_NAME:
		return String(k).strip_edges().to_lower()
	return ""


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
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
	return v


static func _callable_v(v: Variant,
		arity: int) -> Callable:
	var inner: Variant = _unwrap(v,
		["value", "resolver", "callable", "hook",
			"ally_resolver", "reward_resolver"])
	if typeof(inner) == TYPE_CALLABLE \
			and inner.is_valid() \
			and inner.get_argument_count() == arity:
		return inner
	return Callable()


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


## A table lands bare, wrapped, keyed, or as pair
## entries. A single pair only lands when its key
## is a known field, so positional pairs stay
## positional.
static func _dictv(v: Variant, known: Array = [],
		depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Dictionary:
		if v.size() == 1:
			for key in ["value", "opts", "options",
					"row", "entry", "item", "data",
					"config", "result", "reward",
					"ally"]:
				if _has_key(v, key):
					var inner: Variant = _fetch(v, key)
					if inner is Dictionary \
							or inner is Array:
						return _dictv(inner, known,
							depth + 1)
		return v
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _dictv(v[0], known, depth + 1)
		if v.size() == 2 \
				and _key_name(v[0]) in known:
			return {v[0]: v[1]}
		var pairs: bool = not v.is_empty()
		for entry in v:
			if not (entry is Array) \
					or entry.size() < 2 \
					or _key_name(entry[0]) == "":
				pairs = false
		if pairs:
			var out := {}
			for entry in v:
				_put(out, entry[0], entry[1])
			return out
	return {}
static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


static func _lookup(d: Variant, key: String,
		fallback: Variant = null) -> Variant:
	if d is Dictionary:
		return _fetch(d, key, fallback)
	return fallback


static func _clean_str(v: Variant,
		depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) == TYPE_STRING \
			or typeof(v) == TYPE_STRING_NAME:
		return String(v).strip_edges()
	if v is PackedStringArray and not v.is_empty():
		return _clean_str(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _clean_str(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _clean_str(v[1], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "title", "id",
				"choice", "disposition", "mode", "ally",
				"nemesis", "week", "reward_week",
				"season_week", "text"]:
			if _has_key(v, key):
				return _clean_str(_fetch(v, key),
					depth + 1)
	return ""
static func _clean_id(v: Variant) -> String:
	return _clean_str(v).to_lower()


static func _clean_int(v: Variant, fallback: int,
		lo: int, hi: int) -> int:
	var n := _num(v)
	if is_nan(n):
		return fallback
	return clampi(int(clampf(n, float(lo), float(hi))),
		lo, hi)


static func _clean_float(v: Variant, fallback: float,
		lo: float, hi: float) -> float:
	var n := _num(v)
	if is_nan(n):
		return fallback
	return clampf(n, lo, hi)


static func _clean(v: Variant) -> String:
	return _clean_str(v)


static func _flag(v: Variant, fallback: bool = false) -> bool:
	return v if typeof(v) == TYPE_BOOL else fallback


static func _callable_ok(v: Variant, arity: int) -> bool:
	return typeof(v) == TYPE_CALLABLE and v.is_valid() \
		and v.get_argument_count() == arity


## Array, packed names, one plain name, a wrapped or
## keyed table, or a single named entry.
static func _rows(v: Variant,
		allow_single: bool = true,
		depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is Array:
		if v.size() == 1 and (v[0] is Array
				or v[0] is PackedStringArray
				or v[0] is Dictionary):
			return _rows(v[0], allow_single,
				depth + 1)
		return v
	if v is PackedStringArray:
		return Array(v)
	if allow_single and typeof(v) in [TYPE_STRING,
			TYPE_STRING_NAME]:
		return [v]
	if v is Dictionary:
		for key in ["names", "roster", "choices",
				"reward_choices", "rows", "items",
				"value"]:
			if _has_key(v, key):
				var inner: Variant = _fetch(v, key)
				if inner is Array \
						or inner is PackedStringArray \
						or inner is Dictionary \
						or typeof(inner) in [TYPE_STRING,
							TYPE_STRING_NAME]:
					return _rows(inner, true,
						depth + 1)
		for key in ["name", "title", "id", "choice"]:
			if _has_key(v, key):
				var named := _clean_str(_fetch(v, key))
				return [named] if named != "" else []
		return v.keys()
	return []
static func _week(v: Variant) -> String:
	var text := _clean_str(v)
	if text != "":
		return text
	var n := _num(v)
	if is_nan(n):
		return ""
	return str(int(n)) if n == floorf(n) else str(n)


static func _index_of(names: Variant,
		wanted: Variant) -> int:
	var rows := _rows(names, false)
	var want := _clean_id(wanted)
	if want == "":
		return -1
	for i in rows.size():
		if _clean_id(rows[i]) == want:
			return i
	return -1


## [name, disposition] pairs from a state table, an
## array of entries/pairs, or a wrapped table.
static func _state_pairs(v: Variant,
		depth: int = 0) -> Array:
	var out: Array = []
	if depth > 4:
		return out
	if v is Array:
		if v.size() == 2 \
				and not (v[0] is Dictionary) \
				and not (v[1] is Dictionary) \
				and _clean_str(v[0]) != "" \
				and _clean_str(v[1]) != "":
			return [[v[0], v[1]]]
		if v.size() == 1 and (v[0] is Array
				or (v[0] is Dictionary
					and not _has_key(v[0], "name")
					and not _has_key(v[0], "title")
					and not _has_key(v[0],
						"disposition")
					and not _has_key(v[0], "mode"))):
			return _state_pairs(v[0], depth + 1)
		for entry in v:
			var row := _dictv(entry,
				["name", "title", "disposition",
					"mode"])
			if not row.is_empty():
				out.append([_fetch(row, "name",
					_fetch(row, "title")),
					_fetch(row, "disposition",
						_fetch(row, "mode"))])
			elif entry is Array and entry.size() >= 2:
				out.append([entry[0], entry[1]])
		return out
	if v is Dictionary:
		if v.size() == 1:
			for key in ["state", "rivals",
					"rival_state", "value", "rows",
					"entries"]:
				if _has_key(v, key):
					var inner: Variant = _fetch(v, key)
					if inner is Dictionary \
							or inner is Array:
						return _state_pairs(inner,
							depth + 1)
		for raw_name in v:
			var entry: Variant = v[raw_name]
			var carried: Variant = _lookup(entry,
				"disposition", "") \
				if entry is Dictionary else entry
			out.append([raw_name, carried])
	return out
## Repeat reward as a plain dict: a dict, a wrapped
## dict, or array-entry pairs/entries.
static func _repeat_dict(v: Variant,
		depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Dictionary:
		if v.size() == 1:
			for key in ["repeat_reward", "reward",
					"value"]:
				if _has_key(v, key):
					var inner: Variant = _fetch(v, key)
					if inner is Dictionary \
							or inner is Array:
						return _repeat_dict(inner,
							depth + 1)
		return v.duplicate(true)
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _repeat_dict(v[0], depth + 1)
		if v.size() == 2 and _clean_str(v[0]) != "" \
				and not (v[1] is Array):
			var single := {}
			_put(single, _clean_str(v[0]),
				v[1].duplicate(true)
					if v[1] is Dictionary else v[1])
			return single
		var out := {}
		for entry in v:
			if entry is Array and entry.size() >= 2:
				var k := _clean_str(entry[0])
				if k != "":
					_put(out, k,
						entry[1].duplicate(true)
							if entry[1] is Dictionary
							or entry[1] is Array
							else entry[1])
			elif entry is Dictionary:
				var k2 := _clean_str(_fetch(entry, "id",
					_fetch(entry, "name",
						_fetch(entry, "key"))))
				if k2 != "":
					_put(out, k2, _fetch(entry, "value",
						_fetch(entry, "amount",
							_fetch(entry, "count"))))
		return out
	return {}
## Row of a profile table for any index, clamped into the
## table so a stray index can never crash the build. Empty
## table reads as an empty row; array rows are duplicated so
## callers cannot mutate the table through the result.
static func profile_at(table: Variant,
		index: Variant) -> Variant:
	var rows: Array = []
	var raw: Variant = table
	if raw is Array and raw.size() == 2 \
			and _key_name(raw[0]) in ["rows", "row",
				"table", "items", "value"]:
		raw = raw[1]
	if raw is Array and raw.size() == 1 \
			and raw[0] is Dictionary \
			and (_has_key(raw[0], "rows")
				or _has_key(raw[0], "table")
				or _has_key(raw[0], "items")
				or _has_key(raw[0], "value")):
		raw = raw[0]
	if raw is Array:
		rows = raw
	elif raw is PackedStringArray:
		rows = Array(raw)
	elif raw is Dictionary:
		var table_dict := _dictv(raw)
		var wrapped := false
		for key in ["rows", "table", "items", "value"]:
			if _has_key(table_dict, key):
				var inner: Variant = _fetch(
					table_dict, key)
				if inner is Array:
					rows = inner
					wrapped = true
					break
				if inner is PackedStringArray:
					rows = Array(inner)
					wrapped = true
					break
		if not wrapped:
			rows = [table_dict]
	if rows.is_empty():
		return []
	var at := _clean_int(index, 0, 0, rows.size() - 1)
	var row: Variant = rows[at]
	if row is Array:
		return row.duplicate()
	if row is Dictionary:
		return row.duplicate()
	return row
## First rival (sorted, deterministic) carrying `disposition`,
## or "" when nobody does. Identity comes from state, not
## roster order. Non-dict state entries are skipped.
static func disposition_name(rival_state: Variant,
		disposition: Variant) -> String:
	var want := _clean_id(disposition)
	if want == "":
		return ""
	var hits: Array = []
	for pair in _state_pairs(rival_state):
		var name := _clean_str(pair[0])
		if name != "" and _clean_id(pair[1]) == want:
			hits.append(name)
	hits.sort()
	return hits[0] if not hits.is_empty() else ""
## Index of `wanted` in roster `names`; when the person is not
## in this roster, the fallback body is repurposed so the
## arena still fields the nemesis. -1 only for an empty roster.
static func body_index(names: Variant,
		wanted: Variant, fallback: Variant = 0) -> int:
	var rows := _rows(names, false)
	if rows.is_empty():
		return -1
	var at := _index_of(rows, wanted)
	if at >= 0:
		return at
	return _clean_int(fallback, 0, 0, rows.size() - 1)
## Plan the arena from roster names + rival state. Pure read:
## the caller marks bodies. Ally joins only when the ally is
## actually in the roster and is not the nemesis body.
func plan_arena(names: Variant,
		rival_state: Variant,
		ally_resolver: Variant = Callable()) -> Dictionary:
	var rows := _rows(names, false)
	if not (rival_state is Dictionary) \
			and not (rival_state is Array):
		rival_state = {}
	nemesis_name = disposition_name(rival_state, "nemesis")
	nemesis_index = body_index(rows, nemesis_name)
	var ally_mode := "solo"
	var ally_fn := _callable_v(ally_resolver, 1)
	if ally_fn.is_valid():
		var resolved: Variant = ally_fn.call(rival_state)
		var resolved_dict := _dictv(resolved,
			["name", "mode"])
		if not resolved_dict.is_empty():
			resolved = resolved_dict
		if resolved is Dictionary:
			ally_name = _clean(_lookup(resolved, "name", ""))
			ally_mode = _clean_id(_lookup(resolved, "mode", "ally"))
			if ally_mode == "":
				ally_mode = "ally"
		elif resolved is Array and not resolved.is_empty():
			ally_name = _clean(resolved[0])
			ally_mode = _clean_id(resolved[1]) \
				if resolved.size() > 1 else "ally"
			if ally_mode == "":
				ally_mode = "ally"
		else:
			ally_name = _clean(resolved)
			ally_mode = "ally"
	else:
		ally_name = disposition_name(rival_state, "friend")
		ally_mode = "ally" if ally_name != "" else "solo"
	ally_index = _index_of(rows, ally_name)
	if ally_index < 0 or ally_index == nemesis_index:
		ally_index = -1
		ally_name = ""
		ally_mode = "solo"
	return {
		"ok": nemesis_index >= 0,
		"nemesis_name": nemesis_name,
		"nemesis_index": nemesis_index,
		"nemesis_body_repurposed": nemesis_name != ""
			and nemesis_index >= 0 and (
				_clean_id(rows[nemesis_index])
				!= _clean_id(nemesis_name)),
		"ally_name": ally_name,
		"ally_index": ally_index,
		"ally_mode": ally_mode,
	}
## Open the arena exactly once per run. A second Face press
## (the panel used to stay live behind the arena) is refused,
## so the nemesis can never be rebuilt and re-scaled by
## repeat clicks.
func begin_arena(names: Variant,
		rival_state: Variant,
		ally_resolver: Variant = Callable()) -> Dictionary:
	if _flag(_arena_open):
		return {"ok": false, "reason": "arena_already_open",
			"nemesis_name": _clean(nemesis_name),
			"nemesis_index": _clean_int(nemesis_index, -1,
				-1, 1000000),
			"ally_name": _clean(ally_name),
			"ally_index": _clean_int(ally_index, -1,
				-1, 1000000)}
	var plan := plan_arena(names, rival_state, ally_resolver)
	if _flag(plan.get("ok", false)):
		_arena_open = true
	return plan
func arena_open() -> bool:
	return _flag(_arena_open)


## Resolve a nemesis kill exactly once per arena, through the
## caller's reward resolver. First kill of the period offers
## the premium choices and names the week the caller must
## persist immediately; a repeat period pays the small repeat
## reward instead. Later deaths in the same arena resolve
## nothing, so respawn/re-kill can never farm the premium or
## the repeat. No resolver refuses without consuming the
## one resolution.
func begin_reward(season_week: Variant,
		rewarded_week: Variant,
		reward_resolver: Variant = Callable()) -> Dictionary:
	if _flag(_reward_resolved):
		return {"ok": false, "reason": "already_resolved",
			"reward_choices": [], "repeat_reward": {}}
	var reward_fn := _callable_v(reward_resolver, 2)
	if not reward_fn.is_valid():
		return {"ok": false, "reason": "no_reward_resolver",
			"reward_choices": [], "repeat_reward": {}}
	_reward_resolved = true
	var week := _week(season_week)
	if week == "":
		week = "unkeyed"
	var resolved: Variant = reward_fn.call(
		week, _week(rewarded_week))
	var choices_raw: Variant = []
	var repeat_raw: Variant = {}
	var resolved_dict := _dictv(resolved,
		["reward_choices", "repeat_reward",
			"choices", "repeat"])
	if not resolved_dict.is_empty():
		resolved = resolved_dict
	if resolved is Dictionary:
		choices_raw = _lookup(resolved,
			"reward_choices",
			_lookup(resolved, "choices", []))
		repeat_raw = _lookup(resolved,
			"repeat_reward",
			_lookup(resolved, "repeat", {}))
	elif resolved is Array:
		if resolved.size() > 0:
			choices_raw = resolved[0]
		if resolved.size() > 1:
			repeat_raw = resolved[1]
	_pending_choices = []
	for raw_choice in _rows(choices_raw):
		var choice := _clean(raw_choice)
		var seen := false
		for pending in _pending_choices:
			if _clean_id(pending) == _clean_id(choice):
				seen = true
		if choice != "" and not seen:
			_pending_choices.append(choice)
			if _pending_choices.size() >= MAX_CHOICES:
				break
	_premium_claimed = false
	return {
		"ok": true,
		"first": not _pending_choices.is_empty(),
		"reward_choices": _pending_choices.duplicate(),
		"repeat_reward": _repeat_dict(repeat_raw),
		"reward_week": week,
	}
func _pending_rows() -> Array:
	if _pending_choices is Array \
			or _pending_choices is Dictionary \
			or _pending_choices is PackedStringArray:
		return _rows(_pending_choices, false)
	return []


func premium_pending() -> bool:
	return not _pending_rows().is_empty() \
		and not _flag(_premium_claimed)


## Claim one premium choice. Ok exactly once, only for a
## choice the reward actually offered; every later click is
## refused, which is what bounds the premium per period.
func claim_premium(choice: Variant) -> Dictionary:
	var want := _clean_id(choice)
	if _flag(_premium_claimed):
		return {"ok": false, "reason": "already_claimed"}
	if true:
		for offered in _pending_rows():
			if want != "" and _clean_id(offered) == want:
				_premium_claimed = true
				_pending_choices = []
				return {"ok": true, "choice": offered}
	return {"ok": false, "reason": "not_offered"}
## Fresh run: arena and reward state reset. The persisted
## reward week lives with the caller and is not touched here.
func reset() -> void:
	_arena_open = false
	_reward_resolved = false
	_pending_choices = []
	_premium_claimed = false
	nemesis_name = ""
	ally_name = ""
	nemesis_index = -1
	ally_index = -1
