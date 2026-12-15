extends SceneTree
## Rod and bait tier pins. Separate from test_scaffold.gd on purpose:
## schema owns that file this round.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_gear.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const FishingSession := preload("res://game/fishing_session.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _init() -> void:
	_test_base_compatibility()
	_test_rods()
	_test_baits()
	_test_koi_tiers()
	_test_session_gear()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

## The contract: Twig + Worm changes nothing, roll for roll.
func _test_base_compatibility() -> void:
	for phase in ["day", "dusk", "night"]:
		for quality in ["perfect", "good", "miss"]:
			var gear_rng := _rng(987654)
			var base_rng := _rng(987654)
			var same := true
			for i in 200:
				if Gear.pick_fish(gear_rng, phase, quality) != \
						Fishing.pick_fish(base_rng, phase, quality):
					same = false
			check("base gear pick matches fishing table %s/%s" % [phase, quality],
				same)
	var windows_same := true
	for fish_id in Fishing.ORDER:
		if Gear.hook_window_ms(fish_id, "twig") != \
				float(Fishing.FISH[fish_id]["hook_ms"]):
			windows_same = false
		if Gear.hook_ok(fish_id, 250.0, "twig") != \
				Fishing.hook_ok(fish_id, 250.0):
			windows_same = false
	check("twig hook windows match the base table", windows_same)
	var quality_same := true
	for error_ms in [-400.0, -151.0, -150.0, -51.0, -50.0, 0.0, 50.0, 150.0, 400.0]:
		if Gear.quality_from_error(error_ms, "twig") != \
				Fishing.quality_from_error(error_ms):
			quality_same = false
	check("twig cast quality matches the base table", quality_same)
	check("worm bait scales nothing",
		Gear.bite_wait_mult("worm") == 1.0
		and Fishing.ORDER.all(func(id): return Gear.weight_mult(id, "worm") == 1.0))
	check("unknown gear falls back to base, never a bonus",
		Gear.hook_window_ms("ember_koi", "starfall") == 250.0
		and Gear.quality_from_error(60.0, "starfall") == "good"
		and Gear.bite_wait_mult("caviar") == 1.0
		and Gear.weight_mult("eel", "caviar") == 1.0
		and not Gear.rod_ok("starfall") and not Gear.bait_ok("caviar"))

func _test_rods() -> void:
	check("reed widens the koi hook window by 60ms",
		Gear.hook_window_ms("ember_koi", "reed") == 310.0
		and Gear.hook_ok("ember_koi", 310.0, "reed")
		and not Gear.hook_ok("ember_koi", 311.0, "reed"))
	check("ironwood widens the koi hook window by 120ms",
		Gear.hook_window_ms("ember_koi", "ironwood") == 370.0
		and Gear.hook_ok("ember_koi", 370.0, "ironwood")
		and not Gear.hook_ok("ember_koi", 371.0, "ironwood"))
	check("reed widens only the perfect window",
		Gear.quality_from_error(70.0, "reed") == "perfect"
		and Gear.quality_from_error(71.0, "reed") == "good"
		and Gear.quality_from_error(150.0, "reed") == "good"
		and Gear.quality_from_error(151.0, "reed") == "miss")
	check("ironwood perfect window reaches 90ms",
		Gear.quality_from_error(90.0, "ironwood") == "perfect"
		and Gear.quality_from_error(91.0, "ironwood") == "good")
	check("twig is free, reed costs 40 shards",
		Gear.can_buy_rod("twig", 0, false, []).ok
		and Gear.can_buy_rod("reed", 40, false, ["twig"]).ok
		and Gear.can_buy_rod("reed", 40, false, ["twig"]).cost_shards == 40
		and not Gear.can_buy_rod("reed", 39, false, ["twig"]).ok)
	check("ironwood needs the furnace and 120 shards",
		Gear.can_buy_rod("ironwood", 999, false, []).reason == "needs_furnace"
		and not Gear.can_buy_rod("ironwood", 119, true, []).ok
		and Gear.can_buy_rod("ironwood", 120, true, []).ok)
	check("owned and unknown rods cannot be bought",
		Gear.can_buy_rod("reed", 999, true, ["reed"]).reason == "owned"
		and Gear.can_buy_rod("starfall", 999, true, []).reason == "unknown_rod")

func _test_baits() -> void:
	check("crumb halves the bite wait and favours commons",
		Gear.bite_wait_mult("crumb") == 0.5
		and Gear.weight_mult("minnow", "crumb") == 1.5
		and Gear.weight_mult("perch", "crumb") == 1.5
		and Gear.weight_mult("carp", "crumb") == 1.0
		and Gear.weight_mult("ember_koi", "crumb") == 1.0)
	check("glow grub doubles eel, catfish, and koi weight only",
		Gear.weight_mult("eel", "glow_grub") == 2.0
		and Gear.weight_mult("catfish", "glow_grub") == 2.0
		and Gear.weight_mult("ember_koi", "glow_grub") == 2.0
		and Gear.weight_mult("minnow", "glow_grub") == 1.0
		and Gear.weight_mult("carp", "glow_grub") == 1.0
		and Gear.bite_wait_mult("glow_grub") == 1.0)
	var grub_rng := _rng(13579)
	var worm_rng := _rng(13579)
	var koi_grub := 0
	var koi_worm := 0
	for i in 4000:
		if Gear.pick_fish(grub_rng, "dusk", "perfect", "glow_grub") == "ember_koi":
			koi_grub += 1
		if Gear.pick_fish(worm_rng, "dusk", "perfect", "worm") == "ember_koi":
			koi_worm += 1
	check("glow grub lands more koi than worm on the same seed stream",
		koi_grub > koi_worm, [koi_grub, koi_worm])
	var craft: Dictionary = Gear.craft_glow_grub(1)
	check("one eel crafts two glow grubs",
		craft.ok and craft.eels_spent == 1 and craft.bait_gained == 2, craft)
	check("no eel, no glow grub", not Gear.craft_glow_grub(0).ok)

func _test_koi_tiers() -> void:
	var rng := _rng(24680)
	var twig_tiers := {}
	for i in 2000:
		twig_tiers[Gear.roll_koi_tier(rng, "twig", true)] = true
	check("twig koi are always cinder, perfect cast or not",
		twig_tiers.size() == 1 and twig_tiers.has("cinder"), twig_tiers.keys())
	rng = _rng(24680)
	var reed_tiers := {}
	for i in 4000:
		reed_tiers[Gear.roll_koi_tier(rng, "reed", true)] = true
	check("reed caps koi at ember and reaches it",
		reed_tiers.has("cinder") and reed_tiers.has("ember")
		and reed_tiers.size() == 2, reed_tiers.keys())
	rng = _rng(24680)
	var iron_tiers := {}
	for i in 4000:
		iron_tiers[Gear.roll_koi_tier(rng, "ironwood", false)] = true
	check("ironwood without a perfect cast caps at blaze, no phoenix",
		iron_tiers.has("blaze") and not iron_tiers.has("phoenix")
		and iron_tiers.size() == 3, iron_tiers.keys())
	rng = _rng(24680)
	var phoenix := 0
	for i in 4000:
		if Gear.roll_koi_tier(rng, "ironwood", true) == "phoenix":
			phoenix += 1
	check("ironwood perfect cast can roll phoenix, rarely",
		phoenix > 0 and phoenix < 400, phoenix)
	check("tier embers keep base cinder at 5, perfect doubles",
		Gear.embers_for_tier("cinder", "good") == 5
		and Gear.embers_for_tier("cinder", "perfect") == 10
		and Gear.embers_for_tier("ember", "good") == 15
		and Gear.embers_for_tier("blaze", "perfect") == 80
		and Gear.embers_for_tier("phoenix", "good") == 100
		and Gear.embers_for_tier("eclipse", "perfect") == 0)

func _test_session_gear() -> void:
	var s = FishingSession.new(_rng(31))
	check("session refuses unknown gear and stays idle",
		not s.start_cast("day", 3, "starfall").ok and s.state == "idle"
		and not s.start_cast("day", 3, "twig", "caviar").ok
		and s.state == "idle")
	check("session accepts rod and bait tiers",
		s.start_cast("dusk", 3, "ironwood", "glow_grub").ok
		and s.rod_id == "ironwood" and s.bait_id == "glow_grub")
	s.cancel()
	var base = FishingSession.new(_rng(32))
	base.start_cast("day", 3)
	base.tick(600.0)
	base.press_use()
	var bite: Dictionary = base.tick(FishingSession.BITE_MAX_MS)
	check("base session bite window matches the species table",
		bite.event == "bite"
		and bite.hook_window_ms == float(Fishing.FISH[base.fish_id]["hook_ms"]),
		bite)
	# A caught koi on base gear reports cinder tier and original payout.
	var koi_result: Dictionary = {}
	for seed_value in 500:
		var attempt = FishingSession.new(_rng(seed_value),
			FishingSession.PITY_AFTER)
		attempt.start_cast("dusk", 5)
		attempt.tick(600.0)
		attempt.press_use()
		attempt.tick(FishingSession.BITE_MAX_MS)
		attempt.tick(50.0)
		var result: Dictionary = attempt.press_use()
		if result.event == "caught" and result.fish_id == "ember_koi":
			koi_result = result
			break
	check("base gear koi is cinder and pays the original 10 on perfect",
		not koi_result.is_empty() and koi_result.koi_tier == "cinder"
		and koi_result.embers_gained == 10
		and koi_result.rod_id == "twig" and koi_result.bait_id == "worm",
		koi_result)
