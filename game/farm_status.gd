extends RefCounted
## Farm status data (Micheal 2026-12-19): the one
## reading of season / game time / weather / mail and
## the buffs on you, shared by the farm top-left panel
## and the hub bottom-right farm panel so both always
## agree. Pure over meta: caller renders, caller ticks.

const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Mailbox := preload("res://game/mailbox.gd")
const Foods := preload("res://game/foods.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")

const PHASE_ICONS := {"dawn": "🌅", "day": "☀️",
	"dusk": "🌇", "night": "🌙"}
const WEATHER_ICONS := {"clear": "🌤️", "rain": "🌧️",
	"fog": "🌫️", "storm": "⛈️"}

## Calendar line exactly as the farm has always read it:
## season month, day in season, game clock, phase,
## weather, unread mail. Weather/phase overrides let
## the farm pass its live sky; the hub derives both.
static func calendar_line(meta, now: int = -1,
		weather_override: String = "",
		phase_override: String = "") -> String:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var game_now := FarmWeather.game_unix(
		now, meta.season_start_unix)
	var clock := SeasonClock.at(now)
	var season_game_start := FarmWeather.game_unix(
		meta.season_start_unix, meta.season_start_unix) \
		+ int(clock.week) \
		* FarmWeather.GAME_DAYS_PER_SEASON \
		* FarmWeather.DAY_SEC
	var day_in_season := clampi(
		(game_now - season_game_start)
		/ FarmWeather.DAY_SEC + 1, 1,
		FarmWeather.GAME_DAYS_PER_SEASON)
	var t := Time.get_datetime_dict_from_unix_time(game_now)
	var phase := phase_override
	if phase == "":
		phase = FarmWeather.phase_of(
			FarmWeather.game_hour(now,
				meta.season_start_unix))
	var weather := weather_override
	if weather == "":
		weather = FarmWeather.weather_for(meta.world_seed,
			FarmWeather.day_index(game_now))
	return "%s %s · Day %d · %02d:%02d %s %s · %s %s · Mail %d" % [
		str(clock.season).capitalize(), clock.month_name,
		day_in_season, int(t.hour), int(t.minute),
		PHASE_ICONS.get(phase, ""), phase.capitalize(),
		WEATHER_ICONS.get(weather, ""),
		weather.capitalize(),
		Mailbox.unread_count(meta.mail)]

static func _left_text(until: int, _death_only: bool,
		now: int) -> String:
	return "%dm left" % maxi(1,
		int(ceil((until - now) / 60.0)))

static func _effect_text(e: Dictionary) -> String:
	var bits: Array[String] = []
	if float(e.get("damage", 0.0)) > 0.0:
		bits.append("+%d%% damage" % roundi(
			float(e["damage"]) * 100.0))
	if float(e.get("heal", 0.0)) > 0.0:
		bits.append("+%d%% healing" % roundi(
			float(e["heal"]) * 100.0))
	if float(e.get("haste", 0.0)) > 0.0:
		bits.append("+%d%% haste" % roundi(
			float(e["haste"]) * 100.0))
	return ", ".join(bits)

## Buffs on you, named with what they do and how long
## they run: meal, battle elixir, recipe. Expired
## clocks never list. This is the before-battle check.
static func _elixir_effect(meta) -> Dictionary:
	var out := {"damage": 0.15, "heal": 0.0, "haste": 0.15}
	for a in meta.active_elixir_affixes:
		for key in out:
			out[key] = float(out[key]) + float(a.get(key, 0.0))
	return out

static func buff_lines(meta, now: int = -1) -> Array:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var lines: Array[String] = []
	if meta.active_food != "" \
			and meta.active_food_until > now:
		var tier: Dictionary = Foods.TIERS.get(
			meta.active_food, {})
		var title := str(tier.get("title",
			meta.active_food.capitalize()))
		lines.append("🍽️ %s %s: %s · %s" % [
			FarmRecipes.item_label({"rarity": meta.active_food_rarity, "affixes": meta.active_food_affixes}), title,
			_effect_text(Foods.effect(meta.active_food, meta.active_food_affixes)),
			_left_text(meta.active_food_until,
				meta.active_food_death_only, now)])
	if meta.battle_elixir_active(now):
		lines.append(
			"⚗️ %s Battle Elixir: %s · %s" % [
				FarmRecipes.item_label({"rarity": meta.active_elixir_rarity, "affixes": meta.active_elixir_affixes}),
				_effect_text(_elixir_effect(meta)),
				_left_text(meta.active_elixir_until,
				meta.active_elixir_death_only, now)])
	if meta.active_recipe != "" \
			and meta.active_recipe_until > now:
		var r := FarmRecipes.recipe(meta.active_recipe)
		if not r.is_empty():
			lines.append("%s %s %s%s: %s · %s" % [
				str(r.get("icon", "🍞")),
				FarmRecipes.item_label({"rarity": meta.active_recipe_rarity, "affixes": meta.active_recipe_affixes}),
				str(r.get("title", meta.active_recipe)),
				" ✦" if meta.active_recipe_synergy else "",
				("fishing: bites quicker, better fish"
					if meta.active_recipe == "fishing_meal"
					else _effect_text(FarmRecipes.effect(
					meta.active_recipe,
					meta.active_recipe_synergy, meta.active_recipe_affixes))),
				_left_text(meta.active_recipe_until,
					false, now)])
	return lines

static func data(meta, now: int = -1,
		weather_override: String = "",
		phase_override: String = "") -> Dictionary:
	return {"name": meta.farm_name,
		"calendar": calendar_line(meta, now,
			weather_override, phase_override),
		"buffs": buff_lines(meta, now)}
