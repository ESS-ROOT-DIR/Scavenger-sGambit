extends RefCounted
const Meta := preload("res://game/meta.gd")
const ALLOWED_KINDS := ["currency", "cosmetic", "unlock"]
const SOLD_CURRENCY := ["gems"]
const UNLOCK_ALLOW := ["save_slot", "supporter_badge", "photo_frames"]
const PRICE_CEILING_CENTS := 799
const SKUS := {"gems_300": [300, 99], "gems_700": [700, 199], "gems_1500": [1500, 399], "gems_3500": [3500, 799], "starter_pack": [800, 199], "supporter_pack": [1750, 499]}
const BANNED_WORDS := ["limited time", "last chance", "hurry", "mystery", "random", "countdown"]
static func protected_ids() -> Array:
	var ids: Array = Meta.UNLOCKS.keys()
	ids.append_array(["shards", "soul_shards", "friendship", "hearts", "plot_tier", "pond_tier", "furnace", "offline_cap", "loadout"])
	return ids
static func grant_ok(g: Dictionary, protected_ids: Array) -> bool:
	var kind := str(g.get("kind", ""))
	var id := str(g.get("id", ""))
	if kind not in ALLOWED_KINDS or id in protected_ids:
		return false
	if kind == "currency":
		return id in SOLD_CURRENCY
	if kind == "cosmetic":
		return id.begins_with("cos_")
	if kind == "unlock":
		return id in UNLOCK_ALLOW
	return false
static func title_ok(title: String) -> bool:
	for w in BANNED_WORDS:
		if title.to_lower().contains(w):
			return false
	return true
