extends RefCounted
## Rival farm stat card (Micheal, 2026-12-18): tap a rival on
## the death/victory scoreboard and their card opens. The card
## is how neutrals and the nemesis get tracked, with friendship,
## disposition, kills, damage, healing, and farm state on it.
## Pure data over rival_roster entries, rival_state entries, and
## the run scoreboard; main.gd owns the panel that wears it.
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

## This run's totals for one rival across every act row of the
## scoreboard. Zero rows contribute nothing; a rival who never
## touched the run reads all zero, which the card says plainly.
static func run_totals(scoreboard: Dictionary,
		archetype: String) -> Dictionary:
	var out := {"dealt": 0.0, "taken": 0.0, "kills": 0}
	for row in scoreboard.values():
		if not (row is Dictionary):
			continue
		var rivals: Dictionary = row.get("rivals", {})
		var r: Dictionary = rivals.get(archetype, {})
		out["dealt"] = float(out["dealt"]) + float(r.get("dealt", 0.0))
		out["taken"] = float(out["taken"]) + float(r.get("taken", 0.0))
		out["kills"] = int(out["kills"]) + int(r.get("kills", 0))
	return out

## One card as data. roster_entry from RivalRoster.entry_for,
## state_entry from meta.rival_state[name], run from run_totals.
static func build(roster_entry: Dictionary, state_entry: Dictionary,
		run: Dictionary, weekly_friend_name: String = "") -> Dictionary:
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
		# Scoreboard naming: "taken" is damage the player took
		# from this rival, "dealt" is damage the player dealt
		# to them. The card says it in player words instead.
		"run": {
			"to_player": float(run.get("taken", 0.0)),
			"from_player": float(run.get("dealt", 0.0)),
			"kills": int(run.get("kills", 0)),
		},
		"lifetime": {
			"kills_by_player": maxi(0,
				int(state_entry.get("kills_by_player", 0))),
			"damage_to_player": maxi(0,
				int(state_entry.get("damage_to_player", 0))),
			"damage_from_player": maxi(0,
				int(state_entry.get("damage_from_player", 0))),
			"healing_done": maxi(0,
				int(state_entry.get("healing_done", 0))),
			"deaths": maxi(0,
				int(state_entry.get("deaths", 0))),
			"kills_of_player": maxi(0,
				int(state_entry.get("kills_of_player", 0))),
			"acts": maxi(0,
				int(state_entry.get("acts", 0))),
			"farmed": maxi(0,
				int(state_entry.get("farmed", 0))),
			"gold_earned": maxi(0,
				int(state_entry.get("gold_earned", 0))),
			"shards_earned": maxi(0,
				int(state_entry.get("shards_earned", 0))),
		},
		"farm": {
			"herbs": maxi(0, int(state_entry.get("herbs", 0))),
			"potions": maxi(0, int(state_entry.get("potions", 0))),
			"meals": maxi(0, int(state_entry.get("meals", 0))),
			"fish": fish_total,
			"furnace": bool(state_entry.get("furnace", false)),
			"plot_tier": maxi(0, int(state_entry.get("plot_tier", 0))),
			"pond_tier": maxi(0, int(state_entry.get("pond_tier", 0))),
			"shards_banked": maxi(0,
				int(state_entry.get("shards_banked", 0))),
		},
	}

## Display lines, sectioned. Farm stock only lists what is
## actually stocked (no zero clutter); an empty farm says so
## in one line instead of eight zeros.
static func lines(card: Dictionary) -> Array:
	var out: Array = []
	var hearts := ""
	for i in int(card.get("max_hearts", 10)):
		hearts += "♥" if i < int(card["hearts"]) else "♡"
	out.append("Disposition: %s%s" % [card["disposition_label"],
		" · weekly friend" if bool(card.get("weekly_friend", false)) else ""])
	out.append("Friendship: %s  %d/%d hearts · %d/%d (%s)" % [hearts,
		int(card["hearts"]), int(card["max_hearts"]),
		int(card["friendship"]), int(card["friendship_cap"]),
		str(TIER_LABELS.get(str(card["tier"]), str(card["tier"])))])
	var standing: Array = []
	if int(card["grudge"]) > 0:
		standing.append("grudge %d" % int(card["grudge"]))
	if int(card["betrayals"]) > 0:
		standing.append("betrayals %d" % int(card["betrayals"]))
	if int(card["gifts_received"]) > 0:
		standing.append("gifts %d" % int(card["gifts_received"]))
	if int(card["quest_stage"]) > 0:
		standing.append("quest stage %d" % int(card["quest_stage"]))
	if not standing.is_empty():
		out.append("Standing: " + " · ".join(standing))
	var run: Dictionary = card["run"]
	out.append("This run: dealt you %d · took %d from you · kills %d" % [
		int(round(float(run["to_player"]))),
		int(round(float(run["from_player"]))), int(run["kills"])])
	var life: Dictionary = card["lifetime"]
	out.append("Lifetime: killed by you %d · deaths %d · kills of you %d · dealt you %d · took %d from you · healed %d" % [
		int(life["kills_by_player"]), int(life["deaths"]),
		int(life["kills_of_player"]),
		int(life["damage_to_player"]),
		int(life["damage_from_player"]), int(life["healing_done"])])
	out.append("Tracked: acts %d · farmed %d · gold %d · shards %d" % [
		int(life["acts"]), int(life["farmed"]),
		int(life["gold_earned"]), int(life["shards_earned"])])
	var farm: Dictionary = card["farm"]
	var stock: Array = []
	if int(farm["herbs"]) > 0:
		stock.append("herbs %d" % int(farm["herbs"]))
	if int(farm["potions"]) > 0:
		stock.append("battle elixirs %d" % int(farm["potions"]))
	if int(farm["meals"]) > 0:
		stock.append("meals %d" % int(farm["meals"]))
	if int(farm["fish"]) > 0:
		stock.append("fish %d" % int(farm["fish"]))
	if int(farm["shards_banked"]) > 0:
		stock.append("shards banked %d" % int(farm["shards_banked"]))
	if bool(farm["furnace"]):
		stock.append("furnace built")
	if int(farm["plot_tier"]) > 0:
		stock.append("plots tier %d" % int(farm["plot_tier"]))
	if int(farm["pond_tier"]) > 0:
		stock.append("pond tier %d" % int(farm["pond_tier"]))
	out.append("Farm: " + (", ".join(stock) if not stock.is_empty()
		else "nothing stocked yet"))
	return out
