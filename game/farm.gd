extends Node3D
## Homestead Farm scene. The ground is the shared Heightmap (see
## farm_layout.gd for the pads, plot grid, pond and pier); this file
## dresses it, wires the player, and runs the plot/fishing/mail
## interactions. Everything sits on terrain height queries, there are
## no hand-placed ground boxes and no player y patches.
var player: CharacterBody3D
var cam: Camera3D
var meta = preload("res://game/meta.gd").new()
var status: Label
## No bottom slot buttons (Micheal redesign): the seed picked in
## the bag stays in hand, actions are contextual by plot stage,
## top HUD carries seed count, blue water bar, hoe timer bar.
var hand_seed := "herb"
var hud_seed_row: HBoxContainer
var hud_seed_chips := {}
var hud_bait_row: HBoxContainer
var hud_bait_chips := {}
var _farm_sound: Node
var last_koi_sound := ""
var shop_b: Button
var _mastery_trade_uid := ""
var rewards_b: Button
var rewards_panel: PanelContainer
var rewards_open := false
var rewards_sub: Label
var ad_gold_b: Button
var ad_gems_b: Button
var ad_boost_b: Button
var ad_fishing_b: Button
var ad_meals_b: Button
var hud_water: ProgressBar
var hud_hoe: ProgressBar
var hud_water_icon: TextureRect
var hud_farm_element: PanelContainer
var hud_action_fill: StyleBoxFlat
var hud_hoe_icon: TextureRect
var hud_rod_icon: TextureRect
var _spawn_save_t := 0.0
var hoe: Node3D
var hoe_anim = HoeTendAnim.new()
var fishing_pose = FishingPose.new()
var watering_pose = WateringPose.new()
var tool: Node3D
var tool_name := ""
var tool_t := 0.0
var tend_plot := -1
var tend_anchor := Vector3.ZERO
const TEND_TOLERANCE := 2.5 ## tiny move/spin ok, farther stops
var tend_t := 0.0
var tend_start_unix := 0.0
var water_plot := -1
var water_anchor := Vector3.ZERO
var water_t := 0.0
var water_start_unix := 0.0
var _clock_tick := 0.0
const BIG_BUCKET_GOLD := 600
const BIG_BUCKET_PREMIUM := 25 ## gold + premium, no embers
const SHOP_HOE_GOLD := 1000
const SHOP_HOE_PREMIUM := 40 ## gold + premium, no embers

## Tend ladder (Micheal): base hoe by season, spring 40s,
## summer 30s, autumn 35s, winter 45s. Shop hoe flat -10s all
## seasons, legendary epic hoe -50% base. Weather nudges it, rain faster, storm
## slower. Night never affects hoeing: phase excluded.
const TEND_BY_SEASON := {"spring": 40.0, "summer": 30.0,
	"autumn": 35.0, "winter": 45.0}
var _meta_loaded := false
func _notification(what: int) -> void:
	# Focus loss / app pause: release touch and save, so an OS
	# kill in the background cannot roll the farm back to the
	# last action that happened to save. Guarded on load: meta
	# exists from declaration, and saving defaults before
	# _ready loads would overwrite the real save.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		if touch:
			touch.release_all()
		if _meta_loaded:
			# Logoff position exact (Micheal 09:48):
			# spawn first, then meta, never stale.
			_save_farm_spawn()
			meta.save_meta()
	# Android back stack (round twenty-eight): PC
	# terminal/game, then bag/mail panel, then
	# Rewards, then hub. Back used to leave the farm
	# with panels open, ignoring farm_pc.back().
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if farm_pc != null and farm_pc.mode != "farm":
			farm_pc.back()
		elif bag_panel != null \
				and is_instance_valid(bag_panel) \
				and bag_panel.visible:
			bag_panel.visible = false
		elif rewards_open:
			_toggle_rewards()
		else:
			get_tree().change_scene_to_file(
				"res://game/hub.tscn")

func tend_seconds() -> float:
	var season := FarmWeather.season_of_day(farm_day)
	var seconds := TendLadder.seconds(season, weather, meta.hoe_tier, meta.has_epic_hoe)
	if meta.ad_boost_active():
		var weather_mult := clampf(Growth.weather_mult(weather), 0.75, 1.5)
		var seasonal := float(TendLadder.TEND_BY_SEASON.get(season, 40.0))
		seconds = minf(seconds, seasonal * 0.5 / weather_mult)
	return seconds
const SEED_TYPES := ["herb", "swift_mint", "frost_mint",
	"gold_wheat", "ember_pepper", "shadow_cap"]
const BAIT_TYPES := ["bread", "worm", "glow_grub",
	"koi_lure"]
## Per-seed HUD icon: bag click swaps the icon up top.
const SEED_ICONS := {"herb": "🌿", "swift_mint": "💨",
	"frost_mint": "❄️", "gold_wheat": "🌾",
	"ember_pepper": "🌶️", "shadow_cap": "🍄"}
var touch
var cam_yaw := 0.0
var cam_dist := 6.0
var _sensitivity := 1.0
var _reduce_motion := false
var _texture_quality := "ultra"

## Farm reads the same settings matches do: quality
## tier and look sensitivity are the player's, not
## hardcoded ultra / double-speed drag.
func _apply_farm_settings(res: Resource) -> void:
	if res == null:
		return
	_sensitivity = clampf(float(res.get("sensitivity")), 0.25, 2.0)
	_reduce_motion = bool(res.get("reduce_motion"))
	_texture_quality = ["best", "ultra", "maximum"][
		clampi(int(res.get("quality")), 0, 2)]
	Textures.set_quality(_texture_quality)
const FarmWeather := preload("res://game/farm_weather.gd")
const ShopAssistAddon := preload("res://addons/shop_assist/shop_assist.gd")
const RelicMastery := preload(
	"res://game/relic_mastery.gd")
const GearAffixes := preload(
	"res://game/gear_affixes.gd")
const RunEconomy := preload("res://game/run_economy.gd")
const FarmLayout := preload("res://game/farm_layout.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const Mailbox := preload("res://game/mailbox.gd")
const MailboxGrants := preload("res://game/mailbox_grants.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
const Pests := preload("res://game/farm_pests.gd")
const Digest := preload("res://game/mailbox_digest.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const PondContext := preload("res://game/pond_context.gd")
const ActSeeds := preload("res://game/act_seeds.gd")
const PondAdapter := preload("res://game/fishing_pond_adapter.gd")
const FishingSelection := preload("res://game/fishing_selection.gd")
const FarmInterior := preload("res://game/farm_interior_visuals.gd")
const FarmPc := preload("res://game/farm_pc.gd")
const Textures := preload("res://addons/skins/textures.gd")
const ToolPoses := preload("res://addons/anim/tool_poses.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const RivalState := preload("res://game/rival_state.gd")
const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")
const RelicSynergy := preload("res://game/relic_synergy.gd")
const FarmSeasonDecor := preload("res://game/farm_season_decor.gd")
const PremiumCatalog := preload(
	"res://addons/premium_catalog/premium_catalog.gd")
## Round166: catalog premium kit instance, shipped
## decoration prices/placements/rim/slot defaults exact.
var _premium_catalog := PremiumCatalog.new()
const PremiumDecorations := preload(
	"res://addons/premium_decorations/premium_decorations.gd")
const Fishing := preload("res://game/fishing.gd")
const FishingEpic := preload("res://game/fishing_epic.gd")
const BerryBushes := preload("res://game/berry_bushes.gd")
const TendLadder := preload("res://game/tend_ladder.gd")
const SeasonVisuals := preload("res://game/farm_season_visuals.gd")
const WeatherFx := preload("res://game/weather_fx.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
const RoofTint := preload("res://game/roof_season_tint.gd")
const Accum := preload("res://game/season_accumulation.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const CookingStations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
const FarmPaths := preload(
	"res://game/farm_path_routes.gd")
const FarmStatus := preload("res://game/farm_status.gd")
const FarmStatusPanel := preload(
	"res://addons/farm_status_panel/farm_status_panel.gd")
const HoeTendAnim := preload(
	"res://addons/hoe_tend_anim/hoe_tend_anim.gd")
const FishingPose := preload(
	"res://addons/fishing_pose/fishing_pose.gd")
const WateringPose := preload(
	"res://addons/watering_pose/watering_pose.gd")
const EdgeSmoke := preload(
	"res://addons/edge_smoke/edge_smoke.gd")
var farm_day := 0
var weather := "clear"
var weather_tomorrow := "clear" ## heat lightning signals this
var phase := "day"
var mailbox_pos := Vector3(FarmLayout.MAILBOX_AT.x, 0,
	FarmLayout.MAILBOX_AT.y)
var layout: Dictionary = {}
var terrain: RefCounted
var plot_pos: Array = []      ## Vector3 per plot, ground height included
var crop_nodes: Array = []    ## Node3D or null per plot
var crop_stage: Array = []    ## stage string currently built per plot
var crop_refs: Array = []     ## PlotStageVisuals refs per plot
var fert_nodes: Array = []    ## white fertilizer stones per plot or null
var berry_nodes: Array = []
var pest_nodes: Array = []    ## pest marker per plot or null
var timer_bars: Array = []    ## floating 24h clock bar per plot
var pond_refs: Dictionary = {}
var pond
var gear_ui
var hud_prompt: Label
var bobber: Node3D
var farm_panel: Dictionary = {}
var edge_smoke_refs: Array = []
var reel_bar: ProgressBar
var cast_bar: Control
var cast_marker: ColorRect
var cast_good_zone: ColorRect
var cast_great_zone: ColorRect
var cast_word: Label
var fish_shadow: Node3D
var shadow_blob: MeshInstance3D
var fish_jump: MeshInstance3D
var line_mesh: MeshInstance3D
var ripples: Array = []
var catch_label: Label
var caught_name: Label
var _catch_t := 0.0
var _ripple_t := 0.0
var _fish_anchor := Vector3.INF
var _pole_lift := 0.0 ## 0 horizontal settle, 1 pulled up 90
var _haptic_t := 0.0
var _last_pond_state := "idle"
var interior_refs: Dictionary = {}
var cooking_refs: Dictionary = {}
var cooking_spots: Dictionary = {}
var path_refs: Dictionary = {}
var structure_refs: Dictionary = {}
var decor_refs: Dictionary = {}
## Premium decorations: touch to pick up, drag to drop
## where you want, turn with the place bar (Micheal
## 2026-12-22). Placement persists in meta.
var decor_nodes: Dictionary = {}
var decor_selected := ""
var _decor_dragging := false
var _decor_grab_offset := Vector2.ZERO
var _decor_bar: PanelContainer
var _decor_bar_name: Label
var _decor_ring: MeshInstance3D
var _decor_lock_b: Button
var _decor_season := ""
var _sun: DirectionalLight3D
var _sky_hour := 8.0 ## live game hour, daylight arc
var _env_res: Environment
var _rain_fx: GPUParticles3D
var _rain_pm: ParticleProcessMaterial
var _rain_quad: QuadMesh
var _rain_mat: StandardMaterial3D
var _precip_key := ""
var _lightning_flash := 0.0
var _lightning_next := 4.0
var _flash_again := -1.0 ## double-strike second flash timer
var _thunder_delay := -1.0 ## flash-to-thunder distance timer
var _thunder_db := 0.0
var _ground_mat: StandardMaterial3D
var _season_fx: GPUParticles3D
var _season_fx_kind := ""
var _roof_nodes: Array = []
var _cloud_fx: GPUParticles3D
var _rain_sfx: AudioStreamPlayer
var _rain_sfx_b: AudioStreamPlayer ## loop overlap voice
var _rain_on := false
var _rain_active_b := false
var _rain_loop_t := 0.0
var _rain_loop_len := 0.0
var _rain_fading := false
var _rain_base_db := 0.0
var _thunder_sfx: AudioStreamPlayer
var farm_pc: Node3D
var _farm_music: AudioStreamPlayer
var pond_pos := Vector3.ZERO
var ui: CanvasLayer
var _t := 0.0

func _ready() -> void:
	_apply_farm_settings(
		load("res://addons/save/settings.gd").load_and_apply())
	var music := AudioStreamPlayer.new()
	_farm_music = music
	music.bus = "Music"
	add_child(music)
	if ResourceLoader.exists("res://assets/audio/SG_Farm.mp3"):
		music.stream = load("res://assets/audio/SG_Farm.mp3")
		music.play()
		music.finished.connect(func(): get_tree().create_timer(30.0).timeout.connect(func(): music.play()))
	process_priority = 100 ## after LimbAnim, arms pose sticks
	meta.load_meta()
	_meta_loaded = true
	# Epic gifts: weekly-friend legendary in meta is the
	# sole grantor (Dec 18 law, one per week). The old farm
	# loop granted all five at ally 800 and undercut it.
	get_tree().quit_on_go_back = false
	# ESDF primary, WASD fallback, same schema as matches:
	# farm movement was touch-only (diagnostic P1).
	InputCompliance.apply_all(InputCompliance.load_bindings(),
		InputCompliance.load_pad())
	while meta.farm_plots.size() < meta.plot_count:
		meta.farm_plots.append({"state": "empty", "planted_at": 0})
	var now := int(Time.get_unix_time_from_system())
	if meta.season_start_unix <= 0:
		meta.season_start_unix = now
	SeasonClock.set_spring_start(meta.season_start_unix)
	var game_now := FarmWeather.game_unix(now, meta.season_start_unix)
	farm_day = FarmWeather.day_index(game_now)
	weather = FarmWeather.weather_for(meta.world_seed, farm_day)
	weather_tomorrow = FarmWeather.weather_for(
		meta.world_seed, farm_day + 1)
	var hour := FarmWeather.game_hour(now, meta.season_start_unix)
	phase = FarmWeather.phase_of(hour)
	RivalFarms.accrue(meta.rival_state, int(meta.world_seed), farm_day)
	Mailbox.daily(meta.mail, meta.rival_state, farm_day,
		weather_tomorrow)
	# Prestige tier 3+ daily gift chance, seeded per day; the
	# enqueue dedupe (sender+kind+day) latches it to once a day.
	if meta.prestige_gift_roll(farm_day) \
			and Mailbox.enqueue(meta.mail, "Prestige", "gift", farm_day,
					"A Gilded Heartseed, for the road you have walked."):
			meta.gift_stock["heartseed"] = \
				int(meta.gift_stock.get("heartseed", 0)) + 1
	# Legacy clock states normalize onto the stage
	# looks on entry, so a crop stuck "growing" becomes
	# seeded/watered and can move.
	_migrate_plot_states(now)
	_apply_weather_to_plots()
	for entry in Digest.digest(meta.rival_state, int(meta.world_seed), farm_day).mail:
		Mailbox.enqueue(meta.mail, str(entry.sender), str(entry.kind),
			int(entry.day), str(entry.body))
	pond = PondAdapter.new(int(meta.world_seed),
		{"fish_casts": meta.fish_casts,
		"casts_since_koi": meta.casts_since_koi,
		"bait_stock": meta.bait_stock, "fish_log": meta.fish_log})
	gear_ui = FishingSelection.new(pond, meta.fishing_shop)
	pond.rod_id = FishingEpic.best_rod(meta.has_epic_rod, meta.has_heartwood_rod, pond.rod_id)
	pond.rare_fish = bool(FarmWeather.effects(weather, phase).rare_fish)
	# Outside signed grants land in the mailbox on farm
	# entry (round sixty-one); claim buttons in the panel.
	meta.import_mail_grants(farm_day)
	meta.save_meta()
	_build_sky(hour)
	_build_world()
	_build_player()
	_build_ui()
	_refresh_crops()
	if _weather_note != "":
		_say(_weather_note)

## The grow clock starts at watering (Micheal
## 2026-12-23 order: tend bare, plant, water, timer).
## One seam stamps the clock fields every watering
## path shares: manual can, rain at planting, rain
## after planting, sprinkler, legacy migration.
func _start_grow_clock(plot: Dictionary, now_unix: int,
		span: int = PlotStages.HALF_GROW_SECONDS) -> void:
	plot["half_at"] = now_unix
	plot["grow_span"] = span
	plot["sprinkler_clock"] = \
		span == PlotStages.HALF_GROW_SECONDS / 2
	plot["tend_cuts"] = 0
	plot["tend_cut_total"] = 0.0
	plot["rain_cuts"] = 0
	plot["rain_bonus"] = 0.0
	plot["rain_credited_unix"] = 0
	plot["rain_credited_day"] = -1
	plot.erase("growth_banked")
	plot.erase("growth_anchor")

## Entry migration for intermediate plot states.
## Bare, prepared, and dry seeded keep their place
## in the new order. A legacy watered plot waited
## for a tend to start its clock under the old
## order; watering starts the clock now, so its
## timer starts on entry, nothing lost.
func _migrate_plot_states(now_unix: int) -> void:
	for p in meta.farm_plots:
		p.state = PlotStages.stage_for(p)
		if str(p.state) == "watered" \
				and int(p.get("half_at", 0)) <= 0:
			_start_grow_clock(p, now_unix)

## Weather lands on the plots: rain waters seeded plots for free,
## pests roll per planted plot (seeded, once per day), storm and
## fog breed blight. Stored on the plot; tend clears, harvest pays.
var _weather_note := ""
var _calendar_minute := -1
var _last_say := ""
## now_unix injectable so pins place the clock inside a seeded
## rain window deterministically instead of depending on the
## wall clock the test happens to run at.
func _apply_weather_to_plots(now_unix: int = -1) -> bool:
	var watered := 0
	var pested := 0
	var rain_boosted := 0.0
	if now_unix < 0:
		now_unix = int(Time.get_unix_time_from_system())
	var game_now := FarmWeather.game_unix(now_unix, meta.season_start_unix)
	for i in meta.farm_plots.size():
		var plot: Dictionary = meta.farm_plots[i]
		# Rain bonus by the hour, offline included: a rain day is
		# a seeded 3-10h shower, bonus accrues per rain hour the
		# half-grown plot actually sat through, capped 20% total.
		# A week of rain is many small credits, never one lump.
		if str(plot.state) in ["watered", "half"]:
			var from_unix := maxi(int(plot.get("half_at", now_unix)),
				int(plot.get("rain_credited_unix", 0)))
			var hours := FarmWeather.rain_hours_between(
				int(meta.world_seed),
				FarmWeather.game_unix(from_unix, meta.season_start_unix), game_now)
			var bonus := minf(float(plot.get("rain_bonus", 0.0))
				+ hours * PlotStages.RAIN_CUT_PER_HOUR, PlotStages.RAIN_CUT_CAP)
			rain_boosted += bonus - float(plot.get("rain_bonus", 0.0))
			plot["rain_bonus"] = bonus
			plot["rain_credited_unix"] = now_unix
		# Rain waters a seeded plot only for rain that
		# fell while it sat seeded: the old day-so-far
		# window watered afternoon plantings for a
		# morning shower that ended before planting.
		if str(plot.state) == "seeded" and FarmWeather.rain_hours_between(
				int(meta.world_seed),
				FarmWeather.game_unix(
					maxi(int(plot.get("planted_at", 0)),
						now_unix - FarmWeather.DAY_SEC),
					meta.season_start_unix),
				game_now) > 0.0:
			plot.state = "watered"
			plot["watered"] = true
			# Rain after planting is the watering:
			# the timer starts when it lands here.
			_start_grow_clock(plot, now_unix)
			watered += 1
		# Legacy pested plot with no banked segment: bank
		# where it stands so it never rewinds further.
		if str(plot.state) in ["watered", "half"] \
				and plot.get("pest") is Dictionary \
				and int(plot.get("growth_anchor", 0)) <= 0:
			PlotStages.bank_growth(plot, now_unix)
		if str(plot.state) in ["seeded", "watered", "half"] \
				and int(plot.get("pest_day", -1)) != farm_day:
			plot["pest_day"] = farm_day
			var event := Pests.event_for_day(int(meta.world_seed), i, farm_day, phase)
			if not event.is_empty() and not (plot.get("pest") is Dictionary):
				# Bank growth before the pest rate applies:
				# landing slows forward, never rewinds.
				PlotStages.bank_growth(plot, now_unix)
				plot["pest"] = event
				pested += 1
		meta.farm_plots[i] = plot
	var bits: Array = []
	if watered > 0:
		bits.append("Rain watered %d plot(s)." % watered)
	if rain_boosted > 0.001:
		bits.append("Rain cut grow time by %d%% while you were gone." % int(rain_boosted * 100.0))
	if pested > 0:
		var names: Array = []
		for j in meta.farm_plots.size():
			if meta.farm_plots[j].get("pest") is Dictionary:
				names.append(str(j + 1))
		bits.append("🐛 Pests on plot(s) %s. Tend to clear." % ", ".join(names))
	if weather == "storm":
		bits.append("Storm day. Plots stall, rare fish bite.")
	_weather_note = " ".join(bits)
	return watered > 0 or rain_boosted > 0.001 or pested > 0

func _build_sky(hour: float) -> void:
	_sky_hour = hour
	var daylight := FarmWeather.daylight_at(hour, weather)
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(float(daylight["pitch"]),
		float(daylight["yaw"]), 0)
	sun.light_energy = float(daylight["sun"])
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = daylight["sky"]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.75)
	# Micheal: night 1am way too bright. Proper darkness,
	# barely see besides flickering lights, still playable.
	e.ambient_light_energy = float(daylight["ambient"])
	_env_res = e
	env.environment = e
	add_child(env)
	_build_rain_fx()

## Rain visible falling day/night (Micheal): particle sheet over
## the farm. Lite rain and storm are different sheets now
## (weather_fx spec): slower fall, shorter streaks, lite is
## sparse and quiet, winter precipitation is snow instead.
func _build_rain_fx() -> void:
	_rain_fx = GPUParticles3D.new()
	_rain_fx.amount = 1400
	# Default particle AABB is 8m: emitter at y14 culled by
	# camera frustum, rain sound with no rain (Micheal).
	_rain_fx.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	_rain_fx.local_coords = false
	_rain_fx.position = Vector3(0, 14, 0)
	_rain_pm = ParticleProcessMaterial.new()
	_rain_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_rain_pm.emission_box_extents = Vector3(28, 1, 28)
	_rain_pm.direction = Vector3(0.12, -1, 0)
	_rain_pm.gravity = Vector3.ZERO
	_rain_fx.process_material = _rain_pm
	_rain_quad = QuadMesh.new()
	_rain_mat = StandardMaterial3D.new()
	_rain_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	_rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_rain_quad.material = _rain_mat
	_rain_fx.draw_pass_1 = _rain_quad
	add_child(_rain_fx)
	_precip_key = ""
	_apply_precip()
	_build_cloud_fx()
	_build_weather_sfx()

## Push the current weather/season precip spec onto the sheet.
## Cheap key check so _sky_fx can call it every frame.
func _apply_precip() -> void:
	if not _rain_fx:
		return
	var season := FarmWeather.season_of_day(farm_day)
	var key := weather + "/" + season
	if key == _precip_key:
		return
	_precip_key = key
	var spec := WeatherFx.rain_spec(weather, season)
	_rain_fx.emitting = bool(spec.emitting)
	if not bool(spec.emitting):
		return
	_rain_fx.amount_ratio = float(spec.amount_ratio)
	_rain_fx.lifetime = float(spec.lifetime)
	_rain_fx.preprocess = float(spec.lifetime) * 0.5
	_rain_pm.initial_velocity_min = float(spec.vel_min)
	_rain_pm.initial_velocity_max = float(spec.vel_max)
	_rain_quad.size = Vector2(float(spec.width), float(spec.streak))
	_rain_mat.albedo_color = Color(0.8, 0.9, 1.0, float(spec.alpha))

## Dark storm clouds overhead, drifting, storm darkest.
func _build_cloud_fx() -> void:
	_cloud_fx = GPUParticles3D.new()
	_cloud_fx.amount = 60
	_cloud_fx.lifetime = 24.0
	_cloud_fx.visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	_cloud_fx.position = Vector3(0, 26, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(34, 1, 34)
	pm.direction = Vector3(1, 0, 0.2)
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3.ZERO
	_cloud_fx.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(16, 7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.08, 0.09, 0.14, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	_cloud_fx.draw_pass_1 = quad
	_cloud_fx.emitting = weather in ["rain", "storm", "fog"]
	add_child(_cloud_fx)

## Rain loop + thunder, sfx slider volume. The rain loop is
## two voices overlapping by 0.3s (Micheal): the next voice
## starts 0.3s before the current ends and they crossfade,
## so the seam never clicks. Stream loop stays OFF; the
## overlap machine in _tick_rain_loop owns looping.
func _build_weather_sfx() -> void:
	# Rain/thunder ride the SFX bus (diagnostic: they
	# bypassed it on Master, so the settings SFX slider
	# never touched weather). The bus carries the volume;
	# baking sfx_volume into volume_db too would count it
	# twice, so base is unity and lite/storm offsets ride
	# on top.
	_rain_base_db = 0.0
	load("res://addons/save/settings.gd").ensure_buses()
	var rain_stream: AudioStream = null
	if ResourceLoader.exists("res://assets/audio/SG_Rain.mp3"):
		rain_stream = load("res://assets/audio/SG_Rain.mp3")
		if rain_stream is AudioStreamMP3:
			rain_stream.loop = false
		_rain_loop_len = rain_stream.get_length()
	_rain_sfx = AudioStreamPlayer.new()
	_rain_sfx.bus = "SFX"
	_rain_sfx.stream = rain_stream
	_rain_sfx.volume_db = _rain_base_db
	add_child(_rain_sfx)
	_rain_sfx_b = AudioStreamPlayer.new()
	_rain_sfx_b.bus = "SFX"
	_rain_sfx_b.stream = rain_stream
	_rain_sfx_b.volume_db = _rain_base_db
	add_child(_rain_sfx_b)
	_thunder_sfx = AudioStreamPlayer.new()
	_thunder_sfx.bus = "SFX"
	_thunder_sfx.volume_db = _rain_base_db
	if ResourceLoader.exists("res://assets/audio/SG_Lightning.mp3"):
		_thunder_sfx.stream = load("res://assets/audio/SG_Lightning.mp3")
	add_child(_thunder_sfx)

func _rain_voice(active_b: bool) -> AudioStreamPlayer:
	return _rain_sfx_b if active_b else _rain_sfx

## Rain audio state machine: lite quieter than storm, voices
## overlap RAIN_LOOP_OVERLAP at the seam, off stops both.
## Winter precip is snow, so no rain audio there either.
func _tick_rain_loop(delta: float) -> void:
	if not _rain_sfx or not _rain_sfx.stream:
		return
	var season := FarmWeather.season_of_day(farm_day)
	var spec := WeatherFx.rain_spec(weather, season)
	if not bool(spec.emitting):
		if _rain_on:
			_rain_on = false
			_rain_fading = false
			if is_inside_tree():
				_rain_sfx.stop()
				_rain_sfx_b.stop()
		return
	var target_db := _rain_base_db + float(spec.volume_db)
	if not _rain_on:
		_rain_on = true
		_rain_active_b = false
		_rain_fading = false
		_rain_loop_t = 0.0
		_rain_sfx.volume_db = target_db
		if is_inside_tree():
			_rain_sfx.play()
		return
	_rain_loop_t += delta
	var overlap := WeatherFx.RAIN_LOOP_OVERLAP
	if not _rain_fading and _rain_loop_len > overlap \
			and _rain_loop_t >= _rain_loop_len - overlap:
		_rain_fading = true
		var incoming := _rain_voice(not _rain_active_b)
		incoming.volume_db = target_db - 60.0
		if is_inside_tree():
			incoming.play()
	if _rain_fading:
		var t := clampf((_rain_loop_t - (_rain_loop_len - overlap))
			/ overlap, 0.0, 1.0)
		var gains := WeatherFx.loop_gains(t)
		_rain_voice(_rain_active_b).volume_db = target_db \
			+ linear_to_db(maxf(float(gains[0]), 0.001))
		_rain_voice(not _rain_active_b).volume_db = target_db \
			+ linear_to_db(maxf(float(gains[1]), 0.001))
		if t >= 1.0:
			if is_inside_tree():
				_rain_voice(_rain_active_b).stop()
			_rain_active_b = not _rain_active_b
			_rain_fading = false
			# Incoming voice already played the overlap span.
			_rain_loop_t = overlap
	else:
		_rain_voice(_rain_active_b).volume_db = target_db

## Seasonal visuals: ground tint by season progress, snow/leaves
## falling particles, sound hook id ready for Micheal mp3s.
func _apply_season_visuals() -> void:
	var season := FarmWeather.season_of_day(farm_day)
	var season_day := posmod(farm_day - FarmWeather.spring_start_day(), 84)
	if _ground_mat:
		_ground_mat.albedo_color = Accum.blended_ground_tint(season, season_day)
	_apply_roof_tint(season, season_day)
	var spec := SeasonVisuals.particles_for(season, weather)
	# Key carries weather: winter snow amount follows the day.
	var fx_key := str(spec.kind) + "/" + weather
	if fx_key == _season_fx_kind:
		return
	_season_fx_kind = fx_key
	if _season_fx:
		_season_fx.queue_free()
		_season_fx = null
	if int(spec.amount) <= 0:
		return
	_season_fx = GPUParticles3D.new()
	_season_fx.amount = int(spec.amount)
	_season_fx.lifetime = 4.0
	_season_fx.preprocess = 2.0 # half: ages spread, already falling
	_season_fx.visibility_aabb = AABB(Vector3(-40, -20, -40),
		Vector3(80, 40, 80))
	# Low emitter: camera sits ~5m up, a 12m sheet falls
	# through the top of frame unseen (eyes-on root).
	_season_fx.position = Vector3(0, 7.5, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 1, 28)
	pm.direction = Vector3(0.25, -1, 0.1)
	pm.initial_velocity_min = float(spec.speed) * 0.7
	pm.initial_velocity_max = float(spec.speed) * 1.3
	pm.gravity = Vector3.ZERO
	if spec.has("scale_min"):
		# Snow: different sized squares, drifting in clumps.
		# Tighter box than leaves so flakes read on camera.
		pm.emission_box_extents = Vector3(20, 1, 20)
		pm.scale_min = float(spec.scale_min)
		pm.scale_max = float(spec.scale_max)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.6
		pm.turbulence_noise_scale = 2.0
	_season_fx.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * float(spec.size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = spec.color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	_season_fx.draw_pass_1 = quad
	if spec.has("clump_size"):
		# Second smaller square clamped offset on every flake:
		# same particle, two squares stuck together.
		_season_fx.draw_passes = 2
		var clump := QuadMesh.new()
		clump.size = Vector2.ONE * float(spec.clump_size)
		clump.center_offset = spec.clump_offset
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		var cc: Color = spec.color
		cmat.albedo_color = Color(cc.r, cc.g, cc.b,
			float(spec.clump_alpha))
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		clump.material = cmat
		_season_fx.draw_pass_2 = clump
	add_child(_season_fx)

## Roof tint wired into structures: snow caps scale/visible by
## cover ramp, roof materials tinted seasonally.
func _apply_roof_tint(season: String, season_day: int) -> void:
	if _roof_nodes.is_empty():
		for node in find_children("*Roof*", "MeshInstance3D", true, false):
			_roof_nodes.append(node)
	var cover := RoofTint.snow_cover(season, season_day)
	if season == "winter":
		cover = Accum.snow_cover(int(meta.world_seed),
			farm_day - season_day, season_day)
	meta.season_accum = {"season": season, "season_day": season_day,
		"snow_cover": cover, "leaf_cover": Accum.leaf_cover(season, season_day),
		"flower_density": Accum.flower_density(season, season_day)}
	var tint := RoofTint.roof_tint(season, season_day)
	for node in _roof_nodes:
		if not is_instance_valid(node):
			continue
		if str(node.name).begins_with("SnowRoof"):
			node.visible = cover > 0.02
			node.scale.y = maxf(cover, 0.02)
		var mat: Material = node.get_surface_override_material(0)
		if mat == null and node.mesh:
			mat = node.mesh.surface_get_material(0)
		if mat is StandardMaterial3D:
			if not node.has_meta("roof_mat_own"):
				mat = mat.duplicate()
				node.set_surface_override_material(0, mat)
				node.set_meta("roof_mat_own", true)
				node.set_meta("roof_base_albedo", mat.albedo_color)
			var base: Color = node.get_meta("roof_base_albedo", Color.WHITE)
			mat.albedo_color = Color(base.r * tint.r, base.g * tint.g,
				base.b * tint.b, base.a)

func weather_sound_id() -> String:
	return SeasonVisuals.sound_id(weather, FarmWeather.season_of_day(farm_day))

## Per-frame sky fx: night ambient stays low, precip sheet
## follows weather/season, lightning flash with fast decay,
## thunder timed after the flash, heat lightning the night
## before a storm.
func _sky_fx(delta: float) -> void:
	_apply_precip()
	if _rain_fx:
		# Emitter follows player snapped to grid: consistent
		# density over heightmap, no gaps, no swimming/popping.
		if player:
			var snap := 4.0
			_rain_fx.position = Vector3(
				snappedf(player.position.x, snap), 14.0,
				snappedf(player.position.z, snap))
	if _season_fx and player:
		var snap2 := 4.0
		_season_fx.position = Vector3(
			snappedf(player.position.x, snap2), 7.5,
			snappedf(player.position.z, snap2))
	if _cloud_fx:
		_cloud_fx.emitting = weather in ["rain", "storm", "fog"]
		if player:
			_cloud_fx.position = Vector3(snappedf(player.position.x, 8.0),
				26.0, snappedf(player.position.z, 8.0))
	# Daylight moves dynamically (Micheal round 132):
	# phase, sky, sun arc, and ambient follow the live
	# game hour every frame, blended, never snapped.
	phase = FarmWeather.phase_of(_sky_hour)
	var daylight := FarmWeather.daylight_at(_sky_hour, weather)
	if _env_res:
		_env_res.background_color = daylight["sky"]
	_tick_rain_loop(delta)
	var heat := WeatherFx.heat_lightning(weather,
		weather_tomorrow, phase)
	if weather == "storm" or heat:
		_lightning_next -= delta
		if _lightning_next <= 0.0:
			_lightning_next = WeatherFx.lightning_interval(
				heat, randf())
			if heat:
				# Distant silent flash: storm coming tomorrow.
				_lightning_flash = WeatherFx.HEAT_FLASH * (0.25 if _reduce_motion else 1.0)
			else:
				_lightning_flash = WeatherFx.STORM_FLASH * (0.25 if _reduce_motion else 1.0)
				if randf() < WeatherFx.DOUBLE_STRIKE_CHANCE:
					_flash_again = WeatherFx.DOUBLE_STRIKE_GAP
				# Thunder timed by distance, not simultaneous.
				_thunder_delay = WeatherFx.thunder_delay(randf())
				_thunder_db = WeatherFx.thunder_volume_db(
					_thunder_delay)
	if _flash_again >= 0.0:
		_flash_again -= delta
		if _flash_again < 0.0:
			_lightning_flash = maxf(_lightning_flash,
				WeatherFx.DOUBLE_STRIKE_STRENGTH)
	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay < 0.0 and _thunder_sfx \
				and _thunder_sfx.stream and is_inside_tree():
			_thunder_sfx.volume_db = _rain_base_db + _thunder_db
			_thunder_sfx.play()
	_lightning_flash = maxf(0.0, _lightning_flash - delta * 6.0)
	if _env_res:
		_env_res.ambient_light_energy = \
			float(daylight["ambient"]) \
			+ _lightning_flash * 1.6
	if _sun:
		_sun.rotation_degrees = Vector3(
			float(daylight["pitch"]),
			float(daylight["yaw"]), 0)
		_sun.light_energy = float(daylight["sun"]) \
			+ _lightning_flash * 2.5

# --- world ---------------------------------------------------------

func _build_world() -> void:
	layout = FarmLayout.build(int(meta.world_seed),
		meta.plot_count, meta.gift_field_unlocked)
	terrain = layout["terrain"]
	var ground_mat: StandardMaterial3D = Textures.material("grass", Color.WHITE, 0.32).duplicate()
	ground_mat.vertex_color_use_as_albedo = true
	_ground_mat = ground_mat
	_apply_season_visuals()
	terrain.build(self, ground_mat)
	_build_bounds()
	# Rising smoke past the rim (Micheal 2026-12-19):
	# the farm barrier reads like the match border,
	# not an invisible wall. Same toolkit, farm rim.
	# Catalog opts form (round173): farm alpha
	# 0.55 rides the color, look unchanged.
	edge_smoke_refs = EdgeSmoke.build(self,
		FarmLayout.SIZE * 0.5, 340, 52.0,
		{"color": Color(0.6, 0.65, 0.75, 0.55)})
	_build_pond()
	# Dock restored (Micheal 2026-12-19): plank pier
	# back over the water; the fake pink bobber was
	# pond dressing, not the dock.
	_build_pier()
	_build_field()
	structure_refs = FarmVisuals.build_structures(self, {"hut_at": FarmLayout.hut_at(),
		"forge_at": FarmLayout.forge_at(), "dock_at": null,
		"shop_unlocked": meta.shop_unlocked, "seed": int(meta.world_seed)})
	_build_hut_interior()
	_build_cooking_stations()
	_build_paths()
	_decor_season = SeasonClock.season_of(int(Time.get_unix_time_from_system()))
	decor_refs = FarmSeasonDecor.build(self, _decor_season, {"seed": int(meta.world_seed), "fence_rect": Rect2(FarmLayout.FIELD2_AT - Vector2(3.2, 3.2), Vector2(6.4, 6.4))})
	_build_mailbox()
	_build_premium_decorations()
	_build_dressing()
	_build_berry_bushes()
	for item in FarmLayout.scatter(terrain, int(meta.world_seed), layout["keepouts"]):
		var at: Vector3 = item["at"]
		if not path_refs.is_empty() \
				and not FarmPaths.clear_of_paths(
					Vector2(at.x, at.z), path_refs["routes"], 0.8):
			continue
		if item["kind"] == "tree":
			_tree(item["at"], float(item["scale"]))
		else:
			_rock(item["at"], float(item["scale"]), float(item["yaw"]))


## Premium decorations stand on the farm once owned,
## where Micheal put them. Sexy props from the
## premium_decorations addon, no collision, no power.
func _build_premium_decorations() -> void:
	var old := get_node_or_null("PremiumDecorations")
	if old:
		remove_child(old)
		old.free()
	decor_nodes.clear()
	decor_selected = ""
	_decor_dragging = false
	var root := Node3D.new()
	root.name = "PremiumDecorations"
	add_child(root)
	for id in meta.premium_decorations:
		if id not in _premium_catalog.decor_order:
			continue
		var prop: Node3D = PremiumDecorations.build(str(id))
		root.add_child(prop)
		decor_nodes[id] = prop
		var place: Dictionary = _premium_catalog.placement_for(
			str(id), meta.premium_decor_placements)
		_decor_place(str(id),
			Vector2(float(place["x"]), float(place["z"])),
			float(place["yaw"]), false)
	# Selection ring: gold, pulsing, only while placing.
	_decor_ring = MeshInstance3D.new()
	_decor_ring.name = "DecorSelectionRing"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.92
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 40
	ring_mesh.ring_segments = 8
	_decor_ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.8, 0.3)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.75, 0.25)
	ring_mat.emission_energy_multiplier = 0.9
	_decor_ring.material_override = ring_mat
	_decor_ring.visible = false
	add_child(_decor_ring)
	if _decor_bar:
		_decor_bar.visible = false

func _decor_base_y(at: Vector2) -> float:
	var y: float = terrain.height_at(at.x, at.y)
	# Dropped in the pond it floats on the water, his call.
	if at.distance_to(FarmLayout.POND_AT) < 4.2:
		y = maxf(y, FarmLayout.WATER_Y)
	return y

func _decor_place(id: String, at: Vector2, yaw: float,
		persist: bool) -> void:
	var node: Node3D = decor_nodes.get(id)
	if node == null:
		return
	at.x = clampf(at.x, -_premium_catalog.placement_rim,
		_premium_catalog.placement_rim)
	at.y = clampf(at.y, -_premium_catalog.placement_rim,
		_premium_catalog.placement_rim)
	yaw = wrapf(yaw, -PI, PI)
	node.position = Vector3(at.x, _decor_base_y(at), at.y)
	node.rotation.y = yaw
	meta.premium_decor_placements[id] = \
		{"x": at.x, "z": at.y, "yaw": yaw}
	if persist:
		meta.save_meta()
	if decor_selected == id:
		_decor_ring_follow()

func _decor_ring_follow() -> void:
	var node: Node3D = decor_nodes.get(decor_selected)
	if node == null or _decor_ring == null:
		return
	var r: float = float(PremiumDecorations.FOOTPRINT
		.get(decor_selected, 0.9)) + 0.25
	_decor_ring.scale = Vector3(r, 1.0, r)
	_decor_ring.position = node.position + Vector3(0, 0.07, 0)
	_decor_ring.visible = true

## Screen tap -> nearest decoration within a fat thumb
## radius of its body on screen. Claims the finger.
func _decor_pick_at(screen: Vector2) -> bool:
	if cam == null or decor_nodes.is_empty():
		return false
	if farm_pc != null and farm_pc.mode != "farm":
		return false
	if bag_panel != null and is_instance_valid(bag_panel) \
			and bag_panel.visible:
		return false
	var reach := 120.0 * clampf(
		get_viewport().get_visible_rect().size.y / 1080.0,
		0.6, 1.4)
	var best := ""
	var best_d := reach
	for id in decor_nodes:
		var node: Node3D = decor_nodes[id]
		var mid: Vector3 = node.position + Vector3(0,
			float(PremiumDecorations.HEIGHTS.get(id, 1.6))
			* 0.5, 0)
		if cam.is_position_behind(mid):
			continue
		var d := screen.distance_to(
			cam.unproject_position(mid))
		if d < best_d:
			best_d = d
			best = str(id)
	if best == "":
		return false
	if meta.premium_decor_locked:
		_say("%s is locked. Unlock decorations in your house to move it."
			% str(_premium_catalog.decorations[best]["title"]))
		return true ## claim the finger, move nothing
	decor_selected = best
	_decor_dragging = true
	var node2: Node3D = decor_nodes[best]
	_decor_grab_offset = _decor_ground_at(screen) \
		- Vector2(node2.position.x, node2.position.z)
	_decor_ring_follow()
	if _decor_bar:
		_decor_bar_name.text = str(_premium_catalog.decorations[best]["title"])
		_decor_bar.visible = true
	_say("%s: drag it where you want, turn it, Done."
		% str(_premium_catalog.decorations[best]["title"]))
	return true

func _decor_ground_at(screen: Vector2) -> Vector2:
	var origin := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	var node: Node3D = decor_nodes.get(decor_selected)
	var fallback := Vector2(node.position.x,
		node.position.z) if node else Vector2.ZERO
	if dir.y > -0.04:
		return fallback
	var at := fallback
	var y := _decor_base_y(at)
	for i in 3:
		var t := (y - origin.y) / dir.y
		if t <= 0.0:
			return fallback
		var hit := origin + dir * t
		at = Vector2(clampf(hit.x,
			-_premium_catalog.placement_rim,
			_premium_catalog.placement_rim),
			clampf(hit.z, -_premium_catalog.placement_rim,
				_premium_catalog.placement_rim))
		y = _decor_base_y(at)
	return at

func _decor_drag_to(screen: Vector2) -> void:
	if meta.premium_decor_locked:
		return
	if decor_selected == "" or not _decor_dragging:
		return
	var node: Node3D = decor_nodes[decor_selected]
	_decor_place(decor_selected,
		_decor_ground_at(screen) - _decor_grab_offset,
		node.rotation.y, false)
	node.position.y += 0.14 ## lifted while carried
	_decor_ring_follow()

func _decor_drop() -> void:
	if decor_selected == "":
		return
	_decor_dragging = false
	var node: Node3D = decor_nodes[decor_selected]
	_decor_place(decor_selected,
		Vector2(node.position.x, node.position.z),
		node.rotation.y, true)
	_say("%s placed. Turn it or tap Done."
		% str(_premium_catalog.decorations[decor_selected]
			["title"]))

func _decor_rotate(degrees: float) -> void:
	if meta.premium_decor_locked:
		return
	if decor_selected == "":
		return
	var node: Node3D = decor_nodes[decor_selected]
	_decor_place(decor_selected,
		Vector2(node.position.x, node.position.z),
		node.rotation.y + deg_to_rad(degrees), true)

func _decor_done() -> void:
	decor_selected = ""
	_decor_dragging = false
	if _decor_bar:
		_decor_bar.visible = false
	if _decor_ring:
		_decor_ring.visible = false

## Decoration lock (Micheal 2026-12-22 14:07):
## locked by default so nothing moves by accident.
## The button only pops up inside the house, top
## left under the status panel, lock + lantern.
func _decor_toggle_lock() -> void:
	meta.premium_decor_locked = \
		not meta.premium_decor_locked
	meta.save_meta()
	if meta.premium_decor_locked:
		_decor_done()
		_say("Decorations locked. They stay put.")
	else:
		_say("Decorations unlocked. Touch one to move and turn it.")
	_decor_lock_refresh()

func _decor_lock_refresh() -> void:
	if _decor_lock_b == null:
		return
	var locked: bool = meta.premium_decor_locked
	_decor_lock_b.tooltip_text = \
		"Decorations locked. Tap to unlock." if locked \
		else "Decorations unlocked. Tap to lock."
	_decor_lock_b.modulate = Color.WHITE if locked \
		else Color(1, 1, 1, 0.55)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.07, 0.18, 0.92)
	style.border_color = Color(0.85, 0.65, 0.25) \
		if locked else Color(0.55, 0.62, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(6)
	_decor_lock_b.add_theme_stylebox_override(
		"normal", style)
	_decor_lock_b.add_theme_stylebox_override(
		"hover", style)
	_decor_lock_b.add_theme_stylebox_override(
		"pressed", style)

func _build_decor_lock() -> void:
	_decor_lock_b = Button.new()
	_decor_lock_b.name = "DecorLockButton"
	_decor_lock_b.text = "🏮"
	_decor_lock_b.icon = _icon_texture(
		"res://assets/icons/lock.png")
	_decor_lock_b.expand_icon = true
	_decor_lock_b.add_theme_constant_override(
		"icon_max_width", 34)
	_decor_lock_b.add_theme_font_size_override(
		"font_size", 26)
	_decor_lock_b.set_anchors_preset(
		Control.PRESET_TOP_LEFT)
	_decor_lock_b.offset_left = 12
	_decor_lock_b.offset_right = 96
	_decor_lock_b.offset_top = 208
	_decor_lock_b.offset_bottom = 272
	_decor_lock_b.visible = false
	_decor_lock_b.pressed.connect(_decor_toggle_lock)
	ui.add_child(_decor_lock_b)
	_decor_lock_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if decor_selected == "":
		return
	if event is InputEventKey and event.pressed \
			and not event.echo:
		match event.keycode:
			KEY_Q: _decor_rotate(-15.0)
			KEY_E: _decor_rotate(15.0)
			KEY_ESCAPE: _decor_done()

## The map is 80m with a flat rim; walls keep the
## player on it, edge smoke shows where they are.
func _build_bounds() -> void:
	var edge := FarmLayout.SIZE * 0.5 - 1.0
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var along := Vector3(absf(side.z), 0, absf(side.x))
		shape.size = Vector3(1, 12, 1) + along * (FarmLayout.SIZE - 1.0)
		col.shape = shape
		body.add_child(col)
		body.position = side * (edge + 0.5) + Vector3(0, 5, 0)
		add_child(body)

func _build_pond() -> void:
	var water_r: float = layout["water_r"]
	pond_pos = Vector3(FarmLayout.POND_AT.x, FarmLayout.WATER_Y, FarmLayout.POND_AT.y)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = water_r + 0.3
	disc.bottom_radius = water_r + 0.3
	disc.height = 0.05
	disc.radial_segments = 40
	water.mesh = disc
	water.material_override = _water_mat(Color(0.3, 0.65, 0.95))
	water.position = pond_pos
	add_child(water)
	pond_refs = FarmVisuals.dress_pond(self, pond_pos, water_r, int(meta.world_seed))

## Tiki cooking yard way back center, separate from the
## house (Micheal 2026-12-19): grass-roof tiki hut over
## grill, tiki cauldron (elixirs), brick oven (meals)
## as Action stations, sitting logs and edge torches.
## Recipes ungated by the forge.
func _build_cooking_stations() -> void:
	var yard := FarmLayout.tiki_at()
	var facing := (FarmLayout.SPAWN_AT - yard).normalized()
	cooking_spots = CookingStations.positions(yard, facing)
	cooking_refs = CookingStations.build(self, cooking_spots,
		atan2(facing.x, facing.y),
		func(_id: String, spot: Vector2) -> float:
			return terrain.height_at(spot.x, spot.y))

## Road and paths (Micheal 2026-12-19): paved road in
## from off screen behind furnace and house, driveway
## splitting off up to the mailbox, stone path straight
## to the tiki yard, dirt path breaking off curved to
## the dock. Built before dressing so nothing grows in
## the road; dressing and scatter clear it by route.
func _build_paths() -> void:
	var old := get_node_or_null("FarmPaths")
	if old:
		remove_child(old)
		old.free()
	var gate_z: float = FarmLayout.FIELD_AT.y \
		+ float(layout["field_half"]) + 0.9
	path_refs = FarmPaths.build(self, {
		"hut": FarmLayout.hut_at(),
		"forge": FarmLayout.forge_at(),
		"mailbox": Vector2(mailbox_pos.x, mailbox_pos.z),
		"spawn": FarmLayout.SPAWN_AT,
		"tiki": cooking_spots["cauldron"],
		"dock": layout["pier"]["landing"],
		"shop_path": meta.shop_unlocked,
		"gift_field_path": meta.gift_field_unlocked,
		"field_gates": [
			Vector2(FarmLayout.FIELD_AT.x, gate_z),
			Vector2(FarmLayout.FIELD2_AT.x, gate_z)]},
		func(p: Vector2) -> float:
			return terrain.height_at(p.x, p.y))

func _nearest_cooking_station() -> String:
	if player == null or cooking_spots.is_empty():
		return ""
	return CookingStations.nearest(
		Vector2(player.position.x, player.position.z),
		cooking_spots)

## Short plank pier from the dry landing pad out over the water.
## Its top matches the pad height, so the walk on is flush.
## Hut interior inside the existing hut shell, no double room:
## furniture + PC desk only, terminal loads hidden until used.
func _build_hut_interior() -> void:
	var hut := FarmLayout.hut_at()
	var origin := Vector3(hut.x, 0.05, hut.y)
	var hut_yaw := FarmVisuals.facing_toward(hut, Vector2.ZERO)
	# PC is present and usable in the house: hiding it
	# behind an unlanded gift flag left Micheal with a
	# room and no interactable. Free-play shelf until
	# cartridges are owned.
	meta.has_home_pc = true
	interior_refs = FarmInterior.build(self, {
		"pc_state": "installed",
		"phase": phase, "origin": origin, "shell": false,
		"yaw": hut_yaw})
	farm_pc = FarmPc.new()
	farm_pc.position = origin
	farm_pc.rotation.y = hut_yaw
	add_child(farm_pc)
	# Shelf stays whole after the first cartridge lands:
	# owning one game never locks the other eight.
	farm_pc.setup(interior_refs, meta.owned_cartridges,
		true, true,
		meta.cartridge_scores)
	farm_pc.score_recorded.connect(
		func(_summary: Dictionary,
				_outcome: Dictionary) -> void:
			meta.cartridge_scores = farm_pc.scores_state
			meta.save_meta())

func _build_pier() -> void:
	var pier: Dictionary = layout["pier"]
	var landing: Vector2 = pier["landing"]
	var dir: Vector2 = pier["dir"]
	var length: float = pier["length"]
	var width: float = pier["width"]
	var start := landing - dir * 0.8
	var mid := start + dir * (length * 0.5)
	var deck := _box(Vector3(mid.x, FarmLayout.PIER_TOP - 0.125, mid.y),
		Vector3(length, 0.25, width), Color(0.55, 0.38, 0.22), true, "plank")
	deck.name = "DockDeck"
	for k in 3:
		var at := start + dir * (length * float(k) / 2.0)
		for side in [-1.0, 1.0]:
			var post_h: float = FarmLayout.PIER_TOP - FarmLayout.POND_FLOOR + 0.7
			_box(Vector3(at.x, FarmLayout.POND_FLOOR + post_h * 0.5, at.y + side * (width * 0.5 - 0.1)),
				Vector3(0.22, post_h, 0.22), Color(0.45, 0.3, 0.18), false, "bark")

func _build_field() -> void:
	var positions: Array = layout["plots"]
	for i in positions.size():
		var p: Vector2 = positions[i]
		var y: float = terrain.height_at(p.x, p.y)
		plot_pos.append(Vector3(p.x, y, p.y))
		crop_nodes.append(null)
		crop_stage.append("")
		crop_refs.append({})
		timer_bars.append({})
		fert_nodes.append(null)
		pest_nodes.append(null)
	_build_fence()

## Fence round the beds with a gate gap facing the spawn side.
## Each field's fence and center gadget hang off one
## named root (round 142) so the second fenced area
## toggles in and out live, whole.
var _fence_centers: Array = []
func _fence_root_name(c: Vector2) -> String:
	return "GiftFieldFence" if c == FarmLayout.FIELD_AT \
		else "FirstFieldFence"
func _build_fence() -> void:
	var visible: Array = FarmLayout.visible_field_centers(
		meta.gift_field_unlocked, meta.plot_count)
	for c in _fence_centers.duplicate():
		if c not in visible:
			_fence_centers.erase(c)
			var gone := get_node_or_null(_fence_root_name(c))
			if gone:
				remove_child(gone)
				gone.free()
	for c in visible:
		if c in _fence_centers:
			continue
		_fence_centers.append(c)
		var root := Node3D.new()
		root.name = _fence_root_name(c)
		add_child(root)
		_fence_area(c, root)
		_center_gadget(c, root)

## Bought plots appear live (Micheal round 132:
## plots did not appear until leaving and coming
## back). The field was built once at entry from the
## owned count then; buying grew meta but not the
## beds. Sync grows every per-plot array to the
## owned positions and builds a newly visible
## field's fence, so the new bed stands, refreshes,
## and interacts in the same visit.
func _sync_plot_field() -> void:
	while meta.farm_plots.size() < meta.plot_count:
		meta.farm_plots.append(
			{"state": "empty", "planted_at": 0})
	var positions: Array = FarmLayout.plot_positions(
		meta.plot_count, meta.gift_field_unlocked)
	while plot_pos.size() < positions.size():
		var p: Vector2 = positions[plot_pos.size()]
		var y: float = terrain.height_at(p.x, p.y)
		plot_pos.append(Vector3(p.x, y, p.y))
		crop_nodes.append(null)
		crop_stage.append("")
		crop_refs.append({})
		timer_bars.append({})
		fert_nodes.append(null)
		pest_nodes.append(null)
	_build_fence()

## Center of each eight: decoration auto waterer/tender gadget,
## never a plot. Visual post, tank, sprinkler head, gold orb.
func _center_gadget(c: Vector2, parent: Node = null) -> void:
	var y: float = terrain.height_at(c.x, c.y)
	_box(Vector3(c.x, y + 0.5, c.y), Vector3(0.9, 1.0, 0.9),
		Color(0.35, 0.55, 0.75), true, "plank", parent)
	_box(Vector3(c.x, y + 1.35, c.y), Vector3(0.18, 0.8, 0.18),
		Color(0.6, 0.45, 0.25), false, "bark", parent)
	_box(Vector3(c.x, y + 1.85, c.y), Vector3(0.55, 0.22, 0.55),
		Color(0.95, 0.75, 0.25), false, "plank", parent)

func _fence_banners(c: Vector2, f: float, parent: Node = null) -> void:
	var cols := [Color(0.95,0.5,0.6), Color(0.55,0.85,0.95),
		Color(0.95,0.85,0.35), Color(0.65,0.9,0.6)]
	var corners := [Vector2(c.x-f,c.y-f), Vector2(c.x+f,c.y-f),
		Vector2(c.x-f,c.y+f), Vector2(c.x+f,c.y+f)]
	for i in corners.size():
		var p: Vector2 = corners[i]
		var y: float = terrain.height_at(p.x, p.y)
		_box(Vector3(p.x, y + 1.35, p.y), Vector3(0.5, 0.65, 0.05),
			cols[i % cols.size()], false, "cloth", parent)

func _fence_area(c: Vector2, parent: Node = null) -> void:
	var f: float = float(layout["field_half"]) + 0.9
	var x0 := c.x - f
	var x1 := c.x + f
	var z0 := c.y - f
	var z1 := c.y + f
	var gap := 1.2
	_fence_run(Vector2(x0, z0), Vector2(x1, z0), parent)
	_fence_run(Vector2(x0, z0), Vector2(x0, z1), parent)
	_fence_run(Vector2(x1, z0), Vector2(x1, z1), parent)
	_fence_run(Vector2(x0, z1), Vector2(c.x - gap, z1), parent)
	_fence_run(Vector2(c.x + gap, z1), Vector2(x1, z1), parent)
	_fence_banners(c, f, parent)
func _fence_run(a: Vector2, b: Vector2, parent: Node = null) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	var posts := maxi(2, int(ceil(length / 1.2)) + 1)
	for k in posts:
		var p := a.lerp(b, float(k) / float(posts - 1))
		var y: float = terrain.height_at(p.x, p.y)
		_box(Vector3(p.x, y + 0.5, p.y), Vector3(0.14, 1.0, 0.14), Color(0.85, 0.8, 0.7), false, "plank", parent)
	var mid := (a + b) * 0.5
	var y_mid: float = terrain.height_at(mid.x, mid.y)
	var yaw := atan2(-(b.y - a.y), b.x - a.x)
	for rail_y in [0.45, 0.85]:
		var rail := _box(Vector3(mid.x, y_mid + rail_y, mid.y), Vector3(length, 0.07, 0.06),
			Color(0.8, 0.75, 0.65), false, "plank", parent)
		rail.rotation.y = yaw

## The one shop toggle (Micheal round 131): building,
## dirt path, button, and panel flip together,
## persisted. Removed on new saves/games (round 142)
## until its unlock triggers it.
func set_shop_unlocked(on: bool) -> void:
	meta.shop_unlocked = on
	meta.save_meta()
	var old_shop := get_node_or_null("FarmShop")
	if old_shop:
		remove_child(old_shop)
		old_shop.free()
	var old_piles := get_node_or_null("ShopConstruction")
	if old_piles:
		remove_child(old_piles)
		old_piles.free()
	structure_refs["forge"] = FarmVisuals.build_shop(
		self, FarmLayout.forge_at(), on,
		int(meta.world_seed))
	_build_paths()
	_refresh_hud()

## Second fenced area toggle (Micheal round 142):
## fence, center gadget, and the dirt path to its
## gate and on to the other field flip together,
## persisted. Removed on new saves/games until the
## gift triggers it.
func set_gift_field_unlocked(on: bool) -> void:
	meta.gift_field_unlocked = on
	meta.save_meta()
	_sync_plot_field()
	_build_paths()
	_refresh_crops()
	_refresh_hud()

## Shop door ground point: building faces farm
## center, door 4.6m out (same math as the path).
func _shop_door_pos() -> Vector3:
	var at := FarmLayout.forge_at()
	var door := at + (Vector2.ZERO - at).normalized() * 4.6
	return Vector3(door.x,
		terrain.height_at(door.x, door.y), door.y)

func _build_mailbox() -> void:
	var y: float = terrain.height_at(mailbox_pos.x, mailbox_pos.z)
	mailbox_pos.y = y
	_box(Vector3(mailbox_pos.x, y + 0.5, mailbox_pos.z), Vector3(0.18, 1.0, 0.18), Color(0.45, 0.3, 0.18), false, "bark")
	_box(Vector3(mailbox_pos.x, y + 1.15, mailbox_pos.z), Vector3(0.9, 0.55, 0.6),
		Color(0.85, 0.2, 0.15) if Mailbox.unread_count(meta.mail) > 0 else Color(0.35, 0.4, 0.5), false, "stone")

## No floating marker icons over stations (Micheal
## 2026-12-19): hut, tiki, forge, pond, plots, mailbox
## read as themselves; the action button artwork names
## the task when you are standing at it.

## Sexy farm dressing: grass tufts, flowers, bushes, path stones,
## extra trees round the rim. Seeded, keepouts respected by hand.

func _build_berry_bushes() -> void:
	for n in berry_nodes:
		if is_instance_valid(n): n.queue_free()
	berry_nodes.clear()
	var now := int(Time.get_unix_time_from_system())
	for idx in BerryBushes.SPOTS.size():
		var p: Vector2 = BerryBushes.SPOTS[idx]
		var y: float = terrain.height_at(p.x, p.y)
		var root := Node3D.new()
		root.position = Vector3(p.x, y, p.y)
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.7; sm.height = 1.0; sm.radial_segments = 10; sm.rings = 6
		ball.mesh = sm
		ball.material_override = Textures.material("leaf", Color(0.25,0.6,0.28), 0.8)
		ball.position.y = 0.55
		root.add_child(ball)
		if BerryBushes.ripe(int(meta.berry_picked.get(str(idx), 0)), now):
			for b in 8:
				var berry := MeshInstance3D.new()
				var bm := SphereMesh.new()
				bm.radius = 0.09; bm.height = 0.18
				berry.mesh = bm
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.85,0.15,0.35)
				mat.emission_enabled = true
				mat.emission = Color(0.85,0.15,0.35)
				mat.emission_energy_multiplier = 1.2
				berry.material_override = mat
				var a := TAU * float(b) / 8.0
				berry.position = Vector3(cos(a)*0.65, 0.75 + sin(a*2.0)*0.2, sin(a)*0.65)
				root.add_child(berry)
		add_child(root)
		berry_nodes.append(root)

func _nearest_berry() -> int:
	var best := -1
	var bd := 2.2
	for idx in berry_nodes.size():
		var d: float = player.position.distance_to(berry_nodes[idx].position)
		if d < bd:
			bd = d; best = idx
	return best

func _pick_berry(idx: int) -> void:
	var now := int(Time.get_unix_time_from_system())
	if not BerryBushes.ripe(int(meta.berry_picked.get(str(idx), 0)), now):
		_say("Berries still regrowing.")
		return
	meta.berry_picked[str(idx)] = now
	var r: Dictionary = BerryBushes.pick_roll(randf())
	meta.crop_stock["berry"] = int(meta.crop_stock.get("berry", 0)) + int(r["berries"])
	var extra := ""
	if bool(r["grub"]):
		var grub_add: Dictionary = \
			pond.bait_stock.add("glow_grub", 1)
		_sync_bait()
		extra = " +1 glow grub!" \
			if int(grub_add.get("added", 0)) > 0 \
			else " Glow grub stock full."
	meta.save_meta()
	_say("Picked +2 berries.%s" % extra)
	_build_berry_bushes()

func _build_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(meta.world_seed) ^ 0xFA12
	var leaf := Textures.material("leaf", Color(0.3, 0.68, 0.3), 0.8)
	var leaf2 := Textures.material("leaf", Color(0.45, 0.78, 0.35), 0.8)
	var stone := Textures.material("stone", Color(0.62, 0.6, 0.55), 0.8)
	var flower_cols := [Color(0.95, 0.55, 0.7), Color(0.98, 0.85, 0.35),
		Color(0.75, 0.6, 0.95), Color(0.98, 0.95, 0.9)]
	var centers := [FarmLayout.POND_AT, FarmLayout.FIELD_AT,
		FarmLayout.FIELD2_AT, FarmLayout.SPAWN_AT,
		FarmLayout.hut_at(), FarmLayout.forge_at(),
		FarmLayout.tiki_at()]
	# Vegetation clear inside the plot fences (Micheal
	# 2026-12-19): dressing never spawns in a fenced
	# field, either one, gift field included. The old
	# clear list forgot FIELD2 and weeds grew in plots.
	var fence_rects := [
		Rect2(FarmLayout.FIELD_AT - Vector2(3.4, 3.4), Vector2(6.8, 6.8)),
		Rect2(FarmLayout.FIELD2_AT - Vector2(3.4, 3.4), Vector2(6.8, 6.8))]
	var season := FarmWeather.season_of_day(farm_day)
	var season_day := posmod(farm_day - FarmWeather.spring_start_day(), 84)
	var flower_p := 0.18 * Accum.flower_density(season, season_day)
	var placed := 0
	var tries := 0
	while placed < 420 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(-37, 37), rng.randf_range(-37, 37))
		var clear := true
		for c in centers:
			if p.distance_to(c) < 7.0:
				clear = false
		for rect in fence_rects:
			if rect.has_point(p):
				clear = false
		if clear and not path_refs.is_empty() \
				and not FarmPaths.clear_of_paths(p,
					path_refs["routes"], 0.3):
			clear = false
		if not clear:
			continue
		var y: float = terrain.height_at(p.x, p.y)
		if y < -0.2:
			continue
		var roll := rng.randf()
		var m := MeshInstance3D.new()
		if roll < 0.62: # grass tuft
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = rng.randf_range(0.16, 0.3)
			cone.height = rng.randf_range(0.35, 0.7)
			cone.radial_segments = 6
			m.mesh = cone
			m.material_override = leaf if placed % 2 == 0 else leaf2
			m.position = Vector3(p.x, y + cone.height * 0.5, p.y)
		elif roll < 0.62 + flower_p: # flower, season density
			var ball := SphereMesh.new()
			ball.radius = 0.11
			ball.height = 0.16
			ball.radial_segments = 8
			ball.rings = 4
			m.mesh = ball
			m.material_override = Textures.material("cloth",
				flower_cols[placed % flower_cols.size()], 0.8)
			m.position = Vector3(p.x, y + 0.32, p.y)
		elif roll < 0.93: # bush
			var ball := SphereMesh.new()
			ball.radius = rng.randf_range(0.45, 0.8)
			ball.height = ball.radius * 1.3
			ball.radial_segments = 10
			ball.rings = 6
			m.mesh = ball
			m.material_override = leaf2
			m.position = Vector3(p.x, y + ball.radius * 0.55, p.y)
		else: # path stone
			var ball := SphereMesh.new()
			ball.radius = rng.randf_range(0.25, 0.45)
			ball.height = ball.radius * 0.7
			ball.radial_segments = 8
			ball.rings = 5
			m.mesh = ball
			m.material_override = stone
			m.position = Vector3(p.x, y + 0.05, p.y)
		m.rotation.y = rng.randf() * TAU
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		placed += 1
	for i in 26: # rim trees, fake forest wall
		var a := TAU * float(i) / 26.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(33.0, 37.5)
		var p := Vector2(cos(a) * r, sin(a) * r)
		if not path_refs.is_empty() \
				and not FarmPaths.clear_of_paths(p,
					path_refs["routes"], 1.2):
			continue
		_tree(Vector3(p.x, terrain.height_at(p.x, p.y), p.y),
			rng.randf_range(1.2, 1.9))

func _tree(at: Vector3, s: float) -> void:
	var trunk_h := 2.2 * s
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16 * s
	tm.bottom_radius = 0.26 * s
	tm.height = trunk_h
	tm.radial_segments = 8
	trunk.mesh = tm
	trunk.material_override = Textures.material("bark", Color(0.45, 0.32, 0.2), 0.8)
	trunk.position = at + Vector3(0, trunk_h * 0.5, 0)
	add_child(trunk)
	var leaf_mat := Textures.material("leaf", Color(0.28, 0.58, 0.28), 0.8)
	for k in 3:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = (1.25 - float(k) * 0.28) * s
		sm.height = sm.radius * 1.7
		crown.mesh = sm
		crown.material_override = leaf_mat
		crown.position = at + Vector3(0, trunk_h + float(k) * 0.8 * s - 0.2, 0)
		add_child(crown)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.28 * s
	shape.height = trunk_h
	col.shape = shape
	body.add_child(col)
	body.position = at + Vector3(0, trunk_h * 0.5, 0)
	add_child(body)

func _rock(at: Vector3, s: float, yaw: float) -> void:
	var r := 0.7 * s
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.3
	sm.radial_segments = 10
	sm.rings = 6
	m.mesh = sm
	m.material_override = Textures.material("stone", Color(0.5, 0.52, 0.55), 0.8)
	m.position = at + Vector3(0, r * 0.25, 0)
	m.rotation.y = yaw
	add_child(m)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = r * 0.85
	col.shape = shape
	body.add_child(col)
	body.position = at + Vector3(0, r * 0.2, 0)
	add_child(body)

func _box(pos: Vector3, size: Vector3, color: Color, solid := true, kind := "", parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.position = pos
	if kind == "":
		kind = "grass" if color.g > 0.5 else "dirt" if color.g < 0.3 and color.r > 0.3 else "plank" if color.r > 0.5 else "stone"
	m.material_override = Textures.material(kind, color, 0.8)
	var host: Node = parent if parent else self
	host.add_child(m)
	if solid:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		body.position = pos
		host.add_child(body)
	return m

func _water_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.4
	mat.roughness = 0.15
	return mat

# --- player, camera, ui --------------------------------------------

## Persist spawn + camera when they moved, so leaving
## and returning lands close to where you were.
func _save_farm_spawn() -> void:
	if player == null or not is_instance_valid(player):
		return
	var before: Dictionary = meta.farm_spawn
	meta.set_farm_spawn(player.position.x, player.position.z,
		cam_yaw, cam_dist)
	if meta.farm_spawn != before:
		meta.save_meta()

func _exit_tree() -> void:
	_save_farm_spawn()

func _build_player() -> void:
	player = preload("res://game/player.gd").new()
	player.set_vessel(meta.vessel_data)
	# Spawn where you left, camera angle preserved
	# (Micheal 2026-12-19); fresh save uses spawn pad.
	var saved_spawn: Dictionary = meta.farm_spawn
	if saved_spawn.is_empty():
		player.position = terrain.ground_position(
			FarmLayout.SPAWN_AT.x, FarmLayout.SPAWN_AT.y, 0.1)
	else:
		player.position = terrain.ground_position(
			float(saved_spawn["x"]), float(saved_spawn["z"]), 0.1)
		cam_yaw = float(saved_spawn["yaw"])
		cam_dist = float(saved_spawn["dist"])
	player.allow_climb = false
	# No farm floor-angle override (round sixty-two):
	# plot beds carry no hitbox, so nothing here needs
	# a wall reading; player default walks the farm.
	add_child(player)
	# Shadow blob under feet for 3D grounding (Micheal
	# 2026-12-16): dark disc on terrain, shrinks as you jump.
	shadow_blob = MeshInstance3D.new()
	var blob_mesh := CylinderMesh.new()
	blob_mesh.top_radius = 0.55
	blob_mesh.bottom_radius = 0.55
	blob_mesh.height = 0.02
	shadow_blob.mesh = blob_mesh
	var blob_mat := StandardMaterial3D.new()
	blob_mat.albedo_color = Color(0.02, 0.05, 0.02, 0.45)
	blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_blob.material_override = blob_mat
	shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_blob)
	cam = Camera3D.new()
	add_child(cam)


## Sexy HUD bar (Micheal 09:48): painted medallion
## icon left of a half-size bar, center top.
## Icon texture with a raw-PNG fallback (Micheal
## 2026-12-20 12:04: seed count showed, icon did
## not). A stale or missing import cache on the
## phone makes load() of a fresh PNG return null
## and the chip renders count-only; reading the
## PNG bytes directly cannot blank that way. In
## an exported build the imported texture loads
## first and the fallback never runs.
func _icon_texture(path: String) -> Texture2D:
	var tex: Texture2D = load(path)
	if tex != null:
		return tex
	var img := Image.load_from_file(
		ProjectSettings.globalize_path(path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null

func _hud_icon(icon_name: String, path: String,
		center_x: float, y: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = icon_name
	icon.texture = _icon_texture(path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.offset_left = -131.0
	icon.offset_right = -91.0
	icon.offset_top = y
	icon.offset_bottom = y + 40.0
	ui.add_child(icon)
	return icon

func _half_bar(bar: ProgressBar, y: float,
		h: float) -> void:
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.custom_minimum_size = Vector2(210, h)
	bar.add_theme_font_size_override("font_size", 1)
	bar.show_percentage = false
	bar.offset_left = -87.0
	bar.offset_right = 123.0
	bar.offset_top = y
	bar.offset_bottom = y + h

## Place bar: name, turn left/right, Done. Fat targets,
## bottom center, only while a decoration is selected.
func _build_decor_bar() -> void:
	_decor_bar = PanelContainer.new()
	_decor_bar.name = "DecorPlaceBar"
	_decor_bar.set_anchors_preset(
		Control.PRESET_CENTER_BOTTOM)
	_decor_bar.offset_left = -330
	_decor_bar.offset_right = 330
	_decor_bar.offset_top = -150
	_decor_bar.offset_bottom = -76
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.07, 0.18, 0.94)
	style.border_color = Color(0.85, 0.65, 0.25)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(10)
	_decor_bar.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_decor_bar.add_child(row)
	_decor_bar_name = Label.new()
	_decor_bar_name.add_theme_font_size_override(
		"font_size", 24)
	_decor_bar_name.vertical_alignment = \
		VERTICAL_ALIGNMENT_CENTER
	row.add_child(_decor_bar_name)
	for spec in [["TurnLeft", "⟲ Turn", -15.0],
			["TurnRight", "Turn ⟳", 15.0]]:
		var b := Button.new()
		b.name = "Decor" + str(spec[0])
		b.text = str(spec[1])
		b.custom_minimum_size = Vector2(150, 54)
		b.add_theme_font_size_override("font_size", 24)
		var deg := float(spec[2])
		b.pressed.connect(func() -> void:
			_decor_rotate(deg))
		row.add_child(b)
	var done := Button.new()
	done.name = "DecorDone"
	done.text = "Done"
	done.custom_minimum_size = Vector2(130, 54)
	done.add_theme_font_size_override("font_size", 24)
	done.pressed.connect(_decor_done)
	row.add_child(done)
	_decor_bar.visible = false
	ui.add_child(_decor_bar)

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	touch = preload("res://game/touch_controls.gd").new()
	touch.profile = "farm"
	preload("res://game/touch_controls_config.gd") \
		.load_config().apply_to(touch)
	ui.add_child(touch)
	# Single center Action does all use/interact, jumps when
	# nothing near; right side
	# Bag only; crafting button deleted 2026-12-20,
	# cooking lives at the tiki hut stations.
	touch.interact_pressed.connect(func() -> void: _on_button("Action"))
	touch.bag_pressed.connect(func() -> void: _on_button("Bag"))
	touch.look_dragged.connect(func(rel: Vector2, _at: Vector2) -> void:
		if (farm_pc == null or farm_pc.mode == "farm") \
				and not (bag_panel != null and is_instance_valid(bag_panel) and bag_panel.visible):
			cam_yaw -= rel.x * 0.0025 * _sensitivity)
	touch.zoom_changed.connect(func(amount: float) -> void: cam_dist = clampf(cam_dist + amount, 6.0, 30.0))
	# Decoration placing: tap a prop, drag it, turn it.
	touch.world_pick = _decor_pick_at
	touch.world_dragged.connect(_decor_drag_to)
	touch.world_lifted.connect(_decor_drop)
	_build_decor_bar()
	# Shop is its own top-right button. Rewards is a separate
	# dropdown, collapsed by default, so neither buries the
	# other nor covers the farm touch buttons (Micheal).
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.10, 0.07, 0.18, 0.92)
	top_style.border_color = Color(0.85, 0.65, 0.25)
	top_style.set_border_width_all(2)
	top_style.set_corner_radius_all(12)
	top_style.set_content_margin_all(8)
	shop_b = Button.new()
	shop_b.name = "ShopButton"
	shop_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	shop_b.offset_left = -356
	shop_b.offset_right = -216
	shop_b.offset_top = 16
	shop_b.offset_bottom = 64
	shop_b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	shop_b.add_theme_font_size_override("font_size", 19)
	shop_b.add_theme_stylebox_override("normal", top_style)
	shop_b.pressed.connect(func() -> void: _show_bag("shop"))
	ui.add_child(shop_b)
	rewards_b = Button.new()
	rewards_b.name = "RewardsButton"
	rewards_b.text = "🎁 Rewards  ▾"
	rewards_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rewards_b.offset_left = -204
	rewards_b.offset_right = -16
	rewards_b.offset_top = 16
	rewards_b.offset_bottom = 64
	rewards_b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rewards_b.add_theme_font_size_override("font_size", 19)
	rewards_b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	rewards_b.add_theme_stylebox_override("normal", top_style)
	rewards_b.pressed.connect(_toggle_rewards)
	# Release gate: unwired ad Rewards hide in release builds
	# unless Remove Ads makes the no-ad claim real.
	rewards_b.visible = ReleaseGate.ad_rewards_visible_now(
		meta.remove_ads)
	ui.add_child(rewards_b)
	var ad_panel := PanelContainer.new()
	ad_panel.name = "AdPanel"
	rewards_panel = ad_panel
	ad_panel.visible = false
	ad_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ad_panel.offset_left = -356
	ad_panel.offset_right = -16
	ad_panel.offset_top = 72
	ad_panel.offset_bottom = 72
	ad_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.07, 0.18, 0.94)
	panel_style.border_color = Color(0.85, 0.65, 0.25)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.set_content_margin_all(8)
	panel_style.shadow_color = Color(0, 0, 0, 0.45)
	panel_style.shadow_size = 6
	ad_panel.add_theme_stylebox_override("panel", panel_style)
	ui.add_child(ad_panel)
	var ad_box := VBoxContainer.new()
	ad_box.add_theme_constant_override("separation", 2)
	ad_panel.add_child(ad_box)
	var ad_sub := Label.new()
	rewards_sub = ad_sub
	ad_sub.text = "Watch an ad, get exactly what's listed."
	ad_sub.add_theme_font_size_override("font_size", 14)
	ad_sub.add_theme_color_override("font_color", Color(0.85, 0.82, 0.95))
	ad_box.add_child(ad_sub)
	var ad_btn_style := StyleBoxFlat.new()
	ad_btn_style.bg_color = Color(0.22, 0.14, 0.38, 0.95)
	ad_btn_style.border_color = Color(0.55, 0.40, 0.85)
	ad_btn_style.set_border_width_all(1)
	ad_btn_style.set_corner_radius_all(10)
	ad_btn_style.set_content_margin_all(6)
	for spec in [["farm_gold", "ad_gold_b"], ["farm_gems", "ad_gems_b"],
			["farm_boost", "ad_boost_b"], ["farm_fishing", "ad_fishing_b"],
			["farm_meals", "ad_meals_b"]]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(324, 44)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_stylebox_override("normal", ad_btn_style)
		btn.clip_text = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var placement: String = spec[0]
		btn.pressed.connect(func() -> void: _on_ad_hook(placement))
		ad_box.add_child(btn)
		set(spec[1], btn)
	# No Gem Store stuff on the farm (Micheal): cash offers
	# live in the hub Gem Store only. Rewards ads stay here.
	# Nice panel top-left (Micheal 2026-12-19): calendar,
	# buffs on you named with effects, message line, and
	# the back-to-home-menu button in one place.
	farm_panel = FarmStatusPanel.build_farm(ui,
		func() -> void: get_tree().change_scene_to_file(
			"res://game/hub.tscn"))
	status = farm_panel["message"]
	_build_decor_lock()
	# Seed row (Micheal 2026-12-20 10:57): each seed
	# type a sexy painted icon and amount, no name,
	# center top above the water can, inside the fence
	# only. Display only, bag picks the seed in hand;
	# in-hand chip lit, empty stock dimmed.
	hud_seed_row = HBoxContainer.new()
	hud_seed_row.name = "SeedRow"
	hud_seed_row.anchor_left = 0.5
	hud_seed_row.anchor_right = 0.5
	hud_seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_seed_row.add_theme_constant_override(
		"separation", 10)
	hud_seed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_seed_row)
	for kind in SEED_TYPES:
		# Backing plate (Micheal 12:04): the dark
		# medallion at 40px on a bright sky read as
		# nothing; a gold-trim plate at 52px reads.
		var chip := PanelContainer.new()
		chip.name = "SeedChip_" + kind
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(0.10, 0.07, 0.18, 0.92)
		plate.border_color = Color(0.85, 0.65, 0.25)
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(14)
		plate.content_margin_left = 6
		plate.content_margin_right = 10
		plate.content_margin_top = 4
		plate.content_margin_bottom = 4
		chip.add_theme_stylebox_override("panel", plate)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip_box := HBoxContainer.new()
		chip_box.add_theme_constant_override("separation", 2)
		chip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(chip_box)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.texture = _icon_texture(
			"res://assets/icons/seed_%s.png" % kind)
		icon.custom_minimum_size = Vector2(52, 52)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_box.add_child(icon)
		var amount := Label.new()
		amount.name = "Amount"
		amount.custom_minimum_size = Vector2(40, 52)
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		amount.add_theme_font_size_override("font_size", 28)
		amount.add_theme_color_override(
			"font_color", Color.WHITE)
		amount.add_theme_color_override(
			"font_shadow_color", Color(0, 0, 0, 0.85))
		amount.add_theme_constant_override(
			"shadow_offset_x", 2)
		amount.add_theme_constant_override(
			"shadow_offset_y", 2)
		chip_box.add_child(amount)
		hud_seed_row.add_child(chip)
		hud_seed_chips[kind] = chip
	# Bait in hand overtakes seed slot while fishing
	# (Micheal 06:38). Same love as seeds (Micheal
	# 2026-12-20 12:56): sexy painted icon per bait
	# type, no name, icon + amount only for the
	# selected bait, gold-trim plate, center top,
	# pier context. Display only (Micheal 07:09):
	# seed/bait change only from the bag.
	hud_bait_row = HBoxContainer.new()
	hud_bait_row.name = "BaitRow"
	hud_bait_row.anchor_left = 0.5
	hud_bait_row.anchor_right = 0.5
	hud_bait_row.offset_left = -252.0
	hud_bait_row.offset_right = 252.0
	hud_bait_row.offset_top = 8.0
	hud_bait_row.offset_bottom = 72.0
	hud_bait_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_bait_row.add_theme_constant_override(
		"separation", 10)
	hud_bait_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_bait_row.visible = false
	ui.add_child(hud_bait_row)
	for kind in BAIT_TYPES:
		var chip := PanelContainer.new()
		chip.name = "BaitChip_" + kind
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(0.10, 0.07, 0.18, 0.92)
		plate.border_color = Color(0.85, 0.65, 0.25)
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(14)
		plate.content_margin_left = 6
		plate.content_margin_right = 10
		plate.content_margin_top = 4
		plate.content_margin_bottom = 4
		chip.add_theme_stylebox_override("panel", plate)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip_box := HBoxContainer.new()
		chip_box.add_theme_constant_override("separation", 2)
		chip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(chip_box)
		var icon := TextureRect.new()
		icon.name = "Icon"
		# Raw-PNG fallback via _icon_texture, same
		# round58 law as the seed chip.
		icon.texture = _icon_texture(
			"res://assets/icons/bait_%s.png" % kind)
		icon.custom_minimum_size = Vector2(52, 52)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_box.add_child(icon)
		var amount := Label.new()
		amount.name = "Amount"
		amount.custom_minimum_size = Vector2(40, 52)
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		amount.add_theme_font_size_override("font_size", 28)
		amount.add_theme_color_override(
			"font_color", Color.WHITE)
		amount.add_theme_color_override(
			"font_shadow_color", Color(0, 0, 0, 0.85))
		amount.add_theme_constant_override(
			"shadow_offset_x", 2)
		amount.add_theme_constant_override(
			"shadow_offset_y", 2)
		chip_box.add_child(amount)
		hud_bait_row.add_child(chip)
		hud_bait_chips[kind] = chip
	hud_prompt = Label.new()
	# Center anchored (Claude round 103): stretch expand
	# widens the canvas past 1280 on wide phones, fixed
	# x sat left of center. Real width, centered text.
	hud_prompt.anchor_left = 0.5
	hud_prompt.anchor_right = 0.5
	hud_prompt.offset_left = -300.0
	hud_prompt.offset_right = 300.0
	hud_prompt.offset_top = 104.0
	hud_prompt.offset_bottom = 140.0
	hud_prompt.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	hud_prompt.add_theme_font_size_override("font_size", 24)
	hud_prompt.add_theme_color_override("font_color", Color.WHITE)
	hud_prompt.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.8))
	ui.add_child(hud_prompt)
	reel_bar = ProgressBar.new()
	reel_bar.max_value = 1.0
	reel_bar.visible = false
	ui.add_child(reel_bar)
	for pair in [["background", Color(0.05, 0.12, 0.25, 0.85)],
			["fill", Color(0.95, 0.8, 0.2)]]:
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = pair[1]
		rsb.set_content_margin_all(0)
		rsb.set_corner_radius_all(5)
		reel_bar.add_theme_stylebox_override(pair[0], rsb)
	_half_bar(reel_bar, 104.0, 10.0)
	hud_rod_icon = _hud_icon("RodIcon",
		"res://assets/icons/action_cast.png", 640.0, 93.0)
	hud_rod_icon.visible = false
	# Sweeping cast bar (Micheal 2026-12-20): tap cast
	# starts the sweep, tap stops it, center is perfect.
	# Fat bar bottom center, green center perfect,
	# yellow sides good (Micheal 06:27), marker pong
	# rides session.sweep_fraction().
	cast_bar = Control.new()
	cast_bar.name = "CastBar"
	cast_bar.set_anchors_preset(
		Control.PRESET_CENTER_BOTTOM)
	cast_bar.offset_left = -300.0
	cast_bar.offset_right = 300.0
	cast_bar.offset_top = -120.0
	cast_bar.offset_bottom = -56.0
	cast_bar.visible = false
	# Gold blue border wrap (Micheal 09:48), bar
	# itself stays 600x64.
	for spec in [["CastGoldBorder", -7.0,
			Color(1.0, 0.78, 0.15)],
			["CastBlueBorder", -4.0,
			Color(0.15, 0.45, 1.0)]]:
		var border := Panel.new()
		border.name = spec[0]
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bs := StyleBoxFlat.new()
		bs.bg_color = Color(0, 0, 0, 0)
		bs.border_color = spec[2]
		bs.set_border_width_all(3)
		bs.set_corner_radius_all(10)
		border.add_theme_stylebox_override("panel", bs)
		border.position = Vector2(spec[1], spec[1])
		border.size = Vector2(600 - spec[1] * 2.0,
			64 - spec[1] * 2.0)
		cast_bar.add_child(border)
	var cast_bg := ColorRect.new()
	cast_bg.color = Color(0.08, 0.08, 0.12, 0.9)
	cast_bg.size = Vector2(600, 36)
	cast_bg.position = Vector2(0, 14)
	cast_bar.add_child(cast_bg)
	cast_good_zone = ColorRect.new()
	cast_good_zone.name = "CastGoodZone"
	cast_good_zone.color = Color(0.95, 0.8, 0.2, 0.9) # yellow sides
	cast_bar.add_child(cast_good_zone)
	cast_great_zone = ColorRect.new()
	cast_great_zone.name = "CastGreatZone"
	cast_great_zone.color = Color(0.2, 0.85, 0.3, 1.0) # green center
	cast_bar.add_child(cast_great_zone)
	var perfect_line := ColorRect.new()
	perfect_line.name = "CastPerfectLine"
	perfect_line.color = Color(1.0, 0.84, 0.0, 1.0) # gold, never changes
	perfect_line.size = Vector2(3, 44)
	perfect_line.position = Vector2(298.5, 10)
	cast_bar.add_child(perfect_line)
	cast_marker = ColorRect.new()
	cast_marker.name = "CastMarker"
	cast_marker.color = Color.WHITE
	cast_marker.size = Vector2(8, 56)
	cast_marker.position = Vector2(0, 4)
	cast_bar.add_child(cast_marker)
	# No text on the cast bar (Micheal 11:50): zones
	# and border speak; quality word pops after press.
	cast_word = Label.new()
	cast_word.name = "CastWord"
	# Screen center (Micheal 06:59), anchored so any
	# aspect keeps Fair/Good/Great/PERFECT dead center.
	cast_word.set_anchors_preset(Control.PRESET_CENTER)
	cast_word.position = Vector2(-220, -90)
	cast_word.size = Vector2(440, 90)
	cast_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cast_word.add_theme_font_size_override("font_size", 56)
	# Textured bubble letters: fat outline, deep shadow,
	# pop scale on show (not just colored text).
	cast_word.add_theme_constant_override("outline_size", 14)
	cast_word.add_theme_color_override("font_outline_color",
		Color(0.25, 0.08, 0.35))
	cast_word.add_theme_constant_override("shadow_offset_x", 4)
	cast_word.add_theme_constant_override("shadow_offset_y", 5)
	cast_word.pivot_offset = Vector2(220, 45)
	cast_word.visible = false
	ui.add_child(cast_word)
	ui.add_child(cast_bar)
	# Bobber skin (Micheal 2026-12-19): classic red over
	# white, gold waist ring, stem with a glowing tip
	# bead so the bite read survives distance and dusk.
	bobber = Node3D.new()
	bobber.name = "Bobber"
	var bob_white := StandardMaterial3D.new()
	bob_white.albedo_color = Color(0.96, 0.94, 0.90)
	var bob_red := StandardMaterial3D.new()
	bob_red.albedo_color = Color(0.72, 0.04, 0.07)
	bob_red.emission_enabled = true
	bob_red.emission = Color(0.72, 0.04, 0.07)
	bob_red.emission_energy_multiplier = 0.35
	var bob_gold := StandardMaterial3D.new()
	bob_gold.albedo_color = Color(0.95, 0.72, 0.20)
	bob_gold.metallic = 0.9
	bob_gold.roughness = 0.3
	var bob_body := MeshInstance3D.new()
	var bob_mesh := SphereMesh.new()
	bob_mesh.radius = 0.16
	bob_mesh.height = 0.32
	bob_body.mesh = bob_mesh
	bob_body.material_override = bob_white
	bob_body.name = "BobberBody"
	bobber.add_child(bob_body)
	var bob_cap := MeshInstance3D.new()
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.155
	cap_mesh.height = 0.20
	bob_cap.mesh = cap_mesh
	bob_cap.material_override = bob_red
	bob_cap.position.y = 0.07
	bob_cap.name = "BobberCap"
	bobber.add_child(bob_cap)
	var bob_ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.145
	ring_mesh.outer_radius = 0.175
	bob_ring.mesh = ring_mesh
	bob_ring.material_override = bob_gold
	bob_ring.rotation_degrees.x = 90
	bob_ring.name = "BobberRing"
	bobber.add_child(bob_ring)
	var bob_stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.018
	stem_mesh.bottom_radius = 0.018
	stem_mesh.height = 0.30
	bob_stem.mesh = stem_mesh
	bob_stem.material_override = bob_white
	bob_stem.position.y = 0.28
	bob_stem.name = "BobberStem"
	bobber.add_child(bob_stem)
	var bob_tip := MeshInstance3D.new()
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.05
	tip_mesh.height = 0.10
	bob_tip.mesh = tip_mesh
	bob_tip.material_override = bob_red
	bob_tip.position.y = 0.45
	bob_tip.name = "BobberTip"
	bobber.add_child(bob_tip)
	bobber.visible = false
	add_child(bobber)
	# Fishing juice: shadow circling the bobber, jumping fish on
	# struggles, expanding ripples, a real line rod-tip to bobber,
	# and a catch celebration label.
	# Fish-shaped silhouette hunting the bobber: flattened body,
	# single tail, dorsal ridge. Not a circle.
	fish_shadow = Node3D.new()
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color(0.03, 0.10, 0.20, 0.62)
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.30
	body_mesh.height = 0.60
	body.mesh = body_mesh
	body.scale = Vector3(0.55, 0.16, 1.45) ## long body, nose +Z
	body.material_override = shadow_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish_shadow.add_child(body)
	# Single tail, Jesus-fish silhouette: one flat triangle
	# behind the body, no fork, no pectoral fins.
	var tail := MeshInstance3D.new()
	var tail_mesh := CylinderMesh.new()
	tail_mesh.top_radius = 0.0
	tail_mesh.bottom_radius = 0.15
	tail_mesh.height = 0.30
	tail_mesh.radial_segments = 12
	tail.mesh = tail_mesh
	tail.position = Vector3(0, 0, -0.52)
	tail.rotation.x = PI / 2.0 ## point at body, wide edge rear
	tail.scale = Vector3(1.0, 1.0, 0.18)
	tail.material_override = shadow_mat
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish_shadow.add_child(tail)
	var dorsal := MeshInstance3D.new()
	var dorsal_mesh := PrismMesh.new()
	dorsal_mesh.size = Vector3(0.05, 0.05, 0.42)
	dorsal.mesh = dorsal_mesh
	dorsal.position = Vector3(0, 0.02, -0.05)
	dorsal.material_override = shadow_mat
	dorsal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish_shadow.add_child(dorsal)
	fish_shadow.scale = Vector3.ONE * 1.25
	fish_shadow.visible = false
	add_child(fish_shadow)
	fish_jump = MeshInstance3D.new()
	var jump_mesh := SphereMesh.new()
	jump_mesh.radius = 0.22
	jump_mesh.height = 0.44
	fish_jump.mesh = jump_mesh
	fish_jump.scale = Vector3(0.6, 0.7, 1.8)
	var jump_mat := StandardMaterial3D.new()
	jump_mat.albedo_color = Color(0.75, 0.85, 0.9)
	jump_mat.metallic = 0.6
	fish_jump.material_override = jump_mat
	fish_jump.visible = false
	add_child(fish_jump)
	line_mesh = MeshInstance3D.new()
	line_mesh.mesh = ImmediateMesh.new()
	var line_mat := StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.vertex_color_use_as_albedo = true
	line_mesh.material_override = line_mat
	line_mesh.visible = false
	add_child(line_mesh)
	for i in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.0
		ring.mesh = torus
		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = Color(0.8, 0.95, 1.0, 0.5)
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = ring_mat
		ring.visible = false
		add_child(ring)
		ripples.append(ring)
	catch_label = Label.new()
	catch_label.anchor_left = 0.5
	catch_label.anchor_right = 0.5
	catch_label.offset_left = -300.0
	catch_label.offset_right = 300.0
	catch_label.offset_top = 200.0
	catch_label.offset_bottom = 260.0
	catch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	catch_label.add_theme_font_size_override("font_size", 40)
	catch_label.add_theme_color_override("font_color",
		Color(1.0, 0.9, 0.3))
	catch_label.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	catch_label.visible = false
	ui.add_child(catch_label)
	# Caught banner center, one line fish name only
	# (Micheal 07:07): rarity color, koi purple gold.
	for spec in [["CaughtName", "PERCH",
			Color(0.62, 0.62, 0.66), -110.0]]:
		var banner := Label.new()
		banner.name = spec[0]
		banner.text = spec[1]
		banner.set_anchors_preset(Control.PRESET_CENTER)
		banner.position = Vector2(-300, spec[3])
		banner.size = Vector2(600, 80)
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		banner.add_theme_font_size_override("font_size", 64)
		banner.add_theme_color_override("font_color", spec[2])
		banner.add_theme_constant_override("outline_size", 14)
		banner.add_theme_color_override("font_outline_color",
			Color(0.25, 0.08, 0.35))
		banner.add_theme_color_override("font_shadow_color",
			Color(0, 0, 0, 0.7))
		banner.add_theme_constant_override("shadow_offset_x", 4)
		banner.add_theme_constant_override("shadow_offset_y", 5)
		banner.pivot_offset = Vector2(300, 40)
		banner.visible = false
		ui.add_child(banner)
		caught_name = banner
	hud_water = ProgressBar.new()
	var water_bg := StyleBoxFlat.new()
	water_bg.bg_color = Color(0.05, 0.12, 0.25, 0.85)
	water_bg.border_color = Color(0.85, 0.65, 0.25)
	water_bg.set_border_width_all(2)
	water_bg.corner_radius_top_left = 8
	water_bg.corner_radius_top_right = 8
	water_bg.corner_radius_bottom_left = 8
	water_bg.corner_radius_bottom_right = 8
	var water_fill := StyleBoxFlat.new()
	water_fill.bg_color = Color(0.2, 0.55, 1.0)
	water_fill.corner_radius_top_left = 8
	water_fill.corner_radius_top_right = 8
	water_fill.corner_radius_bottom_left = 8
	water_fill.corner_radius_bottom_right = 8
	hud_water.add_theme_stylebox_override("background", water_bg)
	hud_water.add_theme_stylebox_override("fill", water_fill)
	ui.add_child(hud_water)
	_half_bar(hud_water, 76.0, 11.0)
	hud_water_icon = _hud_icon("WaterCanIcon",
		"res://assets/icons/action_water.png", 640.0, 66.0)
	hud_hoe = ProgressBar.new()
	hud_hoe.visible = false
	var hoe_bg := StyleBoxFlat.new()
	hoe_bg.bg_color = Color(0.16, 0.16, 0.18, 0.9)
	hoe_bg.border_color = Color(0.85, 0.65, 0.25)
	hoe_bg.set_border_width_all(2)
	hoe_bg.corner_radius_top_left = 8
	hoe_bg.corner_radius_top_right = 8
	hoe_bg.corner_radius_bottom_left = 8
	hoe_bg.corner_radius_bottom_right = 8
	var hoe_fill := StyleBoxFlat.new()
	hud_action_fill = hoe_fill
	hoe_fill.bg_color = Color(0.45, 0.45, 0.48) # grey idle
	hoe_fill.corner_radius_top_left = 8
	hoe_fill.corner_radius_top_right = 8
	hoe_fill.corner_radius_bottom_left = 8
	hoe_fill.corner_radius_bottom_right = 8
	hud_hoe.add_theme_stylebox_override("background", hoe_bg)
	hud_hoe.add_theme_stylebox_override("fill", hoe_fill)
	# Slim styleboxes so half height really renders.
	for sb in [water_bg, water_fill, hoe_bg, hoe_fill]:
		sb.set_content_margin_all(0)
		sb.set_corner_radius_all(5)
	ui.add_child(hud_hoe)
	_half_bar(hud_hoe, 110.0, 9.0)
	hud_hoe_icon = _hud_icon("HoeIcon",
		"res://assets/icons/action_hoe.png", 640.0, 100.0)
	hud_hoe_icon.visible = false
	# Sexy farm element (Micheal 2026-12-21 05:59
	# EST): seed, can fill level, and action bar
	# wrapped in one bordered farm panel, each bar
	# bordered too. Action bar grey idle, green
	# while acting. No hoe icon in the element.
	hud_farm_element = PanelContainer.new()
	hud_farm_element.name = "FarmHudElement"
	var elem_style := StyleBoxFlat.new()
	elem_style.bg_color = Color(0.13, 0.16, 0.09, 0.92)
	elem_style.border_color = Color(0.85, 0.65, 0.25)
	elem_style.set_border_width_all(2)
	elem_style.set_corner_radius_all(16)
	elem_style.set_content_margin_all(8)
	elem_style.shadow_color = Color(0, 0, 0, 0.5)
	elem_style.shadow_size = 6
	hud_farm_element.add_theme_stylebox_override(
		"panel", elem_style)
	hud_farm_element.anchor_left = 0.5
	hud_farm_element.anchor_right = 0.5
	hud_farm_element.offset_left = -170.0
	hud_farm_element.offset_right = 170.0
	hud_farm_element.offset_top = 8.0
	hud_farm_element.mouse_filter = \
		Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_farm_element)
	var elem_box := VBoxContainer.new()
	elem_box.add_theme_constant_override("separation", 6)
	elem_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_farm_element.add_child(elem_box)
	hud_seed_row.reparent(elem_box)
	hud_seed_row.offset_left = 0
	hud_seed_row.offset_right = 0
	hud_seed_row.offset_top = 0
	hud_seed_row.offset_bottom = 64
	var water_row := HBoxContainer.new()
	water_row.add_theme_constant_override("separation", 6)
	water_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elem_box.add_child(water_row)
	hud_water_icon.reparent(water_row)
	hud_water_icon.custom_minimum_size = Vector2(36, 36)
	hud_water.reparent(water_row)
	hud_water.custom_minimum_size = Vector2(270, 16)
	hud_water.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	hud_water.size_flags_vertical = \
		Control.SIZE_SHRINK_CENTER
	hud_hoe.reparent(elem_box)
	hud_hoe.name = "ActionBar"
	hud_hoe.custom_minimum_size = Vector2(312, 14)
	hud_hoe.visible = true
	hud_hoe.max_value = 1.0
	hud_hoe.value = 0.0
	hud_hoe_icon.visible = false
	_build_hoe()
	_refresh_hud()

## Action bar state: grey idle, green acting.
func _set_action_bar(acting: bool) -> void:
	if hud_action_fill:
		hud_action_fill.bg_color = \
			Color(0.3, 0.95, 0.4) if acting \
			else Color(0.45, 0.45, 0.48)
	if hud_hoe_icon:
		hud_hoe_icon.visible = false

func _toggle_rewards() -> void:
	rewards_open = not rewards_open
	# One overlay at a time (round twenty-eight):
	# Rewards sat buried-but-tappable under the bag
	# panel, and the bag opened over Rewards.
	if rewards_open and bag_panel != null \
			and is_instance_valid(bag_panel):
		bag_panel.visible = false
	if rewards_panel:
		rewards_panel.visible = rewards_open
	if rewards_b:
		rewards_b.text = "🎁 Rewards  ▴" if rewards_open else "🎁 Rewards  ▾"

## Ad hook tap. Release: starts the rewarded ad, callback claims.
## No dev/test claim path exists in shipped code.
func _on_ad_hook(placement_id: String) -> void:
	# Remove Ads owned: claim straight away, no ad plays, same
	# daily limits, extras included. Otherwise wait for the SDK.
	var impression := ""
	if meta.remove_ads:
		impression = "adfree:%s:%d" % [placement_id,
			int(Time.get_unix_time_from_system() * 1000.0)]
	else:
		# _say, not hud_prompt: the pond prompt refresh
		# erases hud_prompt every frame (round seventeen).
		_say("Ads are not wired yet. No reward taken.")
		return
	var result: Dictionary = meta.claim_ad_reward(
		placement_id, "farm", impression)
	var extra := ""
	if int(result.get("shards", 0)) > 0:
		extra = " +%d premium gems +%d shards." % [
			int(result.get("premium_gems", 0)),
			int(result.get("shards", 0))]
	_say((("Meal tripled to 60 min, elixir to 180. Clocks tick closed, persist death." + extra)
		if str(result["currency"]) == "meal_boost"
		else ("Fishing boost on: max wait half, 30 min." + extra)
		if str(result["currency"]) == "fishing_boost"
		else ("Boost on: full can, half tend, 10 min." + extra)
		if str(result["currency"]) == "boost"
		else "+%d %s from reward.%s" % [
			int(result["amount"]), str(result["currency"]), extra]) \
		if bool(result["ok"]) else "Reward: %s." % str(result["reason"]))
	_refresh_hud()

## Top HUD: seed in hand with count, blue water bar, hoe
## timer. Buffs on you live in the top-left panel, named
## with effects (Micheal 2026-12-19); no premium, no
## Soul Shards on the farm.
func buff_cluster_text() -> String:
	return "\n".join(FarmStatus.buff_lines(meta))

## HUD contexts (Micheal 06:38): seed + water only in
## fenced plots, bait only fishing, bait overtakes seed.
func _hud_contexts() -> Dictionary:
	# Area triggers immediate (Micheal 06:56): anywhere
	# inside a fenced field pops seed + water, standing
	# on the pier at any point pops bait. Not nearest
	# plot, not dock exact point.
	var fishing: bool = pond != null and (pond.state() != "idle"
		or _on_pier())
	var in_fenced_plots: bool = _in_fenced_area() \
		or tend_plot >= 0 or water_plot >= 0
	return {"fishing": fishing,
		"in_fenced_plots": in_fenced_plots and not fishing}

func _in_fenced_area() -> bool:
	var flat := Vector2(player.position.x, player.position.z)
	for center in [FarmLayout.FIELD_AT, FarmLayout.FIELD2_AT]:
		var rect := Rect2(center - Vector2(3.6, 3.6),
			Vector2(7.2, 7.2))
		if rect.has_point(flat):
			return true
	return false

func _on_pier() -> bool:
	var pier: Dictionary = layout.get("pier", {})
	if pier.is_empty():
		return false
	var landing: Vector2 = pier.get("landing", Vector2.ZERO)
	var dir: Vector2 = pier.get("dir", Vector2(-1, 0))
	var length := float(pier.get("length", 0.0))
	var flat := Vector2(player.position.x, player.position.z)
	var rel := flat - landing
	var along := clampf(rel.dot(dir), 0.0, length)
	var closest := landing + dir * along
	return flat.distance_to(closest) <= 2.2

func _cycle_bait() -> void:
	var order := ["bread", "worm", "glow_grub", "koi_lure"]
	var i := order.find(meta.selected_bait)
	for step in order.size():
		var next: String = order[(i + 1 + step) % order.size()]
		if pond.bait_count(next) > 0:
			meta.selected_bait = next
			break
	pond.select_bait(meta.selected_bait)
	meta.save_meta()
	_refresh_hud()

## Koi cash-in (Micheal 06:40): banner, ember payout,
## gobble loot/XP sounds tier scaled, sexy.

## Farm SFX bank must load placeholders then real
## files like main does; an empty bank made every
## farm sound silent, coin ding included (09:49).
func _ensure_farm_sound() -> void:
	if _farm_sound != null:
		return
	var AudioManager := preload(
		"res://addons/audio/audio_manager.gd")
	var SoundBank := preload("res://addons/audio/sound_bank.gd")
	_farm_sound = AudioManager.new()
	var bank = SoundBank.new()
	bank.make_placeholders()
	bank.load_from_folder("res://data/sfx")
	_farm_sound.bank = bank
	add_child(_farm_sound)

func _koi_cash_in(outcome: Dictionary) -> void:
	var tier := str(outcome.get("koi_tier", "cinder"))
	var embers := int(outcome.get("embers_gained", 0))
	if catch_label:
		catch_label.text = "🔥 %s KOI! +%d embers 🔥" % [
			tier.capitalize(), embers]
		catch_label.visible = true
		catch_label.scale = Vector2(0.5, 0.5)
		catch_label.pivot_offset = Vector2(300, 30)
		var pop := create_tween()
		pop.tween_property(catch_label, "scale",
			Vector2(1.2, 1.2), 0.2).set_trans(Tween.TRANS_BACK)
		pop.tween_property(catch_label, "scale", Vector2.ONE, 0.15)
		pop.tween_interval(2.2)
		pop.tween_callback(func() -> void:
			catch_label.visible = false)
	_ensure_farm_sound()
	# Gobble arpeggio: pickup, gem, level by tier.
	last_koi_sound = "gem_pickup"
	_farm_sound.play("pickup")
	_farm_sound.play("gem_pickup")
	if tier in ["blaze", "phoenix"]:
		_farm_sound.play("level")

func _refresh_hud() -> void:
	meta.ad_boost_tick()
	var ctx := _hud_contexts()
	if hud_seed_row:
		hud_seed_row.visible = bool(ctx["in_fenced_plots"])
		for kind in SEED_TYPES:
			var chip: PanelContainer = hud_seed_chips[kind]
			# Only in-hand icon + number up top
			# (Micheal 11:52), not every seed type.
			chip.visible = kind == hand_seed
			var count := int(meta.seed_stock.get(kind, 0))
			(chip.find_child("Amount", true, false)
				as Label).text = \
				"×%d" % count
			chip.modulate = Color(1.25, 1.15, 0.75) \
				if kind == hand_seed and count > 0 \
				else Color(1, 1, 1) if count > 0 \
				else Color(0.45, 0.45, 0.45, 0.65)
	if hud_bait_row:
		hud_bait_row.visible = bool(ctx["fishing"])
		if pond and pond.selected_bait != meta.selected_bait:
			pond.select_bait(meta.selected_bait)
		for kind in BAIT_TYPES:
			var chip: PanelContainer = hud_bait_chips[kind]
			# Only selected bait icon + number up
			# top (Micheal 12:56), no name.
			chip.visible = kind == meta.selected_bait
			var count: int = pond.bait_count(kind) \
				if pond else 0
			(chip.find_child("Amount", true, false)
				as Label).text = "×%d" % count
			chip.modulate = Color(1.25, 1.15, 0.75) \
				if kind == meta.selected_bait \
					and count > 0 \
				else Color(1, 1, 1) if count > 0 \
				else Color(0.45, 0.45, 0.45, 0.65)
	if hud_farm_element:
		hud_farm_element.visible = \
			bool(ctx["in_fenced_plots"]) \
			or water_plot >= 0 or tend_plot >= 0
	if hud_water:
		hud_water.visible = true
		if hud_water_icon:
			hud_water_icon.visible = true
		hud_water.max_value = maxi(1, meta.water_can_capacity())
		hud_water.value = meta.water_can
	if shop_b:
		shop_b.visible = meta.shop_unlocked
		shop_b.text = "🛒 Shop  🪙 %d" % meta.gold
	FarmStatusPanel.update(farm_panel,
		FarmStatus.data(meta, -1, weather, phase))
	for ad_pair in [[ad_gold_b, "farm_gold"],
			[ad_gems_b, "farm_gems"], [ad_boost_b, "farm_boost"],
			[ad_fishing_b, "farm_fishing"],
			[ad_meals_b, "farm_meals"]]:
		var ad_btn: Button = ad_pair[0]
		if ad_btn:
			ad_btn.text = meta.ad_button_label(str(ad_pair[1]))
			# Ready-light law: lit exactly when the tap
			# pays (Remove Ads claim, cap and cooldown
			# both clear), dead otherwise.
			var pays: bool = meta.ad_claimable(str(ad_pair[1]))
			ad_btn.modulate = READY_GREEN if meta.remove_ads \
				and pays else Color.WHITE
			ad_btn.disabled = not pays
	if rewards_sub:
		rewards_sub.text = "No ads. Claim exactly what's listed." \
			if meta.remove_ads else \
			"Watch an ad, get exactly what's listed."

## The hoe you watch while tending: handle and blade, hidden
## until a tend starts, swung slow in _process.
func _build_hoe() -> void:
	hoe = Node3D.new()
	hoe.name = "Hoe"
	hoe.visible = false
	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.034
	handle_mesh.bottom_radius = 0.044
	handle_mesh.height = 1.65
	handle.mesh = handle_mesh
	handle.material_override = Textures.material(
		"bark", Color(0.55, 0.38, 0.2), 0.8)
	handle.position = Vector3(0, -0.60, 0)
	hoe.add_child(handle)
	var blade := MeshInstance3D.new()
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.42, 0.27, 0.055)
	blade.mesh = blade_mesh
	var blade_color := Color(0.6, 0.62, 0.68)
	if meta.has_epic_hoe:
		blade_color = Color(0.95, 0.72, 0.25) # legendary gold
	elif meta.hoe_tier >= 1:
		blade_color = Color(0.72, 0.78, 0.88) # shop steel
	blade.material_override = Textures.material(
		"metal", blade_color, 0.8)
	# Blade hangs off the handle end toward the user, cutting edge
	# down/back, near-perpendicular to the handle. The old -1.15 rad
	# tilt folded it acute against the handle, upside down in video.
	blade.position = Vector3(0, -1.45, 0.14)
	blade.rotation.x = 0.35
	hoe.add_child(blade)
	# Dressed hoe (Micheal 2026-12-19 sexy tend): leather
	# grip wraps where the hands land, steel ferrule at
	# the blade socket, bright cutting edge, rivets.
	for grip_y in [0.12, -0.82]:
		var grip := MeshInstance3D.new()
		grip.name = "GripWrap"
		var grip_mesh := CylinderMesh.new()
		grip_mesh.top_radius = 0.055
		grip_mesh.bottom_radius = 0.055
		grip_mesh.height = 0.34
		grip.mesh = grip_mesh
		grip.material_override = Textures.material(
			"cloth", Color(0.32, 0.18, 0.09), 0.9)
		grip.position = Vector3(0, grip_y, 0)
		hoe.add_child(grip)
	var ferrule := MeshInstance3D.new()
	ferrule.name = "Ferrule"
	var ferrule_mesh := CylinderMesh.new()
	ferrule_mesh.top_radius = 0.085
	ferrule_mesh.bottom_radius = 0.095
	ferrule_mesh.height = 0.22
	ferrule.mesh = ferrule_mesh
	ferrule.material_override = Textures.material(
		"metal", Color(0.45, 0.47, 0.52), 0.6)
	ferrule.position = Vector3(0, -1.30, 0)
	hoe.add_child(ferrule)
	var edge := MeshInstance3D.new()
	edge.name = "CuttingEdge"
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(0.44, 0.07, 0.04)
	edge.mesh = edge_mesh
	edge.material_override = Textures.material(
		"metal", blade_color.lightened(0.35), 0.35)
	edge.position = Vector3(0, -1.60, 0.20)
	edge.rotation.x = 0.35
	hoe.add_child(edge)
	for rivet_x in [-0.16, 0.16]:
		var rivet := MeshInstance3D.new()
		rivet.name = "Rivet"
		var rivet_mesh := SphereMesh.new()
		rivet_mesh.radius = 0.045
		rivet_mesh.height = 0.09
		rivet.mesh = rivet_mesh
		rivet.material_override = ferrule.material_override
		rivet.position = Vector3(rivet_x, -1.40, 0.10)
		hoe.add_child(rivet)
	add_child(hoe)

## Generic farm tool visual from ToolPoses data: watering can,
## fishing rod, seed pouch. Shown briefly on the action, arms in
## staggered forward grips, arc from the pose table.
func _show_tool(name: String, duration: float = 1.2) -> void:
	if tool:
		tool.queue_free()
	tool_name = name
	tool_t = duration
	tool = Node3D.new()
	tool.name = "Tool"
	var pose: Dictionary = ToolPoses.pose(name)
	var body := MeshInstance3D.new()
	if name == "watering_can":
		var can := CylinderMesh.new()
		can.top_radius = 0.22
		can.bottom_radius = 0.28
		can.height = 0.45
		body.mesh = can
		body.material_override = Textures.material("metal", Color(0.35, 0.55, 0.75), 0.7)
		body.position = Vector3(0, -0.18, -0.1)
		# Can geometry right side up (Micheal
		# 2026-12-21 07:29 fill can still upside
		# down): spout rises from the lower body
		# angled up-forward to a rose head, handle
		# is a vertical arch over the top. The old
		# spout pointed down-forward at rest and
		# the handle lay flat like a lid, so the
		# can read inverted in hand while filling.
		var spout := MeshInstance3D.new()
		var spout_mesh := CylinderMesh.new()
		spout_mesh.top_radius = 0.035
		spout_mesh.bottom_radius = 0.07
		spout_mesh.height = 0.7
		spout.mesh = spout_mesh
		spout.material_override = body.material_override
		spout.position = Vector3(0, -0.18, -0.48)
		spout.rotation.x = -0.96
		tool.add_child(spout)
		var rose := MeshInstance3D.new()
		var rose_mesh := CylinderMesh.new()
		rose_mesh.top_radius = 0.09
		rose_mesh.bottom_radius = 0.05
		rose_mesh.height = 0.08
		rose.mesh = rose_mesh
		rose.material_override = body.material_override
		rose.position = Vector3(0, 0.04, -0.79)
		rose.rotation.x = -0.96
		tool.add_child(rose)
		var handle := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.15
		torus.outer_radius = 0.20
		handle.mesh = torus
		handle.material_override = body.material_override
		handle.position = Vector3(0, 0.10, -0.05)
		handle.rotation.z = PI / 2.0
		tool.add_child(handle)
	elif name == "fishing_rod":
		var rod := CylinderMesh.new()
		rod.top_radius = 0.025
		rod.bottom_radius = 0.05
		rod.height = 2.6
		body.mesh = rod
		body.material_override = Textures.material("bark", Color(0.4, 0.28, 0.16), 0.8)
		# Rod axis forward, parallel to ground at rest.
		body.position = Vector3(0, 0, -0.85)
		body.rotation.x = -PI / 2.0 ## thin tip forward, thick butt in hand
	else:
		var pouch := SphereMesh.new()
		pouch.radius = 0.2
		pouch.height = 0.4
		body.mesh = pouch
		body.material_override = Textures.material("cloth", Color(0.65, 0.5, 0.3), 0.9)
		body.position = Vector3(0, -0.45, -0.2)
	tool.add_child(body)
	if name == "fishing_rod":
		# Grip wrap + reel disc at the hand end, so the butt
		# reads as the handle and the thin end as the tip.
		var grip := MeshInstance3D.new()
		var grip_mesh := CylinderMesh.new()
		grip_mesh.top_radius = 0.065
		grip_mesh.bottom_radius = 0.065
		grip_mesh.height = 0.45
		grip.mesh = grip_mesh
		grip.material_override = Textures.material(
			"cloth", Color(0.25, 0.15, 0.08), 0.9)
		grip.position = Vector3(0, 0, 0.25)
		grip.rotation.x = PI / 2.0
		tool.add_child(grip)
		var reel := MeshInstance3D.new()
		reel.name = "ReelSpin"
		var reel_mesh := CylinderMesh.new()
		reel_mesh.top_radius = 0.14
		reel_mesh.bottom_radius = 0.14
		reel_mesh.height = 0.07
		reel.mesh = reel_mesh
		reel.material_override = Textures.material(
			"metal", Color(0.75, 0.65, 0.25), 0.4)
		reel.position = Vector3(0, -0.16, -0.05)
		reel.rotation.z = PI / 2.0
		tool.add_child(reel)
		var crank := MeshInstance3D.new()
		crank.name = "ReelCrank"
		var crank_mesh := CylinderMesh.new()
		crank_mesh.top_radius = 0.03
		crank_mesh.bottom_radius = 0.03
		crank_mesh.height = 0.18
		crank.mesh = crank_mesh
		crank.material_override = reel.material_override
		crank.position = Vector3(0.10, -0.16, -0.05)
		tool.add_child(crank)
	add_child(tool)

func _update_tool(delta: float) -> void:
	if pond != null and pond.state() != "idle":
		if tool == null or tool_name != "fishing_rod" \
				or not tool.visible:
			_show_tool("fishing_rod", 999.0)
		tool_t = 999.0
	if tool == null or tool_t <= 0.0:
		fishing_pose.clear()
		watering_pose.clear()
		return
	tool_t -= delta
	if tool_t <= 0.0:
		tool.visible = false
		fishing_pose.clear()
		watering_pose.clear()
		return
	var pose: Dictionary = ToolPoses.pose(tool_name)
	var swing := sin(_t * 5.0)
	if tool_name == "watering_can":
		# Watering love (Micheal 06:51): lift, pour tilt,
		# WaterStream droplets, sway, settle. Frac from
		# the real watering clock; pond fill reads pour.
		var frac := 0.5
		if water_plot >= 0 and meta.water_seconds() > 0.0:
			frac = clampf(water_t / meta.water_seconds(), 0.0, 1.0)
		watering_pose.apply(player, tool, frac, _t,
			water_plot >= 0)
	else:
		watering_pose.clear()
	if tool_name != "watering_can":
		tool.position = player.position + Vector3(0, 1.3, 0) \
			+ Vector3(-sin(player.facing_yaw), 0, -cos(player.facing_yaw)) * 0.7 \
			+ Vector3(cos(player.facing_yaw), 0, -sin(player.facing_yaw)) * 0.35
		tool.rotation = Vector3(float(pose.arc_base) + swing * float(pose.arc_amp),
			player.facing_yaw, 0)
	if tool_name == "fishing_rod" and pond != null:
		# Pole sits in the hands: lower, closer, arms raised to it.
		tool.position = player.position + Vector3(0, 0.92, 0) \
			+ Vector3(-sin(player.facing_yaw), 0,
				-cos(player.facing_yaw)) * 0.55 \
			+ Vector3(cos(player.facing_yaw), 0,
				-sin(player.facing_yaw)) * 0.35
		# Pole still in hand. Hold to reel: pulls up toward 90
		# degrees with bend. Release: settles back horizontal.
		var holding: bool = pond.state() == "reeling" \
			and touch != null and touch.interact_held
		# Slow graded lift: ~1s of holding to vertical on an
		# easy fish, fight ceiling keeps hard fish horizontal.
		_pole_lift = move_toward(_pole_lift,
			1.0 if holding else 0.0,
			delta * (1.1 if holding else 2.2))
		var bend: float = pond.session.tension / 100.0 * 0.35 \
			if pond.state() == "reeling" else 0.0
		# Fight readout: rarity + live tension resist the lift.
		var fight := 0.0
		if pond.state() == "reeling":
			var fid: String = pond.session.fish_id
			var rarity := 2
			if Fishing.FISH.has(fid):
				rarity = int(Fishing.FISH[fid]["rarity"])
			fight = clampf(rarity / 2.0 * 0.7
				+ pond.session.tension / 100.0 * 0.3
				+ (0.15 if pond.session.struggling else 0.0), 0.0, 1.0)
		tool.rotation.x = pole_angle(_pole_lift, fight) - bend
	for arm_name in ["ArmL", "ArmR"]:
		var arm := player.find_child(arm_name, true, false) as Node3D
		if arm:
			if tool_name == "fishing_rod" and pond != null:
				pass # fishing_pose IK below owns both arms
			elif tool_name == "watering_can":
				pass # watering_pose IK above owns both arms
			else:
				var grip: float = pose.grip_l if arm_name == "ArmL" else pose.grip_r
				arm.rotation.x = grip + swing * float(pose.grip_swing)
	if tool_name == "fishing_rod" and pond != null \
			and pond.state() != "idle":
		# Pole tucked right (side offset above), right
		# hand end, left up at reel, right spins reel
		# pulling in (Micheal 06:34).
		fishing_pose.apply(player, tool, pond.state(),
			touch != null and touch.interact_held, delta)
	else:
		# Idle, walked away, or tool swapped: release
		# the fishing arms (Micheal 10:09 EST).
		fishing_pose.clear()

## Fertilizer rides the tend itself (Micheal 2026-12-19):
## the bare prepare tend checks the bag first, any
## later growing tend can still add it, never a
## separate interact step. An interrupted tend spends
## nothing. Once per plot, cleared at harvest.
func _apply_bag_fertilizer(plot: Dictionary) -> bool:
	if meta.fertilizer <= 0 \
			or bool(plot.get("fertilized", false)):
		return false
	meta.fertilizer -= 1
	plot["fertilized"] = true
	return true

## One tending motion: slow hoe swings, green timer bar fills,
## stage advances when the bar completes. Watch it happen.
func _start_tend(i: int) -> void:
	tend_plot = i
	tend_anchor = player.position
	tend_t = 0.0
	tend_start_unix = Time.get_unix_time_from_system()
	hoe.visible = true
	hoe_anim.setup(self, player)
	hud_hoe.visible = true
	_set_action_bar(true)
	hud_hoe.max_value = tend_seconds()
	hud_hoe.value = 0.0
	var to_plot: Vector3 = plot_pos[i] - player.position
	player.facing_yaw = atan2(-to_plot.x, -to_plot.z)
	_say("Tending plot %d..." % (i + 1))

## Watering takes time, same completion bar as tending:
## base can 10s, shop can 8s (9 slots), legendary gift can
## 2s (36 slots). Stage advances only when the bar completes.
## Watering is a real step (Micheal 2026-12-19: it had
## disappeared): dry planting lands seeded, Action at the
## plot waters with the can. Only an actual rain shower
## (or the sprinkler) waters for free.
func _raining_now(now_unix: int = -1) -> bool:
	if now_unix < 0:
		now_unix = int(Time.get_unix_time_from_system())
	return FarmWeather.is_raining_at(int(meta.world_seed),
		FarmWeather.game_unix(now_unix, meta.season_start_unix))

func _start_water(i: int) -> void:
	water_plot = i
	water_anchor = player.position
	water_t = 0.0
	water_start_unix = Time.get_unix_time_from_system()
	_show_tool("watering_can", meta.water_seconds()) ## can stays in hands entire watering
	_set_action_bar(true)
	hud_hoe.visible = true
	hud_hoe.max_value = meta.water_seconds()
	hud_hoe.value = 0.0
	hud_water.max_value = maxi(1, meta.water_can_capacity())
	hud_water.value = meta.water_can
	if hud_farm_element:
		hud_farm_element.visible = true
	var to_plot: Vector3 = plot_pos[i] - player.position
	player.facing_yaw = atan2(-to_plot.x, -to_plot.z)
	_say("Watering plot %d..." % (i + 1))

func _update_water(delta: float) -> void:
	if water_plot < 0:
		return
	var drift := Vector2(player.position.x - water_anchor.x,
		player.position.z - water_anchor.z).length()
	if drift > TEND_TOLERANCE:
		water_plot = -1
		_set_action_bar(false)
		hud_hoe.value = 0.0
		tool_t = 0.0
		if tool: tool.visible = false
		_say("Watering stopped, walked away from the plot.")
		return
	water_t = maxf(water_t + delta,
		Time.get_unix_time_from_system() - water_start_unix)
	hud_hoe.value = water_t
	if water_t >= meta.water_seconds():
		var i := water_plot
		water_plot = -1
		_set_action_bar(false)
		hud_hoe.value = 0.0
		tool_t = 0.0
		if tool: tool.visible = false
		var plot: Dictionary = meta.farm_plots[i]
		if PlotStages.stage_for(plot) == "seeded":
			plot.state = PlotStages.advance("seeded", "water")
			plot["watered"] = true
			# Watering starts the timer (2026-12-23).
			_start_grow_clock(plot,
				int(Time.get_unix_time_from_system()))
			meta.farm_plots[i] = plot
			meta.save_meta()
			_refresh_crops()
			_refresh_timer_bar(i)
			_say("Watered plot %d. %dh clock running, tend to cut it." % [
				i + 1, PlotStages.HALF_GROW_SECONDS / 3600])

## Watered plots finish on the real clock even
## untouched; the timer starts at watering.
func _update_growth_clock() -> void:
	var now := int(Time.get_unix_time_from_system())
	var changed := false
	for i in meta.farm_plots.size():
		var plot: Dictionary = meta.farm_plots[i]
		if str(plot.get("state", "")) in ["watered", "half"]:
			# Exact 24h correction: standing seasonal
			# spans normalize back, sprinkler stays 12h.
			var span := PlotStages.normalized_grow_span(plot)
			if int(plot.get("grow_span", span)) != span \
					or (span == PlotStages.HALF_GROW_SECONDS / 2
						and not bool(plot.get(
							"sprinkler_clock", false))):
				plot["grow_span"] = span
				plot["sprinkler_clock"] = \
					span == PlotStages.HALF_GROW_SECONDS / 2
				meta.farm_plots[i] = plot
				changed = true
		if str(plot.get("state", "")) in ["watered", "half"] \
				and PlotStages.clock_progress(plot, now) >= 1.0:
			plot.state = "full"
			meta.farm_plots[i] = plot
			changed = true
			_say("Plot %d full grown. Pick it." % (i + 1))
	if changed:
		meta.save_meta()
		_refresh_crops()
	# Crop time left ticks real time (Micheal
	# 2026-12-21 06:06 EST): create/remove/refresh
	# every second, label only, no bar.
	for i in mini(timer_bars.size(),
			meta.farm_plots.size()):
		_refresh_timer_bar(i)

## Ground under a tend-stance ankle: bed top inside a
## plot footprint, terrain elsewhere, so planted feet
## step onto the bed edge instead of sinking through
## it or floating over the grass (round 149).
func _foot_ground_y(x: float, z: float) -> float:
	var y: float = terrain.height_at(x, z)
	var half := FarmLayout.PLOT_SIZE * 0.5
	for pp in plot_pos:
		if absf(x - pp.x) <= half and absf(z - pp.z) <= half:
			y = maxf(y, pp.y + 0.42)
	return y

func _update_tend(delta: float) -> void:
	if tend_plot < 0:
		return
	# Tiny move or spin keeps tending; walking away stops it.
	var drift := Vector2(player.position.x - tend_anchor.x,
		player.position.z - tend_anchor.z).length()
	if drift > TEND_TOLERANCE:
		tend_plot = -1
		hoe.visible = false
		hoe_anim.clear()
		_set_action_bar(false)
		hud_hoe.value = 0.0
		_say("Tending stopped, walked away from the plot.")
		return
	# Wall clock, not frame delta: hoeing continues while
	# tabbed out / backgrounded, elapsed time counts.
	tend_t = maxf(tend_t + delta,
		Time.get_unix_time_from_system() - tend_start_unix)
	hud_hoe.value = tend_t
	# Sexy tend cycle (addons/hoe_tend_anim): lift, strike,
	# bite with dirt, drag to feet, recover. Whole body
	# works, blade solved onto the soil top (plot bed
	# surface sits ~0.42 over plot_pos).
	hoe_anim.apply(player, hoe, tend_t, delta,
		plot_pos[tend_plot].y + 0.42, _foot_ground_y)
	if tend_t >= tend_seconds():
		var i := tend_plot
		tend_plot = -1
		hoe.visible = false
		hoe_anim.clear()
		_set_action_bar(false)
		hud_hoe.value = 0.0
		var plot: Dictionary = meta.farm_plots[i]
		var stage := PlotStages.stage_for(plot)
		if plot.get("pest") is Dictionary:
			_say("Cleared %s off plot %d." % [str(plot.pest.kind), i + 1])
			# Bank the slowed segment before full rate
			# resumes: clearing never snaps progress.
			PlotStages.bank_growth(plot,
				int(Time.get_unix_time_from_system()))
			plot.erase("pest")
		var fertilizer_note := ""
		if stage in ["empty", "watered", "half"] \
				and _apply_bag_fertilizer(plot):
			fertilizer_note = " Fertilizer added from bag" \
				+ " (grow clock -20%%, bags left %d)." \
				% meta.fertilizer
		if stage == "empty":
			# Bare tend prepares the plot ready to
			# plant, fertilizer checked first
			# (Micheal 2026-12-23 order).
			plot.state = PlotStages.advance("empty", "tend")
			_say("Plot %d tended, ready to plant.%s" % [
				i + 1, fertilizer_note])
		elif stage in ["watered", "half"]:
			# Growing tend as normal: cuts the clock
			# that started at watering. A legacy
			# watered plot with no clock stamp starts
			# it here rather than losing the tend.
			if int(plot.get("half_at", 0)) <= 0:
				_start_grow_clock(plot,
					int(Time.get_unix_time_from_system()))
			plot.state = "half"
			# Tend cut by hoe tier: base 20% x5, shop 33.34% x3,
			# legendary 50% x2 (Micheal).
			var tier := 2 if meta.has_epic_hoe else (1 if meta.hoe_tier >= 1 else 0)
			var cut := PlotStages.tend_cut_for_tier(tier)
			plot["tend_cuts"] = int(plot.get("tend_cuts", 0)) + 1
			plot["tend_cut_total"] = float(plot.get("tend_cut_total", 0.0)) + cut
			var progress := PlotStages.clock_progress(plot,
				int(Time.get_unix_time_from_system()))
			if progress >= 1.0:
				plot.state = "full"
				_say("Plot %d full grown. Pick it.%s" % [
					i + 1, fertilizer_note])
			else:
				_say("Plot %d half grown %d%%. Tend cut %d%%.%s" % [
					i + 1, int(progress * 100.0), int(cut * 100.0),
					fertilizer_note])
		meta.farm_plots[i] = plot
		meta.save_meta()
		_refresh_crops()
		_refresh_timer_bar(i)
		_refresh_hud()


var _last_hud_ctx := {}
func _process(delta: float) -> void:
	_t += delta
	# Spawn persists every 2s when moved, not only
	# the minute tick or a clean exit (Micheal 09:48:
	# farm forgot logoff position, stale, twice).
	_spawn_save_t += delta
	if _spawn_save_t >= 2.0:
		_spawn_save_t = 0.0
		_save_farm_spawn()
	# Context HUD pops the frame you enter the fence or
	# step on the pier, not at the next minute tick
	# (Micheal 06:56: standing on a plot a long time).
	if player != null and hud_bait_row != null:
		var ctx_now := _hud_contexts()
		if ctx_now != _last_hud_ctx:
			_last_hud_ctx = ctx_now
			_refresh_hud()
	if hud_hoe_icon:
		hud_hoe_icon.visible = false
	if hud_rod_icon and reel_bar:
		hud_rod_icon.visible = reel_bar.visible
	if _farm_music and farm_pc:
		# Farm music stops while a PC game is selected.
		var in_game: bool = farm_pc.mode in ["boot", "game"]
		if in_game and _farm_music.playing:
			_farm_music.stream_paused = true
		elif not in_game and _farm_music.stream_paused:
			_farm_music.stream_paused = false
	_sky_hour = FarmWeather.game_hour(
		int(Time.get_unix_time_from_system()),
		meta.season_start_unix)
	_sky_fx(delta)
	_apply_season_visuals()
	# Calendar ticks each real minute; phase icon follows the sky.
	var minute := int(Time.get_unix_time_from_system()) / 60
	if minute != _calendar_minute:
		_calendar_minute = minute
		# Week can turn while standing here: reset then,
		# not at next launch (diagnostic load-only weekly).
		if meta.apply_weekly_season():
			_say("A new week. Shards cleared, rivals rerolled.")
		var season_now := SeasonClock.season_of(int(Time.get_unix_time_from_system()))
		if season_now != _decor_season and not decor_refs.is_empty():
			_decor_season = season_now
			var old_root: Node = decor_refs.get("root")
			if old_root != null and is_instance_valid(old_root):
				remove_child(old_root)
				old_root.free()
			decor_refs = FarmSeasonDecor.build(self, _decor_season, {"seed": int(meta.world_seed), "fence_rect": Rect2(FarmLayout.FIELD2_AT - Vector2(3.2, 3.2), Vector2(6.4, 6.4))})
		var real_now := int(Time.get_unix_time_from_system())
		phase = FarmWeather.phase_of(FarmWeather.game_hour(
			real_now, meta.season_start_unix))
		# Game day turns every 2 real hours, even standing here.
		var new_day := FarmWeather.day_index(FarmWeather.game_unix(
			real_now, meta.season_start_unix))
		if new_day != farm_day:
			farm_day = new_day
			weather = FarmWeather.weather_for(meta.world_seed, farm_day)
			weather_tomorrow = FarmWeather.weather_for(
				meta.world_seed, farm_day + 1)
			# Daily mail + prestige gift generate on
			# the turn, not only farm entry (round
			# twenty-eight). Enqueue dedupe latches.
			Mailbox.daily(meta.mail, meta.rival_state,
				farm_day, weather_tomorrow)
			if meta.prestige_gift_roll(farm_day) \
					and Mailbox.enqueue(meta.mail,
						"Prestige", "gift", farm_day,
						"A Gilded Heartseed, for the road you have walked."):
				meta.gift_stock["heartseed"] = \
					int(meta.gift_stock.get(
						"heartseed", 0)) + 1
			meta.save_meta()
			_refresh_hud()
		# Rain lands live on every plot (Micheal
		# 2026-12-19): seeded waters, half earns bonus,
		# each minute standing here, not only entry or
		# day turn. Idempotent latches inside.
		_save_farm_spawn()
		if _apply_weather_to_plots():
			_refresh_crops()
			meta.save_meta()
			if _weather_note != "":
				_last_say = _weather_note
		_refresh_hud() # calendar + buff clocks stay live
		if status and _last_say != "":
			_say(_last_say)
	if pond != null and pond.state() != "idle":
		# Face the water, pole over the pond, never inland.
		var pier_dir: Vector2 = layout.get("pier", {}).get(
			"dir", Vector2(-1, 0))
		player.facing_yaw = atan2(-pier_dir.x, -pier_dir.y)
		if _fish_anchor == Vector3.INF:
			_fish_anchor = player.position
		elif player.position.distance_to(_fish_anchor) > 2.5:
			# Walk away, fishing stops. Pole unsticks, line in.
			_apply_pond(pond.cancel())
			_fish_anchor = Vector3.INF
			if tool and tool_name == "fishing_rod":
				tool.visible = false
				tool_t = 0.0
			# Line cleanup: nothing fishing-shaped left behind.
			_pole_lift = 0.0
			for node in [bobber, line_mesh, fish_shadow, fish_jump]:
				if node:
					node.visible = false
			for ring in ripples:
				ring.visible = false
			if reel_bar:
				reel_bar.visible = false
			pass ## no fishing text
		else:
			pond.set_holding(touch != null and touch.interact_held)
			_apply_pond(pond.tick(delta * 1000.0))
	elif pond != null and pond.state() == "idle":
		_fish_anchor = Vector3.INF
		_cleanup_fishing()
	_animate_bobber()
	for j in pest_nodes.size():
		if pest_nodes[j]:
			pest_nodes[j].position.y = plot_pos[j].y + 2.2 + sin(_t * 3.0 + j) * 0.12
			var pulse := 1.0 + sin(_t * 5.0 + j) * 0.15
			pest_nodes[j].scale = Vector3.ONE * pulse
	_refresh_pond_prompt()
	if not cooking_refs.is_empty():
		CookingStations.animate(cooking_refs, _t)
		var station := _nearest_cooking_station()
		if hud_prompt and station != "" \
				and not (bag_panel and bag_panel.visible):
			hud_prompt.text = CookingStations.prompt_for(station)
	if touch:
		touch.action_label = _action_label()
		touch.queue_redraw()
	_update_tend(delta)
	_update_water(delta)
	_update_tool(delta)
	_clock_tick += delta
	if _clock_tick >= 1.0:
		_clock_tick = 0.0
		_update_growth_clock()
	var pc_open: bool = farm_pc != null \
		and farm_pc.mode != "farm"
	# Character does not move while a panel is open
	# (Micheal 2026-12-19): shop/bag/craft/mail freeze
	# stick, keys, and pad, and the touch cluster hides
	# so a thumb outside the panel cannot walk him.
	var panel_open: bool = bag_panel != null \
		and is_instance_valid(bag_panel) and bag_panel.visible
	if not panel_open and _craft_overlay != null:
		_clear_craft_overlay() # no invisible blocker
	# Separate scene feel: farm UI/buttons/touch fully
	# gone while PC open, restored on exit.
	if ui and ui.visible == pc_open:
		ui.visible = not pc_open
	if touch:
		touch.visible = not pc_open and not panel_open
	var frozen: bool = pc_open or panel_open or _decor_dragging
	var input: Vector2 = Vector2.ZERO if frozen \
		else (touch.stick if touch else Vector2.ZERO)
	if not frozen:
		# Keyboard/pad merge: stick y is down-screen, keys
		# read forward-positive, so flip into stick space.
		var keys := Vector2(
			Input.get_action_strength("move_right")
				- Input.get_action_strength("move_left"),
			-(Input.get_action_strength("move_forward")
				- Input.get_action_strength("move_back")))
		input = (input + keys).limit_length(1.0)
	player.move_input = Vector2(input.x, -input.y)
	if shadow_blob and terrain:
		var ground_y: float = terrain.height_at(
			player.position.x, player.position.z)
		shadow_blob.position = Vector3(player.position.x,
			ground_y + 0.04, player.position.z)
		var air: float = clampf(player.position.y - ground_y, 0.0, 3.0)
		var blob_s: float = clampf(1.0 - air * 0.18, 0.45, 1.0)
		shadow_blob.scale = Vector3(blob_s, 1.0, blob_s)
	player.move_yaw = cam_yaw
	if input.length() > 0.1:
		var wish: Vector3 = player._wish_dir()
		player.facing_yaw = atan2(-wish.x, -wish.z)
	if player.position.y < -6.0:
		player.position = terrain.ground_position(
			FarmLayout.SPAWN_AT.x, FarmLayout.SPAWN_AT.y, 0.1)
		player.velocity = Vector3.ZERO
	var target := player.position + Vector3(0, 1.4, 0)
	var hut := FarmLayout.hut_at()
	var hut_yaw := FarmVisuals.facing_toward(hut, Vector2.ZERO)
	var local := Vector2(player.position.x - hut.x,
		player.position.z - hut.y).rotated(-hut_yaw)
	var inside_house := absf(local.x) < 4.6 \
		and absf(local.y) < 4.0
	if _decor_lock_b:
		_decor_lock_b.visible = inside_house \
			and not decor_nodes.is_empty() \
			and not pc_open and not panel_open
		if _decor_lock_b.visible and farm_panel:
			var under: float = farm_panel["panel"] \
				.get_global_rect().end.y + 8.0
			_decor_lock_b.offset_top = under
			_decor_lock_b.offset_bottom = under + 64.0
	var eff_dist := minf(cam_dist, 3.4) if inside_house \
		else cam_dist
	var eff_height := 0.42 if inside_house else 0.8
	var desired := player.position \
		+ Vector3(sin(cam_yaw), eff_height, cos(cam_yaw)) \
		* eff_dist
	cam.position = _camera_clear(target, desired, delta)
	cam.look_at(target)
	for i in crop_refs.size():
		if not crop_refs[i].is_empty():
			PlotStages.animate(crop_refs[i], _t)
		if i < timer_bars.size() and not timer_bars[i].is_empty():
			var bar_root: Node3D = timer_bars[i]["root"]
			bar_root.look_at(cam.position, Vector3.UP)
	if not pond_refs.is_empty():
		FarmVisuals.animate_pond(pond_refs, _t)
	if not interior_refs.is_empty():
		FarmInterior.animate(interior_refs, _t)
	if not decor_refs.is_empty():
		FarmSeasonDecor.animate(decor_refs, _t)
	for id in decor_nodes:
		PremiumDecorations.animate(decor_nodes[id], _t)
	if _decor_ring and _decor_ring.visible:
		var pulse := 1.0 + sin(_t * 5.0) * 0.05
		var base_r: float = float(PremiumDecorations
			.FOOTPRINT.get(decor_selected, 0.9)) + 0.25
		_decor_ring.scale = Vector3(base_r * pulse,
			1.0, base_r * pulse)

## Pull camera inside walls/roofs so interiors are visible.
var _cam_pos := Vector3.ZERO
func _camera_clear(target: Vector3, desired: Vector3, delta: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(target, desired, 1)
	var hit := space.intersect_ray(query)
	var goal := desired
	if not hit.is_empty():
		var d := target.distance_to(hit.position)
		goal = target + (desired - target).normalized() * clampf(d - 0.35, 1.8, cam_dist)
	if _cam_pos == Vector3.ZERO:
		_cam_pos = goal
	_cam_pos = _cam_pos.lerp(goal, minf(delta * 10.0, 1.0))
	return _cam_pos

func _say(t: String) -> void:
	_last_say = t
	if status:
		status.text = t
	_refresh_hud()

## One plot visual per stage, bed included: empty looks empty,
## prepared, seeded, watered, half, full. Rebuilt on change.
## White stones scattered on the dirt = fertilized (Micheal).
## Deterministic scatter per plot, bright against dark soil.
func _refresh_fertilizer_stones(i: int) -> void:
	var plot: Dictionary = meta.farm_plots[i]
	var show := bool(plot.get("fertilized", false)) \
		and PlotStages.stage_for(plot) != "empty"
	if show and fert_nodes[i]:
		return
	if not show and fert_nodes[i]:
		fert_nodes[i].queue_free()
		fert_nodes[i] = null
		return
	if not show:
		return
	var root := Node3D.new()
	root.position = plot_pos[i]
	add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + i * 131
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.99, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.88, 0.8)
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.9
	for n in 9:
		var stone := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = rng.randf_range(0.09, 0.14)
		ball.height = ball.radius * 1.2
		stone.mesh = ball
		stone.material_override = mat
		# Soil top sits ~0.42; stones at 0.16 were buried in bed.
		stone.position = Vector3(rng.randf_range(-0.55, 0.55),
			0.5, rng.randf_range(-0.55, 0.55))
		root.add_child(stone)
	fert_nodes[i] = root

const PEST_ICONS := {"aphids": "🐛", "blight": "🍂", "moles": "🦫"}
## Pest marker floating over the exact plot. Micheal
## 2026-12-22: display the pest only, no plot-number
## box beside it; the plot under it carries location.
func _refresh_pest_marker(i: int) -> void:
	var plot: Dictionary = meta.farm_plots[i]
	var pest = plot.get("pest")
	if pest is Dictionary and not pest_nodes[i]:
		var label := Label3D.new()
		label.text = PEST_ICONS.get(str(pest.kind), "🐛")
		label.font_size = 96
		label.pixel_size = 0.006
		label.no_depth_test = true
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = plot_pos[i] + Vector3(0, 2.2, 0) ## PEST_MARKER_Y above crop, HP-bar height
		label.modulate = Color(1.0, 0.85, 0.3)
		label.outline_size = 12
		add_child(label)
		pest_nodes[i] = label
	elif not (pest is Dictionary) and pest_nodes[i]:
		pest_nodes[i].queue_free()
		pest_nodes[i] = null

func _refresh_crops() -> void:
	_sync_plot_field()
	for i in crop_nodes.size():
		_refresh_fertilizer_stones(i)
		_refresh_pest_marker(i)
		var plot: Dictionary = meta.farm_plots[i]
		var want := PlotStages.stage_for(plot)
		if want == crop_stage[i] and crop_nodes[i]:
			continue
		if crop_nodes[i]:
			crop_nodes[i].queue_free()
			crop_nodes[i] = null
		crop_stage[i] = want
		var refs := PlotStages.build(self, want, plot_pos[i], str(plot.get("seed_kind", "herb")))
		crop_nodes[i] = refs["root"]
		crop_refs[i] = refs
		_refresh_timer_bar(i)

## Time left over growing plants from watering on,
## label only (Micheal 2026-12-21 06:06 EST).
func _refresh_timer_bar(i: int) -> void:
	var plot: Dictionary = meta.farm_plots[i]
	var half := str(plot.get("state", "")) in ["watered", "half"] \
		and int(plot.get("half_at", 0)) > 0
	if not half:
		if not timer_bars[i].is_empty():
			timer_bars[i]["root"].queue_free()
			timer_bars[i] = {}
		return
	if timer_bars[i].is_empty():
		timer_bars[i] = PlotStages.build_timer_bar(self, plot_pos[i])
	timer_bars[i]["span"] = \
		PlotStages.normalized_grow_span(plot)
	PlotStages.set_timer_bar(timer_bars[i], PlotStages.clock_progress(
		plot, int(Time.get_unix_time_from_system())))

func _nearest_plot() -> int:
	var best := -1
	var bd := 2.2
	for i in plot_pos.size():
		var d := Vector2(player.position.x - plot_pos[i].x, player.position.z - plot_pos[i].z).length()
		if d < bd:
			bd = d
			best = i
	return best

## Harvest ranges (Micheal 2026-12-21 06:03 EST):
## 1-3 for all crops, 0-2 seeds for all, fertilized
## doubles output. Weather and season growth effects
## stay intact (06:03): they move the clock, never
## these ranges.
static func harvest_yield(roll: float,
		fertilized: bool = false) -> int:
	var n := 1 + mini(2, int(clampf(roll, 0.0, 0.999) * 3.0))
	return n * 2 if fertilized else n
static func seed_drop(roll: float,
		fertilized: bool = false) -> int:
	var n := mini(2, int(clampf(roll, 0.0, 0.999) * 3.0))
	return n * 2 if fertilized else n

func _on_button(kind: String) -> void:
	if kind in ["Use", "Interact"]:
		kind = "Action"  # legacy aliases, one Action button now
	# PC open: farm buttons never hoe/plant/tend.
	if farm_pc and farm_pc.mode != "farm":
		return
	# Near the house PC, Interact/Use opens the computer.
	if kind == "Action" and farm_pc \
			and farm_pc.mode == "farm" \
			and player.position.distance_to(
				farm_pc.to_global(farm_pc.DESK)) < 3.5:
		farm_pc.open_terminal()
		return
	if kind == "Bag":
		_show_bag("bag")
		return
	if pond != null and pond.state() != "idle" and kind == "Action":
		_apply_pond(pond.press_use(phase))
		meta.save_meta()
		_refresh_hud()
		return
	if kind == "Action" and _nearest_cooking_station() != "":
		_show_bag(_nearest_cooking_station())
		return
	var i := _nearest_plot()
	# Same precedence as _action_label: mailbox before
	# berry, so the medallion and the press agree.
	if player.position.distance_to(mailbox_pos) < 2.5:
		_show_mail_panel()
		return
	if kind == "Action" and meta.shop_unlocked \
			and player.position.distance_to(
				_shop_door_pos()) < 3.0:
		_show_bag("shop")
		return
	if kind == "Action" and _nearest_berry() >= 0:
		_pick_berry(_nearest_berry())
		meta.save_meta()
		_refresh_hud()
		return
	elif PondContext.context_at(player.position, layout) != "away":
		# Position is the interface (Micheal): in the water fills
		# the can, dock is the only fishing spot, shore hints.
		var pond_action: Dictionary = PondContext.action_for(
			PondContext.context_at(player.position, layout), kind,
			pond.state() != "idle")
		match str(pond_action.get("action", "none")):
			"fill_can":
				_show_tool("watering_can", 1.6)
				meta.water_can = meta.water_can_capacity()
				_say("Filled watering can (%d/%d)" % [
					meta.water_can, meta.water_can_capacity()])
			"fish_press":
				_show_tool("fishing_rod", 2.0)
				pond.session.max_wait_mult = 0.5 if meta.ad_fishing_active() else 1.0
				pond.session.meal_wait_mult = FarmRecipes.FISHING_MEAL_WAIT_MULT if meta.fishing_meal_active() else 1.0
				pond.session.meal_rare_mult = FarmRecipes.FISHING_MEAL_RARE_MULT if meta.fishing_meal_active() else 1.0
				_apply_pond(pond.press_use(phase))
			"fish_cancel":
				_apply_pond(pond.cancel())
			_:
				_say(str(pond_action.get("hint",
					"Wade in to fill the can, dock to fish")))
	elif i >= 0:
		var plot: Dictionary = meta.farm_plots[i]
		var stage := PlotStages.stage_for(plot)
		# Contextual motions, no slot picking, Micheal
		# 2026-12-23 order: tend bare dirt first
		# (fertilizer checked), plant the seed in hand,
		# water and the timer starts, tend growing,
		# final pick. Each motion watched, bar and all.
		if tend_plot >= 0:
			_say("Tending...")
		elif stage == "empty" and not meta.has_sprinkler:
			_start_tend(i)
		elif stage in ["empty", "prepared"]:
			# Empty here means sprinkler owned: the
			# legendary auto tender prepares and
			# waters, just plant as before.
			if int(meta.seed_stock.get(hand_seed, 0)) <= 0:
				_say("No %s seeds. Buy seeds in the shop." % hand_seed.replace("_", " "))
			else:
				_show_tool("seed_scatter")
				meta.seed_stock[hand_seed] = int(meta.seed_stock[hand_seed]) - 1
				meta.seeds = maxi(meta.seeds - 1, 0)
				plot.state = PlotStages.advance(
					"prepared", "plant")
				plot["seed_kind"] = hand_seed
				plot.planted_at = int(Time.get_unix_time_from_system())
				plot["watered"] = false
				plot["sprinkler_clock"] = false
				plot.erase("half_at")
				if stage == "empty":
					# Sprinkler path never ran the
					# prepare tend, so no fertilizer
					# is riding yet; check the bag
					# at plant as before.
					plot["fertilized"] = false
				if meta.has_sprinkler:
					# Legendary sprinkler + auto tender:
					# prepare and watering done for
					# you, timer starts at once,
					# total grow halved to 12h.
					plot.state = "half"
					plot["watered"] = true
					_start_grow_clock(plot,
						int(Time.get_unix_time_from_system()),
						PlotStages.HALF_GROW_SECONDS / 2)
					var fertilizer_note := ""
					if _apply_bag_fertilizer(plot):
						fertilizer_note = " Fertilizer added from bag" \
							+ " (grow clock -20%%, bags left %d)." \
							% meta.fertilizer
					_say("Planted plot %d. Sprinkler and auto tender on it: 12h clock running.%s" % [
						i + 1, fertilizer_note])
				elif _raining_now():
					# Planting inside an actual shower:
					# rain waters it instantly, can
					# untouched, timer starts now.
					plot.state = PlotStages.advance("seeded", "water")
					plot["watered"] = true
					_start_grow_clock(plot,
						int(Time.get_unix_time_from_system()))
					_say("Seeded plot %d with %s. Rain watered it, %dh clock running." % [
						i + 1, hand_seed.replace("_", " "),
						PlotStages.HALF_GROW_SECONDS / 3600])
				else:
					_say("Seeded plot %d with %s. Water it." % [
						i + 1, hand_seed.replace("_", " ")])
		elif stage == "seeded":
			if water_plot >= 0:
				_say("Watering...")
			elif not _boost_can_water():
				_say("Can is empty. Fill it at the pond.")
			else:
				# Boost promise is a full/infinite can:
				# watering spends nothing while it runs.
				if not meta.ad_boost_active():
					meta.water_can -= 1
				_start_water(i)
		elif stage in ["watered", "half"]:
			_start_tend(i)
		elif stage == "full":
			plot.state = PlotStages.advance(stage, "harvest")
			plot["watered"] = false
			plot["sprinkler_clock"] = false
			plot.erase("half_at")
			var crop_kind := str(plot.get("seed_kind", "herb"))
			# 1-3 all crops, fertilized double
			# (Micheal 06:03); severe pests still take
			# the whole cut half the time.
			var fertilized := bool(
				plot.get("fertilized", false))
			var yield_n := harvest_yield(randf(),
				fertilized)
			if plot.get("pest") is Dictionary \
					and int(plot.pest.get("severity", 1)) >= 2:
				yield_n = yield_n if randf() < 0.5 else 0
				_say("Pests took their cut of plot %d." % (i + 1))
			plot.erase("pest")
			# Herb lives in farm_herbs only; every
			# other crop in crop_stock. Crediting
			# both doubled the yield (round 23).
			if crop_kind == "herb":
				meta.farm_herbs += yield_n
			else:
				meta.crop_stock[crop_kind] = int(meta.crop_stock.get(crop_kind, 0)) + yield_n
			# Extra worm halved 2026-12-20: 50% chance.
			var worm_rolled := randf() < 0.5
			var worm_add: Dictionary = \
				pond.bait_stock.add("worm", 1) \
				if worm_rolled else {"added": 0}
			_sync_bait()
			var got := seed_drop(randf(), fertilized)
			meta.seed_stock[crop_kind] = int(meta.seed_stock.get(crop_kind, 0)) + got
			meta.seeds += got
			# Fertilizer is spent with the crop: the
			# next bare tend checks the bag fresh.
			plot["fertilized"] = false
			_say("Picked +%d %s%s%s Plot bare, tend to replant." % [
				yield_n, crop_kind.replace("_", " "),
				" +1 worm." if int(worm_add.get(
					"added", 0)) > 0
					else " Worm stock full." if worm_rolled else "",
				" +%d seed%s" % [got, "s" if got != 1 else ""] if got > 0 else ""])
		meta.farm_plots[i] = plot
		_refresh_crops()
	else:
		# Nothing near to interact with: Action jumps. No dash
		# on the farm, everybody loves to jump (Micheal).
		player.press_jump()
	meta.save_meta()
	_refresh_hud()

## Boost can is infinite while the boost runs (the ad
## promise); otherwise the real count gates watering.
func _boost_can_water() -> bool:
	return meta != null and (meta.ad_boost_active()
		or meta.water_can > 0)

## Apply one pond outcome: say it, stock the fish, pay embers,
## persist adapter fragments. Bait mirror stays worm count.
func _apply_pond(outcome: Dictionary) -> void:
	if outcome.is_empty():
		return
	var event := str(outcome.get("event", ""))
	# Per-frame none/reeling outcomes carry no state
	# change: saving here rewrote the whole meta (and
	# rotated .bak) every frame of a bite wait.
	if event in ["none", "reeling"] \
			and not bool(outcome.get("bait_spent", false)):
		return
	if event == "cast" and cast_word:
		cast_word.text = {"miss": "Fair", "good": "Good",
			"great": "Great!", "perfect": "PERFECT!!"}.get(
			str(outcome.get("quality", "")), "Fair")
		# Colors exact (Micheal 07:00): Fair grey, Good
		# yellow, Great green, Perfect purple with gold
		# borders around the letters.
		cast_word.modulate = {"Fair": Color(0.62, 0.62, 0.66),
			"Good": Color(1.0, 0.85, 0.15),
			"Great!": Color(0.25, 0.9, 0.35),
			"PERFECT!!": Color(0.62, 0.25, 0.95)}.get(
			cast_word.text, Color.WHITE)
		cast_word.add_theme_color_override("font_outline_color",
			Color(1.0, 0.78, 0.15) if cast_word.text == "PERFECT!!"
			else Color(0.25, 0.08, 0.35))
		# Bar disappears as soon as you hit it; the
		# quality word pops a second or two, then goes
		# (Micheal 06:58).
		if cast_bar:
			cast_bar.visible = false
		cast_word.visible = true
		cast_word.scale = Vector2(0.4, 0.4)
		var bubble := create_tween()
		bubble.tween_property(cast_word, "scale",
			Vector2(1.25, 1.25), 0.16).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bubble.tween_property(cast_word, "scale",
			Vector2.ONE, 0.12)
		bubble.tween_interval(1.4)
		bubble.tween_callback(func() -> void:
			if cast_word:
				cast_word.visible = false)
	if event == "caught":
		_caught_banner(str(outcome.get("fish_id", "")))
		if int(outcome.get("perfect_ember", 0)) > 0:
			_perfect_ember_ding()
		if str(outcome.get("fish_id", "")) == "ember_koi":
			_koi_cash_in(outcome)
		_catch_t = 0.0 ## no caught text; bobber/bar only
		meta.add_fish(str(outcome.get("fish_id", "")))
		meta.embers += int(outcome.get("embers_gained", 0))
	if bool(outcome.get("bait_spent", false)):
		meta.fish_casts += 1
	var saved: Dictionary = pond.serialize()
	meta.casts_since_koi = int(saved["casts_since_koi"])
	meta.bait_stock = saved["bait_stock"]
	meta.fish_log = saved["fish_log"]
	meta.bait = pond.bait_count("worm")
	# No fishing texts: bobber bobs and fight bar speak.
	meta.save_meta()
	_refresh_hud()

## Caught banner + different coin sound (07:05).
## Koi keeps its richer cash-in banner separate.
var last_caught_sound := ""
const FISH_RARITY_COLORS := {
	0: Color(0.62, 0.62, 0.66), # common grey
	1: Color(0.25, 0.9, 0.35), # green
	2: Color(0.30, 0.55, 1.0), # blue
}
func _caught_banner(fish_id: String) -> void:
	if caught_name == null:
		return
	caught_name.text = fish_id.replace("_", " ").to_upper()
	var rarity := int(Fishing.FISH.get(fish_id, {}).get("rarity", 0))
	if fish_id == "ember_koi":
		caught_name.add_theme_color_override("font_color",
			Color(0.62, 0.25, 0.95))
		caught_name.add_theme_color_override("font_outline_color",
			Color(1.0, 0.78, 0.15))
	else:
		caught_name.add_theme_color_override("font_color",
			FISH_RARITY_COLORS.get(rarity, Color.WHITE))
		caught_name.add_theme_color_override("font_outline_color",
			Color(0.25, 0.08, 0.35))
	for banner in [caught_name]:
		banner.visible = true
		banner.scale = Vector2(0.4, 0.4)
		var pop := create_tween()
		pop.tween_property(banner, "scale",
			Vector2(1.2, 1.2), 0.16).set_trans(Tween.TRANS_BACK)
		pop.tween_property(banner, "scale", Vector2.ONE, 0.12)
		pop.tween_interval(1.4)
		pop.tween_callback(func() -> void:
			banner.visible = false)
	_ensure_farm_sound()
	last_caught_sound = "coin_caught"
	_farm_sound.play("coin_caught")

## Perfect catch ember: coin ding ping pickup and a
## Sound only, separate from koi cash-in.
var last_perfect_ember_sound := ""
func _perfect_ember_ding() -> void:
	# Sound only, no ember text (Micheal 07:06).
	_ensure_farm_sound()
	last_perfect_ember_sound = "gem_pickup"
	_farm_sound.play("gem_pickup")
	_farm_sound.play("pickup")

func _refresh_pond_prompt() -> void:
	# No fishing texts (waiting/caught/use): bobber + bar only.
	if hud_prompt:
		hud_prompt.text = ""

## Keep meta bait mirrors in step with the pond adapter stock.
func _sync_bait() -> void:
	meta.bait_stock = pond.serialize()["bait_stock"]
	meta.bait = pond.bait_count("worm")

var bag_panel: PanelContainer
var bag_panel_mode := ""
var _craft_overlay: ColorRect

## Every farm panel click off anywhere closes
## (Micheal 2026-12-21 crafting, 2026-12-22 shop and
## bag too), same standard as the mailbox: dim
## overlay behind the panel, a click off the panel
## closes menu and overlay together.
## One dim layer per tag, ever (Micheal round 132:
## deleting mail darkened the screen each time, and
## moving peeled it back). A same-frame panel rebuild
## queue_freed the old overlay and added the new one
## beside it; Godot auto-renamed the new sibling, so
## find_child by name never saw it again and every
## delete stacked another black sheet, each movement
## tap clicking one off. Overlays carry a tag meta;
## clearing sweeps every tagged layer out of the tree
## at once, renamed or not.
func _tag_dim_overlay(overlay: ColorRect,
		tag: String) -> void:
	overlay.set_meta("dim_tag", tag)

func _clear_dim_overlay(tag: String) -> void:
	if ui == null:
		return
	for c in ui.get_children():
		if c is ColorRect \
				and str(c.get_meta("dim_tag", "")) == tag:
			ui.remove_child(c)
			c.queue_free()

func _clear_craft_overlay() -> void:
	_clear_dim_overlay("craft")
	if _craft_overlay != null \
			and is_instance_valid(_craft_overlay):
		if _craft_overlay.get_parent():
			_craft_overlay.get_parent().remove_child(
				_craft_overlay)
		_craft_overlay.queue_free()
	_craft_overlay = null

## Farm bag lines: proper names, collected only, never zero
## clutter (same love as the match bag, Micheal).
func _farm_bag_lines() -> Array[String]:
	var lines: Array[String] = []
	if meta.farm_herbs > 0:
		lines.append("Herbs x%d" % meta.farm_herbs)
	for kind in meta.crop_stock:
		var crop_count := int(meta.crop_stock[kind])
		if crop_count > 0:
			lines.append("%s x%d" % [
				str(kind).replace("_", " ").capitalize(), crop_count])
	for kind in meta.fish_stock:
		var fish_count := int(meta.fish_stock[kind])
		if fish_count > 0:
			lines.append("%s x%d" % [
				str(kind).replace("_", " ").capitalize(), fish_count])
	var bait_names := {"worm": "Worm Bait", "bread": "Bread Bait",
		"glow_grub": "Glow Grub Bait", "koi_lure": "Koi Lure"}
	for kind in bait_names:
		var bait_count := int(meta.bait_stock.get(kind, 0))
		if bait_count > 0:
			lines.append("%s x%d" % [str(bait_names[kind]), bait_count])
	if meta.meals > 0:
		lines.append("Meals x%d" % meta.meals)
	if meta.potions > 0:
		lines.append("Battle Elixirs x%d" % meta.potions)
	if meta.fertilizer > 0:
		lines.append("Fertilizer x%d" % meta.fertilizer)
	return lines
## Recipe synergy: class archetype tag or kept relic
## tag matches the recipe tag (Micheal 2026-12-19).
func _worst_item(items: Array, id_key: String,
		item_id: String) -> Dictionary:
	var worst: Dictionary = {}
	var rank := 999
	for item in items:
		if str(item.get(id_key, "")) == item_id:
			var r := int(FarmRecipes.RARITIES.get(
				str(item.get("rarity", "grey")), 0))
			if r < rank:
				rank = r
				worst = item
	return worst

func _best_item(items: Array, id_key: String, item_id: String) -> Dictionary:
	var best: Dictionary = {}
	var rank := -1
	for item in items:
		if str(item.get(id_key, "")) == item_id:
			var r := int(FarmRecipes.RARITIES.get(str(item.get("rarity", "grey")), 0))
			if r > rank:
				rank = r
				best = item
	return best

## True when stock holds more than one rarity, so an
## eat-lowest button earns its place.
func _rarity_spread(items: Array, id_key: String,
		item_id: String) -> bool:
	var seen := {}
	for item in items:
		if str(item.get(id_key, "")) == item_id:
			seen[str(item.get("rarity", "grey"))] = true
	return seen.size() > 1

func recipe_synergy(recipe_id: String) -> bool:
	var class_id := str(meta.last_class)
	var class_tag := str(RelicSynergy.ARCHETYPE_TAG.get(class_id, ""))
	var kept := meta.kept_relic_for(class_id)
	var kept_tag := RelicSynergy.tag_of(str(kept.get("id", "")))
	return FarmRecipes.synergy_fires(recipe_id, class_tag, kept_tag)

## Ready light (Micheal 2026-12-20): lit green
## exactly when the button can be used now, greyed
## out when gated or short of materials. Same green
## the match panels use. Meal buttons read the
## cookable count, so a lone Ember Koi never lights
## one. Greyed rows stay tappable: the tap explains
## the gate or the missing materials.
const READY_GREEN := Color(0.55, 1.0, 0.6)
const READY_GREY := Color(0.45, 0.45, 0.48)
func _ready_light(button: Button, ready: bool) -> void:
	button.modulate = READY_GREEN if ready else READY_GREY

## Cooking menu row shape (Micheal 2026-12-20 09:10
## EST): succinct description wraps whole, fat row,
## no owned-ingredient counts anywhere in the menu.
func _cooking_row(button: Button) -> void:
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 20)
	button.custom_minimum_size = Vector2(0, 64)

## Recipe card (Claude mockup round 103, Micheal
## 2026-12-22 same love grill and oven): tier ring,
## name, stats, needs only. No owned counts anywhere
## (Micheal 2026-12-20); the action button ready-light
## says craftable, grey tap pops the recipe. Needs
## list is the recipe, not the bag.
const TIER_RING := {"common": Color(0.62, 0.62, 0.66),
	"uncommon": Color(0.44, 0.88, 0.50),
	"rare": Color(0.44, 0.69, 1.0),
	"legendary": Color(1.0, 0.68, 0.20)}
func _recipe_card(card_name: String, tier: String,
		title: String, stats: String, needs: String,
		button: Button, action: String = "Brew") -> PanelContainer:
	var ring: Color = TIER_RING.get(tier,
		Color(0.62, 0.62, 0.66))
	var card := PanelContainer.new()
	card.name = card_name
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.11, 0.26, 0.97)
	style.border_color = ring
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var tier_l := Label.new()
	tier_l.text = tier.to_upper()
	tier_l.add_theme_font_size_override("font_size", 14)
	tier_l.add_theme_color_override("font_color", ring)
	box.add_child(tier_l)
	var title_l := Label.new()
	title_l.text = title
	title_l.add_theme_font_size_override("font_size", 22)
	title_l.add_theme_color_override("font_color",
		Color(1.0, 0.96, 0.88))
	box.add_child(title_l)
	var stats_l := Label.new()
	stats_l.text = stats
	stats_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_l.add_theme_font_size_override("font_size", 18)
	stats_l.add_theme_color_override("font_color",
		Color(0.55, 1.0, 0.6))
	box.add_child(stats_l)
	var needs_l := Label.new()
	needs_l.text = needs
	needs_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	needs_l.add_theme_font_size_override("font_size", 16)
	needs_l.add_theme_color_override("font_color",
		Color(0.85, 0.80, 0.70))
	box.add_child(needs_l)
	button.text = action
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(0, 48)
	box.add_child(button)
	return card

## Grey row tap (Micheal 2026-12-20 10:08 EST): a
## pop-up with the recipe, just the recipe; owned
## counts live in the bag. Click anywhere else
## closes it.
func _show_recipe_popup(title: String,
		recipe_text: String) -> void:
	_clear_dim_overlay("recipe")
	var overlay := ColorRect.new()
	overlay.name = "RecipePopupOverlay"
	_tag_dim_overlay(overlay, "recipe")
	overlay.color = Color(0, 0, 0, 0.45)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton \
				and event.pressed:
			_clear_dim_overlay("recipe"))
	ui.add_child(overlay)
	var panel := PanelContainer.new()
	panel.name = "RecipePopup"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.07, 0.18, 0.97)
	style.border_color = Color(0.85, 0.65, 0.25)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 8
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(panel)
	var label := Label.new()
	label.name = "RecipePopupText"
	label.text = "%s\n%s" % [title, recipe_text]
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color",
		Color(1.0, 0.92, 0.75))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(420, 0)
	panel.add_child(label)

func _shop_section(text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "ShopSection"
	box.add_theme_constant_override("separation", 2)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color",
		Color(1.0, 0.85, 0.4))
	box.add_child(label)
	var rule := HSeparator.new()
	rule.add_theme_stylebox_override("separator",
		_style_line(Color(0.85, 0.65, 0.25, 0.55)))
	box.add_child(rule)
	return box

## Relic Mastery workstation (Micheal 2026-12-23):
## the Shop seals Own unlocks and manages the vault.
## Nemesis kill grants the seal, here it completes:
## ready relic + seal + 100 gems. Ready-light law:
## lit exactly when the tap pays, grey tap names the
## exact reason. Vault equip/unequip/trade ride here.
const MASTERY_CLASS_TITLES := {"shield": "Atlas",
	"archer": "Artemis", "climber": "Zephyr",
	"bomber": "Vulcan", "mage": "Merlin",
	"healer": "Vesta", "phantom": "Lilith",
	"monk": "Wukong", "starfall": "Hyperion"}

func _mastery_class_title(class_id: String) -> String:
	return str(MASTERY_CLASS_TITLES.get(class_id,
		class_id.capitalize()))

func _mastery_shop_section(vbox: VBoxContainer) -> void:
	var class_id := str(meta.last_class)
	if class_id == "": class_id = "shield"
	vbox.add_child(_shop_section(
		"🔮 Relic Mastery — %s workstation"
		% _mastery_class_title(class_id)))
	var status := Label.new()
	status.name = "MasteryStatus"
	status.text = "Seal: %s   ◆ %d gems   XP bank: %d" % [
		"ready" if meta.mastery_seal_ready
			else "beat an Endless nemesis",
		meta.gems, meta.mastery_xp_bank]
	status.add_theme_font_size_override("font_size", 18)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(status)
	for line in meta.last_mastery_settlement:
		var settled := Label.new()
		settled.text = "Relic XP: " + str(line)
		settled.add_theme_font_size_override(
			"font_size", 16)
		settled.autowrap_mode = \
			TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(settled)
	for relic_id in meta.relics_for_class(class_id):
		var entry := meta.mastery_entry(
			class_id, str(relic_id))
		var title := str(relic_id).replace(
			"_", " ").capitalize()
		var row := Label.new()
		row.name = "MasteryRow_" + str(relic_id)
		var affix_bits: Array[String] = []
		for affix in entry["affixes"]:
			affix_bits.append(GearAffixes.label(affix))
		row.text = "◆ %s  %s%s" % [title,
			RelicMastery.bar_text(entry),
			"\n   " + "\n   ".join(affix_bits)
				if not affix_bits.is_empty() else ""]
		row.add_theme_font_size_override("font_size", 17)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(row)
		if RelicMastery.ready(entry):
			var own_b := Button.new()
			own_b.name = "MasteryOwn_" + str(relic_id)
			own_b.text = "Own %s — %d gems" % [title,
				RelicMastery.SEAL_GEM_COST]
			own_b.custom_minimum_size = Vector2(0, 52)
			own_b.add_theme_font_size_override(
				"font_size", 19)
			_ready_light(own_b, meta.mastery_seal_ready
				and meta.gems
					>= RelicMastery.SEAL_GEM_COST)
			var rid := str(relic_id)
			own_b.pressed.connect(func() -> void:
				var result := meta.seal_relic(
					class_id, rid)
				if bool(result["ok"]):
					_say("%s is Owned. Vault it, equip it on anyone, trade it." % title)
				else:
					_say(str(result["reason"]))
				_show_bag("shop", true))
			vbox.add_child(own_b)
	if meta.vault_relics.is_empty():
		var empty := Label.new()
		empty.text = "Vault empty. Master a relic to Own it."
		empty.add_theme_font_size_override(
			"font_size", 16)
		vbox.add_child(empty)
	for entry in meta.vault_relics:
		var uid := str(entry["uid"])
		var title := str(entry["id"]).replace(
			"_", " ").capitalize()
		var equipped := str(entry.get("equipped", ""))
		var row := Label.new()
		row.name = "VaultRow_" + uid
		var affix_bits: Array[String] = []
		for affix in entry["affixes"]:
			affix_bits.append(GearAffixes.label(affix)
				+ (" (dormant on %s)"
					% _mastery_class_title(class_id)
					if str(affix.get("kind", ""))
						== "synergy"
					and str(entry["origin"]) != class_id
					else ""))
		row.text = "★ Owned %s Lv%d, from %s%s\n   %s" % [
			title, int(entry["level"]),
			_mastery_class_title(str(entry["origin"])),
			", equipped on "
				+ _mastery_class_title(equipped)
				if equipped != "" else "",
			"\n   ".join(affix_bits)]
		row.add_theme_font_size_override("font_size", 17)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(row)
		var equip_b := Button.new()
		equip_b.name = "VaultEquip_" + uid
		equip_b.text = "Unequip %s" % title \
			if equipped == class_id else \
			"Equip %s on %s" % [title,
				_mastery_class_title(class_id)]
		equip_b.custom_minimum_size = Vector2(0, 52)
		equip_b.add_theme_font_size_override(
			"font_size", 18)
		_ready_light(equip_b, true)
		equip_b.pressed.connect(func() -> void:
			if equipped == class_id:
				meta.vault_unequip(uid)
				_say("%s back in the vault." % title)
			else:
				meta.vault_equip(uid, class_id)
				_say("%s equipped on %s." % [
					title,
					_mastery_class_title(class_id)])
			_show_bag("shop", true))
		vbox.add_child(equip_b)
		var trade_b := Button.new()
		trade_b.name = "VaultTrade_" + uid
		trade_b.text = "Trade %s…" % title
		trade_b.custom_minimum_size = Vector2(0, 52)
		trade_b.add_theme_font_size_override(
			"font_size", 18)
		_ready_light(trade_b, true)
		trade_b.pressed.connect(func() -> void:
			_mastery_trade_uid = "" \
				if _mastery_trade_uid == uid else uid
			_show_bag("shop", true))
		vbox.add_child(trade_b)
		if _mastery_trade_uid == uid:
			for rival_name in meta.rival_state:
				var rival: Dictionary = \
					meta.rival_state[rival_name]
				if str(rival.get("disposition", "")) \
						== "nemesis":
					continue
				var give_b := Button.new()
				give_b.name = "VaultTradeTo_" \
					+ str(rival_name)
				give_b.text = "Trade to %s (%s) — gone for good" % [
					str(rival_name),
					str(rival.get("disposition", ""))]
				give_b.custom_minimum_size = \
					Vector2(0, 52)
				give_b.add_theme_font_size_override(
					"font_size", 18)
				_ready_light(give_b, true)
				var to_name := str(rival_name)
				give_b.pressed.connect(func() -> void:
					var result := \
						meta.trade_vault_relic(
							uid, to_name)
					_mastery_trade_uid = ""
					if bool(result["ok"]):
						_say("%s traded to %s. +%d friendship." % [
							title, to_name,
							int(result[
								"friendship_gain"])])
					else:
						_say(str(result["reason"]))
					_show_bag("shop", true))
				vbox.add_child(give_b)

func _style_line(color: Color) -> StyleBoxLine:
	var line := StyleBoxLine.new()
	line.color = color
	line.thickness = 2
	return line

## Panel geometry from the live viewport (Micheal
## 2026-12-19: proper interface, bars on screen): centered,
## margins all round at phone aspect, never the old fixed
## 700x600 slab at 290,60.
func _layout_bag_panel() -> void:
	var vp := get_viewport().get_visible_rect().size
	var w := minf(800.0, vp.x - 96.0)
	var h := vp.y - 56.0
	bag_panel.size = Vector2(w, h)
	bag_panel.position = Vector2((vp.x - w) * 0.5, 28.0)

## Header bar: title left, close right. One bar, no dump.
func _panel_header(vbox: VBoxContainer, text: String,
		show_close: bool = true) -> void:
	var header := HBoxContainer.new()
	header.name = "PanelHeader"
	header.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.name = "PanelTitle"
	title.text = text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	header.add_child(title)
	if not show_close:
		vbox.add_child(header)
		var rule0 := HSeparator.new()
		rule0.add_theme_stylebox_override("separator",
			_style_line(Color(0.85, 0.65, 0.25, 0.8)))
		vbox.add_child(rule0)
		return
	var close_b := Button.new()
	close_b.name = "PanelClose"
	close_b.text = "✕"
	close_b.custom_minimum_size = Vector2(48, 48)
	close_b.add_theme_font_size_override("font_size", 22)
	close_b.pressed.connect(func() -> void:
		_clear_craft_overlay()
		_clear_mail_overlay()
		bag_panel.visible = false)
	header.add_child(close_b)
	vbox.add_child(header)
	var rule := HSeparator.new()
	rule.add_theme_stylebox_override("separator",
		_style_line(Color(0.85, 0.65, 0.25, 0.8)))
	vbox.add_child(rule)

## Manual sell interface: shop_assist vendored
## from Godot Spike, sell-only. Inventory is the
## material bank itself, mutated in place; gold
## credits exact and whole, saved at once.
func _open_sell_materials() -> void:
	if not meta.shop_unlocked:
		return
	var shop: Control = ShopAssistAddon.install(ui, {
		"title": "🛒 Sell materials",
		"catalog": RunEconomy.sell_catalog(
			meta.material_bank),
		"balances": {"gold": meta.gold},
		"inventory": meta.material_bank,
		"allow_buy": false,
		"currencies": [{"id": "gold",
			"name": "Gold"}],
		"credit_fn": func(_currency: String,
				amount: int) -> bool:
			meta.gold += amount
			meta.save_meta()
			_refresh_hud()
			return true,
	})
	shop.item_sold.connect(
		func(_id: String, _qty: int,
				_total: int, _cur: String) -> void:
			for bank_id in meta.material_bank.keys():
				if int(meta.material_bank[bank_id]) <= 0:
					meta.material_bank.erase(bank_id)
			meta.save_meta())
	shop.shop_closed.connect(
		func() -> void: _show_bag("shop", true))

func _show_bag(mode: String = "bag", force: bool = false) -> void:
	# Shop toggle off: panel stays shut with the
	# button, path, and building (round 131).
	if mode == "shop" and not meta.shop_unlocked:
		return
	_clear_mail_overlay()
	_clear_craft_overlay()
	if mode == "craft":
		mode = "bag" # crafting button/mode deleted 2026-12-20
	if not force and bag_panel and bag_panel.visible and bag_panel_mode == mode:
		bag_panel.visible = false
		return
	if rewards_open:
		_toggle_rewards()
	if touch:
		touch.release_all()
	bag_panel_mode = mode
	# Every farm panel click-off closes (Micheal
	# 2026-12-22): shop and bag join cooking and mail.
	if true:
		_craft_overlay = ColorRect.new()
		_craft_overlay.name = "CraftPanelOverlay"
		_tag_dim_overlay(_craft_overlay, "craft")
		_craft_overlay.color = Color(0, 0, 0, 0.25)
		_craft_overlay.set_anchors_preset(
			Control.PRESET_FULL_RECT)
		_craft_overlay.mouse_filter = \
			Control.MOUSE_FILTER_STOP
		_craft_overlay.gui_input.connect(
			func(event: InputEvent) -> void:
				if event is InputEventMouseButton \
						and event.pressed:
					_clear_craft_overlay()
					if bag_panel:
						bag_panel.visible = false)
		ui.add_child(_craft_overlay)
	if bag_panel:
		if bag_panel.get_parent():
			bag_panel.get_parent().remove_child(bag_panel)
		bag_panel.queue_free()
	bag_panel = PanelContainer.new()
	bag_panel.name = "FarmPanel"
	_layout_bag_panel()
	var scroll := ScrollContainer.new()
	scroll.name = "PanelScroll"
	bag_panel.add_child(scroll)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	FatScrollbar.wrap(scroll, vbox)
	var station_title := "%s %s" % [
		str(CookingStations.ICONS.get(mode, "")),
		str(CookingStations.TITLES.get(mode, ""))]
	_panel_header(vbox, "🛒 Farm Shop    🪙 %d    🔥 %d    ◆ %d premium    💎 %d shards" % [meta.gold, meta.embers, meta.gems, meta.shards] if mode == "shop" else station_title if mode in CookingStations.ORDER else "🎒 Bag    🔥 %d embers    🪙 %d" % [meta.embers, meta.gold])
	if mode in CookingStations.ORDER:
		var odds := Label.new()
		odds.name = "AffixOdds"
		odds.text = FarmRecipes.odds_text()
		odds.add_theme_font_size_override("font_size", 17)
		vbox.add_child(odds)
	var grid := GridContainer.new()
	grid.visible = mode == "bag"
	grid.columns = 3
	vbox.add_child(grid)
	var any_seed := false
	for kind in SEED_TYPES:
		if mode == "bag" and int(meta.seed_stock.get(kind, 0)) <= 0:
			continue
		any_seed = true
		var seed_b := Button.new()
		seed_b.custom_minimum_size = Vector2(185, 74)
		seed_b.add_theme_font_size_override("font_size", 20)
		seed_b.text = "%s %s Seed\n×%d%s" % [
			SEED_ICONS.get(kind, "🌱"),
			kind.replace("_", " ").capitalize(), int(meta.seed_stock.get(kind, 0)),
			"  IN HAND" if kind == hand_seed else ""]
		var picked: String = kind
		seed_b.pressed.connect(func() -> void:
			hand_seed = picked
			bag_panel.visible = false
			_refresh_hud()
			_say("%s seed in hand" % picked.replace("_", " ").capitalize()))
		grid.add_child(seed_b)
	if mode == "bag" and not any_seed:
		var no_seeds := Label.new()
		no_seeds.text = "No seeds collected yet"
		no_seeds.add_theme_font_size_override("font_size", 20)
		vbox.add_child(no_seeds)
	if mode == "bag":
		# Bait selectable in the bag too (Micheal 06:56),
		# same selection the pier HUD cycles.
		vbox.add_child(_shop_section("🪱 Bait — tap to select"))
		var bait_grid := GridContainer.new()
		bait_grid.name = "BagBaitGrid"
		bait_grid.columns = 4
		vbox.add_child(bait_grid)
		for bait_id in ["bread", "worm", "glow_grub", "koi_lure"]:
			var bait_b := Button.new()
			bait_b.name = "BagBaitButton_" + bait_id
			bait_b.custom_minimum_size = Vector2(185, 64)
			bait_b.add_theme_font_size_override("font_size", 20)
			var count: int = pond.bait_count(bait_id) if pond else 0
			bait_b.text = "%s T%d\n×%d%s" % [
				bait_id.replace("_", " ").capitalize(),
				BAIT_TYPES.find(bait_id) + 1, count,
				"  SELECTED" if bait_id == meta.selected_bait else ""]
			bait_b.disabled = count <= 0
			var picked_bait: String = bait_id
			bait_b.pressed.connect(func() -> void:
				meta.selected_bait = picked_bait
				if pond:
					pond.select_bait(picked_bait)
				meta.save_meta()
				_show_bag("bag", true)
				_refresh_hud()
				_say("%s bait selected" % picked_bait.replace(
					"_", " ").capitalize()))
			bait_grid.add_child(bait_b)
	# Stock dump belongs to the bag only, never shop
	# or cooking menus (Micheal 2026-12-19, and
	# 2026-12-20 09:10 EST: owned ingredients not up
	# top in oven/elixir/grill; coloring speaks).
	if mode == "bag":
		var stock := Label.new()
		stock.name = "PanelStock"
		var bag_lines := _farm_bag_lines()
		stock.text = "   ".join(bag_lines) if not bag_lines.is_empty() else "Empty"
		stock.add_theme_font_size_override("font_size", 19)
		stock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(stock)
	if mode == "shop":
		# Manual sell (Micheal 2026-12-22): banked run
		# materials sell by hand through the vendored
		# shop_assist standard. Same button, same
		# cart icon and style as the Shop button.
		var banked_total := 0
		for bank_id in meta.material_bank:
			banked_total += int(
				meta.material_bank[bank_id])
		var sell_b := Button.new()
		sell_b.name = "SellMaterialsButton"
		sell_b.text = "🛒 Sell materials — %d banked" % banked_total
		sell_b.custom_minimum_size = Vector2(0, 56)
		sell_b.add_theme_font_size_override(
			"font_size", 19)
		if shop_b:
			sell_b.add_theme_stylebox_override(
				"normal", shop_b.get_theme_stylebox(
					"normal").duplicate())
		sell_b.pressed.connect(_open_sell_materials)
		vbox.add_child(sell_b)
		_mastery_shop_section(vbox)
		# Farm store layout (Micheal 2026-12-19): gold
		# first, sections in order Seeds, Bait, Tools,
		# Plots, Supplies. Farm goods for farm currency
		# only; premium cash is Gem Store only.
		vbox.add_child(_shop_section("🌱 Seeds — gold"))
		# Farm shop sells farm goods for farm currency only.
		# Premium cash purchases are Gem Store only (Micheal).
		var seed_prices := {"herb": 50, "swift_mint": 80, "frost_mint": 80,
			"gold_wheat": 100, "ember_pepper": 120, "shadow_cap": 150}
		for kind in SEED_TYPES:
			var seed_buy := Button.new()
			var price: int = seed_prices[kind]
			seed_buy.text = "%s Buy %s seeds x5 — %d gold (have %d)" % [
				SEED_ICONS[kind], kind.replace("_", " ").capitalize(),
				price, int(meta.seed_stock.get(kind, 0))]
			if not ActSeeds.unlocked(kind, maxi(meta.best_act, 1)):
				seed_buy.text = "%s %s seeds locked: reach Act %d (%s)" % [
					SEED_ICONS[kind], kind.replace("_", " ").capitalize(),
					ActSeeds.act_required(kind),
					ActSeeds.biome_for_act(ActSeeds.act_required(kind) - 1).capitalize()]
			var buy_kind: String = kind
			seed_buy.name = "SeedBuyButton_" + kind
			_ready_light(seed_buy,
				ActSeeds.unlocked(kind, maxi(meta.best_act, 1))
				and meta.gold >= price)
			seed_buy.pressed.connect(func() -> void:
				if not ActSeeds.unlocked(buy_kind, maxi(meta.best_act, 1)):
					_say("%s seeds unlock in Act %d. Acts gate seeds, difficulty brings affixes." % [
						buy_kind.replace("_", " ").capitalize(),
						ActSeeds.act_required(buy_kind)])
					return
				if meta.gold < price:
					_say("Need %d gold for %s seeds." % [price, buy_kind])
					return
				meta.gold -= price
				meta.seed_stock[buy_kind] = int(meta.seed_stock.get(buy_kind, 0)) + 5
				meta.seeds += 5
				hand_seed = buy_kind
				meta.save_meta()
				bag_panel.visible = false
				_refresh_hud()
				_say("+5 %s seeds in bag, in hand now (%d)." % [
					buy_kind.replace("_", " "),
					int(meta.seed_stock[buy_kind])]))
			vbox.add_child(seed_buy)
	if mode == "shop":
		vbox.add_child(_shop_section("🎣 Bait"))
	for row in (gear_ui.bait_rows({"shards": meta.shards,
			"gold": meta.gold, "embers": meta.embers}) if mode == "shop" else []):
		var bait_b := Button.new()
		var bait_id := str(row["id"])
		bait_b.text = "Buy %s x5 \u2014 %d %s · stock %d%s" % [
			str(row["title"]), int(row["price"]) * 5,
			str(row["currency"]),
			int(row["stock"]),
			"  SELECTED" if bool(row["selected"]) else ""]
		bait_b.name = "BaitBuyButton_" + bait_id
		_ready_light(bait_b, int(meta.get(
			str(row["currency"]))) >= int(row["price"]) * 5
			and int(row["stock"]) + 5 <= 999)
		bait_b.pressed.connect(func() -> void:
			var bought: Dictionary = gear_ui.buy_bait(bait_id, 5,
				{"shards": meta.shards, "gold": meta.gold,
				"embers": meta.embers})
			if not bool(bought.get("ok", false)):
				_say(str(bought.get("message",
					"Cannot buy that bait")))
				return
			meta.gold = int(bought["wallet_after"]["gold"])
			meta.embers = int(bought["wallet_after"]["embers"])
			gear_ui.select_bait(bait_id)
			var saved2: Dictionary = pond.serialize()
			meta.bait_stock = saved2["bait_stock"]
			meta.bait = pond.bait_count("worm")
			meta.fishing_shop = gear_ui.serialize()["shop"]
			meta.save_meta()
			bag_panel.visible = false
			_say(str(bought["message"]) + ". Selected for fishing."))
		vbox.add_child(bait_b)
	if mode == "shop":
		vbox.add_child(_shop_section("🎣 Rods — gold + premium"))
		for row in gear_ui.rod_rows({"gold": meta.gold,
				"embers": meta.embers, "gems": meta.gems}, meta.shop_unlocked):
			var rod_b := Button.new()
			var rod_id := str(row["id"])
			rod_b.name = "RodBuyButton_" + rod_id
			if bool(row["owned"]):
				rod_b.text = "🎣 %s — owned%s" % [str(row["title"]),
					"  SELECTED" if bool(row["selected"]) else " · tap to hold"]
			elif str(row["reason"]) == "needs_furnace":
				rod_b.text = "🎣 Buy %s — %d gold + %d premium [needs shop]" % [
					str(row["title"]), int(row["cost_gold"]), int(row["cost_premium"])]
			else:
				rod_b.text = "🎣 Buy %s — %d gold + %d premium (have %d gold, %d premium)" % [
					str(row["title"]), int(row["cost_gold"]), int(row["cost_premium"]), meta.gold, meta.gems]
			_ready_light(rod_b, bool(row["owned"])
				or bool(row["can_buy"]))
			rod_b.pressed.connect(func() -> void:
				if gear_ui.shop.owns_rod(rod_id):
					var sel: Dictionary = gear_ui.select_rod(rod_id)
					_say(str(sel.get("message", "")))
				else:
					var bought: Dictionary = gear_ui.buy_rod(rod_id,
						{"shards": meta.shards, "gold": meta.gold,
						"embers": meta.embers, "gems": meta.gems}, meta.shop_unlocked)
					if not bool(bought.get("ok", false)):
						_say(str(bought.get("message",
							"Cannot buy that rod")))
						return
					meta.gold = int(bought["wallet_after"]["gold"])
					meta.gems = int(bought["wallet_after"].get("gems", meta.gems))
					_say(str(bought["message"]) + ". Holding it now.")
				meta.fishing_shop = gear_ui.serialize()["shop"]
				meta.save_meta()
				_show_bag("shop", true))
			vbox.add_child(rod_b)
	var bread_b := Button.new()
	bread_b.text = "🍞 Bread Bait T1 x3 — soft bait for dock fish"
	_cooking_row(bread_b)
	bread_b.name = "BreadBaitButton"
	_ready_light(bread_b,
		int(meta.crop_stock.get("gold_wheat", 0)) >= 1
		and pond.bait_count("bread") + 3 <= 999)
	bread_b.pressed.connect(func() -> void:
		if int(meta.crop_stock.get("gold_wheat", 0)) < 1 \
				or pond.bait_count("bread") + 3 > 999:
			_show_recipe_popup("🍞 Bread Bait x3",
				"1 gold wheat")
			return
		meta.crop_stock["gold_wheat"] = int(meta.crop_stock["gold_wheat"]) - 1
		pond.bait_stock.add("bread", 3)
		_sync_bait()
		meta.save_meta()
		_show_bag(mode, true)
		_say("Baked 3 bread bait. Bread stock %d." % pond.bait_count("bread")))
	if mode == "oven":
		vbox.add_child(_recipe_card(
			"RecipeCard_bread_bait", "common",
			"🍞 Bread Bait x3",
			"Soft bait for dock fish",
			"1 gold wheat", bread_b, "Bake"))
	var grub_b := Button.new()
	grub_b.text = "✨ Glow Grub x2 — glow bait, glow fish bite"
	_cooking_row(grub_b)
	grub_b.name = "GlowGrubButton"
	_ready_light(grub_b,
		int(meta.fish_stock.get("eel", 0)) >= 1
		and pond.bait_count("glow_grub") + 2 <= 999)
	grub_b.pressed.connect(func() -> void:
		if int(meta.fish_stock.get("eel", 0)) < 1 \
				or pond.bait_count("glow_grub") + 2 > 999:
			_show_recipe_popup("✨ Glow Grub x2", "1 eel")
			return
		meta.fish_stock["eel"] = int(meta.fish_stock["eel"]) - 1
		pond.bait_stock.add("glow_grub", 2)
		_sync_bait()
		meta.save_meta()
		_show_bag(mode, true)
		_say("Crafted 2 glow grubs. Grub stock %d." % pond.bait_count("glow_grub")))
	# Glow grub is bait, not grilling, not an elixir:
	# bag row (Micheal 2026-12-21 08:19 EST: only
	# grilling on the grill, only oven things in the
	# oven, no overlap, stations separate, each clean).
	if mode == "bag":
		vbox.add_child(grub_b)
	if mode == "cauldron":
		var brew_b := Button.new()
		brew_b.text = "🧪 Battle Elixir (common, 1 ember) — +8% damage, +8% haste · 60 min"
		_cooking_row(brew_b)
		brew_b.name = "BrewElixirButton"
		var battle_cost := FarmRecipes.tier_ember_cost(
			FarmRecipes.BATTLE_TIER)
		var battle_ok := func() -> bool:
			for kind in FarmRecipes.BATTLE_INGREDIENTS:
				if int(meta.crop_stock.get(kind, 0)) \
						< int(FarmRecipes
							.BATTLE_INGREDIENTS[kind]):
					return false
			return meta.embers >= battle_cost \
				and not meta.consumable_full("potion")
		_ready_light(brew_b, battle_ok.call())
		brew_b.pressed.connect(func() -> void:
			if not battle_ok.call():
				_show_recipe_popup("🧪 Battle Elixir",
					"2 berry, 1 spice, 1 ember")
				return
			for kind in FarmRecipes.BATTLE_INGREDIENTS:
				meta.crop_stock[kind] = int(
					meta.crop_stock.get(kind, 0)) \
					- int(FarmRecipes
						.BATTLE_INGREDIENTS[kind])
			meta.embers -= battle_cost
			var item: Dictionary = meta.add_consumable("potion", "battle_elixir")
			meta.save_meta()
			_show_bag(mode, true)
			_say("Brewed %s battle elixir. Battle elixirs %d." % [FarmRecipes.item_label(item), meta.potions]))
		vbox.add_child(_recipe_card(
			"RecipeCard_battle_elixir", "common",
			"🧪 Battle Elixir · 60 min",
			"+8% damage, +8% haste",
			"2 berry, 1 spice, 1 ember", brew_b))
	if mode == "grill":
		# Cook on the grill (Micheal 2026-12-21):
		# tiered grilled fish, the chain into oven
		# meals. Grey is the basic fish dish.
		var FoodsG := preload("res://game/foods.gd")
		for grilled in FoodsG.GRILLED_ORDER:
			var gid: String = grilled
			var cook_b := Button.new()
			_cooking_row(cook_b)
			cook_b.name = "GrillMealButton" \
				if gid == "grey" \
				else "GrillMealButton_" + gid
			cook_b.text = FoodsG.grill_menu_text(gid)
			_ready_light(cook_b, FoodsG.can_grill_stock(
				gid, meta.fish_stock, meta.crop_stock,
				meta.farm_herbs))
			cook_b.pressed.connect(func() -> void:
				if not FoodsG.can_grill_stock(gid,
						meta.fish_stock,
						meta.crop_stock,
						meta.farm_herbs):
					_show_recipe_popup("🔥 " + str(
						FoodsG.GRILLED[gid]["title"]),
						FoodsG.grill_recipe_text(gid))
					return
				meta.take_fish(
					FoodsG.min_fish_tier(gid))
				meta.farm_herbs = FoodsG.spend_grill(
					gid, meta.crop_stock,
					meta.farm_herbs)
				var key := FoodsG.cooked_key(gid)
				meta.crop_stock[key] = int(
					meta.crop_stock.get(key, 0)) + 1
				meta.save_meta()
				_show_bag(mode, true)
				_say("Grilled %s. Stock %d. Bake 3 into the next meal, or eat the grey dish from the bag." % [
					str(FoodsG.GRILLED[gid]["title"]),
					int(meta.crop_stock[key])]))
			var grill_tier: String = {
				"grey": "common", "green": "uncommon",
				"blue": "rare"}[gid]
			var grill_stats := "Basic fish dish, eat it or bake 3 into a meal" \
				if gid == "grey" else \
				"Bake 3 into the next meal"
			vbox.add_child(_recipe_card(
				"RecipeCard_grilled_" + gid, grill_tier,
				"🔥 " + str(FoodsG.GRILLED[gid]["title"]),
				grill_stats,
				FoodsG.grill_recipe_text(gid),
				cook_b, "Grill"))
	if mode in ["grill", "oven"]:
		var Foods := preload("res://game/foods.gd")
		for tier in Foods.ORDER:
			if Foods.station_of(tier) != mode:
				continue
			var food_tier: String = tier
			var recipe: Dictionary = Foods.TIERS[food_tier]
			var craft_b := Button.new()
			_cooking_row(craft_b)
			craft_b.name = "MealCraftButton_" + food_tier
			craft_b.text = Foods.menu_text(food_tier)
			_ready_light(craft_b, Foods.can_craft_stock(
				food_tier, meta.crop_stock,
				meta.farm_herbs)
				and not meta.consumable_full("food"))
			craft_b.pressed.connect(func() -> void:
				if not Foods.can_craft_stock(food_tier,
						meta.crop_stock,
						meta.farm_herbs) \
						or meta.consumable_full("food"):
					_show_recipe_popup("🍽️ " + str(recipe["title"]),
						Foods.recipe_text(food_tier))
					return
				meta.farm_herbs = Foods.spend_meal(
					food_tier, meta.crop_stock,
					meta.farm_herbs)
				# Foods cost no embers (round sixty-one).
				var item: Dictionary = meta.add_consumable("food", food_tier)
				meta.save_meta()
				_show_bag(mode, true)
				_say("Crafted %s. Eat it from the bag; affixes ride the buff." % Foods.describe(food_tier, false, item)))
			var meal_tier: String = {
				"basic": "common", "rare": "rare",
				"legendary": "legendary"}[food_tier]
			vbox.add_child(_recipe_card(
				"RecipeCard_meal_" + food_tier, meal_tier,
				"🍽️ %s · 20 min" % str(recipe["title"]),
				FarmRecipes.effect_text(
					Foods.effect(food_tier)),
				Foods.recipe_text(food_tier),
				craft_b, "Bake"))
	if mode == "shop":
		vbox.add_child(_shop_section("⛏️ Tools and plots — gold + premium"))
	if mode in ["grill", "cauldron", "oven"]:
		vbox.add_child(_shop_section(
			"🗿 Elixirs — brew in the tiki cauldron" if mode == "cauldron" else "🔥 Grilled — over open flame" if mode == "grill" else "🧱 Meals and bread — bake in the brick oven"))
		for recipe_id in FarmRecipes.ORDER:
			var rid: String = recipe_id
			var r := FarmRecipes.recipe(rid)
			if mode in CookingStations.ORDER and FarmRecipes.station_of(rid) != mode:
				continue
			var craft_r := Button.new()
			craft_r.text = FarmRecipes.menu_text(rid)
			_cooking_row(craft_r)
			craft_r.name = "RecipeCraftButton_" + rid
			_ready_light(craft_r, FarmRecipes.can_craft(
				rid, meta.crop_stock, meta.farm_herbs, meta.embers,
				meta.cookable_fish_total())
				and not meta.consumable_full("recipe"))
			craft_r.pressed.connect(func() -> void:
				if not FarmRecipes.can_craft(rid,
						meta.crop_stock, meta.farm_herbs, meta.embers,
						meta.cookable_fish_total()) \
						or meta.consumable_full("recipe"):
					_show_recipe_popup(
						"%s %s" % [str(r["icon"]),
							str(r["title"])],
						FarmRecipes.ingredients_text(rid))
					return
				meta.farm_herbs = FarmRecipes.spend(rid,
					meta.crop_stock, meta.farm_herbs)
				for i in int(r.get("fish", 0)):
					meta.take_fish()
				meta.embers -= FarmRecipes.ember_cost(rid)
				var item: Dictionary = meta.add_consumable("recipe", rid)
				meta.save_meta()
				_show_bag(mode, true)
				_say("Crafted %s. Eat it from the bag at the farm." % FarmRecipes.describe(rid, false, item)))
			var card_tier := str(r.get("tier", {
				"golden_loaf": "common",
				"herb_meal": "common",
				"fishing_meal": "uncommon",
				"ember_stew": "rare",
				"pepper_skewer": "uncommon",
				}.get(rid, "common")))
			var card_stats := FarmRecipes.effect_text(
				FarmRecipes.effect(rid))
			if rid == "fishing_meal":
				card_stats = "Bites quicker, better fish"
			var card_action := "Brew" \
				if mode == "cauldron" else \
				"Grill" if mode == "grill" else "Bake"
			vbox.add_child(_recipe_card(
				"RecipeCard_" + rid, card_tier,
				"%s %s · %d min" % [str(r["icon"]),
					str(r["title"]),
					FarmRecipes.duration_sec(
						false, rid) / 60],
				card_stats,
				FarmRecipes.ingredients_text(rid),
				craft_r, card_action))
	# Tiered farm shop (Micheal): beat Normal unlocks can 9 and
	# shop hoe 25s. Tools gold + premium, no embers.
	if mode == "shop" and meta.can_tier == 0 and not meta.has_epic_hoe:
		var bucket_b := Button.new()
		bucket_b.text = "🪣 Watering can (9 slots) — %d gold + %d premium%s" % [
			BIG_BUCKET_GOLD, BIG_BUCKET_PREMIUM,
			"" if meta.victories >= 1 else "  [beat Normal]"]
		bucket_b.name = "BucketButton"
		_ready_light(bucket_b, meta.victories >= 1
			and meta.gold >= BIG_BUCKET_GOLD
			and meta.gems >= BIG_BUCKET_PREMIUM)
		bucket_b.pressed.connect(func() -> void:
			if meta.apply_weekly_season():
				_show_bag("shop", true)
				_say("New week: shards reset.")
				return
			if meta.victories < 1:
				_say("Beat Normal to unlock the big watering can.")
				return
			if meta.gold < BIG_BUCKET_GOLD or meta.gems < BIG_BUCKET_PREMIUM:
				_say("Need %d gold + %d premium (have %d gold, %d premium)." % [
					BIG_BUCKET_GOLD, BIG_BUCKET_PREMIUM, meta.gold, meta.gems])
				return
			meta.gold -= BIG_BUCKET_GOLD
			meta.gems -= BIG_BUCKET_PREMIUM
			meta.can_tier = 1
			meta.save_meta()
			bag_panel.visible = false
			_refresh_hud()
			_say("Big watering can yours: 9 slots. Refill at the pond."))
		vbox.add_child(bucket_b)
	if mode == "shop" and meta.hoe_tier == 0 and not meta.has_epic_hoe:
		var hoe_b := Button.new()
		hoe_b.text = "⛏️ Shop hoe (tend 25s) — %d gold + %d premium%s" % [
			SHOP_HOE_GOLD, SHOP_HOE_PREMIUM,
			"" if meta.victories >= 1 else "  [beat Normal]"]
		hoe_b.name = "ShopHoeButton"
		_ready_light(hoe_b, meta.victories >= 1
			and meta.gold >= SHOP_HOE_GOLD
			and meta.gems >= SHOP_HOE_PREMIUM)
		hoe_b.pressed.connect(func() -> void:
			if meta.apply_weekly_season():
				_show_bag("shop", true)
				_say("New week: shards reset.")
				return
			if meta.victories < 1:
				_say("Beat Normal to unlock the shop hoe.")
				return
			if meta.gold < SHOP_HOE_GOLD or meta.gems < SHOP_HOE_PREMIUM:
				_say("Need %d gold + %d premium (have %d gold, %d premium)." % [
					SHOP_HOE_GOLD, SHOP_HOE_PREMIUM, meta.gold, meta.gems])
				return
			meta.gold -= SHOP_HOE_GOLD
			meta.gems -= SHOP_HOE_PREMIUM
			meta.hoe_tier = 1
			meta.save_meta()
			bag_panel.visible = false
			_say("Shop hoe yours: tending takes 25s now."))
		vbox.add_child(hoe_b)
	if mode == "shop":
		var plot_b := Button.new()
		var pcost: Dictionary = meta.plot_cost()
		plot_b.text = "🌱 Buy farm plot (%d/15) — %s" % [meta.plot_count,
			"max plots" if pcost.is_empty() else "%d gold + %d Soul Shards + %d premium + %d embers" % [int(pcost["gold"]), int(pcost["shards"]), int(pcost["premium"]), int(pcost["embers"])]]
		plot_b.name = "PlotBuyButton"
		_ready_light(plot_b, meta.can_afford_plot())
		plot_b.pressed.connect(func() -> void:
			if meta.plot_price() < 0:
				_say("No more plots to buy here.")
				return
			if not meta.buy_plot():
				var c: Dictionary = meta.plot_cost()
				_say("Need %d gold + %d Soul Shards + %d premium + %d embers for the next plot (have %d gold, %d shards, %d premium, %d embers)." % [
					int(c["gold"]), int(c["shards"]), int(c["premium"]), int(c["embers"]), meta.gold, meta.shards, meta.gems, meta.embers])
				return
			meta.save_meta()
			bag_panel.visible = false
			_refresh_crops() # new bed stands live
			_refresh_hud()
			if _farm_sound:
				_farm_sound.play("pickup")
				_farm_sound.play("gem_pickup")
			_say("✨ Plot %d yours! Paid %d gold + %d shards + %d premium + %d embers. Embers left: %d. The new bed is in the field." % [meta.plot_count, int(pcost["gold"]), int(pcost["shards"]), int(pcost["premium"]), int(pcost["embers"]), meta.embers]))
		vbox.add_child(plot_b)
	if mode == "shop":
		vbox.add_child(_shop_section("🧺 Supplies — gold"))
	var fert_b := Button.new()
	fert_b.text = "💩 Fertilizer bag (grow clock -20%%) — 150 gold · bags %d" % meta.fertilizer
	fert_b.name = "FertilizerButton"
	_ready_light(fert_b, meta.gold >= 150)
	fert_b.pressed.connect(func() -> void:
		if meta.gold < 150:
			_say("Need 150 gold for fertilizer.")
			return
		meta.gold -= 150
		meta.fertilizer += 1
		meta.save_meta()
		bag_panel.visible = false
		_say("Fertilizer bag yours (%d). It goes in on your next tend." % meta.fertilizer))
	if mode == "shop":
		vbox.add_child(fert_b)
		# Spice (Micheal 2026-12-21 08:18 EST): elixir
		# ingredient, drops rare from trees, ironwood,
		# heartwood. Expensive shop route so brewing is
		# never pure RNG. 500 gold shaping.
		var spice_b := Button.new()
		spice_b.text = "🧂 Spice (elixir ingredient) — 500 gold · have %d" % int(meta.crop_stock.get("spice", 0))
		spice_b.name = "SpiceButton"
		_ready_light(spice_b, meta.gold >= 500)
		spice_b.pressed.connect(func() -> void:
			if meta.gold < 500:
				_say("Need 500 gold for spice. Trees, ironwood and heartwood drop it rare.")
				return
			meta.gold -= 500
			meta.crop_stock["spice"] = int(
				meta.crop_stock.get("spice", 0)) + 1
			meta.save_meta()
			bag_panel.visible = false
			_refresh_hud()
			_say("Spice yours (%d). Elixirs at the cauldron." % int(meta.crop_stock["spice"])))
		vbox.add_child(spice_b)
		vbox.add_child(_shop_section("◆ Premium — decorations and profile slots"))
		for row in _premium_catalog.decoration_rows(meta.premium_decorations, meta.gems):
			var decor_b := Button.new()
			var decor_id := str(row["id"])
			decor_b.name = "PremiumDecorButton_" + decor_id
			decor_b.text = "%s %s — %s" % [str(row["icon"]), str(row["title"]),
				"owned on your farm" if bool(row["owned"]) else "%d premium · %s" % [int(row["price"]), str(row["desc"])]]
			_ready_light(decor_b, bool(row["owned"]) or bool(row["can_buy"]))
			decor_b.pressed.connect(func() -> void:
				var bought: Dictionary = _premium_catalog.buy_decoration(decor_id, meta.premium_decorations, meta.gems)
				if not bool(bought.get("ok", false)):
					_say("Already on your farm." if str(bought.get("reason", "")) == "owned" else "Need %d premium (have %d)." % [int(bought.get("price", 0)), meta.gems])
					return
				meta.gems = int(bought["gems_after"])
				meta.premium_decorations = bought["owned"]
				meta.save_meta()
				_build_premium_decorations()
				_show_bag("shop", true)
				_say(("%s yours. Unlock decorations in your house to move it." if meta.premium_decor_locked else "%s yours. Touch it to move and turn it.") % str(_premium_catalog.decorations[decor_id]["title"])))
			vbox.add_child(decor_b)
		var registry := _premium_catalog.load_registry()
		var slot_price := _premium_catalog.profile_slot_price(int(registry["extra_slots"]))
		var slot_b := Button.new()
		slot_b.name = "PremiumProfileSlotButton"
		slot_b.text = "👤 Extra save/profile slot — %s" % ("max %d profiles" % _premium_catalog.profile_capacity(int(registry["extra_slots"])) if slot_price < 0 else "%d premium · profiles %d/%d" % [slot_price, _premium_catalog.profile_capacity(int(registry["extra_slots"])), _premium_catalog.profile_capacity(_premium_catalog.max_extra_profile_slots)])
		_ready_light(slot_b, slot_price >= 0 and meta.gems >= slot_price)
		slot_b.pressed.connect(func() -> void:
			var bought: Dictionary = _premium_catalog.buy_profile_slot(_premium_catalog.load_registry(), meta.gems)
			if not bool(bought.get("ok", false)):
				_say("Profile slots maxed." if str(bought.get("reason", "")) == "max_slots" else "Need %d premium (have %d)." % [int(bought.get("price", 0)), meta.gems])
				return
			if not _premium_catalog.save_registry(bought["registry"]):
				_say("Could not save the new profile slot. Nothing spent.")
				return
			meta.gems = int(bought["gems_after"])
			meta.save_meta()
			_show_bag("shop", true)
			_say("Extra profile slot yours. Pick profiles on the title screen."))
		vbox.add_child(slot_b)
	if mode == "bag":
		var Foods := preload("res://game/foods.gd")
		for tier in Foods.ORDER:
			var food_tier: String = tier
			if int(meta.food_stock.get(food_tier, 0)) <= 0:
				continue
			for worst in [false, true]:
				if worst and not _rarity_spread(
						meta.food_items, "tier", food_tier):
					continue
				var worst_now: bool = worst
				var eat_b := Button.new()
				# Eat-lowest describes the item it eats
				# (round 27): it advertised the legendary
				# and consumed the grey.
				var best_food := _worst_item(
					meta.food_items, "tier", food_tier) \
					if worst else _best_item(
					meta.food_items, "tier", food_tier)
				eat_b.text = "🍽️ Eat %s%s (x%d) - %s" % [
					"lowest " if worst else "",
					str(Foods.TIERS[food_tier]["title"]),
					int(meta.food_stock[food_tier]),
					Foods.describe(food_tier, meta.meal_double_ready, best_food)]
				eat_b.name = "EatFoodButton_" + food_tier
				_ready_light(eat_b, true)
				eat_b.pressed.connect(func() -> void:
					var item: Dictionary = meta.take_consumable("food", food_tier, worst_now)
					meta.active_food = food_tier
					meta.active_food_rarity = str(item.get("rarity", "grey"))
					meta.active_food_affixes = item.get("affixes", [])
					var tripled: bool = meta.meal_double_ready
					meta.active_food_death_only = false
					meta.active_food_until = int(Time.get_unix_time_from_system()) + Foods.duration_sec(tripled)
					meta.meal_double_ready = false
					meta.save_meta()
					bag_panel.visible = false
					_refresh_hud() # buff panel visible now
					_say("Ate %s at the farm. Clock running; match buff on." % Foods.describe(food_tier, tripled, item)))
				vbox.add_child(eat_b)
				if not worst:
					var bring_b := Button.new()
					bring_b.name = "BringFoodButton_" + food_tier
					bring_b.text = "🎒 Bring %s to battle (%d/%d)" % [str(Foods.TIERS[food_tier]["title"]), meta.brought_meals.size(), meta.brought_meal_capacity()]
					_ready_light(bring_b, meta.brought_meals.size() < meta.brought_meal_capacity())
					bring_b.pressed.connect(func() -> void:
						if meta.brought_meals.size() >= meta.brought_meal_capacity():
							_say("Meal slot full (%d). Eat or use it first." % meta.brought_meal_capacity())
							return
						var item2: Dictionary = meta.take_consumable("food", food_tier)
						item2["kind"] = "food"
						item2["tier"] = food_tier
						meta.bring_meal(item2)
						meta.save_meta()
						_show_bag("bag", true)
						_say("Brought meal. Third consumable spot, auto-eats when no food buff."))
					vbox.add_child(bring_b)
	if mode == "bag" and meta.potions > 0:
		var elixir_b := Button.new()
		var best_elixir := _best_item(meta.potion_items, "id", "battle_elixir")
		elixir_b.text = "⚗️ Drink %s battle elixir (x%d) - +15%% damage, +15%% haste%s, %s" % [
			FarmRecipes.item_label(best_elixir), meta.potions,
			" + affixes" if not best_elixir.get("affixes", []).is_empty() else "",
			"180 min (ad tripled)" if meta.elixir_double_ready else "60 min"]
		elixir_b.name = "DrinkElixirButton"
		_ready_light(elixir_b, true)
		elixir_b.pressed.connect(func() -> void:
			var item: Dictionary = meta.take_consumable("potion", "battle_elixir")
			if item.is_empty():
				# Nothing taken, nothing drunk: an empty
				# take must never start a free elixir.
				_say("No battle elixir in the bag.")
				return
			meta.active_elixir_rarity = str(item.get("rarity", "grey"))
			meta.active_elixir_affixes = item.get("affixes", [])
			var started: Dictionary = meta.start_battle_elixir()
			meta.save_meta()
			bag_panel.visible = false
			_refresh_hud() # buff panel visible now
			var clock_text := "180 min (ad tripled)." if bool(started.get("extended", false)) else "60 min."
			_say("Drank %s battle elixir. Clock running; match buff on. %s" % [FarmRecipes.item_label(item), clock_text]))
		vbox.add_child(elixir_b)
	if mode == "bag":
		for recipe_id in FarmRecipes.ORDER:
			var rid2: String = recipe_id
			if int(meta.recipe_stock.get(rid2, 0)) <= 0:
				continue
			var synergy := recipe_synergy(rid2)
			var best_recipe := _best_item(meta.recipe_items, "id", rid2)
			var eat_r := Button.new()
			eat_r.text = "%s (x%d) - %s" % [
				FarmRecipes.describe(rid2, synergy, best_recipe),
				int(meta.recipe_stock[rid2]),
				str(FarmRecipes.recipe(rid2)["blurb"])]
			eat_r.name = "EatRecipeButton_" + rid2
			_ready_light(eat_r, true)
			eat_r.pressed.connect(func() -> void:
				var item: Dictionary = meta.take_consumable("recipe", rid2)
				meta.active_recipe = rid2
				meta.active_recipe_rarity = str(item.get("rarity", "grey"))
				meta.active_recipe_affixes = item.get("affixes", [])
				meta.active_recipe_synergy = synergy
				var tripled: bool = meta.recipe_double_ready
				meta.recipe_double_ready = false
				meta.active_recipe_until = int(
					Time.get_unix_time_from_system()) \
					+ FarmRecipes.duration_sec(synergy, rid2) \
					* (3 if tripled else 1)
				meta.save_meta()
				bag_panel.visible = false
				_refresh_hud()
				_say("%s. Clock running; match buff on.%s" % [
					FarmRecipes.describe(rid2, synergy, item),
					(" Synergy with your class/relic!" if synergy else "")
					+ (" Ad tripled clock." if tripled else "")]))
			vbox.add_child(eat_r)
			var bring_r := Button.new()
			bring_r.name = "BringRecipeButton_" + rid2
			bring_r.text = "🎒 Bring %s to battle (%d/%d)" % [str(FarmRecipes.recipe(rid2).get("title", rid2)), meta.brought_meals.size(), meta.brought_meal_capacity()]
			_ready_light(bring_r, meta.brought_meals.size() < meta.brought_meal_capacity())
			bring_r.pressed.connect(func() -> void:
				if meta.brought_meals.size() >= meta.brought_meal_capacity():
					_say("Meal slot full (%d)." % meta.brought_meal_capacity())
					return
				var item3: Dictionary = meta.take_consumable("recipe", rid2)
				item3["kind"] = "recipe"
				item3["id"] = rid2
				item3["synergy"] = recipe_synergy(rid2)
				meta.bring_meal(item3)
				meta.save_meta()
				_show_bag("bag", true)
				_say("Brought meal. Auto-eats in battle when no food buff."))
			vbox.add_child(bring_r)
	if mode == "bag" and (meta.meals > 0 or int(
			meta.crop_stock.get("grilled_fish_grey", 0)) > 0):
		var meal_b := Button.new()
		meal_b.text = "🍲 Eat grilled fish (x%d) - basic meal buff" % (meta.meals + int(meta.crop_stock.get("grilled_fish_grey", 0)))
		meal_b.name = "EatFishDinnerButton"
		_ready_light(meal_b, true)
		meal_b.pressed.connect(func() -> void:
			# Fish dinner buff visible (Micheal 2026-12-19):
			# a grilled fish is the basic meal (1 fish tier),
			# so eating one starts that buff clock and the
			# panel shows it top left at once. It granted
			# nothing and showed nothing before.
			var Foods := preload("res://game/foods.gd")
			if int(meta.crop_stock.get(
					"grilled_fish_grey", 0)) > 0:
				meta.crop_stock["grilled_fish_grey"] = int(
					meta.crop_stock["grilled_fish_grey"]) - 1
			else:
				meta.meals -= 1
			meta.active_food = "basic"
			# Plain dinner, plain buff: never inherit a
			# stale legendary roll from the last feast.
			meta.active_food_rarity = "grey"
			meta.active_food_affixes = []
			meta.active_food_death_only = false
			meta.active_food_until = int(
				Time.get_unix_time_from_system()) \
				+ Foods.duration_sec(meta.meal_double_ready)
			meta.meal_double_ready = false
			meta.save_meta()
			bag_panel.visible = false
			_refresh_hud()
			_say("Ate grilled fish. Basic meal buff on, panel top left."))
		vbox.add_child(meal_b)
		var bring_d := Button.new()
		bring_d.name = "BringFishDinnerButton"
		bring_d.text = "🎒 Bring grilled fish to battle (%d/%d)" % [meta.brought_meals.size(), meta.brought_meal_capacity()]
		_ready_light(bring_d, meta.brought_meals.size() < meta.brought_meal_capacity())
		bring_d.pressed.connect(func() -> void:
			if meta.brought_meals.size() >= meta.brought_meal_capacity():
				_say("Meal slot full (%d)." % meta.brought_meal_capacity())
				return
			if int(meta.crop_stock.get(
					"grilled_fish_grey", 0)) > 0:
				meta.crop_stock["grilled_fish_grey"] = int(
					meta.crop_stock["grilled_fish_grey"]) - 1
			else:
				meta.meals -= 1
			meta.bring_meal({"kind": "food", "tier": "basic", "rarity": "grey", "affixes": []})
			meta.save_meta()
			_show_bag("bag", true)
			_say("Brought grilled fish. Auto-eats in battle."))
		vbox.add_child(bring_d)
	_style_farm_shop(vbox)
	ui.add_child(bag_panel)

## Mailbox panel (Micheal, 2026-12-18): read mail, mail
## Endless heart gifts to rivals, pick the weekly friend.
## Gifts only drop in Endless; saving them for the weekly
## friend and maxing their hearts pays their legendary gift.
var _mail_gift_selected := ""
func _clear_mail_overlay() -> void:
	_clear_dim_overlay("mail_panel")
	_clear_dim_overlay("mail_popup")

func _show_mail_panel() -> void:
	_clear_mail_overlay()
	if bag_panel and bag_panel.visible and bag_panel_mode == "mail":
		bag_panel.visible = false
		return
	if touch:
		touch.release_all()
	bag_panel_mode = "mail"
	if bag_panel:
		if bag_panel.get_parent():
			bag_panel.get_parent().remove_child(bag_panel)
		bag_panel.queue_free()
	# Click off anywhere closes (Micheal 2026-12-21
	# 05:37: that is the standard). No close button.
	var overlay := ColorRect.new()
	overlay.name = "MailPanelOverlay"
	_tag_dim_overlay(overlay, "mail_panel")
	overlay.color = Color(0, 0, 0, 0.25)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton \
				and event.pressed:
			_clear_mail_overlay()
			if bag_panel:
				bag_panel.visible = false)
	ui.add_child(overlay)
	bag_panel = PanelContainer.new()
	bag_panel.name = "FarmPanel"
	_layout_bag_panel()
	var scroll := ScrollContainer.new()
	scroll.name = "PanelScroll"
	bag_panel.add_child(scroll)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	FatScrollbar.wrap(scroll, vbox)
	_panel_header(vbox, "Mailbox", false)
	# Mail list only (Micheal round sixty-one 05:18):
	# rival stuff out of mailbox UI. Click a mail, info
	# pops in a grey box like recipes, click anywhere
	# else closes. Grant claim lives inside the popup.
	# Delete per mail + delete all read (05:37).
	meta.import_mail_grants(farm_day)
	var del_all := Button.new()
	del_all.name = "MailDeleteAllReadButton"
	del_all.text = "Delete all read"
	del_all.custom_minimum_size.y = 56
	var read_count := 0
	for entry in meta.mail:
		if entry is Dictionary \
				and bool(entry.get("read", false)):
			read_count += 1
	_ready_light(del_all, read_count > 0)
	del_all.pressed.connect(func() -> void:
		var gone := meta.delete_read_mail()
		meta.save_meta()
		_say("Deleted %d read mail." % gone)
		_show_mail_panel_refresh()
		_refresh_hud())
	vbox.add_child(del_all)
	if meta.mail.is_empty():
		var none := Label.new()
		none.text = "Mailbox empty."
		vbox.add_child(none)
	for entry in meta.mail:
		if not entry is Dictionary:
			continue
		var mail_entry: Dictionary = entry
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var mb := Button.new()
		mb.name = "MailEntryButton"
		mb.custom_minimum_size.y = 56
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = "%s%s from %s" % [
			"● " if not bool(mail_entry.get("read", false))
				else "",
			str(mail_entry.get("kind", "mail")).capitalize(),
			str(mail_entry.get("sender", "the valley"))]
		var grant_label := MailboxGrants.claim_label(
			mail_entry)
		if grant_label != "":
			mb.text += " — unclaimed"
		elif str(mail_entry.get("kind", "")) == "grant":
			mb.text += " — Claimed"
		mb.pressed.connect(func() -> void:
			_show_mail_popup(mail_entry))
		row.add_child(mb)
		var del_b := Button.new()
		del_b.name = "MailDeleteButton"
		del_b.text = "Delete"
		del_b.custom_minimum_size = Vector2(110, 56)
		del_b.pressed.connect(func() -> void:
			if meta.delete_mail(mail_entry):
				meta.save_meta()
				_say("Mail deleted.")
			_show_mail_panel_refresh()
			_refresh_hud())
		row.add_child(del_b)
		vbox.add_child(row)
	_style_farm_shop(vbox)
	ui.add_child(bag_panel)

func _show_mail_panel_refresh() -> void:
	if bag_panel:
		bag_panel.visible = false
	_show_mail_panel()

## Grey mail popup, recipe style (Micheal 05:18):
## click anywhere else closes; grant claim inside.
func _show_mail_popup(entry: Dictionary) -> void:
	entry["read"] = true
	meta.save_meta()
	_clear_dim_overlay("mail_popup")
	var overlay := ColorRect.new()
	overlay.name = "MailPopupOverlay"
	_tag_dim_overlay(overlay, "mail_popup")
	overlay.color = Color(0, 0, 0, 0.45)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton \
				and event.pressed:
			_clear_dim_overlay("mail_popup")
			_show_mail_panel_refresh())
	ui.add_child(overlay)
	var panel := PanelContainer.new()
	panel.name = "MailPopup"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.32, 0.32, 0.36, 0.98)
	style.border_color = Color(0.75, 0.75, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 8
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var label := Label.new()
	label.name = "MailPopupText"
	label.text = "%s from %s\n%s" % [
		str(entry.get("kind", "mail")).capitalize(),
		str(entry.get("sender", "the valley")),
		str(entry.get("body", ""))]
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color",
		Color(0.96, 0.96, 0.98))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(460, 0)
	box.add_child(label)
	var claim_label := MailboxGrants.claim_label(entry)
	if claim_label != "":
		var claim_b := Button.new()
		claim_b.name = "GrantClaimButton"
		claim_b.text = claim_label
		claim_b.custom_minimum_size.y = 56
		_ready_light(claim_b, true)
		claim_b.pressed.connect(func() -> void:
			var outcome := meta.claim_mail_grant(entry)
			meta.save_meta()
			if bool(outcome.get("ok", false)):
				_say("Claimed: %s. Shards %d." % [
					str(outcome.get("text", "")),
					meta.shards])
				claim_b.text = "Claimed."
				claim_b.disabled = true
				_ready_light(claim_b, false)
			else:
				_say("Cannot claim: %s." % str(
					outcome.get("reason", "")))
			_refresh_hud())
		box.add_child(claim_b)
	elif str(entry.get("kind", "")) == "grant":
		var done_l := Label.new()
		done_l.text = "Claimed."
		done_l.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(done_l)


## Farm shop love (Micheal): same purple/gold language as the
## Rewards panel he called sexy. Dark panel, gold border and
## title, purple buttons with gold hover, cream text.
func _style_farm_shop(vbox: VBoxContainer) -> void:
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.10, 0.07, 0.18, 0.96)
	pst.border_color = Color(0.85, 0.65, 0.25)
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(16)
	pst.set_content_margin_all(18)
	# FatScrollbar.wrap owns the gutter (round twenty);
	# the old 42 reserve here paid it twice and stole
	# meal-row width (round 21).
	pst.content_margin_right = 18
	pst.shadow_color = Color(0, 0, 0, 0.5)
	pst.shadow_size = 8
	bag_panel.add_theme_stylebox_override("panel", pst)
	var btn_n := StyleBoxFlat.new()
	btn_n.bg_color = Color(0.22, 0.14, 0.38, 0.97)
	btn_n.border_color = Color(0.55, 0.40, 0.85)
	btn_n.set_border_width_all(1)
	btn_n.set_corner_radius_all(12)
	btn_n.set_content_margin_all(10)
	var btn_h := btn_n.duplicate() as StyleBoxFlat
	btn_h.bg_color = Color(0.32, 0.20, 0.52, 0.98)
	btn_h.border_color = Color(0.92, 0.72, 0.28)
	btn_h.set_border_width_all(2)
	var stack: Array = [vbox]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Button:
			var b := n as Button
			b.add_theme_stylebox_override("normal", btn_n)
			b.add_theme_stylebox_override("hover", btn_h)
			b.add_theme_stylebox_override("pressed", btn_h)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if b.custom_minimum_size.y < 48.0:
				b.custom_minimum_size.y = 48.0
			if b.name == "PanelClose" or b.custom_minimum_size.y >= 60.0 or not (b.text.contains(" — ") or b.text.contains(" - ")):
				b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
				continue
			# Row bar: name left, price right, one line.
			# Button text stays whole for pins/accessibility;
			# the visible read is the two labels. Clip and
			# expand: whole text as min width grew the
			# panel past the viewport on legendary rows.
			b.clip_text = true
			b.custom_minimum_size.x = 0.0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_color_override("font_color", Color(0, 0, 0, 0))
			b.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
			b.add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
			var dash := " — " if b.text.contains(" — ") else " - "
			var parts := b.text.split(dash, false, 1)
			var row := HBoxContainer.new()
			row.name = "RowBar"
			row.set_anchors_preset(Control.PRESET_FULL_RECT)
			row.offset_left = 14
			row.offset_right = -14
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 12)
			var left := Label.new()
			left.name = "RowLeft"
			left.text = parts[0]
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left.size_flags_stretch_ratio = 1.3
			# Name side keeps a floor: uncapped right
			# label used to eat it on legendary rows.
			left.custom_minimum_size.x = 240.0
			left.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			left.clip_text = true
			left.text_overrun_behavior = \
				TextServer.OVERRUN_TRIM_ELLIPSIS
			left.add_theme_font_size_override("font_size", 19)
			left.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
			row.add_child(left)
			if parts.size() > 1:
				var right := Label.new()
				right.name = "RowRight"
				right.text = parts[1]
				right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				right.clip_text = true
				right.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				right.custom_minimum_size.x = 0
				# Capped share of the row, ellipsizes
				# instead of clipping the name.
				right.size_flags_horizontal = \
					Control.SIZE_EXPAND_FILL
				right.size_flags_stretch_ratio = 1.0
				right.horizontal_alignment = \
					HORIZONTAL_ALIGNMENT_RIGHT
				right.add_theme_font_size_override("font_size", 19)
				right.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
				row.add_child(right)
			b.add_child(row)
		elif n is Label:
			var l := n as Label
			l.add_theme_color_override("font_color",
				Color(0.92, 0.72, 0.28) if l.get_theme_font_size("font_size") >= 20
				else Color(0.85, 0.82, 0.95))

## Bobber: gentle bob while waiting, dunk on bite, thrash while
## reeling. Reel bar shows hold progress.
## After use: pole, line, bobber, shadow, jump, ripples, bar
## all gone. Nothing fishing-shaped left behind (Micheal).
func _cleanup_fishing() -> void:
	_pole_lift = 0.0
	if tool and tool_name == "fishing_rod":
		tool.visible = false
		tool_t = 0.0
	for node in [bobber, line_mesh, fish_shadow, fish_jump]:
		if node:
			node.visible = false
	for ring in ripples:
		ring.visible = false
	if reel_bar:
		reel_bar.visible = false
	if cast_bar:
		cast_bar.visible = false
	if cast_word:
		cast_word.visible = false

func _animate_bobber() -> void:
	if bobber == null or pond == null:
		return
	var st: String = pond.state()
	bobber.visible = st in ["waiting", "bite", "reeling"]
	if cast_bar:
		cast_bar.visible = st == "sweeping"
		if st == "sweeping":
			if cast_word: cast_word.text = ""
			var Gear := preload("res://game/fishing_gear.gd")
			var Session := preload("res://game/fishing_session.gd")
			var px := 600.0 / Session.sweep_ms_for(pond.rod_id)
			var gw := Gear.good_ms(pond.rod_id) * 2.0 * px
			var grw := Gear.great_ms(pond.rod_id) * 2.0 * px
			if cast_good_zone:
				cast_good_zone.size = Vector2(gw, 36)
				cast_good_zone.position = Vector2(300.0 - gw / 2.0, 14)
			if cast_great_zone:
				cast_great_zone.size = Vector2(grw, 36)
				cast_great_zone.position = Vector2(300.0 - grw / 2.0, 14)
			if cast_marker:
				cast_marker.visible = true
				cast_marker.position.x = \
					pond.session.sweep_fraction() * 592.0
		elif cast_marker:
			cast_marker.visible = false
	if reel_bar:
		reel_bar.visible = st == "reeling"
		if st == "reeling":
			reel_bar.value = pond.session.reel_progress
			# Tension reads in color: green calm, yellow loading,
			# red about to snap. Prompt flashes red with it.
			var tension: float = pond.session.tension / 100.0
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color(0.2, 0.85, 0.3).lerp(
				Color(1.0, 0.15, 0.1), tension)
			fill.corner_radius_top_left = 6
			fill.corner_radius_top_right = 6
			fill.corner_radius_bottom_left = 6
			fill.corner_radius_bottom_right = 6
			reel_bar.add_theme_stylebox_override("fill", fill)
			if hud_prompt:
				hud_prompt.add_theme_color_override("font_color",
					Color.WHITE.lerp(Color(1.0, 0.2, 0.15),
						tension))
	_pond_haptics(st)
	if line_mesh:
		line_mesh.visible = bobber.visible
	if not bobber.visible:
		if fish_shadow:
			fish_shadow.visible = false
		if fish_jump:
			fish_jump.visible = false
		return
	var pier: Dictionary = layout.get("pier", {})
	var landing: Vector2 = pier.get("landing", Vector2.ZERO)
	var dir: Vector2 = pier.get("dir", Vector2(-1, 0))
	var shore: float = pond.session.shore_pct \
		if st == "reeling" else 20.0
	var at: Vector2 = landing + dir * lerpf(7.5, 3.2,
		shore / 100.0)
	if st == "reeling":
		at += Vector2(sin(_t * 5.0), cos(_t * 4.0)) * 0.25
	bobber.position = Vector3(at.x, bobber_y(st, _t), at.y)
	_animate_fishing_juice(st)

## Shadow, jump, ripples, line, rod bend, catch label decay.
## Ease-out cubic: angle rises quickly on first hold, then
## grades slow approaching vertical. Monotonic, fast early.
## fight 0 easy fish: pole stands to vertical. fight 1 hard:
## resistance drags ceiling toward horizontal, rise slower.
## Bite: fish hits, bobber sinks fully under and disappears.
static func bobber_y(st: String, t: float) -> float:
	if st == "bite":
		return FarmLayout.WATER_Y - 0.38 + sin(t * 18.0) * 0.03
	if st == "reeling":
		return FarmLayout.WATER_Y + 0.08 + sin(t * 9.0) * 0.12
	var bob := sin(t * 2.2) * 0.05
	if st == "waiting" and sin(t * 0.9) > 0.92:
		bob -= 0.1 ## nibble tease, not the bite
	return FarmLayout.WATER_Y + 0.08 + bob

static func pole_angle(lift: float, fight: float = 0.0) -> float:
	var t := clampf(lift, 0.0, 1.0)
	var f := clampf(fight, 0.0, 1.0)
	var ceiling := 1.45 * (1.0 - 0.65 * f)
	# Ease in-out, not out: Micheal, 2026-12-17, pole reached
	# vertical too fast and easy. Ease-out put it at ~51 degrees
	# a quarter second into the hold; smoothstep keeps the first
	# quarter of the lift under a fifth of the travel, so the
	# rise reads graded across the whole hold.
	var p := pow(t, 1.0 + f)
	var eased := p * p * (3.0 - 2.0 * p)
	return ceiling * eased

func _animate_fishing_juice(st: String) -> void:
	var delta := get_process_delta_time()
	if _catch_t > 0.0:
		_catch_t -= delta
		if catch_label:
			catch_label.position.y = 200.0 - (2.5 - _catch_t) * 18.0
			catch_label.visible = _catch_t > 0.0
	if fish_shadow:
		fish_shadow.visible = bobber.visible
		if bobber.visible:
			var orbit := 1.1 if st == "waiting" else 0.45
			var speed := 0.8 if st == "waiting" else 3.2
			# Attack lunges: radius pulses in at the bobber on
			# bite/reeling, silhouette nose-first.
			if st == "bite" or st == "reeling":
				orbit *= 0.55 + 0.45 * absf(sin(_t * 4.5))
			var ang := _t * speed
			fish_shadow.position = bobber.position + Vector3(
				cos(ang) * orbit, -0.12, sin(ang) * orbit)
			# Heading along swim direction, tail wagging.
			fish_shadow.rotation.y = -ang + sin(_t * 9.0) * 0.18
	if fish_jump:
		var jumping: bool = st == "reeling" \
			and pond.session.struggling
		fish_jump.visible = jumping
		if jumping:
			var arc := absf(sin(_t * 7.0))
			fish_jump.position = bobber.position + Vector3(
				sin(_t * 5.0) * 0.5, arc * 0.9, cos(_t * 4.0) * 0.5)
			fish_jump.rotation.x = cos(_t * 7.0) * 0.9
	_ripple_t -= delta
	if bobber.visible and _ripple_t <= 0.0:
		_ripple_t = 0.18 if st == "bite" else (0.7 if st == "reeling" else 1.4) ## splash rings on hit
		for ring in ripples:
			if not ring.visible:
				ring.visible = true
				ring.position = Vector3(bobber.position.x,
					FarmLayout.WATER_Y + 0.03, bobber.position.z)
				ring.scale = Vector3.ONE * 0.25
				break
	for ring in ripples:
		if ring.visible:
			ring.scale += Vector3.ONE * delta * 1.4
			var mat: StandardMaterial3D = ring.material_override
			mat.albedo_color.a = maxf(0.5 - ring.scale.x * 0.22, 0.0)
			if ring.scale.x > 2.4:
				ring.visible = false
	if line_mesh:
		line_mesh.visible = bobber.visible
		if bobber.visible:
			# Line starts exactly at the pole tip, follows the lift.
			var tip := player.position + Vector3(0, 2.6, 0)
			if tool and tool_name == "fishing_rod" and tool.visible:
				tip = tool.global_transform * Vector3(0, 0, -2.15)
			var tension: float = pond.session.tension / 100.0 \
				if st == "reeling" else 0.0
			var mid := tip.lerp(bobber.position, 0.5)
			mid.y -= lerpf(0.7, 0.05, tension) ## slack sags, loaded straight
			var col := Color(0.95, 0.95, 0.95).lerp(
				Color(1.0, 0.15, 0.1), tension)
			var im := line_mesh.mesh as ImmediateMesh
			im.clear_surfaces()
			im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
			im.surface_set_color(col)
			im.surface_add_vertex(tip)
			im.surface_set_color(col)
			im.surface_add_vertex(mid)
			im.surface_set_color(col)
			im.surface_add_vertex(bobber.position)
			im.surface_end()
			pass ## bend lives in _update_tool pole lift

## Haptics: bite double-buzz, tension pulses quicken as the line
## loads, snap is one long buzz, catch a short happy one.
## [pulse_ms, interval_s] by tension: monotonic escalation.
static func haptic_pulse(tension: float) -> Vector2:
	var t := clampf(tension / 100.0, 0.0, 1.0)
	return Vector2(20.0 + t * 110.0, lerpf(0.5, 0.08, t))

func _pond_haptics(st: String) -> void:
	if st != _last_pond_state:
		if st == "bite":
			Input.vibrate_handheld(80)
		elif st == "reeling":
			Input.vibrate_handheld(40)
		elif st == "idle" and _last_pond_state == "reeling":
			Input.vibrate_handheld(60)
		_last_pond_state = st
	if st != "reeling" or pond == null:
		return
	var tension: float = pond.session.tension
	if tension < 15.0:
		return
	_haptic_t -= get_process_delta_time()
	if _haptic_t <= 0.0:
		# Redder line, harder and faster pulses. Holding
		# longer loads tension, so haptics escalate with it.
		var pulse := haptic_pulse(tension)
		Input.vibrate_handheld(int(pulse.x))
		_haptic_t = pulse.y

## Action button names the task it will do right now.
func _action_label() -> String:
	if pond != null and pond.state() != "idle":
		match pond.state():
			"sweeping":
				return "SET"
			"waiting":
				return "SET"
			"bite":
				return "SET"
			"reeling":
				# Fish on: button names the next move
				# (Micheal 2026-12-21 08:46, icons were
				# switched). Released shows REEL, hold
				# to reel in; held shows DRAG, ease off
				# and let the drag work.
				return "DRAG" if touch != null and touch.interact_held else "REEL"
	if farm_pc != null and farm_pc.mode == "farm" \
			and player.position.distance_to(
				farm_pc.to_global(farm_pc.DESK)) < 3.5:
		return "BOOT"
	var station := _nearest_cooking_station()
	if station != "":
		return station.to_upper() # GRILL / CAULDRON / OVEN art
	if player.position.distance_to(mailbox_pos) < 2.5:
		return "MAIL"
	if meta.shop_unlocked and player.position.distance_to(
			_shop_door_pos()) < 3.0:
		return "SHOP"
	var ctx := PondContext.context_at(player.position, layout)
	if ctx == "dock":
		return "CAST"
	if ctx == "water":
		return "FILL"
	if _nearest_berry() >= 0:
		return "PICK"
	var i := _nearest_plot()
	if i >= 0:
		match PlotStages.stage_for(meta.farm_plots[i]):
			"empty":
				# Bare dirt tends first; sprinkler
				# auto tender keeps just-plant.
				return "PLANT" if meta.has_sprinkler \
					else "TEND"
			"prepared":
				return "PLANT"
			"seeded":
				return "WATER"
			"watered", "half":
				return "TEND"
			"full":
				return "PICK"
	return "JUMP"
