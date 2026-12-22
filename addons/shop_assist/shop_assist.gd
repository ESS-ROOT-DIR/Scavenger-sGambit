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

signal item_bought(id: String, qty: int, total: int, currency: String)
signal item_sold(id: String, qty: int, total: int, currency: String)
signal transaction_failed(id: String, reason: String)
signal shop_closed

const SORT_NAME := "name"
const SORT_PRICE_LOW := "price_low"
const SORT_PRICE_HIGH := "price_high"
const SORT_OWNED := "owned"

var title := "Shop"
var sell_fraction := 0.5
var buy_markup := 1.0
var allow_buy := true
var allow_sell := true
var default_currency := "gold"
var palette := {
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

## One line: build, attach to parent, open. Returns the shop
## so the caller can connect signals or call close().
static func install(parent: Node, config: Dictionary) -> ShopAssist:
	var shop := ShopAssist.new()
	if parent != null:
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

static func normalize_item(raw: Variant, sell_fraction_default: float,
		default_currency_id: String) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var id := str(raw.get("id", "")).strip_edges()
	if id == "":
		return {}
	var buy := maxi(int(raw.get("buy_price", raw.get("price", 0))), 0)
	var sell: int
	if raw.has("sell_price"):
		sell = maxi(int(raw.get("sell_price", 0)), 0)
	else:
		sell = int(floor(float(buy) * clampf(sell_fraction_default, 0.0, 1.0)))
	var stock := int(raw.get("stock", -1))
	if stock < -1:
		stock = -1
	var max_stack := int(raw.get("max_stack", -1))
	if max_stack == 0:
		max_stack = -1
	var tags: Array = []
	if raw.get("tags") is Array:
		for t in raw["tags"]:
			if str(t) != "":
				tags.append(str(t))
	var color: Variant = raw.get("rarity_color", null)
	return {
		"id": id,
		"name": str(raw.get("name", id)),
		"category": str(raw.get("category", "general")),
		"description": str(raw.get("description", "")),
		"buy_price": buy,
		"sell_price": sell,
		"currency": str(raw.get("currency", default_currency_id)),
		"stock": stock,
		"max_stack": max_stack,
		"stackable": bool(raw.get("stackable", max_stack != 1)),
		"locked": bool(raw.get("locked", false)),
		"lock_reason": str(raw.get("lock_reason", "")),
		"icon": raw.get("icon", null),
		"rarity_color": color if color is Color else null,
		"tags": tags,
	}

static func normalize_catalog(raw_catalog: Variant,
		sell_fraction_default: float = 0.5,
		default_currency_id: String = "gold") -> Array:
	var out: Array = []
	var seen := {}
	if not raw_catalog is Array:
		return out
	for raw in raw_catalog:
		var item := normalize_item(raw, sell_fraction_default,
			default_currency_id)
		if item.is_empty() or seen.has(item["id"]):
			continue  # junk skipped, first duplicate wins
		seen[item["id"]] = true
		out.append(item)
	return out

static func categories_of(items: Array) -> Array:
	var cats: Array = []
	for item in items:
		var c := str(item.get("category", "general"))
		if not cats.has(c):
			cats.append(c)
	cats.sort()
	return cats

static func filter_items(items: Array, category: String,
		search: String) -> Array:
	var needle := search.strip_edges().to_lower()
	var out: Array = []
	for item in items:
		if category != "all" and str(item.get("category", "")) != category:
			continue
		if needle != "":
			var hay := (str(item.get("name", "")) + " "
				+ str(item.get("description", "")) + " "
				+ " ".join(PackedStringArray(item.get("tags", [])))
				).to_lower()
			if hay.find(needle) == -1:
				continue
		out.append(item)
	return out

static func sort_items(items: Array, sort_mode: String,
		owned_fn: Callable = Callable()) -> Array:
	var out := items.duplicate()
	for i in range(1, out.size()):
		var j := i
		while j > 0 and _comes_first(out[j], out[j - 1], sort_mode, owned_fn):
			var tmp = out[j]
			out[j] = out[j - 1]
			out[j - 1] = tmp
			j -= 1
	return out

static func _comes_first(a: Dictionary, b: Dictionary,
		sort_mode: String, owned_fn: Callable) -> bool:
	match sort_mode:
		SORT_PRICE_LOW:
			if _price_key(a) != _price_key(b):
				return _price_key(a) < _price_key(b)
		SORT_PRICE_HIGH:
			if _price_key(a) != _price_key(b):
				return _price_key(a) > _price_key(b)
		SORT_OWNED:
			var oa := int(owned_fn.call(a["id"])) if owned_fn.is_valid() else 0
			var ob := int(owned_fn.call(b["id"])) if owned_fn.is_valid() else 0
			if oa != ob:
				return oa > ob
	return str(a["name"]) < str(b["name"])

static func _price_key(item: Dictionary) -> int:
	return int(item.get("buy_price", 0))

# ---------- setup ----------

func open(config: Dictionary) -> void:
	title = str(config.get("title", title))
	sell_fraction = clampf(float(config.get("sell_fraction", sell_fraction)), 0.0, 1.0)
	buy_markup = maxf(float(config.get("buy_markup", buy_markup)), 0.0)
	allow_buy = bool(config.get("allow_buy", true))
	allow_sell = bool(config.get("allow_sell", true))
	default_currency = str(config.get("default_currency", default_currency))
	if config.get("palette") is Dictionary:
		for k in config["palette"]:
			if config["palette"][k] is Color:
				palette[k] = config["palette"][k]
	_balances = config.get("balances", {}) if config.get("balances") is Dictionary else {}
	_inventory = config.get("inventory", {}) if config.get("inventory") is Dictionary else {}
	for key in ["balance_fn", "debit_fn", "credit_fn", "owned_fn",
			"add_fn", "remove_fn", "can_buy_fn", "can_sell_fn",
			"on_buy", "on_sell"]:
		if config.get(key) is Callable:
			_hooks[key] = config[key]
	_items = normalize_catalog(config.get("catalog", []),
		sell_fraction, default_currency)
	_by_id.clear()
	for item in _items:
		_by_id[item["id"]] = item
	_currencies = []
	if config.get("currencies") is Array:
		for c in config["currencies"]:
			if c is Dictionary and str(c.get("id", "")) != "":
				_currencies.append({"id": str(c["id"]),
					"name": str(c.get("name", c["id"]))})
			elif str(c) != "":
				_currencies.append({"id": str(c), "name": str(c)})
	if _currencies.is_empty():
		var seen := {}
		for item in _items:
			if not seen.has(item["currency"]):
				seen[item["currency"]] = true
				_currencies.append({"id": item["currency"],
					"name": item["currency"]})
	_mode = "buy" if allow_buy else "sell"
	_category = "all"
	_search = ""
	_qty = 1
	_selected_id = str(_items[0]["id"]) if not _items.is_empty() else ""
	_ensure_built()
	visible = true
	refresh()

func close() -> void:
	visible = false
	shop_closed.emit()
	queue_free()

func catalog() -> Array:
	return _items.duplicate(true)

func item(id: String) -> Dictionary:
	return _by_id.get(id, {})

# ---------- wallet / inventory seams ----------

func balance(currency: String) -> int:
	if _hooks.has("balance_fn"):
		return maxi(int(_hooks["balance_fn"].call(currency)), 0)
	return maxi(int(_balances.get(currency, 0)), 0)

func owned(id: String) -> int:
	if _hooks.has("owned_fn"):
		return maxi(int(_hooks["owned_fn"].call(id)), 0)
	return maxi(int(_inventory.get(id, 0)), 0)

func _debit(currency: String, amount: int) -> bool:
	if amount <= 0:
		return true
	if balance(currency) < amount:
		return false
	if _hooks.has("debit_fn"):
		return bool(_hooks["debit_fn"].call(currency, amount))
	if not _balances.has(currency):
		return false  # no wallet: priced items are never free
	_balances[currency] = int(_balances[currency]) - amount
	return true

func _credit(currency: String, amount: int) -> bool:
	if amount <= 0:
		return true
	if _hooks.has("credit_fn"):
		return bool(_hooks["credit_fn"].call(currency, amount))
	_balances[currency] = int(_balances.get(currency, 0)) + amount
	return true

func _add(id: String, qty: int) -> bool:
	if _hooks.has("add_fn"):
		return bool(_hooks["add_fn"].call(id, qty))
	_inventory[id] = int(_inventory.get(id, 0)) + qty
	return true

func _remove(id: String, qty: int) -> bool:
	if owned(id) < qty:
		return false
	if _hooks.has("remove_fn"):
		return bool(_hooks["remove_fn"].call(id, qty))
	_inventory[id] = int(_inventory.get(id, 0)) - qty
	return true

# ---------- pricing / quotes ----------

func buy_price_of(id: String) -> int:
	var it := item(id)
	if it.is_empty():
		return 0
	return int(ceil(float(it["buy_price"]) * buy_markup))

func sell_price_of(id: String) -> int:
	var it := item(id)
	return int(it.get("sell_price", 0)) if not it.is_empty() else 0

func max_buy_qty(id: String) -> int:
	var it := item(id)
	if it.is_empty() or it["locked"] or not allow_buy:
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

func max_sell_qty(id: String) -> int:
	var it := item(id)
	if it.is_empty() or not allow_sell:
		return 0
	return owned(id)

func quote_buy(id: String, qty: int) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return {"ok": false, "reason": "unknown_item", "total": 0, "qty": 0}
	qty = maxi(qty, 0)
	return {"ok": qty > 0 and qty <= max_buy_qty(id),
		"reason": _buy_block_reason(it, qty),
		"total": buy_price_of(id) * qty, "qty": qty,
		"currency": str(it["currency"]), "unit": buy_price_of(id)}

func quote_sell(id: String, qty: int) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return {"ok": false, "reason": "unknown_item", "total": 0, "qty": 0}
	qty = maxi(qty, 0)
	return {"ok": qty > 0 and qty <= max_sell_qty(id),
		"reason": _sell_block_reason(it, qty),
		"total": sell_price_of(id) * qty, "qty": qty,
		"currency": str(it["currency"]), "unit": sell_price_of(id)}

func _buy_block_reason(it: Dictionary, qty: int) -> String:
	if not allow_buy:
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
	if not allow_sell:
		return "sell_disabled"
	if qty <= 0:
		return "bad_qty"
	if owned(str(it["id"])) < qty:
		return "none_owned"
	return ""

# ---------- transactions ----------

func try_buy(id: String, qty: int = 1) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return _fail(id, "unknown_item")
	var reason := _buy_block_reason(it, qty)
	if reason != "":
		return _fail(id, reason)
	if _hooks.has("can_buy_fn") and not bool(_hooks["can_buy_fn"].call(id, qty)):
		return _fail(id, "vetoed")
	var total := buy_price_of(id) * qty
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

func try_sell(id: String, qty: int = 1) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return _fail(id, "unknown_item")
	var reason := _sell_block_reason(it, qty)
	if reason != "":
		return _fail(id, reason)
	if _hooks.has("can_sell_fn") and not bool(_hooks["can_sell_fn"].call(id, qty)):
		return _fail(id, "vetoed")
	var total := sell_price_of(id) * qty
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

func _fail(id: String, reason: String) -> Dictionary:
	transaction_failed.emit(id, reason)
	if _status != null:
		_status.text = _reason_text(reason)
	return {"ok": false, "id": id, "qty": 0, "total": 0, "reason": reason}

func restock(id: String, amount: int) -> void:
	var it := item(id)
	if not it.is_empty() and int(it["stock"]) >= 0:
		it["stock"] = maxi(int(it["stock"]) + amount, 0)
		refresh()

func set_stock(id: String, amount: int) -> void:
	var it := item(id)
	if not it.is_empty():
		it["stock"] = amount if amount >= -1 else -1
		refresh()

func stock_of(id: String) -> int:
	return int(item(id).get("stock", 0))

func _reason_text(reason: String) -> String:
	match reason:
		"cant_afford": return "Can't afford that."
		"out_of_stock": return "Out of stock."
		"none_owned": return "None owned."
		"locked": return "Locked."
		"max_stack": return "Already carrying the max."
		"vetoed": return "Not right now."
		_: return "Can't do that."

# ---------- interface ----------

func _style(color: Color, radius: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _label(text: String, size: int = 18, color_key: String = "text") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", palette[color_key])
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)  # touch floor
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", palette["text"])
	b.add_theme_stylebox_override("normal", _style(palette["row"]))
	b.add_theme_stylebox_override("hover", _style(palette["row_selected"]))
	b.add_theme_stylebox_override("pressed", _style(palette["row_selected"]))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("disabled", _style(palette["locked"]))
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
	dim.color = palette["dim"]
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	add_child(margin)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(palette["panel"], 16))
	margin.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 52)
	box.add_child(header)
	var title_label := _label(title, 28)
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

func set_mode(mode: String) -> void:
	if mode == "buy" and not allow_buy:
		return
	if mode == "sell" and not allow_sell:
		return
	_mode = mode
	_qty = 1
	refresh()

func set_category(category: String) -> void:
	_category = category
	refresh()

func select(id: String) -> void:
	if _by_id.has(id):
		_selected_id = id
		_qty = 1
		refresh()

func set_qty(qty: int) -> void:
	var cap := max_buy_qty(_selected_id) if _mode == "buy" \
		else max_sell_qty(_selected_id)
	_qty = clampi(qty, 1, maxi(cap, 1))
	refresh_detail()

func visible_items() -> Array:
	var filtered := filter_items(_items, _category, _search)
	return sort_items(filtered, _sort, func(id): return owned(id))

func refresh() -> void:
	if not _built:
		return
	_buy_tab.button_pressed = _mode == "buy"
	_sell_tab.button_pressed = _mode == "sell"
	_buy_tab.visible = allow_buy
	_sell_tab.visible = allow_sell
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
			row.add_theme_color_override("font_color", palette["locked"])
		elif _mode == "buy" and id != _selected_id \
				and not it["rarity_color"] is Color:
			row.add_theme_color_override("font_color", palette["accent"])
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
		_detail_name.add_theme_color_override("font_color", palette["text"])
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
