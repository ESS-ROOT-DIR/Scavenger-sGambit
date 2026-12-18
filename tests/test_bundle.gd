extends SceneTree
## $9.99 tentative bundle: verified callback only, idempotent.
const MetaScript := preload("res://game/meta.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var meta: RefCounted = MetaScript.new()
	meta.apply_parsed({"last_class": "shield"}, 4242)
	check("placeholder grants nothing",
		not bool(meta.purchase_placeholder("bundle")["ok"])
		and not meta.bundle_owned and meta.shards == 0)
	check("label tentative 9.99 exact",
		"$9.99" in meta.bundle_label() and "tentative" in meta.bundle_label()
		and "difficulty never sold" in meta.bundle_label(), meta.bundle_label())
	# Nemesis present before purchase.
	for name in meta.rival_state:
		meta.rival_state[name]["disposition"] = "nemesis"
		break
	var out: Dictionary = meta.apply_bundle_purchase()
	check("bundle grants exact",
		bool(out["ok"]) and meta.bundle_owned and meta.remove_ads
		and meta.starter_pack_owned and meta.shards == 2000
		and meta.gems == 500 and "starfall" in meta.unlocks
		and int(meta.gift_stock.get("eclipse_keepsake", 0)) == 1)
	check("nemesis threshold stopped",
		meta.rival_state.values().all(func(r: Dictionary) -> bool:
			return str(r.get("disposition", "")) != "nemesis"))
	check("endless tier2", meta.endless_unlocked() and meta.endless_tier() == 2)
	var again: Dictionary = meta.apply_bundle_purchase()
	check("idempotent second grants zero",
		not bool(again["ok"]) and meta.shards == 2000 and meta.gems == 500)
	# Soulshard purchases on Normal, difficulty not sold.
	var state := {"classes_won": [], "best_act": 1,
		"victories_by_tier": [0, 0, 0, 0],
		"soulshard_purchases": meta.soulshard_purchases_unlocked()}
	var rows: Array = ArchetypeUnlocks.rows(state, 5000, meta.unlocks)
	var mage: Dictionary = rows.filter(func(r: Dictionary) -> bool:
		return r["id"] == "mage")[0]
	check("soulshard buy mage on normal", bool(mage["can_unlock"]), mage)
	check("difficulty itself not purchasable",
		meta.max_difficulty() == 0 and not meta.difficulty_unlocked(1))
	check("save roundtrip bundle",
		bool(meta.to_dict()["bundle_owned"]))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
