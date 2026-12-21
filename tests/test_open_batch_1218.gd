extends SceneTree
## Open-batch 2026-12-18 late: SG8-09 prestige perks applied
## (were display-only), SG8-24 beam leaves the staff tip not
## the chest, SG1-04 Glass Cannon health clamp floored.
## Run: godot --headless -s tests/test_open_batch_1218.gd
const Meta := preload("res://game/meta.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const RivalGlue := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _tier5_meta() -> Variant:
	var meta = Meta.new()
	meta.victories = 15
	meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 2, "3": 3}
	meta.classes_won = ["shield", "archer", "climber",
		"bomber", "mage", "healer"]
	meta.nightmare_nemesis_wins = 3
	return meta

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	# Prestige perks: tier 0 grants nothing, tier 5 grants the
	# full cumulative table into the real stocks.
	var fresh = Meta.new()
	check("tier0 perks empty grant",
		fresh.prestige_tier() == 0
		and fresh.apply_prestige_start() == {"bait": 0, "embers": 0}
		and fresh.embers == 0)
	var meta = _tier5_meta()
	check("tier5 record qualifies", meta.prestige_tier() == 5,
		meta.prestige_tier())
	var granted: Dictionary = meta.apply_prestige_start()
	check("tier5 start grant bait8 embers30",
		granted == {"bait": 8, "embers": 30}
		and int(meta.bait_stock.get("worm", 0)) == 8
		and meta.bait == 8 and meta.embers == 30,
		[granted, meta.bait_stock, meta.embers])
	check("shard bonus perk 8pct title glow",
		absf(float(meta.prestige_perks()["shard_bonus_pct"])
			- 0.08) < 0.001
		and bool(meta.prestige_perks()["title_glow"]))
	# Gift roll: deterministic per day, never at tier 0, and
	# fires sometimes at tier 3+ (10% seeded, 365 days).
	check("gift roll deterministic",
		meta.prestige_gift_roll(42) == meta.prestige_gift_roll(42))
	check("gift roll never tier0",
		not fresh.prestige_gift_roll(42))
	var hits := 0
	for day in 365:
		if meta.prestige_gift_roll(day):
			hits += 1
	check("gift roll fires near 10pct", hits >= 15 and hits <= 70,
		hits)
	# Consumers wired in shipped code, not just meta helpers.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("run start and shard earn consume perks",
		"_meta.apply_prestige_start()" in main_text
		and "shard_bonus_pct" in main_text)
	var farm_text := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm mailbox gift latched by enqueue",
		"prestige_gift_roll(farm_day)" in farm_text
		and 'Mailbox.enqueue(meta.mail, "Prestige", "gift"' \
			in farm_text)
	var hub_text := FileAccess.get_file_as_string(
		"res://game/hub.gd")
	check("hub title glow consumer",
		"title_glow" in hub_text)
	# Beam origin: held staff tip, chest fallback for fists.
	var anim: Node = LimbAnim.new()
	root.add_child(anim)
	var rig := Node3D.new()
	rig.position = Vector3(10, 2, 0)
	root.add_child(rig)
	anim.rig = rig
	check("held origin chest fallback fists",
		anim.held_origin().is_equal_approx(Vector3(10, 3.2, 0)),
		anim.held_origin())
	var staff := Node3D.new()
	staff.position = Vector3(11, 3, 0)
	root.add_child(staff)
	anim.held.node = staff
	check("held origin staff tip past grip",
		anim.held_origin().is_equal_approx(Vector3(11, 2.45, 0)),
		anim.held_origin())
	check("beam uses held origin not chest",
		"beam_anim.held_origin()" in main_text
		and "var beam_from := _player.global_position" \
			not in main_text)
	# Glass Cannon clamp: half health exact, extreme negative
	# floored, never zero/negative max (SG1-04).
	var half: Dictionary = RivalGlue.stat_block(60.0, 1.0, 1.0,
		{"max_health_pct": -0.5}, {}, 0.05, {})
	check("glass cannon half health exact",
		absf(float(half["max_health"]) - 30.0) < 0.001, half)
	var extreme: Dictionary = RivalGlue.stat_block(60.0, 1.0, 1.0,
		{"max_health_pct": -0.99}, {}, 0.05, {})
	check("glass cannon extreme floored at 10",
		absf(float(extreme["max_health"]) - 10.0) < 0.001,
		extreme)
	check("player max health floored health clamped",
		"_max_health = maxf(_max_health, 20.0)" in main_text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
