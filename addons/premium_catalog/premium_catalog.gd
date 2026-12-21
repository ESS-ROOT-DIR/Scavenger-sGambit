extends RefCounted
## Premium catalog (Micheal 2026-12-21): premium gems buy
## permanence and expression. Farm decorations and extra
## save/profile slots live here; tools and rods add premium
## beside gold in their own tables, never embers.
const DECORATIONS := {
	"stone_lantern": {"title": "Stone Lantern", "price": 50, "icon": "🏮", "desc": "Warm lantern by the farm path."},
	"flower_arch": {"title": "Flower Arch", "price": 90, "icon": "🌸", "desc": "Vine arch over the homestead walk."},
	"koi_statue": {"title": "Koi Statue", "price": 140, "icon": "🐟", "desc": "Stone koi watching the pond."},
	"crystal_garden": {"title": "Crystal Garden", "price": 200, "icon": "💎", "desc": "Purple crystals by the plots."},
	"golden_scarecrow": {"title": "Golden Scarecrow", "price": 275, "icon": "🌾", "desc": "A proud guardian for the field."},
	"vine_gem_gate": {"title": "Vine Gem Gate", "price": 350, "icon": "🍇", "desc": "Title-page vines and gems at home."},
}
const DECOR_ORDER := ["stone_lantern", "flower_arch", "koi_statue", "crystal_garden", "golden_scarecrow", "vine_gem_gate"]
const PROFILE_SLOT_PRICES := [150, 250, 400]
const MAX_EXTRA_PROFILE_SLOTS := 3
const REGISTRY_PATH := "user://profiles.json"

static func clean_decorations(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for id in DECOR_ORDER:
			if id in raw and id not in out:
				out.append(id)
	return out

static func decoration_rows(owned: Array, gems: int) -> Array:
	var out: Array = []
	for id in DECOR_ORDER:
		var row: Dictionary = DECORATIONS[id]
		out.append({"id": id, "title": row["title"], "price": int(row["price"]),
			"icon": row["icon"], "desc": row["desc"], "owned": id in owned,
			"can_buy": id not in owned and gems >= int(row["price"])})
	return out

static func buy_decoration(id: String, owned: Array, gems: int) -> Dictionary:
	if not DECORATIONS.has(id):
		return {"ok": false, "reason": "unknown", "gems_after": gems, "owned": owned.duplicate()}
	if id in owned:
		return {"ok": false, "reason": "owned", "gems_after": gems, "owned": owned.duplicate()}
	var price := int(DECORATIONS[id]["price"])
	if gems < price:
		return {"ok": false, "reason": "needs_premium", "price": price, "gems_after": gems, "owned": owned.duplicate()}
	var next := clean_decorations(owned)
	next.append(id)
	return {"ok": true, "reason": "", "price": price, "gems_after": gems - price, "owned": next}

static func profile_slot_price(extra_slots: int) -> int:
	if extra_slots < 0 or extra_slots >= MAX_EXTRA_PROFILE_SLOTS:
		return -1
	return int(PROFILE_SLOT_PRICES[extra_slots])

static func profile_capacity(extra_slots: int) -> int:
	return 1 + clampi(extra_slots, 0, MAX_EXTRA_PROFILE_SLOTS)

static func profile_path(slot: int) -> String:
	return "user://meta.json" if slot <= 0 else "user://meta_profile%d.json" % slot

static func clean_registry(raw: Variant) -> Dictionary:
	var extra := 0
	var active := 0
	if raw is Dictionary:
		extra = clampi(int(raw.get("extra_slots", 0)) if raw.get("extra_slots", 0) is int or raw.get("extra_slots", 0) is float else 0, 0, MAX_EXTRA_PROFILE_SLOTS)
		active = clampi(int(raw.get("active", 0)) if raw.get("active", 0) is int or raw.get("active", 0) is float else 0, 0, profile_capacity(extra) - 1)
	return {"extra_slots": extra, "active": active}

static func load_registry(path: String = REGISTRY_PATH) -> Dictionary:
	if FileAccess.file_exists(path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK:
			return clean_registry(json.data)
	return clean_registry({})

static func save_registry(registry: Dictionary, path: String = REGISTRY_PATH) -> bool:
	var clean := clean_registry(registry)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(clean))
	return true

static func buy_profile_slot(registry: Dictionary, gems: int) -> Dictionary:
	var clean := clean_registry(registry)
	var price := profile_slot_price(int(clean["extra_slots"]))
	if price < 0:
		return {"ok": false, "reason": "max_slots", "price": -1, "gems_after": gems, "registry": clean}
	if gems < price:
		return {"ok": false, "reason": "needs_premium", "price": price, "gems_after": gems, "registry": clean}
	clean["extra_slots"] = int(clean["extra_slots"]) + 1
	return {"ok": true, "reason": "", "price": price, "gems_after": gems - price, "registry": clean}
