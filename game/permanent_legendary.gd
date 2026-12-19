extends RefCounted
## Permanent legendary gear (Micheal 2026-12-19): one
## legendary armor and one legendary weapon per OWNED
## class, forged at the Armory from nemesis-stage spoils:
## wolf fur, jewels (gems), gold and soul shards. Wolf
## furs are the top-tier permanent armor upgrade material;
## the legendary armor is where they land. Each piece
## carries exactly one legendary synergy affix
## (game/gear_affixes.gd), rolled at forge time, permanent
## with the piece. Food affixes are a different system.
##
## Pure policy: costs, eligibility, clean/serialize. Meta
## owns the wallet and the stored pieces; main applies the
## affix effects through _effect.

const GearAffixes := preload("res://game/gear_affixes.gd")

const SLOTS := ["armor", "weapon"]
## Shaping costs (flagged for Micheal): fur is the scarce
## nemesis-stage material, jewels/gold/shards the grind.
const COSTS := {
	"armor": {"wolf_fur": 3, "jewels": 25, "gold": 1500,
		"shards": 300},
	"weapon": {"wolf_fur": 2, "jewels": 25, "gold": 1500,
		"shards": 300},
}
## Wolf fur drop law: every nemesis-stage wolf carries fur
## (top-tier material, never a coin flip that wastes the
## stage). Count per wolf is shaping.
const FUR_PER_WOLF := 1
## Permanent stat floor under the affix: armor piece is
## +3 flat armor (above mithril 8 line when worn, top
## tier), weapon piece +15% damage. Shaping, flagged.
const BASE_EFFECTS := {
	"armor": {"armor": 3.0, "max_health": 10.0},
	"weapon": {"damage": 0.15},
}

static func cost(slot: String) -> Dictionary:
	return (COSTS.get(slot, {}) as Dictionary).duplicate()

## wallet: {wolf_fur, jewels, gold, shards, armory: bool,
## owned_classes: Array, forged: Dictionary class->slots}
static func can_forge(wallet: Dictionary, class_id: String,
		slot: String) -> Dictionary:
	if slot not in SLOTS:
		return {"ok": false, "reason": "unknown_slot"}
	if not bool(wallet.get("armory", false)):
		return {"ok": false, "reason": "needs_armory"}
	if class_id not in wallet.get("owned_classes", []):
		return {"ok": false, "reason": "class_not_owned"}
	var forged: Dictionary = wallet.get("forged", {})
	var pieces: Dictionary = forged.get(class_id, {})
	if pieces.has(slot):
		return {"ok": false, "reason": "already_forged"}
	var price := cost(slot)
	for currency in price:
		if int(wallet.get(currency, 0)) < int(price[currency]):
			return {"ok": false, "reason": "cannot_afford",
				"missing": currency}
	return {"ok": true, "cost": price}

## Forge one piece: validates, returns the piece with its
## one legendary synergy affix. Caller debits the wallet
## and stores the piece; refusal debits nothing.
static func forge(wallet: Dictionary, class_id: String,
		slot: String, rng: RandomNumberGenerator) -> Dictionary:
	var verdict := can_forge(wallet, class_id, slot)
	if not bool(verdict.get("ok", false)):
		return verdict
	var affix := GearAffixes.roll_affix(rng, "legendary")
	return {"ok": true, "cost": verdict["cost"],
		"piece": {"class_id": class_id, "slot": slot,
			"rarity": "legendary",
			"affix_id": str(affix["affix_id"]),
			"title": "Legendary %s %s" % [
				"Armor" if slot == "armor" else "Weapon",
				str(affix["title"])]}}

## Effects of one stored piece: base floor + its synergy
## affix, rebuilt from tables so saves cannot invent stats.
static func piece_effects(piece: Dictionary) -> Dictionary:
	var slot := str(piece.get("slot", ""))
	if slot not in SLOTS:
		return {}
	var totals: Dictionary = (BASE_EFFECTS[slot] as Dictionary).duplicate()
	var affix := GearAffixes.affix_of("legendary",
		str(piece.get("affix_id", "")))
	for stat in affix["effects"]:
		totals[stat] = float(totals.get(stat, 0.0)) \
			+ float(affix["effects"][stat])
	return totals

## All pieces for one class summed (armor + weapon).
static func class_effects(forged: Dictionary,
		class_id: String) -> Dictionary:
	var totals := {}
	var pieces: Dictionary = forged.get(class_id, {})
	for slot in pieces:
		var effects := piece_effects(pieces[slot])
		for stat in effects:
			totals[stat] = float(totals.get(stat, 0.0)) \
				+ float(effects[stat])
	return totals

## Clean stored forged map: owned-shape only, known slots,
## known legendary affixes; anything else drops.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for class_id in raw:
		if not raw[class_id] is Dictionary:
			continue
		var pieces := {}
		for slot in SLOTS:
			var piece: Variant = raw[class_id].get(slot)
			if piece is Dictionary and GearAffixes.SYNERGY.has(
					str(piece.get("affix_id", ""))):
				pieces[slot] = {"class_id": str(class_id),
					"slot": slot, "rarity": "legendary",
					"affix_id": str(piece["affix_id"]),
					"title": str(piece.get("title", ""))}
		if not pieces.is_empty():
			out[str(class_id)] = pieces
	return out
