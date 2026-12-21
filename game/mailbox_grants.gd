extends RefCounted
## Outside mailbox grants, game half (round sixty, 2026-12-21).
## Micheal sequencing: server side first, "ensure we can ship
## to the mailbox from 'the outside'", in-game claim UI later.
## So this module is the import seam only: verify a signed
## envelope created by server/mailbox_grants/grant_server.py,
## enforce caps / account binding / expiry / one-time claim id,
## and land it in the meta.mail array as a kind="grant" entry
## carrying the grant payload for the later claim UI. Nothing
## here pays out, shows UI, or touches meta: caller applies.
##
## Security shape: RSA-2048 PKCS#1 v1.5 + SHA-256. The private
## key never leaves the server; the game ships the public key
## only (PUBLIC_KEY_PEM below, empty until the real keypair is
## generated server-side and the public half pasted in, which
## keeps outside grants disabled until then). A ripped client
## can verify but never forge. HMAC was rejected: its secret
## would ship in the client.
##
## Caps mirror server/mailbox_grants/grant_server.py exactly.
## Change both or neither; the round60 pin cross-checks.

const Mailbox := preload("res://game/mailbox.gd")

const ENVELOPE_VERSION := 1
const MAX_GRANTS := 8
const CURRENCY_CAPS := {"shards": 5000, "gold": 50000,
	"gems": 1000, "embers": 500}
const UNLOCK_IDS := ["class_climber", "class_bomber", "class_mage",
	"class_healer", "class_phantom", "class_monk",
	"class_starfall", "iron_skin", "armory", "survivalist",
	"swift_boots", "companion", "shrine_mastery",
	"difficulty_hell", "difficulty_nightmare"]

## Paste the server-generated public key here to arm outside
## grants. Empty means import refuses everything.
const PUBLIC_KEY_PEM := ""

## Canonical signed bytes, byte-identical to the server's
## json.dumps(sort_keys, separators, ascii). Payload fields are
## ASCII strings, ints, arrays, dicts by contract; anything
## else canonicalizes to "" and verification fails closed.
static func canonical(value: Variant) -> String:
	match typeof(value):
		TYPE_DICTIONARY:
			var keys: Array = value.keys()
			keys.sort()
			var parts: Array = []
			for k in keys:
				if typeof(k) != TYPE_STRING:
					return ""
				var inner := canonical(value[k])
				if inner == "" and value[k] != "":
					return ""
				parts.append(JSON.stringify(k) + ":" + inner)
			return "{" + ",".join(parts) + "}"
		TYPE_ARRAY:
			var parts: Array = []
			for item in value:
				var inner := canonical(item)
				if inner == "" and item != "":
					return ""
				parts.append(inner)
			return "[" + ",".join(parts) + "]"
		TYPE_STRING:
			return JSON.stringify(value)
		TYPE_INT:
			return str(value)
		TYPE_FLOAT:
			# JSON round-trips ints as floats; integral floats
			# canonicalize as ints, fractions fail closed.
			if value == floorf(value) and absf(value) < 9.0e15:
				return str(int(value))
			return ""
		TYPE_BOOL:
			return "true" if value else "false"
	return ""

## "" when grants are well formed and inside caps, else why.
static func validate_grants(grants: Variant) -> String:
	if not grants is Array or grants.is_empty() \
			or grants.size() > MAX_GRANTS:
		return "grant count outside 1..%d" % MAX_GRANTS
	var seen := {}
	for g in grants:
		if not g is Dictionary:
			return "grant is not a dictionary"
		var kind := str(g.get("kind", ""))
		var gid := str(g.get("id", ""))
		var amount: Variant = g.get("amount", 0)
		if typeof(amount) not in [TYPE_INT, TYPE_FLOAT] \
				or float(amount) != floorf(float(amount)) \
				or int(amount) <= 0:
			return "grant %s:%s amount must be a positive int" \
				% [kind, gid]
		var pair := kind + ":" + gid
		if seen.has(pair):
			return "duplicate grant " + pair
		seen[pair] = true
		if kind == "currency":
			if not CURRENCY_CAPS.has(gid):
				return "unknown currency '%s'" % gid
			if int(amount) > int(CURRENCY_CAPS[gid]):
				return "%s amount %d over cap %d" % [gid,
					int(amount), int(CURRENCY_CAPS[gid])]
		elif kind == "unlock":
			if gid not in UNLOCK_IDS:
				return "unlock '%s' not on the allowlist" % gid
			if int(amount) != 1:
				return "unlock '%s' amount must be 1" % gid
		else:
			return "grant kind '%s' not shippable from outside" % kind
	return ""

static func _payload(envelope: Dictionary) -> Dictionary:
	return {"v": envelope.get("v"), "claim_id": envelope.get("claim_id"),
		"account_id": envelope.get("account_id"),
		"issued_at": envelope.get("issued_at"),
		"expires_at": envelope.get("expires_at"),
		"grants": envelope.get("grants")}

## Full gate, no side effects. seen_claim_ids is the caller's
## persisted one-time ledger (claim_id -> true). Returns
## {"ok": bool, "reason": String}.
static func verify_envelope(envelope: Variant, account_id: String,
		now_unix: int, seen_claim_ids: Dictionary,
		public_key_pem: String = PUBLIC_KEY_PEM) -> Dictionary:
	if public_key_pem == "":
		return {"ok": false, "reason": "outside grants not armed"}
	if not envelope is Dictionary:
		return {"ok": false, "reason": "envelope is not a dictionary"}
	if int(envelope.get("v", 0)) != ENVELOPE_VERSION:
		return {"ok": false, "reason": "unknown envelope version"}
	var claim_id := str(envelope.get("claim_id", ""))
	if claim_id.length() != 32 or not claim_id.is_valid_hex_number(false):
		return {"ok": false, "reason": "malformed claim id"}
	if seen_claim_ids.has(claim_id):
		return {"ok": false, "reason": "claim already imported"}
	if account_id == "" \
			or str(envelope.get("account_id", "")) != account_id:
		return {"ok": false, "reason": "grant bound to another account"}
	if now_unix > int(envelope.get("expires_at", 0)):
		return {"ok": false, "reason": "grant expired"}
	if now_unix < int(envelope.get("issued_at", 0)) - 300:
		return {"ok": false, "reason": "grant issued in the future"}
	var cap_reason := validate_grants(envelope.get("grants"))
	if cap_reason != "":
		return {"ok": false, "reason": cap_reason}
	var bytes := canonical(_payload(envelope))
	if bytes == "":
		return {"ok": false, "reason": "payload not canonicalizable"}
	var key := CryptoKey.new()
	if key.load_from_string(public_key_pem, true) != OK:
		return {"ok": false, "reason": "bad public key"}
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes.to_utf8_buffer())
	var sig := Marshalls.base64_to_raw(str(envelope.get("sig", "")))
	if sig.is_empty() or not Crypto.new().verify(
			HashingContext.HASH_SHA256, ctx.finish(), sig, key):
		return {"ok": false, "reason": "bad signature"}
	return {"ok": true, "reason": ""}

## Player-facing line for the mailbox body, generated game-side
## from the verified grants (body text is never signed input).
static func describe(grants: Array) -> String:
	var parts: Array = []
	for g in grants:
		if str(g.get("kind", "")) == "currency":
			parts.append("%d %s" % [int(g.get("amount", 0)),
				str(g.get("id", "")).capitalize()])
		else:
			parts.append(str(g.get("id", "")).replace("_", " ")
				.capitalize())
	return "A gift from outside the valley: " + ", ".join(parts) + "."

## Verify, then land in the mailbox. On success the claim id is
## recorded in seen_claim_ids (caller persists it) and the mail
## entry carries the grant payload for the later claim UI.
## Mailbox cap law mirrors Mailbox.enqueue: oldest read drops
## first, unread never drops, full-of-unread refuses (and the
## claim id is NOT burned, so a later retry can land).
static func import_to_mail(mail: Array, envelope: Variant,
		account_id: String, now_unix: int, day: int,
		seen_claim_ids: Dictionary,
		public_key_pem: String = PUBLIC_KEY_PEM) -> Dictionary:
	var verdict := verify_envelope(envelope, account_id, now_unix,
		seen_claim_ids, public_key_pem)
	if not verdict["ok"]:
		return verdict
	while mail.size() >= Mailbox.MAX_MAIL:
		var dropped := false
		for i in mail.size():
			if mail[i] is Dictionary \
					and bool(mail[i].get("read", false)):
				mail.remove_at(i)
				dropped = true
				break
		if not dropped:
			return {"ok": false, "reason": "mailbox full of unread"}
	var grants: Array = []
	for g in envelope["grants"]:
		grants.append({"kind": str(g["kind"]), "id": str(g["id"]),
			"amount": int(g["amount"])})
	mail.append({
		"sender": "Scavenger's Gambit", "kind": "grant", "day": day,
		"body": describe(grants), "read": false,
		"grant": {"claim_id": str(envelope["claim_id"]),
			"account_id": account_id,
			"expires_at": int(envelope["expires_at"]),
			"grants": grants, "claimed": false}})
	seen_claim_ids[str(envelope["claim_id"])] = true
	return {"ok": true, "reason": ""}
