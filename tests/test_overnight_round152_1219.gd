extends SceneTree
## Round one hundred fifty-two (Micheal 2026-12-23):
## Relic Mastery. Endless overflow XP after level 10
## splits among eligible class relics, affixes gate
## levels, secret nemesis chance grades 1% to 20% by
## day 21, nemesis kill grants a seal, farm Shop is
## the workstation: 100 gems Owns a ready relic into
## the vault, any class equips, synergy sleeps on the
## wrong class, Owned relics trade intact.

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	_run.call_deferred()

func _affix(rarity: String, id: String) -> Dictionary:
	var GearAffixes: GDScript = load(
		"res://game/gear_affixes.gd")
	return GearAffixes.affix_of(rarity, id)

func _run() -> void:
	var Mastery: GDScript = load(
		"res://game/relic_mastery.gd")
	check("mastery module loads", Mastery != null)
	if Mastery == null:
		print("round152: ", passes, " PASS, ",
			failures, " FAIL")
		quit(1)
		return
	# Affix gates: grey 2, one 3, two 4, three 5.
	check("affix level gates",
		Mastery.max_level(0) == 2
		and Mastery.max_level(1) == 3
		and Mastery.max_level(2) == 4
		and Mastery.max_level(3) == 5)
	# XP costs shaped from Endless economy.
	check("xp costs", Mastery.cost_to_next(1) == 100
		and Mastery.cost_to_next(2) == 250
		and Mastery.cost_to_next(3) == 500
		and Mastery.cost_to_next(4) == 1000
		and Mastery.cost_to_next(5) == 0)
	# Equal split, remainder banks, ineligible skipped.
	var entries := [
		{"level": 1, "xp": 0, "affixes": []},
		{"level": 5, "xp": 0, "affixes": [
			_affix("green", "of_the_bulwark"),
			_affix("purple", "of_ruin"),
			_affix("legendary", "stormheart")]},
		{"level": 2, "xp": 0, "affixes": []}]
	var split: Dictionary = Mastery.split(101, entries)
	check("split equal remainder banks",
		split["allocations"] == [50, 0, 50]
		and int(split["remainder"]) == 1,
		str(split))
	# Level up inside gate, XP carries, gate holds.
	var e: Dictionary = Mastery.apply_xp(
		{"level": 1, "xp": 90, "affixes": []}, 500)
	check("gate holds at grey level2 xp banks",
		int(e["level"]) == 2 and int(e["xp"]) == 490,
		str(e))
	var e2: Dictionary = Mastery.apply_xp(
		{"level": 2, "xp": 490, "affixes": [
			_affix("green", "of_the_bulwark")]}, 10)
	check("affix unlocks banked level",
		int(e2["level"]) == 3 and int(e2["xp"]) == 250,
		str(e2))
	# Nemesis chance graded.
	check("nemesis chance grades",
		is_equal_approx(Mastery.nemesis_chance(1), 0.01)
		and Mastery.nemesis_chance(11) > 0.10
		and Mastery.nemesis_chance(11) < 0.11
		and is_equal_approx(
			Mastery.nemesis_chance(21), 0.20)
		and is_equal_approx(
			Mastery.nemesis_chance(40), 0.20))
	check("seal cost 100 gems",
		Mastery.SEAL_GEM_COST == 100)
	# Meta: settle, seal, vault, equip, trade, wipe.
	var Meta: GDScript = load("res://game/meta.gd")
	var meta: RefCounted = Meta.new()
	meta.class_relics = {"shield": ["static_core",
		"blood_pact"]}
	meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": [
				_affix("green", "of_the_bulwark"),
				_affix("purple", "of_ruin"),
				_affix("legendary", "stormheart")]},
		"blood_pact": {"level": 1, "xp": 0,
			"affixes": []}}}
	var settled: Dictionary = meta.settle_relic_xp(
		"shield", 101)
	check("settle splits eligible only",
		int(meta.mastery_entry("shield",
			"blood_pact")["xp"]) == 1
		and int(settled["remainder"]) == 0,
		str(settled))
	check("settle level up",
		int(meta.mastery_entry("shield",
			"blood_pact")["level"]) == 2)
	# Seal refuses without nemesis seal, then gems.
	meta.gems = 500
	var refused: Dictionary = meta.seal_relic(
		"shield", "static_core")
	check("seal needs nemesis seal",
		not bool(refused["ok"])
		and meta.gems == 500, str(refused))
	meta.grant_mastery_seal()
	meta.gems = 50
	refused = meta.seal_relic("shield", "static_core")
	check("seal needs 100 gems exact reason",
		not bool(refused["ok"])
		and str(refused["reason"]).find("100") >= 0
		and meta.gems == 50, str(refused))
	meta.gems = 150
	var sealed: Dictionary = meta.seal_relic(
		"shield", "static_core")
	check("seal owns into vault",
		bool(sealed["ok"]) and meta.gems == 50
		and meta.vault_relics.size() == 1
		and "static_core" not in meta.relics_for_class(
			"shield")
		and not meta.mastery_seal_ready, str(sealed))
	var uid := str(meta.vault_relics[0]["uid"])
	check("vault origin stamped",
		str(meta.vault_relics[0]["origin"]) == "shield"
		and int(meta.vault_relics[0]["level"]) == 5
		and (meta.vault_relics[0]["affixes"]
			as Array).size() == 3)
	var equipped: Dictionary = meta.vault_equip(
		uid, "mage")
	check("vault equips any class",
		bool(equipped["ok"])
		and meta.vault_equipped_for("mage").size() == 1)
	# Duplicate copy: only one equipped.
	var copy: Dictionary = meta.vault_relics[0].duplicate(
		true)
	copy["uid"] = uid + "_copy"
	copy["equipped"] = ""
	meta.vault_relics.append(copy)
	meta.vault_equip(uid + "_copy", "archer")
	check("only one copy equipped",
		meta.vault_equipped_for("mage").is_empty()
		and meta.vault_equipped_for(
			"archer").size() == 1)
	# Trade intact to a rival, leaves vault.
	meta.rival_state = {"Mara": {
		"disposition": "neutral", "friendship": 100,
		"gifts_received": 0}}
	var traded: Dictionary = meta.trade_vault_relic(
		uid + "_copy", "Mara")
	check("trade leaves vault friendship pays",
		bool(traded["ok"])
		and meta.vault_relics.size() == 1
		and int(meta.rival_state["Mara"][
			"friendship"]) > 100
		and meta.traded_relics.size() == 1
		and str(meta.traded_relics[0]["id"])
			== "static_core", str(traded))
	# Export/import transfer without duplication.
	var exported: Dictionary = meta.export_vault_relic(uid)
	check("export removes from vault",
		not exported.is_empty()
		and meta.vault_relics.is_empty())
	var imported: Dictionary = meta.import_owned_relic(
		exported)
	check("import restores intact",
		bool(imported["ok"])
		and meta.vault_relics.size() == 1
		and str(meta.vault_relics[0]["uid"]) == uid)
	# Save roundtrip + migration clean.
	var data: Dictionary = meta.to_dict()
	var meta2: RefCounted = Meta.new()
	meta2.apply_parsed(data)
	check("save roundtrip vault mastery",
		meta2.vault_relics.size() == 1
		and int(meta2.mastery_entry("shield",
			"blood_pact")["level"]) == 2)
	# New Game wipes mastery state.
	meta2.wipe(0, false)
	check("new game wipes mastery",
		meta2.vault_relics.is_empty()
		and meta2.relic_mastery.is_empty()
		and not meta2.mastery_seal_ready
		and meta2.traded_relics.is_empty())
	print("round152: ", passes, " PASS, ",
		failures, " FAIL")
	quit(1 if failures > 0 else 0)
