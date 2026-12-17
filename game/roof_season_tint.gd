extends RefCounted
## Roof/structure season tint pure mapping (gap close on paper,
## wiring into structures is schema integration call).
## Winter snow cover builds/melts at season edges, autumn leaf
## scatter tint, spring/summer no roof tint.

static func roof_tint(season: String, season_day: int) -> Color:
	var day := clampi(season_day, 0, 83)
	match season:
		"winter":
			# Ramp in first 10 days, full cover, melt last 10.
			var cover := 1.0
			if day < 10:
				cover = float(day) / 10.0
			elif day > 73:
				cover = float(83 - day) / 10.0
			return Color.WHITE.lerp(Color(0.95, 0.97, 1.0), cover)
		"autumn":
			var leaf := clampf(float(day) / 42.0, 0.0, 1.0)
			return Color.WHITE.lerp(Color(0.92, 0.68, 0.4), leaf * 0.6)
	return Color.WHITE

static func snow_cover(season: String, season_day: int) -> float:
	if season != "winter":
		return 0.0
	var day := clampi(season_day, 0, 83)
	if day < 10:
		return float(day) / 10.0
	if day > 73:
		return float(83 - day) / 10.0
	return 1.0
