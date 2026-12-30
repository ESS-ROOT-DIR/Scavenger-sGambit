class_name ShopAssist
extends Control
## The complete buy/sell shop standard: one line in, a proper
## shop interface out. Buy/Sell tabs, category tabs from data,
## search, sort, item rows, detail panel, quantity stepper,
## exact total before confirm, balances header. The caller
## owns the catalog, the wallet, and the inventory through
## plain dictionaries or callables; this owns the interface
## and the transaction guards. No game names, no preloads,
## zero dependencies. Delete the folder to uninstall.
##
## Install / open, one line:
##   ShopAssist.install(self, {"catalog": [...],
##       "balances": {"gold": 500}, "inventory": {}})
## Balances/inventory dictionaries are mutated in place, so
## the caller reads the result from its own data. Callables
## (balance_fn, debit_fn, credit_fn, owned_fn, add_fn,
## remove_fn, can_buy_fn, can_sell_fn, on_buy, on_sell)
## override the dictionaries when supplied. A missing wallet
## never makes priced items free and never goes negative.
##
## Round 147: entry points, config, catalog rows and
## caller vars take Variant (junk typed args aborted
## the caller, junk locked/allow bool() errored
## inside), padded/StringName keys land first-wins,
## bool/string/NAN tuning and prices read shipped,
## explicit-bool flags only, wrong-arity hooks are
## ignored for the dictionaries, junk mode/category
## never sticks. Balances/inventory still mutate in
## place, under their own (possibly padded) keys.
## Round 186: string/container prices, stock,
## fraction, qty, balances, inventory, and tuning
## land; padded/cased keys land exact-first;
## wrapped/keyed/array-entry items, single/wrapped/
## keyed catalogs, wrapped config, hooks, and
## currencies, color shapes, and comma/dict tags
## land. Bool is not a number, junk still shipped,
## lone string catalog stays junk.

signal item_bought(id: String, qty: int, total: int, currency: String)
signal item_sold(id: String, qty: int, total: int, currency: String)
signal transaction_failed(id: String, reason: String)
signal shop_closed

const SORT_NAME := "name"
const SORT_PRICE_LOW := "price_low"
const SORT_PRICE_HIGH := "price_high"
const SORT_OWNED := "owned"

var title: Variant = "Shop"
var sell_fraction: Variant = 0.5
var buy_markup: Variant = 1.0
var allow_buy: Variant = true
var allow_sell: Variant = true
var default_currency: Variant = "gold"
var palette: Variant = {
	"panel": Color(0.13, 0.14, 0.18, 0.98),
	"row": Color(0.20, 0.22, 0.28),
	"row_selected": Color(0.30, 0.36, 0.50),
	"accent": Color(0.45, 0.85, 0.55),
	"text": Color(0.94, 0.95, 0.97),
	"muted": Color(0.62, 0.66, 0.72),
	"locked": Color(0.45, 0.45, 0.48),
	"dim": Color(0, 0, 0, 0.55),
}

var _items: Array = []        # normalized catalog dicts
var _by_id := {}
var _balances: Dictionary = {}
var _inventory: Dictionary = {}
var _currencies: Array = []   # [{id, name}]
var _hooks := {}
var _mode := "buy"
var _category := "all"
var _search := ""
var _sort := SORT_NAME
var _selected_id := ""
var _qty := 1
var _built := false
var _rows_box: VBoxContainer
var _cat_box: HBoxContainer
var _balances_label: Label
var _detail_name: Label
var _detail_desc: Label
var _detail_meta: Label
var _detail_icon: TextureRect
var _detail_initial: Label
var _qty_label: Label
var _total_label: Label
var _confirm: Button
var _status: Label
var _buy_tab: Button
var _sell_tab: Button
var _row_buttons := {}
var _title_label: Label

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
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount",
				"qty"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk,
## numbers, and bool read empty.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "id", "title",
				"text", "label", "path", "bus", "key",
				"category", "currency", "mode"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
	return ""


## Painted text keeps its spacing; numbers paint,
## bool and junk containers never do.
static func _paintv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v)
		return s if s.strip_edges() != "" else ""
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		var n := _numv(v)
		return str(v) if not is_nan(n) else ""
	if v is PackedStringArray and v.size() == 1:
		return _paintv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _paintv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "name", "title",
				"description", "label", "reason"]:
			if _has_key(v, key):
				return _paintv(_fetch(v, key),
					depth + 1)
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
	return v


## A list lands bare, wrapped, keyed, or as one
## entry. A lone string is junk and reads empty.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is PackedStringArray:
		return Array(v)
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if v is Dictionary:
		for key in ["items", "catalog", "rows",
				"list", "entries", "value"]:
			if _has_key(v, key):
				var inner: Variant = _fetch(v, key)
				if inner is Array \
						or inner is Dictionary \
						or inner is PackedStringArray:
					return _listv(inner, depth + 1)
		return [v]
	return []


## Table keys normalize strip/case, exact key first:
## a padded or cased twin never beats the exact key.
## Wrapped, keyed, and array-entry tables land.
static func _row(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _row(v[0], depth + 1)
		var out := {}
		for entry in v:
			if entry is Array and entry.size() >= 2:
				var k := _key_name(entry[0])
				if k != "" and (not out.has(k)
						or entry[0] == k):
					out[k] = entry[1]
			elif entry is Dictionary:
				var part := _row(entry, depth + 1)
				for k in part:
					if not out.has(k):
						out[k] = part[k]
		return out
	if v is Dictionary:
		if v.size() == 1:
			for key in ["config", "state", "nodes",
					"palette", "item", "row",
					"value", "data"]:
				if _has_key(v, key):
					var inner: Variant = _fetch(v, key)
					if inner is Dictionary:
						return _row(inner, depth + 1)
		var out := {}
		for k in v:
			var norm := _key_name(k)
			if norm == "":
				continue
			if typeof(k) == TYPE_STRING and k == norm:
				out[norm] = v[k]
			elif not out.has(norm):
				out[norm] = v[k]
		return out
	return {}


static func _channel(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else clampf(n, 0.0, 1.0)


## Color shapes land: Color, array, dict channels,
## name, hex, comma, wrapped; junk reads fallback.
static func _colorv(v: Variant,
		fallback: Color) -> Color:
	if typeof(v) == TYPE_COLOR:
		return Color(_channel(v.r, fallback.r),
			_channel(v.g, fallback.g),
			_channel(v.b, fallback.b),
			_channel(v.a, fallback.a))
	if v is Array and v.size() == 1:
		return _colorv(v[0], fallback)
	if v is Array and v.size() >= 3:
		return Color(_channel(v[0], fallback.r),
			_channel(v[1], fallback.g),
			_channel(v[2], fallback.b),
			_channel(v[3], fallback.a)
				if v.size() > 3 else fallback.a)
	if v is Dictionary:
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _colorv(_fetch(v, key), fallback)
		return Color(
			_channel(_fetch(v, "r", _fetch(v, "red")),
				fallback.r),
			_channel(_fetch(v, "g", _fetch(v, "green")),
				fallback.g),
			_channel(_fetch(v, "b", _fetch(v, "blue")),
				fallback.b),
			_channel(_fetch(v, "a", _fetch(v, "alpha")),
				fallback.a))
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			return _colorv(Array(parts), fallback)
		return Color.from_string(
			String(v).strip_edges(), fallback)
	return fallback


static func _color_shape(v: Variant,
		depth: int = 0) -> bool:
	if depth > 4:
		return false
	if typeof(v) == TYPE_COLOR:
		return true
	if v is Array and v.size() == 1:
		return _color_shape(v[0], depth + 1)
	if v is Array and v.size() >= 3:
		for i in mini(v.size(), 4):
			if not is_nan(_numv(v[i])):
				return true
		return false
	if v is Dictionary:
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _color_shape(_fetch(v, key),
					depth + 1)
		for key in ["r", "red", "g", "green",
				"b", "blue"]:
			if _has_key(v, key) \
					and not is_nan(_numv(_fetch(v, key))):
				return true
		return false
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			for part in parts:
				if not is_nan(_numv(part)):
					return true
			return false
		return Color.from_string(
			String(v).strip_edges(),
			Color(0, 0, 0, -1)).a >= 0.0
	return false


static func _color_or_null(v: Variant) -> Variant:
	if not _color_shape(v):
		return null
	return _colorv(v, Color(0, 0, 0, 1))
## A name is text only: numbers and bool never name
## an item, a currency, or a category.
static func _text(v: Variant) -> String:
	return _textv(v)


static func _paint(v: Variant) -> String:
	return _paintv(v)


static func _num(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else n


static func _int(v: Variant, fallback: int,
		lo: int, hi: int) -> int:
	var n := _numv(v)
	if is_nan(n):
		return fallback
	return clampi(int(clampf(n, float(lo), float(hi))),
		lo, hi)


static func _flag(v: Variant, fallback: bool) -> bool:
	return v if v is bool else fallback


## Caller dictionaries keep their own keys (padded
## included) so in-place mutation stays visible.
## Exact key first, then padded/cased twins.
static func _dict_key(d: Dictionary, key: String) -> Variant:
	if d.has(key):
		return key
	for k in d:
		if _key_name(k) == _key_name(key):
			return k
	return null


static func _dict_get(d: Dictionary, key: String,
		fallback: Variant) -> Variant:
	var found: Variant = _dict_key(d, key)
	return d[found] if found != null else fallback


static func _dict_set(d: Dictionary, key: String,
		value: Variant) -> void:
	var found: Variant = _dict_key(d, key)
	d[found if found != null else key] = value


static func _dictv(v: Variant, keys: Array) -> Dictionary:
	var inner: Variant = _unwrap(v, keys)
	return inner if inner is Dictionary else {}


static func _tags(v: Variant) -> Array:
	var out: Array = []
	var rows: Array = []
	if v is Array:
		rows = _listv(v)
	elif v is PackedStringArray:
		rows = Array(v)
	elif v is Dictionary:
		var inner: Variant = _unwrap(v,
			["tags", "value", "list"])
		if inner is Dictionary:
			rows = inner.keys()
		elif inner is Array:
			rows = inner
		elif _text(inner) != "":
			rows = [_text(inner)]
	elif _text(v) != "":
		rows = String(v).split(",", false)
	for entry in rows:
		for part in _text(entry).split(",", false):
			var tag := part.strip_edges()
			if tag != "" and not out.has(tag):
				out.append(tag)
	return out


## Wrong-arity seams are inert, never a script error.
## Wrapped/keyed callables land.
static func _hook(v: Variant) -> Variant:
	return _unwrap(v, ["value", "fn", "hook",
		"callable"])


static func _hook_ok(v: Variant, argc: int) -> bool:
	var hook: Variant = _hook(v)
	return typeof(hook) == TYPE_CALLABLE \
		and hook.is_valid() \
		and hook.get_argument_count() == argc
static func _shipped_palette() -> Dictionary:
	return {
		"panel": Color(0.13, 0.14, 0.18, 0.98),
		"row": Color(0.20, 0.22, 0.28),
		"row_selected": Color(0.30, 0.36, 0.50),
		"accent": Color(0.45, 0.85, 0.55),
		"text": Color(0.94, 0.95, 0.97),
		"muted": Color(0.62, 0.66, 0.72),
		"locked": Color(0.45, 0.45, 0.48),
		"dim": Color(0, 0, 0, 0.55),
	}


func _color(key: String) -> Color:
	var shipped: Dictionary = _shipped_palette()
	var rows := _row(palette)
	var fallback: Color = shipped.get(key,
		shipped["text"])
	return _colorv(rows.get(key), fallback)


func _title() -> String:
	var word := _text(title)
	return word if word != "" else "Shop"


func _sell_fraction() -> float:
	return clampf(_num(sell_fraction, 0.5), 0.0, 1.0)


func _buy_markup() -> float:
	return maxf(_num(buy_markup, 1.0), 0.0)


func _allow_buy() -> bool:
	return _flag(allow_buy, true)


func _allow_sell() -> bool:
	return _flag(allow_sell, true)


func _default_currency() -> String:
	var word := _text(default_currency)
	return word if word != "" else "gold"


func _clean_qty(v: Variant) -> int:
	return _int(v, 0, 0, 1000000)


## One line: build, attach to parent, open. Returns the shop
## so the caller can connect signals or call close().
static func install(parent: Variant,
		config: Variant) -> ShopAssist:
	var shop := ShopAssist.new()
	parent = _unwrap(parent,
		["parent", "node", "value"])
	if typeof(parent) == TYPE_OBJECT and is_instance_valid(parent) and parent is Node:
		parent.add_child(shop)
	shop.open(config)
	return shop

## Generic example catalog; replace with real game data.
static func example_catalog() -> Array:
	return [
		{"id": "potion", "name": "Potion", "category": "consumables",
			"description": "Restores health.", "buy_price": 50,
			"currency": "gold", "stock": -1, "tags": ["heal"]},
		{"id": "elixir", "name": "Elixir", "category": "consumables",
			"description": "Restores everything.", "buy_price": 300,
			"sell_price": 180, "currency": "gold", "stock": 3},
		{"id": "sword", "name": "Iron Sword", "category": "gear",
			"description": "A dependable blade.", "buy_price": 400,
			"currency": "gold", "stock": 1, "max_stack": 1,
			"rarity_color": Color(0.6, 0.8, 1.0)},
		{"id": "gem", "name": "Star Gem", "category": "rare",
			"description": "Shines with inner light.", "buy_price": 25,
			"currency": "gems", "stock": 2},
		{"id": "relic", "name": "Sealed Relic", "category": "rare",
			"description": "Not yet for sale.", "buy_price": 999,
			"currency": "gold", "locked": true,
			"lock_reason": "Beat the trial first"},
	]

# ---------- catalog normalization (pure, headless-testable) ----------

static func normalize_item(raw: Variant,
		sell_fraction_default: Variant = 0.5,
		default_currency_id: Variant = "gold") -> Dictionary:
	var row := _row(raw)
	var id := _text(row.get("id"))
	if id == "":
		return {}
	var buy := _int(row.get("buy_price", row.get("price")),
		0, 0, 1000000000)
	var sell: int
	if row.has("sell_price"):
		sell = _int(row.get("sell_price"), 0, 0, 1000000000)
	else:
		var fraction := clampf(
			_num(sell_fraction_default, 0.5), 0.0, 1.0)
		sell = int(floor(float(buy) * fraction))
	var stock := _int(row.get("stock"), -1, -1, 1000000000)
	var max_stack := _int(row.get("max_stack"),
		-1, -1, 1000000000)
	if max_stack == 0:
		max_stack = -1
	var name := _text(row.get("name"))
	var category := _text(row.get("category"))
	var currency := _text(row.get("currency"))
	var fallback_currency := _text(default_currency_id)
	var currency_out := currency
	if currency_out == "":
		currency_out = fallback_currency
	if currency_out == "":
		currency_out = "gold"
	var color: Variant = _color_or_null(
		row.get("rarity_color"))
	var icon: Variant = _unwrap(row.get("icon"),
		["icon", "texture", "value"])
	return {
		"id": id,
		"name": name if name != "" else id,
		"category": category if category != "" else "general",
		"description": _paint(row.get("description")),
		"buy_price": buy,
		"sell_price": sell,
		"currency": currency_out,
		"stock": stock,
		"max_stack": max_stack,
		"stackable": _flag(row.get("stackable"),
			max_stack != 1),
		"locked": _flag(row.get("locked"), false),
		"lock_reason": _paint(row.get("lock_reason")),
		"icon": icon if icon is Texture2D else null,
		"rarity_color": color,
		"tags": _tags(row.get("tags")),
	}
static func normalize_catalog(raw_catalog: Variant,
		sell_fraction_default: Variant = 0.5,
		default_currency_id: Variant = "gold") -> Array:
	var out: Array = []
	var seen := {}
	var rows: Array = []
	if raw_catalog is Dictionary \
			and not _has_key(raw_catalog, "id") \
			and not _has_key(raw_catalog, "items") \
			and not _has_key(raw_catalog, "catalog") \
			and not _has_key(raw_catalog, "value") \
			and not _has_key(raw_catalog, "list"):
		# Keyed map: id -> item row.
		for k in raw_catalog:
			var entry: Variant = raw_catalog[k]
			if entry is Dictionary or entry is Array:
				var row := _row(entry)
				if not row.has("id"):
					row["id"] = _text(k)
				rows.append(row)
	else:
		rows = _listv(raw_catalog)
	for raw in rows:
		var item := normalize_item(raw, sell_fraction_default,
			default_currency_id)
		if item.is_empty() or seen.has(item["id"]):
			continue  # junk skipped, first duplicate wins
		seen[item["id"]] = true
		out.append(item)
	return out
static func categories_of(items: Variant) -> Array:
	var cats: Array = []
	for item in _listv(items):
		var c := ""
		if item is Dictionary or item is Array:
			c = _text(_row(item).get("category"))
			if c == "" and item is Array:
				c = _text(item)
		else:
			c = _text(item)
		if c == "":
			c = "general"
		if not cats.has(c):
			cats.append(c)
	cats.sort()
	return cats
static func filter_items(items: Variant,
		category: Variant, search: Variant) -> Array:
	var want := _text(category).to_lower()
	var needle := _text(search).to_lower()
	var out: Array = []
	for item in _listv(items):
		if not (item is Dictionary or item is Array):
			continue
		var row := _row(item)
		if row.is_empty():
			continue
		if want != "" and want != "all" \
				and _text(row.get("category")).to_lower() \
					!= want:
			continue
		if needle != "":
			var hay := (_paint(row.get("name")) + " "
				+ _paint(row.get("description")) + " "
				+ " ".join(PackedStringArray(
					_tags(row.get("tags"))))).to_lower()
			if hay.find(needle) == -1:
				continue
		out.append(item if item is Dictionary else row)
	return out
static func sort_items(items: Variant,
		sort_mode: Variant,
		owned_fn: Variant = Callable()) -> Array:
	owned_fn = _hook(owned_fn)
	var out: Array = []
	for item in _listv(items):
		if item is Dictionary:
			out.append(item)
		elif item is Array and not _row(item).is_empty():
			out.append(_row(item))
	var mode := _text(sort_mode).to_lower()
	for i in range(1, out.size()):
		var j := i
		while j > 0 and _comes_first(out[j], out[j - 1],
				mode, owned_fn):
			var tmp = out[j]
			out[j] = out[j - 1]
			out[j - 1] = tmp
			j -= 1
	return out


static func _comes_first(a: Variant, b: Variant,
		sort_mode: Variant, owned_fn: Variant) -> bool:
	var left := _row(a)
	var right := _row(b)
	match _text(sort_mode):
		SORT_PRICE_LOW:
			if _price_key(left) != _price_key(right):
				return _price_key(left) < _price_key(right)
		SORT_PRICE_HIGH:
			if _price_key(left) != _price_key(right):
				return _price_key(left) > _price_key(right)
		SORT_OWNED:
			var oa := _owned_of(owned_fn, left)
			var ob := _owned_of(owned_fn, right)
			if oa != ob:
				return oa > ob
	return _text(left.get("name")) < _text(right.get("name"))


static func _owned_of(owned_fn: Variant,
		row: Dictionary) -> int:
	if _hook_ok(owned_fn, 1):
		return _int(owned_fn.call(_text(row.get("id"))),
			0, 0, 1000000000)
	return 0


static func _price_key(item: Variant) -> int:
	return _int(_row(item).get("buy_price"),
		0, 0, 1000000000)
# ---------- setup ----------

func open(config: Variant) -> void:
	var cfg := _row(config)
	if cfg.has("title"):
		title = _text(cfg.get("title"))
	if cfg.has("sell_fraction"):
		sell_fraction = clampf(
			_num(cfg.get("sell_fraction"), 0.5), 0.0, 1.0)
	if cfg.has("buy_markup"):
		buy_markup = maxf(_num(cfg.get("buy_markup"), 1.0), 0.0)
	if cfg.has("allow_buy"):
		allow_buy = _flag(cfg.get("allow_buy"), true)
	if cfg.has("allow_sell"):
		allow_sell = _flag(cfg.get("allow_sell"), true)
	if cfg.has("default_currency"):
		default_currency = _text(cfg.get("default_currency"))
	if cfg.has("palette"):
		var merged: Dictionary = _shipped_palette()
		var given := _row(cfg.get("palette"))
		for k in given:
			if _color_shape(given[k]):
				merged[k] = _colorv(given[k],
					merged.get(k, merged["text"]))
		palette = merged
	_balances = _dictv(cfg.get("balances"),
		["balances", "wallet", "value"])
	_inventory = _dictv(cfg.get("inventory"),
		["inventory", "bag", "value"])
	_hooks.clear()
	var arities := {"balance_fn": 1, "debit_fn": 2,
		"credit_fn": 2, "owned_fn": 1, "add_fn": 2,
		"remove_fn": 2, "can_buy_fn": 2, "can_sell_fn": 2,
		"on_buy": 4, "on_sell": 4}
	for key in arities:
		if _hook_ok(cfg.get(key), int(arities[key])):
			_hooks[key] = _hook(cfg[key])
	_items = normalize_catalog(cfg.get("catalog", []),
		_sell_fraction(), _default_currency())
	_by_id.clear()
	for item in _items:
		_by_id[item["id"]] = item
	_currencies = []
	var currency_rows: Array = []
	var raw_currencies: Variant = cfg.get("currencies")
	if typeof(raw_currencies) in [TYPE_STRING,
			TYPE_STRING_NAME] \
			and _text(raw_currencies) != "":
		currency_rows = String(raw_currencies) \
			.split(",", false)
	elif raw_currencies is Dictionary \
			and not _has_key(raw_currencies, "id") \
			and not _has_key(raw_currencies, "value") \
			and not _has_key(raw_currencies, "list"):
		for k in raw_currencies:
			currency_rows.append({"id": _text(k),
				"name": _text(raw_currencies[k])})
	else:
		currency_rows = _listv(raw_currencies)
	for c in currency_rows:
		var cid := ""
		var cname := ""
		if c is Dictionary:
			var crow := _row(c)
			cid = _text(crow.get("id"))
			cname = _text(crow.get("name"))
		elif c is Array and c.size() >= 1:
			cid = _text(c[0])
			cname = _text(c[1]) if c.size() > 1 else ""
		else:
			cid = _text(c)
		if cid == "" or _currencies.any(
				func(e): return e["id"] == cid):
			continue
		_currencies.append({"id": cid,
			"name": cname if cname != "" else cid})
	if _currencies.is_empty():
		var seen := {}
		for item in _items:
			if not seen.has(item["currency"]):
				seen[item["currency"]] = true
				_currencies.append({"id": item["currency"],
					"name": item["currency"]})
	_mode = "buy" if _allow_buy() else "sell"
	_category = "all"
	_search = ""
	_qty = 1
	_selected_id = str(_items[0]["id"]) \
		if not _items.is_empty() else ""
	_ensure_built()
	visible = true
	refresh()
func close() -> void:
	visible = false
	shop_closed.emit()
	queue_free()

func catalog() -> Array:
	return _items.duplicate(true)

func item(id: Variant) -> Dictionary:
	var found: Variant = _by_id.get(_text(id), {})
	return found if found is Dictionary else {}


# ---------- wallet / inventory seams ----------

func balance(currency: Variant) -> int:
	var key := _text(currency)
	if _hooks.has("balance_fn"):
		return _int(_hooks["balance_fn"].call(key),
			0, 0, 1000000000000)
	return _int(_dict_get(_balances, key, 0),
		0, 0, 1000000000000)


func owned(id: Variant) -> int:
	var key := _text(id)
	if _hooks.has("owned_fn"):
		return _int(_hooks["owned_fn"].call(key),
			0, 0, 1000000000)
	return _int(_dict_get(_inventory, key, 0),
		0, 0, 1000000000)


func _debit(currency: Variant, amount: Variant) -> bool:
	var key := _text(currency)
	var cost := _int(amount, 0, 0, 1000000000000)
	if cost <= 0:
		return true
	if balance(key) < cost:
		return false
	if _hooks.has("debit_fn"):
		return _flag(_hooks["debit_fn"].call(key, cost), false)
	if _dict_key(_balances, key) == null:
		return false  # no wallet: priced items are never free
	_dict_set(_balances, key, balance(key) - cost)
	return true


func _credit(currency: Variant, amount: Variant) -> bool:
	var key := _text(currency)
	var gain := _int(amount, 0, 0, 1000000000000)
	if gain <= 0:
		return true
	if _hooks.has("credit_fn"):
		return _flag(_hooks["credit_fn"].call(key, gain), false)
	_dict_set(_balances, key, balance(key) + gain)
	return true


func _add(id: Variant, qty: Variant) -> bool:
	var key := _text(id)
	var count := _clean_qty(qty)
	if _hooks.has("add_fn"):
		return _flag(_hooks["add_fn"].call(key, count), false)
	_dict_set(_inventory, key, owned(key) + count)
	return true


func _remove(id: Variant, qty: Variant) -> bool:
	var key := _text(id)
	var count := _clean_qty(qty)
	if owned(key) < count:
		return false
	if _hooks.has("remove_fn"):
		return _flag(_hooks["remove_fn"].call(key, count), false)
	_dict_set(_inventory, key, owned(key) - count)
	return true
# ---------- pricing / quotes ----------

func buy_price_of(id: Variant) -> int:
	var it := item(id)
	if it.is_empty():
		return 0
	return int(ceil(float(_price_key(it)) * _buy_markup()))

func sell_price_of(id: Variant) -> int:
	var it := item(id)
	return _int(it.get("sell_price"), 0, 0, 1000000000) \
		if not it.is_empty() else 0

func max_buy_qty(id: Variant) -> int:
	var it := item(id)
	if it.is_empty() or it["locked"] or not _allow_buy():
		return 0
	var cap := 9999
	if int(it["stock"]) >= 0:
		cap = mini(cap, int(it["stock"]))
	if int(it["max_stack"]) > 0:
		cap = mini(cap, maxi(int(it["max_stack"]) - owned(id), 0))
	var price := buy_price_of(id)
	if price > 0:
		cap = mini(cap, balance(str(it["currency"])) / price)
	return maxi(cap, 0)

func max_sell_qty(id: Variant) -> int:
	var it := item(id)
	if it.is_empty() or not _allow_sell():
		return 0
	return owned(id)

func quote_buy(id: Variant, qty: Variant) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return {"ok": false, "reason": "unknown_item", "total": 0, "qty": 0}
	qty = _clean_qty(qty)
	return {"ok": qty > 0 and qty <= max_buy_qty(id),
		"reason": _buy_block_reason(it, qty),
		"total": buy_price_of(id) * qty, "qty": qty,
		"currency": str(it["currency"]), "unit": buy_price_of(id)}

func quote_sell(id: Variant, qty: Variant) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return {"ok": false, "reason": "unknown_item", "total": 0, "qty": 0}
	qty = _clean_qty(qty)
	return {"ok": qty > 0 and qty <= max_sell_qty(id),
		"reason": _sell_block_reason(it, qty),
		"total": sell_price_of(id) * qty, "qty": qty,
		"currency": str(it["currency"]), "unit": sell_price_of(id)}

func _buy_block_reason(it: Dictionary, qty: int) -> String:
	if not _allow_buy():
		return "buy_disabled"
	if it["locked"]:
		return "locked"
	if qty <= 0:
		return "bad_qty"
	if int(it["stock"]) >= 0 and qty > int(it["stock"]):
		return "out_of_stock"
	if int(it["max_stack"]) > 0 and owned(str(it["id"])) + qty > int(it["max_stack"]):
		return "max_stack"
	if balance(str(it["currency"])) < buy_price_of(str(it["id"])) * qty:
		return "cant_afford"
	return ""

func _sell_block_reason(it: Dictionary, qty: int) -> String:
	if not _allow_sell():
		return "sell_disabled"
	if qty <= 0:
		return "bad_qty"
	if owned(str(it["id"])) < qty:
		return "none_owned"
	return ""

# ---------- transactions ----------

func try_buy(id: Variant, qty: Variant = 1) -> Dictionary:
	id = _text(id)
	qty = _clean_qty(qty)
	var it := item(id)
	if it.is_empty():
		return _fail(id, "unknown_item")
	var reason := _buy_block_reason(it, qty)
	if reason != "":
		return _fail(id, reason)
	if _hooks.has("can_buy_fn") and not _flag(_hooks["can_buy_fn"].call(id, qty), false):
		return _fail(id, "vetoed")
	var total: int = buy_price_of(id) * int(qty)
	var currency := str(it["currency"])
	if not _debit(currency, total):
		return _fail(id, "cant_afford")
	if not _add(id, qty):
		_credit(currency, total)  # refund: never take money, give nothing
		return _fail(id, "add_refused")
	if int(it["stock"]) > 0:
		it["stock"] = int(it["stock"]) - qty
	if _hooks.has("on_buy"):
		_hooks["on_buy"].call(id, qty, total, currency)
	item_bought.emit(id, qty, total, currency)
	refresh()
	return {"ok": true, "id": id, "qty": qty, "total": total,
		"currency": currency, "reason": ""}

func try_sell(id: Variant, qty: Variant = 1) -> Dictionary:
	id = _text(id)
	qty = _clean_qty(qty)
	var it := item(id)
	if it.is_empty():
		return _fail(id, "unknown_item")
	var reason := _sell_block_reason(it, qty)
	if reason != "":
		return _fail(id, reason)
	if _hooks.has("can_sell_fn") and not _flag(_hooks["can_sell_fn"].call(id, qty), false):
		return _fail(id, "vetoed")
	var total: int = sell_price_of(id) * int(qty)
	var currency := str(it["currency"])
	if not _remove(id, qty):
		return _fail(id, "none_owned")
	if not _credit(currency, total):
		_add(id, qty)  # give it back: never take goods, pay nothing
		return _fail(id, "credit_refused")
	if int(it["stock"]) >= 0:
		it["stock"] = int(it["stock"]) + qty
	if _hooks.has("on_sell"):
		_hooks["on_sell"].call(id, qty, total, currency)
	item_sold.emit(id, qty, total, currency)
	refresh()
	return {"ok": true, "id": id, "qty": qty, "total": total,
		"currency": currency, "reason": ""}

func _fail(id: Variant, reason: Variant) -> Dictionary:
	id = _text(id)
	reason = _text(reason)
	transaction_failed.emit(id, reason)
	if _status != null:
		_status.text = _reason_text(reason)
	return {"ok": false, "id": id, "qty": 0, "total": 0, "reason": reason}

func restock(id: Variant, amount: Variant) -> void:
	var it := item(id)
	if not it.is_empty() and int(it["stock"]) >= 0:
		it["stock"] = clampi(int(it["stock"])
			+ _int(amount, 0, -1000000000, 1000000000),
			0, 1000000000)
		refresh()


func set_stock(id: Variant, amount: Variant) -> void:
	var it := item(id)
	var amount_num := _numv(amount)
	if not it.is_empty() and not is_nan(amount_num):
		var clean := int(amount_num)
		it["stock"] = clampi(clean, -1, 1000000000) \
			if clean >= -1 else -1
		refresh()


func stock_of(id: Variant) -> int:
	return _int(item(id).get("stock"), 0, -1, 1000000000)


func _reason_text(reason: Variant) -> String:
	match _text(reason):
		"cant_afford": return "Can't afford that."
		"out_of_stock": return "Out of stock."
		"none_owned": return "None owned."
		"locked": return "Locked."
		"max_stack": return "Already carrying the max."
		"vetoed": return "Not right now."
		_: return "Can't do that."

# ---------- interface ----------

func _style(color: Variant,
		radius: Variant = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = _colorv(color, _color("panel"))
	radius = _int(radius, 10, 0, 256)
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _label(text: Variant, size: Variant = 18,
		color_key: Variant = "text") -> Label:
	var l := Label.new()
	l.text = _paint(text)
	l.add_theme_font_size_override("font_size",
		_int(size, 18, 1, 256))
	var key := _text(color_key)
	l.add_theme_color_override("font_color",
		_color(key if key != "" else "text"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(text: Variant) -> Button:
	var b := Button.new()
	b.text = _paint(text)
	b.custom_minimum_size = Vector2(0, 44)  # touch floor
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", _color("text"))
	b.add_theme_stylebox_override("normal", _style(_color("row")))
	b.add_theme_stylebox_override("hover", _style(_color("row_selected")))
	b.add_theme_stylebox_override("pressed", _style(_color("row_selected")))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("disabled", _style(_color("locked")))
	return b

func _window_width() -> float:
	if is_inside_tree():
		return get_viewport_rect().size.x
	return float(DisplayServer.window_get_size().x)

func _ensure_built() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = _color("dim")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	add_child(margin)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(_color("panel"), 16))
	margin.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 52)
	box.add_child(header)
	var title_label := _label(_title(), 28)
	_title_label = title_label
	title_label.name = "Title"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	header.add_child(title_label)
	_balances_label = _label("", 20, "accent")
	_balances_label.name = "Balances"
	_balances_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_balances_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	header.add_child(_balances_label)
	var close_btn := _button("✕")
	close_btn.name = "Close"
	close_btn.custom_minimum_size = Vector2(52, 44)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	box.add_child(tools)
	_buy_tab = _button("Buy")
	_buy_tab.name = "BuyTab"
	_buy_tab.toggle_mode = true
	_buy_tab.pressed.connect(func(): set_mode("buy"))
	tools.add_child(_buy_tab)
	_sell_tab = _button("Sell")
	_sell_tab.name = "SellTab"
	_sell_tab.toggle_mode = true
	_sell_tab.pressed.connect(func(): set_mode("sell"))
	tools.add_child(_sell_tab)
	var search := LineEdit.new()
	search.name = "Search"
	search.placeholder_text = "Search…"
	search.custom_minimum_size = Vector2(80, 44)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.add_theme_font_size_override("font_size", 18)
	search.text_changed.connect(func(t): _search = t; refresh())
	tools.add_child(search)
	var sort_btn := OptionButton.new()
	sort_btn.name = "Sort"
	sort_btn.custom_minimum_size = Vector2(120, 44)
	sort_btn.add_theme_font_size_override("font_size", 18)
	for label in ["Name", "Price ↑", "Price ↓", "Owned"]:
		sort_btn.add_item(label)
	sort_btn.item_selected.connect(func(i):
		_sort = [SORT_NAME, SORT_PRICE_LOW, SORT_PRICE_HIGH, SORT_OWNED][i]
		refresh())
	tools.add_child(sort_btn)

	var cat_scroll := ScrollContainer.new()
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	cat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_scroll.custom_minimum_size = Vector2(0, 52)
	box.add_child(cat_scroll)
	_cat_box = HBoxContainer.new()
	_cat_box.add_theme_constant_override("separation", 8)
	cat_scroll.add_child(_cat_box)

	var body := BoxContainer.new()
	body.vertical = _window_width() < 900.0
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 180)
	body.add_child(scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 8)
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows_box)

	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(250, 0) \
		if not body.vertical else Vector2(0, 0)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	body.add_child(detail)
	var icon_holder := CenterContainer.new()
	icon_holder.custom_minimum_size = Vector2(0, 110)
	icon_holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	detail.add_child(icon_holder)
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(96, 96)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_holder.add_child(_detail_icon)
	_detail_initial = _label("?", 64, "muted")
	_detail_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_holder.add_child(_detail_initial)
	_detail_name = _label("", 24)
	detail.add_child(_detail_name)
	_detail_desc = _label("", 17, "muted")
	detail.add_child(_detail_desc)
	_detail_meta = _label("", 17)
	detail.add_child(_detail_meta)
	var stepper := HBoxContainer.new()
	stepper.add_theme_constant_override("separation", 8)
	detail.add_child(stepper)
	var minus := _button("−")
	minus.custom_minimum_size = Vector2(52, 44)
	minus.pressed.connect(func(): set_qty(_qty - 1))
	stepper.add_child(minus)
	_qty_label = _label("1", 22)
	_qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stepper.add_child(_qty_label)
	var plus := _button("+")
	plus.custom_minimum_size = Vector2(52, 44)
	plus.pressed.connect(func(): set_qty(_qty + 1))
	stepper.add_child(plus)
	var max_btn := _button("Max")
	max_btn.pressed.connect(func():
		set_qty(max_buy_qty(_selected_id) if _mode == "buy"
			else max_sell_qty(_selected_id)))
	stepper.add_child(max_btn)
	_total_label = _label("", 20, "accent")
	detail.add_child(_total_label)
	_confirm = _button("Buy")
	_confirm.name = "Confirm"
	_confirm.custom_minimum_size = Vector2(0, 56)
	_confirm.clip_text = true
	_confirm.pressed.connect(_on_confirm)
	detail.add_child(_confirm)
	_status = _label("", 16, "muted")
	detail.add_child(_status)

func set_mode(mode: Variant) -> void:
	var want := _text(mode).to_lower()
	if want == "buy" and not _allow_buy():
		return
	if want == "sell" and not _allow_sell():
		return
	if want != "buy" and want != "sell":
		return
	_mode = want
	_qty = 1
	refresh()


func set_category(category: Variant) -> void:
	var want := _text(category)
	_category = want if want != "" else "all"
	refresh()


func select(id: Variant) -> void:
	var key := _text(id)
	if _by_id.has(key):
		_selected_id = key
		_qty = 1
		refresh()


func set_qty(qty: Variant) -> void:
	var cap := max_buy_qty(_selected_id) if _mode == "buy" \
		else max_sell_qty(_selected_id)
	_qty = clampi(_clean_qty(qty), 1, maxi(cap, 1))
	refresh_detail()
func visible_items() -> Array:
	var filtered := filter_items(_items, _category, _search)
	return sort_items(filtered, _sort, func(id): return owned(id))

func refresh() -> void:
	if not _built:
		return
	_buy_tab.button_pressed = _mode == "buy"
	_sell_tab.button_pressed = _mode == "sell"
	_buy_tab.visible = _allow_buy()
	_sell_tab.visible = _allow_sell()
	if _title_label != null:
		_title_label.text = _title()
	var parts: Array = []
	for c in _currencies:
		parts.append("%s: %d" % [c["name"], balance(str(c["id"]))])
	_balances_label.text = "   ".join(PackedStringArray(parts))
	for child in _cat_box.get_children():
		child.queue_free()
	for cat in ["all"] + categories_of(_items):
		var b := _button("All" if cat == "all" else str(cat).capitalize())
		b.toggle_mode = true
		b.button_pressed = _category == cat
		b.pressed.connect(func(c = cat): set_category(c))
		_cat_box.add_child(b)
	for child in _rows_box.get_children():
		child.queue_free()
	_row_buttons.clear()
	for it in visible_items():
		var id := str(it["id"])
		var price := buy_price_of(id) if _mode == "buy" else sell_price_of(id)
		var text := "%s    %d %s    owned %d" % [it["name"], price,
			it["currency"], owned(id)]
		if int(it["stock"]) >= 0:
			text += "    stock %d" % int(it["stock"])
		if it["locked"]:
			text += "    🔒 " + str(it["lock_reason"])
		var row := _button(text)
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.button_pressed = id == _selected_id
		if it["icon"] is Texture2D:
			row.icon = it["icon"]
		if it["rarity_color"] is Color:
			row.add_theme_color_override("font_color", it["rarity_color"])
		var affordable := _mode == "sell" or max_buy_qty(id) > 0
		if it["locked"] or not affordable:
			row.add_theme_color_override("font_color", _color("locked"))
		elif _mode == "buy" and id != _selected_id \
				and not it["rarity_color"] is Color:
			row.add_theme_color_override("font_color", _color("accent"))
		row.pressed.connect(func(i = id): select(i))
		_rows_box.add_child(row)
		_row_buttons[id] = row
	refresh_detail()

func refresh_detail() -> void:
	if not _built:
		return
	var it := item(_selected_id)
	if it.is_empty():
		_detail_name.text = "Nothing here"
		_detail_desc.text = ""
		_detail_meta.text = ""
		_confirm.text = "—"
		_confirm.disabled = true
		return
	_detail_name.text = str(it["name"])
	if it["rarity_color"] is Color:
		_detail_name.add_theme_color_override("font_color", it["rarity_color"])
	else:
		_detail_name.add_theme_color_override("font_color", _color("text"))
	_detail_desc.text = str(it["description"])
	if it["icon"] is Texture2D:
		_detail_icon.texture = it["icon"]
		_detail_icon.visible = true
		_detail_initial.visible = false
	else:
		_detail_icon.visible = false
		_detail_initial.visible = true
		_detail_initial.text = str(it["name"]).substr(0, 1).to_upper()
	var stock_text := "∞" if int(it["stock"]) < 0 else str(it["stock"])
	_detail_meta.text = "Buy %d %s · Sell %d %s\nOwned %d · Stock %s" % [
		buy_price_of(_selected_id), it["currency"],
		sell_price_of(_selected_id), it["currency"],
		owned(_selected_id), stock_text]
	if it["locked"]:
		_detail_meta.text += "\n🔒 " + str(it["lock_reason"])
	_qty_label.text = str(_qty)
	var quote := quote_buy(_selected_id, _qty) if _mode == "buy" \
		else quote_sell(_selected_id, _qty)
	_total_label.text = "Total: %d %s" % [quote["total"], it["currency"]]
	var reason := str(quote["reason"])
	_confirm.disabled = not bool(quote["ok"])
	if bool(quote["ok"]):
		_confirm.text = "%s ×%d for %d %s" % [
			"Buy" if _mode == "buy" else "Sell", _qty,
			quote["total"], it["currency"]]
	else:
		_confirm.text = {
			"cant_afford": "Can't afford",
			"out_of_stock": "Out of stock",
			"none_owned": "None owned",
			"locked": "Locked",
			"max_stack": "Max carried",
		}.get(reason, "Unavailable")

func _on_confirm() -> void:
	if _mode == "buy":
		try_buy(_selected_id, _qty)
	else:
		try_sell(_selected_id, _qty)
	_qty = 1
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_ESCAPE:
			close()
		KEY_Q, KEY_E:
			var cats := ["all"] + categories_of(_items)
			var i := cats.find(_category)
			var step := 1 if event.keycode == KEY_E else -1
			set_category(str(cats[(i + step + cats.size()) % cats.size()]))
