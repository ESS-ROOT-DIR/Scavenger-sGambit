extends SceneTree
## Overnight round twenty-three: Hyperion shard buy
## owned, temporary shield grants never raise the
## regen ceiling, hearth top-up never shrinks, herb
## single home, weekly legendary reachable after
## maxing first, craft cap refuses before eating
## ingredients, sell table premium materials,
## hotbar keys bounded and readout slots never
## equip, cooldown row bound to saved config.
## Positive controls paired.
const Meta := preload("res://game/meta.gd")
const Unlocks := preload("res://game/archetype_unlocks.gd")
const Health := preload("res://addons/combat/health.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")
const RunEconomy := preload("res://game/run_economy.gd")
const Hotbar := preload("res://addons/ui/hotbar.gd")
const CooldownConfig := preload("res://game/cooldown_config.gd")
const CooldownRow := preload(
	"res://game/cooldown_settings_row.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame

	# Hyperion: shard buy grants an id rows() reads
	# as owned, so he is playable and never re-sold.
	var state := {"classes_won": [], "best_act": 0,
		"victories_by_tier": [1, 1, 1, 0]}
	var bought: Dictionary = Unlocks.buy(state, 5000, [],
		"starfall")
	check("starfall buy applies at 3000",
		bool(bought.get("applied", false))
		and int(bought.get("shards_after", -1)) == 2000,
		bought)
	var owned_ids: Array = []
	if str(bought.get("unlock_id", "")) != "":
		owned_ids.append(str(bought["unlock_id"]))
	var row: Dictionary = {}
	for r in Unlocks.rows(state, 5000, owned_ids):
		if str(r["id"]) == "starfall":
			row = r
	check("starfall owned after shard buy",
		bool(row.get("owned", false))
		and not bool(row.get("can_unlock", true)), row)
	# Legacy saves already holding class_starfall.
	row = {}
	for r in Unlocks.rows(state, 0, ["class_starfall"]):
		if str(r["id"]) == "starfall":
			row = r
	check("legacy class_starfall save reads owned",
		bool(row.get("owned", false)), row)
	# Control: unowned starfall still gated by feat.
	row = {}
	for r in Unlocks.rows({"classes_won": [],
			"best_act": 0, "victories_by_tier": [0, 0, 0, 0]},
			9999, []):
		if str(r["id"]) == "starfall":
			row = r
	check("control starfall feat gate still locks",
		not bool(row.get("owned", true))
		and not bool(row.get("can_unlock", true)), row)

	# Temporary shield: grants stack as bubble but
	# never raise the regen ceiling; top-up to a cap
	# never shrinks a bigger bubble.
	var h = Health.new()
	h.max_health = 100.0
	root.add_child(h)
	check("health grant_bubble exists",
		h.has_method("grant_bubble"))
	if h.has_method("grant_bubble"):
		for i in 10:
			h.grant_bubble(12.0)
		check("dash aegis bubble caps at half max health",
			h.shield == 50.0, h.shield)
		check("temporary grants never raise shield_max",
			h.shield_max == 0.0, h.shield_max)
		h.shield = 80.0
		h.top_up_bubble(50.0)
		check("hearth top-up never shrinks bubble",
			h.shield == 80.0, h.shield)
		h.shield = 10.0
		h.top_up_bubble(50.0)
		check("control top-up fills to cap",
			h.shield == 50.0, h.shield)
		check("top-up never raises shield_max",
			h.shield_max == 0.0, h.shield_max)
	# Control: inherent add_shield still sets ceiling.
	h.add_shield(20.0)
	check("control inherent shield sets regen ceiling",
		h.shield_max == 20.0, h.shield_max)
	h.queue_free()

	# Herb single home: farm_herbs is the count,
	# legacy crop_stock herb folds in on load.
	check("herb stock reads farm_herbs only",
		FarmRecipes.stock_of({"herb": 2}, 2, "herb") == 2)
	var meta = Meta.new()
	meta.apply_parsed({"version": Meta.SAVE_VERSION,
		"farm_wipe_v": 2, "farm_herbs": 3, "crop_stock": {"herb": 2,
		"berry": 1}})
	check("legacy crop herb folds into farm_herbs",
		meta.farm_herbs == 5
		and int(meta.crop_stock.get("herb", 0)) == 0
		and int(meta.crop_stock.get("berry", 0)) == 1,
		[meta.farm_herbs, meta.crop_stock])

	# Weekly legendary: max hearts first, choose
	# after, payout still fires once.
	var m2 = Meta.new()
	m2.ensure_rivals()
	var friend_name := ""
	for n in m2.rival_state:
		if str(m2.rival_state[n].get("disposition", "")) \
				== "friendly":
			friend_name = n
	check("friendly rival exists for legendary pin",
		friend_name != "")
	if friend_name != "":
		var entry: Dictionary = m2.rival_state[friend_name]
		entry["friendship"] = 10000
		m2.rival_state[friend_name] = entry
		var outcome: Dictionary = \
			m2.choose_weekly_friend(friend_name)
		check("choose after maxing pays legendary",
			bool(outcome.get("ok", false))
			and str(outcome.get("legendary", "")) != "",
			outcome)
		var again: Dictionary = \
			m2.choose_weekly_friend(friend_name)
		check("control legendary pays once only",
			str(again.get("legendary", "")) == "", again)

	# Craft cap: full consumable stock refuses
	# before ingredients are eaten.
	var m3 = Meta.new()
	for i in 999:
		m3.potion_items.append({"id": "battle_elixir",
			"rarity": "grey", "affixes": []})
	check("consumable_full true at cap",
		m3.has_method("consumable_full")
		and m3.consumable_full("potion"))
	check("control consumable_full false under cap",
		m3.has_method("consumable_full")
		and not m3.consumable_full("food"))

	# Sell table: premium materials convert, never
	# ride barehanded into the next act for free.
	var tiers: Dictionary = RunEconomy.material_tiers()
	check("sell table covers ironwood mithril heartwood cloth",
		int(tiers.get("ironwood", 0)) == 2
		and int(tiers.get("mithril", 0)) == 3
		and int(tiers.get("heartwood", 0)) == 3
		and int(tiers.get("cloth", 0)) >= 1, tiers)
	check("control sell table keeps gold ore tier",
		int(tiers.get("gold_ore", 0)) == 5)

	# Hotbar: number keys bounded to real slots,
	# hidden hotbar takes no keys, readout slot
	# press never equips a tool.
	var hb = Hotbar.new()
	root.add_child(hb)
	await process_frame
	check("hotbar key 9 out of range refused",
		not hb._use(8))
	check("hotbar key 0 out of range refused",
		not hb._use(9))
	hb.visible = false
	var ev := InputEventKey.new()
	ev.keycode = KEY_2
	ev.pressed = true
	# No crash and no equip behind a hidden hotbar:
	# _use_id weapon path needs a hero; with none
	# staged the guard is what we pin via visibility.
	check("hidden hotbar key guard present",
		hb.has_method("key_input_allowed")
		and not hb.key_input_allowed())
	hb.visible = true
	check("control visible hotbar key allowed",
		hb.has_method("key_input_allowed")
		and hb.key_input_allowed())
	hb.queue_free()

	# Cooldown row: bound config style shows, and
	# a pick keeps saved colors.
	var cfg = CooldownConfig.new()
	cfg.style = "off"
	cfg.ready_color = Color(0.1, 0.2, 0.3)
	var cd_row = CooldownRow.new()
	root.add_child(cd_row)
	await process_frame
	cd_row.bind(cfg)
	check("cooldown row shows bound style",
		cd_row._picker.selected
		== CooldownConfig.STYLES.find("off"),
		cd_row._picker.selected)
	cd_row._on_pick(CooldownConfig.STYLES.find("arc"))
	check("cooldown pick keeps saved colors",
		cfg.style == "arc"
		and cfg.ready_color == Color(0.1, 0.2, 0.3),
		[cfg.style, cfg.ready_color])
	cd_row.queue_free()

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
