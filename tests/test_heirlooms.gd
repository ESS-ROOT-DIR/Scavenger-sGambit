extends SceneTree
## Heirloom pins per docs/HEIRLOOMS.md, standalone.
## Run: godot --headless -s tests/test_heirlooms.gd

const Heirlooms := preload("res://game/heirlooms.gd")
const Prestige := preload("res://game/prestige.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var s := Heirlooms.new_state()
	check("death brings nothing home",
		Heirlooms.bring_home(s, ["dagger"], false).is_empty()
		and Heirlooms.count_of(s, "dagger") == 0)
	Heirlooms.bring_home(s, ["dagger", "fists", "claws", "turret",
		"nonsense"], true)
	check("fists claws turret unknown never stack",
		Heirlooms.count_of(s, "dagger") == 1
		and s["farm_storage"].size() == 1, s)
	Heirlooms.bring_home(s, ["dagger", "dagger", "dagger"], true)
	check("one per family per trip", Heirlooms.count_of(s, "dagger") == 2)
	var forged: Array = []
	for i in 3:
		forged = Heirlooms.bring_home(s, ["dagger"], true)
	check("five daggers forge Widowmaker",
		forged == ["dagger"] and Heirlooms.has(s, "dagger"), forged)
	forged = Heirlooms.bring_home(s, ["dagger"], true)
	check("sixth dagger counts, forge fires once",
		forged.is_empty() and Heirlooms.count_of(s, "dagger") == 6)
	var epic := Heirlooms.new_state()
	Heirlooms.bring_home(epic, ["arc_staff"], true)
	Heirlooms.bring_home(epic, ["arc_staff"], true)
	check("epic not forged at two trips",
		not Heirlooms.has(epic, "arc_staff"))
	forged = Heirlooms.bring_home(epic, ["arc_staff"], true)
	check("epic forges at three trips", forged == ["arc_staff"])
	# Positive controls: every family can forge, table complete.
	var all := Heirlooms.new_state()
	for family in Heirlooms.FAMILIES:
		for i in int(Heirlooms.FAMILIES[family]["need"]):
			Heirlooms.bring_home(all, [family], true)
	check("positive control all ten families forge",
		all["heirlooms"].size() == 10, all["heirlooms"])
	check("only Widowmaker wired today, rest named not promised",
		Heirlooms.FAMILIES["dagger"]["wired"]
		and Heirlooms.progress(all).filter(
			func(r: Dictionary) -> bool: return r["wired"]).size() == 1)
	var active := Heirlooms.active_effect(s, "dagger")
	check("active effect family-match passive data",
		active.get("title", "") == "Widowmaker"
		and float(active["passive"]["retaliate_damage_mult"]) == 2.0)
	check("no effect for unforged or wrong family",
		Heirlooms.active_effect(s, "bow").is_empty()
		and Heirlooms.active_effect(Heirlooms.new_state(),
			"dagger").is_empty())
	var rows := Heirlooms.progress(s)
	check("progress rows cover all families with counts",
		rows.size() == 10
		and rows.filter(func(r: Dictionary) -> bool:
			return r["family"] == "dagger")[0]["count"] == 6)
	# Prestige keep-list compatibility.
	var plan := Prestige.reset_plan()
	check("prestige keep-list carries heirloom state keys",
		Heirlooms.prestige_keep_keys().all(
			func(k: String) -> bool: return k in plan["keep"]))
	# Serialize / clean / round trip.
	var parsed: Variant = JSON.parse_string(
		JSON.stringify(Heirlooms.serialize(s)))
	var back := Heirlooms.clean(parsed)
	check("state survives JSON round trip",
		Heirlooms.count_of(back, "dagger") == 6
		and Heirlooms.has(back, "dagger"))
	var dirty := Heirlooms.clean({"farm_storage":
		{"dagger": 3, "fists": 9, "bow": -1, "junk": 4},
		"heirlooms": ["dagger", "dagger", "junk"]})
	check("dirty save cleaned to known families",
		dirty["farm_storage"] == {"dagger": 3}
		and dirty["heirlooms"] == ["dagger"], dirty)
	check("clean of non-dict is fresh state",
		Heirlooms.clean(null) == Heirlooms.new_state())
	check("wipe is fresh state, nothing forged",
		Heirlooms.new_state()["heirlooms"].is_empty())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
