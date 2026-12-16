extends SceneTree
## Standalone pins: game/gift_grants.gd
## Run: godot --headless -s tests/test_gift_grants.gd
const Grants := preload("res://game/gift_grants.gd")
const Meta := preload("res://game/meta.gd")
const RivalState := preload("res://game/rival_state.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _entry(disp: String, pts: int) -> Dictionary:
	var e := RivalState.fresh(disp, 7)
	e.friendship = pts
	return e

func _init() -> void:
	# Single-source pins against meta/rival_state tables.
	check("gifts bucket tier is meta 24",
		Meta.WATER_CAN_TIERS[Grants.EPIC_CAN_TIER] == 24)
	check("gifts ally gate matches rival tiers",
		Grants.ALLY_AT == 800 and RivalState.tier_of(_entry("friendly", 800)) == "ally")
	# Epic hoe: sets hoe AND can_tier 2 with 24 bucket.
	var meta_like := {"has_epic_hoe": false, "can_tier": 0,
		"has_sprinkler": false, "has_home_pc": false, "owned_cartridges": []}
	var out := Grants.grant(meta_like, "epic_hoe", _entry("friendly", 900))
	Grants.apply(meta_like, out)
	check("gifts epic hoe yields can_tier 2", bool(out.granted)
		and bool(meta_like.has_epic_hoe) and int(meta_like.can_tier) == 2
		and int(out.bucket_charges) == 24)
	# Re-grant is a no-op.
	var again := Grants.grant(meta_like, "epic_hoe", _entry("friendly", 900))
	check("gifts re-grant no-op", bool(again.already_owned)
		and (again.set as Dictionary).is_empty())
	# Higher tier never downgraded (tier already max stays max;
	# a hypothetical above-epic tier is preserved by maxi).
	var rich := {"has_epic_hoe": false, "can_tier": 2}
	var out2 := Grants.grant(rich, "epic_hoe", _entry("friendly", 1000))
	check("gifts never downgrades can_tier", int(out2.can_tier_after) == 2)
	# Sprinkler and home PC set their meta fields.
	Grants.apply(meta_like, Grants.grant(meta_like, "sprinkler", _entry("friendly", 900)))
	Grants.apply(meta_like, Grants.grant(meta_like, "home_pc", _entry("friendly", 900)))
	check("gifts sprinkler and home pc fields",
		bool(meta_like.has_sprinkler) and bool(meta_like.has_home_pc))
	# Rod/pan grant into gifts dict until meta grows fields.
	Grants.apply(meta_like, Grants.grant(meta_like, "epic_fishing_rod", _entry("friendly", 900)))
	Grants.apply(meta_like, Grants.grant(meta_like, "epic_frying_pan", _entry("friendly", 900)))
	check("gifts rod and pan recorded", bool(meta_like.gifts.epic_fishing_rod)
		and bool(meta_like.gifts.epic_frying_pan))
	# Gating: nemesis refused, enemy/neutral refused, below ally refused.
	check("gifts nemesis refused",
		not bool(Grants.grant(meta_like, "home_pc", _entry("nemesis", 9999)).granted))
	check("gifts neutral refused",
		not bool(Grants.grant(meta_like, "home_pc", _entry("neutral", 600)).granted))
	check("gifts below ally refused",
		not bool(Grants.grant(meta_like, "home_pc", _entry("friendly", 799)).granted))
	check("gifts unknown refused",
		not bool(Grants.grant(meta_like, "yacht", _entry("friendly", 900)).granted))
	# Cartridge appends once.
	Grants.apply(meta_like, Grants.grant_cartridge(meta_like, "galaga", _entry("friendly", 900)))
	var dup := Grants.grant_cartridge(meta_like, "galaga", _entry("friendly", 900))
	check("gifts cartridge once", meta_like.owned_cartridges == ["galaga"]
		and bool(dup.already_owned))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
