extends SceneTree
## Round sixty-one (Micheal 2026-12-21 05:01): "send me a
## mail that gives 20k shards and one that removes 10k."
## In-game mailbox claim half: signed grants positive and
## negative, claim payout floors at zero, claim id burned,
## honest adjustment text by default. Shard cap raised
## 5000 -> 20000 both sides so the 20k test mail is legal.
## Shipped test envelopes in data/mail_grants (export-
## excluded) import under the armed public key for the
## micheal-test account; private key lives outside repo.
const Grants := preload("res://game/mailbox_grants.gd")
const Meta := preload("res://game/meta.gd")
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
const SlopePlant := preload("res://addons/slope_plant/slope_plant.gd")
const Foods := preload("res://game/foods.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")
const Bait := preload("res://game/fishing_bait.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func sh(args: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute("python3", args, out, true)
	return {"code": code, "out": "".join(out)}
func fresh_meta(shards: int):
	var m = Meta.new()
	m.grant_account_id = "acct-micheal-test"
	m.season_week = m.week_key_now()
	m.shards = shards
	return m
func _init() -> void:
	var dir := "/tmp/sg_round61_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(dir)
	var server := ProjectSettings.globalize_path(
		"res://server/mailbox_grants/grant_server.py")
	var priv := dir + "/key.json"
	var pub := dir + "/pub.pem"
	var r := sh([server, "keygen", "--private", priv,
		"--public", pub])
	check("server keygen", r["code"] == 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "currency:shards:20000",
		"--days", "90", "--out", dir + "/plus.json"])
	check("server creates +20000 shards at raised cap",
		r["code"] == 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "currency:shards:-10000",
		"--days", "90", "--out", dir + "/minus.json"])
	check("server creates -10000 shards adjustment",
		r["code"] == 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "currency:shards:-20001",
		"--out", dir + "/over.json"])
	check("server refuses negative over cap magnitude",
		r["code"] != 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "currency:shards:0",
		"--out", dir + "/zero.json"])
	check("server refuses zero amount", r["code"] != 0, r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "unlock:class_mage:-1",
		"--out", dir + "/revoke.json"])
	check("server refuses negative unlock", r["code"] != 0,
		r["out"])
	r = sh([server, "create", "--private", priv,
		"--account", "acct-micheal-test",
		"--grant", "unlock:class_mage:1",
		"--grant", "unlock:difficulty_hell:1",
		"--days", "90", "--out", dir + "/unlock.json"])
	check("server creates unlock grant", r["code"] == 0, r["out"])

	var pem := FileAccess.get_file_as_string(pub)
	var now := int(Time.get_unix_time_from_system())
	var plus: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(dir + "/plus.json"))
	var minus: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(dir + "/minus.json"))
	var unlock_env: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(dir + "/unlock.json"))

	var meta = fresh_meta(500)
	var seen: Dictionary = meta.grant_seen_claim_ids
	var verdict: Dictionary = Grants.import_to_mail(meta.mail,
		plus, "acct-micheal-test", now, 42, seen, pem)
	check("game imports +20000 mail", verdict["ok"], verdict)
	check("positive body honest +20,000",
		meta.mail.size() == 1
		and str(meta.mail[0].body).find("+20,000") >= 0,
		meta.mail)
	verdict = Grants.import_to_mail(meta.mail, minus,
		"acct-micheal-test", now, 42, seen, pem)
	check("game imports -10000 mail", verdict["ok"], verdict)
	check("negative body honest adjustment removed",
		meta.mail.size() == 2
		and str(meta.mail[1].body).find("Adjustment") >= 0
		and str(meta.mail[1].body).find("10,000") >= 0
		and str(meta.mail[1].body).find("removed") >= 0,
		meta.mail)

	var outcome: Dictionary = meta.claim_mail_grant(meta.mail[0])
	check("claim +20000 pays shards", bool(outcome.get("ok", false))
		and meta.shards == 20500, outcome)
	outcome = meta.claim_mail_grant(meta.mail[0])
	check("second claim refused, id burned",
		not bool(outcome.get("ok", true))
		and meta.shards == 20500
		and bool(meta.mail[0].grant.claimed), outcome)
	outcome = meta.claim_mail_grant(meta.mail[1])
	check("claim -10000 removes shards",
		bool(outcome.get("ok", false))
		and meta.shards == 10500, outcome)

	var poor = fresh_meta(3000)
	var poor_seen := {}
	Grants.import_to_mail(poor.mail, minus,
		"acct-micheal-test", now, 42, poor_seen, pem)
	outcome = poor.claim_mail_grant(poor.mail[0])
	check("negative claim floors at zero",
		bool(outcome.get("ok", false)) and poor.shards == 0,
		outcome)

	var saved: Dictionary = meta.to_dict()
	var restored = fresh_meta(0)
	restored.apply_parsed(saved)
	check("seen claim ledger persists save roundtrip",
		restored.grant_seen_claim_ids.has(str(plus.claim_id))
		and restored.grant_seen_claim_ids.has(str(minus.claim_id)),
		restored.grant_seen_claim_ids)
	verdict = Grants.import_to_mail([], plus,
		"acct-micheal-test", now, 42,
		restored.grant_seen_claim_ids, pem)
	check("reimport after restore refused replay",
		not verdict["ok"], verdict)

	var cleaned: Array = SaveClean.mail(meta.mail)
	check("save clean preserves negative amount",
		cleaned.size() == 2
		and int(cleaned[1].grant.grants[0].amount) == -10000,
		cleaned)

	var unlocker = fresh_meta(0)
	var useen := {}
	Grants.import_to_mail(unlocker.mail, unlock_env,
		"acct-micheal-test", now, 42, useen, pem)
	outcome = unlocker.claim_mail_grant(unlocker.mail[0])
	check("unlock claim grants class and Hell gate",
		bool(outcome.get("ok", false))
		and unlocker.has_unlock("class_mage")
		and unlocker.difficulty_unlocked(2)
		and not unlocker.difficulty_unlocked(3), outcome)

	# Shipped test envelopes: armed key, micheal-test account.
	var shipped_mail: Array = []
	var shipped_seen := {}
	var amounts: Array = []
	var inbox := DirAccess.open("res://data/mail_grants")
	check("shipped test inbox exists", inbox != null)
	if inbox:
		for fname in inbox.get_files():
			if not fname.ends_with(".json"):
				continue
			var env: Dictionary = JSON.parse_string(
				FileAccess.get_file_as_string(
					"res://data/mail_grants/" + fname))
			var v: Dictionary = Grants.import_to_mail(
				shipped_mail, env, "micheal-test", now, 42,
				shipped_seen)
			check("shipped envelope imports armed " + fname,
				v["ok"], v)
			if v["ok"]:
				amounts.append(int(env.grants[0].amount))
	amounts.sort()
	check("shipped amounts are -10000, +63 premium, +20000 shards",
		amounts == [-10000, 63, 20000], amounts)
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	check("test inbox export-excluded everywhere",
		presets.count("data/mail_grants/*") >= 3,
		presets.count("data/mail_grants/*"))

	# Farm tilt (Micheal 05:07): plot vertical side tilted
	# player ~45 degrees. Plant tilt caps near 24 degrees
	# even on a 75-degree floor normal.
	var steep := Vector3(sin(deg_to_rad(75.0)),
		cos(deg_to_rad(75.0)), 0)
	var planted: Dictionary = SlopePlant.plant(steep, 0.0, true)
	var up_tilted: Vector3 = planted["basis"] * Vector3.UP
	check("slope plant tilt caps under 25 degrees",
		rad_to_deg(acos(clampf(up_tilted.y, -1.0, 1.0))) <= 25.0,
		up_tilted)
	# Foods cost no embers, elixirs only (Micheal 05:07).
	var food_embers := 0
	for tier in Foods.ORDER:
		food_embers += int(Foods.TIERS[tier].get("embers", 0))
	for rid in FarmRecipes.ORDER:
		if str(FarmRecipes.recipe(rid).get("kind", "")) != "elixir":
			food_embers += FarmRecipes.ember_cost(rid)
	check("foods cost no embers, elixirs only",
		food_embers == 0
		and FarmRecipes.ember_cost("fire_elixir") == 3
		and FarmRecipes.ember_cost("frost_ward") == 4,
		food_embers)
	# Fish tier gating: higher fish makes lower food,
	# lower fish never makes higher food. Grey chub/perch,
	# mid carp/eel, rare catfish; koi never cooks.
	check("perch grills grey, never green or blue",
		Foods.can_grill_stock("grey", {"perch": 1}, {}, 2)
		and not Foods.can_grill_stock("green",
			{"perch": 9}, {"swift_mint": 9}, 99)
		and not Foods.can_grill_stock("blue",
			{"carp": 9}, {"shadow_cap": 9,
				"frost_mint": 9}, 99))
	check("carp grills green, catfish blue, koi never",
		Foods.can_grill_stock("green", {"carp": 1},
			{"swift_mint": 1}, 2)
		and Foods.can_grill_stock("blue",
			{"catfish": 1}, {"shadow_cap": 1,
				"frost_mint": 1}, 2)
		and not Foods.can_grill_stock("grey",
			{"ember_koi": 9}, {}, 99))
	check("oven meals need cooked tier chain",
		not Foods.can_craft_stock("rare",
			{"grilled_fish_grey": 9, "gold_wheat": 9,
				"ember_pepper": 9, "shadow_cap": 9}, 99)
		and Foods.can_craft_stock("legendary",
			{"grilled_fish_blue": 3, "gold_wheat": 1,
				"ember_pepper": 1, "shadow_cap": 1,
				"swift_mint": 1}, 0))
	check("legendary recipe text grilled blue, no embers",
		Foods.recipe_text("legendary").find(
			"grilled blue fish") >= 0
		and Foods.recipe_text("legendary")
			.find(" embers") == -1,
		Foods.recipe_text("legendary"))
	var cook = fresh_meta(0)
	cook.fish_stock = {"perch": 1, "carp": 1, "catfish": 1}
	check("basic spends lowest eligible fish first",
		cook.take_fish(0) == "perch"
		and cook.take_fish(1) == "carp"
		and cook.take_fish(2) == "catfish"
		and cook.take_fish(0) == "", cook.fish_stock)
	# Station balance 6/6/6: grilled tiers + skewers
	# grill; bread bait + oven meals bake; drinks brew.
	var grill_rows := 4 # 3 grilled + glow grub (round 65)
	var oven_rows := 1
	var cauldron_rows := 1 # battle elixir; glow grub grills (round 65)
	for tier in Foods.ORDER:
		if Foods.station_of(tier) == "grill":
			grill_rows += 1
		elif Foods.station_of(tier) == "oven":
			oven_rows += 1
	for rid in FarmRecipes.ORDER:
		if FarmRecipes.station_of(rid) == "grill":
			grill_rows += 1
		elif FarmRecipes.station_of(rid) == "oven":
			oven_rows += 1
		elif FarmRecipes.station_of(rid) == "cauldron":
			cauldron_rows += 1
	check("stations grill7 oven6 cauldron5 elixirs only",
		grill_rows == 7 and oven_rows == 6
		and cauldron_rows == 5,
		[grill_rows, oven_rows, cauldron_rows])

	# Bait tiers (Micheal 05:08): bread 1, worms 2,
	# grubs 3, lure 4. Order, prices, effects ladder.
	check("bait order bread worm grub lure",
		Bait.ORDER == ["bread", "worm", "glow_grub",
			"koi_lure"], Bait.ORDER)
	check("bait tiers 1 2 3 4",
		int(Bait.BAITS["bread"].get("tier", 0)) == 1
		and int(Bait.BAITS["worm"].get("tier", 0)) == 2
		and int(Bait.BAITS["glow_grub"].get("tier", 0)) == 3
		and int(Bait.BAITS["koi_lure"].get("tier", 0)) == 4)
	check("bait gold prices climb with tier",
		int(Bait.BAITS.bread.price)
			< int(Bait.BAITS.worm.price)
		and int(Bait.BAITS.worm.price)
			< int(Bait.BAITS.glow_grub.price)
		and str(Bait.BAITS.koi_lure.currency) == "embers",
		[Bait.BAITS.bread.price, Bait.BAITS.worm.price,
			Bait.BAITS.glow_grub.price])
	check("bait wait ladder bread slowest lure fastest",
		Bait.bite_wait_mult("bread")
			> Bait.bite_wait_mult("worm")
		and Bait.bite_wait_mult("worm")
			> Bait.bite_wait_mult("glow_grub")
		and Bait.bite_wait_mult("glow_grub")
			> Bait.bite_wait_mult("koi_lure"),
		[Bait.bite_wait_mult("bread"),
			Bait.bite_wait_mult("worm"),
			Bait.bite_wait_mult("glow_grub"),
			Bait.bite_wait_mult("koi_lure")])
	check("bait attraction tiers hold",
		Bait.attraction("bread", "chub") > 1.0
		and Bait.attraction("worm", "carp") >= 1.0
		and Bait.attraction("glow_grub", "catfish") == 2.0
		and Bait.attraction("koi_lure", "ember_koi") == 4.0)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
