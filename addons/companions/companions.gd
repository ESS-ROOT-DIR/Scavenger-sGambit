class_name CompanionsToolkit
extends RefCounted
## Companions toolkit: a damage floater, a guard pet,
## and a mend sprite, each with its own talk script
## and synthesized voice. Big reactions only, no
## routine chatter. The caller owns bodies, combat,
## and audio playback; this owns kinds, cards,
## scripts, chirp notes, follow geometry, the pet
## ground-follow step, and the floater blink.
##
## Kinds, cards, scripts, chirps, and every tuning
## number are caller vars with shipped defaults.
## Unknown kinds fall back to the default kind;
## an empty kind list answers empty, never crashes.
## Install: one preload line; delete to uninstall.
## Kinds/events/keys normalize (padded/StringName
## match clean); junk reads defaults, numbers cap.
## Round 145: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not a time,
## difficulty, seed, or nemesis flag, padded
## expression row keys hit exact-first, Vector2/int
## spots and Vector2 chirp notes land.
## Round 184: string/container times, difficulty,
## seed, gate, clearance, speeds, period, and
## expression values land; wrapped/cased kinds and
## events, wrapped kind lists/tables/rows, array/
## string/dict follow and pet-step shapes, and
## string/dict/comma chirp notes land; bool is not
## a number, lone kind/script strings stay junk,
## explicit nemesis bool only.

var talk_cooldown: Variant = 30.0
var pet_stun: Variant = 2.0
var pet_icd: Variant = 10.0
## mends, no 70% trigger, CD 10, heal 5% max HP,
## bubble 10% max HP stacking to a 20% cap,
## no overheal.
var sprite_heal_frac: Variant = 0.05
var sprite_bubble_frac: Variant = 0.10
var sprite_shield_cap_frac: Variant = 0.20
var sprite_cd: Variant = 10.0
var wisp_alpha: Variant = 0.45 ## translucent smokey
## EST): dragged through dirt and toppling. Root
## rides leg clearance over terrain at Pip's own
## xz, chase speed grows with distance, far snap
## beside owner, trot bob only while moving.
var pet_clearance: Variant = 0.29 ## leg bottom to root
var pet_walk_speed: Variant = 4.5
var pet_catchup_speed: Variant = 9.0
var pet_snap_dist: Variant = 12.0
var kinds: Variant = ["orby", "pet", "sprite"]
var default_kind: Variant = "orby"
var damage_kinds: Variant = ["orby"]
var rival_min_difficulty: Variant = 3
var blink_period: Variant = 3.4
var expressive_kinds: Variant = ["orby"]
## Floater expression per event: lid = eyelid close
## amount on top of blink, pupil/iris scale, bubble
## pop scale. Danger wide-eyed, shoot narrowed aim,
## kill delighted, near_death panic squint. Caller
## data; "act" is the neutral row every unknown
## event and non-expressive kind answers.
var expressions: Variant = {
	"act": {"lid": 0.0, "pupil": 1.0,
		"iris": 1.0, "bubble": 1.0},
	"danger": {"lid": -0.25, "pupil": 0.65,
		"iris": 1.25, "bubble": 1.2},
	"near_death": {"lid": 0.45, "pupil": 0.5,
		"iris": 1.35, "bubble": 1.35},
	"shoot": {"lid": 0.35, "pupil": 1.3,
		"iris": 0.9, "bubble": 1.1},
	"kill": {"lid": -0.15, "pupil": 1.45,
		"iris": 1.15, "bubble": 1.25},
}

var cards: Variant = {
	"orby": {"title": "Orby",
		"role": "Damage",
		"blurb": "Wheatley eye. Shoots foes for you.\nBeep boops. Big reactions only.",
		"color": Color(0.35, 0.75, 1.0)},
	"pet": {"title": "Pip",
		"role": "Guard",
		"blurb": "Cute pet. Stuns whoever hits you\nfor 2s, every 10s. No damage.",
		"color": Color(1.0, 0.62, 0.35)},
	"sprite": {"title": "Wisp",
		"role": "Mend",
		"blurb": "Heal sprite. Always mending:\nheal 5% + shield stacks to 20% max HP, every 10s.",
		"color": Color(0.55, 1.0, 0.65)},
}

## Own scripts per personality. Big reactions only:
## near_death and danger. No routine chatter.
var scripts: Variant = {
	"orby": {
		"near_death": ["BEEP BEEP BEEP!!", "BOOP?! BEEP!!",
			"WEE-OO WEE-OO!!"],
		"danger": ["Beep?!", "Boop boop!", "Bweep!"],
		"shoot": ["Pew!", "Bweep-pew!", "Boop! Pew!"],
		"kill": ["BEEP! Got one!", "Boop boop BOOP!",
			"Whee! Beep!"],
		"act": ["Beep boop!", "Bweep bweep!"]},
	"pet": {
		"near_death": ["YIP YIP YIP!!", "GRRRR!! YIP!!"],
		"danger": ["Grrr...", "Chirp chirp!", "Yip!"],
		"act": ["Chirp!", "Mrrp!"]},
	"sprite": {
		"near_death": ["♪♪♪!!", "✦♪✦♪!!"],
		"danger": ["♪?", "✦♪"],
		"act": ["♪✦♪", "✦♪✦"]},
}

## Synthesized voices: [frequency, seconds] notes.
## Orby square-ish beeps, pet chirps/growl lows,
## sprite high chime arpeggios. No samples.
var chirps: Variant = {
	"orby": {
		"near_death": [[1560.0, 0.09], [1560.0, 0.09],
			[2090.0, 0.14]],
		"danger": [[1180.0, 0.08], [880.0, 0.10]],
		"shoot": [[2090.0, 0.05], [1560.0, 0.06]],
		"kill": [[1320.0, 0.07], [1760.0, 0.07],
			[2349.0, 0.12]],
		"act": [[1320.0, 0.07], [1760.0, 0.09]]},
	"pet": {
		"near_death": [[1900.0, 0.06], [2300.0, 0.06],
			[1900.0, 0.08]],
		"danger": [[140.0, 0.16], [120.0, 0.16]],
		"act": [[2100.0, 0.05], [2600.0, 0.07]]},
	"sprite": {
		"near_death": [[2637.0, 0.08], [3136.0, 0.08],
			[3951.0, 0.12]],
		"danger": [[2349.0, 0.09], [2637.0, 0.11]],
		"act": [[3136.0, 0.07], [3951.0, 0.10]]},
}

const MAX_POS := 1000000.0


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
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount", "time", "t",
				"difficulty", "seed", "gate",
				"period", "lid", "pupil", "iris",
				"bubble", "freq", "frequency",
				"seconds", "duration"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk
## reads empty. Case is the caller's call.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "kind", "event", "line",
				"text"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _textv(v.values()[0], depth + 1)
	return ""


## A value lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
		if v.size() == 1:
			return _unwrap(v.values()[0],
				keys, depth + 1)
	return v


## A table lands bare, single-wrapped, or keyed by a
## wrapper name whose inner value is itself a table.
static func _tablev(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _tablev(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key) \
					and _fetch(v, key) is Dictionary:
				return _tablev(_fetch(v, key),
					keys, depth + 1)
	return v


## A list lands bare, wrapped, or keyed.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if v is Dictionary:
		for key in ["kinds", "lines", "rows", "notes", "chirps",
				"items", "value"]:
			if _has_key(v, key):
				return _listv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _listv(v.values()[0], depth + 1)
	return []
static func _clean(v: Variant) -> String:
	return _textv(v)


static func _key(v: Variant) -> String:
	return _textv(v).to_lower()


## Script lines keep their case; a lone string is
## junk and reads empty, wrapped entries land.
static func _clean_list(v: Variant) -> Array:
	var out: Array = []
	for item in _listv(v):
		var s := _clean(item)
		if s != "" and s not in out:
			out.append(s)
	return out


## Kind lists normalize cased/padded; a lone string
## is junk and reads empty.
static func _kind_list(v: Variant) -> Array:
	var out: Array = []
	for item in _listv(v):
		var s := _key(item)
		if s != "" and s not in out:
			out.append(s)
	return out


static func _num(v: Variant, fallback: float,
		lo: float, hi: float) -> float:
	var value := _numv(v)
	if is_nan(value):
		return fallback
	return clampf(value, lo, hi)


static func _table_get(table: Variant,
		key: String) -> Variant:
	table = _tablev(table, ["scripts", "chirps",
		"expressions", "table", "value"])
	if table is Dictionary:
		return _fetch(table, key.to_lower())
	return null


## Spots land as Vector3/2 (int too), [x, y, z] or
## [x, z] arrays, x/y/z dicts, comma text, wrapped.
static func _vec3(v: Variant, depth: int = 0) -> Vector3:
	if depth > 4:
		return Vector3.ZERO
	if v is Vector3 or v is Vector3i:
		return Vector3(_num(v.x, 0.0, -MAX_POS, MAX_POS),
			_num(v.y, 0.0, -MAX_POS, MAX_POS),
			_num(v.z, 0.0, -MAX_POS, MAX_POS))
	if v is Vector2 or v is Vector2i:
		return Vector3(_num(v.x, 0.0, -MAX_POS, MAX_POS),
			0.0, _num(v.y, 0.0, -MAX_POS, MAX_POS))
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _vec3(Array(v), depth + 1)
	if v is Array:
		if v.size() == 1:
			return _vec3(v[0], depth + 1)
		if v.size() == 2:
			return Vector3(
				_num(v[0], 0.0, -MAX_POS, MAX_POS), 0.0,
				_num(v[1], 0.0, -MAX_POS, MAX_POS))
		if v.size() >= 3:
			return Vector3(
				_num(v[0], 0.0, -MAX_POS, MAX_POS),
				_num(v[1], 0.0, -MAX_POS, MAX_POS),
				_num(v[2], 0.0, -MAX_POS, MAX_POS))
		return Vector3.ZERO
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")") \
			.split(",")
		if parts.size() in [2, 3]:
			return _vec3(Array(parts), depth + 1)
		return Vector3.ZERO
	if v is Dictionary:
		for key in ["spot", "pos", "position", "value"]:
			if _has_key(v, key):
				return _vec3(_fetch(v, key), depth + 1)
		if _has_key(v, "x"):
			return Vector3(
				_num(_fetch(v, "x"), 0.0,
					-MAX_POS, MAX_POS),
				_num(_fetch(v, "y", 0.0), 0.0,
					-MAX_POS, MAX_POS),
				_num(_fetch(v, "z", 0.0), 0.0,
					-MAX_POS, MAX_POS))
		if v.size() == 1:
			return _vec3(v.values()[0], depth + 1)
	return Vector3.ZERO


static func _seed(v: Variant) -> int:
	var value := _numv(v)
	if is_finite(value):
		return clampi(int(clampf(value,
			-1000000000.0, 1000000000.0)),
			-1000000000, 1000000000)
	return 0


## A chirp note lands as [freq, seconds] (string/
## container channels), a Vector2, a freq/seconds
## dict, comma text, or wrapped. Junk drops.
static func _note(raw: Variant) -> Array:
	raw = _unwrap(raw, ["note", "value"])
	var freq := NAN
	var seconds := NAN
	if raw is Vector2 or raw is Vector2i:
		freq = float(raw.x)
		seconds = float(raw.y)
	elif raw is Array and raw.size() >= 2:
		freq = _numv(raw[0])
		seconds = _numv(raw[1])
	elif raw is Dictionary:
		freq = _numv(_fetch(raw, "freq",
			_fetch(raw, "frequency", _fetch(raw, "x"))))
		seconds = _numv(_fetch(raw, "seconds",
			_fetch(raw, "duration", _fetch(raw, "y"))))
	elif typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(raw).strip_edges() \
			.trim_prefix("(").trim_suffix(")") \
			.split(",")
		if parts.size() >= 2:
			freq = _numv(parts[0])
			seconds = _numv(parts[1])
	if is_finite(freq) and is_finite(seconds):
		return [clampf(freq, 20.0, 20000.0),
			clampf(seconds, 0.0, 5.0)]
	return []
func valid_kind(kind: Variant) -> String:
	var clean_kinds := _kind_list(kinds)
	if clean_kinds.is_empty():
		return ""
	var wanted := _key(kind)
	if wanted in clean_kinds:
		return wanted
	var fallback := _key(default_kind)
	return fallback if fallback in clean_kinds \
		else str(clean_kinds[0])

## EST): Nightmare rivals each get a random
## companion, the nemesis always gets a random
## companion at any difficulty. Seeded so a run
## is stable across acts. "" means none.
func rival_companion_kind(difficulty: Variant,
		is_nemesis: Variant, seed_value: Variant) -> String:
	var clean_kinds := _kind_list(kinds)
	if clean_kinds.is_empty():
		return ""
	var gate_raw := _numv(rival_min_difficulty)
	var gate := _seed(rival_min_difficulty) \
		if is_finite(gate_raw) else 3
	if _seed(difficulty) < gate \
			and not (typeof(is_nemesis) == TYPE_BOOL
				and is_nemesis):
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed(seed_value) * 2654435761 + 97
	return clean_kinds[rng.randi_range(
		0, clean_kinds.size() - 1)]

func line(kind: Variant, event: Variant,
		seed_value: Variant) -> String:
	var by_event: Variant = _table_get(
		scripts, valid_kind(kind))
	var rows: Variant = _table_get(by_event, _key(event))
	var clean_rows := _clean_list(rows)
	if clean_rows.is_empty():
		return ""
	return str(clean_rows[absi(_seed(seed_value)) % clean_rows.size()])

func chirp(kind: Variant, event: Variant) -> Array:
	var by_event: Variant = _table_get(
		chirps, valid_kind(kind))
	var notes: Variant = _table_get(by_event, _key(event))
	var out: Array = []
	var listed: Array = []
	if notes is Dictionary and (_has_key(notes, "freq")
			or _has_key(notes, "frequency")):
		listed = [notes]
	elif notes is Array and notes.size() == 1 \
			and notes[0] is Array \
			and notes[0].size() >= 2 \
			and not (notes[0][0] is Array
				or notes[0][0] is Dictionary):
		# A lone [freq, seconds] note list, not a
		# wrapped list of notes.
		listed = notes
	else:
		listed = _listv(notes)
	for raw_note in listed:
		var note := _note(raw_note)
		if not note.is_empty():
			out.append(note)
	return out
func deals_damage(kind: Variant) -> bool:
	var valid := valid_kind(kind)
	return valid != "" and valid in _kind_list(damage_kinds)

## Pip walks the ground beside you, Wheatley floats
## at the shoulder, Wisp circles your body. Offset
## from the owner, cam-relative right/back supplied.
func follow_offset(kind: Variant, t: Variant,
		right: Variant, back: Variant,
		recoil: Variant = 0.0) -> Vector3:
	var clean_t := _num(t, 0.0, -MAX_POS, MAX_POS)
	var clean_right: Vector3 = _vec3(right)
	var clean_back: Vector3 = _vec3(back)
	var clean_recoil := _num(recoil, 0.0, -10.0, 10.0)
	match valid_kind(kind):
		"pet":
			# xz target only; pet_step owns y from
			# terrain at Pip's own xz.
			return clean_right * 1.0 + clean_back * 0.5 \
				+ Vector3(0, _num(pet_clearance, 0.29,
					0.0, 10.0), 0)
		"sprite":
			var a := clean_t * 2.2
			return Vector3(cos(a) * 0.95,
				1.45 + sin(clean_t * 3.4) * 0.18,
				sin(a) * 0.95)
		_:
			return clean_right * 0.9 \
				+ clean_back * (0.4 + clean_recoil * 0.35) \
				+ Vector3(0, 2.1 + sin(clean_t * 3.0) * 0.15
					+ clean_recoil * 0.2, 0)

## One ground-follow step for Pip. current and
## target_xz world space (target y ignored),
## ground_y terrain height at the stepped xz.
## Returns {pos, yaw, speed_frac}: pos feet on
## ground plus trot bob scaled by speed, yaw faces
## travel (tail rides +z, forward -z), speed_frac
## 0 idle to 1 full catch-up for leg swing.
func pet_step(current: Variant,
		target_xz: Variant, ground_y: Variant,
		delta: Variant, t: Variant) -> Dictionary:
	var clean_current: Vector3 = _vec3(current)
	var clean_target: Vector3 = _vec3(target_xz)
	var clean_ground := _num(ground_y, 0.0,
		-MAX_POS, MAX_POS)
	var clean_delta := _num(delta, 0.0, 0.0, 3600.0)
	var clean_t := _num(t, 0.0, -MAX_POS, MAX_POS)
	var flat := Vector2(clean_target.x - clean_current.x,
		clean_target.z - clean_current.z)
	var dist := flat.length()
	var pos := clean_current
	var speed_frac := 0.0
	var yaw := atan2(-flat.x, -flat.y) \
		if dist > 0.05 else 0.0
	if dist > _num(pet_snap_dist, 12.0, 0.0, 1000.0):
		pos.x = clean_target.x
		pos.z = clean_target.z
	elif dist > 0.05:
		var speed := lerpf(
			_num(pet_walk_speed, 4.5, 0.0, 100.0),
			_num(pet_catchup_speed, 9.0, 0.0, 100.0),
			clampf((dist - 1.5) / 4.0, 0.0, 1.0))
		var step := minf(dist, speed * clean_delta)
		var dir := flat / dist
		pos.x += dir.x * step
		pos.z += dir.y * step
		speed_frac = clampf(step / maxf(clean_delta, 0.001)
			/ maxf(_num(pet_catchup_speed, 9.0, 0.0, 100.0),
				0.001), 0.0, 1.0)
	pos.y = clean_ground + _num(pet_clearance, 0.29, 0.0, 10.0) \
		+ absf(sin(clean_t * 9.0)) * 0.05 * speed_frac
	return {"pos": pos, "yaw": yaw,
		"speed_frac": speed_frac,
		"moving": dist > 0.05}

## Wheatley blink: 0 open, 1 closed, brief every
## ~3.4s with a double-blink sometimes.
func blink_amount(t: Variant) -> float:
	var period := _num(blink_period, 3.4, 0.01, 3600.0)
	var clean_t := _num(t, 0.0, -MAX_POS, MAX_POS)
	var phase := fmod(absf(clean_t), period) * (3.4 / period)
	if phase < 0.14:
		return sin(phase / 0.14 * PI)
	if phase > 3.05 and phase < 3.19:
		return sin((phase - 3.05) / 0.14 * PI) * 0.7
	return 0.0

## Expression row for a kind and event, as a copy
## the caller may scale freely. Only expressive
## kinds emote; everyone else, and every unknown
## event, answers the neutral "act" row. A caller
## table with no usable neutral row still answers
## the shipped neutral, never crashes.
func expression(kind: Variant,
		event: Variant) -> Dictionary:
	var shipped := {"lid": 0.0, "pupil": 1.0,
		"iris": 1.0, "bubble": 1.0}
	var neutral := _expr_row(
		_table_get(expressions, "act"), shipped)
	if valid_kind(kind) not in _kind_list(expressive_kinds):
		return neutral
	var row: Variant = _table_get(expressions, _key(event))
	row = _tablev(row, ["row", "expression", "value",
		"table"])
	if not row is Dictionary or row.is_empty():
		return neutral
	return _expr_row(row, neutral)


func _expr_row(row: Variant, base: Dictionary) -> Dictionary:
	return {"lid": _num(_table_get(row, "lid"),
			_num(base.get("lid"), 0.0, -1.0, 1.0),
			-1.0, 1.0),
		"pupil": _num(_table_get(row, "pupil"),
			_num(base.get("pupil"), 1.0, 0.0, 4.0),
			0.0, 4.0),
		"iris": _num(_table_get(row, "iris"),
			_num(base.get("iris"), 1.0, 0.0, 4.0),
			0.0, 4.0),
		"bubble": _num(_table_get(row, "bubble"),
			_num(base.get("bubble"), 1.0, 0.0, 4.0),
			0.0, 4.0)}
