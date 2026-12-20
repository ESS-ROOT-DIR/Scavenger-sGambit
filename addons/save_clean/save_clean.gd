extends RefCounted
## Save tamper cleaning (round sixteen, 2026-12-19).
## One seam for every untrusted save container: JSON can
## hand back any type in any field, and int() on a dict
## or array is a script error, not a fallback. Every
## function here takes Variant data in and returns a
## bounded, correctly typed value out. Wrong types fall
## back, counts clamp, bloat caps, nested junk drops.
## No autoload, no reach into meta/main: preload once.
## Toolkit addon: data dicts in, cleaned data out.

const MAX_COUNT := 999999
const MAX_KEYS := 64
const MAX_KEY_LEN := 64
const MAX_TEXT_LEN := 512

## Numeric save field or fallback: JSON numbers only,
## never NaN/inf, never int(dict) script errors.
static func integer(value: Variant, fallback: int = 0) -> int:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and not is_nan(float(value)) \
			and not is_inf(float(value)):
		return int(clampf(float(value), -9.0e15, 9.0e15))
	return fallback

static func clamped_int(value: Variant, lo: int, hi: int,
		fallback: int = 0) -> int:
	return clampi(integer(value, fallback), lo, hi)

static func number(value: Variant, fallback: float = 0.0) -> float:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and not is_nan(float(value)) \
			and not is_inf(float(value)):
		return clampf(float(value), -9.0e15, 9.0e15)
	return fallback

## Short clean string: only real strings survive, capped.
## str(dict) would launder junk into a plausible id.
static func text(value: Variant, cap: int = MAX_TEXT_LEN) -> String:
	if typeof(value) != TYPE_STRING:
		return ""
	return str(value).left(maxi(0, cap))

## id -> count stock map. Keys are short strings, values
## positive clamped counts; zero/negative/wrong-typed
## rows drop instead of listing clutter. allowed, when
## non-empty, is the known-id list.
static func count_map(raw: Variant, allowed: Array = [],
		cap: int = MAX_COUNT) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= MAX_KEYS:
			break
		var id := text(key, MAX_KEY_LEN)
		if id == "" or (not allowed.is_empty() \
				and id not in allowed):
			continue
		var n := clamped_int(raw[key], 0, cap)
		if n > 0:
			out[id] = n
	return out

## id -> int map where zero is a real value (timestamps,
## tiers, days). Values clamp to [lo, hi].
static func int_map(raw: Variant, lo: int, hi: int,
		allowed: Array = []) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= MAX_KEYS:
			break
		var id := text(key, MAX_KEY_LEN)
		if id == "" or typeof(raw[key]) not in [TYPE_INT, TYPE_FLOAT] \
				or (not allowed.is_empty() and id not in allowed):
			continue
		out[id] = clamped_int(raw[key], lo, hi, lo)
	return out

## Deduped short-string list, capped. allowed, when
## non-empty, is the known-id list.
static func string_list(raw: Variant, allowed: Array = [],
		cap: int = 64) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	for value in raw:
		if out.size() >= cap:
			break
		var id := text(value, MAX_KEY_LEN)
		if id == "" or id in out or (not allowed.is_empty() \
				and id not in allowed):
			continue
		out.append(id)
	return out

## Shallow scalar dict: string keys, bool/finite-number/
## capped-string values only. Nested containers drop, so
## a tampered vessel/season/weekly record can neither
## crash a typed reader nor bloat the next save.
static func scalar_dict(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= MAX_KEYS:
			break
		var id := text(key, MAX_KEY_LEN)
		if id == "":
			continue
		var value: Variant = raw[key]
		match typeof(value):
			TYPE_BOOL:
				out[id] = bool(value)
			TYPE_INT, TYPE_FLOAT:
				if not is_nan(float(value)) \
						and not is_inf(float(value)):
					out[id] = clampf(float(value),
						-9.0e15, 9.0e15) \
						if typeof(value) == TYPE_FLOAT \
						else value
			TYPE_STRING:
				out[id] = text(value)
	return out

## Farm plots: a list of plot dicts, capped at the owned
## plot count. A non-dict row becomes an empty plot in
## place (positions are plot identity, never shift).
## Scalar fields survive cleaned; the one nested field,
## pest, is scalar-cleaned; everything else nested drops.
static func plots(raw: Variant, max_plots: int) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	for row in raw:
		if out.size() >= maxi(0, max_plots):
			break
		if not row is Dictionary:
			out.append({"state": "empty", "planted_at": 0})
			continue
		var plot := scalar_dict(row)
		# Known numeric fields integer-clamp: a float
		# 1e30 planted_at would overflow the farm's
		# raw int() readers downstream.
		for key in ["planted_at", "half_at", "pest_day",
				"rain_credited_unix", "rain_credited_day",
				"grow_span", "tend_cuts", "rain_cuts",
				"growth_anchor"]:
			if plot.has(key):
				plot[key] = clamped_int(plot[key],
					-1, 9999999999, 0)
		# Unix timestamps never sit in the future: a
		# clock-forward save froze the 24h growth clock
		# at banked progress until that date arrived.
		var now_unix := int(Time.get_unix_time_from_system())
		for key in ["planted_at", "half_at",
				"rain_credited_unix", "growth_anchor"]:
			if plot.has(key) and int(plot[key]) > now_unix:
				plot[key] = now_unix
		for key in ["rain_bonus", "tend_cut_total",
				"growth_banked"]:
			if plot.has(key):
				plot[key] = clampf(number(plot[key]), 0.0, 100.0)
		# Pest only with a real kind: farm dot-accesses
		# pest.kind, an empty pest dict is a crash.
		if row.get("pest") is Dictionary:
			var pest := scalar_dict(row["pest"])
			if text(pest.get("kind", ""), 32) != "":
				if pest.has("severity"):
					pest["severity"] = clamped_int(
						pest["severity"], 0, 3, 1)
				if pest.has("yield_loss"):
					pest["yield_loss"] = clampf(
						number(pest["yield_loss"]), 0.0, 1.0)
				if pest.has("growth_mult"):
					pest["growth_mult"] = clampf(
						number(pest["growth_mult"], 1.0),
						0.1, 10.0)
				plot["pest"] = pest
		if text(plot.get("state", "")) == "":
			plot["state"] = "empty"
		out.append(plot)
	return out

## Mailbox rows: sender/kind/body text capped, day int,
## read bool, list capped at the mailbox maximum.
static func mail(raw: Variant, cap: int = 20) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	for row in raw:
		if out.size() >= cap:
			break
		if not row is Dictionary:
			continue
		var sender := text(row.get("sender", ""), 64)
		var kind := text(row.get("kind", ""), 32)
		if sender == "" or kind == "":
			continue
		out.append({"sender": sender, "kind": kind,
			"day": clamped_int(row.get("day", -1), -1, 999999, -1),
			"body": text(row.get("body", "")),
			"read": bool(row.get("read", false)) \
				if typeof(row.get("read", false)) == TYPE_BOOL \
				else false})
	return out
