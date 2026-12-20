extends RefCounted
## Rival farm stat card (Micheal, 2026-12-18; table law
## 2026-12-20): tap a rival and their card opens. Stats are
## a readable table, label and value, plain words: kills,
## deaths, healing. No this-run section, no lifetime or
## tracked wording, that is implied and inherent. Only
## player<->rival actions record; rival-on-rival and
## animals never. Pure data; panels own the rendering.
##
## Disposition vocabulary is normalized here: rival_state says
## friendly/enemy, prestige.dispositions says friend/aggressive.
## Both read as one label on the card, never raw ids.

const RivalState := preload("res://game/rival_state.gd")

const LABELS := {
	"friendly": "Friendly", "friend": "Friendly",
	"neutral": "Neutral",
	"enemy": "Enemy", "aggressive": "Enemy",
	"nemesis": "Nemesis",
}
const TIER_LABELS := {
	"none": "unproven", "tint": "warming", "truce": "truce",
	"trade": "trading", "ally": "ally", "apex": "apex ally",
}

static func disposition_of(entry: Dictionary) -> String:
	var raw := str(entry.get("disposition", "enemy"))
	match raw:
		"friend":
			return "friendly"
		"aggressive":
			return "enemy"
		"friendly", "neutral", "enemy", "nemesis":
			return raw
	return "enemy"

static func disposition_label(entry: Dictionary) -> String:
	return str(LABELS[disposition_of(entry)])

## One card as data. roster_entry from RivalRoster.entry_for,
## state_entry from meta.rival_state[name]. The third argument
## is dead compatibility (old run totals), ignored on purpose.
static func build(roster_entry: Dictionary, state_entry: Dictionary,
		_ignored: Dictionary = {},
		weekly_friend_name: String = "") -> Dictionary:
	var fish_total := 0
	var fish_stock: Dictionary = state_entry.get("fish_stock", {}) \
		if state_entry.get("fish_stock") is Dictionary else {}
	for n in fish_stock.values():
		fish_total += maxi(0, int(n))
	var friendship := maxi(0, int(state_entry.get("friendship", 0)))
	return {
		"name": str(roster_entry.get("name", "?")),
		"title": str(roster_entry.get("title", "")),
		"archetype": str(roster_entry.get("archetype", "")),
		"disposition": disposition_of(state_entry),
		"disposition_label": disposition_label(state_entry),
		"is_neutral": disposition_of(state_entry) == "neutral",
		"is_nemesis": disposition_of(state_entry) == "nemesis",
		"met": bool(state_entry.get("met", false)),
		"friendship": friendship,
		"friendship_cap": RivalState.cap_of(
			{"disposition": disposition_of(state_entry),
			"betrayals": int(state_entry.get("betrayals", 0))}),
		"hearts": mini(10, friendship / 100),
		"max_hearts": RivalState.cap_of(
			{"disposition": disposition_of(state_entry),
			"betrayals": int(state_entry.get("betrayals", 0))}) / 100,
		"weekly_friend": weekly_friend_name != "" and str(roster_entry.get("name", "")) == weekly_friend_name,
		"tier": RivalState.tier_of(state_entry),
		"grudge": maxi(0, int(state_entry.get("grudge", 0))),
		"betrayals": maxi(0, int(state_entry.get("betrayals", 0))),
		"gifts_received": maxi(0,
			int(state_entry.get("gifts_received", 0))),
		"quest_stage": maxi(0, int(state_entry.get("quest_stage", 0))),
		"stats": {
			"kills": maxi(0,
				int(state_entry.get("kills_of_player", 0))),
			"deaths": maxi(0,
				int(state_entry.get("deaths", 0))),
			"damage_to_player": maxi(0,
				int(state_entry.get("damage_to_player", 0))),
			"damage_from_player": maxi(0,
				int(state_entry.get("damage_from_player", 0))),
			"healing": maxi(0,
				int(state_entry.get("healing_done", 0))),
			"acts": maxi(0,
				int(state_entry.get("acts", 0))),
			"farmed": maxi(0,
				int(state_entry.get("farmed", 0))),
		},
		"farm": {
			"herbs": maxi(0, int(state_entry.get("herbs", 0))),
			"crops": maxi(0, int(state_entry.get("crops", 0))),
			"seeds": maxi(0,
				int(state_entry.get("seeds_stock", 0))),
			"gold": maxi(0,
				int(state_entry.get("stock_gold", 0))),
			"shards": maxi(0,
				int(state_entry.get("shards_banked", 0))),
			"potions": maxi(0, int(state_entry.get("potions", 0))),
			"meals": maxi(0, int(state_entry.get("meals", 0))),
			"fish": fish_total,
			"furnace": bool(state_entry.get("furnace", false)),
			"plot_tier": maxi(0, int(state_entry.get("plot_tier", 0))),
			"pond_tier": maxi(0, int(state_entry.get("pond_tier", 0))),
		},
	}

## The table: [label, value] rows, aligned columns in the
## panels. Plain labels, no section prose. Farm rows show
## even at zero: stock is the point, empty reads empty.
static func rows(card: Dictionary) -> Array:
	var hearts := ""
	for i in int(card.get("max_hearts", 10)):
		hearts += "♥" if i < int(card["hearts"]) else "♡"
	var out: Array = []
	out.append(["Disposition", str(card["disposition_label"])
		+ (" · weekly friend"
			if bool(card.get("weekly_friend", false)) else "")])
	out.append(["Friendship", "%s %d/%d" % [hearts,
		int(card["friendship"]), int(card["friendship_cap"])]])
	if int(card["grudge"]) > 0:
		out.append(["Grudge", str(int(card["grudge"]))])
	if int(card["betrayals"]) > 0:
		out.append(["Betrayals", str(int(card["betrayals"]))])
	if int(card["gifts_received"]) > 0:
		out.append(["Gifts", str(int(card["gifts_received"]))])
	var st: Dictionary = card["stats"]
	out.append(["Kills", str(int(st["kills"]))])
	out.append(["Deaths", str(int(st["deaths"]))])
	out.append(["Damage to you", str(int(st["damage_to_player"]))])
	out.append(["Damage from you",
		str(int(st["damage_from_player"]))])
	out.append(["Healing", str(int(st["healing"]))])
	out.append(["Acts", str(int(st["acts"]))])
	out.append(["Farmed", str(int(st["farmed"]))])
	var farm: Dictionary = card["farm"]
	out.append(["Herbs", str(int(farm["herbs"]))])
	out.append(["Crops", str(int(farm["crops"]))])
	out.append(["Seeds", str(int(farm["seeds"]))])
	out.append(["Gold", str(int(farm["gold"]))])
	out.append(["Shards", str(int(farm["shards"]))])
	out.append(["Meals", str(int(farm["meals"]))])
	out.append(["Elixirs", str(int(farm["potions"]))])
	out.append(["Fish", str(int(farm["fish"]))])
	if bool(farm["furnace"]):
		out.append(["Furnace", "built"])
	if int(farm["plot_tier"]) > 0:
		out.append(["Plots", "tier %d" % int(farm["plot_tier"])])
	if int(farm["pond_tier"]) > 0:
		out.append(["Pond", "tier %d" % int(farm["pond_tier"])])
	return out

## Text form of the same table for pins and plain surfaces.
static func lines(card: Dictionary) -> Array:
	var out: Array = []
	for row in rows(card):
		out.append("%s: %s" % [str(row[0]), str(row[1])])
	return out
