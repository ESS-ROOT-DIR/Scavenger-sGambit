extends RefCounted
## A grant is what the player actually receives, written as a plain
## dictionary in offer/placement .tres data:
##   {"kind": "item", "id": "bandage", "amount": 3}
##   {"kind": "currency", "id": "gems", "amount": 50}
##   {"kind": "boost", "id": "coin_2x", "amount": 1, "duration_sec": 1800}
##
## Six kinds stem into every item in every game: currency, item
## (consumable), cosmetic, unlock (permanent), slot (capacity), and
## boost (timed). There is no "stat" or "damage" kind, on purpose,
## but that does not make every grant power-neutral: an item, a
## slot, or a boost can still change how strong a body is in play.
## Catalog validation rejects any kind outside this list, and it
## currently runs in tests only.

const KINDS := ["currency", "item", "cosmetic", "unlock", "slot", "boost"]

## Returns "" when the grant is well formed, else why it is not.
static func validate(g: Dictionary, currency_ids: Array) -> String:
	var kind := str(g.get("kind", ""))
	if kind not in KINDS:
		return "unknown grant kind '%s' (allowed: %s)" % [kind, ", ".join(KINDS)]
	if str(g.get("id", "")) == "":
		return "%s grant with no id" % kind
	if int(g.get("amount", 0)) <= 0:
		return "%s grant '%s' amount must be positive" % [kind, g.get("id", "")]
	if kind == "currency" and str(g["id"]) not in currency_ids:
		return "grant of unknown currency '%s'" % g["id"]
	if kind == "boost" and int(g.get("duration_sec", 0)) <= 0:
		return "boost grant '%s' needs duration_sec" % g["id"]
	return ""

## One line a shop button or reward prompt can show. Not exact:
## cosmetic, unlock, and slot grants drop the amount, a boost shows
## whole minutes (duration times amount is not reflected, and under
## a minute reads 0 min), and ids are prettified, not titled.
static func describe(g: Dictionary) -> String:
	var amount := int(g.get("amount", 1))
	match str(g.get("kind", "")):
		"currency":
			return "%d %s" % [amount, str(g["id"]).capitalize()]
		"item":
			return "%s x%d" % [str(g["id"]).replace("_", " ").capitalize(), amount]
		"boost":
			return "%s for %d min" % [str(g["id"]).replace("_", " ").capitalize(),
				int(g.get("duration_sec", 0)) / 60]
		_:
			return str(g.get("id", "")).replace("_", " ").capitalize()
