extends SceneTree
## Biome sky pins: shipped values exact, interpolation moves,
## night darker than day per biome.
## Run: godot --headless --fixed-fps 60 -s tests/test_biome_sky.gd

const BiomeSky := preload("res://game/biome_sky.gd")
const BiomeIdentity := preload("res://game/biome_identity.gd")
const MainScript := preload("res://game/main.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_shipped_exact()
	_test_palettes()
	_test_blend()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_shipped_exact() -> void:
	check("base phase matches main", BiomeSky.BASE_PHASE == MainScript.PHASE_LIGHT)
	check("phase fog matches main", BiomeSky.PHASE_FOG == MainScript.PHASE_FOG)
	# Meadow palette reproduces shipped snapshot exactly, using a
	# bare Main instance for its pure snapshot/blend helpers.
	var m = MainScript.new()
	for phase in BiomeSky.PHASES:
		var shipped: Dictionary = m._phase_snapshot(phase)
		var mine: Dictionary = BiomeSky.palette("meadow", phase)
		var same := true
		for key in shipped:
			same = same and shipped[key] == mine[key]
		check("meadow palette equals shipped " + phase, same,
			[shipped, mine])
		check("sky derivation " + phase,
			mine["sky_top"] == mine["bg"].darkened(0.25)
			and mine["sky_horizon"] == mine["bg"].lightened(0.2)
			and mine["fog_color"] == mine["bg"])
	# Blend math matches main _blend_phase on shipped snapshots.
	var a: Dictionary = m._phase_snapshot("day")
	var b: Dictionary = m._phase_snapshot("night")
	var main_mid: Dictionary = m._blend_phase(a, b, 0.37)
	var my_mid: Dictionary = BiomeSky.blend(
		BiomeSky.palette("meadow", "day"),
		BiomeSky.palette("meadow", "night"), 0.37)
	var blend_same := true
	for key in main_mid:
		blend_same = blend_same and main_mid[key] == my_mid[key]
	check("blend matches main blend", blend_same)
	m.free()
	# Flagged mismatches pinned as facts.
	check("mismatch boot sky differs day derived",
		BiomeSky.BOOT_SKY["sky_top"] != BiomeSky.palette("meadow", "day")["sky_top"])
	check("mismatch boot fog differs day fog",
		BiomeSky.BOOT_SKY["fog"] != BiomeSky.PHASE_FOG["day"])

func _test_palettes() -> void:
	var biomes := ["meadow", "forest", "desert", "snow", "ruin", "wastes", "sanctum"]
	for biome in biomes:
		var day := BiomeSky.palette(biome, "day")
		var night := BiomeSky.palette(biome, "night")
		var dusk := BiomeSky.palette(biome, "dusk")
		var eclipse := BiomeSky.palette(biome, "eclipse")
		# Positive controls: night actually darker, sun actually
		# weaker, fog actually thicker, every biome.
		check("night darker than day " + biome,
			BiomeSky.luminance(night["bg"]) < BiomeSky.luminance(day["bg"])
			and BiomeSky.luminance(night["sky_top"]) < BiomeSky.luminance(day["sky_top"]))
		check("sun order day dusk eclipse night " + biome,
			day["sun"] > dusk["sun"] and dusk["sun"] > eclipse["sun"]
			and eclipse["sun"] > night["sun"])
		check("fog thickens day to eclipse " + biome,
			day["fog"] < dusk["fog"] and dusk["fog"] < night["fog"]
			and night["fog"] < eclipse["fog"])
		check("fog mult from identity " + biome,
			absf(day["fog"] - BiomeSky.PHASE_FOG["day"]
				* BiomeIdentity.character(biome)["fog_mult"]) < 0.000001)
	# Biome identity in sky: ruin dimmer than meadow day, desert
	# sunnier, sanctum bluer horizon than wastes.
	check("ruin day dimmer than meadow",
		BiomeSky.palette("ruin", "day")["sun"]
		< BiomeSky.palette("meadow", "day")["sun"])
	check("desert day sunnier than meadow",
		BiomeSky.palette("desert", "day")["sun"]
		> BiomeSky.palette("meadow", "day")["sun"])
	check("sanctum horizon bluer than wastes",
		BiomeSky.palette("sanctum", "day")["sky_horizon"].b
		> BiomeSky.palette("wastes", "day")["sky_horizon"].b)
	check("unknown biome/phase neutral",
		BiomeSky.palette("nowhere", "teatime")["bg"]
		== BiomeSky.palette("meadow", "day")["bg"])

func _test_blend() -> void:
	# Positive control: interpolation actually moves every value
	# class, endpoints exact, monotonic sun fall day->night.
	var day := BiomeSky.palette("ruin", "day")
	var night := BiomeSky.palette("ruin", "night")
	var mid := BiomeSky.blend(day, night, 0.5)
	check("blend midpoint sun between",
		mid["sun"] < day["sun"] and mid["sun"] > night["sun"])
	check("blend midpoint bg between",
		BiomeSky.luminance(mid["bg"]) < BiomeSky.luminance(day["bg"])
		and BiomeSky.luminance(mid["bg"]) > BiomeSky.luminance(night["bg"]))
	check("blend midpoint fog between",
		mid["fog"] > day["fog"] and mid["fog"] < night["fog"])
	check("blend endpoints exact",
		BiomeSky.blend(day, night, 0.0)["sun"] == day["sun"]
		and BiomeSky.blend(day, night, 1.0)["sun"] == night["sun"]
		and BiomeSky.blend(day, night, -2.0)["sun"] == day["sun"]
		and BiomeSky.blend(day, night, 5.0)["sun"] == night["sun"])
	var prev := 999.0
	var monotonic := true
	for i in 11:
		var s: float = BiomeSky.blend_phases("wastes", "day", "night",
			float(i) / 10.0)["sun"]
		monotonic = monotonic and s <= prev
		prev = s
	check("blend sun monotonic day to night", monotonic)
	check("smoothstep slow at ends",
		BiomeSky.blend(day, night, 0.1)["sun"]
		> lerpf(day["sun"], night["sun"], 0.1))
