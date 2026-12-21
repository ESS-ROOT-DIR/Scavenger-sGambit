extends SceneTree
## Round eighty-four relief probe: current act
## profiles vs candidates, height spread, steep
## share, vy flips/RMS on walk lines, walkable gate.
const Heightmap := preload(
	"res://addons/heightmap/heightmap.gd")
const NemesisToolkit := preload(
	"res://addons/nemesis_toolkit/nemesis_toolkit.gd")
func stats(act: int, profile: Array) -> String:
	var biome: String = ["meadow", "forest",
		"desert", "snow", "meadow"][act]
	var t = Heightmap.new(99991, 120.0, biome)
	t.set_shaping(profile[0], profile[1], 4)
	t.set_features(profile[2], profile[3],
		profile[4], profile[5])
	var hs: Array = []
	var over45 := 0
	var n := 0
	for ix in range(-55, 56, 2):
		for iz in range(-55, 56, 2):
			hs.append(t.height_at(ix, iz))
			if rad_to_deg(atan(
					t.slope_at(ix, iz))) > 45.0:
				over45 += 1
			n += 1
	var mean := 0.0
	for h in hs: mean += h
	mean /= hs.size()
	var var_sum := 0.0
	var lo := 999.0
	var hi := -999.0
	for h in hs:
		var_sum += (h - mean) * (h - mean)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	var flips := 0
	var vy2 := 0.0
	var samples := 0
	for dir_i in 8:
		var ang := TAU * dir_i / 8.0 + 0.4
		var dir := Vector2(cos(ang), sin(ang))
		var prev_h := 0.0
		var prev_vy := 0.0
		for i in 600:
			var p := -dir * 45.0 \
				+ dir * (6.0 * i / 60.0)
			var h: float = t.height_at(p.x, p.y)
			if i > 0:
				var vy := (h - prev_h) * 60.0
				if (prev_vy > 1.0 and vy < -1.0) \
						or (prev_vy < -1.0
						and vy > 1.0):
					flips += 1
				vy2 += vy * vy
				samples += 1
				prev_vy = vy
			prev_h = h
	return "std %.2f range %.1f over45 %.3f flips %d rms %.2f walk %s" % [
		sqrt(var_sum / hs.size()), hi - lo,
		float(over45) / n, flips,
		sqrt(vy2 / samples), t.has_walkable_path(2.0)]
func _init() -> void:
	await process_frame
	for act in 5:
		var p: Array = NemesisToolkit.terrain_profile(act)
		print("ACT ", act + 1, " cur ", p, " ",
			stats(act, p))
		var a: Array = p.duplicate()
		a[0] = float(a[0]) * 1.3
		a[2] = minf(0.85, float(a[2]) + 0.15)
		print("ACT ", act + 1, " amp1.3 ridge+15 ",
			stats(act, a))
		var c: Array = p.duplicate()
		c[0] = float(c[0]) * 1.2
		c[2] = minf(0.85, float(c[2]) + 0.10)
		print("ACT ", act + 1, " amp1.2 ridge+10 ",
			stats(act, c))
		var b: Array = p.duplicate()
		b[0] = float(b[0]) * 1.45
		b[1] = float(b[1]) * 0.85
		b[2] = minf(0.85, float(b[2]) + 0.15)
		b[5] = float(b[5]) + 0.15
		print("ACT ", act + 1, " wild ", stats(act, b))
	quit(0)
