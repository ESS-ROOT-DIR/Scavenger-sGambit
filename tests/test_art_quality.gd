extends SceneTree
## Art quality pins: tier table vs textures constants, phone
## recommendation, detail saturation.
## Run: godot --headless --fixed-fps 60 -s tests/test_art_quality.gd

const ArtQuality := preload("res://game/art_quality.gd")
const Textures := preload("res://addons/skins/textures.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	for tier in ArtQuality.TIER_ORDER:
		check("tier size " + tier,
			ArtQuality.TIERS[tier]["size"] == ArtQuality.tier_size(tier))
	check("sizes double per tier",
		Textures.SIZE_BEST == Textures.SIZE * 2
		and Textures.SIZE_ULTRA == Textures.SIZE_BEST * 2
		and Textures.SIZE_MAXIMUM == Textures.SIZE_ULTRA * 2)
	check("17 kinds 9 normal kinds",
		Textures.KINDS.size() == 17 and Textures.NORMAL_KINDS.size() == 9)
	# Memory math: (17 albedo + 9 normal) * size^2 * 4 bytes *
	# 4/3 mipmaps, within 15% of table.
	for tier in ArtQuality.TIER_ORDER:
		var size := float(ArtQuality.tier_size(tier))
		var mb := 26.0 * size * size * 3.0 * 4.0 / 3.0 / 1048576.0
		check("memory math " + tier,
			absf(mb - float(ArtQuality.TIERS[tier]["memory_mb"]))
			< float(ArtQuality.TIERS[tier]["memory_mb"]) * 0.15,
			[mb, ArtQuality.TIERS[tier]["memory_mb"]])
	check("phone default is ultra", ArtQuality.phone_default() == "ultra")
	check("maximum needs bigger budget",
		ArtQuality.highest_feasible(200.0) == "maximum"
		and ArtQuality.highest_feasible(10.0) == "best"
		and ArtQuality.highest_feasible(2.0) == "normal")
	check("detail saturates after best",
		ArtQuality.TIERS["ultra"]["detail"]
		- ArtQuality.TIERS["best"]["detail"] < 0.005
		and ArtQuality.TIERS["best"]["detail"]
		- ArtQuality.TIERS["normal"]["detail"] > 0.02)
	check("maximum held memory includes ultra stand-in",
		ArtQuality.held_memory_mb("maximum") == 135.0)
	check("recommended all ultra, maximum opt-in",
		ArtQuality.RECOMMENDED["textures"] == "ultra"
		and ArtQuality.RECOMMENDED["platform"] == "ultra"
		and ArtQuality.RECOMMENDED["opt_in"] == "maximum")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
