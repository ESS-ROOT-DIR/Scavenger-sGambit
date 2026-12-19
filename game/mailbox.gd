extends RefCounted
## Mailbox rules: hate mail, pun mail, forecast. Pure logic over the
## meta.mail array. Each rival has a hate voice; friendship at truce
## (400) flips the same sender to pun mail. Nemesis never flips.
## Anti-spam law: max 1 mail per sender per kind per farm day,
## 20 stored, oldest read drops first, unread never drops.
## Kind is in the key on purpose: the Farm forecast and the
## Farm digest are different mail, and sender-only dedupe
## silently refused the digest behind the forecast every day.

const MAX_MAIL := 20
const PUN_AT := 400

const HATE := {
	"Vex": ["I counted your herbs. Twice. Sleep light.", "Nice farm. Shame if the gate stayed open."],
	"Mara": ["Your pond fish told me everything.", "I left something by your fence. Dig."],
	"Koda": ["You run slow. I have notes.", "Next act, I bring friends. You bring excuses."],
	"Iris": ["I saw your shrine pick. Bold. Wrong, but bold.", "The storm knows your name now."],
	"Bram": ["Your furnace smoke smells like fear.", "I sharpened something with your name on it."],
	"Sable": ["You never see me. That is the point.", "Check your mailbox twice. Once is not enough."],
	"Orin": ["The ledger says you owe. The ledger is patient.", "Interest accrues. So do I."],
	"Nyx": ["You never saw me at your fence. Good.", "Sleep with a lamp on. I insist."],
	"Jin": ["Your fence post leans. I checked with my fist.", "Next act, bring a second spine."],
	"Sol": ["I counted your shadows. One is missing.", "The light finds everyone. Even you."],
}
const PUN := {
	"Vex": ["I am Vex-ed that we get along now.", "Lettuce be friends. I brought seeds."],
	"Mara": ["You are reel-y growing on me.", "Koi-ncidence we keep meeting at the pond?"],
	"Koda": ["I bear-ly recognize my own grudge.", "You are un-bear-ably decent. Stop it."],
	"Iris": ["You have a real eye-ris for friendship.", "Petal to the metal, partner."],
	"Bram": ["You are the Bram-ble to my berry patch.", "Wood you believe we are friends now?"],
	"Sable": ["I am Sable to admit I like you.", "You light up my darkest act."],
	"Orin": ["Our friendship is Orin-credible.", "I have taken a real shine to your farm."],
	"Nyx": ["I am Nyx-t to you, friend. Always.", "You make the dark feel neighbourly."],
	"Jin": ["You have Jin-uine heart, partner.", "Sparring later? Loser waters the plots."],
	"Sol": ["You are the Sol of this valley.", "Sunshine suits you. Keep some."],
}

const THANKS := ["Thanks for watching my back.", "You saved me. I owe you one."]
static func unread_count(mail: Array) -> int:
	var n := 0
	for m in mail:
		if m is Dictionary and not bool(m.get("read", false)):
			n += 1
	return n

## Returns true if the mail landed. Same sender, same kind,
## same day is refused, which also makes daily generation
## idempotent across farm entries without eating other kinds.
static func enqueue(mail: Array, sender: String, kind: String, day: int, body: String) -> bool:
	for m in mail:
		if m is Dictionary and str(m.get("sender", "")) == sender \
				and str(m.get("kind", "")) == kind \
				and int(m.get("day", -1)) == day:
			return false
	while mail.size() >= MAX_MAIL:
		var dropped := false
		for i in mail.size():
			if mail[i] is Dictionary and bool(mail[i].get("read", false)):
				mail.remove_at(i)
				dropped = true
				break
		if not dropped:
			return false
	mail.append({"sender": sender, "kind": kind, "day": day, "body": body, "read": false})
	return true

## Oldest unread first; marks it read. Empty dict when box is clear.
static func read_next(mail: Array) -> Dictionary:
	for m in mail:
		if m is Dictionary and not bool(m.get("read", false)):
			m["read"] = true
			return m
	return {}

static func body_for(name: String, entry: Dictionary, day: int) -> String:
	var friendly := str(entry.get("disposition", "")) != "nemesis" \
		and int(entry.get("friendship", 0)) >= PUN_AT
	var table: Dictionary = PUN if friendly else HATE
	var lines: Array = table.get(name, ["..."])
	var idx := absi(day + int(entry.get("grudge", 0))) % lines.size()
	return str(lines[idx])

static func kind_for(entry: Dictionary) -> String:
	if str(entry.get("disposition", "")) != "nemesis" \
			and int(entry.get("friendship", 0)) >= PUN_AT:
		return "pun"
	return "hate"

## Daily generation, called on farm entry. Forecast always; nemesis
## hate every third day; a rival at truce or better sends pun mail
## every other day. Returns how many landed. Idempotent per day.
static func daily(mail: Array, rival_state: Dictionary, day: int, tomorrow_weather: String) -> int:
	var added := 0
	if enqueue(mail, "Farm", "forecast", day,
			"Tomorrow: %s. Plan the plots." % tomorrow_weather):
		added += 1
	for name in rival_state:
		var entry: Dictionary = rival_state[name]
		var disp := str(entry.get("disposition", ""))
		if disp == "nemesis" and day % 3 == 0:
			if enqueue(mail, name, "hate", day, body_for(name, entry, day)):
				added += 1
		elif disp != "nemesis" and int(entry.get("friendship", 0)) >= PUN_AT and day % 2 == 0:
			if enqueue(mail, name, "pun", day, body_for(name, entry, day)):
				added += 1
	return added
