extends RefCounted
## Meta progression: Soul Shards persist between runs in
## user://meta.json. Horizontal unlocks only: starting supplies,
## a sturdier body, a faster dash. Skill and map knowledge decide
## runs; meta widens options, it does not buy wins.

const PATH := "user://meta.json"
const SAVE_VERSION := 5
const RivalState := preload("res://game/rival_state.gd")
const Fishing := preload("res://game/fishing.gd")
const Foods := preload("res://game/foods.gd")
const AdRewards := preload("res://game/ad_rewards.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")
const CartScores := preload("res://game/cartridge_scores.gd")
const ClassStats := preload("res://game/class_stats.gd")
const MiniQuests := preload("res://game/mini_quests.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const PrestigeGate := preload("res://game/prestige_gate.gd")
const Prestige := preload("res://game/prestige.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const RivalFavor := preload("res://game/rival_favor.gd")
const GiftGrants := preload("res://game/gift_grants.gd")
const Mailbox := preload("res://game/mailbox.gd")
const MailboxGrants := preload("res://game/mailbox_grants.gd")
const DifficultyMigration := preload("res://game/difficulty_migration.gd")
const AtomicJson := preload("res://addons/save/atomic_json.gd")
const GearAffixes := preload("res://game/gear_affixes.gd")
const PermanentLegendary := preload(
	"res://game/permanent_legendary.gd")
const MirrorNemesis := preload("res://game/mirror_nemesis.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const ScoreboardToolkit := preload("res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
const RunEconomy := preload("res://game/run_economy.gd")
const Vessel := preload("res://game/vessel.gd")
const RelicSynergy := preload("res://game/relic_synergy.gd")
const RelicMastery := preload(
	"res://game/relic_mastery.gd")
const CropProgression := preload(
	"res://game/crop_progression.gd")
const PcTerminal := preload("res://game/pc_terminal.gd")
const Cartridges := preload("res://game/cartridges.gd")
const PremiumCatalog := preload(
	"res://addons/premium_catalog/premium_catalog.gd")
## Round166 caller adapters: catalog kits are instances
## with shipped defaults (prices, placements, board
## words exact); meta owns one of each.
var _premium_catalog := PremiumCatalog.new()
var _scoreboard_toolkit := ScoreboardToolkit.new()

const UNLOCKS := {
	"supply_cache": {"feat_tier": -1, "title": "Supply Cache", "cost": 360,
		"desc": "Start each run with 7 wood, 6 herbs, 4 stone and 1 meat."},
	"iron_skin": {"feat_tier": -1, "title": "Iron Skin", "cost": 900,
		"desc": "+25 max health and +2 armor every run."},
	"swift_boots": {"feat_tier": 0, "title": "Swift Boots", "cost": 800,
		"desc": "10% cooldown reduction on abilities and relics, +10% attack speed, +5% move speed."},
	"herbalist": {"feat_tier": 0, "title": "Survivalist", "cost": 1000,
		"desc": "Start each run with 2 herbs, a bandage, 1 meat, 2 hide, 2 iron ore and 2 ironwood."},
	"armory": {"feat_tier": 1, "title": "The Armory", "cost": 1200,
		"desc": "Unlock epic blueprints: every tier-3 weapon (Repeater included) and top armor."},
	"companion": {"feat_tier": 1, "title": "Companion Forge", "cost": 2000,
		"desc": "An orbiting familiar auto-fires at nearby foes."},
	"class_climber": {"title": "Unlock Climber", "cost": 340, "desc": "Playable Climber Stalker class."},
	"class_mage": {"title": "Unlock Mage", "cost": 910, "desc": "Playable Mage Arcanist class."},
	"class_bomber": {"title": "Unlock Bomber", "cost": 550, "desc": "Playable Bomber Sapper class."},
	"class_monk": {"title": "Unlock Monk", "cost": 2360, "desc": "Playable Monk class. Fists only, mob farmer. Beat Hell to buy."},
	"class_healer": {"title": "Unlock Healer", "cost": 1320, "desc": "Playable Healer class. Sanctuary dash heals you and burns foes."},
	"class_phantom": {"title": "Unlock Phantom", "cost": 1990, "desc": "Playable Phantom class. Dash vanishes; strike from the veil."},
	"shrine_mastery": {"feat_tier": 2, "title": "Shrine Mastery", "cost": 5000,
		"desc": "Portal relic also fully heals you, including on a swap."},
}

## Relics removed permanently (Micheal): purged from every
## class collection, legacy union, and kept slot on load.
## Vengeful Spirits is now a universal kill mechanic, not a relic.
const REMOVED_RELICS := ["vengeful_spirits"]

var shards := 0
var kept_relic: Dictionary = {}
## Earned relics are kept, period (Micheal 2026-12-20).
## Every drafted relic records into class_relics at earn
## time and survives death, incomplete runs, and new runs.
## kept_relics_by_class is now only the prestige upgrade
## target chosen on Act 4 victory, never a loss gate.
## One upgrade per week across every class.
var kept_relics_by_class: Dictionary = {}
var relic_upgrade_week := ""
var drafted_relics: Array = []
## Class relics: class_id -> [relic_id]. A relic belongs to the
## class that earned it; drafted_relics remains the legacy union.
var class_relics: Dictionary = {}
## Earned relic affixes: class_id -> {relic_id: affix}.
var earned_relic_affixes: Dictionary = {}
## Relic Mastery (Micheal 2026-12-23): class_id ->
## {relic_id: {level, xp, affixes[<=3]}}. Endless
## overflow XP settles here. Owned relics leave the
## class five for vault_relics: any class equips,
## tradable, origin stamped. Seal comes from an
## Endless nemesis kill, Shop completes the Own.
var relic_mastery: Dictionary = {}
var vault_relics: Array = []
var mastery_seal_ready := false
var mastery_xp_bank := 0
var last_mastery_settlement: Array = []
var traded_relics: Array = []
var unbanked_shards := 0
var season_week := ""
## Weekly rival reroll deferred out of a live match
## (round twenty-eight): the shard wipe fires at the
## boundary everywhere, but friendships/nemesis must
## not reroll under live bodies mid-arena. -1 = none
## pending; otherwise the cycle to reroll to at the
## next hub/farm/boot flush. Persisted.
var rival_reroll_pending := -1
## Nemesis premium (diagnostic 2026-12-18): the week key whose
## first nemesis kill already offered the premium choice. Persisted
## the moment the kill resolves, so the premium is once per week
## across deaths, restarts, and repeat clicks, never infinite.
var nemesis_reward_week := ""
## Nemesis premium main-ability reward: +0.5 damage
## scale per weekly claim, persisted (round nineteen:
## it lived in node meta while the claim ends the
## run, so it paid zero across relaunch and leaked
## across in-session retries). Stacking cap/decay is
## Micheal's shaping call; load clamp only stops
## tamper absurdity.
var main_ability_mult := 1.0
## Run economy (docs/RUN_ECONOMY.md): gold is soft home currency
## from converted materials, gems are premium. Shards stay earned.
var gold := 0
var gems := 0
var premium_decorations: Array = [] ## premium permanence, survives wipe
var premium_decor_placements: Dictionary = {} ## touch-placed, survives wipe with them
var premium_decor_locked := true ## Micheal 2026-12-22: locked so they never move by accident; house button unlocks
var ad_state: Dictionary = {}
## Cash entitlements (Micheal 2026-12-18, revised same day).
## Premium cash purchases live in the Gem Store only, never the
## farm shop. Starter pack: one-time purchase, extras (+5
## premium, +10 shards per reward claim) for life; $0.99 in the
## player's first week, $1.99 after, stated plainly, no
## countdown theatrics. Remove Ads $4.99 one-time for life:
## Rewards still given, claimed with no ad, extras included,
## daily limits stay. Google Play billing is not wired yet;
## Gem Store buttons are honest placeholders that grant
## nothing. Only a verified purchase callback may call
## apply_starter_pack_purchase / apply_remove_ads_purchase.
## Real-money entitlements survive New Game wipe.
var starter_first_seen_unix := 0
var starter_pack_owned := false
var starter_pack_until := 0  # legacy weekly field, migrated to owned
var remove_ads := false
## $9.99 bundle, TENTATIVE (Micheal 2026-12-18): previous ad
## extras + no ads, +2000 shards, Hyperion, +500 gems, best
## gift, nemesis threshold stopped, weekly friend unlock,
## soulshard purchases buyable on Normal (difficulty itself
## never purchasable), Endless tier 2, Supply Cache tier 2.
## Billing not wired: placeholder grants nothing; only a
## verified purchase callback applies it, once.
var bundle_owned := false
const BUNDLE_CENTS := 999
const BUNDLE_SHARDS := 2000
const BUNDLE_GEMS := 500
const STARTER_WEEK_SEC := 604800
const STARTER_FIRST_WEEK_CENTS := 99
const STARTER_LATER_CENTS := 199
const REMOVE_ADS_CENTS := 499
var ad_boost_until := 0
var ad_boost_cached_water := -1
var ad_fishing_until := 0
var food_stock: Dictionary = {}
var material_bank: Dictionary = {} ## banked run materials, sold by hand at the shop
var food_items: Array = [] ## {tier, rarity, affixes}; stock mirrors counts
var active_food := ""
var active_food_rarity := "grey"
var active_food_affixes: Array = []
var active_food_doubled := false
var meal_double_ready := false
var active_food_until := 0
var active_food_death_only := false
## Battle elixir (Micheal 2026-12-18; clocks 2026-12-19):
## meals 20 min, elixirs 60, ad triples, both persist
## through death and tick while closed (unix until).
var potion_items: Array = []
var loadout_potion_items: Array = [] ## battle elixir instances; potions mirrors count
var active_elixir_rarity := "grey"
var active_elixir_affixes: Array = []
var active_elixir_until := 0
var active_elixir_death_only := false
var elixir_double_ready := false
## Farm recipes (Micheal 2026-12-19): crafted elixirs,
## foods, bread in recipe_stock; one active recipe buff
## on the meal/elixir clock, synergy baked at eat time.
var recipe_stock: Dictionary = {}
var recipe_items: Array = [] ## {id, rarity, affixes}; stock mirrors counts
var active_recipe := ""
var active_recipe_rarity := "grey"
var active_recipe_affixes: Array = []
var active_recipe_until := 0
var active_recipe_synergy := false
var recipe_double_ready := false ## ad triple banked, next recipe eat
## Brought meals (Micheal 07:13): selected in farm bag,
## third consumable spot in matches, auto-eaten when no
## food buff, uneaten never lost on death. Capacity 1;
## a late endless reward raises it to 2 (flag named,
## reward source not wired yet).
var brought_meals: Array = []
var endless_meal_capacity := false
## Relic active cap (Micheal 2026-12-20): 1 until
## beat Normal, 2 Hard, 3 Hell, 4 Nightmare, fifth
## slot an endless unlock (flag, source not wired).
var endless_relic_slot := false
## Endless morning ladder (round eighty-eight):
## turrets and fireworks unlock forever, best day is
## the record, cosmetics pay once per week.
var endless_turrets_unlocked := false
var endless_fireworks_unlocked := false
var endless_best_day := 0
var endless_cosmetic_week := ""
## Owned cap (Micheal 2026-12-20 09:05): only five
## relics owned at a time per class, so only five
## ever show or activate on class cards. Active cap
## progression rides inside the owned five.
const OWNED_RELIC_CAP := 5
## Active cap (Micheal 2026-12-22 18:03 EST):
## 2 until beat Normal, 3 after Normal, 4 after
## Hard; Hell and Nightmare hold four, the fifth
## slot is Endless day 21.
func relic_cap() -> int:
	if endless_relic_slot:
		return 5
	var cap := 2
	for key in victories_by_difficulty:
		if int(victories_by_difficulty[key]) > 0:
			cap = maxi(cap, clampi(int(key) + 3, 2, 4))
	return cap
func brought_meal_capacity() -> int:
	return 2 if endless_meal_capacity else 1
func bring_meal(item: Dictionary) -> bool:
	if brought_meals.size() >= brought_meal_capacity():
		return false
	brought_meals.append(item.duplicate(true))
	return true
func food_buff_active(now: int = -1) -> bool:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	return (active_food != "" and active_food_until > now) \
		or (active_recipe != "" and active_recipe_until > now)
## Auto-eat first brought meal when no food buff.
## Balances meal 20min vs elixir 60min timing: the
## meal clock starts in battle, not on the farm walk.
func eat_brought_meal(now: int = -1) -> Dictionary:
	if brought_meals.is_empty() or food_buff_active(now):
		return {}
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var item: Dictionary = brought_meals.pop_front()
	var kind := str(item.get("kind", "food"))
	if kind == "recipe":
		active_recipe = str(item.get("id", ""))
		active_recipe_rarity = str(item.get("rarity", "grey"))
		active_recipe_affixes = item.get("affixes", [])
		active_recipe_synergy = bool(item.get("synergy", false))
		var tripled_r: bool = recipe_double_ready
		recipe_double_ready = false
		active_recipe_until = now + FarmRecipes.duration_sec(
			active_recipe_synergy, active_recipe) \
			* (3 if tripled_r else 1)
	else:
		active_food = str(item.get("tier", "basic"))
		active_food_rarity = str(item.get("rarity", "grey"))
		active_food_affixes = item.get("affixes", [])
		active_food_death_only = false
		active_food_until = now + Foods.duration_sec(meal_double_ready)
		meal_double_ready = false
	return item
var stats_dirty := false ## lifetime stats recorded since last save
var _suppress_bak_rotation := false ## wipe: next save must not rotate pre-wipe primary into .bak
var endless_food_bonus := false
var run_endless := false
var death_return := false
var nightmare_endless_days_total := 0
var endless_prize_pending := false
var runs := 0
var best_act := 0
var unlocks: Array = []
var last_class := "shield"
## The person you made (game/vessel.gd creator data). Empty
## means the default scavenger; the farm body and every
## mantle wear this face.
var vessel_data: Dictionary = {}
## Player-named farm (edit icon on the farm panel,
## Micheal 2026-12-19); saved, wiped on New Game.
var farm_name := "Homestead Farm"
## Saved farm spawn: player position + camera angle
## (Micheal 2026-12-19), restored on farm entry.
var farm_spawn: Dictionary = {}
var difficulty := 0
## Difficulty gates: Hard after clearing Act 2, Nightmare after a
## victory, Hell after clearing Act 3 on Nightmare. The unlocked
## ceiling persists so a legacy save that already selected a tier
## keeps it; progress only ever raises the ceiling.
var victories := 0
## Prestige start grant latch: armed at first prestige and
## re-armed only when a run ends, so start-quit-reenter
## cannot farm permanent bait/embers.
var prestige_start_armed := true
var victories_by_difficulty := {}
## Nightmare nemesis kills (Micheal 2026-12-21 13:30 EST):
## the one prestige divergence. Act Four wins unlock
## difficulty; only this count opens prestige.
var nightmare_nemesis_wins := 0
var classes_won := []
var mage_victory := false
var nightmare_act3_clear := false
var difficulty_unlocked_max := 0
var farm_herbs := 0
var crop_stock: Dictionary = {}
var farm_wipe_v := 0 ## one-time farm/inventory wipe migration ## harvested crop kind -> count
var potions := 0
var fish_stock: Dictionary = {}
var fish_casts := 0
var meals := 0
var furnace := false ## legacy save field, shop replaced it round 131
## Shop unlock toggle (Micheal round 131): every shop
## thing (building, path, button, panel, rod gate)
## hangs off this one flag. Round 142: removed from
## new saves and new games, triggered by its unlock.
## shop_v 2 marks saves that know the toggle; older
## saves migrate open once (round 141 look confirmed).
var shop_unlocked := false
var shop_v := 2
var loadout: Array = []
var farm_timestamp := 0
var farm_carry_sec := 0
var meal_affix := ""
var world_seed := 0
## Match/run seed, separate from world_seed: picking a run
## seed must never reshape the farm or re-base the weekly
## friendship/nemesis cycle (world_seed drives both).
var run_seed := 0
var trap_tier := 0
var rival_state: Dictionary = {}
## Farm storage: crafted weapons brought home from won runs, counted
## per family. Craft a dagger every run, come home with it every run,
## and the farm stack grows until it forges the family heirloom.
var farm_storage: Dictionary = {}
var heirlooms: Array = []
var adorned_armor: Array = [] # class ids with a chest-set
## Permanent legendary gear (Micheal 2026-12-19): wolf fur
## from nemesis-stage wolves, one legendary armor + weapon
## per owned class forged at the Armory. legendary_gear:
## class_id -> {armor: piece, weapon: piece}.
var wolf_fur := 0
var legendary_gear: Dictionary = {}
## Kept-relic gear affix per class (grey/green/purple/
## legendary roll at retain; uncommon pick stored here).
var relic_affixes: Dictionary = {}
## armor adornment (Micheal 2026-12-19): permanent +1 flat
## armor for that class, serialized, wiped on New Game.
var farm_plots: Array = []
const START_PLOTS := 1 ## Micheal 2026-12-17: start one plot, buy more
const MAX_PLOTS := 15 ## 15th plot is final (Micheal 2026-12-20)
## Plot pricing (Micheal 2026-12-20): first buyable plot
## 500 gold + 50 Soul Shards + 5 premium + 1 ember,
## scaling geometric 40x to the 15th and final plot at
## 20000 gold + 2000 shards + 200 premium + 40 embers.
## Gold ladder below; other currencies scale in exact
## proportion (gold/10, gold/100, gold/500).
const PLOT_PRICES := [500, 664, 882, 1171, 1556, 2066,
	2744, 3644, 4840, 6428, 8537, 11339, 15059, 20000]
var plot_count := START_PLOTS
var gift_field_unlocked := false ## left fenced area, gifted later
var gift_field_v := 3 ## v3 swap spots, start one plot visible
var bait := 0 ## legacy worm mirror for old UI
var bait_stock: Dictionary = {} ## bait id -> count, adapter-owned
var selected_bait := "worm" ## bait in hand, persists
var companion_choice := "orby" ## trio pick, Act 1 start
var casts_since_koi := 0
var fish_log: Dictionary = {}
var fishing_shop: Dictionary = {}
var seeds := 0 ## legacy total mirror
var seed_stock: Dictionary = {} ## per-kind seeds, the real stock
var seed_affix_tier: Dictionary = {} ## kind -> best affix tier dropped (difficulty)
var water_can := 0 ## charges in the watering can, filled at pond
const WATER_CAN_TIERS := [3, 9, 36] ## Micheal: base 3, shop can 9, legendary gift can 36
const WATER_SECONDS := [10.0, 8.0, 2.0] ## watering time per plot by can tier
var can_tier := 0
var has_home_pc := false
var has_epic_hoe := false
var hoe_tier := 0 ## 0 base 30s, 1 shop hoe 25s (beat Normal) ## friend gift: tend time halved, bucket 24
var berry_picked: Dictionary = {} ## bush idx -> picked unix
var has_sprinkler := false ## legendary: sprinkler + auto tender
var has_epic_rod := false
var has_heartwood_rod := false ## friend gift: epic/legendary fishing rod
var has_cook_set := false ## friend gift: epic frying pan / cook set
var has_radio := false ## final friend gift: farm radio
var has_victrola := false ## final friend gift: Victrola
var fish_affixes: Array = [] ## rolled Diablo affix labels per fish
var owned_cartridges: Array = []
var cartridge_scores: Dictionary = CartScores.new_state()
var class_stats: Dictionary = {} ## lifetime per class
## Mini quests (Micheal 2026-12-19): lifetime collected
## per quest material, one-time claimed quest ids, and the
## unnamed final gift once every quota is claimed.
var collected: Dictionary = {}
var mini_quests_claimed: Array = []
var final_gift_claimed := false
var last_scoreboard: Dictionary = {} ## last finished run board, player-visible in Classes
func water_can_capacity() -> int:
	return WATER_CAN_TIERS[clampi(can_tier, 0, WATER_CAN_TIERS.size() - 1)]

func plot_price() -> int:
	if plot_count >= MAX_PLOTS:
		return -1
	# Past eight plots is the gift field; buying there
	# waits for the gift, price ladder unchanged.
	if plot_count >= 8 and not gift_field_unlocked:
		return -1
	return int(PLOT_PRICES[clampi(plot_count - 1, 0, PLOT_PRICES.size() - 1)])

## Quad cost, proportional (see PLOT_PRICES law).
func plot_cost() -> Dictionary:
	var price := plot_price()
	if price < 0:
		return {}
	return {"gold": price, "shards": price / 10,
		"premium": price / 100, "embers": maxi(1, price / 500)}

func plot_ember_price() -> int:
	var cost := plot_cost()
	return int(cost.get("embers", -1)) if not cost.is_empty() else -1

func can_afford_plot() -> bool:
	var cost := plot_cost()
	return not cost.is_empty() and gold >= int(cost["gold"]) \
		and shards >= int(cost["shards"]) \
		and gems >= int(cost["premium"]) \
		and embers >= int(cost["embers"])

func buy_plot() -> bool:
	if not can_afford_plot():
		return false
	var cost := plot_cost()
	gold -= int(cost["gold"])
	shards -= int(cost["shards"])
	gems -= int(cost["premium"])
	embers -= int(cost["embers"])
	plot_count += 1
	while farm_plots.size() < plot_count:
		farm_plots.append({"state": "empty", "planted_at": 0})
	return true

func water_seconds() -> float:
	var seconds: float = WATER_SECONDS[clampi(can_tier, 0, WATER_SECONDS.size() - 1)]
	if ad_boost_active():
		# Ad boost: watering 2s faster, on top of infinite can
		# and tend speed. Floor keeps legendary can positive.
		seconds = maxf(0.5, seconds - 2.0)
	return seconds
var embers := 0
var fertilizer := 0 ## bags; one per plot cuts grow clock 20%
var season_accum: Dictionary = {} ## snow/leaf/flower accumulation state
var mail: Array = []
## Outside mailbox grants (rounds sixty/sixty-one): signed
## envelopes bound to grant_account_id. No account system
## yet, so the local id is the micheal-test placeholder until
## a Play Games id directive replaces it; test envelopes in
## data/mail_grants are export-excluded. Seen ledger is the
## one-time claim burn, persisted; grant_difficulty_max is
## the Hell/Nightmare gate-pass a signed unlock can raise
## without faking victories. -1 = no gate pass.
var grant_account_id := "micheal-test"
var grant_seen_claim_ids: Dictionary = {}
var grant_difficulty_max := -1
## Endless heart gifts (Micheal, 2026-12-18): rare Endless-only
## drops saved to mail rivals for hearts. Stock survives the
## weekly reroll on purpose: saving across weeks is the play.
## weekly_friend: {week, name, legendary_claimed} or {}.
var gift_stock: Dictionary = {}
var weekly_friend: Dictionary = {}
var season_progress := {}
var season_start_unix := 0 ## first launch; game starts spring

## need = copies brought home to forge the heirloom. Cheap families
## take five trips; epic families take three, because each trip
## already cost an Armory blueprint and rare materials.
const HEIRLOOMS := {
	"wooden_sword": {"need": 5, "title": "First Stick", "effect": "Farm nodes take one fewer swing."},
	"dagger": {"need": 5, "title": "Widowmaker", "effect": "Auto-retaliate hits for double damage."},
	"sword": {"need": 5, "title": "Oathkeeper", "effect": "First swing each act crits."},
	"bow": {"need": 5, "title": "Long Memory", "effect": "Arrows pierce one extra foe."},
	"axe": {"need": 5, "title": "Hearthsplitter", "effect": "Chopping also damages nearby foes."},
	"pickaxe": {"need": 5, "title": "Deep Delver", "effect": "Iron nodes drop one extra ore."},
	"arc_staff": {"need": 3, "title": "Storm Ledger", "effect": "Chain arcs jump one extra target."},
	"greatsword": {"need": 3, "title": "Gatebreaker", "effect": "Cleave knocks foes twice as far."},
	"chakram": {"need": 3, "title": "Returning Favor", "effect": "Return pass deals double damage."},
	"repeater_crossbow": {"need": 3, "title": "Second Opinion", "effect": "Every fifth bolt is explosive."},
}

## A save this build cannot read (corrupt, or written by a
## newer version) is copied aside before anything overwrites
## it. The old flow fell back to .bak or fresh state and the
## next save_meta() destroyed the only copy of whatever was
## in there, recoverable or not. Quarantine keeps it for
## Micheal/support to inspect; gameplay continues either way.
static func _quarantine(path: String, suffix: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.copy_absolute(
		ProjectSettings.globalize_path(path),
		ProjectSettings.globalize_path(path + suffix)) == OK

static func _parse_quiet(body: String) -> Variant:
	var json := JSON.new()
	if json.parse(body) != OK:
		return null
	return json.data

static func active_path() -> String:
	var premium := PremiumCatalog.new()
	var registry := premium.load_registry()
	return premium.profile_path(int(registry["active"]))

func load_meta(path: String = "") -> void:
	if path == "": path = active_path()
	# Previous-good recovery (round 21): missing, empty,
	# versionless, or unparseable primary falls back to
	# .bak before any fresh-state save can destroy it.
	# Hub/farm load-then-save on entry made one bad
	# primary fatal to the only good copy.
	var parsed: Variant = null
	var recovered := false
	if FileAccess.file_exists(path):
		parsed = _parse_quiet(
			FileAccess.get_file_as_string(path))
	var primary_good: bool = parsed is Dictionary \
		and _int(parsed.get("version", 0), 0) > 0
	if not primary_good:
		if FileAccess.file_exists(path):
			_quarantine(path, ".corrupt")
		if FileAccess.file_exists(path + ".bak"):
			var bak: Variant = _parse_quiet(
				FileAccess.get_file_as_string(path + ".bak"))
			if bak is Dictionary \
					and _int(bak.get("version", 0), 0) > 0:
				parsed = bak
				recovered = true
			else:
				_quarantine(path + ".bak", ".corrupt")
	if parsed is Dictionary:
		var version := _int(parsed.get("version", 0), 0)
		if version > SAVE_VERSION:
			# Newer save: known fields still apply, but the
			# original is preserved before a downgrade save
			# drops fields this build does not know.
			_quarantine(path, ".future-v%d" % version)
		apply_parsed(parsed)
		if season_start_unix <= 0:
			season_start_unix = int(Time.get_unix_time_from_system())
			season_week = ""
		SeasonClock.set_spring_start(season_start_unix)
		_apply_weekly_season()
		if version < SAVE_VERSION or recovered:
			# Heal a corrupt primary from the .bak it fell
			# back to, instead of re-falling-back every load.
			save_meta(path)
	else:
		ensure_rivals()
		save_meta(path)

## Numeric save field or fallback: JSON numbers only, never
## NaN/inf. int() on a dict/array errors; a wrong-typed or
## hand-edited field falls back instead of breaking load.
static func _int(value: Variant, fallback: int) -> int:
	return SaveClean.integer(value, fallback)
## Weekly season: shards gone, friendships/nemesis reroll.
## Everything else accumulates. Disconnect/death never wipe.
## Not load-only (diagnostic): a session sitting in the
## farm or a match across the week boundary used to keep
## last week's shards and nemesis until relaunch. Callers
## check on earn/spend and on the farm minute tick; the
## check is idempotent and returns true only when the
## reset actually fired. now is injectable for pins.
## Current week key WITHOUT mutating: weekly gates
## read this in-match, where firing the full reset
## would reroll rivals and wipe shards mid-arena.
## The wipe stays deferred to the next earn/spend
## check; the gate itself keys to the real week, so
## sitting on a panel across the boundary can neither
## double-grant nor lose the offer (round nineteen).
## Forward only: a rolled-back clock keeps the stored
## week, same law as apply_weekly_season.
func week_key_now(now: int = -1) -> String:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var current := SeasonClock.progress_key(now)
	if season_week == "":
		return current
	var stored_cycle := int(season_week.trim_prefix("season_")) if season_week.begins_with("season_") and season_week.trim_prefix("season_").is_valid_int() else -1
	if stored_cycle >= 0 and SeasonClock.week_index(now) <= stored_cycle:
		return season_week
	return current

## Shards the player can actually spend right now,
## without firing the reset: across the boundary the
## stored pile is already dead, and displays must not
## light rows with last week's shards (round
## twenty-eight). Pure read; rollback keeps the pile.
func effective_shards(now: int = -1) -> int:
	if season_week != "" and week_key_now(now) != season_week:
		return 0
	return shards

func _reroll_rivals(cycle: int) -> void:
	# Prestige kept relics survive the week; the one weekly
	# upgrade slot frees itself because its week key no longer
	# matches. Run relics are never saved, so nothing to wipe.
	var old_rivals: Dictionary = rival_state
	rival_state = RivalState.build(
		PrestigeGate.cycle_seed(prestige_seed_base(), cycle), {})
	# Friendships/nemesis reroll and shards clear; lifetime
	# record and rival farm stock accumulate (Micheal law).
	# The card says Lifetime, so the week keeps it.
	RivalState.carry_lifetime(rival_state, old_rivals)
	# Mirror until prestige: weekly reroll names no nemesis
	# before first prestige; after, weekly nemesis stands.
	if MirrorNemesis.mirror_active(prestige_tier()):
		RivalState.demote_nemesis(rival_state)
	# New week, new friend choice. Gift stock is saved, kept.
	weekly_friend = {}

## defer_reroll is the in-match form (round
## twenty-eight): shard wipe immediate, rival reroll
## persisted pending and flushed by the next
## non-deferred call (hub/farm/matches/boot), so a
## teammate never flips hostile under live bodies.
func apply_weekly_season(now: int = -1,
		defer_reroll: bool = false) -> bool:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var current := SeasonClock.progress_key(now)
	if season_week == "":
		season_week = current
		save_meta()
		return false
	if season_week == current:
		if rival_reroll_pending >= 0 and not defer_reroll:
			_reroll_rivals(rival_reroll_pending)
			rival_reroll_pending = -1
			save_meta()
			return true
		return false
	# Clock rollback must not re-fire the reset (shards wiped
	# and friendships rerolled on every forward/back toggle).
	var stored_cycle := int(season_week.trim_prefix("season_")) if season_week.begins_with("season_") and season_week.trim_prefix("season_").is_valid_int() else -1
	var cycle := SeasonClock.week_index(now)
	if stored_cycle >= 0 and cycle <= stored_cycle:
		return false
	shards = 0
	unbanked_shards = 0
	season_week = current
	if defer_reroll:
		rival_reroll_pending = cycle
		save_meta()
		return true
	_reroll_rivals(cycle)
	rival_reroll_pending = -1
	save_meta()
	return true

func _apply_weekly_season() -> void:
	apply_weekly_season()

## Prestige seed base: dispositions derive from
## (world_seed, prestige tier) through the one
## RivalFarms derivation, then the weekly cycle advances
## it. Tier 0 is the locked world seed itself, unchanged,
## so pre-prestige saves roll exactly as before; each
## prestige tier reseeds the split the week then walks.
## Before this, live code ignored prestige entirely and
## the prestige reroll existed only in the pure module.
func prestige_seed_base() -> int:
	return RivalFarms.effective_seed(world_seed, prestige_tier())

func ensure_rivals(roll: int = 0) -> void:
	if world_seed == 0:
		world_seed = roll if roll != 0 else maxi(1, randi())
	rival_state = RivalState.build(prestige_seed_base(), rival_state)
	if MirrorNemesis.mirror_active(prestige_tier()):
		RivalState.demote_nemesis(rival_state)
func rival(name: String) -> Dictionary:
	if rival_state.is_empty():
		ensure_rivals()
	return rival_state.get(name, {})

## Restores every field from a parsed save. Split out of load_meta so the
## migration can be tested without touching disk.
func apply_parsed(parsed_in: Dictionary, roll: int = 0) -> void:
	var parsed: Dictionary = DifficultyMigration.migrate(parsed_in)
	shards = clampi(_int(parsed.get("shards", 0), 0), 0, 999999999)
	kept_relic = SaveClean.scalar_dict(parsed.get("kept_relic", {}))
	kept_relics_by_class = {}
	var raw_kept: Variant = parsed.get("kept_relics_by_class", {})
	if raw_kept is Dictionary:
		for cid in raw_kept:
			# Known class + known relic only: an unknown
			# kept id stole a run slot granting nothing
			# and crashed forced swap/retain panels
			# (round nineteen).
			if str(cid) in ClassStats.CLASS_IDS and raw_kept[cid] is Dictionary and SaveClean.text(raw_kept[cid].get("id", ""), 64) in RelicSynergy.TAGS:
				kept_relics_by_class[str(cid)] = {"id": SaveClean.text(raw_kept[cid]["id"], 64),
					"level": SaveClean.clamped_int(raw_kept[cid].get("level", 1), 1, 5, 1)}
	relic_upgrade_week = SaveClean.text(parsed.get("relic_upgrade_week", ""), 32)
	drafted_relics = SaveClean.string_list(parsed.get("drafted_relics", []), RelicSynergy.TAGS.keys())
	class_relics = {}
	var raw_class_relics: Variant = parsed.get("class_relics", {})
	if raw_class_relics is Dictionary:
		for class_id in raw_class_relics:
			if str(class_id) not in ClassStats.CLASS_IDS:
				continue
			var ids: Array = SaveClean.string_list(
				raw_class_relics[class_id], RelicSynergy.TAGS.keys())
			class_relics[str(class_id)] = ids
	purge_removed_relics()
	unbanked_shards = clampi(_int(parsed.get("unbanked_shards", 0), 0), 0, 999999999)
	# Legacy unbanked pile migrates into shards at load:
	# earn-first used to zero it unpaid. Weekly check
	# runs after load, so a prior-week pile still wipes
	# with the reset instead of banking across it.
	if unbanked_shards > 0:
		shards = clampi(shards + unbanked_shards, 0, 999999999)
		unbanked_shards = 0
	season_week = _clean_season_week(parsed.get("season_week", ""), clampi(_int(parsed.get("season_start_unix", 0), 0), 0, int(Time.get_unix_time_from_system())))
	rival_reroll_pending = clampi(_int(parsed.get("rival_reroll_pending", -1), -1), -1, 100000)
	nemesis_reward_week = SaveClean.text(parsed.get("nemesis_reward_week", ""), 32)
	main_ability_mult = clampf(SaveClean.number(parsed.get("main_ability_mult", 1.0), 1.0), 1.0, 100.0)
	adorned_armor = []
	var raw_adorned: Variant = parsed.get("adorned_armor", [])
	if raw_adorned is Array:
		for id in raw_adorned:
			if typeof(id) == TYPE_STRING and id in ClassStats.CLASS_IDS \
					and id not in adorned_armor:
				adorned_armor.append(id)
	wolf_fur = maxi(0, _int(parsed.get("wolf_fur", 0), 0))
	legendary_gear = PermanentLegendary.clean(
		parsed.get("legendary_gear", {}))
	relic_affixes = {}
	var raw_affixes: Variant = parsed.get("relic_affixes", {})
	if raw_affixes is Dictionary:
		for cid in raw_affixes:
			if str(cid) in ClassStats.CLASS_IDS:
				relic_affixes[str(cid)] = GearAffixes.clean(
					raw_affixes[cid])
	earned_relic_affixes = {}
	var raw_earned: Variant = parsed.get(
		"earned_relic_affixes", {})
	if raw_earned is Dictionary:
		for cid in raw_earned:
			if str(cid) in ClassStats.CLASS_IDS \
					and raw_earned[cid] is Dictionary:
				var by_id := {}
				for rid in raw_earned[cid]:
					if str(rid) in RelicSynergy.TAGS:
						by_id[str(rid)] = GearAffixes.clean(
							raw_earned[cid][rid])
				earned_relic_affixes[str(cid)] = by_id
	gold = clampi(_int(parsed.get("gold", 0), 0), 0, 999999999)
	gems = clampi(_int(parsed.get("gems", 0), 0), 0, 999999999)
	premium_decorations = _premium_catalog.clean_decorations(
		parsed.get("premium_decorations", []))
	premium_decor_placements = _premium_catalog.clean_placements(
		parsed.get("premium_decor_placements", {}))
	premium_decor_locked = bool(parsed.get(
		"premium_decor_locked", true))
	ad_state = AdRewards.clean_state(parsed.get("ad_state", {}))
	# Future first-seen would hold the $0.99 starter
	# window open forever; clamp to load-now.
	starter_first_seen_unix = clampi(
		_int(parsed.get("starter_first_seen_unix", 0), 0),
		0, int(Time.get_unix_time_from_system()))
	if starter_first_seen_unix <= 0:
		starter_first_seen_unix = int(Time.get_unix_time_from_system())
	starter_pack_until = maxi(0, _int(parsed.get("starter_pack_until", 0), 0))
	# Lifetime revision: any legacy weekly purchase is owned
	# for life now, never taken away.
	starter_pack_owned = bool(parsed.get("starter_pack_owned", false)) \
		or starter_pack_until > 0
	remove_ads = bool(parsed.get("remove_ads", false))
	bundle_owned = bool(parsed.get("bundle_owned", false))
	var load_now := int(Time.get_unix_time_from_system())
	ad_boost_until = mini(maxi(0, _int(parsed.get("ad_boost_until", 0), 0)), load_now + 1800)
	ad_boost_cached_water = clampi(_int(parsed.get("ad_boost_cached_water", -1), -1), -1, 36)
	ad_fishing_until = mini(maxi(0, _int(parsed.get("ad_fishing_until", 0), 0)), load_now + 3600)
	food_stock = SaveClean.count_map(parsed.get("food_stock", {}))
	material_bank = {}
	var bank_in: Dictionary = SaveClean.count_map(
		parsed.get("material_bank", {}))
	for bank_id in bank_in:
		if bank_id in RunEconomy.material_tiers():
			material_bank[bank_id] = mini(
				int(bank_in[bank_id]), 9999)
	active_food = SaveClean.text(parsed.get("active_food", ""), 64)
	if active_food not in Foods.ORDER:
		# Unknown active meal paid affixes on an empty
		# base and stole the ad bank (round twenty-two).
		active_food = ""
	active_food_doubled = bool(parsed.get("active_food_doubled", false))
	meal_double_ready = bool(parsed.get("meal_double_ready", false))
	active_food_until = mini(maxi(0, _int(parsed.get("active_food_until", 0), 0)), load_now + Foods.AD_DURATION_SEC)
	active_food_death_only = false ## legacy: clock governs
	active_elixir_until = mini(maxi(0, _int(parsed.get("active_elixir_until", 0), 0)), load_now + Foods.ELIXIR_AD_DURATION_SEC)
	active_elixir_death_only = false ## legacy: clock governs
	elixir_double_ready = bool(parsed.get("elixir_double_ready", false))
	recipe_double_ready = bool(parsed.get("recipe_double_ready", false))
	endless_meal_capacity = bool(parsed.get("endless_meal_capacity", false))
	relic_mastery = {}
	var raw_mastery: Variant = parsed.get(
		"relic_mastery", {})
	if raw_mastery is Dictionary:
		for cid in raw_mastery:
			if str(cid) not in ClassStats.CLASS_IDS \
					or not raw_mastery[cid] is Dictionary:
				continue
			var by_id := {}
			for rid in raw_mastery[cid]:
				if str(rid) in RelicSynergy.TAGS:
					by_id[str(rid)] = \
						RelicMastery.clean_entry(
							raw_mastery[cid][rid])
			relic_mastery[str(cid)] = by_id
	vault_relics = []
	var raw_vault: Variant = parsed.get("vault_relics", [])
	if raw_vault is Array:
		for raw_entry in raw_vault:
			var clean_entry := \
				RelicMastery.clean_vault_entry(
					raw_entry, RelicSynergy.TAGS.keys(),
					ClassStats.CLASS_IDS)
			if not clean_entry.is_empty() \
					and str(clean_entry["uid"]) != "":
				vault_relics.append(clean_entry)
	mastery_seal_ready = bool(parsed.get(
		"mastery_seal_ready", false))
	mastery_xp_bank = clampi(_int(parsed.get(
		"mastery_xp_bank", 0), 0), 0, 999999999)
	last_mastery_settlement = []
	var raw_settlement: Variant = parsed.get(
		"last_mastery_settlement", [])
	if raw_settlement is Array:
		for line in raw_settlement.slice(0, 12):
			if line is String:
				last_mastery_settlement.append(
					str(line).substr(0, 160))
	traded_relics = []
	var raw_traded: Variant = parsed.get(
		"traded_relics", [])
	if raw_traded is Array:
		for raw_entry in raw_traded:
			var clean_entry := \
				RelicMastery.clean_vault_entry(
					raw_entry, RelicSynergy.TAGS.keys(),
					ClassStats.CLASS_IDS)
			if not clean_entry.is_empty():
				clean_entry["to"] = SaveClean.text(
					raw_entry.get("to", ""), 32)
				traded_relics.append(clean_entry)
	endless_relic_slot = bool(parsed.get("endless_relic_slot", false))
	endless_turrets_unlocked = bool(parsed.get("endless_turrets_unlocked", false))
	endless_fireworks_unlocked = bool(parsed.get("endless_fireworks_unlocked", false))
	endless_best_day = clampi(_int(parsed.get("endless_best_day", 0), 0), 0, 999999)
	endless_cosmetic_week = SaveClean.text(parsed.get("endless_cosmetic_week", ""), 32)
	brought_meals = []
	var raw_brought: Variant = parsed.get("brought_meals", [])
	if raw_brought is Array:
		for entry in raw_brought:
			if entry is Dictionary and brought_meals.size() < 2:
				brought_meals.append(entry)
	recipe_stock = SaveClean.count_map(parsed.get("recipe_stock", {}))
	active_recipe = SaveClean.text(parsed.get("active_recipe", ""), 64)
	if active_recipe not in FarmRecipes.ORDER:
		active_recipe = ""
	active_recipe_until = mini(maxi(0, _int(parsed.get("active_recipe_until", 0), 0)), load_now + 16200)
	active_recipe_synergy = bool(parsed.get("active_recipe_synergy", false))
	active_food_rarity = SaveClean.text(parsed.get("active_food_rarity", "grey"), 32)
	active_food_affixes = FarmRecipes.clean_affixes(parsed.get("active_food_affixes", []), active_food_rarity)
	active_elixir_rarity = SaveClean.text(parsed.get("active_elixir_rarity", "grey"), 32)
	active_elixir_affixes = FarmRecipes.clean_affixes(parsed.get("active_elixir_affixes", []), active_elixir_rarity)
	active_recipe_rarity = SaveClean.text(parsed.get("active_recipe_rarity", "grey"), 32)
	active_recipe_affixes = FarmRecipes.clean_affixes(parsed.get("active_recipe_affixes", []), active_recipe_rarity)
	food_items = _load_items(parsed, "food_items", "tier", food_stock, Foods.ORDER)
	recipe_items = _load_items(parsed, "recipe_items", "id", recipe_stock, FarmRecipes.ORDER)
	potion_items = _load_items(parsed, "potion_items", "id", {"battle_elixir": SaveClean.clamped_int(parsed.get("potions", 0), 0, 999)}, ["battle_elixir"])
	loadout_potion_items = _load_items(parsed, "loadout_potion_items", "id", {}, ["battle_elixir"])
	_sync_consumable_counts()
	endless_food_bonus = bool(parsed.get("endless_food_bonus", false))
	run_endless = bool(parsed.get("run_endless", false))
	death_return = bool(parsed.get("death_return", false))
	nightmare_endless_days_total = clampi(_int(parsed.get("nightmare_endless_days_total", 0), 0), 0, 999999)
	endless_prize_pending = bool(parsed.get("endless_prize_pending", false))
	runs = maxi(0, _int(parsed.get("runs", 0), 0))
	prestige_start_armed = bool(parsed.get("prestige_start_armed", true))
	best_act = clampi(_int(parsed.get("best_act", 0), 0), 0, 5)
	unlocks = []
	var raw_unlocks: Variant = parsed.get("unlocks", [])
	if raw_unlocks is Array:
		for id in raw_unlocks:
			if typeof(id) == TYPE_STRING and (UNLOCKS.has(id) or id in ["class_starfall", "starfall"]) \
					and id not in unlocks:
				unlocks.append(id)
	last_class = str(parsed.get("last_class", "shield"))
	# Legit vessels have nested sections: normalize
	# through the creator seam, never scalar-flatten.
	# Empty stays empty (guest), junk becomes buildable.
	var raw_vessel: Variant = parsed.get("vessel_data", {})
	vessel_data = Vessel.vessel_of(raw_vessel) \
		if raw_vessel is Dictionary \
		and not (raw_vessel as Dictionary).is_empty() else {}
	farm_name = clean_farm_name(parsed.get("farm_name", ""))
	farm_spawn = clean_farm_spawn(parsed.get("farm_spawn", {}))
	migrate_legacy_relics(last_class)
	difficulty = clampi(_int(parsed.get("difficulty", 0), 0), 0, 3)
	victories = maxi(0, _int(parsed.get("victories", 0), 0))
	# Dict shape {difficulty: wins}; an array shape from the
	# prestige record is accepted and converted, anything
	# else cleans to empty instead of crashing the hub loop
	# that iterates keys and int()s them.
	victories_by_difficulty = {}
	var raw_wins: Variant = parsed.get("victories_by_difficulty", {})
	if raw_wins is Dictionary:
		for key in raw_wins:
			var d := _int(key, -1) if typeof(key) != TYPE_STRING \
				else int(key) if str(key).is_valid_int() else -1
			if d >= 0 and d < 4:
				victories_by_difficulty[str(d)] = maxi(0,
					_int(raw_wins[key], 0))
	elif raw_wins is Array:
		for d in mini(4, raw_wins.size()):
			victories_by_difficulty[str(d)] = maxi(0,
				_int(raw_wins[d], 0))
	classes_won = []
	var raw_won: Variant = parsed.get("classes_won", [])
	if raw_won is Array:
		for id in raw_won:
			if typeof(id) == TYPE_STRING and id in ClassStats.CLASS_IDS \
					and id not in classes_won:
				classes_won.append(id)
	season_progress = SaveClean.scalar_dict(
		parsed.get("season_progress", {}))
	# Future epoch poisons SeasonClock/farm game time.
	season_start_unix = clampi(
		_int(parsed.get("season_start_unix", 0), 0),
		0, load_now)
	mage_victory = bool(parsed.get("mage_victory", false))
	nightmare_act3_clear = bool(parsed.get("nightmare_act3_clear", false))
	nightmare_nemesis_wins = maxi(0,
		_int(parsed.get("nightmare_nemesis_wins", 0), 0))
	## Legacy saves predate gates: whatever tier was selected stays
	## unlocked. New progress raises the ceiling from there.
	difficulty_unlocked_max = 0 # recomputed from wins, no legacy carry
	_refresh_difficulty_ceiling()
	# Selected difficulty is preserved at load (legacy
	# law); the run start clamps it to the win ceiling
	# so a tampered tier never pays (round 27).
	farm_herbs = maxi(0, _int(parsed.get("farm_herbs", 0), 0))
	crop_stock = SaveClean.count_map(
		parsed.get("crop_stock", {}),
		CropProgression.crop_kinds() + ["berry", "spice",
			"mushroom",
			"ironwood_seed", "heartwood_seed",
			"grilled_fish_grey", "grilled_fish_green",
			"grilled_fish_blue"])
	# Legacy doubled herb: harvest credited both
	# homes. Fold the crop copy into farm_herbs so
	# the displayed wallet survives, single home
	# from here (round twenty-three).
	if int(crop_stock.get("herb", 0)) > 0:
		farm_herbs += int(crop_stock["herb"])
		crop_stock.erase("herb")
	_sync_consumable_counts()
	fish_stock = _clean_stock(parsed.get("fish_stock", null), SaveClean.clamped_int(parsed.get("fish", 0), 0, 999999))
	fish_casts = maxi(0, _int(parsed.get("fish_casts", 0), 0))
	meals = maxi(0, _int(parsed.get("meals", 0), 0))
	# Legacy grilled dinners (pre round sixty-three
	# chain) lived in meals; the oven gate spends
	# crop_stock grilled grey. Fold to one home so
	# owned grilled fish can make a Basic Meal
	# (Micheal 2026-12-21 07:36).
	if meals > 0:
		crop_stock["grilled_fish_grey"] = int(
			crop_stock.get("grilled_fish_grey", 0)) + meals
		meals = 0
	furnace = bool(parsed.get("furnace", false))
	# Round 142: pre-toggle saves migrate open once;
	# shop_v 2 saves carry their triggered state exact,
	# so a new save stays removed until unlocked.
	shop_v = 2
	shop_unlocked = bool(parsed.get("shop_unlocked", true)) \
		if _int(parsed.get("shop_v", 0), 0) >= 2 else true
	loadout = SaveClean.string_list(parsed.get("loadout", []), ["potion", "meal"], 3)
	farm_timestamp = clampi(_int(parsed.get("farm_timestamp", 0), 0), 0, 9999999999)
	farm_carry_sec = maxi(0, _int(parsed.get("farm_carry_sec", 0), 0))
	farm_plots = SaveClean.plots(parsed.get("farm_plots", []), MAX_PLOTS)
	plot_count = clampi(_int(parsed.get("plot_count", START_PLOTS), START_PLOTS), START_PLOTS, MAX_PLOTS) ## migrate owned count, cap 16
	gift_field_v = 3
	# Absent gift_field_v means a pre-v3 save: migrate
	# (gift locked, one plot), never default to current.
	gift_field_unlocked = bool(parsed.get("gift_field_unlocked", false)) \
		if _int(parsed.get("gift_field_v", 0), 0) >= 3 else false
	if _int(parsed.get("gift_field_v", 0), 0) < 3:
		plot_count = START_PLOTS
		farm_plots = farm_plots.slice(0, START_PLOTS)
	if farm_plots.size() > plot_count:
		farm_plots = farm_plots.slice(0, plot_count)
	bait = maxi(_int(parsed.get("bait", 0), 0), 0)
	bait_stock = SaveClean.count_map(parsed.get("bait_stock", {}))
	companion_choice = SaveClean.text(parsed.get("companion_choice", "orby"), 32)
	if companion_choice not in ["orby", "pet", "sprite"]:
		companion_choice = "orby"
	selected_bait = SaveClean.text(parsed.get("selected_bait", "worm"), 32)
	if selected_bait not in ["worm", "bread", "glow_grub", "koi_lure"]:
		selected_bait = "worm"
	if bait_stock.is_empty() and bait > 0:
		bait_stock = {"worm": bait} ## seed once from legacy bait
	casts_since_koi = maxi(_int(parsed.get("casts_since_koi", 0), 0), 0)
	fish_log = _clean_fish_log(parsed.get("fish_log", {}))
	fishing_shop = _clean_fishing_shop(parsed.get("fishing_shop", {}))
	seeds = maxi(_int(parsed.get("seeds", 0), 0), 0)
	seed_stock = SaveClean.count_map(
		parsed.get("seed_stock", {}),
		CropProgression.crop_kinds())
	seed_affix_tier = SaveClean.int_map(
		parsed.get("seed_affix_tier", {}), 0, 10,
		CropProgression.crop_kinds())
	if seed_stock.is_empty() and seeds > 0:
		seed_stock = {"herb": seeds} ## legacy seeds become herb
	can_tier = clampi(_int(parsed.get("can_tier", 0), 0), 0, WATER_CAN_TIERS.size() - 1)
	has_home_pc = bool(parsed.get("has_home_pc", false))
	has_epic_hoe = bool(parsed.get("has_epic_hoe", false))
	hoe_tier = clampi(_int(parsed.get("hoe_tier", 0), 0), 0, 1)
	has_sprinkler = bool(parsed.get("has_sprinkler", false))
	# Future berry timers brick bushes forever; clamp
	# to load-now like every other clock.
	berry_picked = SaveClean.int_map(parsed.get("berry_picked", {}), 0, load_now)
	has_epic_rod = bool(parsed.get("has_epic_rod", false))
	has_heartwood_rod = bool(parsed.get("has_heartwood_rod", false))
	has_cook_set = bool(parsed.get("has_cook_set", false))
	has_radio = bool(parsed.get("has_radio", false))
	has_victrola = bool(parsed.get("has_victrola", false))
	fish_affixes = SaveClean.string_list(parsed.get("fish_affixes", []))
	owned_cartridges = SaveClean.string_list(
		parsed.get("owned_cartridges", []),
		PcTerminal.PLAYABLE + Cartridges.CATALOG.keys())
	cartridge_scores = CartScores.clean(parsed.get("cartridge_scores", {}))
	class_stats = ClassStats.clean(parsed.get("class_stats", {}))
	collected = MiniQuests.clean_collected(parsed.get("collected", {}))
	mini_quests_claimed = MiniQuests.clean_claimed(parsed.get("mini_quests_claimed", []))
	final_gift_claimed = bool(parsed.get("final_gift_claimed", false))
	last_scoreboard = _scoreboard_toolkit.clean(parsed.get("last_scoreboard", {}))
	water_can = clampi(_int(parsed.get("water_can", 0), 0), 0, water_can_capacity())
	embers = maxi(_int(parsed.get("embers", 0), 0), 0)
	fertilizer = maxi(_int(parsed.get("fertilizer", 0), 0), 0)
	season_accum = SaveClean.scalar_dict(parsed.get("season_accum", {}))
	mail = SaveClean.mail(parsed.get("mail", []), Mailbox.MAX_MAIL)
	grant_account_id = SaveClean.text(
		parsed.get("grant_account_id", "micheal-test"), 128)
	if grant_account_id == "":
		grant_account_id = "micheal-test"
	grant_seen_claim_ids = {}
	var raw_seen: Variant = parsed.get("grant_seen_claim_ids", {})
	if raw_seen is Dictionary:
		for cid in raw_seen:
			if grant_seen_claim_ids.size() >= 512:
				break
			var key := SaveClean.text(cid, 64)
			if key.length() == 32 \
					and key.is_valid_hex_number(false):
				grant_seen_claim_ids[key] = true
	grant_difficulty_max = clampi(
		_int(parsed.get("grant_difficulty_max", -1), -1), -1, 3)
	gift_stock = SaveClean.count_map(parsed.get("gift_stock", {}))
	# Prestige daily gift granted "gilded_heartseed"
	# for a stretch; catalog id is "heartseed", so the
	# mailed gift never showed or mailed. Migrate it,
	# drop unknown ids (round twenty-two).
	if gift_stock.has("gilded_heartseed"):
		gift_stock["heartseed"] = int(gift_stock.get(
			"heartseed", 0)) + int(gift_stock["gilded_heartseed"])
		gift_stock.erase("gilded_heartseed")
	for gift_id in gift_stock.keys():
		if str(gift_id) not in EndlessGifts.ORDER:
			gift_stock.erase(gift_id)
	weekly_friend = SaveClean.scalar_dict(parsed.get("weekly_friend", {}))
	meal_affix = SaveClean.text(parsed.get("meal_affix", ""), 64)
	farm_storage = _clean_storage(parsed.get("farm_storage", null))
	var raw_heirlooms: Variant = parsed.get("heirlooms", [])
	heirlooms = []
	if raw_heirlooms is Array:
		for id in raw_heirlooms:
			if str(id) in HEIRLOOMS and str(id) not in heirlooms:
				heirlooms.append(str(id))
	if last_class not in ["shield", "archer", "climber", "mage", "bomber", "monk", "healer", "starfall", "phantom"]:
		last_class = "shield"
	# Locked last_class auto-started free at boot
	# (round 27): ownership re-derives at load, free
	# classes and bundle Hyperion stand.
	var class_unlock := {"climber": "class_climber",
		"bomber": "class_bomber", "mage": "class_mage",
		"healer": "class_healer",
		"phantom": "class_phantom",
		"monk": "class_monk",
		"starfall": "class_starfall"}
	if class_unlock.has(last_class) \
			and str(class_unlock[last_class]) not in unlocks \
			and not (last_class == "starfall" \
				and ("starfall" in unlocks or bundle_owned
					or mage_victory)):
		last_class = "shield"
	world_seed = _int(parsed.get("world_seed", 0), 0)
	run_seed = maxi(0, _int(parsed.get("run_seed", 0), 0))
	trap_tier = clampi(_int(parsed.get("trap_tier", 0), 0), 0, 3)
	var raw_state: Variant = parsed.get("rival_state", null)
	rival_state = raw_state if raw_state is Dictionary else {}
	farm_wipe_v = _int(parsed.get("farm_wipe_v", 0), 0)
	if farm_wipe_v < 2:
		# Micheal 2026-12-16: wipe inventory and farm state once.
		# Fresh spawn has nothing. Runs, victories, gold kept.
		farm_wipe_v = 2
		seeds = 0
		seed_stock = {}
		bait = 0
		bait_stock = {}
		crop_stock = {}
		farm_herbs = 0
		fish_stock = {}
		meals = 0
		potions = 0
		farm_plots = []
		plot_count = START_PLOTS
		can_tier = 0
		hoe_tier = 0
		water_can = 0
		fertilizer = 0
	ensure_rivals(roll)

## Keeps only known species with a positive count. A save from before the
## fishing pass has an untyped "fish" count; those catches become chub.
## Pre-rename "minnow" stock folds into chub (Micheal 2026-12-20).
func _clean_stock(raw: Variant, legacy_count: int) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in raw:
			var n := SaveClean.clamped_int(raw[id], 0, 999999)
			var key := "chub" if str(id) == "minnow" else str(id)
			if (key in Fishing.ORDER or key in TIER4_FISH_IDS) and n > 0:
				out[key] = int(out.get(key, 0)) + n
		return out
	if legacy_count > 0:
		out["chub"] = legacy_count
	return out

## Season week key or empty: a far-future tampered key
## would freeze the weekly reset forever behind the
## rollback guard. Empty re-stamps to the current week
## on the next boundary check, wiping nothing.
static func _clean_season_week(raw: Variant,
		start_unix: int = 0) -> String:
	var key := SaveClean.text(raw, 32)
	if not key.begins_with("season_"):
		return ""
	var tail := key.trim_prefix("season_")
	if not tail.is_valid_int():
		return ""
	var cycle := int(tail)
	# Epoch-safe current (round twenty-eight): clean
	# runs before set_spring_start on a fresh process,
	# so week_index compared against weeks-since-1970
	# and season_500 froze the reset behind the
	# rollback guard. Current derives from the save's
	# own first-launch epoch; a future key clamps to
	# current (clock error, no wipe punishment, reset
	# resumes next boundary).
	if start_unix <= 0:
		return ""
	var current := int(floor(float(
		int(Time.get_unix_time_from_system())
		- start_unix) / float(SeasonClock.WEEK_SEC)))
	if cycle > current:
		return "season_%d" % current
	return key

## Fish log/shop fragments clean at load, not only when
## the pond/shop construct: wrong-typed bloat must not
## re-save untouched until then. Empty stays empty;
## the modules' own apply_parsed remains the authority
## on known ids when they construct.
static func _clean_fish_log(raw: Variant) -> Dictionary:
	if not raw is Dictionary or (raw as Dictionary).is_empty():
		return {}
	return {"version": SaveClean.clamped_int(
			raw.get("version", 1), 0, 999, 1),
		"counts": SaveClean.count_map(
			raw.get("counts", {}), Fishing.ORDER),
		"koi_tiers": SaveClean.count_map(
			raw.get("koi_tiers", {}))}

static func _clean_fishing_shop(raw: Variant) -> Dictionary:
	if not raw is Dictionary or (raw as Dictionary).is_empty():
		return {}
	return {"version": SaveClean.clamped_int(
			raw.get("version", 1), 0, 999, 1),
		"owned_rods": SaveClean.string_list(
			raw.get("owned_rods", []), [], 16),
		"equipped_rod": SaveClean.text(
			raw.get("equipped_rod", "twig"), 32),
		"equipped_bait": SaveClean.text(
			raw.get("equipped_bait", "worm"), 32),
		"bait_stock": SaveClean.count_map(
			raw.get("bait_stock", {}))}

## Farm name clean: trimmed, one line, capped; empty
## falls back to the default, never a blank panel.
static func clean_farm_name(raw: Variant) -> String:
	var n := (str(raw) if typeof(raw) == TYPE_STRING else "").strip_edges() \
		.replace("\n", " ").replace("\r", " ")
	while n.contains("  "):
		n = n.replace("  ", " ")
	if n.length() > 28:
		n = n.substr(0, 28).strip_edges()
	return n if n != "" else "Homestead Farm"

## Rename the farm and save at once; returns the name
## as stored so the panel shows truth.
## Farm spawn clean: finite numbers only, inside the
## farm rim, camera distance in the zoom contract.
static func clean_farm_spawn(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var out := {}
	for key in ["x", "z", "yaw", "dist"]:
		var v: Variant = raw.get(key, null)
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT] \
				or not is_finite(float(v)):
			return {}
		out[key] = float(v)
	out["x"] = clampf(out["x"], -39.0, 39.0)
	out["z"] = clampf(out["z"], -39.0, 39.0)
	out["yaw"] = wrapf(out["yaw"], -PI, PI)
	out["dist"] = clampf(out["dist"], 6.0, 30.0)
	return out

func set_farm_spawn(x: float, z: float, yaw: float,
		dist: float) -> void:
	farm_spawn = clean_farm_spawn(
		{"x": x, "z": z, "yaw": yaw, "dist": dist})

func set_farm_name(raw: String) -> String:
	farm_name = clean_farm_name(raw)
	save_meta()
	return farm_name

func wipe(roll: int = 0, persist: bool = true) -> void:
	# New Game clears relics for EVERY class (Micheal: new
	# game didn't remove relics). Legacy union and kept too.
	kept_relic = {}
	kept_relics_by_class = {}
	relic_upgrade_week = ""
	drafted_relics = []
	class_relics = {}
	earned_relic_affixes = {}
	relic_mastery = {}
	vault_relics = []
	mastery_seal_ready = false
	mastery_xp_bank = 0
	last_mastery_settlement = []
	traded_relics = []
	shards = 0
	unbanked_shards = 0
	season_week = ""
	rival_reroll_pending = -1
	nemesis_reward_week = ""
	main_ability_mult = 1.0
	vessel_data = {}
	farm_name = "Homestead Farm"
	farm_spawn = {}
	victories_by_difficulty = {}
	nightmare_nemesis_wins = 0
	classes_won = []
	owned_cartridges = []
	cartridge_scores = {}
	class_stats = {}
	collected = {}
	mini_quests_claimed = []
	final_gift_claimed = false
	last_scoreboard = {}
	embers = 0
	fertilizer = 0
	mail = []
	# Seen claim ledger and account survive New Game on
	# purpose: a burned claim id never refarms through a
	# wipe. The gate pass itself closes with the wipe.
	grant_difficulty_max = -1
	gift_stock = {}
	weekly_friend = {}
	season_progress = {}
	season_start_unix = 0
	fish_affixes = []
	farm_timestamp = 0
	farm_carry_sec = 0
	gold = 0
	gems = 0
	ad_state = {}
	ad_boost_until = 0
	ad_boost_cached_water = -1
	ad_fishing_until = 0
	food_stock = {}
	material_bank = {}
	food_items = []
	recipe_stock = {}
	recipe_items = []
	potion_items = []
	loadout_potion_items = []
	active_recipe = ""
	active_recipe_rarity = "grey"
	active_recipe_affixes = []
	active_food_rarity = "grey"
	active_food_affixes = []
	active_elixir_rarity = "grey"
	active_elixir_affixes = []
	active_recipe_until = 0
	active_recipe_synergy = false
	active_food = ""
	active_food_doubled = false
	meal_double_ready = false
	active_food_until = 0
	active_food_death_only = false
	active_elixir_until = 0
	active_elixir_death_only = false
	elixir_double_ready = false
	recipe_double_ready = false
	brought_meals = []
	endless_meal_capacity = false
	endless_relic_slot = false
	endless_turrets_unlocked = false
	endless_fireworks_unlocked = false
	endless_best_day = 0
	endless_cosmetic_week = ""
	endless_food_bonus = false
	nightmare_endless_days_total = 0
	endless_prize_pending = false
	# Diagnostic P1: wipe survivors. Day 1 means day 1: run
	# flags, last class, fish casts, gift field, seed affixes,
	# berry timers, season accumulation, farm hotbar all reset.
	# Real-money entitlements above survive by design.
	run_endless = false
	death_return = false
	last_class = "shield"
	fish_casts = 0
	adorned_armor = []
	wolf_fur = 0
	legendary_gear = {}
	relic_affixes = {}
	gift_field_unlocked = false
	seed_affix_tier = {}
	berry_picked = {}
	season_accum = {}
	runs = 0
	prestige_start_armed = true
	best_act = 0
	unlocks = []
	# Paid bundle entitlement survives New Game (title
	# promise): Hyperion ownership rides unlocks, so the
	# bundle grant re-lands after the wipe clears them.
	if bundle_owned:
		unlocks.append("class_starfall")
		unlocks.append("starfall")
	difficulty = 0
	victories = 0
	mage_victory = false
	nightmare_act3_clear = false
	difficulty_unlocked_max = 0
	# New game bag empty, period (Micheal 2026-12-20):
	# no starter herbs, berries, bait, or seeds in hand.
	farm_herbs = 0
	potions = 0
	fish_stock = {}
	bait = 0
	bait_stock = {}
	casts_since_koi = 0
	fish_log = {}
	fishing_shop = {}
	meals = 0
	furnace = false
	# Round 142: new game removes the shop and the
	# second fenced area until each is triggered.
	shop_unlocked = false
	shop_v = 2
	loadout = []
	meal_affix = ""
	world_seed = 0
	run_seed = 0
	trap_tier = 0
	rival_state = {}
	farm_storage = {}
	heirlooms = []
	plot_count = START_PLOTS
	farm_plots = []
	crop_stock = {}
	can_tier = 0
	hoe_tier = 0
	has_epic_hoe = false
	has_sprinkler = false
	has_epic_rod = false
	has_heartwood_rod = false
	has_cook_set = false
	has_radio = false
	has_victrola = false
	has_home_pc = false
	water_can = 0
	seeds = 0
	seed_stock = {}
	ensure_rivals(roll)
	_suppress_bak_rotation = true
	if persist:
		save_meta()

## Removed AND unknown ids purge together: a relic
## dropped in an update without a REMOVED_RELICS entry
## must not brick swap/retain or steal a kept slot.
## Known pool is RelicSynergy.TAGS, the 30-relic draft.
func purge_removed_relics() -> void:
	drafted_relics = drafted_relics.filter(func(id: Variant) -> bool:
		return str(id) in RelicSynergy.TAGS)
	for class_id in class_relics.keys():
		if str(class_id) not in ClassStats.CLASS_IDS:
			class_relics.erase(class_id)
			continue
		var cleaned: Array = (class_relics[class_id] as Array).filter(
			func(id: Variant) -> bool: return str(id) in RelicSynergy.TAGS)
		var deduped: Array = []
		for id in cleaned:
			if str(id) not in deduped:
				deduped.append(str(id))
		class_relics[class_id] = deduped.slice(
			0, OWNED_RELIC_CAP)
	if str(kept_relic.get("id", "")) not in RelicSynergy.TAGS:
		kept_relic = {}
	for cid in kept_relics_by_class.keys():
		if str(cid) not in ClassStats.CLASS_IDS or str(kept_relics_by_class[cid].get("id", "")) not in RelicSynergy.TAGS:
			kept_relics_by_class.erase(cid)

func relics_for_class(class_id: String) -> Array:
	purge_removed_relics()
	var ids: Array = class_relics.get(class_id, [])
	return ids.duplicate()

func all_relic_ids() -> Array:
	var out: Array = []
	for id in drafted_relics:
		if str(id) not in out: out.append(str(id))
	for class_id in class_relics:
		for id in class_relics[class_id]:
			if str(id) not in out: out.append(str(id))
	return out

## Legacy saves had one shared collection. Assign every unowned
## legacy relic to the last-played class, preserving all of them.
func migrate_legacy_relics(class_id: String) -> void:
	purge_removed_relics()
	if class_id == "": class_id = "shield"
	var assigned: Array = []
	for owner in class_relics:
		for id in class_relics[owner]:
			if str(id) not in assigned: assigned.append(str(id))
	var mine: Array = class_relics.get(class_id, []).duplicate()
	for id in drafted_relics:
		if str(id) not in assigned and str(id) not in mine:
			mine.append(str(id))
	var kept_id := str(kept_relic.get("id", ""))
	if kept_id != "" and kept_id not in assigned and kept_id not in mine:
		mine.append(kept_id)
	class_relics[class_id] = mine
	drafted_relics = all_relic_ids()
	# One kept prestige relic per character: legacy kept slot
	# lands on the last-played class; a class with an old
	# forever-collection and no kept relic keeps its first.
	# The old collection stays archived in class_relics, inactive.
	if kept_id != "" and not kept_relics_by_class.has(class_id):
		kept_relics_by_class[class_id] = {"id": kept_id,
			"level": 2 if bool(kept_relic.get("upgraded", false)) else 1}
		kept_relic = {} # legacy slot migrates once, never re-lands
	for owner in class_relics:
		var ids: Array = class_relics[owner]
		if not ids.is_empty() and not kept_relics_by_class.has(owner):
			kept_relics_by_class[owner] = {"id": str(ids[0]), "level": 1}

func record_class_relic(class_id: String, relic_id: String,
		affix: Dictionary = {}) -> bool:
	if relic_id not in RelicSynergy.TAGS:
		return false
	if class_id == "": class_id = "shield"
	var mine: Array = class_relics.get(class_id, []).duplicate()
	if relic_id not in mine:
		if mine.size() >= OWNED_RELIC_CAP:
			return false
		mine.append(relic_id)
	class_relics[class_id] = mine
	if relic_id not in drafted_relics: drafted_relics.append(relic_id)
	if not affix.is_empty():
		var by_id: Dictionary = earned_relic_affixes.get(
			class_id, {}).duplicate()
		by_id[relic_id] = GearAffixes.clean(affix)
		earned_relic_affixes[class_id] = by_id
		merge_mastery_affix(class_id, relic_id, affix)
	else:
		mastery_entry(class_id, relic_id)
	return true

## Swap/delete choice over five owned: old leaves the
## collection, new takes its slot. Affix follows new.
func replace_class_relic(class_id: String, old_id: String,
		new_id: String, affix: Dictionary = {}) -> bool:
	if new_id not in RelicSynergy.TAGS:
		return false
	if class_id == "": class_id = "shield"
	var mine: Array = class_relics.get(class_id, []).duplicate()
	var at := mine.find(old_id)
	if at < 0:
		return record_class_relic(class_id, new_id, affix)
	mine[at] = new_id
	class_relics[class_id] = mine
	if new_id not in drafted_relics:
		drafted_relics.append(new_id)
	var by_id: Dictionary = earned_relic_affixes.get(
		class_id, {}).duplicate()
	by_id.erase(old_id)
	var mastery_by_id: Dictionary = relic_mastery.get(
		class_id, {}).duplicate()
	mastery_by_id.erase(old_id)
	relic_mastery[class_id] = mastery_by_id
	if not affix.is_empty():
		by_id[new_id] = GearAffixes.clean(affix)
	earned_relic_affixes[class_id] = by_id
	if not affix.is_empty():
		merge_mastery_affix(class_id, new_id, affix)
	return true

func earned_affix_for(class_id: String,
		relic_id: String) -> Dictionary:
	var by_id: Dictionary = earned_relic_affixes.get(
		class_id, {})
	if by_id.has(relic_id):
		return GearAffixes.clean(by_id[relic_id])
	var kept := kept_relic_for(class_id)
	if str(kept.get("id", "")) == relic_id:
		return relic_affix_for(class_id)
	return {}

func kept_relic_for(class_id: String) -> Dictionary:
	purge_removed_relics()
	var entry: Variant = kept_relics_by_class.get(class_id, {})
	return (entry as Dictionary).duplicate() if entry is Dictionary else {}

## Act 4 victory prestige pick: one upgrade target for
## this character. Every earned relic is already kept;
## this choice never deletes the others.
func retain_relic(class_id: String, relic_id: String) -> Dictionary:
	if relic_id == "" or relic_id in REMOVED_RELICS:
		return {}
	var old := kept_relic_for(class_id)
	var level := int(old.get("level", 1)) if str(old.get("id", "")) == relic_id else 1
	kept_relics_by_class[class_id] = {"id": relic_id, "level": level}
	return kept_relic_for(class_id)

## One upgrade per week, one relic, one class. Returns the new
## level, or 0 when refused (no kept relic, level cap, or this
## week's upgrade already spent on any class).
func upgrade_kept_relic(class_id: String, week_key: String) -> int:
	var entry := kept_relic_for(class_id)
	if entry.is_empty() or week_key == "" or relic_upgrade_week == week_key:
		return 0
	var level := int(entry.get("level", 1))
	if level >= 5:
		return 0
	level += 1
	kept_relics_by_class[class_id] = {"id": str(entry["id"]), "level": level}
	var mastery := mastery_entry(class_id,
		str(entry["id"]))
	mastery["level"] = maxi(int(mastery["level"]), level)
	_store_mastery_entry(class_id, str(entry["id"]),
		mastery)
	relic_upgrade_week = week_key
	return level

func weekly_upgrade_available(week_key: String) -> bool:
	return week_key != "" and relic_upgrade_week != week_key

## Relic Mastery entry for one class relic, created
## from migration truth on first read: kept level and
## the single earned affix seed the climb, nothing
## earned is lost.
func mastery_entry(class_id: String,
		relic_id: String) -> Dictionary:
	if class_id == "": class_id = "shield"
	var by_id: Dictionary = relic_mastery.get(
		class_id, {})
	if by_id.has(relic_id):
		return RelicMastery.clean_entry(by_id[relic_id])
	var kept := kept_relic_for(class_id)
	var fallback_level := int(kept.get("level", 1)) \
		if str(kept.get("id", "")) == relic_id else 1
	var entry := RelicMastery.clean_entry({},
		earned_affix_for(class_id, relic_id),
		fallback_level)
	_store_mastery_entry(class_id, relic_id, entry)
	return entry

func _store_mastery_entry(class_id: String,
		relic_id: String, entry: Dictionary) -> void:
	var by_id: Dictionary = relic_mastery.get(
		class_id, {}).duplicate()
	by_id[relic_id] = RelicMastery.clean_entry(entry)
	relic_mastery[class_id] = by_id

func merge_mastery_affix(class_id: String,
		relic_id: String, affix: Dictionary) -> Dictionary:
	var entry := mastery_entry(class_id, relic_id)
	entry["affixes"] = RelicMastery.merge_affix(
		entry["affixes"], affix)
	# Banked XP may already cover the newly opened gate.
	entry = RelicMastery.apply_xp(entry, 0)
	_store_mastery_entry(class_id, relic_id, entry)
	return entry

func mastery_affixes(class_id: String,
		relic_id: String) -> Array:
	return mastery_entry(class_id, relic_id)["affixes"]

## Settle Endless overflow XP: bank plus remainder
## from last settle splits equally among the class
## relics eligible to level. Remainder banks again.
## Lines are the plain readout for morning/leave/death
## and the Shop workstation.
func settle_relic_xp(class_id: String,
		bank: int) -> Dictionary:
	if class_id == "": class_id = "shield"
	var total := maxi(0, bank) + mastery_xp_bank
	var ids := relics_for_class(class_id)
	var entries: Array = []
	for id in ids:
		entries.append(mastery_entry(class_id, str(id)))
	var split := RelicMastery.split(total, entries)
	var allocations: Array = split["allocations"]
	var lines: Array = []
	var leveled: Array = []
	for i in ids.size():
		var amount := int(allocations[i])
		if amount <= 0:
			continue
		var before := int(entries[i]["level"])
		var after := RelicMastery.apply_xp(
			entries[i], amount)
		_store_mastery_entry(class_id, str(ids[i]),
			after)
		var title := str(ids[i]).replace(
			"_", " ").capitalize()
		lines.append("%s +%d XP  %s" % [title, amount,
			RelicMastery.bar_text(after)])
		if int(after["level"]) > before:
			leveled.append(str(ids[i]))
	mastery_xp_bank = int(split["remainder"])
	if not lines.is_empty():
		last_mastery_settlement = lines
	save_meta()
	return {"lines": lines, "leveled": leveled,
		"remainder": mastery_xp_bank,
		"allocated": total - mastery_xp_bank}

## Endless nemesis kill grants the seal opportunity.
## The farm Shop completes the Own.
func grant_mastery_seal() -> bool:
	if mastery_seal_ready:
		return false
	mastery_seal_ready = true
	save_meta()
	return true

func _vault_index(uid: String) -> int:
	for i in vault_relics.size():
		if str(vault_relics[i].get("uid", "")) == uid:
			return i
	return -1

func _new_vault_uid(relic_id: String) -> String:
	var base := "%s_%d" % [relic_id,
		int(Time.get_unix_time_from_system())]
	var uid := base
	var n := 1
	while _vault_index(uid) >= 0:
		n += 1
		uid = "%s_%d" % [base, n]
	return uid

## Own a ready relic at the Shop: seal plus 100 gems,
## leaves the class five into the vault, origin
## stamped. Refusals name the exact reason and move
## nothing (ready-light law).
func seal_relic(class_id: String,
		relic_id: String) -> Dictionary:
	if class_id == "": class_id = "shield"
	if relic_id not in relics_for_class(class_id):
		return {"ok": false,
			"reason": "Not in this class collection."}
	var entry := mastery_entry(class_id, relic_id)
	if not RelicMastery.ready(entry):
		return {"ok": false, "reason":
			"Needs level 5 and all 3 affixes. %s"
			% RelicMastery.bar_text(entry)}
	if not mastery_seal_ready:
		return {"ok": false, "reason":
			"Needs an Endless nemesis seal."}
	if gems < RelicMastery.SEAL_GEM_COST:
		return {"ok": false, "reason":
			"Needs %d gems, you have %d." % [
				RelicMastery.SEAL_GEM_COST, gems]}
	gems -= RelicMastery.SEAL_GEM_COST
	mastery_seal_ready = false
	var mine: Array = class_relics.get(
		class_id, []).duplicate()
	mine.erase(relic_id)
	class_relics[class_id] = mine
	var by_id: Dictionary = relic_mastery.get(
		class_id, {}).duplicate()
	by_id.erase(relic_id)
	relic_mastery[class_id] = by_id
	var affix_by_id: Dictionary = \
		earned_relic_affixes.get(class_id, {}).duplicate()
	affix_by_id.erase(relic_id)
	earned_relic_affixes[class_id] = affix_by_id
	var kept := kept_relic_for(class_id)
	if str(kept.get("id", "")) == relic_id:
		kept_relics_by_class.erase(class_id)
	var vault_entry := {"uid": _new_vault_uid(relic_id),
		"id": relic_id, "level": int(entry["level"]),
		"affixes": entry["affixes"],
		"origin": class_id, "equipped": ""}
	vault_relics.append(vault_entry)
	save_meta()
	return {"ok": true, "entry": vault_entry}

func vault_equipped_for(class_id: String) -> Array:
	var out: Array = []
	for entry in vault_relics:
		if str(entry.get("equipped", "")) == class_id:
			out.append(entry)
	return out

## Equip an Owned relic on any class. Only one copy
## of a relic id equips at a time; equipping a copy
## unequips its twin.
func vault_equip(uid: String,
		class_id: String) -> Dictionary:
	var at := _vault_index(uid)
	if at < 0:
		return {"ok": false, "reason": "Not in vault."}
	if class_id not in ClassStats.CLASS_IDS:
		return {"ok": false, "reason": "Unknown class."}
	var id := str(vault_relics[at]["id"])
	for i in vault_relics.size():
		if str(vault_relics[i]["id"]) == id:
			vault_relics[i]["equipped"] = \
				class_id if i == at else ""
	save_meta()
	return {"ok": true}

func vault_unequip(uid: String) -> Dictionary:
	var at := _vault_index(uid)
	if at < 0:
		return {"ok": false, "reason": "Not in vault."}
	vault_relics[at]["equipped"] = ""
	save_meta()
	return {"ok": true}

## Transfer out of the vault intact. The returned
## entry is the whole relic: level, affixes, origin.
## Import is the receiving half; uid travels with it
## so a transfer never duplicates.
func export_vault_relic(uid: String) -> Dictionary:
	var at := _vault_index(uid)
	if at < 0:
		return {}
	var entry: Dictionary = vault_relics[at].duplicate(
		true)
	entry["equipped"] = ""
	vault_relics.remove_at(at)
	save_meta()
	return entry

func import_owned_relic(raw: Dictionary) -> Dictionary:
	var entry := RelicMastery.clean_vault_entry(raw,
		RelicSynergy.TAGS.keys(), ClassStats.CLASS_IDS)
	if entry.is_empty() or str(entry["uid"]) == "":
		return {"ok": false, "reason": "Bad relic."}
	if _vault_index(str(entry["uid"])) >= 0:
		return {"ok": false,
			"reason": "Already in vault."}
	entry["equipped"] = ""
	vault_relics.append(entry)
	save_meta()
	return {"ok": true, "entry": entry}

## Trade an Owned relic to a rival at the Shop. It
## leaves the vault for good, friendship pays, the
## transfer is logged intact. Nemesis refuses.
func trade_vault_relic(uid: String,
		rival_name: String) -> Dictionary:
	var at := _vault_index(uid)
	if at < 0:
		return {"ok": false, "reason": "Not in vault."}
	var rival: Variant = rival_state.get(rival_name)
	if not rival is Dictionary:
		return {"ok": false, "reason": "Unknown rival."}
	if str(rival.get("disposition", "")) == "nemesis":
		return {"ok": false,
			"reason": "The nemesis refuses gifts."}
	var entry := export_vault_relic(uid)
	var gain := RivalState.add_friendship(rival, 300)
	rival["gifts_received"] = int(
		rival.get("gifts_received", 0)) + 1
	rival_state[rival_name] = rival
	entry["to"] = rival_name
	traded_relics.append(entry)
	save_meta()
	return {"ok": true, "friendship_gain": gain,
		"entry": entry}

func to_dict() -> Dictionary:
	return {"kept_relic": kept_relic, "kept_relics_by_class": kept_relics_by_class, "relic_upgrade_week": relic_upgrade_week, "drafted_relics": drafted_relics, "class_relics": class_relics, "shards": shards, "unbanked_shards": unbanked_shards, "season_week": season_week, "rival_reroll_pending": rival_reroll_pending, "nemesis_reward_week": nemesis_reward_week, "main_ability_mult": main_ability_mult, "gold": gold, "gems": gems, "premium_decorations": premium_decorations, "premium_decor_placements": premium_decor_placements, "premium_decor_locked": premium_decor_locked, "ad_state": ad_state, "starter_first_seen_unix": starter_first_seen_unix, "starter_pack_until": starter_pack_until, "starter_pack_owned": starter_pack_owned, "remove_ads": remove_ads, "bundle_owned": bundle_owned, "ad_boost_until": ad_boost_until, "ad_boost_cached_water": ad_boost_cached_water, "ad_fishing_until": ad_fishing_until, "food_stock": food_stock, "material_bank": material_bank, "food_items": food_items, "active_food_rarity": active_food_rarity, "active_food_affixes": active_food_affixes, "potion_items": potion_items, "loadout_potion_items": loadout_potion_items, "active_elixir_rarity": active_elixir_rarity, "active_elixir_affixes": active_elixir_affixes, "active_food": active_food, "active_food_doubled": active_food_doubled, "meal_double_ready": meal_double_ready, "active_food_until": active_food_until, "active_food_death_only": active_food_death_only, "active_elixir_until": active_elixir_until, "active_elixir_death_only": active_elixir_death_only, "elixir_double_ready": elixir_double_ready, "recipe_double_ready": recipe_double_ready, "brought_meals": brought_meals, "endless_meal_capacity": endless_meal_capacity, "endless_relic_slot": endless_relic_slot, "endless_turrets_unlocked": endless_turrets_unlocked, "endless_fireworks_unlocked": endless_fireworks_unlocked, "endless_best_day": endless_best_day, "endless_cosmetic_week": endless_cosmetic_week, "recipe_stock": recipe_stock, "recipe_items": recipe_items, "active_recipe_rarity": active_recipe_rarity, "active_recipe_affixes": active_recipe_affixes, "active_recipe": active_recipe, "active_recipe_until": active_recipe_until, "active_recipe_synergy": active_recipe_synergy, "endless_food_bonus": endless_food_bonus, "run_endless": run_endless, "death_return": death_return, "nightmare_endless_days_total": nightmare_endless_days_total, "endless_prize_pending": endless_prize_pending, "runs": runs, "prestige_start_armed": prestige_start_armed, "best_act": best_act, "unlocks": unlocks, "last_class": last_class, "vessel_data": vessel_data, "farm_name": farm_name, "farm_spawn": farm_spawn, "difficulty": difficulty, "victories": victories, "victories_by_difficulty": victories_by_difficulty, "nightmare_nemesis_wins": nightmare_nemesis_wins, "classes_won": classes_won, "mage_victory": mage_victory, "nightmare_act3_clear": nightmare_act3_clear, "difficulty_unlocked_max": difficulty_unlocked_max, "difficulty_order_v2": true, "farm_herbs": farm_herbs, "crop_stock": crop_stock, "farm_wipe_v": farm_wipe_v, "potions": potions, "fish": fish_total(), "fish_stock": fish_stock, "fish_casts": fish_casts, "version": SAVE_VERSION, "meals": meals, "furnace": furnace, "shop_unlocked": shop_unlocked, "shop_v": shop_v, "loadout": loadout, "farm_timestamp": farm_timestamp, "farm_carry_sec": farm_carry_sec, "meal_affix": meal_affix, "world_seed": world_seed, "run_seed": run_seed, "trap_tier": trap_tier, "rival_state": rival_state, "farm_storage": farm_storage, "heirlooms": heirlooms, "adorned_armor": adorned_armor, "farm_plots": farm_plots, "plot_count": plot_count, "gift_field_unlocked": gift_field_unlocked, "gift_field_v": gift_field_v, "bait": bait, "bait_stock": bait_stock, "selected_bait": selected_bait, "companion_choice": companion_choice, "casts_since_koi": casts_since_koi, "fish_log": fish_log, "fishing_shop": fishing_shop, "seeds": seeds, "seed_stock": seed_stock, "seed_affix_tier": seed_affix_tier, "water_can": water_can, "can_tier": can_tier, "has_home_pc": has_home_pc, "has_epic_hoe": has_epic_hoe, "hoe_tier": hoe_tier, "has_sprinkler": has_sprinkler, "berry_picked": berry_picked, "has_epic_rod": has_epic_rod, "has_heartwood_rod": has_heartwood_rod, "has_cook_set": has_cook_set, "has_radio": has_radio, "has_victrola": has_victrola, "fish_affixes": fish_affixes, "owned_cartridges": owned_cartridges, "cartridge_scores": CartScores.serialize(cartridge_scores), "class_stats": class_stats, "collected": collected, "mini_quests_claimed": mini_quests_claimed, "final_gift_claimed": final_gift_claimed, "last_scoreboard": last_scoreboard, "embers": embers, "fertilizer": fertilizer, "season_accum": season_accum, "mail": mail, "grant_account_id": grant_account_id, "grant_seen_claim_ids": grant_seen_claim_ids, "grant_difficulty_max": grant_difficulty_max, "gift_stock": gift_stock, "weekly_friend": weekly_friend, "season_progress": season_progress, "season_start_unix": season_start_unix, "wolf_fur": wolf_fur, "legendary_gear": legendary_gear, "relic_affixes": relic_affixes, "earned_relic_affixes": earned_relic_affixes, "relic_mastery": relic_mastery, "vault_relics": vault_relics, "mastery_seal_ready": mastery_seal_ready, "mastery_xp_bank": mastery_xp_bank, "last_mastery_settlement": last_mastery_settlement, "traded_relics": traded_relics}
func save_meta(path: String = "") -> bool:
	if path == "": path = active_path()
	# Atomic via temp+rename (diagnostic: save was a torn
	# write waiting for a crash, atomic_json sat unused by
	# the one save that matters). .bak is previous-good,
	# not a same-data mirror (round 21): a parseable but
	# semantically bad save used to overwrite the last
	# good copy in the same call. Rotate the existing
	# versioned primary into .bak before writing; wipe
	# suppresses one rotation so New Game can never
	# resurrect through recovery.
	var data := to_dict()
	if _suppress_bak_rotation:
		_suppress_bak_rotation = false
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(
				ProjectSettings.globalize_path(path + ".bak"))
	elif FileAccess.file_exists(path):
		var old: Variant = _parse_quiet(
			FileAccess.get_file_as_string(path))
		if old is Dictionary \
				and _int(old.get("version", 0), 0) > 0:
			DirAccess.copy_absolute(
				ProjectSettings.globalize_path(path),
				ProjectSettings.globalize_path(path + ".bak"))
	if not AtomicJson.write(path, data):
		push_warning("save_meta: primary write failed")
		return false
	stats_dirty = false
	return true

func earn(amount: int, defer_reroll: bool = false) -> void:
	# Week boundary first: shards earned in the new week
	# are new-week shards, never wiped by the reset they
	# happened to trigger. In-match earn defers the
	# rival reroll (round twenty-eight).
	apply_weekly_season(-1, defer_reroll)
	shards = clampi(shards + maxi(0, amount), 0, 999999999)
	save_meta()

## Gold earnings halved (Micheal 2026-12-20): floor,
## min 1 on any positive earning, integers only.
## Exempt: ads (direct pay in claim_ad) and gold
## nodes (exempt flag from the node grant).
## Bank run materials home (Micheal 2026-12-22):
## act wins and home runs deposit, never auto-sell.
func bank_materials(haul: Dictionary) -> int:
	var tiers := RunEconomy.material_tiers()
	var banked := 0
	for id in haul:
		var count := int(haul[id])
		if count <= 0 or id not in tiers:
			continue
		material_bank[id] = mini(9999,
			int(material_bank.get(id, 0)) + count)
		banked += count
	return banked

## Manual sell at the farm shop: exact total,
## paid whole (the interface shows it first).
## Oversell refuses and moves nothing.
func sell_material(id: String, qty: int) -> int:
	var tiers := RunEconomy.material_tiers()
	if qty <= 0 or id not in tiers:
		return 0
	if int(material_bank.get(id, 0)) < qty:
		return 0
	material_bank[id] = int(material_bank[id]) - qty
	if int(material_bank[id]) <= 0:
		material_bank.erase(id)
	var paid := RunEconomy.gold_value(
		int(tiers[id])) * qty
	gold += paid
	return paid

static func halved_gold(amount: int) -> int:
	if amount <= 0:
		return 0
	return maxi(1, amount / 2)

func earn_gold(amount: int, exempt: bool = false) -> int:
	var paid: int = maxi(0, amount) if exempt else halved_gold(amount)
	gold = clampi(gold + paid, 0, 999999999)
	save_meta()
	return paid

func earn_gems(amount: int) -> void:
	gems = clampi(gems + maxi(0, amount), 0, 999999999)
	save_meta()

## Mini quest claim: the earn gate is the quota, met by
## playing; the click pays once. Refuses unknown, unmet,
## and already-claimed, paying nothing. Returns the reward
## paid, {} on refusal. Saved at once so a relaunch cannot
## claim twice.
func claim_mini_quest(id: String) -> Dictionary:
	var q := MiniQuests.quest(id)
	if q.is_empty() or not MiniQuests.claimable(
			collected, mini_quests_claimed, q):
		return {}
	mini_quests_claimed.append(id)
	_pay_quest_reward(q["reward"])
	save_meta()
	return (q["reward"] as Dictionary).duplicate()

## Final gift: every quota claimed first, once, unnamed.
func claim_final_gift() -> Dictionary:
	if final_gift_claimed \
			or not MiniQuests.all_claimed(mini_quests_claimed):
		return {}
	final_gift_claimed = true
	_pay_quest_reward(MiniQuests.FINAL_GIFT)
	save_meta()
	return MiniQuests.FINAL_GIFT.duplicate()

## Quest gold pays whole: the row displays this
## amount, so display and payout are one number
## (round one hundred twenty). Ordinary gold
## earnings still halve in earn_gold.
func _pay_quest_reward(reward: Dictionary) -> void:
	gold = clampi(gold + maxi(0, int(reward.get("gold", 0))), 0, 999999999)
	gems = clampi(gems + maxi(0, int(reward.get("gems", 0))), 0, 999999999)
	var shard_reward := maxi(0, int(reward.get("shards", 0)))
	if shard_reward > 0:
		# Week boundary first, same as earn(): new-week
		# shards are never wiped by the reset they trigger.
		apply_weekly_season()
		shards = clampi(shards + shard_reward, 0, 999999999)

func spend_gold(cost: int) -> bool:
	if cost < 0 or gold < cost:
		return false
	gold -= cost
	save_meta()
	return true

func spend_gems(cost: int) -> bool:
	if cost < 0 or gems < cost:
		return false
	gems -= cost
	save_meta()
	return true


func _load_items(parsed: Dictionary, field: String, id_key: String, counts: Dictionary, allowed: Array = []) -> Array:
	var out: Array = []
	var raw: Variant = parsed.get(field, null)
	if raw is Array:
		for value in raw:
			if out.size() >= 999:
				break
			var item := FarmRecipes.clean_item(value, id_key)
			# Unknown ids dropped: an unknown potion
			# counted as drinkable and paid a free
			# elixir forever (round twenty-two).
			if str(item.get(id_key, "")) != "" \
					and (allowed.is_empty()
					or str(item.get(id_key, "")) in allowed):
				out.append(item)
		return out
	# Legacy count expansion is capped per id and in
	# total: a tampered count must not materialize a
	# million item dicts at load and re-save them.
	for id in counts:
		if not allowed.is_empty() and str(id) not in allowed:
			continue
		var n := SaveClean.clamped_int(counts[id], 0, 999)
		for i in n:
			if out.size() >= 999:
				return out
			out.append({id_key: str(id), "rarity": "grey", "affixes": []})
	return out

func _sync_consumable_counts() -> void:
	food_stock = {}
	for item in food_items:
		food_stock[item["tier"]] = int(food_stock.get(item["tier"], 0)) + 1
	recipe_stock = {}
	for item in recipe_items:
		recipe_stock[item["id"]] = int(recipe_stock.get(item["id"], 0)) + 1
	potions = potion_items.size()

## Full at the 999 load cap: craft callers check
## BEFORE eating ingredients (round twenty-three;
## add_consumable refusing after the deduction
## paid full cost for zero items).
func consumable_full(kind: String) -> bool:
	var existing: Array = food_items if kind == "food" \
		else recipe_items if kind == "recipe" else potion_items
	return existing.size() >= 999

func add_consumable(kind: String, item_id: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	# Stock cap is load-enforced at 999; refuse past
	# it here so paid stock never silently truncates
	# on relaunch. Callers read {} as refused.
	var existing: Array = food_items if kind == "food" \
		else recipe_items if kind == "recipe" else potion_items
	if existing.size() >= 999:
		return {}
	var item := FarmRecipes.make_item("tier" if kind == "food" else "id", item_id, rng)
	if kind == "food": food_items.append(item)
	elif kind == "recipe": recipe_items.append(item)
	else: potion_items.append(item)
	_sync_consumable_counts()
	return item

## Take one consumable: best rarity by default, lowest
## when worst is set so the legendary can be saved.
func take_consumable(kind: String, item_id: String = "",
		worst: bool = false) -> Dictionary:
	var items: Array = food_items if kind == "food" else recipe_items if kind == "recipe" else potion_items
	var id_key := "tier" if kind == "food" else "id"
	var best := -1
	var best_rank := 99 if worst else -1
	for i in items.size():
		if item_id != "" and str(items[i].get(id_key, "")) != item_id:
			continue
		var rank := int(FarmRecipes.RARITIES.get(str(items[i].get("rarity", "grey")), 0))
		if (rank < best_rank) if worst else (rank > best_rank):
			best_rank = rank
			best = i
	if best < 0:
		return {}
	var item: Dictionary = items.pop_at(best)
	_sync_consumable_counts()
	return item

## Drink a battle elixir: starts (or refreshes, never stacks)
## the food-clock duration. Consumes a ready ad extension.
## Caller owns the potion count and saving.
func start_battle_elixir(now: int = -1) -> Dictionary:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var extended := elixir_double_ready
	active_elixir_death_only = false
	active_elixir_until = now + Foods.elixir_duration_sec(extended)
	elixir_double_ready = false
	return {"until": active_elixir_until,
		"death_only": false, "extended": extended,
		"duration_sec": Foods.elixir_duration_sec(extended)}

## Fishing meal active (Micheal 2026-12-20): recipe
## clock governs, persists death and closed time.
func fishing_meal_active(now: int = -1) -> bool:
	if active_recipe != "fishing_meal":
		return false
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	return now < active_recipe_until

func battle_elixir_active(now: int = -1) -> bool:
	if active_elixir_until <= 0:
		return false
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	return now < active_elixir_until

## Expiry or New Game wipe removes the elixir. Death,
## act changes, victory, extraction do not (2026-12-19).
func clear_battle_elixir() -> void:
	active_elixir_until = 0
	active_elixir_death_only = false
	active_elixir_rarity = "grey"
	active_elixir_affixes = []

## Rewarded ad claim through the one gate (docs/AD_REWARDS.md).
## Only an ad SDK rewarded callback may call this.
func claim_ad_reward(placement_id: String, context: String,
		impression_id: String,
		now_override: int = -1) -> Dictionary:
	if ad_state.is_empty():
		ad_state = AdRewards.new_state()
	var now := now_override if now_override >= 0 \
		else int(Time.get_unix_time_from_system())
	var day := Time.get_date_string_from_system() if now_override < 0 \
		else Time.get_date_string_from_unix_time(now)
	# Expired boost restores its cached can before a
	# new claim recaches; otherwise a boost claimed in
	# the hub confiscated the ancient cached count.
	if ad_boost_cached_water >= 0 and ad_boost_until <= now:
		water_can = clampi(ad_boost_cached_water, 0,
			water_can_capacity())
		ad_boost_cached_water = -1
		ad_boost_until = 0
	var result := AdRewards.claim(ad_state, placement_id, context,
		impression_id, now, day, reward_extras_active(now),
		remove_ads)
	if bool(result["ok"]):
		if str(result["currency"]) == "gems":
			gems = clampi(gems + maxi(0, int(result["amount"])), 0, 999999999)
		elif str(result["currency"]) == "meal_boost":
			# One reward, both clocks tripled: meal 60 min,
			# elixir 180, recipe meal/elixir its own x3.
			# Clocks tick closed and persist death. Whatever
			# is not active banks it for next eat/drink.
			if active_food != "" and active_food_until > now:
				active_food_until = now + Foods.AD_DURATION_SEC
				active_food_death_only = false
			else:
				meal_double_ready = true
			if active_recipe != "" and active_recipe_until > now:
				active_recipe_until = now + FarmRecipes.duration_sec(active_recipe_synergy, active_recipe) * 3
			else:
				recipe_double_ready = true
			if battle_elixir_active(now):
				active_elixir_until = now + Foods.ELIXIR_AD_DURATION_SEC
				active_elixir_death_only = false
			else:
				elixir_double_ready = true
		elif str(result["currency"]) == "fishing_boost":
			ad_fishing_until = mini(maxi(ad_fishing_until, now) + int(result["amount"]), now + 3600)
		elif str(result["currency"]) == "boost":
			# Cache the real water count like shards are cached:
			# can reads full for the boost, count restored after.
			if ad_boost_cached_water < 0:
				ad_boost_cached_water = water_can
			# Stacks like fishing (round 21): per-placement
			# cooldowns let farm+gemstore claim back to
			# back; resetting confiscated the overlap.
			ad_boost_until = mini(
				maxi(ad_boost_until, now)
					+ int(result["amount"]), now + 1800)
			water_can = water_can_capacity()
		else:
			gold = clampi(gold + maxi(0, int(result["amount"])), 0, 999999999)
		# Extras only with starter pack or Remove Ads; base
		# rewards pay zero here and the gate already decided.
		# Week boundary first: extras claimed in the new
		# week must not land on last week's pile and get
		# wiped by the next earn (round fifteen).
		if int(result.get("shards", 0)) > 0:
			apply_weekly_season(now)
		shards = clampi(shards + maxi(0, int(result.get("shards", 0))), 0, 999999999)
		gems = clampi(gems + maxi(0, int(result.get("premium_gems", 0))), 0, 999999999)
		save_meta()
	return result

## Endless reward (Micheal 2026-12-16): survive ten TOTAL days
## on Nightmare in endless, cumulative across runs. Unannounced
## easter egg: grants eating anytime silently, no toast, no
## achievement popup. They discover the meal buttons.
func record_endless_day_survived(endless: bool) -> bool:
	if not endless or DIFFICULTY_NAMES[difficulty] != "Nightmare":
		return false
	nightmare_endless_days_total += 1
	save_meta()
	if nightmare_endless_days_total >= 10:
		return grant_endless_food_bonus()
	return false

## Morning ladder grant (round eighty-eight). Main
## names the reward from the endless toolkit; meta
## owns the permanent flags and the weekly cosmetic.
## Returns a player-facing line, "" when already
## owned or the weekly cosmetic already paid.
func apply_endless_morning(reward: String, day: int) -> String:
	endless_best_day = maxi(endless_best_day, day)
	var line := ""
	match reward:
		"turrets":
			if not endless_turrets_unlocked:
				endless_turrets_unlocked = true
				line = "Day %d: three turrets now guard the shrine, every Endless run." % day
		"second_meal":
			if not endless_meal_capacity:
				endless_meal_capacity = true
				line = "Day %d: you can bring a second meal now." % day
		"fireworks":
			if not endless_fireworks_unlocked:
				endless_fireworks_unlocked = true
				line = "Day %d: shrine fireworks. Useless. Beautiful." % day
		"fifth_relic":
			if not endless_relic_slot:
				endless_relic_slot = true
				line = "Day %d: fifth relic slot, forever." % day
		"cosmetics":
			var week := week_key_now()
			if endless_cosmetic_week != week:
				endless_cosmetic_week = week
				for id in _premium_catalog.decor_order:
					if id not in premium_decorations:
						premium_decorations.append(id)
						line = "Day %d: %s for the farm." % [day, str(_premium_catalog.decorations[id]["title"])]
						break
				if line == "":
					wolf_fur += 2
					embers += 10
					line = "Day %d: 2 wolf fur and 10 embers." % day
	save_meta()
	return line

func grant_endless_food_bonus() -> bool:
	if endless_food_bonus:
		return false
	endless_food_bonus = true
	endless_prize_pending = true
	save_meta()
	return true

func ad_fishing_active() -> bool:
	return int(Time.get_unix_time_from_system()) < ad_fishing_until

func ad_boost_active() -> bool:
	return int(Time.get_unix_time_from_system()) < ad_boost_until

## Restore the cached water count once the boost lapses.
func ad_boost_tick() -> bool:
	if ad_boost_cached_water >= 0 and not ad_boost_active():
		water_can = clampi(ad_boost_cached_water, 0, water_can_capacity())
		ad_boost_cached_water = -1
		ad_boost_until = 0
		save_meta()
		return true
	return false

func ad_claims_left(placement_id: String) -> int:
	if ad_state.is_empty():
		ad_state = AdRewards.new_state()
	return AdRewards.claims_left(ad_state, placement_id,
		Time.get_date_string_from_system())

func ad_claimable(placement_id: String, now: int = -1) -> bool:
	if ad_state.is_empty():
		ad_state = AdRewards.new_state()
	var at := now if now >= 0 \
		else int(Time.get_unix_time_from_system())
	var day := Time.get_date_string_from_system() if now < 0 \
		else Time.get_date_string_from_unix_time(at)
	return AdRewards.claimable(ad_state, placement_id, at, day)

func ad_button_label(placement_id: String) -> String:
	if ad_state.is_empty():
		ad_state = AdRewards.new_state()
	var now := int(Time.get_unix_time_from_system())
	return AdRewards.button_label(ad_state, placement_id,
		Time.get_date_string_from_system(),
		reward_extras_active(now), remove_ads)

## Starter pack owned (lifetime), or Remove Ads owned.
func reward_extras_active(_now: int = -1) -> bool:
	return remove_ads or starter_pack_owned

## $0.99 during the player's first real-life week, $1.99 after.
func starter_pack_price_cents(now: int = -1) -> int:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	if starter_first_seen_unix <= 0 \
			or now - starter_first_seen_unix < STARTER_WEEK_SEC:
		return STARTER_FIRST_WEEK_CENTS
	return STARTER_LATER_CENTS

static func _price_text(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]

## Gem Store label: exact deal, plain price-rise warning, no
## urgency theatre. One-time purchase, extras for life.
func starter_pack_label(now: int = -1) -> String:
	if starter_pack_owned:
		return "🎁 Starter Pack owned · extras +5 ◆ +10 shards per reward, for life"
	var cents := starter_pack_price_cents(now)
	var warn := " · price becomes $1.99 after your first week" \
		if cents == STARTER_FIRST_WEEK_CENTS else ""
	return "🎁 Starter Pack %s one-time · extras +5 ◆ premium +10 shards on every reward, for life%s" % [
		_price_text(cents), warn]

func remove_ads_label() -> String:
	if remove_ads:
		return "🚫 Remove Ads owned for life · claim Rewards with no ads, extras included"
	return "🚫 Remove Ads %s one-time for life · claim Rewards with no ads, extras included, daily limits stay" % \
		_price_text(REMOVE_ADS_CENTS)

## Honest placeholder until Google Play billing is wired: a tap
## grants nothing and says so. Never a fake purchase.
func purchase_placeholder(product_id: String) -> Dictionary:
	return {"ok": false, "product": product_id,
		"reason": "Google Play billing is not wired yet. Nothing was charged, nothing granted."}

## Verified-purchase callbacks only. Starter pack is one-time,
## owned for life, never expires, never renews.
func apply_starter_pack_purchase(_now: int = -1) -> void:
	starter_pack_owned = true
	save_meta()

func apply_remove_ads_purchase() -> void:
	remove_ads = true
	save_meta()

func bundle_label() -> String:
	if bundle_owned:
		return "👑 Bundle owned · no ads, extras, Endless tier 2, Supply Cache tier 2"
	return "👑 Bundle %s tentative one-time · no ads + reward extras, +2000 shards, Hyperion, +500 ◆, best gift, nemesis threshold stopped, weekly friend unlock, soulshard purchases on Normal (difficulty never sold), Endless tier 2, Supply Cache tier 2 (+2 meat +3 herbs +2 wood +4 iron +5 mithril)" % _price_text(BUNDLE_CENTS)

## Verified callback only, idempotent: second call grants zero.
func apply_bundle_purchase() -> Dictionary:
	if bundle_owned:
		return {"ok": false, "reason": "already owned"}
	# Week boundary first: bundle shards are new-week
	# shards, never stacked on a stale pile (round 15).
	apply_weekly_season()
	bundle_owned = true
	starter_pack_owned = true
	remove_ads = true
	shards = clampi(shards + BUNDLE_SHARDS, 0, 999999999)
	gems = clampi(gems + BUNDLE_GEMS, 0, 999999999)
	if "class_starfall" not in unlocks:
		unlocks.append("class_starfall")
	if "starfall" not in unlocks:
		unlocks.append("starfall")
	# Random best gift: the best gift is Eclipse Keepsake (+3).
	gift_stock["eclipse_keepsake"] = int(gift_stock.get("eclipse_keepsake", 0)) + 1
	# Instant threshold stops nemesis: current nemesis steps
	# down to enemy, weekly friend choice unlocks now.
	ensure_rivals()
	for name in rival_state:
		if str(rival_state[name].get("disposition", "")) == "nemesis":
			rival_state[name]["disposition"] = "enemy"
	weekly_friend = {}
	save_meta()
	return {"ok": true, "shards": BUNDLE_SHARDS, "gems": BUNDLE_GEMS,
		"gift": "eclipse_keepsake"}

## Soulshard purchases buyable on Normal with the bundle:
## feat gates open for shard buys, difficulty never sold.
func soulshard_purchases_unlocked() -> bool:
	return bundle_owned

func endless_tier() -> int:
	return 2 if bundle_owned else (1 if endless_unlocked() else 0)

func has_unlock(id: String) -> bool:
	return id in unlocks

func buy_unlock(id: String,
		defer_reroll: bool = false) -> bool:
	apply_weekly_season(-1, defer_reroll)
	if has_unlock(id) or not UNLOCKS.has(id):
		return false
	if id == "class_monk" and not monk_gate_met() and not bundle_owned:
		return false
	# Feat tiers enforced here, not only by callers
	# (round 27): any future caller inherits the gate.
	var feat_tier := int(UNLOCKS[id].get("feat_tier", -1))
	if feat_tier >= 0 and not bundle_owned \
			and int(victories_by_difficulty.get(
				str(feat_tier), 0)) < 1:
		return false
	var cost := int(UNLOCKS[id]["cost"])
	if shards < cost:
		return false
	shards -= cost
	unlocks.append(id)
	save_meta()
	return true

## Delete one mail entry (Micheal 2026-12-21 05:37).
## Exact entry only, identity not equality, so two
## identical mails never eat each other. Caller saves.
func delete_mail(entry: Dictionary) -> bool:
	for i in mail.size():
		if is_same(mail[i], entry):
			mail.remove_at(i)
			return true
	return false

## Delete every read mail (Micheal 2026-12-21 05:37),
## except an unclaimed grant: opening it marks it read,
## and delete-all must never quietly burn unclaimed
## shards. Individual delete stays his explicit call.
## Returns how many went. Caller saves.
func delete_read_mail() -> int:
	var kept: Array = []
	var gone := 0
	for entry in mail:
		var unclaimed_grant: bool = entry is Dictionary \
			and str(entry.get("kind", "")) == "grant" \
			and not bool(entry.get("grant", {}).get(
				"claimed", false))
		if entry is Dictionary \
				and bool(entry.get("read", false)) \
				and not unclaimed_grant:
			gone += 1
		else:
			kept.append(entry)
	mail = kept
	return gone

## Import signed outside envelopes from the drop folders
## into the mailbox (round sixty-one). Returns how many
## landed; caller saves. Replay/forged/foreign skip silent.
func import_mail_grants(day: int, now: int = -1) -> int:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	return MailboxGrants.import_inbox(mail, grant_account_id,
		now, day, grant_seen_claim_ids)

## Claim one grant mail entry (round sixty-one). Positive
## currency pays, negative currency removes floored at
## zero, unlocks land in unlocks, difficulty_hell /
## difficulty_nightmare raise the gate-pass ceiling.
## Claim id burns in the seen ledger and the entry marks
## claimed, so a second claim pays nothing. Caller saves.
func claim_mail_grant(entry: Dictionary,
		now: int = -1) -> Dictionary:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var grant: Dictionary = entry.get("grant", {})
	if grant.is_empty():
		return {"ok": false, "reason": "no grant on this mail"}
	if bool(grant.get("claimed", false)):
		return {"ok": false, "reason": "already claimed"}
	if str(grant.get("account_id", "")) != grant_account_id:
		return {"ok": false, "reason": "grant bound to another account"}
	if now > int(grant.get("expires_at", 0)):
		return {"ok": false, "reason": "grant expired"}
	var cap_reason := MailboxGrants.validate_grants(
		grant.get("grants"))
	if cap_reason != "":
		return {"ok": false, "reason": cap_reason}
	# Week boundary first: granted shards are new-week
	# shards, never wiped by the next earn/spend check.
	apply_weekly_season(now)
	var applied: Array = []
	for g in grant.grants:
		var gid := str(g.id)
		if str(g.kind) == "currency":
			var amount := int(g.amount)
			match gid:
				"shards":
					shards = clampi(shards + amount, 0, 999999999)
				"gold":
					gold = clampi(gold + amount, 0, 999999999)
				"gems":
					gems = clampi(gems + amount, 0, 999999999)
				"embers":
					embers = clampi(embers + amount, 0, 999999999)
			applied.append("%s %s" % [
				MailboxGrants.fmt_amount(amount),
				gid.capitalize()])
		elif gid == "difficulty_hell":
			grant_difficulty_max = maxi(grant_difficulty_max, 2)
			applied.append("Hell unlocked")
		elif gid == "difficulty_nightmare":
			grant_difficulty_max = maxi(grant_difficulty_max, 3)
			applied.append("Nightmare unlocked")
		else:
			if gid not in unlocks:
				unlocks.append(gid)
			applied.append(gid.replace("_", " ").capitalize())
	grant["claimed"] = true
	entry["grant"] = grant
	entry["read"] = true
	grant_seen_claim_ids[str(grant.get("claim_id", ""))] = true
	return {"ok": true, "applied": applied,
		"text": ", ".join(applied)}

## Difficulty and late-gate rules. Pure reads off meta state so the
## settings panel, store, and tests all ask the same questions.
## best_act is act+1 at build time, so clearing Act 2 (entering
## Act 3) reads best_act >= 3 and clearing Act 3 reads >= 4.
const DIFFICULTY_NAMES := ["Normal", "Hard", "Hell", "Nightmare"]

## Difficulty down a level (Micheal 2026-12-19):
## Normal easier, Hell and Nightmare each down one
## old level, Hard stays. Rewards/roster/XP unchanged.
const ENEMY_HP_MULT := [0.85, 1.3, 1.3, 1.6]
const ENEMY_DAMAGE_MULT := [0.85, 1.2, 1.2, 1.4]

static func enemy_hp_mult(d: int) -> float:
	return ENEMY_HP_MULT[clampi(d, 0, 3)]

static func enemy_damage_mult(d: int) -> float:
	return ENEMY_DAMAGE_MULT[clampi(d, 0, 3)]

static func reward_mult(d: int) -> float:
	return 1.0 + clampi(d, 0, 3) * 0.75

func _progress_ceiling() -> int:
	# Beat previous difficulty to unlock next. Act progress alone
	# never unlocks. victories_by_difficulty keyed by tier index.
	var ceiling := 0
	for tier in 3:
		if int(victories_by_difficulty.get(str(tier), victories_by_difficulty.get(tier, 0))) >= 1:
			ceiling = tier + 1
		else:
			break
	# Signed gate-pass (mailbox grant) raises the ceiling
	# without faking victories or prestige.
	return maxi(ceiling, grant_difficulty_max)

func _refresh_difficulty_ceiling() -> void:
	difficulty_unlocked_max = _progress_ceiling()

func difficulty_unlocked(d: int) -> bool:
	_refresh_difficulty_ceiling()
	return clampi(d, 0, 3) <= difficulty_unlocked_max

func max_difficulty() -> int:
	_refresh_difficulty_ceiling()
	return difficulty_unlocked_max

## Cycles only through unlocked tiers; locked tiers are never
## selectable, and the gate text says what opens the next one.
func cycle_difficulty() -> int:
	difficulty = (difficulty + 1) % (max_difficulty() + 1)
	save_meta()
	return difficulty

func next_difficulty_gate_text() -> String:
	match max_difficulty():
		0:
			return "Hard unlocks: beat Normal."
		1:
			return "Hell unlocks: beat Hard."
		2:
			return "Nightmare unlocks: beat Hell."
	return "All difficulties unlocked."

## Prestige record in prestige.gd shape, whatever key type the
## save carried. First gate is the Nightmare nemesis kill.
func prestige_record() -> Dictionary:
	var wins := [0, 0, 0, 0]
	for tier in 4:
		wins[tier] = int(victories_by_difficulty.get(str(tier),
			victories_by_difficulty.get(tier, 0)))
	return {"victories": victories,
		"victories_by_difficulty": wins,
		"nightmare_nemesis_wins": nightmare_nemesis_wins,
		"classes_won": classes_won}

func prestige_tier() -> int:
	return Prestige.tier_of(prestige_record())

## Prestige perks, applied (SG8-09: perks_of had zero consumers,
## display only). Cumulative at the earned tier.
func prestige_perks() -> Dictionary:
	return Prestige.perks_of(prestige_tier())

## Run-start grant: starting bait/embers land in the real stocks
## once per run start. Returns what was granted ({} at tier 0).
func mark_run_ended() -> void:
	prestige_start_armed = true

func apply_prestige_start() -> Dictionary:
	if not prestige_start_armed:
		return {"bait": 0, "embers": 0}
	var perks := prestige_perks()
	var bait_n := int(perks.get("starting_bait", 0))
	var ember_n := int(perks.get("starting_embers", 0))
	if bait_n > 0:
		# Clamp to the pond cap and report the actual
		# grant: excess evaporated at first pond sync
		# while the return promised the full count.
		var worm_before := int(bait_stock.get("worm", 0))
		bait_stock["worm"] = mini(worm_before + bait_n, 999)
		bait_n = int(bait_stock["worm"]) - worm_before
		bait = int(bait_stock["worm"])
	if ember_n > 0:
		embers += ember_n
	if bait_n > 0 or ember_n > 0:
		prestige_start_armed = false
		save_meta()
	return {"bait": bait_n, "embers": ember_n}

## Daily mailbox gift roll (tier 3+), seeded by day so farm
## re-entry cannot reroll. Pure roll; farm enqueue is the latch.
func prestige_gift_roll(day: int) -> bool:
	var chance := float(prestige_perks().get("mailbox_gift_chance", 0.0))
	if chance <= 0.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("prestige_gift:%d:%d" % [world_seed, day])
	return rng.randf() < chance

## Endless lock (Micheal, 2026-12-18): locked before launch,
## unlocks when you first prestige. First prestige is the
## Nightmare nemesis kill, so Endless is the post-mastery
## farm where heart gifts drop.
func endless_unlocked() -> bool:
	# One truth: prestige tier itself (bundle bypass is the
	# named exception), never a looser gate record.
	return bundle_owned or prestige_tier() >= 1

func endless_lock_text() -> String:
	if prestige_tier() >= 1:
		return "Endless unlocked: first prestige earned."
	if bundle_owned:
		return "Endless unlocked: bundle."
	return "Endless unlocks at first prestige: beat the Nightmare Nemesis."

## Mail one heart gift from stock. Applies the legendary
## payout in the same breath when this gift maxes the
## weekly friend. Returns the outcome dict; saves on success.
func mail_gift(name: String, gift_id: String, day: int) -> Dictionary:
	# Boundary at press: a legendary granted on a stale
	# week then wiped by the farm tick could grant
	# twice in one calendar week (round nineteen).
	apply_weekly_season()
	if rival_state.is_empty():
		ensure_rivals()
	var outcome := EndlessGifts.mail_gift(gift_stock, rival_state,
		name, gift_id)
	if not bool(outcome.get("ok", false)):
		# Already-maxed refusal still claims a due
		# legendary: maxing first, choosing after
		# used to lose the week silently (round 23).
		outcome["legendary"] = _claim_legendary_if_due(day)
		if str(outcome["legendary"]) != "":
			save_meta()
		return outcome
	Mailbox.enqueue(mail, name, "gift_thanks", day,
		"The %s. You remembered. Hearts: %d/%d." % [
			EndlessGifts.title_of(gift_id),
			int(outcome["hearts"]), int(outcome["max_hearts"])])
	outcome["legendary"] = _claim_legendary_if_due(day)
	save_meta()
	return outcome

func choose_weekly_friend(name: String) -> Dictionary:
	apply_weekly_season()
	if rival_state.is_empty():
		ensure_rivals()
	var outcome := EndlessGifts.choose_weekly_friend(rival_state,
		weekly_friend, season_week, name)
	if bool(outcome.get("ok", false)):
		weekly_friend = outcome["weekly_friend"]
		# Hearts maxed before the pick: legendary
		# fires on choose, not only on a later
		# successful mail that can never happen.
		outcome["legendary"] = _claim_legendary_if_due(
			int(Time.get_unix_time_from_system() / 7200))
		save_meta()
	return outcome

## Daily favor stock in hand for one ask kind. Fish
## counts cookable fish only: koi are embers and a
## trophy, never favor goods (take_fish law).
func favor_have(kind: String) -> int:
	match kind:
		"herbs":
			return farm_herbs
		"berries":
			return int(crop_stock.get("berry", 0))
		"fish":
			return cookable_fish_total(0)
	return 0

func favor_preview(name: String, day: int) -> Dictionary:
	apply_weekly_season()
	if rival_state.is_empty():
		ensure_rivals()
	var ask := RivalFavor.ask_for_day(day)
	return RivalFavor.preview(weekly_friend, season_week,
		name, rival_state.get(name, {}), day,
		favor_have(str(ask["kind"])))

## Daily favor on the weekly friend's card (round one
## hundred eleven): spend the ask, +1 heart, +5 gems,
## seventh favor of the week +25 bonus. Refusals spend
## nothing. A favor that maxes hearts claims the
## legendary in the same breath, like a heart gift.
func complete_daily_favor(name: String, day: int) -> Dictionary:
	var preview := favor_preview(name, day)
	if not bool(preview.get("ok", false)):
		return preview
	var ask: Dictionary = preview["ask"]
	var need := int(ask["need"])
	match str(ask["kind"]):
		"herbs":
			farm_herbs -= need
		"berries":
			crop_stock["berry"] = int(
				crop_stock.get("berry", 0)) - need
		"fish":
			for _i in need:
				take_fish(0)
	earn_gems(int(preview["gems"]))
	var landed := RivalFavor.complete(weekly_friend,
		rival_state[name], day)
	var outcome := {"ok": true, "reason": "", "ask": ask,
		"gems": int(preview["gems"]),
		"bonus": int(preview["bonus"]),
		"count": int(landed["count"]),
		"hearts": int(landed["hearts"]),
		"max_hearts": int(landed["max_hearts"])}
	outcome["legendary"] = _claim_legendary_if_due(day)
	save_meta()
	return outcome

## Legendary gift when the weekly friend is maxed: next
## unowned epic, once per week, applied to real meta fields.
## Returns gift id granted or "".
func _claim_legendary_if_due(day: int) -> String:
	var due := EndlessGifts.legendary_due(weekly_friend,
		rival_state, season_week, to_dict())
	if due == "":
		return ""
	var name := str(weekly_friend["name"])
	if due == "gold":
		gold = clampi(gold + halved_gold(EndlessGifts.LEGENDARY_GOLD_FALLBACK), 0, 999999999)
	else:
		var entry: Dictionary = rival_state[name]
		var grant := GiftGrants.grant(to_dict(), due, entry)
		# Betrayals lower the friendship cap below the
		# grant gate: due can fire while grant refuses.
		# Never burn the week or mail a false gift on a
		# refused grant; claim only after it lands.
		if not bool(grant.get("granted", false)) \
				and not bool(grant.get("already_owned", false)):
			return ""
		for key in grant.get("set", {}):
			set(key, grant["set"][key])
	weekly_friend["legendary_claimed"] = true
	Mailbox.enqueue(mail, name, "legendary_gift", day,
		"Max hearts. This is yours now: %s." % EndlessGifts.legendary_title(due))
	return due

func record_act_clear(act_index: int, at_difficulty: int) -> void:
	if act_index == 2 and at_difficulty >= 3:  # Nightmare tier
		nightmare_act3_clear = true
	_refresh_difficulty_ceiling()
	save_meta()

func record_victory() -> void:
	victories += 1
	var diff_key := str(difficulty)
	victories_by_difficulty[diff_key] = int(victories_by_difficulty.get(diff_key, 0)) + 1
	_refresh_difficulty_ceiling()
	save_meta()

## Nemesis kill (Micheal 2026-12-21 13:30 EST): free loot
## on any difficulty; only the Nightmare kill counts,
## and it is the sole prestige divergence.
func record_nemesis_kill(at_difficulty: int) -> void:
	if at_difficulty >= 3:
		nightmare_nemesis_wins += 1
		save_meta()

## Monk is the late class: 300 shards is one good run, so the real
## gate is mastery. Clear Act 3 (reach the Apex) before the store
## will sell him.
## Wukong gate (Micheal 2026-12-19): beat Hell, price
## 2360. No Act 3 gate.
func monk_gate_met() -> bool:
	return int(victories_by_difficulty.get("2",
		victories_by_difficulty.get(2, 0))) >= 1

func fish_total() -> int:
	var n := 0
	for id in fish_stock:
		n += int(fish_stock[id])
	return n

## Cookable fish at or above a tier (round sixty-one):
## grey 0 chub/perch, mid 1 carp/eel, rare 2 catfish.
## Ember Koi never cooks at any tier; it is embers and
## a trophy. Higher fish makes lower food, lower fish
## never makes higher food.
func cookable_fish_total(min_tier: int = 0) -> int:
	return Foods.eligible_fish_count(fish_stock, min_tier)

const TIER4_FISH_IDS := ["nightmare_pike", "gloom_sturgeon"]
func add_fish(id: String) -> void:
	if id in Fishing.ORDER or id in TIER4_FISH_IDS:
		fish_stock[id] = int(fish_stock.get(id, 0)) + 1

## Takes one cookable fish at or above min_tier, lowest
## eligible tier first (pond order inside a tier), so a
## grey dinner spends perch before carp and a rare
## feast spends carp before catfish. Koi never spent.
func take_fish(min_tier: int = 0) -> String:
	for tier in range(min_tier, 3):
		for id in Fishing.ORDER + TIER4_FISH_IDS:
			if Foods.fish_tier_of(str(id)) != tier:
				continue
			if int(fish_stock.get(id, 0)) > 0:
				fish_stock[id] = int(fish_stock[id]) - 1
				if int(fish_stock[id]) == 0:
					fish_stock.erase(id)
				return id
	return ""

## Each cast draws from a seed derived from save state, so the same save
## and the same cast count always reproduce the same catch.
func next_cast_rng() -> RandomNumberGenerator:
	fish_casts += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = runs * 7919 + fish_casts * 104729
	return rng


## Only known weapon families with a positive count survive a save.
## Fists and claws are natural weapons; nobody brings those home.
func _clean_storage(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in raw:
			var n := SaveClean.clamped_int(raw[id], 0, 999999)
			if str(id) in HEIRLOOMS and n > 0:
				out[str(id)] = n
	return out

func storage_count(id: String) -> int:
	return int(farm_storage.get(id, 0))

func has_heirloom(id: String) -> bool:
	return id in heirlooms

## End of a run: weapons carried home stack in farm storage and a
## family reaching its need forges its heirloom, once. Death brings
## nothing home, same as the loadout rule. Returns the ids of
## heirlooms forged by this trip so the summary can name them.
func bring_home(weapon_ids: Array, victory: bool) -> Array:
	var forged: Array = []
	if not victory:
		return forged
	var counted := {}
	for id in weapon_ids:
		var key := str(id)
		if key not in HEIRLOOMS or counted.has(key):
			continue
		counted[key] = true
		farm_storage[key] = storage_count(key) + 1
		if storage_count(key) >= int(HEIRLOOMS[key]["need"]) and key not in heirlooms:
			heirlooms.append(key)
			forged.append(key)
	return forged


## Permanent legendary forge (Micheal 2026-12-19): Armory
## only, per owned class, fur/jewels/gold/shards. Caller
## passes owned class ids (archetype rows live in main).
## Refusal debits nothing; success debits once and saves.
func forge_legendary(class_id: String, slot: String,
		owned_classes: Array,
		rng: RandomNumberGenerator,
		defer_reroll: bool = false) -> Dictionary:
	# Week boundary first: stale shards are not forge
	# currency after the reset (round fifteen).
	apply_weekly_season(-1, defer_reroll)
	var wallet := {"wolf_fur": wolf_fur, "jewels": gems,
		"gold": gold, "shards": shards,
		"armory": has_unlock("armory"),
		"owned_classes": owned_classes,
		"forged": legendary_gear}
	var result := PermanentLegendary.forge(wallet, class_id,
		slot, rng)
	if not bool(result.get("ok", false)):
		return result
	var price: Dictionary = result["cost"]
	wolf_fur -= int(price["wolf_fur"])
	gems -= int(price["jewels"])
	gold -= int(price["gold"])
	shards -= int(price["shards"])
	if not legendary_gear.has(class_id):
		legendary_gear[class_id] = {}
	legendary_gear[class_id][slot] = result["piece"]
	save_meta()
	return result

func legendary_effects(class_id: String) -> Dictionary:
	return PermanentLegendary.class_effects(legendary_gear,
		class_id)

func relic_affix_for(class_id: String) -> Dictionary:
	return GearAffixes.clean(relic_affixes.get(class_id, {}))
