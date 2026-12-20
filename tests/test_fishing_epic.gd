extends SceneTree
## Epic rod + tier-4 fish pins, positive controls included.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_epic.gd

const Epic := preload("res://game/fishing_epic.gd")
const Session := preload("res://game/fishing_session.gd")
const Meta := preload("res://game/meta.gd")
const Market := preload("res://game/fish_market.gd")
const Gifts := preload("res://game/gift_grants.gd")
const FishLog := preload("res://game/fish_log.gd")
const Adapter := preload("res://game/fishing_pond_adapter.gd")
const GearMod := preload("res://game/fishing_gear.gd")
const Cooking := preload("res://game/fish_cooking.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## Reel sim mirroring session tension math at a rod speed.
func _sim_catch(speed: float, seed_value: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31
	var reel_seconds := minf(26.0 * rng.randf_range(0.7, 1.5), 30.0)
	var shore := 20.0
	var tension := 0.0
	var struggling := false
	var struggle_t := 0.0
	var next_struggle := rng.randf_range(2000.0, 4000.0)
	for i in 900:
		var step := 50.0
		struggle_t += step
		if struggling and struggle_t >= 800.0:
			struggling = false
			struggle_t = 0.0
			next_struggle = rng.randf_range(2000.0, 4000.0)
		elif not struggling and struggle_t >= next_struggle:
			struggling = true
			struggle_t = 0.0
		var holding := not struggling and tension < 85.0
		if holding:
			shore += step / 1000.0 * speed * speed * 80.0 / reel_seconds
			tension += step / 1000.0 * (155.0 if struggling else 23.0) \
				/ (speed * speed)
		else:
			shore -= step / 1000.0 * 3.9 * (2.3 if struggling else 1.0)
			tension = maxf(tension - step / 1000.0 * 14.0 * speed, 0.0)
		if tension >= 100.0 or shore <= 0.0:
			return false
		if shore >= 100.0:
			return true
	return false

func _init() -> void:
	# Ladder single-sourced: existing rows identical, epic appended.
	var ladder := Epic.rod_ladder()
	check("ladder keeps existing rods identical, epic on top",
		ladder.size() == 5
		and ladder["ironwood"] == GearMod.RODS["ironwood"]
		and int(ladder["epic"]["hook_bonus_ms"])
			> int(ladder["ironwood"]["hook_bonus_ms"])
		and int(ladder["epic"]["koi_tier_cap"]) == 3, ladder.keys())
	# Positive control: epic actually beats Reed/Ironwood wait+reel.
	check("positive control: epic bite wait beats ironwood and reed",
		Epic.bite_wait_mult("epic") < Epic.bite_wait_mult("ironwood")
		and Epic.bite_wait_mult("ironwood") < Epic.bite_wait_mult("reed"))
	check("positive control: epic reel speed beats ironwood and reed",
		Epic.reel_speed("epic") > Epic.reel_speed("ironwood")
		and Epic.reel_speed("ironwood") > Epic.reel_speed("reed"))
	# Positive control: best fish landable on epic, impossible twig.
	var epic_caught := 0
	var twig_caught := 0
	for seed_value in range(1, 51):
		if _sim_catch(Epic.reel_speed("epic"), seed_value):
			epic_caught += 1
		if _sim_catch(Epic.reel_speed("twig"), seed_value):
			twig_caught += 1
	check("positive control: best fish landable epic, impossible twig",
		epic_caught >= 45 and twig_caught == 0,
		[epic_caught, twig_caught])
	# Tier-4 rows resolve, unknown falls back plainly.
	check("tier-4 row resolves with epic rod and nightmare fish",
		Epic.tier_row(4)["rods"].is_empty()
		and Epic.tier_row(4)["fish_pool"].size() == 2
		and Epic.fish_tier("nightmare_pike") == 4
		and Epic.fish_tier("ember_koi") == 3)
	check("positive control: unknown tier and fish fall back plainly",
		bool(Epic.tier_row(99).get("fallback", false))
		and int(Epic.tier_row(99)["tier"]) == 0
		and Epic.fish_tier("ghost") == -1
		and Epic.species_row("ghost").is_empty())
	# Gift, not purchase: no price, re-grant no-op.
	var gifted := Epic.epic_gift_verdict(false)
	var regift := Epic.epic_gift_verdict(true)
	check("epic rod is gift only, no price, re-grant no-op",
		gifted.ok and gifted.gift_id == "epic_fishing_rod"
		and not regift.ok and regift.reason == "already_owned"
		and int(Epic.EPIC_ROD["cost_shards"]) == 0
		and bool(Epic.EPIC_ROD["gift_only"]), [gifted, regift])
	check("heartwood between shop and gift, super low drop",
		Epic.bite_wait_mult("heartwood") < Epic.bite_wait_mult("ironwood")
		and Epic.bite_wait_mult("heartwood") > Epic.bite_wait_mult("epic")
		and Epic.reel_speed("heartwood") > Epic.reel_speed("ironwood")
		and Epic.reel_speed("heartwood") < Epic.reel_speed("epic")
		and Epic.HEARTWOOD_DROP_CHANCE <= 0.01
		and Epic.heartwood_drop_roll(0.001, false).ok
		and not Epic.heartwood_drop_roll(0.5, false).ok
		and not Epic.heartwood_drop_roll(0.001, true).ok)
	check("pond selection epic>heartwood>shop, numbers move",
		Epic.best_rod(true, false, "ironwood") == "epic"
		and Epic.best_rod(false, true, "ironwood") == "heartwood"
		and Epic.best_rod(true, true, "ironwood") == "epic"
		and Epic.best_rod(false, false, "reed") == "reed"
		and Epic.best_rod(false, false, "junk") == "twig"
		and Epic.bite_wait_mult(Epic.best_rod(true, true, "twig"))
			< Epic.bite_wait_mult(Epic.best_rod(false, true, "twig"))
		and Epic.reel_speed(Epic.best_rod(false, true, "twig"))
			> Epic.reel_speed(Epic.best_rod(false, false, "ironwood")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var drops := 0
	for i in 200000:
		if Epic.heartwood_harvest("heartwood", rng.randf(), false).ok:
			drops += 1
	check("heartwood harvest only, owned suppresses, rate in band",
		Epic.heartwood_harvest("heartwood", 0.001, false).has_heartwood_rod
		and not Epic.heartwood_harvest("ironwood", 0.0, false).ok
		and not Epic.heartwood_harvest("tree", 0.0, false).ok
		and not Epic.heartwood_harvest("heartwood", 0.0, true).ok
		and Epic.heartwood_harvest("heartwood", 0.0, true).has_heartwood_rod
		and drops > 600 and drops < 1400, drops)
	var ally := {"disposition": "friendly", "friendship": 800}
	var granted := Epic.epic_gift_from(ally, false, {"gold": 0, "shards": 0})
	check("ally gift grants free, others refuse, re-grant no-op",
		granted.ok and granted.has_epic_rod
		and granted.gold_after == 0 and granted.shards_after == 0
		and not Epic.epic_gift_from({"disposition": "enemy", "friendship": 999}, false, {}).ok
		and not Epic.epic_gift_from({"disposition": "nemesis", "friendship": 999}, false, {}).ok
		and not Epic.epic_gift_from({"disposition": "neutral", "friendship": 999}, false, {}).ok
		and not Epic.epic_gift_from({"disposition": "friendly", "friendship": 799}, false, {}).ok
		and not Epic.epic_gift_from(ally, true, {}).ok
		and int(GearMod.RODS["ironwood"]["cost_shards"]) > 0)
	var meta = Meta.new()
	meta.apply_parsed({"has_epic_rod": true, "farm_wipe_v": 2})
	var saved: Dictionary = meta.to_dict()
	var meta2 = Meta.new()
	meta2.apply_parsed(saved)
	var state := Epic.clean_rod_state(
		{"has_epic_rod": true, "has_heartwood_rod": true})
	meta2.wipe(0, false)
	check("rods survive save/load+season, wipe clears, wiped refuses",
		meta.has_epic_rod and bool(saved.get("has_epic_rod", false))
		and meta2.has_epic_rod == false
		and Epic.season_reset_rod_state(state).has_epic_rod
		and Epic.season_reset_rod_state(state).has_heartwood_rod
		and not Epic.wiped_rod_state().has_epic_rod
		and Epic.best_rod(Epic.wiped_rod_state().has_epic_rod,
			Epic.wiped_rod_state().has_heartwood_rod, "twig") == "twig",
		[meta.has_epic_rod, saved.get("has_epic_rod")])
	check("tier4 gate heartwood+epic only, epic out-rates",
		not Epic.tier4_reachable("twig")
		and not Epic.tier4_reachable("reed")
		and not Epic.tier4_reachable("ironwood")
		and Epic.tier4_reachable("heartwood")
		and Epic.tier4_reachable("epic")
		and not Epic.tier4_roll("twig", 0.0).ok
		and Epic.tier4_roll("heartwood", 0.1).fish_id == "nightmare_pike"
		and Epic.tier4_roll("epic", 0.9).fish_id == "gloom_sturgeon"
		and Epic.tier4_rate("epic") > Epic.tier4_rate("heartwood")
		and Epic.tier4_rate("twig") == 0.0)
	check("sell prices tabled, tier4 priced, koi refuses",
		Market.sell_price("minnow") == 2
		and Market.sell_price("perch") == 2
		and Market.sell_price("carp") == 6
		and Market.sell_price("eel") == 6
		and Market.sell_price("catfish") == 10
		and Market.sell_price("ember_koi") == 0
		and Epic.tier4_sell_price("nightmare_pike") == 12
		and Epic.tier4_sell_price("gloom_sturgeon") == 14
		and Epic.tier4_sell_price("minnow") == 0
		and Market.unit_price("eel", -1) == Market.sell_price("eel"))
	var day := 20000
	var feat := Market.featured_species(day)
	var others_ok := true
	for fish_id in Market.sellable_species():
		if fish_id != feat and Market.unit_price(fish_id, day) \
				!= Market.sell_price(fish_id):
			others_ok = false
	var seen := {}
	for d in range(day, day + 60):
		seen[Market.featured_species(d)] = true
	check("featured x2 exact, others unchanged, rotates, no forge",
		Market.unit_price(feat, day) == Market.sell_price(feat) * 2
		and others_ok and seen.size() >= 3
		and not seen.has("ember_koi")
		and Market.unit_price("ember_koi", day) == 0,
		[feat, seen.keys()])
	var packet := Epic.epic_gift_from(
		{"disposition": "friendly", "friendship": 900}, false,
		{"gold": 500, "shards": 500})
	check("gift packet shape: grants free, enemy/nemesis refuse",
		packet.ok and packet.has_epic_rod
		and packet.gold_after == 500 and packet.shards_after == 500
		and not Gifts.can_grant({"disposition": "enemy",
			"friendship": 999}).ok
		and not Gifts.can_grant({"disposition": "nemesis",
			"friendship": 999}).ok
		and Gifts.can_grant({"disposition": "friendly",
			"friendship": 800}).ok)
	var m := {"has_epic_rod": false, "gold": 10, "shards": 10}
	var g1 := Gifts.grant(m, "epic_fishing_rod",
		{"disposition": "friendly", "friendship": 800})
	m.merge(g1.set, true)
	var g2 := Gifts.grant(m, "epic_fishing_rod",
		{"disposition": "friendly", "friendship": 900})
	var g3 := Gifts.grant({"has_epic_rod": false}, "epic_fishing_rod",
		{"disposition": "nemesis", "friendship": 9999})
	check("epic gift e2e: field live, grants free, nemesis never",
		str(Gifts.GIFTS.epic_fishing_rod.field) == "has_epic_rod"
		and g1.granted and m.has_epic_rod and m.gold == 10
		and m.shards == 10 and g2.already_owned
		and g2.set.is_empty() and not g3.granted
		and Epic.best_rod(m.has_epic_rod, false, "twig") == "epic")
	var hw_ladder := Epic.rod_ladder()
	var hw_drops := 0
	var hw_rng := RandomNumberGenerator.new()
	hw_rng.seed = 424242
	for i in 200000:
		if Epic.heartwood_harvest("heartwood", hw_rng.randf(), false).ok:
			hw_drops += 1
	check("heartwood truth: between shop and gift, seeded rate",
		hw_ladder.heartwood.hook_bonus_ms > hw_ladder.ironwood.hook_bonus_ms
		and hw_ladder.heartwood.hook_bonus_ms < hw_ladder.epic.hook_bonus_ms
		and Epic.reel_speed("heartwood") > Epic.reel_speed("ironwood")
		and Epic.reel_speed("heartwood") < Epic.reel_speed("epic")
		and Epic.bite_wait_mult("heartwood")
			< Epic.bite_wait_mult("ironwood")
		and Epic.bite_wait_mult("heartwood")
			> Epic.bite_wait_mult("epic")
		and hw_drops >= 600 and hw_drops <= 1400
		and not Epic.heartwood_harvest("heartwood", 0.0, true).ok,
		hw_drops)
	check("tier4 merged in meal/market, gate heartwood+epic",
		FishLog.meal_value("nightmare_pike") == 4
		and FishLog.meal_value("gloom_sturgeon") == 5
		and Market.sell_price("nightmare_pike") == 12
		and Market.sell_price("gloom_sturgeon") == 14
		and Epic.tier4_reachable("heartwood")
		and Epic.tier4_reachable("epic")
		and not Epic.tier4_reachable("ironwood"),
		[Market.sell_price("nightmare_pike")])
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("gift caller sole weekly legendary, farm loop gone, nemesis refuses",
		not farm_src.contains("_apply_friend_gifts")
		and FileAccess.get_file_as_string("res://game/meta.gd").contains("_claim_legendary_if_due")
		and not Gifts.grant({"has_epic_rod": false},
			"epic_fishing_rod",
			{"disposition": "nemesis", "friendship": 9999}).granted)
	var t4_rng := RandomNumberGenerator.new()
	t4_rng.seed = 777
	var hw_hits := 0
	var ep_hits := 0
	for i in 100000:
		if t4_rng.randf() < Adapter.TIER4_PLACEHOLDER_CHANCE.heartwood:
			hw_hits += 1
		if t4_rng.randf() < Adapter.TIER4_PLACEHOLDER_CHANCE.epic:
			ep_hits += 1
	check("tier4 rates 2/5 seeded, shop refuse, drop 0.5 flag",
		Adapter.TIER4_PLACEHOLDER_CHANCE.heartwood == 0.02
		and Adapter.TIER4_PLACEHOLDER_CHANCE.epic == 0.05
		and hw_hits >= 1500 and hw_hits <= 2500
		and ep_hits >= 4200 and ep_hits <= 5800
		and not Epic.tier4_roll("ironwood", 0.0).ok
		and Epic.HEARTWOOD_DROP_CHANCE == 0.005,
		[hw_hits, ep_hits])
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check("heartwood caller live: roll, grant once, save",
		main_src.contains('ResourceDrops.roll("heartwood"')
		and main_src.contains(
			'drop == "heartwood_pole" and not _meta.has_heartwood_rod')
		and main_src.contains("_meta.has_heartwood_rod = true"))
	var conv: Dictionary = FishLog.convert_stock(
		{"nightmare_pike": 2, "gloom_sturgeon": 1, "catfish": 1})
	check("tier4 meal merge: converts 4/5, no recipe buff double",
		int(conv.meals) == 2 * 4 + 5 + 3
		and not Cooking.recipe_ok("nightmare_pike")
		and not Cooking.recipe_ok("gloom_sturgeon")
		and Cooking.recipe_ok("catfish"),
		conv)
	check("owned re-roll suppressed, no junk bait entry",
		main_src.contains('elif drop != "" and drop != "heartwood_pole":')
		and not Epic.heartwood_harvest("heartwood", 0.0, true).ok
		and Epic.heartwood_harvest("heartwood", 0.0, false).ok)
	check("CAST SET REEL DRAG order in farm label machine",
		farm_src.contains('"sweeping":\n\t\t\t\treturn "SET"')
		and farm_src.contains(
			'return "REEL" if touch != null and touch.interact_held else "DRAG"')
		and farm_src.contains('if ctx == "dock":\n\t\treturn "CAST"'))
	var adapter_src := FileAccess.get_file_as_string(
		"res://game/fishing_pond_adapter.gd")
	check("rare_fish x2 rarity>=1 wired, farm feeds flag",
		adapter_src.contains(
			'if rare_fish and int(Fishing.FISH[fish_id]["rarity"]) >= 1:')
		and farm_src.contains("pond.rare_fish = bool("))
	var rare_hits := {"clear": 0, "storm": 0}
	for bait in ["worm", "crumb", "glow_grub"]:
		for mode in ["clear", "storm"]:
			var pick_rng := RandomNumberGenerator.new()
			pick_rng.seed = 99
			for i in 20000:
				var picked: String = GearMod.pick_fish(pick_rng, "day", "good", bait, 1.0,
					2.0 if mode == "storm" else 1.0)
				if picked in ["carp", "catfish", "ember_koi"]:
					rare_hits[mode] += 1
	check("rare shift every bait seeded, clear control lower",
		rare_hits.storm > rare_hits.clear * 13 / 10
		and adapter_src.contains("session.rare_mult = 2.0"),
		rare_hits)
	var m4 = Meta.new()
	m4.add_fish("nightmare_pike")
	m4.add_fish("catfish")
	check("tier4 catch stocks, take order, meal value path",
		int(m4.fish_stock.nightmare_pike) == 1
		and m4.take_fish() == "catfish"
		and m4.take_fish() == "nightmare_pike"
		and FishLog.meal_value("nightmare_pike") == 4)
	check("epic gift-only heartwood drop-only shop buy fails",
		Epic.rod_ladder().epic.gift_only
		and int(Epic.rod_ladder().epic.cost_shards) == 0
		and Epic.rod_ladder().heartwood.drop_only
		and not GearMod.RODS.has("epic")
		and not GearMod.RODS.has("heartwood")
		and GearMod.RODS.has("ironwood"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
