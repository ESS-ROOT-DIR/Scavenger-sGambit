extends Node3D
const NemesisAct5 := preload("res://game/nemesis_act5.gd")
## Scavenger's Gambit composition root. One script wires the modules
## into a run: heightmap terrain, act clock and lighting, spawn ring,
## shrine pad, resource scatter, player body, camera, HUD.
##
## Scaffold scope, stated plainly: terrain, movement, act clock, and
## phase lighting are real. Rivals are colored capsules on their spawn
## pads, resources are markers, and there is no Brain, crafting, or
## combat yet. Keys 1-4 jump acts for inspection; WASD moves, Space
## jumps, Shift dashes, right-drag orbits, wheel zooms.
##
## Run seed: --seed=ABC234 (code) or --seed=12345 (number) after --.
## Same seed, same terrain, spawns, and scatter on every device.

const Heightmap := preload("res://addons/heightmap/heightmap.gd")
const Textures := preload("res://addons/skins/textures.gd")
const Player := preload("res://game/player.gd")
const TouchControls := preload("res://game/touch_controls.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const ControlsPanel := preload("res://game/controls_panel.gd")
const SettingsRes := preload("res://addons/save/settings.gd")
const PauseToolkit := preload("res://addons/pause_toolkit/pause_toolkit.gd")
const NemesisToolkit := preload("res://addons/nemesis_toolkit/nemesis_toolkit.gd")
const CooldownSettingsRow := preload("res://game/cooldown_settings_row.gd")
const Inventory := preload("res://addons/inventory/inventory.gd")
const Crafting := preload("res://addons/crafting/crafting.gd")
const SkillTree := preload("res://addons/skills/skill_tree.gd")
const Draft := preload("res://addons/draft/draft.gd")
const Meta := preload("res://game/meta.gd")
const RunEconomy := preload("res://game/run_economy.gd")
const Foods := preload("res://game/foods.gd")
const Fishing := preload("res://game/fishing.gd")
const ResourceNode := preload("res://game/resource_node.gd")
const Rival := preload("res://game/rival.gd")
const RivalRoster := preload("res://game/rival_roster.gd")
const RivalCard := preload("res://game/rival_card.gd")
const RivalState := preload("res://game/rival_state.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const Health := preload("res://addons/combat/health.gd")
const Attacker := preload("res://addons/combat/attacker.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const Platform := preload("res://addons/procgen/platform.gd")
const SoundBank := preload("res://addons/audio/sound_bank.gd")
const AudioManager := preload("res://addons/audio/audio_manager.gd")
const Creature := preload("res://game/creature.gd")
const RelicSynergy := preload("res://game/relic_synergy.gd")
const WeaponVisual := preload("res://addons/skins/weapon_visual.gd")
const AimSnap := preload("res://game/aim_snap.gd")
const AimDevice := preload("res://game/aim_device.gd")
const ActSeeds := preload("res://game/act_seeds.gd")
const MatchLoops := preload("res://game/match_loops.gd")
const ResourceDrops := preload("res://game/resource_drops.gd")
const WorldDetail := preload("res://game/world_detail.gd")
const BodyCollision := preload("res://game/body_collision.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")
const ClassStats := preload("res://game/class_stats.gd")
const AutoLevels := preload("res://game/auto_levels.gd")
const Projectile := preload("res://addons/combat/projectile.gd")

const MAP_SIZE := 120.0
## Playable boundary at the visible terrain rim (mesh edge
## +-60, flat skirt): 58.5 leaves capsule margin. The old
## +-52 clamp was an invisible barrier 8m inside the edge
## on Acts 2-4 (Micheal video).
const MAP_BOUND := 58.5
## Hero gym edge smoke, ported (Micheal asked for the rising
## particles around the gym map borders): four particle
## streams rising just past the terrain rim at +-60.5, so
## the boundary reads as smoke, not an invisible wall.
## Hero ran 340/side always drawn; here visibility_range
## culls far sides (lag: particles are the prime suspect),
## density where seen is Hero's.
const EDGE_SMOKE_AMOUNT := 340
const EDGE_SMOKE_RANGE := 58.0
const SPAWN_RING_RADIUS := 36.0
## Wukong (Micheal 2026-12-18): swings at 0.15, always
## retaliates in melee range. Flying serpent kick (class
## dash): launch and landing AoE doubled (2.5 -> 5.0 radius),
## fly-through corridor the same width as that AoE, every
## enemy it starts on, passes through, or lands on moves at
## half speed. Melee damage slows 30% movement and attack
## speed, stacking multiplicatively with the kick slow.
## Fists of Fury (class jump) AoE doubled (1.8 -> 3.6).
## Both cooldowns +1s: dash 1 -> 2, FoF 1 -> 2.
const MONK_SWING_CD := 0.15
const MONK_KICK_RADIUS := 5.0
const MONK_KICK_SLOW_MULT := 0.5
const MONK_MELEE_SLOW_MULT := 0.7
const MONK_SLOW_TIME := 2.0
const MONK_FOF_RADIUS := 3.6
const MONK_FOF_CD := 2.0
## FSK flight clamp: the kick flies, but never out of the map,
## never above a low flight cap over terrain height, and never
## through a structure obstacle: hitting map edge or obstacle
## ends the flight there and the landing AoE fires at the clamp.
const MONK_KICK_MAX_HEIGHT := 1.2
const MONK_KICK_OBSTACLE_RADIUS := 4.0
## Biome identity tints for resource nodes and spires. Scaffold
## biomes today (meadow/forest/desert/snow); ruin/wastes/sanctum
## entries ready so real act biomes drop in without rework.
const BIOME_TINTS := {
	"meadow": {"canopy": Color(0.3, 0.58, 0.34), "trunk": Color(0.55, 0.4, 0.28),
		"rock": Color(0.62, 0.62, 0.68), "herb": Color(0.45, 0.85, 0.45),
		"spire": Color(0.55, 0.54, 0.6)},
	"forest": {"canopy": Color(0.16, 0.38, 0.22), "trunk": Color(0.4, 0.28, 0.18),
		"rock": Color(0.5, 0.52, 0.46), "herb": Color(0.3, 0.7, 0.4),
		"spire": Color(0.45, 0.48, 0.44)},
	"desert": {"canopy": Color(0.62, 0.5, 0.3), "trunk": Color(0.6, 0.45, 0.3),
		"rock": Color(0.78, 0.6, 0.38), "herb": Color(0.55, 0.65, 0.35),
		"spire": Color(0.8, 0.62, 0.4)},
	"snow": {"canopy": Color(0.25, 0.45, 0.42), "trunk": Color(0.45, 0.35, 0.28),
		"rock": Color(0.62, 0.7, 0.8), "herb": Color(0.6, 0.85, 0.75),
		"spire": Color(0.75, 0.82, 0.92)},
	"ruin": {"canopy": Color(0.35, 0.45, 0.3), "trunk": Color(0.42, 0.36, 0.3),
		"rock": Color(0.55, 0.55, 0.5), "herb": Color(0.5, 0.75, 0.45),
		"spire": Color(0.5, 0.5, 0.48)},
	"wastes": {"canopy": Color(0.45, 0.38, 0.3), "trunk": Color(0.35, 0.28, 0.22),
		"rock": Color(0.5, 0.42, 0.38), "herb": Color(0.6, 0.55, 0.35),
		"spire": Color(0.42, 0.36, 0.34)},
	"sanctum": {"canopy": Color(0.55, 0.65, 0.8), "trunk": Color(0.6, 0.58, 0.65),
		"rock": Color(0.8, 0.82, 0.9), "herb": Color(0.75, 0.9, 0.95),
		"spire": Color(0.85, 0.88, 0.98)},
}
## Structure kinds that need map context (water, crossing, slope);
## biome weights may offer them, the ring anchors cannot host them.
const STRUCTURE_EXCLUDE := ["bridge", "stairs", "dock", "aqueduct"]

var run_seed := 1
var _texture_quality := "ultra"
var act := 0
var elapsed := 0.0
var phase := ""

var _world: Node3D
var _edge_smoke: Array = []
var _puff_tex: ImageTexture
var _player: CharacterBody3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _hud: Label
var _minimap: Control
var _pause_btn: Button
var _layer: CanvasLayer
var _hp_bar: ProgressBar
var _xp_bar: ProgressBar
var _touch: Control
var _toast := ""
var _toast_left := 0.0
var _terrain: RefCounted
var _cam_yaw := 0.0
## Sticky projectile snap target: held while Attack is held
## and the target stays alive in reach, so facing and shots
## do not flicker between foes or get overwritten by the
## movement turn (Artemis kiting, Micheal 2026-12-18).
var _aim_snap_target: Node3D = null
var _cam_pitch := 0.55
var _cam_dist := 9.0  # default zoomed out a bit; pinch range 6..30 unchanged
var _items := {}
var _recipes: Array = []
var _relics: Array = []
var _meta: RefCounted
var _bag: Node
var _abilities: Resource
var _crafting: Node
var _skill_tree: Node
var _class_id := "shield"
var _started := false
## Transition reveal pin (Micheal 2026-12-18): loading holds at
## base HP 100 behind the loading panel; the exact tick class HP
## lands is the tick act music starts, scene shows, control hands
## over. Nothing of the match is visible before _revealed.
var _revealed := false
var _pending_class_hp := false
var _act_music_started := false
var _loading_overlay: Control
var _transition_left := 0.0
var _transition_stage := -1
var _pending_act := 0
## Transition build queue: one step per frame, terrain rows
## time-budgeted, so no single frame freezes the countdown
## (Act 2 entry froze ~2 s and the numbers skipped, Micheal
## 2026-12-18). Reveal waits for timer AND queue.
var _transition_queue: Array = []
var _defer_terrain_mesh := false
var _build_info := {}
var _build_seed := 0
var _countdown_label: Label
var _loading_timer_label: Label
var _burst_pool: Array = []
var _beam_pool: Array = []
var _hud_tick := 0.0
var _farm_mode := false
var _health := 100.0
var _max_health := 100.0
var _xp := 0
var _level := 1
## XP curve (Micheal): player 65x level, NPC rivals 15x.
const PLAYER_XP_PER_LEVEL := 65
const NPC_XP_PER_LEVEL := 15.0
## Gold drops 10x XP (Micheal 2026-12-18): a gold yield pays
## 10 XP where any other node yield pays 1.
const GOLD_XP_MULT := 10
## Player unit frame (Micheal 2026-12-18): level circle a
## touch smaller at 50px, XP bar centered on the circle.
## The shared center sits midway between the HP bar bottom
## (y98) and panel bottom border (y156).
const PLAYER_LEVEL_BADGE_SIZE := 50.0
const PLAYER_LEVEL_BADGE_CENTER := Vector2(296.0, 127.0)
const PLAYER_XP_SEGMENT_MAX := 143.0
## Start level by difficulty, player and rivals (Micheal
## 2026-12-18): Normal 1, Hard 2, Hell 3, Nightmare 5.
const START_LEVELS := [1, 2, 3, 5]
func _start_level() -> int:
	return START_LEVELS[clampi(_meta.difficulty if _meta else 0, 0, 3)]
const NORMAL_DASH_COOLDOWN := 3.0
const CLASS_DASH_LEVEL := 3
const CLASS_JUMP_LEVEL := 5
const HYPERION_SPIN_CD := 30.0
const HYPERION_SPIN_RADIUS := 10.0
const HYPERION_SPIN_HEAL_FRAC := 0.20
const HYPERION_SPIN_BUBBLE_FRAC := 0.20
const HYPERION_SPIN_STUN := 5.0
const SUPPLY_CACHE := {"wood": 7, "herb": 6, "stone": 4, "meat": 1}
## Tier 2 (bundle): +2 meat +3 grasses +2 wood +4 iron +5 mithril.
const SUPPLY_CACHE_TIER2 := {"wood": 9, "herb": 9, "stone": 4,
	"meat": 3, "iron_ore": 4, "mithril": 5}
## Artemis (Micheal): no jump ever. Jump button is her trap
## from level 1: rope trap free, instant place, armed instantly,
## slows ONE rival 90% for 2s, CD 20s. Level 5 entangling
## vines: AoE on every rival in the vicinity, graded 90% -> 10%
## movement reduction over 5s, CD 15s.
## Rabbit bond (Micheal 2026-12-18): NOT a base buff. Each live
## rabbit within 10m gives +10% movement and +10% attack speed,
## capped at 3 stacks (+30%). Base speed stays 1.155 and base
## attack cadence stays unmodified with no rabbits near.
const ARTEMIS_SPEED_MULT := 1.155
const ARTEMIS_RABBIT_RADIUS := 10.0
const ARTEMIS_RABBIT_BONUS := 0.10
const ARTEMIS_RABBIT_MAX_STACKS := 3
## Rabbits notice and come to Artemis from farther than the
## bonus radius; they only grant stacks once inside 10m.
const RABBIT_ATTRACT_RADIUS := 25.0
const ROPE_TRAP_TRIGGER_RADIUS := 2.5
const ROPE_TRAP_SLOW := 0.90
const ROPE_TRAP_SLOW_TIME := 2.0
const ROPE_TRAP_COOLDOWN := 20.0
const VINES_TRIGGER_RADIUS := 2.5
const VINES_AOE_RADIUS := 5.0
const VINES_SLOW_TIME := 5.0
const VINES_COOLDOWN := 15.0
const TRAP_ARMED_TIME := 12.0
var _farm_cooldown := 0.0
var _attack_cooldown := 0.0
var _nodes: Array = []
var _rivals: Array = []
## Relic ids each rival has drafted this run, by rival index.
## Rivals draft real relics between acts; tags bend their Brains.
var _rival_relics: Array = []
## Player run relics (Micheal 2026-12-18): five total, counting
## the prestige kept relic brought in. End-of-act relics are
## run-only; Acts 1-3 relics are lost if Act 4 is not finished.
## Act 4 victory: choose ONE to retain as this character's
## prestige kept relic, saved at once; death after is safe.
var _run_relics: Array = []
var _relic_options: Array = []
var _relic_screen_after: Callable
var _relic_reveal: Node
var _relic_cards: Array = []
const DraftReveal := preload("res://addons/anim/draft_reveal.gd")
var _spawns: Array[Vector2] = []
var _projectiles: Array = []
var _panel: PanelContainer
var _panel_box: VBoxContainer
var _rng := RandomNumberGenerator.new()
var _portal_open := false
var _run_over := false
var _gambit: Dictionary = {}
var _extracted := false
var _endless := false
var _endless_loop := 0
var _run_serial := 0 ## bumps each reset; rival cache grant key
var _meat_hot_left := 0.0
var _consumable_ready_at := 0
var _stats := {"kills": 0, "crafted": 0, "farmed": 0, "shards": 0, "acts": 0, "gold": 0, "gems": 0}
## Death / Act 4 victory scoreboard (Micheal): separated per
## act. Rival damage to player, player damage, total healing,
## rival kills, and per-rival dealt/taken/kills inside each act.
## Actual health lost/restored only, bleed ticks included.
var _scoreboard := {}
var _rival_card_panel: PanelContainer
var _run_time := 0.0
var _shrine_gem: MeshInstance3D
var _shrine_rune_mat: StandardMaterial3D
var _shrine_column: MeshInstance3D
var _phase_from := {}
var _phase_to := {}
var _phase_blend := 1.0
var _phase_blend_dur := 15.0
var _popups: Array = []
var _shake := 0.0
var _audio: AudioStreamPlayer
var _creatures: Array = []
var _hotbar: Control
var _player_weapon_node: Node3D
var _q_was := false
var _bindings: Resource
var _pad: RefCounted
var _bindings_ui: Control
var _settings_res: Resource
## Pause/settings contract (origin return, settings parity,
## pause entries) lives in the toolkit addon, not here.
var _pause_toolkit := PauseToolkit.new()
## Nemesis Act 5 contract (arena identity, terrain profiles,
## one-claim premium) lives in the toolkit addon, not here.
var _nemesis_toolkit := NemesisToolkit.new()
var _aim := AimDevice.new()
var _equipped: Resource
var _weapon_tiers := {}
var _trap_tier := 0
var _trap_cooldown := 0.0
var _artemis_rabbit_stacks := 0
var _synergy_tick_left := 0.0
var _player_health: Node
var _player_attacker: Node3D
var _sound: Node
var _structures: Array = []
var _biome := "meadow"
var _panel_id := ""
var _act_cleared := false
var _champion_dead := false
var _structure_anchors: Array = []
var _orbitals: Array = []
## Orbiting Blade Storm (Micheal, 2026-12-18): three blades,
## one shared orbit speed, one radius, even 120 degree spacing.
const BLADE_COUNT := 3
const BLADE_ORBIT_SPEED := 3.2
const BLADE_ORBIT_RADIUS := 2.0
const BLADE_ORBIT_HEIGHT := 1.2
var _blade_meshes: Dictionary = {}
var _storm_timer := 0.0
var _rerolled := false
var _pending_hits: Array = []
var _fall_peak := 0.0
var _leap_was_active := false
var _dev_mode := false
var _dev_full := false
var _orbital_shot := 0.0
var _pre_farm_weapon: Resource
var _farming := false
var _dash_bar: ProgressBar
var _orb_recoil := 0.0
var _xp_orbs: Array = []
var _xp_orb_mesh: SphereMesh
var _xp_orb_mat: StandardMaterial3D
var _gem_drops: Array = []
var _gem_hud: Label
var _gem_box: HBoxContainer
var _blob_shadows: Array = []
var _blob_mesh: CylinderMesh
var _blob_mat: StandardMaterial3D
var _banished: Array = []
var _auto_timers := {"nova": 12.0, "volley": 8.0, "bigshot": 15.0}
var _vfx: Array = []  # expanding shockwave rings, ticked with popups
# Farm consumable buffs. Tiered food and battle elixirs share
# one clock (25 min, ad 75/death-only): act changes keep them,
# death clears them. The loadout meal affix stays act-scoped.
# Meal affix and elixir promises must be real numbers in damage/heal,
# never label-only. Loadout slots are usable in-match, lost unused
# on death.
var _meal_damage_bonus := 0.0
var _meal_heal_bonus := 0.0
var _meal_haste := 0.0
var _elixir_damage_bonus := 0.0
var _elixir_haste := 0.0
# New-class state. Zones are {pos,left,radius,kind}; kind is
# "sanctuary" (Healer) or "starlight" (Starfall). Cleared per act
# by build_act alongside the other act-scoped buffs.
var _class_zones: Array = []
var _traps: Array = []
var _nav_grid: Variant = null
var _star_timer := 8.0
var _phantom_veil := 0.0
## Lilith stealth (Micheal): player always sees herself faded
## like a cooldown; every other entity cannot see her at all.
## Dealing or taking damage breaks it; relic damage does not
## and relic animations stay hidden while stealthed.
const STEALTH_FADE := 0.65 ## GeometryInstance transparency
## Stealth movement is exactly 20% slower (Micheal).
const STEALTH_SPEED_MULT := 0.80
## Entering stealth triggers Fan of black bats: foes within
## 8m take 2x weapon damage (scaled with the dagger tier),
## lifesteal doubled from her normal 15%/30%-vs-bats rates
## to 30%/60%. Fan damage does not break her own stealth.
const FAN_BATS_RADIUS := 8.0
const FAN_BATS_DAMAGE_MULT := 2.0
const FAN_BATS_LIFESTEAL := 0.30
const FAN_BATS_LIFESTEAL_VS_BAT := 0.60
var _suppress_relic_vfx := false
func _player_stealthed() -> bool:
	return _class_id == "phantom" and _phantom_veil > 0.0
func _body_stealthed(body: Node3D) -> bool:
	if body == _player:
		return _player_stealthed()
	return body != null and bool(body.get_meta("stealthed", false))
func _set_body_fade(body: Node3D, faded: bool) -> void:
	if body == null:
		return
	# GeometryInstance transparency alone does not render faded
	# in this renderer (shot proved opaque at 0.65), so duplicate
	# each mesh material with alpha, restore originals on break.
	# Shared cached skin materials are never mutated.
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.name in ["ShieldBubble", "BloodSplatter", "BleedDamage"]:
			continue
		if node is MeshInstance3D:
			var mesh := node as MeshInstance3D
			mesh.transparency = STEALTH_FADE if faded else 0.0
			if faded and not mesh.has_meta("stealth_orig_mat"):
				var orig: Material = mesh.material_override
				if orig == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
					orig = mesh.mesh.surface_get_material(0)
				mesh.set_meta("stealth_orig_mat", mesh.material_override)
				mesh.set_meta("stealth_orig_shadow", mesh.cast_shadow)
				if orig is BaseMaterial3D:
					var dup := (orig as BaseMaterial3D).duplicate() as BaseMaterial3D
					dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					dup.albedo_color.a = 1.0 - STEALTH_FADE
					mesh.material_override = dup
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif not faded and mesh.has_meta("stealth_orig_mat"):
				mesh.material_override = mesh.get_meta("stealth_orig_mat")
				mesh.cast_shadow = int(mesh.get_meta("stealth_orig_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON))
				mesh.remove_meta("stealth_orig_mat")
				mesh.remove_meta("stealth_orig_shadow")
		for child in node.get_children():
			stack.append(child)
func _apply_player_stealth_visual() -> void:
	if _player == null:
		return
	# Period: she is visible to herself, stealth or not.
	if _started and _revealed:
		_player.visible = true
	_set_body_fade(_player, _player_stealthed())
	for orb in _orbitals:
		if is_instance_valid(orb):
			orb.visible = not _player_stealthed()
func _clear_aggro_on(body: Node3D) -> void:
	for other in _rivals + _creatures:
		if other == body or not is_instance_valid(other):
			continue
		if other.get("brain") != null and other.brain.get("_cached_foe") == body:
			other.brain._cached_foe = null
		if other.has_meta("aggro_until"):
			other.remove_meta("aggro_until")
func _fan_of_bats() -> void:
	var weapon: Resource = _best_weapon()
	if weapon == null:
		return
	# Nightmare veil (auto L10): fan hits twice as hard, wider.
	var nightmare := _effect("nightmare_veil")
	var fan_radius := FAN_BATS_RADIUS * (1.0 + 0.5 * nightmare)
	var dmg := float(weapon.damage) * FAN_BATS_DAMAGE_MULT \
		* (1.0 + nightmare)
	_burst(_player.global_position + Vector3(0, 1.2, 0),
		Color(0.08, 0.05, 0.14), 64, 8.0)
	_ring(_player.global_position + Vector3(0, 1.0, 0),
		Color(0.35, 0.2, 0.6), fan_radius)
	for foe in _foe_candidates(_player):
		if foe.get("kind") in ["rat", "rabbit"]:
			continue
		if foe.global_position.distance_to(_player.global_position) < fan_radius:
			# No mode: fan damage is exactly 2x weapon, never
			# mode-counter scaled up or down by the foe's weapon.
			foe.health_node.take_hit({"damage": dmg, "kind": "slash",
				"team": "player", "from": _player,
				"chain": true, "fan_bats": true, "weapon": weapon})
func _enter_player_stealth() -> void:
	var was_stealthed := _player_stealthed()
	_phantom_veil = 9999.0
	_clear_aggro_on(_player)
	_apply_player_stealth_visual()
	if _skill_tree != null:
		_recompute_stats(false)
	if not was_stealthed:
		_fan_of_bats()
func _break_player_stealth() -> void:
	if _phantom_veil <= 0.0:
		return
	_phantom_veil = 0.0
	_apply_player_stealth_visual()
	if _skill_tree != null and _class_id == "phantom":
		_recompute_stats(false)
## Rival Lilith: fully hidden from the player (body, HP bar,
## weapon, blob shadow via visible, minimap, aim candidates).
## Timed veil (root hunt 2026-12-18): the old rival veil had
## NO duration and broke only on landed damage, so an enemy
## Phantom hunted invisible forever, re-stealthing every 30 s.
## Now 8 seconds max, then she is visible again; damage
## dealt or taken still breaks it early.
const RIVAL_STEALTH_SECONDS := 8.0
func _set_rival_stealth(rival: Node3D, on: bool) -> void:
	rival.set_meta("stealthed", on)
	rival.set_meta("stealth_left", RIVAL_STEALTH_SECONDS if on else 0.0)
	rival.visible = not on
	if on:
		_clear_aggro_on(rival)
func _break_rival_stealth(rival: Node3D) -> void:
	if bool(rival.get_meta("stealthed", false)):
		_set_rival_stealth(rival, false)
var _healer_grace := 0

const CLASSES := {
	"shield": {"title": "Atlas", "desc": "Unstoppable. +40 HP, armor, landing slam shockwave, instant-mines rock except Gold. Con: slow."},
	"archer": {"title": "Artemis", "desc": "Deadeye. Fast projectiles, +15% crit, instant-farms whole Grasses nodes, rope trap slows a chasing rival, entangling vines at level 5. Con: -20 HP, no jump."},
	"climber": {"title": "Zephyr", "desc": "Apex Predator. Only full climber. +20% speed, dash often, back +100%. Con: -25 HP. Unlock 240 shards in Normal."},
	"mage": {"title": "Merlin", "desc": "Conduit. Dash blinks 3x distance, +30% damage, autos 40% faster, instant-farms whole tree crops. Con: -30 HP. Unlock 180 shards."},
	"bomber": {"title": "Vulcan", "desc": "Demolitionist. Dash rocket-jumps, places turret/traps. Con: -35 HP. Unlock 150 shards."},
	"monk": {"title": "Wukong", "desc": "Fists of Fury: fists count as tool and weapon, one-shot regular trees and rocks, huge fist damage, mob farmer, roundhouse dash. Con: no ranged. Beat Nightmare + 800 shards."},
	"healer": {"title": "Vesta", "desc": "Sanctuary. Dash leaves a healing kill-zone, bandages 50% stronger, kills there build Grace, instant-farms whole Grasses nodes. Con: -25 HP, -20% weapon damage. Unlock 200 shards."},
	"starfall": {"title": "Hyperion", "desc": "Eclipse artillery. Stars fall on the toughest foe you face, blink 8m, +40% projectile. Con: -40 HP, -50% melee. Beat Nightmare + 1000 shards."},
	"phantom": {"title": "Lilith", "desc": "Veilwalker. Veil-cling wall climb. Dash stealth 20% slower, faded to you and invisible to foes until you deal or take damage, fan of black bats on entry for 2x weapon damage with double lifesteal, 30s cooldown, strike from the veil for double with full backstab and guaranteed crit, shadow step from stealth, back +150%. Con: -30 HP. Unlock 240 shards."},
}
## Rival roster by difficulty lives in rival_roster.gd:
## Normal Atlas/Artemis/Zephyr, Hard +Vulcan/Merlin,
## Hell +Vesta/Lilith, Nightmare +Wukong/Hyperion.
func _rival_roster() -> Array:
	return RivalRoster.roster_for(_meta.difficulty if _meta else 0)
func _fresh_rival_relics() -> Array:
	# Hard rivals start with 1 random relic, Hell 2, Nightmare
	# 3, Normal none (Micheal). Synergy aligned to archetype.
	var out: Array = []
	var pool: Array = []
	for relic in _relics:
		pool.append(relic.id)
	var start_count := RelicSynergy.rival_start_count(
		_meta.difficulty if _meta else 0)
	for i in _rival_roster().size():
		var owned: Array = []
		var rng := RandomNumberGenerator.new()
		rng.seed = RunConfig.derive_seed(run_seed, 0) + 90210 + i * 7919
		for n in start_count:
			var rest: Array = pool.filter(func(id: Variant) -> bool:
				return str(id) not in owned)
			var pick := RelicSynergy.draft_pick(rest, owned,
				_rival_archetype(i), rng)
			if pick != "":
				owned.append(pick)
		out.append(owned)
	return out
func _rival_archetype(i: int) -> String:
	var roster := _rival_roster()
	if i < 0 or i >= roster.size():
		return "grunt"
	return str(roster[i]["archetype"])
# Skill level gates for this game, keyed by skill id, never title:
# a rename must not silently drop a gate. Unlisted skills open at 1.
const SkillMatrix := preload("res://game/skill_matrix.gd")
const HeroLevelGates := preload("res://game/hero_level_gates.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const ClimbRules := preload("res://game/climb_rules.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const CritTable := preload("res://game/crit_table.gd")
const HealRules := preload("res://game/heal_rules.gd")
const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")
const LevelupBurst := preload("res://addons/anim/levelup_burst.gd")
const FrostCrystals := preload("res://addons/anim/frost_crystals.gd")
const PantheonIdentity := preload("res://addons/anim/pantheon_identity.gd")
const SummaryTimeline := preload("res://addons/anim/summary_timeline.gd")
const VfxPool := preload("res://addons/anim/vfx_pool.gd")
const ImpactFeedback := preload("res://addons/anim/impact_feedback.gd")
const WeaponRestrictions := preload("res://game/weapon_restrictions.gd")
const GambitOutcome := preload("res://game/gambit_outcome.gd")
const Gambit := preload("res://game/gambit.gd")

const PHASE_LIGHT := {
	"day": {"sun": 1.05, "sun_color": Color(1.0, 0.97, 0.9), "sun_rot": Vector3(-32, -30, 0),
		"bg": Color(0.35, 0.5, 0.68), "ambient": Color(0.45, 0.5, 0.6), "ambient_energy": 0.85},
	"dusk": {"sun": 0.55, "sun_color": Color(1.0, 0.62, 0.38), "sun_rot": Vector3(-22, -55, 0),
		"bg": Color(0.32, 0.2, 0.28), "ambient": Color(0.42, 0.32, 0.4), "ambient_energy": 0.7},
	"night": {"sun": 0.16, "sun_color": Color(0.55, 0.68, 1.0), "sun_rot": Vector3(-65, 40, 0),
		"bg": Color(0.03, 0.05, 0.12), "ambient": Color(0.22, 0.28, 0.45), "ambient_energy": 0.65},
	"eclipse": {"sun": 0.35, "sun_color": Color(0.85, 0.45, 0.55), "sun_rot": Vector3(-80, 0, 0),
		"bg": Color(0.10, 0.04, 0.10), "ambient": Color(0.35, 0.22, 0.32), "ambient_energy": 0.6},
}

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _touch:
		_touch.release_all()

func _ready() -> void:
	_parse_args()
	# Best tier by default: measured cold boot 6.5s, warm 2.4s on the
	# VM, against maximum at 30s cold. Maximum stays one arg away
	# (--texture-quality=maximum) and hot-loads behind the game.
	Textures.set_quality(_texture_quality)
	Textures.warm_async(["grass", "dirt", "sand", "snow", "stone",
		"cobble", "bark", "leaf", "cloth", "metal"])
	_ensure_input_actions()
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 48.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.light_angular_distance = 0.5
	add_child(_sun)
	_env = WorldEnvironment.new()
	_env.environment = Environment.new()
	_env.environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.5, 0.9)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.2, 0.25, 0.2)
	sky_mat.ground_horizon_color = Color(0.6, 0.7, 0.65)
	sky.sky_material = sky_mat
	_env.environment.sky = sky
	_env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.environment.fog_enabled = true
	_env.environment.fog_density = 0.005
	add_child(_env)
	_load_catalogs()
	_meta = Meta.new()
	_meta.load_meta()
	# Endless lock holds at launch too, whatever the save says.
	_endless = _meta.run_endless and _meta.endless_unlocked()
	if _meta.world_seed > 0:
		run_seed = _meta.world_seed
	_class_id = _meta.last_class
	_world = Node3D.new()
	_world.name = "World"
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	_player = Player.new()
	_player.name = "Player"
	_player.set_vessel(_meta.vessel_data)
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_player)
	_bag = Inventory.new()
	_bag.name = "Inventory"
	_bag.max_slots = 12
	_player.add_child(_bag)
	_abilities = load("res://data/abilities/player.tres").duplicate()
	_abilities.weapons.clear()
	_abilities.weapons.append(load("res://data/weapons/fists.tres"))
	_player.set("abilities", _abilities)
	_player_health = Health.new()
	_player_health.name = "Health"
	_player_health.max_health = 100.0
	_player_health.team = "player"
	_player.add_child(_player_health)
	_player_attacker = Attacker.new()
	_player_attacker.name = "Attacker"
	_player_attacker.position.y = 1.2
	_player_attacker.weapon = _abilities.weapons[0]
	_player.add_child(_player_attacker)
	# Player builds its own LimbAnim now (farm walk fix); reuse it.
	var anim: Node = _player.get_node_or_null("LimbAnim")
	if anim == null:
		anim = LimbAnim.new()
		anim.name = "LimbAnim"
		anim.show_held = true
		anim.body = _player
		for child in _player.get_children():
			if child is Node3D and child.has_node("Rig"):
				anim.rig = child.get_node("Rig")
		_player.add_child(anim)
	_player_attacker.attacked.connect(func(weapon: Resource) -> void: anim.play(weapon))
	_player.add_to_group("targets")
	_player.add_to_group("collectors")
	_player_health.damaged.connect(_on_player_damaged)
	_player_health.hit_attempted.connect(func(hit: Dictionary) -> void: _on_body_damaged(0.0, hit, _player))
	_player_health.died.connect(_on_player_died)
	_crafting = Crafting.new()
	add_child(_crafting)
	_skill_tree = SkillTree.new()
	add_child(_skill_tree)
	var skills: Array = []
	for path in ["vitality", "vitality2", "sharpness", "sharpness2", "swift",
			"swift2", "nimble", "bulwark", "deadly_eye", "deadly_eye2",
			"killer_blow", "offhand", "second_wind", "second_wind2",
			"track_ambush", "crossbow", "fan_of_knives", "thorns_poise",
			"ballistics", "roundhouse"]:
		skills.append(load("res://data/skills/%s.tres" % path))
	skills.append_array(_relics)
	_skill_tree.load_skills(skills)
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	var layer := _layer
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(16, 12)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_hud.add_theme_constant_override("shadow_offset_x", 2)
	_hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_hud)
	# Epic gem counter: drawn faceted diamond + count, left of
	# minimap, clear of pause. Never a text glyph.
	var gem_box := HBoxContainer.new()
	gem_box.anchor_left = 1.0
	gem_box.anchor_right = 1.0
	gem_box.offset_left = -330
	gem_box.offset_right = -178
	gem_box.offset_top = 14
	gem_box.offset_bottom = 58
	gem_box.alignment = BoxContainer.ALIGNMENT_END
	gem_box.add_theme_constant_override("separation", 4)
	layer.add_child(gem_box)
	_gem_box = gem_box
	gem_box.add_child(preload("res://game/gem_icon.gd").new())
	_gem_hud = Label.new()
	_gem_hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gem_hud.add_theme_font_size_override("font_size", 28)
	_gem_hud.add_theme_color_override("font_color", Color(0.85, 0.6, 1.0))
	_gem_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_gem_hud.add_theme_constant_override("shadow_offset_x", 2)
	_gem_hud.add_theme_constant_override("shadow_offset_y", 2)
	gem_box.add_child(_gem_hud)
	_minimap = preload("res://game/minimap.gd").new()
	_minimap.main = self
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.offset_left = -166
	_minimap.offset_right = -16
	_minimap.offset_top = 16
	_minimap.offset_bottom = 166
	layer.add_child(_minimap)
	# WoW unit frame: ornate backing plate, big ringed portrait,
	# HP extending right, XP sliver center-out, level badge centered.
	var unit_nodes: Array = []
	# Whole panel scaled 0.7 (Micheal: 30% smaller, still sexy).
	# Pivot at plate corner keeps top-left anchored; authored
	# coordinates/proportions unchanged inside.
	var unit_root := Control.new()
	unit_root.name = "unit_frame_root"
	unit_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.pivot_offset = Vector2(8, 38)
	unit_root.scale = Vector2(0.7, 0.7)
	layer.add_child(unit_root)
	var plate := Panel.new()
	plate.name = "unit_frame_plate"
	plate.position = Vector2(8, 38)
	plate.size = Vector2(472, 118)
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = Color(0.05, 0.04, 0.08, 0.88)
	plate_style.border_color = Color(0.85, 0.65, 0.25, 0.95)
	plate_style.set_border_width_all(3)
	plate_style.set_corner_radius_all(18)
	plate_style.shadow_color = Color(0, 0, 0, 0.65)
	plate_style.shadow_size = 8
	plate_style.shadow_offset = Vector2(0, 3)
	plate.add_theme_stylebox_override("panel", plate_style)
	unit_root.add_child(plate)
	unit_nodes.append(plate)
	var portrait_frame := Panel.new()
	portrait_frame.name = "portrait_frame"
	portrait_frame.position = Vector2(16, 46)
	portrait_frame.size = Vector2(102, 102)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.08, 0.06, 0.03, 0.98)
	frame_style.border_color = Color(0.95, 0.75, 0.3)
	frame_style.set_border_width_all(6)
	frame_style.set_corner_radius_all(51)
	frame_style.shadow_color = Color(0, 0, 0, 0.7)
	frame_style.shadow_size = 6
	portrait_frame.add_theme_stylebox_override("panel", frame_style)
	unit_root.add_child(portrait_frame)
	unit_nodes.append(portrait_frame)
	var portrait := TextureRect.new()
	portrait.name = "ClassPortrait"
	portrait.position = Vector2(23, 53)
	portrait.size = Vector2(88, 88)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	unit_root.add_child(portrait)
	unit_nodes.append(portrait)
	set_meta("portrait_node", portrait)
	var inner_ring := Panel.new()
	inner_ring.name = "portrait_inner_ring"
	inner_ring.position = Vector2(21, 51)
	inner_ring.size = Vector2(92, 92)
	inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0, 0, 0, 0)
	ring_style.border_color = Color(1.0, 0.85, 0.45, 0.9)
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(46)
	inner_ring.add_theme_stylebox_override("panel", ring_style)
	unit_root.add_child(inner_ring)
	unit_nodes.append(inner_ring)
	for rivet_pos in [Vector2(61, 42), Vector2(61, 144), Vector2(12, 93), Vector2(110, 93)]:
		var rivet := Panel.new()
		rivet.position = rivet_pos
		rivet.size = Vector2(12, 12)
		rivet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rivet_style := StyleBoxFlat.new()
		rivet_style.bg_color = Color(0.95, 0.75, 0.3)
		rivet_style.border_color = Color(0.35, 0.22, 0.05)
		rivet_style.set_border_width_all(2)
		rivet_style.set_corner_radius_all(6)
		rivet.add_theme_stylebox_override("panel", rivet_style)
		unit_root.add_child(rivet)
		unit_nodes.append(rivet)
	var class_label := Label.new()
	class_label.name = "unit_frame_class"
	class_label.position = Vector2(130, 42)
	class_label.size = Vector2(330, 24)
	class_label.add_theme_font_size_override("font_size", 20)
	class_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	class_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	class_label.add_theme_constant_override("shadow_offset_x", 2)
	class_label.add_theme_constant_override("shadow_offset_y", 2)
	class_label.text = "Atlas"
	unit_root.add_child(class_label)
	unit_nodes.append(class_label)
	set_meta("unit_frame_class", class_label)
	_hp_bar = ProgressBar.new()
	_hp_bar.position = Vector2(128, 66)
	_hp_bar.size = Vector2(336, 32)
	_hp_bar.min_value = 0
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	_hp_bar.show_percentage = false
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.82, 0.14, 0.18)
	hp_fill.border_color = Color(1.0, 0.45, 0.4, 0.55)
	hp_fill.set_border_width_all(1)
	hp_fill.set_corner_radius_all(7)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.07, 0.03, 0.05, 0.95)
	hp_bg.border_color = Color(0.85, 0.65, 0.25)
	hp_bg.set_border_width_all(2)
	hp_bg.set_corner_radius_all(7)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	unit_root.add_child(_hp_bar)
	# Bubble overlay (Micheal 2026-12-18): every shield on
	# the player, Hyperion flash included, grows from the
	# right edge of the HP bar toward the left, icy cyan
	# over the red, bright leading edge. Width is bubble /
	# max HP; the no-cap flash clamps full and brightens.
	var shield_overlay := Panel.new()
	shield_overlay.name = "shield_overlay"
	shield_overlay.position = Vector2(462, 68)
	shield_overlay.size = Vector2(0, 28)
	shield_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_overlay.visible = false
	var shield_style := StyleBoxFlat.new()
	shield_style.bg_color = Color(0.30, 0.80, 1.0, 0.55)
	shield_style.border_color = Color(0.75, 0.97, 1.0, 0.95)
	shield_style.set_border_width_all(2)
	shield_style.set_corner_radius_all(6)
	shield_style.shadow_color = Color(0.30, 0.80, 1.0, 0.55)
	shield_style.shadow_size = 5
	shield_overlay.add_theme_stylebox_override("panel", shield_style)
	unit_root.add_child(shield_overlay)
	set_meta("shield_overlay", shield_overlay)
	var shield_gloss := ColorRect.new()
	shield_gloss.name = "shield_overlay_gloss"
	shield_gloss.color = Color(1, 1, 1, 0.35)
	shield_gloss.position = Vector2(462, 70)
	shield_gloss.size = Vector2(0, 9)
	shield_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_gloss.visible = false
	unit_root.add_child(shield_gloss)
	set_meta("shield_overlay_gloss", shield_gloss)
	var hp_gloss := ColorRect.new()
	hp_gloss.name = "hp_gloss"
	hp_gloss.color = Color(1, 1, 1, 0.16)
	hp_gloss.position = Vector2(131, 68)
	hp_gloss.size = Vector2(330, 11)
	hp_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(hp_gloss)
	unit_nodes.append(hp_gloss)
	var hp_label := Label.new()
	hp_label.name = "hp_label"
	hp_label.position = Vector2(128, 68)
	hp_label.size = Vector2(336, 28)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 19)
	hp_label.add_theme_color_override("font_color", Color.WHITE)
	hp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	hp_label.add_theme_constant_override("shadow_offset_x", 2)
	hp_label.add_theme_constant_override("shadow_offset_y", 2)
	hp_label.text = "100 / 100"
	unit_root.add_child(hp_label)
	unit_nodes.append(hp_label)
	set_meta("hp_label", hp_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.position = Vector2(128, PLAYER_LEVEL_BADGE_CENTER.y - 5.0)
	_xp_bar.size = Vector2(336, 10)
	_xp_bar.min_value = 0
	_xp_bar.max_value = 20
	_xp_bar.value = 0
	_xp_bar.show_percentage = false
	# Theme font otherwise forces a 27px minimum height and
	# pulls this hidden bar off the badge center.
	_xp_bar.add_theme_font_size_override("font_size", 1)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0, 0, 0, 0)
	xp_fill.set_corner_radius_all(5)
	xp_fill.set_content_margin_all(0)
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	xp_bg.border_color = Color(0.85, 0.65, 0.25, 0.9)
	xp_bg.set_border_width_all(1)
	xp_bg.set_corner_radius_all(5)
	xp_bg.set_content_margin_all(0)
	_xp_bar.custom_minimum_size = Vector2(336, 10)
	_xp_bar.size = Vector2(336, 10)
	_xp_bar.add_theme_stylebox_override("background", xp_bg)
	_xp_bar.modulate = Color(1, 1, 1, 0)
	unit_root.add_child(_xp_bar)
	_xp_bar.size = Vector2(336, 10)
	var xp_track := Panel.new()
	xp_track.name = "xp_track"
	xp_track.position = Vector2(128, PLAYER_LEVEL_BADGE_CENTER.y - 5.0)
	xp_track.size = Vector2(336, 10)
	xp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	track_style.border_color = Color(0.85, 0.65, 0.25, 0.9)
	track_style.set_border_width_all(1)
	track_style.set_corner_radius_all(5)
	track_style.set_content_margin_all(0)
	xp_track.add_theme_stylebox_override("panel", track_style)
	unit_root.add_child(xp_track)
	unit_nodes.append(xp_track)
	var xp_center_fill := ColorRect.new()
	xp_center_fill.name = "xp_center_fill"
	xp_center_fill.color = Color(0.72, 0.38, 1.0)
	xp_center_fill.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x - PLAYER_LEVEL_BADGE_SIZE * 0.5, PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
	xp_center_fill.size = Vector2(0, 8)
	xp_center_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fill segments flank the level badge: a center segment
	# hid behind the badge and the first XP at level 4 read
	# zero while collecting (Micheal, Atlas level 4).
	unit_root.add_child(xp_center_fill)
	unit_nodes.append(xp_center_fill)
	set_meta("xp_center_fill", xp_center_fill)
	# Right twin: fill is two segments flanking the badge,
	# growing outward from it. One center segment hid behind
	# the badge; over the badge it buried the purple number.
	var xp_fill_r := ColorRect.new()
	xp_fill_r.name = "xp_center_fill_r"
	xp_fill_r.color = Color(0.72, 0.38, 1.0)
	xp_fill_r.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x + PLAYER_LEVEL_BADGE_SIZE * 0.5, PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
	xp_fill_r.size = Vector2(0, 8)
	xp_fill_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(xp_fill_r)
	unit_nodes.append(xp_fill_r)
	set_meta("xp_center_fill_r", xp_fill_r)
	var xp_tick := ColorRect.new()
	xp_tick.name = "xp_center_tick"
	xp_tick.color = Color(1.0, 0.9, 0.55)
	xp_tick.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x - 1.0, PLAYER_LEVEL_BADGE_CENTER.y - 7.0)
	xp_tick.size = Vector2(2, 14)
	xp_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(xp_tick)
	unit_nodes.append(xp_tick)
	# Gold circle (Micheal 2026-12-18): 50px, centered on
	# the XP bar at (296, 127), with equal 4px clearance to
	# the HP bar bottom and the panel bottom border.
	var level_badge := Panel.new()
	level_badge.name = "level_badge"
	level_badge.position = PLAYER_LEVEL_BADGE_CENTER - Vector2.ONE * PLAYER_LEVEL_BADGE_SIZE * 0.5
	level_badge.size = Vector2.ONE * PLAYER_LEVEL_BADGE_SIZE
	level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.07, 0.05, 0.12, 0.98)
	badge_style.border_color = Color(0.95, 0.75, 0.3)
	badge_style.set_border_width_all(4)
	badge_style.set_corner_radius_all(int(PLAYER_LEVEL_BADGE_SIZE * 0.5))
	badge_style.shadow_color = Color(0, 0, 0, 0.65)
	badge_style.shadow_size = 4
	level_badge.add_theme_stylebox_override("panel", badge_style)
	unit_root.add_child(level_badge)
	unit_nodes.append(level_badge)
	var xp_level_label := Label.new()
	xp_level_label.name = "xp_level_label"
	xp_level_label.position = level_badge.position
	xp_level_label.size = level_badge.size
	xp_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_level_label.add_theme_font_size_override("font_size", 26)
	xp_level_label.add_theme_color_override("font_color", Color(0.72, 0.35, 1.0))
	xp_level_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	xp_level_label.text = "1"
	unit_root.add_child(xp_level_label)
	unit_nodes.append(xp_level_label)
	set_meta("xp_level_label", xp_level_label)
	set_meta("unit_frame_nodes", unit_nodes)
	_dash_bar = ProgressBar.new()
	_dash_bar.position = Vector2(16, 194)
	_dash_bar.size = Vector2(160, 14)
	_dash_bar.min_value = 0
	_dash_bar.max_value = 1
	_dash_bar.value = 1
	_dash_bar.show_percentage = false
	# dash bar removed permanently
	_touch = TouchControls.new()
	_touch.name = "TouchControls"
	load("res://game/cooldown_config.gd").load_config().apply_to(_touch)
	layer.add_child(_touch)
	_touch.jump_pressed.connect(_on_jump)
	_touch.dash_pressed.connect(_on_dash)
	_touch.attack_pressed.connect(func() -> void:
		_aim.set_touch()
		_on_attack())
	_touch.craft_pressed.connect(_toggle_craft_panel)
	_touch.interact_pressed.connect(_toggle_use_panel)
	_touch.skill_pressed.connect(_toggle_skill_panel)
	_touch.look_dragged.connect(func(relative: Vector2, at: Vector2) -> void:
		# Paused menu: drags on the panel scroll it, drags outside
		# the panel look around. Never both.
		if _panel != null and _panel.visible and _panel.get_global_rect().has_point(at):
			return
		_cam_yaw -= relative.x * 0.0025
		_cam_pitch = clampf(_cam_pitch + relative.y * 0.0025, 0.08, 1.35))
	_touch.zoom_changed.connect(func(amount: float) -> void:
		_cam_dist = clampf(_cam_dist + amount, 6.0, 30.0))
	_settings_res = SettingsRes.new()
	_settings_res.load_settings()
	_settings_res.apply()
	_audio = AudioStreamPlayer.new()
	_audio.bus = "Music"
	add_child(_audio)
	if ResourceLoader.exists("res://assets/audio/SG_Acts.mp3"):
		_audio.stream = load("res://assets/audio/SG_Acts.mp3")
		# Act music starts at reveal, never on a load timer.
		_audio.finished.connect(func():
			if _revealed:
				get_tree().create_timer(5.0).timeout.connect(func():
					if _revealed: _audio.play()))
	_sound = AudioManager.new()
	var bank: Resource = SoundBank.new()
	bank.make_placeholders()
	bank.load_from_folder("res://data/sfx")
	_sound.bank = bank
	add_child(_sound)
	_build_panel(layer)
	_bindings_ui = ControlsPanel.new()
	_bindings_ui.name = "BindingsUI"
	_bindings_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(_bindings_ui)
	_bindings_ui.bind(_bindings, _pad)
	_bindings_ui.changed.connect(func() -> void: InputCompliance.apply_all(_bindings, _pad))
	_bindings_ui.closed.connect(func() -> void:
		InputCompliance.apply_all(_bindings, _pad)
		_open_settings_ui())
	# Pause Settings is the real SettingsUI via the toolkit:
	# volume/frame parity with title/hub, Back returns origin.
	var cd_row := CooldownSettingsRow.new()
	cd_row.changed.connect(func(cfg): cfg.save())
	_pause_toolkit.build_settings_ui(layer, _settings_res,
		func() -> void: _settings_res.apply(),
		_return_to_origin,
		func() -> void: _bindings_ui.open(),
		[cd_row,
		_pause_toolkit.label_button("TextureQuality",
			"Texture: %s" % _texture_quality, func() -> String:
				_texture_quality = "maximum" if _texture_quality == "ultra" else "ultra"
				Textures.set_quality(_texture_quality)
				return "Texture: %s" % _texture_quality),
		_pause_toolkit.label_button("DevMode",
			"Dev: %s" % ("ASCENDED" if _dev_full else ("GOD" if _dev_mode else "OFF")),
			func() -> String:
				_toggle_dev_mode()
				return "Dev: %s" % ("ASCENDED" if _dev_full else ("GOD" if _dev_mode else "OFF"))),
		_pause_toolkit.label_button("RandomSeed", "Random seed",
			func() -> String:
				_rng.randomize()
				run_seed = _rng.randi_range(0, 1073741823)
				return "Random seed")])
	_build_hotbar(layer)
	_pause_btn = Button.new()
	var pause_btn := _pause_btn
	pause_btn.text = "II"
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.offset_left = -90
	pause_btn.offset_right = -16
	pause_btn.offset_top = 176
	pause_btn.offset_bottom = 232
	pause_btn.pressed.connect(_toggle_pause_panel)
	layer.add_child(pause_btn)
	_countdown_label = Label.new()
	_countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	_countdown_label.position = Vector2(-100, -120)
	_countdown_label.size = Vector2(200, 200)
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_font_size_override("font_size", 160)
	_countdown_label.visible = false
	layer.add_child(_countdown_label)
	_build_loading_overlay(layer)
	if _class_id != "":
		# No full build here: the transition staged build is the
		# build. Building twice was pure load lag thrown away.
		_start_run(_class_id)
	else:
		build_act(act)
		_show_class_select()

func _load_catalogs() -> void:
	for id in ["wood", "ironwood", "heartwood", "stone", "iron_ore", "mithril", "gold_ore", "herb", "rope", "hide", "cloth", "bandage", "meat", "cooked_meat"]:
		_items[id] = load("res://data/items/%s.tres" % id)
	for id in ["wooden_sword", "axe", "pickaxe", "bow", "ironwood_bow", "sword", "bandage", "cooked_meat", "arc_staff", "greatsword", "repeater_crossbow", "stone_dagger", "iron_dagger", "mithril_double_daggers", "leather_gloves", "iron_knuckles", "mithril_knuckles", "firecracker", "bomb", "cluster_bomb", "wooden_staff", "heartwood_staff", "acolyte_staff", "ironwood_staff", "stone_chakram", "iron_chakram", "mithril_chakram", "rope", "cloth"]:
		_recipes.append(load("res://data/recipes/%s.tres" % id))
	for id in ["glass_cannon", "blood_pact", "feather_step", "stormcallers_crown", "orbiting_blades", "vampiric_swarm", "static_core", "auto_nova", "auto_volley", "auto_bigshot", "gravity_vortex", "blink_strike", "crit_explosion", "dash_nova", "proc_doubler", "tempest_heart", "cyclone_sigil", "stormglass_lens", "auto_mortar", "auto_mend", "auto_snare", "auto_lance", "dash_aegis", "dash_trail", "slipstream", "crimson_aegis", "bloodrush", "keen_edge", "crit_cascade", "deadeye_lens"]:
		_relics.append(load("res://data/relics/%s.tres" % id))

func _impact_scale() -> float:
	return float(PantheonIdentity.detail(_class_id).get("impact", 1.0))

func _pose(flag: String, duration: float = 0.45) -> void:
	_player.pose_flag = flag
	get_tree().create_timer(duration).timeout.connect(func() -> void:
		if _player.pose_flag == flag:
			_player.pose_flag = "")

func _hyperion_spin_flash() -> void:
	_player.facing_yaw += PI
	_burst(_player.global_position + Vector3(0, 1.0, 0),
		Color(1.0, 0.9, 0.4), 64, 10.0)
	_ring(_player.global_position + Vector3(0, 0.4, 0),
		Color(1.0, 0.9, 0.4), HYPERION_SPIN_RADIUS)
	_heal_player(_max_health * HYPERION_SPIN_HEAL_FRAC)
	_player_health.add_bubble_no_regen(_max_health * HYPERION_SPIN_BUBBLE_FRAC)
	for rival in _rivals:
		if not is_instance_valid(rival) or not rival.alive:
			continue
		if rival.global_position.distance_to(_player.global_position) \
				> HYPERION_SPIN_RADIUS:
			continue
		var disp := str(_rival_entry(rival.rival_name).get(
			"disposition", "enemy"))
		if disp in ["friend", "friendly"]: # heals friend only

			rival.health_node.health = minf(rival.health_node.max_health,
				rival.health_node.health + rival.health_node.max_health * HYPERION_SPIN_HEAL_FRAC)
			rival.health_node.add_bubble_no_regen(rival.health_node.max_health * HYPERION_SPIN_BUBBLE_FRAC)
		elif disp == "neutral":
			pass # flash never harms neutral or friend
		else:
			rival.set_meta("stun_left", HYPERION_SPIN_STUN)
			if rival.brain: rival.brain.enabled = false
	for creature in _creatures:
		if is_instance_valid(creature) and creature.alive \
				and creature.global_position.distance_to(
					_player.global_position) <= HYPERION_SPIN_RADIUS:
			creature.set_meta("stun_left", HYPERION_SPIN_STUN)
			if creature.brain: creature.brain.enabled = false

func _on_jump() -> void:
	if _class_id == "archer":
		# Artemis starts with no jump: the button is her trap
		# from level 1, rope then entangling vines at 5.
		_archer_trap()
		return
	if _level < CLASS_JUMP_LEVEL:
		# Normal jump for every class until the class jump
		# unlocks at level 5. No gate text.
		_player.press_jump()
		return
	if _class_id == "mage":
		_mage_frost_nova()
	elif _class_id == "bomber":
		_bomber_big_bomb()
	elif _class_id == "phantom":
		if float(get_meta("lilith_blink_cd", 0.0)) > Time.get_ticks_msec() / 1000.0:
			return
		set_meta("lilith_blink_cd", Time.get_ticks_msec() / 1000.0 + 45.0)
		var nearest: Node3D = null
		for foe in _foe_candidates(_player):
			if nearest == null or foe.global_position.distance_to(_player.global_position) < nearest.global_position.distance_to(_player.global_position):
				nearest = foe
		if nearest != null:
			# Shadow step: land behind the foe's facing, face the
			# foe, stealth stays up. Just a dagger swing after.
			var foe_fwd: Vector3 = nearest.get("facing") if nearest.get("facing") != null else Vector3(0, 0, -1)
			foe_fwd.y = 0.0
			if foe_fwd.length() < 0.01: foe_fwd = Vector3(0, 0, -1)
			foe_fwd = foe_fwd.normalized()
			_player.global_position = nearest.global_position - foe_fwd * 1.5 + Vector3(0, 0.5, 0)
			var to_foe: Vector3 = nearest.global_position - _player.global_position
			_player.facing_yaw = atan2(-to_foe.x, -to_foe.z)
			nearest.set_meta("stun_left", 3.0)
			set_meta("stab_boost_until", Time.get_ticks_msec() / 1000.0 + 2.0)
	elif _class_id == "starfall":
		# Level 5 Flash of Light is reactive on ONE press
		# (Micheal 2026-12-18): the old optional double-press
		# ate clicks as plain jumps. Flash fires immediately
		# with the jump when ready; on its 30s cooldown the
		# button is a plain jump so mobility never dies.
		# AOE 10m: heal 20% max HP and bubble 20% max HP
		# (no regen, no cap) for you and friend allies inside,
		# foes stunned 5s, neutral and friend never harmed.
		var now := Time.get_ticks_msec() / 1000.0
		if float(get_meta("hyperion_spin_cd", 0.0)) <= now:
			set_meta("hyperion_spin_cd", now + HYPERION_SPIN_CD)
			_player.spin_offset = TAU
			_hyperion_spin_flash()
		_player.press_jump()
	elif _class_id == "healer":
		# Luigi float: invulnerable until she lands.
		if _player.is_on_floor() or _player._air_jumps_left > 0:
			_player.start_luigi_float()
			_player_health.invulnerable = true
		_player.press_jump()
	else:
		if _class_id == "shield":
			if float(get_meta("leap_cd", 0.0)) > Time.get_ticks_msec() / 1000.0:
				return
			set_meta("leap_cd", Time.get_ticks_msec() / 1000.0 + 10.0)
			_player.press_heroic_leap()
		else:
			_monk_uppercut()
			_player.press_jump()

## Free ability, instant place, armed instantly (Micheal).
## Rope below level 5, entangling vines at 5. No tier purchase.
func _archer_trap() -> void:
	if _trap_cooldown > 0.0:
		return
	var vines := _level >= CLASS_JUMP_LEVEL
	_trap_cooldown = (VINES_COOLDOWN if vines else ROPE_TRAP_COOLDOWN) * (1.0 + _effect("trap_cooldown"))
	_pose("trap_place")
	_class_zones.append({"pos": _player.global_position,
		"left": TRAP_ARMED_TIME,
		"radius": VINES_TRIGGER_RADIUS if vines else ROPE_TRAP_TRIGGER_RADIUS,
		"kind": "vines_trap" if vines else "rope_trap",
		"owner": "player"})
	_ring(_player.global_position + Vector3(0, 0.2, 0),
		Color(0.35, 0.85, 0.35) if vines else Color(0.8, 0.6, 0.3),
		VINES_AOE_RADIUS if vines else ROPE_TRAP_TRIGGER_RADIUS)

func _mage_frost_nova() -> void:
	if float(get_meta("frost_nova_cd", 0.0)) > Time.get_ticks_msec() / 1000.0:
		return
	set_meta("frost_nova_cd", Time.get_ticks_msec() / 1000.0 + 20.0)
	_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.6, 0.9, 1.0), 4.0)
	_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0), 64, 8.0)
	var frost := FrostCrystals.new()
	add_child(frost)
	frost.erupt(_player.global_position)
	for foe in _foe_candidates(_player):
		if foe.global_position.distance_to(_player.global_position) < 4.0:
			foe.set_meta("slow_left", 3.0 + _effect("frost_freeze"))
			foe.set_meta("slow_amount", 1.0)
			frost.attach_feet(foe, 3.0 + _effect("frost_freeze"))
			foe.health_node.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true, "blast": true})

func _bomber_big_bomb() -> void:
	if float(get_meta("big_bomb_cd", 0.0)) > Time.get_ticks_msec() / 1000.0:
		return
	set_meta("big_bomb_cd", Time.get_ticks_msec() / 1000.0 + 24.0)
	_pose("bomb_drop")
	var pos := _player.global_position
	var bomb_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.7
	sphere.height = 1.4
	bomb_mesh.mesh = sphere
	bomb_mesh.material_override = Textures.material("metal", Color(0.08, 0.08, 0.12), 0.3)
	add_child(bomb_mesh)
	bomb_mesh.global_position = pos + Vector3(0, 0.7, 0)
	var fuse_label := Label3D.new()
	fuse_label.text = "5"
	fuse_label.font_size = 128
	fuse_label.modulate = Color(1.0, 0.85, 0.3)
	fuse_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(fuse_label)
	fuse_label.global_position = pos + Vector3(0, 2.2, 0)
	for i in range(5, 0, -1):
		get_tree().create_timer(5.0 - i).timeout.connect(func() -> void:
			if is_instance_valid(fuse_label): fuse_label.text = str(i))
	get_tree().create_timer(5.0).timeout.connect(func() -> void:
		if is_instance_valid(bomb_mesh): bomb_mesh.queue_free()
		if is_instance_valid(fuse_label): fuse_label.queue_free()
		var bomb_radius := 6.0 * (1.0 + _effect("big_bomb_radius"))
		_ring(pos + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.15), bomb_radius)
		_burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.5, 0.15), 80, 10.0)
		for foe in _foe_candidates(_player):
			var bomb_dist: float = foe.global_position.distance_to(pos)
			if bomb_dist < bomb_radius:
				foe.health_node.take_hit({"damage": lerpf(60.0, 15.0, bomb_dist / bomb_radius), "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true, "blast": true}))

func _on_dash() -> void:
	if _level < CLASS_DASH_LEVEL:
		# Normal dash for every class, 3s cooldown, until the
		# class dash unlocks at level 3. No gate text.
		if _player._dash_cooldown <= 0.0:
			_player.press_dash()
		return
	if _player._dash_cooldown > 0.0:
		return
	if _class_id == "climber" and not (_player.climbing or _player.is_on_wall()):
		return
	if _class_id in ["mage", "healer"]:
		# No travelling dash: blink / bubble heal in place.
		if not _player.consume_dash():
			return
	else:
		_player.press_dash()
	_class_dash_tech()
	if _class_id == "climber":
		get_tree().create_timer(0.6).timeout.connect(func() -> void: _pose("climber_slam", 0.5))
		# Grapple synergy: arrival stuns melee-range foes 5s,
		# setting up the drop slam. No word label.
		get_tree().create_timer(0.6).timeout.connect(_zephyr_grapple_stun)
	# Atlas class dash is shield bash: after dash travel it
	# damages and stuns 1s (Micheal: stun gone, restore).
	# Distinct from ground stomp pound, which fires ONLY
	# when heroic leap lands, never dash/other landing.
	if _class_id == "shield":
		get_tree().create_timer(0.18).timeout.connect(func() -> void:
			if _class_id == "shield": _shield_bash())
	if _class_id == "monk":
		# Flying serpent kick launch: AoE doubled, everyone
		# it starts on is slowed to half movement.
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < MONK_KICK_RADIUS:
				_apply_monk_kick_slow(foe)
				foe.health_node.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true})
		_ring(_player.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.7, 0.3), MONK_KICK_RADIUS)
		set_meta("monk_kick_from", _player.global_position)
		set_meta("monk_dash_landing", 0.45)
	if _effect("dash_nova") > 0.0:
		_suppress_relic_vfx = _player_stealthed()
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 7.5:
				foe.health_node.take_hit({"damage": 14.0, "kind": "blunt",
					"mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true})
		_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.5, 0.9, 1.0), 5.0)
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.5, 0.9, 1.0), 40, 7.0)
		_suppress_relic_vfx = false
	if _effect("blink_strike") > 0.0:
		var nearest: Node3D = null
		for foe in _foe_candidates(_player):
			if nearest == null or foe.global_position.distance_to(_player.global_position) < nearest.global_position.distance_to(_player.global_position):
				nearest = foe
		if nearest != null and nearest.global_position.distance_to(_player.global_position) < 16.0:
			var behind: Vector3 = nearest.global_position - Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw)) * 1.5
			_player.global_position = behind + Vector3(0, 0.5, 0)
		_abilities.crit_chance = 1.0
		set_meta("blink_crit_ready", true)

	if _effect("dash_aegis") > 0.0:
		_player_health.add_shield(12.0 * float(_relic_behavior()["stat_mult"]))
	if _effect("dash_trail") > 0.0:
		_suppress_relic_vfx = _player_stealthed()
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 6.0 * float(_relic_behavior()["radius_mult"]):
				foe.set_meta("slow_left", 2.0)
				foe.health_node.take_hit({"damage": 8.0, "kind": "slash", "mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true})
		_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.65, 0.5, 1.0), 4.0)
		_suppress_relic_vfx = false

## Terrain is the final boss; every class beats it different.
## Climber gradients, Archer glide, Monk/Climber air jumps already
## landed. Shield slams the landing, Mage dash blinks, Bomber dash
## rocket-jumps. Dash cooldown is the gate for all three.
func _class_dash_tech() -> void:
	if _class_id == "archer":
		_pose("disengage", 0.5)
		var forward := Vector3(-sin(_player.facing_yaw), 0, -cos(_player.facing_yaw))
		# Scatter volley (auto L5): disengage spread widens and
		# hits harder, a real volley not a label.
		var scatter := _effect("scatter_volley") > 0.0
		for foe in _foe_candidates(_player):
			var to_foe: Vector3 = foe.global_position - _player.global_position
			if to_foe.length() < (9.0 if scatter else 6.0) and forward.dot(to_foe.normalized()) > 0.2:
				foe.health_node.take_hit({"damage": 24.0 if scatter else 16.0, "kind": "pierce", "mode": "projectile", "team": "player", "from": _player, "chain": true})
				foe.set_meta("slow_left", 2.0)
		_ring(_player.global_position + forward * 3.0, Color(0.6, 1.0, 0.6), 3.0)
	elif _class_id == "healer":
		var heal_amt := _max_health * 0.20
		_heal_player(heal_amt)
		# Sanctuary Grace (auto L5): the hearth leaves a real
		# sanctuary zone (heals you, burns foes, kill Grace).
		if _effect("sanctuary_grace") > 0.0:
			_class_zones.append({"pos": _player.global_position,
				"left": 6.0, "radius": 4.5, "kind": "sanctuary"})
		_player_health.shield_max = maxf(_player_health.shield_max, 50.0)
		_player_health.shield = minf(50.0, maxf(_player_health.shield, 50.0))
		_ring(_player.global_position + Vector3(0, 0.3, 0), Color(0.4, 1.0, 0.55), 4.5)
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.55), 64, 7.0)
		# Team Synergy inherent: the hearth heals and bubbles
		# the friend too, and its knockback spares them.
		for rival in _rivals:
			if rival.alive and _is_player_friend(rival) \
					and rival.global_position.distance_to(
						_player.global_position) < 4.5:
				rival.health_node.health = minf(rival.max_health,
					rival.health + rival.max_health * 0.20)
				_synergy_shield(rival, TeamSynergy.VESTA_BUBBLE)
		for foe in _foe_candidates(_player):
			if _is_player_friend(foe):
				continue
			var to_foe: Vector3 = foe.global_position - _player.global_position
			if to_foe.length() < 4.5:
				foe.velocity += to_foe.normalized() * 12.0
	elif _class_id == "phantom":
		_enter_player_stealth()
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.35, 0.33, 0.4, 0.8), 80, 6.0) # smoke screen
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.65, 0.7, 1.0), 40, 5.0)
	elif _class_id in ["mage", "starfall"]:
		var from := _player.global_position
		var dir := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
		var blink_distance: float = 8.0 * (1.0 + _effect("blink_distance")) if _class_id == "starfall" else 14.0 * 0.18 * 3.0
		var dest: Vector3 = from + dir * blink_distance
		dest.x = clampf(dest.x, -MAP_BOUND, MAP_BOUND)
		dest.z = clampf(dest.z, -MAP_BOUND, MAP_BOUND)
		dest.y = _terrain.height_at(dest.x, dest.z) + 0.5 if _terrain else dest.y
		if _class_id == "starfall":
			for anchor in _structure_anchors:
				for step in range(1, 9):
					var sample: Vector3 = from.lerp(dest, float(step) / 8.0)
					if Vector2(sample.x, sample.z).distance_to(anchor) < 8.0:
						dest = from
						break
		_burst(from + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 36, 5.0)
		_player.global_position = dest
		_burst(dest + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 36, 5.0)
		_ring(dest + Vector3(0, 0.4, 0), Color(0.8, 0.6, 1.0), 2.5)
		if _class_id == "mage":
			_player_health.invulnerable = true
			get_tree().create_timer(1.5 + _effect("blink_phase")).timeout.connect(func() -> void: _player_health.invulnerable = false)
	elif _class_id == "bomber":
		_pose("rocket_tuck", 0.6)
		_player.velocity.y = 9.0
		_burst(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.2), 48, 7.0)
		_ring(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.2), 3.5)
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 3.0:
				foe.set_meta("slow_left", 5.0)
				foe.set_meta("slow_decay", true)
				foe.health_node.take_hit({"damage": 15.0, "kind": "blunt",
					"mode": "melee", "team": "player", "from": _player, "chain": true})
		set_meta("rocket_speed_until", Time.get_ticks_msec() / 1000.0 + 1.0)
		if _sound:
			_sound.play_at("explode", _player.global_position)

## Zephyr synergy (Micheal): double-jump landing 3x damage
## and 3x bleed, higher no-fall-damage drop 5x/5x. Bleed
## always scales weapon damage: 10% per stack, times mult.
## Grapple arrival stuns melee-range foes 5s. No word labels.
func _zephyr_bleed_dps(weapon: Resource, mult: float) -> float:
	return float(weapon.damage) * 0.10 * mult

func _zephyr_landing_mult(drop: float) -> float:
	# Landing slam x3 (auto L9) stacks on the base 3x/5x.
	return (5.0 if drop > 2.2 else 3.0) + _effect("landing_slam_bonus")

func _zephyr_landing_slam(drop: float) -> void:
	var mult := _zephyr_landing_mult(drop)
	var weapon: Resource = _best_weapon()
	var slam_dmg := float(weapon.damage) * mult
	_ring(_player.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.8, 0.4), 2.5)
	_burst(_player.global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 40, 6.0)
	for foe in _foe_candidates(_player):
		var foe_d: Vector3 = foe.global_position - _player.global_position
		foe_d.y = 0.0
		if foe_d.length() < 2.5:
			foe.health_node.take_hit({"damage": slam_dmg, "kind": "slash",
				"mode": "melee", "team": "player", "from": _player,
				"chain": true, "weapon": weapon, "bleed_mult": mult,
				"bleed_no_slow": true})
	_player.air_jump_used = false

func _zephyr_grapple_stun() -> void:
	# Grapple slam (auto L5): arrival also slams.
	if _effect("grapple_slam") > 0.0:
		_zephyr_landing_slam(0.0)
	_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.6, 0.9, 1.0), 2.5)
	for foe in _foe_candidates(_player):
		var foe_d: Vector3 = foe.global_position - _player.global_position
		foe_d.y = 0.0
		if foe_d.length() < 2.5:
			foe.set_meta("stun_left", 5.0)
			if foe.brain: foe.brain.enabled = false

## Atlas dash shield bash (level 3 class dash): 18 damage,
## stun 1s, radius 7.5. Distinct trigger from leap stomp.
func _shield_bash() -> void:
	_pose("shield_slam")
	_ring(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.4), 7.5)
	_burst(_player.global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 48, 6.0)
	for foe in _foe_candidates(_player):
		if _is_player_friend(foe):
			continue
		if foe.global_position.distance_to(_player.global_position) < 7.5:
			foe.health_node.take_hit({"damage": 18.0, "kind": "blunt",
				"mode": "melee", "team": "player", "from": _player, "chain": true})
			foe.set_meta("stun_left", 1.0 + _effect("slam_stun"))
			if foe.brain: foe.brain.enabled = false

## Atlas ground stomp pound: heroic leap landing ONLY.
func _shield_slam() -> void:
	_pose("shield_slam")
	_ring(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.4), 7.5)
	_burst(_player.global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 48, 6.0)
	_shake = maxf(_shake, 0.3)
	# Team Synergy inherent: leap onto the friend to give his
	# shield. Landing shields a friend inside the slam and
	# never damages them; foes still take the stomp.
	for rival in _rivals:
		if rival.alive and _is_player_friend(rival) \
				and rival.global_position.distance_to(
					_player.global_position) < 7.5:
			_synergy_shield(rival, TeamSynergy.ATLAS_SHIELD + _effect("bulwark_friend_bubble"))
	for foe in _foe_candidates(_player):
		if _is_player_friend(foe):
			continue
		if foe.global_position.distance_to(_player.global_position) < 7.5:
			foe.health_node.take_hit({"damage": 18.0, "kind": "blunt",
				"mode": "melee", "team": "player", "from": _player, "chain": true})
			foe.set_meta("stun_left", 1.0 + _effect("slam_stun"))
			if foe.brain: foe.brain.enabled = false


## Atlas landing thud (Micheal 2026-12-18): plain landing,
## not the heroic leap slam. Hefty body, tiny damage scaled
## between weapon damage and drop height: 10% of weapon
## damage per meter fallen, capped at bat roost height (5m).
## Normal jump is tiny; a roost-height drop is hefty. Enemies
## in the thud take one weapon slow stack. Friends spared.
const ATLAS_THUD_RADIUS := 3.0
const ATLAS_THUD_MIN_DROP := 0.5
func _atlas_thud_damage(drop: float, weapon_damage: float) -> float:
	return weapon_damage * 0.10 * clampf(
		drop, 0.0, Creature.BAT_ROOST_HEIGHT)

func _atlas_landing_thud(drop: float) -> void:
	if drop < ATLAS_THUD_MIN_DROP:
		return
	var weapon: Resource = _best_weapon()
	var damage := _atlas_thud_damage(drop,
		float(weapon.damage) if weapon != null else 3.0)
	_ring(_player.global_position + Vector3(0, 0.2, 0),
		Color(0.85, 0.65, 0.4), ATLAS_THUD_RADIUS)
	_burst(_player.global_position + Vector3(0, 0.3, 0),
		Color(0.85, 0.65, 0.4), 20, 4.0)
	_shake = maxf(_shake, 0.12)
	for foe in _foe_candidates(_player):
		if _is_player_friend(foe):
			continue
		if foe.global_position.distance_to(
				_player.global_position) < ATLAS_THUD_RADIUS:
			foe.health_node.take_hit({"damage": damage,
				"kind": "blunt", "mode": "melee", "team": "player",
				"from": _player, "chain": true, "weapon": weapon,
				"bleed_stacks": 1, "slow_stacks": 1,
				"bleed_mult": 0.0})

func _on_attack() -> void:
	_try_attack()

func _show_toast(text: String) -> void:
	_toast = text
	_toast_left = 2.5

func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			var value := arg.trim_prefix("--seed=")
			var parsed := RunConfig.parse_seed_code(value)
			run_seed = parsed if parsed >= 0 else absi(int(value))
		elif arg.begins_with("--texture-quality="):
			_texture_quality = arg.trim_prefix("--texture-quality=")
		elif arg.begins_with("--act="):
			act = clampi(int(arg.trim_prefix("--act=")) - 1, 0, RunConfig.ACTS.size() - 1)

## Input compliance (PC/phone/console): Hero Bindings (ESDF
## primary, WASD/arrows fallback where free) + GamepadLayout pad
## + mouse, mapped onto InputMap by game/input_compliance.gd.
## Rebind in Settings > Controls; applied live on close.
func _ensure_input_actions() -> void:
	_bindings = InputCompliance.load_bindings()
	_pad = InputCompliance.load_pad()
	InputCompliance.apply_all(_bindings, _pad)


## Between ALL acts: old world/transients die NOW, not queue_free
## beside the new act. Cached: player/rivals/skins/textures/meshes.
func _free_now(node: Variant) -> void:
	if node is Node and is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.free()

func _cleanup_between_acts() -> void:
	_nodes.clear()
	for child in _world.get_children().duplicate():
		_free_now(child)
	for creature in _creatures.duplicate():
		_free_now(creature)
	_creatures.clear()
	for trap in _traps.duplicate():
		_free_now(trap)
	_traps.clear()
	# Uncollected XP orbs credit on act cleanup, never deleted
	# unpaid: portal suck in flight was zeroed at transition.
	# Reset sets _started=false before build, so a new run
	# never inherits the old run's orbs.
	if _started and not _run_over:
		var orb_total := 0
		for entry in _xp_orbs:
			if entry is Dictionary: orb_total += int(entry.get("amount", 0))
		if orb_total > 0: _collect_xp(orb_total)
	for entry in _popups + _vfx:
		entry["left"] = 0.0
		if is_instance_valid(entry.get("node")):
			entry["node"].visible = false
	for arr in [_xp_orbs, _gem_drops, _pending_hits]:
		for entry in arr.duplicate():
			if entry is Dictionary:
				_free_now(entry.get("node"))
				_free_now(entry.get("tracer"))
		arr.clear()
	for orb in _orbitals.duplicate():
		_free_now(orb)
	_orbitals.clear()
	for disc in _blob_shadows.duplicate():
		_free_now(disc)
	_blob_shadows.clear()
	# Duplicate character bodies parented to main, not tracked.
	for child in get_children().duplicate():
		if child != _player and child not in _rivals and child not in _creatures and child.get_script() != null and (str(child.get_script().resource_path).ends_with("rival.gd") or str(child.get_script().resource_path).ends_with("creature.gd")):
			_free_now(child)
	# Projectiles/particles parented to main, not tracked in
	# arrays. Pooled burst/beam nodes are cached across acts:
	# freeing them left invalid pool entries, bursts died
	# after Act 2 and the pool array grew stale (Act 3 lag).
	var pooled: Array = []
	for entry in _burst_pool + _beam_pool:
		if is_instance_valid(entry.get("node")):
			pooled.append(entry["node"])
	for child in get_children().duplicate():
		if child in pooled:
			continue
		var path := ""
		if child.get_script() != null:
			path = str(child.get_script().resource_path)
		if path.ends_with("projectile.gd") or child is GPUParticles3D:
			_free_now(child)
	_burst_pool = _burst_pool.filter(func(e): return is_instance_valid(e.get("node")))
	_beam_pool = _beam_pool.filter(func(e): return is_instance_valid(e.get("node")))
	_nodes.clear()
	_structures.clear()
	_structure_anchors.clear()
	_class_zones.clear()
	_shrine_gem = null
	_shrine_rune_mat = null
	_shrine_column = null
	_nav_grid = null
	_terrain = null
	if _player:
		_player.velocity = Vector3.ZERO
		_player._dash_left = 0.0
		_player._lunge = Vector3.ZERO
	for rival in _rivals:
		rival.velocity = Vector3.ZERO
		rival.visible = false # cached body, hidden until placed
		if rival.brain:
			rival.brain._cached_foe = null
	for entry in _burst_pool + _beam_pool:
		if is_instance_valid(entry.get("node")): entry["node"].visible = false
		entry["left"] = 0.0
	Textures.release_stale()


## Full-screen loading cover: title art, no blank blue, no HUD,
## no minimap, no pop-in. Sits over everything until reveal.
func _build_loading_overlay(layer: CanvasLayer) -> void:
	# Own CanvasLayer at 100: nothing in the shared UI layer
	# (panel, title art, hotbar, touch) can ever cover the
	# loading artwork or the gold countdown (Micheal: gone).
	var top := CanvasLayer.new()
	top.name = "LoadingLayer"
	top.layer = 100
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(top)
	layer = top
	_loading_overlay = Control.new()
	_loading_overlay.name = "LoadingOverlay"
	_loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_loading_overlay.visible = false
	layer.add_child(_loading_overlay)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.09, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_overlay.add_child(bg)
	if ResourceLoader.exists("res://assets/title_art.png"):
		var art := TextureRect.new()
		art.texture = load("res://assets/title_art.png")
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_loading_overlay.add_child(art)
	_loading_timer_label = Label.new()
	_loading_timer_label.name = "LoadingTimer"
	# Dead center, 50% larger (64 -> 96): bottom-center buried
	# the gold number in the title-art logo where it vanished.
	_loading_timer_label.set_anchors_preset(Control.PRESET_CENTER)
	_loading_timer_label.offset_left = -220
	_loading_timer_label.offset_right = 220
	_loading_timer_label.offset_top = -60
	_loading_timer_label.offset_bottom = 60
	_loading_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_timer_label.add_theme_font_size_override("font_size", 96)
	_loading_timer_label.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	_loading_timer_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1, 0.95))
	_loading_timer_label.add_theme_constant_override("outline_size", 12)
	_loading_timer_label.add_theme_color_override("font_shadow_color", Color(0,0,0,0.9))
	_loading_timer_label.add_theme_constant_override("shadow_offset_x", 3)
	_loading_timer_label.add_theme_constant_override("shadow_offset_y", 3)
	_loading_timer_label.text = "5"
	_loading_overlay.add_child(_loading_timer_label)

func _start_act_music() -> void:
	if _act_music_started:
		return
	_act_music_started = true
	if _audio and _audio.stream and not _audio.playing:
		_audio.play()

## The reveal tick, one indivisible step: class HP lands (the
## 100 -> class change Micheal pinned), actors go live, loading
## cover and panel drop, scene/HUD/minimap show, act music
## starts, control is the player's from the next input read.
func _reveal_act() -> void:
	if _revealed:
		return
	_player.set_physics_process(true)
	if _pending_class_hp:
		_pending_class_hp = false
		_recompute_stats(true)
	if _terrain:
		for rival in _rivals:
			rival.global_position = _terrain.ground_position(rival.global_position.x, rival.global_position.z, 0.2)
			rival.velocity = Vector3.ZERO
			rival.collision_layer = 4
			rival.collision_mask = 1
			rival.process_mode = Node.PROCESS_MODE_PAUSABLE
			if rival.brain: rival.brain.enabled = true
		for creature in _creatures:
			creature.global_position = _terrain.ground_position(creature.global_position.x, creature.global_position.z, 5.0 if creature.kind == "bat" else 0.1)
			creature.velocity = Vector3.ZERO
			creature.collision_layer = 8
			creature.collision_mask = 1
			creature.process_mode = Node.PROCESS_MODE_PAUSABLE
			if creature.brain: creature.brain.enabled = creature.kind != "bat" or _bat_hunting(creature)
	_revealed = true
	if _loading_overlay: _loading_overlay.visible = false
	if _panel and _panel_id == "loading":
		_panel.visible = false
		_panel_id = ""
	if _countdown_label: _countdown_label.visible = false
	_update_phase(false, 0.0) # HP label reads class HP this tick
	_start_act_music()

## 5s act transition: cleanup, prepare, hotload map/actors/
## textures/skins/images, launch cleanup, all behind the loading
## cover. Timer on the artwork, no beep, no visible pop-in.
func _begin_act_transition(next_act: int) -> void:
	if _touch: _touch.release_all()
	_revealed = false
	_transition_stage = 0
	if _loading_overlay: _loading_overlay.visible = true
	if _loading_timer_label: _loading_timer_label.visible = true
	if _countdown_label: _countdown_label.visible = false
	_open_panel("Loading...", "loading")
	_pending_act = next_act
	_transition_left = 5.0
	_transition_stage = 0
	_transition_queue = ["setup", "terrain", "structures",
		"resources", "spires", "actors", "textures", "cleanup"]
	if _loading_timer_label: _loading_timer_label.text = "5"
	_player.move_input = Vector2.ZERO
	_player.velocity = Vector3.ZERO
	_cleanup_between_acts()
	for rival in _rivals:
		rival.velocity = Vector3.ZERO
		rival.collision_layer = 0
		rival.collision_mask = 0
		rival.process_mode = Node.PROCESS_MODE_DISABLED
		if rival.brain: rival.brain.enabled = false
	for creature in _creatures:
		creature.velocity = Vector3.ZERO
		creature.collision_layer = 0
		creature.collision_mask = 0
		creature.process_mode = Node.PROCESS_MODE_DISABLED
		if creature.brain: creature.brain.enabled = false
	Textures.warm_async(["grass", "dirt", "sand", "snow", "stone", "cobble", "bark", "leaf", "cloth", "metal"])

func _tick_act_transition(delta: float) -> bool:
	if _transition_stage < 0:
		return false
	_transition_left -= minf(delta, 1.0 / 30.0) # build hitch cannot eat countdown
	# One build step per frame; terrain rows run on a 10 ms
	# budget so the countdown label redraws between slices.
	if not _transition_queue.is_empty():
		var step_name: String = _transition_queue[0]
		match step_name:
			"setup":
				_defer_terrain_mesh = true
				build_act(_pending_act, 0)
				_defer_terrain_mesh = false
				_transition_queue.pop_front()
			"terrain":
				var deadline := Time.get_ticks_msec() + 10
				var done := false
				while not done and Time.get_ticks_msec() < deadline:
					done = _terrain.build_step(4)
				if done:
					_transition_queue.pop_front()
			"structures":
				build_act(_pending_act, 1)
				_transition_queue.pop_front()
			"resources":
				build_act(_pending_act, 2)
				_transition_queue.pop_front()
			"spires":
				build_act(_pending_act, 5)
				_transition_queue.pop_front()
			"actors":
				build_act(_pending_act, 3)
				for rival in _rivals:
					rival.velocity = Vector3.ZERO
					rival.collision_layer = 0
					rival.collision_mask = 0
					rival.process_mode = Node.PROCESS_MODE_DISABLED
					if rival.brain: rival.brain.enabled = false
				for creature in _creatures:
					creature.velocity = Vector3.ZERO
					creature.collision_layer = 0
					creature.collision_mask = 0
					creature.process_mode = Node.PROCESS_MODE_DISABLED
					if creature.brain: creature.brain.enabled = false
				_transition_queue.pop_front()
			"textures":
				build_act(_pending_act, 4)
				_transition_queue.pop_front()
			"cleanup":
				_cleanup_between_acts_transients_only()
				_transition_queue.pop_front()
	if _countdown_label:
		_countdown_label.visible = false
	if _loading_timer_label:
		_loading_timer_label.text = str(maxi(1, int(ceil(_transition_left))))
	_player.move_input = Vector2.ZERO
	_player.velocity = Vector3.ZERO
	# Reveal only when countdown finished AND build queue empty.
	# If build runs long, hold at 1 instead of skipping numbers
	# or revealing a half-built act.
	if _transition_left <= 0.0 and _transition_queue.is_empty():
		if _touch: _touch.release_all() # go: no held attack carries in
		_transition_stage = -1
		elapsed = 0.0
		_reveal_act()
	return true

func _cleanup_between_acts_transients_only() -> void:
	for entry in _popups + _vfx:
		entry["left"] = 0.0
		if is_instance_valid(entry.get("node")):
			entry["node"].visible = false
	for arr in [_pending_hits]:
		for entry in arr.duplicate():
			if entry is Dictionary:
				_free_now(entry.get("node"))
				_free_now(entry.get("tracer"))
		arr.clear()

## Build one act: terrain from the derived seed, spawn ring pads,
## shrine pad at center, rivals on their pads, seeded scatter.
func build_act(new_act: int, part: int = -1) -> void:
	if part > 0:
		_build_act_part(part)
		return
	act = clampi(new_act, 0, RunConfig.ACTS.size() - 1)
	_clear_act_buffs()
	elapsed = 0.0
	phase = ""
	_portal_open = false
	_act_cleared = false
	_champion_dead = false
	_rerolled = false
	_meta.best_act = maxi(_meta.best_act, act + 1)
	_meta.save_meta()
	_cleanup_between_acts()
	var info: Dictionary = RunConfig.ACTS[act]
	_build_info = info
	_biome = str(info["scaffold_biome"])
	var act_seed := RunConfig.derive_seed(run_seed, act)
	_build_seed = act_seed
	_terrain = Heightmap.new(act_seed, MAP_SIZE, str(info["scaffold_biome"]))
	# Chaos profile per act lives in the nemesis toolkit table:
	# five rows for five acts. The arena row was missing, so
	# build_act(4) indexed past the table and crashed Act 5.
	var profile: Array = NemesisToolkit.terrain_profile(act)
	_terrain.set_shaping(profile[0], profile[1], 4)
	var steep: float = profile[5]
	_terrain.set_features(profile[2], profile[3], profile[4], steep)
	# Generation gate: shipped country must cross corner to corner.
	# Wilder acts back steepness off until it does, deterministically.
	while steep > 1.0 and not _terrain.has_walkable_path(2.0):
		steep = maxf(1.0, steep - 0.15)
		_terrain.set_features(profile[2], profile[3], profile[4], steep)
	_spawns.clear()
	var spawn_count := RivalRoster.count_for(_meta.difficulty) + 1
	for i in spawn_count:
		var angle := TAU * float(i) / float(spawn_count)
		var at := Vector2(cos(angle), sin(angle)) * SPAWN_RING_RADIUS
		_spawns.append(at)
		_terrain.add_pad(at, 4.0, 6.0)
	var spawns := _spawns
	_terrain.add_pad(Vector2.ZERO, 6.0, 7.0)
	for i in 6:
		var sangle := TAU * float(i) / 6.0 + 0.4
		_terrain.add_pad(Vector2(cos(sangle), sin(sangle)) * 24.0, 9.0, 11.0)
	# Worn paths: shrine spokes to structures and spawns, baked
	# into terrain vertex colours. Navigation aid, zero meshes.
	var path_color: Color = {"meadow": Color(0.5, 0.42, 0.3),
		"forest": Color(0.42, 0.34, 0.24), "desert": Color(0.68, 0.52, 0.34),
		"snow": Color(0.62, 0.68, 0.78)}.get(_biome, Color(0.5, 0.42, 0.3))
	for i in 6:
		var sangle2 := TAU * float(i) / 6.0 + 0.4
		_terrain.add_path(Vector2.ZERO,
			Vector2(cos(sangle2), sin(sangle2)) * 24.0, 1.9, path_color)
	for at in spawns:
		_terrain.add_path(Vector2.ZERO, at, 1.5, path_color)
	Textures.warm_async(["grass", "dirt", "sand", "snow", "stone", "cobble", "bark", "leaf", "cloth", "metal"])
	if _defer_terrain_mesh:
		_terrain.build_begin(_world, _ground_material(str(info["scaffold_biome"])))
	else:
		_terrain.build(_world, _ground_material(str(info["scaffold_biome"])))
	_build_shrine()
	_build_edge_smoke()
	if part == 0:
		return
	_build_act_part(1)
	_build_act_part(2)
	_build_act_part(5)
	_build_act_part(3)
	_build_act_part(4)

## Soft round puff sprite, Hero gym verbatim: radial falloff
## alpha, so edge smoke quads read as smoke, not squares.
func _puff_texture() -> ImageTexture:
	if _puff_tex != null:
		return _puff_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 32, y - 32).length() / 32.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex

## Edge smoke: particle streams rising from the square map
## edges (Hero gym), boundary reads as smoke not a wall.
## Parented to _world so act cleanup frees them with the
## terrain; rebuilt every act, never duplicated.
func _build_edge_smoke() -> void:
	_edge_smoke.clear()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color = Color(0.6, 0.65, 0.75, 0.34)
	qmat.albedo_texture = _puff_texture()
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = qmat
	for side in 4:
		var particles := GPUParticles3D.new()
		particles.name = "EdgeSmoke%d" % side
		particles.amount = EDGE_SMOKE_AMOUNT
		particles.lifetime = 3.2
		particles.preprocess = 3.2
		particles.local_coords = true
		particles.visibility_aabb = AABB(
			Vector3(-65, -2, -65), Vector3(130, 14, 130))
		particles.visibility_range_end = EDGE_SMOKE_RANGE
		particles.visibility_range_end_margin = 8.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(60.0, 0.3, 0.6) \
			if side % 2 == 0 else Vector3(0.6, 0.3, 60.0)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 12.0
		pm.initial_velocity_min = 0.9
		pm.initial_velocity_max = 1.5
		pm.gravity = Vector3.ZERO
		pm.scale_min = 1.4
		pm.scale_max = 2.6
		pm.color = Color(0.6, 0.65, 0.75, 0.34)
		particles.process_material = pm
		particles.draw_pass_1 = quad
		particles.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particles.position = [Vector3(0, 0.4, -60.5),
			Vector3(60.5, 0.4, 0), Vector3(0, 0.4, 60.5),
			Vector3(-60.5, 0.4, 0)][side]
		_world.add_child(particles)
		_edge_smoke.append(particles)

func _build_act_part(part: int) -> void:
	var info: Dictionary = _build_info
	var act_seed := _build_seed
	match part:
		1: # structures
			_build_structures(act_seed, str(info["scaffold_biome"]))
			_nav_grid = preload("res://addons/nav/nav_grid.gd").new()
			_nav_grid.bounds = Rect2(-57, -57, 114, 114)
			_nav_grid.cell = 2.0
			_nav_grid.height_func = _terrain.height_at
			_nav_grid.slope_func = _terrain.slope_at
			_nav_grid.max_slope = 0.90
		2: # resources (scatter alone was the longest
			# transition freeze, ~330 ms measured; spires and
			# the ground overlay get their own frame)
			_scatter(act_seed)
		5: # spires + ground overlay
			_spires(act_seed)
			_world.add_child(WorldDetail.ground_overlay(_terrain, _biome, act_seed))
		3: # actors
			_spawn_creatures(act_seed)
			_player.global_position = _terrain.ground_position(_spawns[0].x, _spawns[0].y, 0.2)
			_player.velocity = Vector3.ZERO
			_cam_yaw = atan2(_spawns[0].x, _spawns[0].y)
			_place_rivals(_spawns)
			_update_phase(true)
		4: # textures, then skins/images
			Textures.warm_async(["grass", "dirt", "sand", "snow", "stone", "cobble", "bark", "leaf", "cloth", "metal"])
			Textures.release_stale()
			Textures.poll_async()
			_apply_render_culling()

## Lag profile (Act 1, Micheal frames low by death): node count
## was stable (~3,720 -> 3,760 in 3 min) but 2,591 visible
## MeshInstance3D drew every frame, creatures 40+ meshes each,
## no distance culling anywhere. Small world trim stops drawing
## past 42m, medium past 65m, actor rigs past 52m. Big
## structures/terrain keep full range. Fog already eats detail
## well before these ranges.
func _cull_range(node: Node, range_end: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.visibility_range_end = range_end
		gi.visibility_range_end_margin = 8.0
	if node is Label3D:
		(node as Label3D).visibility_range_end = range_end
	for child in node.get_children():
		_cull_range(child, range_end)

func _apply_render_culling() -> void:
	var stack: Array = [_world]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh == null:
				continue
			var size: Vector3 = mi.mesh.get_aabb().size * mi.scale.abs()
			var biggest := maxf(size.x, maxf(size.y, size.z))
			if biggest < 1.5:
				mi.visibility_range_end = 32.0
				mi.visibility_range_end_margin = 8.0
			elif biggest < 4.0:
				mi.visibility_range_end = 50.0
				mi.visibility_range_end_margin = 8.0
	for body in _rivals + _creatures:
		if is_instance_valid(body):
			_cull_range(body, 44.0)

## CPU LOD on the 250ms bucket: far actors stop posing rigs and
## polling labels, brains think slower. Physics/combat unchanged.
func _lod_tick() -> void:
	if _player == null:
		return
	for body in _rivals + _creatures:
		if not is_instance_valid(body):
			continue
		var near: bool = body.global_position.distance_squared_to(
			_player.global_position) < 38.0 * 38.0
		body.set_process(near)
		var anim := _body_anim(body)
		if anim != null:
			anim.set_process(near)
		if body.get("brain") != null:
			body.brain.think_interval = 0.1 if near else 0.5

## Toolbox structures on flattened pads, six per act, picked by
## seeded biome weights (Platform.BIOMES) so the same seed rebuilds
## the same act and desert/snow acts grow their signature kinds
## (pyramid, igloo, treehouse, graveyard). Context kinds that need
## water or a crossing are rerolled. Climbable walls join the
## climbable group for motor and Brain.
func _build_structures(act_seed: int, biome: String) -> void:
	_structures.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed ^ 0x57A7
	var data := {"seed": act_seed, "size": MAP_SIZE, "ramps": [],
		"platforms": [], "cover": [], "walls": [], "clusters": [],
		"biome": biome, "biomes": {0: biome, 1: biome, 2: biome, 3: biome},
		"placed_kinds": [], "no_ground": true}
	Platform.set_quality(_texture_quality)
	_structure_anchors.clear()
	for i in 6:
		var angle := TAU * float(i) / 6.0 + 0.4
		var at := Vector2(cos(angle), sin(angle)) * 24.0
		_structure_anchors.append(at)
		var kind := "hut"
		for attempt in 12:
			kind = Platform._pick(rng, biome, data)
			if kind not in STRUCTURE_EXCLUDE:
				break
		if kind in STRUCTURE_EXCLUDE:
			kind = "hut"
		Platform.structure(kind, rng, data, at,
			angle + PI + rng.randf_range(-0.35, 0.35))
	_structures = data["placed_kinds"].duplicate()
	var built: Dictionary = Platform.build(_world, data, _terrain)
	# no_ground makes Platform.build return before its scatter pass,
	# so run the biome scatter here: tufts/stones/flowers rooted at
	# sampled terrain height, clear of structures. Anchor shift
	# below must never touch this root.
	var scatter_root := Node3D.new()
	scatter_root.name = "ProcScatter"
	var stale_scatter := _world.get_node_or_null("ProcScatter")
	if stale_scatter:
		# Queue-freed sibling would mangle the new root's name.
		_world.remove_child(stale_scatter)
		stale_scatter.free()
	_world.add_child(scatter_root)
	Platform._scatter(scatter_root, data, _terrain)
	for key in built:
		for node in built[key]:
			if key in ["ground"]:
				node.queue_free()
			elif key in ["scatter"]:
				# Scatter roots at sampled terrain height already;
				# the anchor shift below would float/sink the whole
				# scatter sheet by one pad's height. Leave it.
				pass
			elif node is Node3D:
				var anchor: Vector2 = _structure_anchors[0]
				var best := 1e9
				for a in _structure_anchors:
					var d := Vector2(node.position.x, node.position.z).distance_to(a)
					if d < best:
						best = d
						anchor = a
				node.position.y += _terrain.height_at(anchor.x, anchor.y) - 0.15

func _build_shrine() -> void:
	# Stale queue-freed shrine nodes would mangle new names.
	for child in _world.get_children():
		if str(child.name).begins_with("Shrine"):
			_world.remove_child(child)
			child.free()
	# Landmark: altar + gem, standing-stone ring, rune ring that
	# wakes when the portal opens, light column at portal/eclipse,
	# two braziers. Readable from anywhere on the map.
	var tint: Dictionary = BIOME_TINTS.get(_biome, BIOME_TINTS["meadow"])
	var altar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 1.0, 2.4)
	altar.mesh = box
	altar.position = _terrain.ground_position(0, 0, 0.5)
	altar.material_override = Textures.material("cobble", Color(0.62, 0.58, 0.72), 0.8)
	_world.add_child(altar)
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.7, 1.4, 0.7)
	gem.mesh = prism
	gem.position = _terrain.ground_position(0, 0, 2.2)
	gem.rotation_degrees = Vector3(0, 45, 180)
	gem.material_override = Textures.material("metal", Color(0.85, 0.35, 0.68), 1.2)
	gem.name = "ShrineGem"
	_shrine_gem = gem
	_world.add_child(gem)
	var rng := RandomNumberGenerator.new()
	rng.seed = RunConfig.derive_seed(run_seed, act) ^ 0x5A17
	for i in 6:
		var angle := TAU * float(i) / 6.0 + 0.26
		var at := Vector2(cos(angle), sin(angle)) * 5.2
		var stone := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		var h := rng.randf_range(2.2, 3.4)
		sbox.size = Vector3(0.8, h, 0.55)
		stone.mesh = sbox
		stone.position = _terrain.ground_position(at.x, at.y, h * 0.42)
		stone.rotation_degrees = Vector3(rng.randf_range(-6, 6),
			-rad_to_deg(angle), rng.randf_range(-6, 6))
		stone.material_override = Textures.material("stone", tint["spire"], 0.6)
		stone.name = "ShrineStone%d" % i
		_world.add_child(stone)
	var rune := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.1
	torus.outer_radius = 3.45
	rune.mesh = torus
	rune.position = _terrain.ground_position(0, 0, 0.08)
	_shrine_rune_mat = StandardMaterial3D.new()
	_shrine_rune_mat.albedo_color = Color(0.85, 0.35, 0.68, 0.35)
	_shrine_rune_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shrine_rune_mat.emission_enabled = true
	_shrine_rune_mat.emission = Color(0.85, 0.35, 0.68)
	_shrine_rune_mat.emission_energy_multiplier = 0.4
	_shrine_rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune.material_override = _shrine_rune_mat
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rune.name = "ShrineRune"
	_world.add_child(rune)
	var column := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.1
	cyl.bottom_radius = 1.7
	cyl.height = 26.0
	column.mesh = cyl
	column.position = _terrain.ground_position(0, 0, 13.0)
	var col_mat := StandardMaterial3D.new()
	col_mat.albedo_color = Color(0.9, 0.45, 0.75, 0.16)
	col_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	col_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	col_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	column.material_override = col_mat
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	column.visible = false
	column.name = "ShrineColumn"
	_shrine_column = column
	_world.add_child(column)
	for side in [-1.0, 1.0]:
		var bowl := MeshInstance3D.new()
		var bsphere := SphereMesh.new()
		bsphere.radius = 0.42
		bsphere.height = 0.5
		bowl.mesh = bsphere
		bowl.position = _terrain.ground_position(side * 2.6, 2.6, 1.0)
		bowl.material_override = Textures.material("metal", Color(0.35, 0.3, 0.32), 0.9)
		_world.add_child(bowl)
		var post := MeshInstance3D.new()
		var pcyl := CylinderMesh.new()
		pcyl.top_radius = 0.09
		pcyl.bottom_radius = 0.12
		pcyl.height = 1.0
		post.mesh = pcyl
		post.position = _terrain.ground_position(side * 2.6, 2.6, 0.5)
		post.material_override = Textures.material("stone", tint["rock"], 0.8)
		_world.add_child(post)
		var flame := MeshInstance3D.new()
		var fcone := CylinderMesh.new()
		fcone.top_radius = 0.03
		fcone.bottom_radius = 0.26
		fcone.height = 0.65
		flame.mesh = fcone
		flame.position = _terrain.ground_position(side * 2.6, 2.6, 1.45)
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.55, 0.2)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.5, 0.15)
		fmat.emission_energy_multiplier = 2.2
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.material_override = fmat
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(flame)

func _place_rivals(spawns: Array[Vector2]) -> void:
	var roster := _rival_roster()
	# Bodies are cached across acts, but the roster is the
	# difficulty: a size or archetype mismatch means the tier
	# changed since these bodies were built, rebuild them.
	var stale := _rivals.size() != roster.size()
	if not stale:
		for i in roster.size():
			if str(_rivals[i].get_meta("archetype", "")) \
					!= str(roster[i]["archetype"]):
				stale = true
				break
	if stale:
		for rival in _rivals:
			if is_instance_valid(rival):
				remove_child(rival)
				rival.queue_free()
		_rivals.clear()
		_rival_relics = _fresh_rival_relics()
	if _rivals.is_empty():
		for i in roster.size():
			var entry: Dictionary = roster[i]
			var rival: Node3D = Rival.new()
			rival.name = "Rival%d" % (i + 1)
			rival.setup(str(entry["name"]),
				Color.from_hsv(float(i + 1) / 10.0, 0.65, 0.95),
				str(entry["archetype"]), i)
			# Inherent starting weapons, player parity: Artemis
			# stone dagger in hand, Hyperion iron chakram.
			var start_weapon: String = str({"archer": "stone_dagger",
				"starfall": "iron_chakram"}.get(
				str(entry["archetype"]), ""))
			if start_weapon != "":
				rival.abilities.weapons.clear()
				rival.abilities.weapons.append(load(
					"res://data/weapons/%s.tres" % start_weapon))
				rival.attacker.weapon = rival.abilities.weapons[0]
			rival.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(rival)
			rival.health_node.died.connect(_on_rival_died.bind(rival))
			rival.health_node.damaged.connect(_on_body_damaged.bind(rival))
			_rivals.append(rival)
	if _rival_relics.size() != roster.size():
		_rival_relics = _fresh_rival_relics()
	for i in _rivals.size():
		if int(_rivals[i].get_meta("level_run", -1)) != _run_serial:
			_rivals[i].set_meta("level_run", _run_serial)
			_rivals[i].set_meta("level", _start_level())
			_rivals[i].set_meta("xp", 0.0)
		_wire_brain(_rivals[i])
		_apply_rival_mobility(_rivals[i], _rival_archetype(i),
			int(_rivals[i].get_meta("level", 1)))
		# Acts 2, 3, 4: every rival gets the same supply cache
		# the player can buy, whether the player bought it or
		# not. Once per act per run, rebuilds never re-grant.
		# The nemesis arena is a duel, not a farm act: no cache.
		if act >= 1 and act < 4:
			var cache_key := "%d:%d:%d" % [_run_serial, _endless_loop, act]
			if str(_rivals[i].get_meta("supply_cache_act", "")) != cache_key:
				_rivals[i].set_meta("supply_cache_act", cache_key)
				_grant_supply_cache(_rivals[i].bag)
		var at := spawns[i + 1]
		_rivals[i].respawn(_terrain.ground_position(at.x, at.y, 0.1))
		_rivals[i].scale = Vector3.ONE
		# Arena marks never carry across acts or runs: team and
		# identity reset here, _face_nemesis re-marks the duel.
		_rivals[i].health_node.team = "rival"
		_rivals[i].set_meta("nemesis_body", false)
		_rivals[i].set_meta("nemesis_ally", false)
		_rivals[i].set_meta("apex_champion", false)
		if act < 3 or act >= 4:
			_rivals[i].rival_name = str(roster[i]["name"])
			_rivals[i].max_health = float(roster[i]["hp"]) \
				* Meta.enemy_hp_mult(_meta.difficulty)
			_rivals[i].health = _rivals[i].max_health
			_apply_rival_relics(i, float(roster[i]["hp"]))
			_rivals[i].refresh_label()
	if act == 3 and not _rivals.is_empty():
		var champ: Node3D = _rivals[0]
		champ.set_meta("apex_champion", true)
		champ.rival_name = "Apex Champion"
		champ.max_health = 280.0 * Meta.enemy_hp_mult(_meta.difficulty)
		champ.health = champ.max_health
		_apply_rival_relics(0, 280.0)
		champ.max_health = maxf(champ.max_health, 280.0 * Meta.enemy_hp_mult(_meta.difficulty))
		champ.health = champ.max_health
		champ.scale = Vector3.ONE * 1.35
		if not _has_title(champ.abilities, "Sword"):
			champ.abilities.weapons.append(load("res://data/weapons/sword.tres"))
		champ.refresh_label()

func _relics_by_id() -> Dictionary:
	var out := {}
	for relic in _relics:
		out[relic.id] = relic
	return out

## A rival's drafted relics, applied to the body: HP from base plus
## relic and synergy effects, damage scale from difficulty plus
## relic damage, Brain dash/kite from tag bias. Health fraction is
## preserved so reapplying never heals or wounds by itself.
func _apply_rival_relics(i: int, base_hp: float) -> void:
	if i < 0 or i >= _rivals.size():
		return
	if _rival_relics.size() != _rivals.size():
		_rival_relics = _fresh_rival_relics()
	var rival: Node3D = _rivals[i]
	var owned: Array = _rival_relics[i]
	var totals := RelicSynergy.effect_totals(_relics_by_id(), owned)
	# Rival auto-level parity: same table, same totals, folded
	# into HP/damage/speed/crit so a level 5 rival is not a
	# level 1 body with a badge. Plus the +10 HP per level the
	# tick already granted, kept through act rebuilds here.
	var arch := _rival_archetype(i)
	var rlevel := int(rival.get_meta("level", 1))
	var auto := AutoLevels.totals(arch, rlevel)
	for key in auto:
		totals[key] = float(totals.get(key, 0.0)) + float(auto[key])
	totals["max_health"] = float(totals.get("max_health", 0.0)) \
		+ 10.0 * float(maxi(rlevel - 1, 0))
	var frac := 1.0
	if rival.health_node.max_health > 0.0:
		frac = clampf(rival.health_node.health
			/ rival.health_node.max_health, 0.0, 1.0)
	var hp := base_hp * Meta.enemy_hp_mult(_meta.difficulty)
	hp *= 1.0 + float(totals.get("max_health_pct", 0.0))
	hp += float(totals.get("max_health", 0.0))
	rival.health_node.max_health = maxf(10.0, hp)
	rival.health_node.health = rival.health_node.max_health * frac
	rival.attacker.damage_scale = Meta.enemy_damage_mult(_meta.difficulty) \
		+ float(totals.get("damage", 0.0))
	rival.speed_scale = 1.0 + float(totals.get("move_speed", 0.0))
	rival.set_meta("relic_move_speed",
		float(totals.get("move_speed", 0.0))
		- float(auto.get("move_speed", 0.0)))
	rival.set_meta("auto_move_speed",
		float(auto.get("move_speed", 0.0)))
	if rival.abilities:
		rival.abilities.crit_chance = float(
			CritTable.row("rival", arch)["chance"]) \
			+ float(totals.get("crit_chance", 0.0))
	var bias := RelicSynergy.brain_bias(owned)
	rival.brain.dash_bonus = float(bias["dash_bonus"])
	rival.brain.kite_scale = float(bias["kite_scale"])

func _scatter(act_seed: int) -> void:
	_nodes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed + 999
	var placed := 0
	var tries := 0
	while placed < 110 and tries < 3000:
		tries += 1
		var x := rng.randf_range(-54.0, 54.0)
		var z := rng.randf_range(-54.0, 54.0)
		if Vector2(x, z).length() < 9.0:
			continue
		var in_structure := false
		for a in _structure_anchors:
			if Vector2(x, z).distance_to(a) < 8.0:
				in_structure = true
		if in_structure:
			continue
		if not _terrain.placeable(x, z):
			continue
		var roll := rng.randf()
		var kind := "tree"
		# Act1 iron halved again (Micheal 2026-12-16 too much):
		# band width 2% of 110 nodes, about 2 iron in Act1.
		var gold_chance: float = MatchLoops.gold_chance(act, _meta.difficulty)
		var iron_chance: float = MatchLoops.iron_chance(act)
		if roll < gold_chance:
			kind = "gold"
		elif roll < gold_chance + iron_chance:
			kind = "iron"
		elif roll < gold_chance + iron_chance + MatchLoops.rock_chance(act):
			kind = "rock"
		elif roll < gold_chance + iron_chance + MatchLoops.rock_chance(act) + MatchLoops.herb_chance(act):
			kind = "herb"
		var node := _make_node(kind, x, z, rng)
		if kind in ["tree", "iron", "rock", "herb"]:
			var tier := MatchLoops.roll_tier(act, rng.randf())
			if tier > 1:
				node.set_meta("tier", tier)
				node.item = _items[MatchLoops.tier_item(kind, tier)]
				if kind == "tree" and tier >= 2:
					# Ironwood rust-red, heartwood pale gold.
					node.set_meta("ironwood" if tier == 2 else "heartwood", true)
					for child in node.get_children():
						if child is MeshInstance3D and child.position.y > 2.0:
							child.material_override = Textures.material(
								"leaf", Color(0.62, 0.25, 0.16) if tier == 2
								else Color(0.95, 0.75, 0.35), 0.9)
				if tier >= 3 and kind in ["iron", "rock"]:
					node.set_meta("mithril", true)
					_apply_mithril_visual(node)
				_apply_tier_scale(node, tier)
				node.health_node.max_health *= tier
				node.health_node.health = node.health_node.max_health
		_nodes.append(node)
		placed += 1
	# Gold floor halved with the spawn chance (Micheal): the
	# guaranteed node is now a seeded 50% floor roll.
	var has_gold := rng.randf() >= MatchLoops.GOLD_FLOOR_CHANCE
	for node in _nodes:
		if node.kind == "gold":
			has_gold = true
	if not has_gold:
		var rocks: Array = _nodes.filter(
			func(n: Node) -> bool: return n.kind == "rock")
		if not rocks.is_empty():
			var pick: Node3D = rocks[rng.randi_range(0, rocks.size() - 1)]
			for child in pick.get_children():
				if child is MeshInstance3D:
					pick.remove_child(child)
					child.free()
			pick.kind = "gold"
			pick.item = _items["gold_ore"]
			pick.health_node.max_health = 20.0
			pick.health_node.health = 20.0
			_apply_gold_visual(pick, rng)
	# Grasses doubled again (Micheal): extra herb pass is 3x
	# the first pass, exact 4x original herb count (double the
	# previous doubled total). Grasses only, no other
	# vegetation or resource kind touched.
	var herb_count := 0
	for node in _nodes:
		if node.kind == "herb":
			herb_count += 1
	var extra_herbs := 0
	var herb_tries := 0
	while extra_herbs < herb_count * 3 and herb_tries < 9000:
		herb_tries += 1
		var hx := rng.randf_range(-54.0, 54.0)
		var hz := rng.randf_range(-54.0, 54.0)
		if Vector2(hx, hz).length() < 9.0:
			continue
		var herb_in_structure := false
		for a in _structure_anchors:
			if Vector2(hx, hz).distance_to(a) < 8.0:
				herb_in_structure = true
		if herb_in_structure or not _terrain.placeable(hx, hz):
			continue
		var herb_node := _make_node("herb", hx, hz, rng)
		var herb_tier := MatchLoops.roll_tier(act, rng.randf())
		if herb_tier > 1:
			herb_node.set_meta("tier", herb_tier)
			herb_node.item = _items[MatchLoops.tier_item("herb", herb_tier)]
			_apply_tier_scale(herb_node, herb_tier)
			herb_node.health_node.max_health *= herb_tier
			herb_node.health_node.health = herb_node.health_node.max_health
		_nodes.append(herb_node)
		extra_herbs += 1
	# Ironwood guarantee: at least one per map, every act.
	# Rare is fine, absent is the bug Micheal reported.
	var has_ironwood := false
	for node in _nodes:
		if node.has_meta("ironwood"):
			has_ironwood = true
	if not has_ironwood:
		var trees: Array = _nodes.filter(
			func(n: Node) -> bool: return n.kind == "tree")
		if not trees.is_empty():
			var pick: Node3D = trees[rng.randi_range(0, trees.size() - 1)]
			pick.set_meta("tier", 2)
			pick.set_meta("ironwood", true)
			pick.item = _items["ironwood"]
			_apply_tier_scale(pick, 2)
			pick.health_node.max_health *= 2.0
			pick.health_node.health = pick.health_node.max_health
			for child in pick.get_children():
				if child is MeshInstance3D and child.position.y > 2.0:
					child.material_override = Textures.material(
						"leaf", Color(0.62, 0.25, 0.16), 0.9)

	# Tier-3 begins Act2 small, then more: floor 0/1/3/6, and
	# the floor always includes mithril and heartwood both, so
	# neither top resource is absent from Acts 2-4 (Micheal saw
	# heartwood but never mithril: it also had no visual).
	var tier3_count := 0
	var mithril_count := 0
	var heartwood_count := 0
	for node in _nodes:
		if int(node.get_meta("tier", 1)) >= 3:
			tier3_count += 1
		if node.has_meta("mithril"):
			mithril_count += 1
		if node.has_meta("heartwood"):
			heartwood_count += 1
	var want_tier3 := MatchLoops.tier3_floor(act)
	if act >= 1:
		want_tier3 = maxi(want_tier3, 2)
	if tier3_count < want_tier3 or (act >= 1 and (mithril_count < 1 or heartwood_count < 1)):
		var candidates: Array = _nodes.filter(func(n: Node) -> bool:
			return n.kind in ["tree", "iron", "rock"] and int(n.get_meta("tier", 1)) < 3)
		# Deterministic-ish order from seeded rng instead of global shuffle.
		candidates.sort_custom(func(a: Node, b: Node) -> bool:
			return hash(str(a.position) + str(act_seed)) < hash(str(b.position) + str(act_seed)))
		# Needed kind first: mithril from rock/iron, heartwood
		# from trees, then fill the rest of the floor.
		var ordered: Array = []
		if mithril_count < 1:
			ordered.append_array(candidates.filter(func(n: Node) -> bool: return n.kind in ["iron", "rock"]))
		if heartwood_count < 1:
			ordered.append_array(candidates.filter(func(n: Node) -> bool: return n.kind == "tree"))
		for node in candidates:
			if node not in ordered:
				ordered.append(node)
		for node in ordered:
			if tier3_count >= want_tier3 and mithril_count >= 1 and heartwood_count >= 1:
				break
			if tier3_count >= want_tier3 and act < 1:
				break
			var old_tier := int(node.get_meta("tier", 1))
			node.set_meta("tier", 3)
			node.item = _items[MatchLoops.tier_item(node.kind, 3)]
			if node.kind == "tree":
				node.set_meta("heartwood", true)
				for child in node.get_children():
					if child is MeshInstance3D and child.position.y > 2.0:
						child.material_override = Textures.material("leaf", Color(0.95, 0.75, 0.35), 0.9)
			else:
				node.set_meta("mithril", true)
				_apply_mithril_visual(node)
			_apply_tier_scale(node, 3)
			node.health_node.max_health *= 3.0 / float(old_tier)
			node.health_node.health = node.health_node.max_health
			tier3_count += 1
			if node.has_meta("mithril"):
				mithril_count += 1
			if node.has_meta("heartwood"):
				heartwood_count += 1

## Gold artwork (Micheal 2026-12-18: gold skinned in matches?):
## gold nodes had no visual branch at all and spawned invisible,
## same failure as mithril before its skin. Dark host rock with
## metallic gold nuggets and veins, emissive so it reads at
## distance next to gray stone, rusty iron, silver-blue mithril.
func _apply_gold_visual(node: Node3D, rng: RandomNumberGenerator) -> void:
	var rock := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.9
	sphere.height = 1.3
	rock.mesh = sphere
	rock.position.y = 0.42
	rock.material_override = Textures.material("stone",
		Color(0.30, 0.26, 0.24), 0.9)
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rock.name = "gold_host_rock"
	node.add_child(rock)
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.78, 0.18)
	gold_mat.metallic = 0.95
	gold_mat.roughness = 0.22
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(0.85, 0.58, 0.08)
	gold_mat.emission_energy_multiplier = 0.8
	for i in 7:
		var nugget := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.38, 0.55, 0.38)
		nugget.mesh = prism
		var ang := TAU * float(i) / 7.0
		nugget.position = Vector3(cos(ang) * 0.62,
			0.45 + 0.35 * sin(float(i) * 2.3), sin(ang) * 0.62)
		nugget.rotation_degrees = Vector3(
			rng.randf_range(-25.0, 25.0), rad_to_deg(ang),
			rng.randf_range(-25.0, 25.0))
		nugget.material_override = gold_mat
		nugget.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nugget.name = "gold_nugget_%d" % i
		node.add_child(nugget)
	# One big crown nugget on top: readable silhouette.
	var crown := MeshInstance3D.new()
	var crown_mesh := PrismMesh.new()
	crown_mesh.size = Vector3(0.65, 1.0, 0.65)
	crown.mesh = crown_mesh
	crown.position = Vector3(0, 1.15, 0)
	crown.rotation_degrees = Vector3(12.0, 30.0, 8.0)
	crown.material_override = gold_mat
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.name = "gold_nugget_crown"
	node.add_child(crown)

## Mithril artwork: silver-blue metallic rock with bright
## crystal flecks, unmistakable next to gray stone and rusty
## iron. Before this the node kept plain rock material, so
## mithril spawned invisible in plain sight.
func _apply_mithril_visual(node: Node3D) -> void:
	# Pretty, not house-sized (Micheal 2026-12-18): a dark
	# blue-grey host so a slender cluster of pale silver-blue
	# crystals reads as jewellery in the rock, not a boulder
	# painted blue. Seven varied shards, one tall crown shard.
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.30, 0.36, 0.50)
	rock_mat.metallic = 0.65
	rock_mat.roughness = 0.38
	for child in node.get_children():
		if child is MeshInstance3D:
			child.material_override = rock_mat
			child.scale = Vector3(0.88, 0.82, 0.88)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.72, 0.88, 1.0)
	cmat.metallic = 0.9
	cmat.roughness = 0.14
	cmat.emission_enabled = true
	cmat.emission = Color(0.38, 0.62, 1.0)
	cmat.emission_energy_multiplier = 1.1
	var deep_mat := StandardMaterial3D.new()
	deep_mat.albedo_color = Color(0.42, 0.62, 0.98)
	deep_mat.metallic = 0.85
	deep_mat.roughness = 0.2
	deep_mat.emission_enabled = true
	deep_mat.emission = Color(0.22, 0.42, 0.95)
	deep_mat.emission_energy_multiplier = 0.8
	for i in 7:
		var crystal := MeshInstance3D.new()
		var prism := PrismMesh.new()
		var tall := 1.25 if i == 0 else 0.75 + 0.12 * float(i % 3)
		prism.size = Vector3(0.21, tall, 0.21)
		crystal.mesh = prism
		var ang := TAU * float(i) / 7.0
		var rad := 0.0 if i == 0 else 0.48
		crystal.position = Vector3(cos(ang) * rad,
			0.55 + tall * 0.32, sin(ang) * rad)
		crystal.rotation_degrees = Vector3(
			0.0 if i == 0 else 16.0, rad_to_deg(ang),
			0.0 if i == 0 else -12.0)
		crystal.material_override = cmat if i % 2 == 0 else deep_mat
		crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crystal.name = "mithril_crystal_%d" % i
		node.add_child(crystal)

func _apply_tier_scale(node: Node3D, tier: int) -> void:
	# All trees same height; tier widens trunk/canopy only.
	if node.kind == "tree":
		var w := 1.25 if tier == 2 else 1.5 if tier >= 3 else 1.0
		node.scale = Vector3(w, 1.0, w)
	else:
		# Tier rocks stay rock-sized: mithril house at 2.2x, still
		# too large at 1.4x (Micheal); tier is richness, not size.
		node.scale = Vector3.ONE * (1.05 if tier == 2 else 1.12 if tier >= 3 else node.scale.x)

func _make_node(kind: String, x: float, z: float, rng: RandomNumberGenerator) -> Node3D:
	var node: Node3D = ResourceNode.new()
	var item_id: String = {"tree": "wood", "rock": "stone",
		"iron": "iron_ore", "herb": "herb", "gold": "gold_ore"}[kind]
	var hits: int = {"tree": 6, "rock": 6, "iron": 8, "herb": 3,
		"gold": 20}[kind]
	node.setup(kind, _items[item_id], hits)
	node.position = _terrain.ground_position(x, z, 0.0)
	node.rotation.y = rng.randf_range(0.0, TAU)
	var s := 1.0 if kind == "tree" else rng.randf_range(0.85, 1.3)
	node.scale = Vector3.ONE * s
	var tint: Dictionary = BIOME_TINTS.get(_biome, BIOME_TINTS["meadow"])
	match kind:
		"tree":
			var trunk := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16
			cyl.bottom_radius = 0.24
			cyl.height = 1.7
			trunk.mesh = cyl
			trunk.position.y = 0.85
			trunk.material_override = Textures.material("bark", tint["trunk"], 0.8)
			trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(trunk)
			var canopy := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.05
			cone.bottom_radius = 1.25
			cone.height = 2.9
			canopy.mesh = cone
			canopy.position.y = 3.0
			canopy.material_override = Textures.material("leaf", tint["canopy"], 0.9)
			canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(canopy)
			if _biome in ["snow", "sanctum"]:
				var cap := MeshInstance3D.new()
				var cap_cone := CylinderMesh.new()
				cap_cone.top_radius = 0.04
				cap_cone.bottom_radius = 0.55
				cap_cone.height = 1.1
				cap.mesh = cap_cone
				cap.position.y = 4.15
				cap.material_override = Textures.material("snow", Color(0.94, 0.96, 1.0), 0.9)
				cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(cap)
			elif _biome in ["desert", "wastes"]:
				canopy.scale = Vector3(0.55, 0.7, 0.55)
				for side in [-1.0, 1.0]:
					var branch := MeshInstance3D.new()
					var bcyl := CylinderMesh.new()
					bcyl.top_radius = 0.04
					bcyl.bottom_radius = 0.09
					bcyl.height = 1.3
					branch.mesh = bcyl
					branch.position = Vector3(side * 0.45, 2.2, 0)
					branch.rotation_degrees.z = side * 55.0
					branch.material_override = Textures.material("bark", tint["trunk"], 0.8)
					branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					node.add_child(branch)
			WorldDetail.tree_detail(node, tint)
		"rock", "iron":
			var rock := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.85
			sphere.height = 1.25
			rock.mesh = sphere
			rock.position.y = 0.4
			rock.material_override = Textures.material("stone",
				Color(0.72, 0.52, 0.38) if kind == "iron" else tint["rock"], 0.9)
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(rock)
			if kind == "iron":
				for i in 3:
					var fleck := MeshInstance3D.new()
					var box := BoxMesh.new()
					box.size = Vector3.ONE * 0.22
					fleck.mesh = box
					fleck.position = Vector3(rng.randf_range(-0.5, 0.5),
						rng.randf_range(0.4, 0.95), rng.randf_range(-0.5, 0.5))
					fleck.material_override = Textures.material("metal",
						Color(0.9, 0.55, 0.3), 1.2)
					node.add_child(fleck)
			WorldDetail.rock_detail(node, tint, kind)
		"herb":
			for i in 5:
				var sprig := MeshInstance3D.new()
				var cone := CylinderMesh.new()
				cone.top_radius = 0.02
				cone.bottom_radius = 0.16
				cone.height = 0.7
				sprig.mesh = cone
				sprig.position = Vector3(rng.randf_range(-0.45, 0.45), 0.35,
					rng.randf_range(-0.45, 0.45))
				sprig.material_override = Textures.material("leaf",
					tint["herb"], 1.2)
				sprig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(sprig)
			if act >= 1:
				# Companion meant to spawn next to grasses:
				# Act2 shadow cap, Act3 ember pepper, Act4 frost mint.
				var companion: String = ActSeeds.seed_for_act(act)
				node.set_meta("act_seed_kind", companion)
				var cap := MeshInstance3D.new()
				var cap_mesh := SphereMesh.new()
				cap_mesh.radius = 0.28
				cap_mesh.height = 0.42
				cap.mesh = cap_mesh
				cap.position = Vector3(0.55, 0.38, 0.2)
				cap.material_override = Textures.material("leaf",
					{"shadow_cap": Color(0.72, 0.45, 0.95),
					"ember_pepper": Color(0.95, 0.35, 0.12),
					"frost_mint": Color(0.85, 0.93, 1.0)}.get(companion, Color.WHITE), 1.2)
				cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(cap)
		"gold":
			_apply_gold_visual(node, rng)
	_world.add_child(node)
	node.health_node.damaged.connect(_on_node_damaged.bind(node))
	node.health_node.died.connect(_on_node_died.bind(node))
	return node

func _on_node_damaged(amount: float, hit: Dictionary, node: Node3D) -> void:
	# No projectile farms anything, even a direct hit dict.
	if str(hit.get("mode", "")) == "projectile":
		return
	# Farming resources does not break Lilith stealth (Micheal).
	node.shake()
	if _sound:
		_sound.play_at("hit", node.global_position)
	_burst(node.global_position + Vector3(0, 1.2, 0), {"tree": Color(0.45, 0.3, 0.15), "rock": Color(0.6, 0.6, 0.65), "iron": Color(0.85, 0.55, 0.3), "herb": Color(0.35, 0.85, 0.4), "gold": Color(1.0, 0.8, 0.2)}.get(node.kind, Color.WHITE), 10, 5.0)
	# Yield is earned by damage dealt: one item per 12 damage.
	# Punching a rock chips it, it does not pay out per punch.
	var banked: float = float(node.get_meta("yield_bank", 0.0)) + amount
	if banked < 12.0:
		node.set_meta("yield_bank", banked)
		return
	node.set_meta("yield_bank", banked - 12.0)
	_grant_node_yields(node, hit.get("from"), 1)

## Grant whole yield units through the one node economy: item
## amount, seed/gem rolls per yield, XP, popup. Instant class
## farming passes every remaining yield in the node at once.
func _grant_node_yields(node: Node3D, from: Variant, yields: int) -> void:
	if yields <= 0:
		return
	if from != null and is_instance_valid(from):
		var bag: Node = from.get_node_or_null("Inventory")
		if bag:
			var per_yield: int = int(node.get_meta("tier", 1)) + (1 if node.kind == "herb" else 0)
			if node.kind == "gold" and from == _player:
				_meta.earn_gold(RunEconomy.GOLD_ORE_INSTANT_COINS * yields)
				_stats["gold"] += RunEconomy.GOLD_ORE_INSTANT_COINS * yields
			else:
				bag.add(node.item, per_yield * yields)
			if from == _player:
				_stats["farmed"] += yields
				for yield_i in yields:
					if node.kind == "herb":
						# Herb harvest drops seeds occasionally: herb
						# seed plus this act biome seed. Kind gated
						# by act, difficulty only bends affix tier.
						var drop: Dictionary = ActSeeds.drop_roll(act,
							_rng.randf(), _rng.randf())
						var got: Array[String] = []
						if int(drop.herb_seed) > 0:
							_meta.seed_stock["herb"] = int(_meta.seed_stock.get("herb", 0)) + 1
							_meta.seeds += 1
							got.append("herb seed")
						if int(drop.act_seed) > 0:
							var akind: String = drop.act_kind
							_meta.seed_stock[akind] = int(_meta.seed_stock.get(akind, 0)) + 1
							_meta.seeds += 1
							var atier: int = ActSeeds.affix_tier(
								_meta.difficulty, _rng.randf())
							if atier > int(_meta.seed_affix_tier.get(akind, 0)):
								_meta.seed_affix_tier[akind] = atier
							got.append("%s seed%s" % [akind.replace("_", " "),
								" affix tier %d" % atier if atier > 0 else ""])
						if not got.is_empty():
							_meta.save_meta()
							_show_toast("Seed drop: " + ", ".join(got))
				for yield_i in yields:
					if RunEconomy.roll_gem(RunEconomy.gem_chance_harvest(
							int(node.get_meta("tier", 1))), _rng):
						_spawn_gem_drop(node.global_position)
				_gain_xp(yields * (GOLD_XP_MULT
					if node.kind == "gold" else 1),
					node.global_position)
				_popup(node.global_position + Vector3(0, 2.2, 0),
					("+%d 🪙 gold" % (RunEconomy.GOLD_ORE_INSTANT_COINS * yields))
					if node.kind == "gold"
					else "+%d %s" % [per_yield * yields, node.item.title],
					Color(1.0, 0.85, 0.3) if node.kind == "gold"
					else Color(0.7, 1.0, 0.7))

## Class instant farming (Micheal): Artemis and Vesta take a
## whole Grasses node in one swing, Merlin takes whole tree
## crops, Atlas instantly mines any rock resource (stone,
## iron, mithril) except Gold. Whole node means every yield
## unit left in it through the normal node economy.
func _class_instant_farms(node: Node3D) -> bool:
	match _class_id:
		"archer", "healer":
			return node.kind == "herb"
		"mage":
			return node.kind == "tree"
		"shield":
			return node.kind in ["rock", "iron"]
	return false

func _instant_farm_node(node: Node3D) -> void:
	var banked: float = float(node.get_meta("yield_bank", 0.0)) \
		+ node.health_node.health
	var yields := int(banked / 12.0)
	node.set_meta("yield_bank", banked - float(yields) * 12.0)
	node.shake()
	if _sound:
		_sound.play_at("hit", node.global_position)
	_burst(node.global_position + Vector3(0, 1.2, 0), {"tree": Color(0.45, 0.3, 0.15), "rock": Color(0.6, 0.6, 0.65), "iron": Color(0.85, 0.55, 0.3), "herb": Color(0.35, 0.85, 0.4)}.get(node.kind, Color.WHITE), 10, 5.0)
	_grant_node_yields(node, _player, yields)
	node.health_node.last_attacker = _player
	node.health_node.health = 0.0
	node.health_node.died.emit()

func _on_node_died(node: Node3D) -> void:
	node.visible = false
	node.respawn_left = node.RESPAWN_SECONDS
	node.set_process(true)
	if node.health_node.last_attacker == _player:
		_earn_shards(1, "node")
		var toast := "%s depleted. +1 shard" % ("Ironwood" if node.has_meta("ironwood") else node.kind.capitalize())
		# Last hit occasionally pays farm stock: ore worm,
		# tree glow grub, rock fertilizer (match_loops.gd).
		var loop_drop: Dictionary = MatchLoops.last_hit_drop(
			node.kind, _rng.randf())
		if not loop_drop.is_empty():
			if str(loop_drop.id) == "fertilizer":
				_meta.fertilizer += 1
			else:
				_meta.bait_stock[loop_drop.id] = int(
					_meta.bait_stock.get(loop_drop.id, 0)) + 1
				if str(loop_drop.id) == "worm":
					_meta.bait += 1
			_meta.save_meta()
			toast += "  +%s for the farm" % loop_drop.label
		if node.has_meta("heartwood"):
			# Placeholder 0.5% pole, Micheal tunes.
			var drop := ResourceDrops.roll("heartwood", _rng, _meta.has_unlock("armory"))
			if drop == "heartwood_pole" and not _meta.has_heartwood_rod:
				_meta.has_heartwood_rod = true
				_meta.save_meta()
				toast += "  Heartwood Rod!"
			elif drop != "" and drop != "heartwood_pole":
				_meta.bait_stock[drop] = int(_meta.bait_stock.get(drop, 0)) + 1
				_meta.save_meta()
				toast += "  +%s" % drop.replace("_", " ")
		_show_toast(toast)

## Rock spires on the steep country: chaos silhouette where the
## slope contract already says climb or go around. Scenery, not
## resources, so they may stand on climbable and blocked ground,
## never on pads.
func _spires(act_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed + 4242
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 500:
		tries += 1
		var x := rng.randf_range(-56.0, 56.0)
		var z := rng.randf_range(-56.0, 56.0)
		if Vector2(x, z).length() < 11.0:
			continue
		if _terrain.slope_at(x, z) < 0.35:
			continue
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = rng.randf_range(0.9, 1.8)
		cone.height = rng.randf_range(3.0, 7.0)
		spire.mesh = cone
		spire.position = _terrain.ground_position(x, z, cone.height * 0.32)
		spire.rotation_degrees = Vector3(rng.randf_range(-7, 7), rng.randf_range(0, 360),
			rng.randf_range(-7, 7))
		spire.material_override = Textures.material("stone",
			BIOME_TINTS.get(_biome, BIOME_TINTS["meadow"])["spire"], 0.55)
		spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(spire)
		placed += 1

## Terrain material: procedural pattern multiplied by the heightmap
## vertex colors, so biome tint and slope shading survive texturing.
func _ground_material(biome: String) -> StandardMaterial3D:
	var kind: String = {"meadow": "grass", "forest": "dirt",
		"desert": "sand", "snow": "snow"}.get(biome, "ground")
	var mat: StandardMaterial3D = Textures.material(kind, Color.WHITE, 0.32).duplicate()
	mat.vertex_color_use_as_albedo = true
	return mat

const PHASE_FOG := {"day": 0.003, "dusk": 0.006, "night": 0.009, "eclipse": 0.012}

## Phase visuals blend over seconds instead of snapping. Gameplay
## phase (RunConfig multipliers, Brain sight) switches instantly;
## only light lags. Eclipse blends fast, it should feel like an event.
func _phase_snapshot(name: String) -> Dictionary:
	var light: Dictionary = PHASE_LIGHT[name]
	return {"sun": light["sun"], "sun_color": light["sun_color"],
		"sun_rot": light["sun_rot"], "bg": light["bg"],
		"ambient": light["ambient"], "ambient_energy": light["ambient_energy"],
		"fog": PHASE_FOG.get(name, 0.005)}

func _apply_phase_light(snap: Dictionary) -> void:
	_sun.light_energy = snap["sun"]
	_sun.light_color = snap["sun_color"]
	_sun.rotation_degrees = snap["sun_rot"]
	_sun.shadow_enabled = true
	_env.environment.background_color = snap["bg"]
	_env.environment.ambient_light_color = snap["ambient"]
	_env.environment.ambient_light_energy = snap["ambient_energy"]
	_env.environment.fog_light_color = snap["bg"]
	_env.environment.fog_density = snap["fog"]
	var sm: ProceduralSkyMaterial = _env.environment.sky.sky_material
	sm.sky_top_color = snap["bg"].darkened(0.25)
	sm.sky_horizon_color = snap["bg"].lightened(0.2)

func _blend_phase(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var e := t * t * (3.0 - 2.0 * t)
	return {"sun": lerpf(a["sun"], b["sun"], e),
		"sun_color": a["sun_color"].lerp(b["sun_color"], e),
		"sun_rot": a["sun_rot"].lerp(b["sun_rot"], e),
		"bg": a["bg"].lerp(b["bg"], e),
		"ambient": a["ambient"].lerp(b["ambient"], e),
		"ambient_energy": lerpf(a["ambient_energy"], b["ambient_energy"], e),
		"fog": lerpf(a["fog"], b["fog"], e)}

func _update_phase(force: bool = false, delta: float = 0.0) -> void:
	var now := RunConfig.phase_at(act, elapsed)
	if force or now != phase:
		var previous := phase
		phase = now
		var old_to := _phase_to
		_phase_to = _phase_snapshot(phase)
		if force or previous == "" or _phase_from.is_empty():
			_phase_from = _phase_to
			_phase_blend = 1.0
			_apply_phase_light(_phase_to)
		else:
			# Blend from what is on screen now, mid-blend included.
			_phase_from = _blend_phase(_phase_from, old_to, _phase_blend) \
				if _phase_blend < 1.0 and not old_to.is_empty() \
				else _phase_snapshot(previous)
			_phase_blend = 0.0
			_phase_blend_dur = 6.0 if phase == "eclipse" else 15.0
	if _phase_blend < 1.0 and delta > 0.0:
		_phase_blend = minf(1.0, _phase_blend + delta / _phase_blend_dur)
		_apply_phase_light(_blend_phase(_phase_from, _phase_to, _phase_blend))
	var info: Dictionary = RunConfig.ACTS[act]
	var biome_note := str(info["biome"])
	if biome_note != str(info["scaffold_biome"]):
		biome_note += " (scaffold: " + str(info["scaffold_biome"]) + ")"
	var armed := 0
	for rival in _rivals:
		if rival.alive and float(rival.best_weapon().damage) > 3.0:
			armed += 1
	var objective := ""
	if _run_over:
		objective = "Run over"
	elif act == 3:
		objective = "Defeat the Apex Champion (%ds to portal), then take it" % int(maxf(RunConfig.act_length(act) - elapsed, 0.0))
	elif act >= 4:
		objective = "Face %s (%ds)" % [
			_nemesis_toolkit.nemesis_name if _nemesis_toolkit.nemesis_name != "" else "the Nemesis",
			int(maxf(RunConfig.act_length(act) - elapsed, 0.0))]
	elif _portal_open and _portal_blocked():
		objective = "Portal open. Enemy holds the center: clear it."
	elif _portal_open:
		objective = "Portal open at the shrine. Go."
	else:
		objective = "Survive %ds, then reach the shrine portal" % int(
			maxf(RunConfig.act_length(act) - elapsed, 0.0))
	for rival in _rivals: # bubble_lifecycle
		var bv = rival.get_node_or_null("bubble_visual")
		if bv and (not rival.alive or rival.health_node.shield <= 0.0 or str(_meta.rival_state.get(rival.rival_name, {}).get("disposition", "")) != "friend"):
			bv.queue_free()
	_hp_bar.max_value = _max_health
	_hp_bar.value = _health
	# Bubble overlay right to left over the HP bar: right
	# edge pinned at x462 (bar 128 + 336 - 2 inset), grows
	# left by bubble / max HP. Any bubble at all shows at
	# least 6px; over-max (no-cap flash stacks) clamps full
	# and the fill brightens so the excess still reads.
	var bubble := 0.0
	if _player_health:
		bubble = _player_health.bubble_total()
	var shield_node: Panel = get_meta("shield_overlay", null)
	if shield_node:
		var shield_w := 0.0
		if bubble > 0.0:
			shield_w = maxf(332.0 * clampf(
				bubble / maxf(_max_health, 1.0), 0.0, 1.0), 6.0)
		shield_node.size = Vector2(shield_w, 28)
		shield_node.position = Vector2(462.0 - shield_w, 68)
		shield_node.visible = bubble > 0.0 and _started \
			and _revealed and not _run_over
		var s_style := shield_node.get_theme_stylebox("panel") \
			as StyleBoxFlat
		if s_style:
			s_style.bg_color.a = 0.80 if bubble > _max_health else 0.55
		var shield_gloss_node: ColorRect = get_meta(
			"shield_overlay_gloss", null)
		if shield_gloss_node:
			shield_gloss_node.size = Vector2(
				maxf(shield_w - 4.0, 0.0), 9)
			shield_gloss_node.position = Vector2(
				462.0 - shield_w + 2.0, 70)
			shield_gloss_node.visible = bubble > 0.0 \
				and _started and _revealed and not _run_over
	var hp_label_node: Label = get_meta("hp_label", null)
	if hp_label_node:
		hp_label_node.text = "%d / %d" % [int(ceil(_health)), int(_max_health)]
		if bubble > 0.0:
			hp_label_node.text += "  +%d" % int(ceil(bubble))
	var class_label_node: Label = get_meta("unit_frame_class", null)
	if class_label_node: class_label_node.text = str(CLASSES[_class_id]["title"])
	if _xp_bar:
		_xp_bar.max_value = PLAYER_XP_PER_LEVEL * _level
		_xp_bar.value = 0
		var xp_fill_node: ColorRect = get_meta("xp_center_fill", null)
		if xp_fill_node:
			var xp_frac := clampf(float(_xp) / maxf(1.0, float(PLAYER_XP_PER_LEVEL * _level)), 0.0, 1.0)
			# Any XP at all shows: 1 XP at level 4 is 1.3px
			# authored, invisible at 0.7 frame scale. Segments
			# flank the badge (271..321) and grow outward;
			# full track each side is 143px. Fill shares the
			# badge center y127.
			var seg_w := maxf(PLAYER_XP_SEGMENT_MAX * xp_frac, 6.0) if _xp > 0 else 0.0
			xp_fill_node.size = Vector2(seg_w, 8)
			xp_fill_node.position = Vector2(
				PLAYER_LEVEL_BADGE_CENTER.x
					- PLAYER_LEVEL_BADGE_SIZE * 0.5 - seg_w,
				PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
			var xp_fill_r: ColorRect = get_meta("xp_center_fill_r", null)
			if xp_fill_r:
				xp_fill_r.size = Vector2(seg_w, 8)
				xp_fill_r.position = Vector2(
					PLAYER_LEVEL_BADGE_CENTER.x
						+ PLAYER_LEVEL_BADGE_SIZE * 0.5,
					PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
		var xp_label: Label = get_meta("xp_level_label", null)
		if xp_label: xp_label.text = "%d" % _level
	_touch.cooldowns["jump"] = 1.0 # normal jump: no cooldown
	if _class_id == "archer":
		_touch.cooldowns["jump"] = clampf(1.0 - _trap_cooldown / (VINES_COOLDOWN if _level >= CLASS_JUMP_LEVEL else ROPE_TRAP_COOLDOWN), 0.0, 1.0)
	if _level >= CLASS_JUMP_LEVEL and _class_id == "bomber":
		_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("big_bomb_cd", 0.0)) - Time.get_ticks_msec() / 1000.0, 0.0) / 24.0, 0.0, 1.0)
	_touch.cooldowns["dash"] = 1.0 - clampf(_player._dash_cooldown / maxf(_player.DASH_COOLDOWN * _player.dash_cooldown_mult, 0.01), 0.0, 1.0)
	if _level >= CLASS_JUMP_LEVEL:
		if _class_id == "mage":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("frost_nova_cd", 0.0)) - Time.get_ticks_msec() / 1000.0, 0.0) / 20.0, 0.0, 1.0)
		elif _class_id == "monk":
			_touch.cooldowns["jump"] = 1.0 - clampf(float(get_meta("monk_stomp_cooldown", 0.0)) / MONK_FOF_CD, 0.0, 1.0)
		elif _class_id == "shield":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("leap_cd", 0.0)) - Time.get_ticks_msec() / 1000.0, 0.0) / 10.0, 0.0, 1.0)
		elif _class_id == "phantom":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("lilith_blink_cd", 0.0)) - Time.get_ticks_msec() / 1000.0, 0.0) / 45.0, 0.0, 1.0)
		elif _class_id == "starfall":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("hyperion_spin_cd", 0.0)) - Time.get_ticks_msec() / 1000.0, 0.0) / HYPERION_SPIN_CD, 0.0, 1.0)
	_touch.cooldowns["attack"] = 1.0 - clampf(_attack_cooldown / maxf(_swing_cooldown(_best_weapon()), 0.01), 0.0, 1.0)
	var craft_ready := false
	var hud_bucket := int(Time.get_ticks_msec() / 250)
	if hud_bucket != int(get_meta("hud_bucket", -1)):
		set_meta("hud_bucket", hud_bucket)
		set_meta("craft_ready_cached", _crafting.craftable(_recipes, _bag, _player).any(func(r): return r.output_weapon != null and r.output_weapon not in _abilities.weapons))
	for recipe in (_recipes if bool(get_meta("craft_ready_cached", false)) else []):
		if recipe.output_weapon != null and recipe.output_weapon not in _abilities.weapons:
			craft_ready = true
	_touch.cooldowns["craft"] = 0.0
	_touch.cooldowns["skill"] = (0.0 if int(Time.get_ticks_msec() / 300) % 2 == 0 else 1.0) if float(get_meta("skill_flash_until", 0.0)) > Time.get_ticks_msec() / 1000.0 else 0.0
	_touch.skill_class = _class_id
	var can_buy := false
	for id in Meta.UNLOCKS:
		if not _meta.has_unlock(id) and _meta.shards >= int(Meta.UNLOCKS[id]["cost"]):
			can_buy = true
	_touch.cooldowns["interact"] = 1.0 if can_buy or (_bag.count("bandage") > 0 and _player_health.health < _max_health * 0.95) else 0.0
	# Dash/jump are never locked or gray: normal versions work
	# from level 1, icons swap to class art at levels 3 and 5.
	_touch.locked["dash"] = false
	_touch.locked["jump"] = false
	_touch.dash_class_unlocked = _level >= CLASS_DASH_LEVEL
	_touch.jump_class_unlocked = _level >= CLASS_JUMP_LEVEL or _class_id == "archer"
	_touch.queue_redraw()
	_dash_bar.value = 1.0 - clampf(_player._dash_cooldown / maxf(_player.DASH_COOLDOWN * _player.dash_cooldown_mult, 0.01), 0.0, 1.0)
	if _gem_hud:
		_gem_box.visible = (_started and _revealed) or _farm_mode
		_gem_hud.text = str(_meta.gems)
	var portrait_node: TextureRect = get_meta("portrait_node", null)
	if portrait_node and str(get_meta("portrait_class", "")) != _class_id:
		set_meta("portrait_class", _class_id)
		var pp := "res://assets/icons/portrait_%s.png" % CLASSES[_class_id]["title"].to_lower()
		if ResourceLoader.exists(pp):
			portrait_node.texture = load(pp)
	var remain := maxi(0, int(RunConfig.act_length(act) - elapsed))
	_hud.text = "Act %d  %s  %d:%02d" % [act + 1, info["name"], remain / 60, remain % 60]

func _physics_process(delta: float) -> void:
	# Heal ticks on physics frames so HoT actually heals at a
	# fixed rate regardless of render frame rate.
	if _started and not _run_over:
		_tick_meat_hot(delta)

## Auto-healing from available items (Micheal): bandage for
## moderate hurt, cooked meat for deep hurt, craft cheap
## instant when hurt with nothing usable. No waste at high
## HP, no stacking over a ticking HoT except emergency.
## Returns true when it acted this tick.
func _auto_heal_tick() -> bool:
	if not _started or not _revealed or _run_over or _transition_stage >= 0:
		return false
	if _panel and _panel.visible:
		return false
	if not _consumable_ready() or _player_health.health <= 0.0:
		return false
	var frac: float = _player_health.health / maxf(_max_health, 1.0)
	var bandage_pct: float = HealRules.BANDAGE_PCT * (1.0 + _effect("heal_mult") + _effect("bandage_mult") + (0.5 if _class_id == "healer" else 0.0))
	var meat_pct: float = HealRules.MEAT_PCT * (1.0 + _effect("heal_mult"))
	var choice := HealRules.auto_heal_choice(frac, _bag.count("bandage"), _bag.count("cooked_meat"), _meat_hot_left > 0.0, bandage_pct, meat_pct)
	if choice == "bandage":
		_use_bandage()
		return true
	if choice == "cooked_meat":
		_use_cooked_meat()
		return true
	var craft_id := HealRules.auto_heal_craft(frac, _bag.count("bandage"), _bag.count("cooked_meat"), _bag.count("herb"), _bag.count("meat"), _bag.count("wood"), _meat_hot_left > 0.0)
	if craft_id != "":
		for recipe in _recipes:
			if recipe.id == craft_id and _crafting.can_craft(recipe, _bag, _player):
				_craft_recipe(recipe)
				return true
	return false

func _auto_craft_tick() -> void:
	if not _started or _run_over or _transition_stage >= 0:
		return
	# Priorities: axe, pickaxe, weapon next tier, armor next, cooked meat, bandage.
	# Artemis exception (Micheal): hunting bow is her first
	# craft, so rope (bow prerequisite) then bow outrank tools.
	var priority := ["axe", "pickaxe"]
	var CW := load("res://game/class_weapons.gd")
	var line: Array = CW.LINES.get(_class_id, [])
	var highest := -1
	for i in line.size():
		if _abilities.weapons.any(func(w): return _weapon_id(str(w.title)) == line[i]):
			highest = i
	if highest + 1 < line.size():
		priority.append(line[highest + 1])
	if _class_id == "archer" and highest < 0:
		priority = ["rope", "bow", "axe", "pickaxe"]
	# Armor before bandage: cloth from herbs first
	var armor_step := int(get_meta("armor_step", 0))
	var armor_line: Array = CW.ARMOR_LINES.get(_class_id, [])
	if armor_step < armor_line.size():
		var armor_id: String = armor_line[armor_step]
		var costs: Dictionary = CW.ARMOR_RECIPES[armor_id]
		if armor_id == "cloth_armor" and _bag.count("cloth") < 3 and _bag.count("herb") >= 2:
			for recipe in _recipes:
				if recipe.id == "cloth" and _crafting.can_craft(recipe, _bag, _player):
					_craft_recipe(recipe)
					return
		var afford := true
		for cid in costs:
			if _bag.count(cid) < int(costs[cid]): afford = false
		if afford:
			for cid in costs: _bag.remove(cid, int(costs[cid]))
			set_meta("armor_step", armor_step + 1)
			set_meta("armor_id", armor_id)
			if _hotbar: _hotbar.set_slot(3, armor_id)
			_apply_armor_stats()
			# Armor never steals weapon selection/attacker/held.
			_sync_equipped_weapon()
			return
	# Consumable order law: bandage stock restocked first,
	# cooked meat second, same as auto-heal checks.
	priority.append_array(["bandage", "cooked_meat"])
	for pid in priority:
		# Healing stock caps: auto-heal spends them, auto-craft
		# restocks to a sensible pile, never eats every grass.
		if pid == "bandage" and _bag.count("bandage") >= 3:
			continue
		if pid == "cooked_meat" and _bag.count("cooked_meat") >= 2:
			continue
		if pid == "rope" and _bag.count("rope") >= 1:
			continue # one rope for the bow, never a rope pile
		for recipe in _recipes:
			if recipe.id == pid and _crafting.can_craft(recipe, _bag, _player):
				if recipe.output_weapon != null and _abilities.weapons.any(func(w): return _weapon_id(str(w.title)) == pid):
					continue
				_craft_recipe(recipe)
				return

func _process(delta: float) -> void:
	if _panel_id == "relic" and _relic_reveal:
		_relic_reveal.tick(delta)
		for i in _relic_cards.size():
			var card: Button = _relic_cards[i]
			if is_instance_valid(card):
				card.modulate.a = _relic_reveal.alpha(i)
				card.scale = Vector2.ONE * _relic_reveal.card_scale(i)
	if int(Time.get_ticks_msec() / 250) != int(get_meta("auto_craft_sec", -1)):
		set_meta("auto_craft_sec", int(Time.get_ticks_msec() / 250))
		if not _auto_heal_tick():
			_auto_craft_tick()
		_lod_tick()
	# Invisible boundary walls: nobody leaves map / falls void.
	for body in [_player] + _rivals + _creatures:
		if is_instance_valid(body):
			body.global_position.x = clampf(body.global_position.x, -MAP_BOUND, MAP_BOUND)
			body.global_position.z = clampf(body.global_position.z, -MAP_BOUND, MAP_BOUND)
	# Horizontal body separation only: vertical pass-through, no
	# head standing. Separation radius is bigger than the damage
	# capsule on purpose and separate from it: rivals cannot run
	# through the player, the runner is pushed out, and ammo that
	# visually misses still misses. See game/body_collision.gd.
	if _player:
		for body in _rivals + _creatures:
			if is_instance_valid(body):
				body.global_position += BodyCollision.push_for(
					_player.global_position, body.global_position)
	if _class_id == "bomber" and float(get_meta("rocket_speed_until", 0.0)) > Time.get_ticks_msec() / 1000.0:
		_player.velocity.x *= 1.30
		_player.velocity.z *= 1.30
		if _player.is_on_floor() and float(get_meta("fire_trail_next", 0.0)) <= Time.get_ticks_msec() / 1000.0:
			set_meta("fire_trail_next", Time.get_ticks_msec() / 1000.0 + 0.15)
			_class_zones.append({"pos": _player.global_position, "left": 3.0, "radius": 1.2 * (1.0 + _effect("fire_trail")), "kind": "fire"})
	if _touch and str(get_meta("last_aim_device", "")) != str(_aim.device):
		set_meta("last_aim_device", str(_aim.device))
		_touch.release_all()
	# Reveal sync: stage cleared outside the tick still reveals
	# through the one gate, never a half-visible match.
	if _started and _transition_stage < 0 and _transition_left <= 0.0 and not _revealed:
		_reveal_act()
	# Single player: any open menu pauses the world. The loading
	# panel is not a menu; the transition tick owns that time.
	var want_paused: bool = (_panel != null and _panel.visible and _panel_id != "loading") \
		or _pause_toolkit.settings_open() \
		or (_bindings_ui != null and _bindings_ui.visible)
	if get_tree().paused != want_paused:
		get_tree().paused = want_paused
		if not want_paused:
			_player.facing_yaw = _cam_yaw
	var live: bool = _started and _revealed and not _run_over
	if _loading_overlay:
		_loading_overlay.visible = _started and not _revealed
	var title_art := _layer.get_node_or_null("TitleArt") if _layer else null
	if title_art:
		title_art.visible = not (_started and _revealed)
	if _hotbar:
		_hotbar.visible = not want_paused and live
	if _hud:
		_hud.visible = live or _farm_mode
	if _touch:
		_touch.visible = (live or _farm_mode) \
			and not (_bindings_ui != null and _bindings_ui.visible) \
			and not _pause_toolkit.settings_open()
	if _world:
		# Visible behind the opaque loading cover during the
		# transition (Act 2 lag hunt): hidden-until-reveal made
		# the reveal frame compile every new biome material and
		# upload every texture at once, the act-start spike.
		# The cover (CanvasLayer 100, opaque bg + title art)
		# still hides the build from the player exactly as
		# before; HUD/minimap/player gates below are unchanged.
		_world.visible = _started
	if _minimap:
		_minimap.visible = live
	if _pause_btn:
		_pause_btn.visible = live \
			and not _pause_toolkit.settings_open() \
			and not (_bindings_ui != null and _bindings_ui.visible)
	if _player:
		_player.visible = live or _farm_mode or _player_dying
	if _hp_bar:
		_hp_bar.visible = live
	# Bubble overlay rides the HP bar gate; _update_phase
	# (later this frame) narrows it to bubble > 0.
	var shield_gate: Panel = get_meta("shield_overlay", null)
	if shield_gate and not live:
		shield_gate.visible = false
	var shield_gloss_gate: ColorRect = get_meta(
		"shield_overlay_gloss", null)
	if shield_gloss_gate and not live:
		shield_gloss_gate.visible = false
	if _xp_bar:
		_xp_bar.visible = live
	for unit_node in get_meta("unit_frame_nodes", []):
		unit_node.visible = live
	if _dash_bar:
		pass # dash bar removed
	Textures.poll_async()
	if Input.is_action_just_pressed("pause") and _started and _revealed and not (_bindings_ui != null and _bindings_ui.visible):
		if _pause_toolkit.settings_open():
			# Esc/P in settings saves + applies and returns to
			# the origin panel, same as Back/Close.
			_pause_toolkit.settings_ui.close()
		else:
			_toggle_pause_panel()
		want_paused = (_panel != null and _panel.visible) \
			or _pause_toolkit.settings_open()
	if _tick_act_transition(delta):
		_update_camera(Vector3.ZERO)
		return
	if want_paused:
		_update_camera(Vector3.ZERO)
		return
	if _started and not _run_over:
		elapsed += delta
		_run_time += delta
		_tick_run_loop(delta)
		_farm_cooldown = maxf(_farm_cooldown - delta, 0.0)
		_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
		_tick_monk_landing(delta)
		_tick_new_classes(delta)
		_tick_artemis_rabbit_bonus()
		_auto_farm()
		if _touch.attack_held:
			_try_attack()
		_tick_rivals(delta)
		_tick_creatures(delta)
		_tick_orbitals(delta)
		# No nametags in matches (Micheal): HP bars only.
	_toast_left = maxf(_toast_left - delta, 0.0)
	_update_phase(false, delta)
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
	# Stick y is down-screen; move_input y is forward.
	input += Vector2(_touch.stick.x, -_touch.stick.y)
	# Console look: right stick through the pad deadzone curve.
	if _pad:
		var look: Vector2 = _pad.look_vector(Vector2(
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)))
		_aim.feed_stick(look)
		_cam_yaw -= look.x * delta * 2.4
		_cam_pitch = clampf(_cam_pitch + look.y * delta * 1.8, 0.08, 1.35)
	_player.move_input = input.limit_length(1.0) if ((_started and _revealed) or _farm_mode) and not _run_over else Vector2.ZERO
	# Anti-stuck watchdog (Micheal: can't move, stuck running
	# in place). Input held + velocity set + no displacement
	# for 0.8s with no wall legitimately blocking = embedded
	# or physics-off body. Recover to ground, body live.
	# Pushing a real wall never triggers it.
	if live and input.length() > 0.5 and not _player.dashing \
			and not _player.leap_active and not _player.climbing:
		var wall_block := false
		var wish_dir: Vector3 = _player._wish_dir()
		wish_dir.y = 0.0
		if wish_dir.length() > 0.01:
			wish_dir = wish_dir.normalized()
			for ci in _player.get_slide_collision_count():
				var cn := _player.get_slide_collision(ci).get_normal()
				cn.y = 0.0
				if cn.length() > 0.01 and cn.normalized().dot(wish_dir) < -0.5:
					wall_block = true
		var stuck_anchor: Vector3 = get_meta("stuck_anchor", _player.global_position)
		if wall_block or _player.global_position.distance_to(stuck_anchor) > 0.25:
			set_meta("stuck_anchor", _player.global_position)
			set_meta("stuck_left", 0.8)
		else:
			var stuck_left := float(get_meta("stuck_left", 0.8)) - delta
			set_meta("stuck_left", stuck_left)
			if stuck_left <= 0.0:
				set_meta("stuck_recoveries", int(get_meta("stuck_recoveries", 0)) + 1)
				_restore_player_body()
				if _terrain:
					_player.global_position = _terrain.ground_position(_player.global_position.x, _player.global_position.z, 0.35)
				set_meta("stuck_anchor", _player.global_position)
				set_meta("stuck_left", 0.8)
	else:
		set_meta("stuck_anchor", _player.global_position)
		set_meta("stuck_left", 0.8)
	# Joystick turns the camera: it swings in behind where you run,
	# so attacking and turning never fight for the same thumb.
	if (_started or _farm_mode) and input.length() > 0.35:
		var fwd := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
		var rgt := Vector3(cos(_cam_yaw), 0, -sin(_cam_yaw))
		var wish: Vector3 = (rgt * input.x + fwd * input.y).normalized()
		var target_yaw := atan2(-wish.x, -wish.z)
		_cam_yaw = lerp_angle(_cam_yaw, target_yaw, minf(delta * 0.7, 1.0))
		_player.facing_yaw = lerp_angle(_player.facing_yaw, target_yaw, minf(delta * 12.0, 1.0))
	elif _started or _farm_mode:
		# Standing: face where the camera looks, so attacks and
		# retaliation read off the same clock. While running this
		# must not run, or it drags facing back to the lagging
		# camera every frame and the spin fights itself.
		_player.facing_yaw = lerp_angle(_player.facing_yaw, _cam_yaw, minf(delta * 12.0, 1.0))
	# Projectile snap facing wins over the movement turn while
	# Attack is held: kiting Artemis faces her target, not her
	# run direction, and the snap is not overwritten same frame.
	if _aim_snap_target != null:
		if not is_instance_valid(_aim_snap_target) or not bool(_aim_snap_target.get("alive")):
			_aim_snap_target = null
		elif _touch != null and _touch.attack_held and str(_best_weapon().mode) == "projectile":
			_snap_facing(_aim_snap_target.global_position)
	_player.move_yaw = _cam_yaw
	_player_health.invulnerable = _player.dashing or _dev_mode or _player.luigi_float_active
	if _started and _revealed and not _run_over and Input.is_action_just_pressed("jump"):
		_on_jump()
		if _sound:
			_sound.play("jump")
	if _started and _revealed and not _run_over and Input.is_action_just_pressed("dash"):
		_on_dash()
	if Input.is_action_just_pressed("attack"):
		_on_attack()
	if Input.is_action_just_pressed("craft"):
		_toggle_craft_panel()
	if Input.is_action_just_pressed("interact"):
		_toggle_use_panel()
	if Input.is_action_just_pressed("hotbar_cycle") or Input.is_action_just_pressed("hotbar_prev"):
		_cycle_weapon()
		_refresh_player_weapon()
		_refresh_hotbar()
		_show_toast("Weapon: %s" % _best_weapon().title)
	if Input.is_action_just_pressed("bag"):
		_toggle_bag_panel()
	if Input.is_action_just_pressed("skills"):
		_toggle_skill_panel()
	if Input.is_action_just_pressed("shards"):
		_toggle_use_panel()
	# Dev toggle moved off G: G is interact, both fired together.
	if OS.is_debug_build() and Input.is_key_pressed(KEY_F9) and not bool(get_meta("g_was", false)):
		_toggle_dev_mode()
	set_meta("g_was", Input.is_key_pressed(KEY_F9))
	if OS.is_debug_build():
		for i in RunConfig.ACTS.size():
			if Input.is_key_pressed(KEY_1 + i) and act != i:
				build_act(i)
	_shake = maxf(_shake - delta, 0.0)
	_tick_popups(delta)
	var shake_offset := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake * 0.35
	_update_camera(shake_offset)

var _cam_pos := Vector3.ZERO
func _update_camera(shake_offset: Vector3) -> void:
	var target := _player.global_position + Vector3(0, 1.6, 0)
	var offset := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch),
		cos(_cam_yaw) * cos(_cam_pitch)) * _cam_dist
	var desired := target + offset
	# Pull inside walls/roofs so building interiors are visible.
	var query := PhysicsRayQueryParameters3D.create(target, desired, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var d := target.distance_to(hit.position)
		desired = target + offset.normalized() * clampf(d - 0.35, 1.8, _cam_dist)
	if _cam_pos == Vector3.ZERO:
		_cam_pos = desired
	_cam_pos = _cam_pos.lerp(desired, 0.35)
	_camera.global_position = _cam_pos + shake_offset
	_camera.look_at(target)

func _unhandled_input(event: InputEvent) -> void:
	if not InputCompliance.gameplay_allowed(_panel != null and _panel.visible, _bindings_ui != null and _bindings_ui.visible):
		return
	# Last device wins the aim profile (snap vs mouse exact).
	# Motion only tracks cursor; button/key/stick flip device.
	_aim.feed(event)
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_cam_yaw -= event.relative.x * 0.0025
		_cam_pitch = clampf(_cam_pitch + event.relative.y * 0.0025, 0.08, 1.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 1.5, 6.0, 30.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 1.5, 6.0, 30.0)

## Panels: class select, craft, skills, shrine/meta. One panel, rows
## of real buttons, rebuilt each open so costs and points are live.
func _build_panel(layer: CanvasLayer) -> void:
	_panel = PanelContainer.new()
	# Anchored center with fixed offsets and a scroll body: menus
	# stay on screen at any aspect, rows scroll instead of spilling.
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	var view := get_viewport().get_visible_rect().size
	var half_w := minf(260.0, view.x * 0.46)
	var half_h := minf(310.0, view.y * 0.46)
	_panel.offset_left = -half_w
	_panel.offset_right = half_w
	_panel.offset_top = -half_h
	_panel.offset_bottom = half_h
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.09, 0.92)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	_panel.add_theme_stylebox_override("panel", style)
	_panel.visible = false
	_panel.clip_contents = true
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.process_mode = Node.PROCESS_MODE_ALWAYS
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.get_v_scroll_bar().custom_minimum_size.x = 48
	scroll.scroll_deadzone = 4
	_panel.add_child(scroll)
	_panel_box = VBoxContainer.new()
	_panel_box.add_theme_constant_override("separation", 8)
	_panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_box)

func _open_panel(title: String, panel_id: String = "") -> void:
	_close_rival_card()
	if _touch: _touch.release_all()
	var view := get_viewport().get_visible_rect().size
	var half_w := minf(260.0, view.x * 0.46)
	var half_h := minf(310.0, view.y * 0.46)
	_panel.offset_left = -half_w
	_panel.offset_right = half_w
	_panel.offset_top = -half_h
	_panel.offset_bottom = half_h
	_panel_id = panel_id
	for child in _panel_box.get_children():
		# Remove now, not queue_free alone: a pressed button left
		# in the tree until frame end keeps its pressed/loading
		# look over the rebuilt panel.
		_panel_box.remove_child(child)
		child.queue_free()
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 26)
	_panel_box.add_child(head)
	_panel.visible = true

func _panel_button(text: String, enabled: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(0, 52)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	_panel_box.add_child(button)
	return button

## Open a subpanel remembering where it came from, so its
## Back/Close returns to that panel (pause/main/hub).
func _open_from(origin: String, action: Callable) -> void:
	_pause_toolkit.open_from(origin, action)

func _return_to_origin() -> void:
	match _pause_toolkit.take_origin():
		"pause":
			_show_pause_panel()
		"main":
			_show_main_menu()
		"hub":
			_show_hub()
		_:
			_panel.visible = false
			_panel_id = ""

func _panel_close() -> void:
	if _pause_toolkit.origin != "":
		_panel_button("Back", true, _return_to_origin)
	else:
		_panel_button("Close", true, func() -> void:
			_panel.visible = false
			_panel_id = "")

func _show_main_menu() -> void:
	if _layer.get_node_or_null("TitleArt") == null:
		var art := TextureRect.new()
		art.name = "TitleArt"
		art.texture = load("res://assets/title_art.png")
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(art)
		_layer.move_child(art, 0)
	_open_panel("SCAVENGER'S GAMBIT\n\nEco-race roguelite x homestead\nFarm. Fish. Race the rival roster.\n\nSoul Shards: %d   Runs: %d   Best act: %d" % [_meta.shards, _meta.runs, _meta.best_act], "main")
	var view := get_viewport().get_visible_rect().size
	_panel.offset_left = -view.x * 0.48
	_panel.offset_right = view.x * 0.48
	_panel.offset_top = -view.y * 0.48
	_panel.offset_bottom = view.y * 0.48
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.05, 0.16, 0.55)
	style.border_color = Color(0.85, 0.65, 0.2)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	_panel_button("Continue", true, _show_hub)
	_panel_button("New Game", true, _confirm_new_game)
	_panel_button("Store", true, func() -> void:
		_open_from("main", _toggle_use_panel))
	_panel_button("Settings", true, func() -> void:
		_open_from("main", _show_settings_panel))

func _confirm_new_game() -> void:
	_open_panel("New Game?\nWipe EVERYTHING back to day 1:\nshards, relics, abilities, purchases, farm, all of it.\nThis cannot be undone.", "confirm")
	_panel_button("Yes, wipe everything", true, func() -> void:
		_meta.wipe()
		_rival_relics = _fresh_rival_relics()
		_restore_owned_relics()
		_recompute_stats(false)
		_show_toast("Day 1. Everything wiped.")
		_show_main_menu())
	_panel_button("No, keep my game", true, _show_main_menu)

func _show_hub() -> void:
	_open_panel("Homestead Hub\nClass: %s   Shards: %d\nHerbs: %d Battle Elixirs: %d Fish: %d Meals: %d Furnace: %s" % [_class_id, _meta.shards, _meta.farm_herbs, _meta.potions, _meta.fish_total(), _meta.meals, "built" if _meta.furnace else "not built"], "hub")
	_panel_button("Go to Farm (walk around)", true, _enter_farm)
	_panel_button("Play Matches", true, _show_class_select)
	_panel_button("Store", true, func() -> void:
		_open_from("hub", _toggle_use_panel))
	_panel_button("Settings", true, func() -> void:
		_open_from("hub", _show_settings_panel))
	_panel_button("Main Menu", true, func() -> void: get_tree().paused = false; get_tree().change_scene_to_file("res://game/hub.tscn"))

func _enter_farm() -> void:
	_build_homestead()
	_panel.visible = false
	_panel_id = ""
	_started = false
	_revealed = false
	_pending_class_hp = false
	if _loading_overlay: _loading_overlay.visible = false
	_farm_mode = true
	_restore_player_body()
	for r in _rivals:
		r.visible = false
	for c in _creatures:
		c.visible = false
	_player.global_position = _terrain.ground_position(0.0, 8.0, 0.1)
	_show_toast("Homestead: walk around, Craft button opens farm")

## Archetype gates single source: archetype_unlocks rows over
## meta state. Meta difficulty indices are old order
## [Normal, Hard, Nightmare, Hell]; remap wins to Diablo tiers
## [Normal, Hard, Hell, Nightmare] for feat checks.
func _diablo_wins() -> Array:
	var wins := [0, 0, 0, 0]
	var remap := {0: 0, 1: 1, 2: 2, 3: 3}
	for key in _meta.victories_by_difficulty:
		if remap.has(int(key)):
			wins[remap[int(key)]] = int(_meta.victories_by_difficulty[key])
	return wins

func _archetype_rows() -> Array:
	var wins := [0, 0, 0, 0]
	var remap := {0: 0, 1: 1, 2: 2, 3: 3}
	for key in _meta.victories_by_difficulty:
		var old_tier := int(key)
		if remap.has(old_tier):
			wins[remap[old_tier]] = int(
				_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act, "victories_by_tier": wins, "soulshard_purchases": _meta.soulshard_purchases_unlocked()}
	return ArchetypeUnlocks.rows(state, _meta.shards, _meta.unlocks)

func _archetype_row(id: String) -> Dictionary:
	for row in _archetype_rows():
		if str(row["id"]) == id:
			return row
	return {}

func _show_class_select() -> void:
	if _terrain == null:
		build_act(act)
	if _layer.get_node_or_null("TitleArt") == null:
		var art := TextureRect.new()
		art.name = "TitleArt"
		art.texture = load("res://assets/title_art.png")
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(art)
		_layer.move_child(art, 0)
	_open_panel("Scavenger's Gambit - Play Matches / Classes\nSoul Shards: %d   Runs: %d   Best act: %d" % [
		_meta.shards, _meta.runs, _meta.best_act], "class")
	for id in CLASSES:
		var info: Dictionary = CLASSES[id]
		var row := _archetype_row(id)
		var locked: bool = not _dev_mode and not bool(row.get("owned", false))
		var lock_text := ""
		if locked:
			lock_text = " [LOCKED: %s]" % (str(row["reason"])
				if str(row["reason"]) != "" else
				"unlock in Store, %d shards" % int(row["cost"]))
		_panel_button("%s: %s%s" % [info["title"], info["desc"], lock_text],
			not locked, _start_run.bind(id))
	_panel_button("✨ Endless ✨ GOLD: acts loop harder" if _endless else ("▶ Acts: four acts, Apex finale" if _meta.endless_unlocked() else "🔒 Endless: unlocks at first prestige"), _endless or _meta.endless_unlocked(), func() -> void: _endless = not _endless; _show_class_select())
	if _meta.endless_prize_pending:
		_show_endless_prize_popup()
		return
	_panel_button("God / Seeds / Difficulty", true, _show_match_settings)
	_panel_button("Back to Main Menu", true, func() -> void: get_tree().paused = false; get_tree().change_scene_to_file("res://game/hub.tscn"))

## Morning congrats popup: ten total Nightmare endless days
## survived. Sexy icons, here you go, prize is eat-anytime.
func _show_endless_prize_popup() -> void:
	_open_panel("🌅✨ CONGRATULATIONS ✨🌅\n\n🍽️💎🏆 Ten Nightmare days survived in Endless. 🏆💎🍽️\n\nHere you go: you may now eat a meal at any time,\nin matches or Endless. No more farm-only meals.\n\n🌅🍲✨ Eat when it matters, scavenger. ✨🍲🌅", "prize")
	_panel_button("🍽️ Claim: Eat Anytime Forever 💎", true, func() -> void:
		_meta.endless_prize_pending = false
		_meta.save_meta()
		if _started and not _run_over:
			_advance_act()
		else:
			_show_class_select())

func _show_match_settings() -> void:
	var d: int = _meta.difficulty
	_open_panel("Settings\nSeed %s  Dev %s\nDifficulty: %s (rewards x%.2f, enemy HP +%d%%, damage +%d%%)\n%s" % [
		RunConfig.seed_code(run_seed),
		"ASCENDED" if _dev_full else ("GOD" if _dev_mode else "OFF"),
		Meta.DIFFICULTY_NAMES[d], Meta.reward_mult(d),
		int(round((Meta.enemy_hp_mult(d) - 1.0) * 100.0)),
		int(round((Meta.enemy_damage_mult(d) - 1.0) * 100.0)),
		_meta.next_difficulty_gate_text()], "settings")
	_panel_button("Cycle Dev Mode OFF / GOD / ASCENDED", true, func() -> void: _toggle_dev_mode(); _show_match_settings())
	_panel_button("Random Seed", true, func() -> void: run_seed = randi(); build_act(act); _show_match_settings())
	for di in 4:
		var unlocked_d: bool = _dev_mode or _meta.difficulty_unlocked(di)
		_panel_button("%s Difficulty: %s%s" % ["▶" if di == d else "  ", Meta.DIFFICULTY_NAMES[di], "" if unlocked_d else " 🔒"], unlocked_d, func() -> void: _meta.difficulty = di; _meta.save_meta(); _show_match_settings())
	_panel_button("Back to Classes", true, _show_class_select)
	_panel_button("Exit to Home", true, func() -> void: _meta.save_meta(); get_tree().paused = false; get_tree().change_scene_to_file("res://game/title.tscn"))

func _toggle_dev_mode() -> void:
	if not _dev_mode:
		_dev_mode = true
		_dev_full = false
		_show_toast("Dev GOD: you cannot die, everything else normal")
	elif not _dev_full:
		_dev_full = true
		for recipe in _recipes:
			if recipe.output_weapon != null and recipe.output_weapon not in _abilities.weapons:
				_abilities.weapons.append(recipe.output_weapon)
		for id in ["wood", "stone", "iron_ore", "rope", "hide", "bandage", "meat", "cooked_meat", "herb"]:
			_bag.add(_items[id], 20)
		for relic in _relics:
			_skill_tree.grant(relic)
		_skill_tree.add_points(20)
		_meta.earn(500)
		_recompute_stats(true)
		_refresh_hotbar()
		# ASCENDED video rule: autos prime staggered near-ready, so
		# nova/volley/big shot pop in the first seconds, not at 12/8/15.
		_auto_timers = {"nova": 1.5, "volley": 2.5, "bigshot": 3.5}
		_show_toast("ASCENDED: everything plus God")
	else:
		_dev_mode = false
		_dev_full = false
		_show_toast("Dev mode OFF")

## Class starting weapon, inherent at match start, no fists:
## Artemis stone dagger, Hyperion iron chakram mid-chain.
## Idempotent: a line weapon ABOVE the starting tier means it
## is already consumed and never comes back; line tiers below
## the start (stone chakram) are stripped, never crafted.
## Other classes keep fists and never carry either starter.
func _apply_starting_weapon() -> void:
	var CW := load("res://game/class_weapons.gd")
	var starting_id: String = str(CW.STARTING.get(_class_id, ""))
	var line: Array = CW.LINES.get(_class_id, [])
	var start_idx := line.find(starting_id)
	var has_higher: bool = _abilities.weapons.any(func(w):
		return line.find(_weapon_id(str(w.title))) > start_idx)
	_abilities.weapons = _abilities.weapons.filter(func(w):
		var t := _weapon_id(str(w.title))
		if starting_id != "":
			var ti := line.find(t)
			return t != "fists" and not (ti >= 0 and ti < start_idx) \
				and not (has_higher and t == starting_id)
		return (t != "stone_dagger" or _class_id in ["climber", "phantom"]) \
			and (t not in ["stone_chakram", "iron_chakram", "mithril_chakram"]
				or _class_id == "starfall"))
	if starting_id != "" and not has_higher and not _abilities.weapons.any(func(w):
			return _weapon_id(str(w.title)) == starting_id):
		_abilities.weapons.insert(0, load("res://data/weapons/%s.tres" % starting_id))
	if starting_id == "" and not _abilities.weapons.any(func(w):
			return str(w.title) == "Fists"):
		_abilities.weapons.insert(0, load("res://data/weapons/fists.tres"))
	_sync_equipped_weapon()


## Player body live again, every start path. Death disables
## physics; a start that skipped _reset_run left physics off
## with stale velocity: character running in place, cannot
## move (Micheal). Start/reveal/farm all restore through here.
func _restore_player_body() -> void:
	if _player == null:
		return
	_player.set_physics_process(true)
	_player.visible = true
	_player.velocity = Vector3.ZERO
	_player.move_input = Vector2.ZERO
	_player.slow_mult = 1.0
	_player.remove_meta("slow_left")
	_player.remove_meta("slow_amount")
	_player.remove_meta("slow_decay")
	_player._dash_left = 0.0
	_player._lunge = Vector3.ZERO
	_player.leap_active = false
	_player.grappling = false
	_player.collision_layer = 2
	_player.collision_mask = 1
	var anim := _body_anim(_player)
	if anim != null:
		anim.reset_pose()

func _start_run(class_id: String) -> void:
	_restore_player_body()
	_run_over = false
	_player_dying = false
	# Arm transition before _started: the _process reveal-sync
	# must never reveal a run whose transition has not begun.
	_revealed = false
	_transition_stage = 0
	_transition_left = 5.0
	if _loading_overlay: _loading_overlay.visible = true
	if _loading_timer_label:
		_loading_timer_label.visible = true
		_loading_timer_label.text = "5"
	_class_id = class_id
	set_meta("revive_grace_used", false)
	_artemis_rabbit_stacks = 0
	_scoreboard.clear()
	_meta.last_class = class_id
	_player.set_class(class_id)
	_gambit = Gambit.new_state()
	_gambit["unbanked"] = _meta.unbanked_shards
	_extracted = false
	_meta.runs += 1
	_meta.save_meta()
	_panel.visible = false
	_panel_id = ""
	_started = true
	_level = maxi(_level, _start_level()) if _run_time > 0.0 else _start_level()
	_xp = 0
	for rival in _rivals:
		rival.set_meta("level", _start_level())
		rival.set_meta("xp", 0.0)
	_trap_tier = _meta.trap_tier
	for rival in _rivals:
		rival.brain.enabled = true
	for creature in _creatures:
		creature.brain.enabled = creature.kind != "bat" or _bat_hunting(creature)
	if _meta.has_unlock("supply_cache"):
		_grant_supply_cache(_bag)
	if not _meta.loadout.is_empty():
		_show_toast("Loadout ready in Farm panel: %s (unused lost on death)" % ", ".join(_meta.loadout))
	if _meta.has_unlock("herbalist"):
		_bag.add(_items["herb"], 2)
		_bag.add(_items["bandage"], 1)
	_restore_owned_relics()
	_recompute_stats(true)
	# Class HP is pending until reveal: loading reads base 100,
	# the change to class HP is the reveal trigger itself.
	_pending_class_hp = true
	_max_health = 100.0
	_health = 100.0
	_player_health.max_health = 100.0
	_player_health.health = 100.0
	_apply_starting_weapon()
	_show_toast("Artemis starts with a stone dagger. Craft the hunting bow first."
		if _class_id == "archer" else "Hyperion starts with his iron chakram. Upgrade it to mithril."
		if _class_id == "starfall" else "Everyone starts with fists. Walk up to a tree.")
	if _class_id == "monk":
		set_meta("armor_id", "leather_armor")
		set_meta("armor_step", 2)
		if _hotbar: _hotbar.set_slot(3, "leather_armor")
		_apply_armor_stats()
	_begin_act_transition(act) # Act1 launch counts too, every reload

func _craft_recipe(recipe: Resource) -> void:
	if recipe.output_weapon != null:
		var weapon_id: String = recipe.output_weapon.resource_path.get_file().get_basename()
		if not WeaponRestrictions.can_use(_class_id, weapon_id):
			return
	if _crafting.craft(recipe, _bag, _player):
		if recipe.output_weapon != null:
			var wid2: String = recipe.output_weapon.resource_path.get_file().get_basename()
			var tier := 2 if recipe.id == "ironwood_bow" else mini(int(_weapon_tiers.get(wid2, 0)) + 1, 3)
			_weapon_tiers[wid2] = tier
			# Upgrade consumes previous tier: remove every lower
			# tier of this class line and any same-id duplicate,
			# so wooden sword never survives iron sword craft.
			var CW2 := load("res://game/class_weapons.gd")
			var line2: Array = CW2.LINES.get(_class_id, [])
			var idx2 := line2.find(wid2)
			var starting_id: String = str(CW2.STARTING.get(_class_id, ""))
			_abilities.weapons = _abilities.weapons.filter(func(w):
				var t := _weapon_id(str(w.title))
				return w != recipe.output_weapon and t != wid2 and not (idx2 > 0 and t in line2.slice(0, idx2)) and not (idx2 == 0 and starting_id != "" and t == starting_id))
			var upgraded: Resource = recipe.output_weapon.duplicate()
			upgraded.damage = float(recipe.output_weapon.damage) * [1.0, 1.5, 2.2][tier - 1]
			# Title stays clean: "Sword II" broke bleed title
			# match, hotbar icon id, and duplicate checks.
			_abilities.weapons.append(upgraded)
			# Tools never equip; class weapon equips always.
			# Sync enforces fists -> highest owned line weapon.
			_sync_equipped_weapon()
		_gain_xp(6)

## Bag display lines: proper names, collected only. Empty and
## zero entries never list (Micheal bag screenshot: raw ids at
## x0 clutter, ironwood/heartwood/seeds missing entirely).
const BAG_ITEM_NAMES := [["wood", "Pine Wood"], ["ironwood", "Ironwood"],
	["heartwood", "Heartwood"], ["stone", "Stone"],
	["iron_ore", "Iron Ore"], ["mithril", "Mithril"],
	["gold_ore", "Gold Ore"], ["herb", "Grasses"],
	["rope", "Rope"], ["hide", "Hide"], ["cloth", "Cloth"],
	["bandage", "Bandage"], ["meat", "Raw Meat"],
	["cooked_meat", "Cooked Meat"]]
const SEED_NAMES := {"herb": "Herb Seed", "swift_mint": "Swift Mint Seed",
	"shadow_cap": "Shadow Cap Seed", "ember_pepper": "Ember Pepper Seed",
	"frost_mint": "Frost Mint Seed", "gold_wheat": "Gold Wheat Seed"}

func _bag_lines() -> Array[String]:
	var lines: Array[String] = []
	for row in BAG_ITEM_NAMES:
		var count: int = _bag.count(str(row[0]))
		if count > 0:
			lines.append("%s x%d" % [str(row[1]), count])
	for kind in _meta.seed_stock:
		var seed_count := int(_meta.seed_stock[kind])
		if seed_count > 0:
			var seed_name := str(SEED_NAMES.get(kind,
				str(kind).replace("_", " ").capitalize() + " Seed"))
			lines.append("%s x%d" % [seed_name, seed_count])
	if int(_meta.bait_stock.get("worm", 0)) > 0:
		lines.append("Worm Bait x%d" % int(_meta.bait_stock["worm"]))
	if int(_meta.bait_stock.get("glow_grub", 0)) > 0:
		lines.append("Glow Grub Bait x%d" % int(_meta.bait_stock["glow_grub"]))
	if _meta.fertilizer > 0:
		lines.append("Fertilizer x%d" % _meta.fertilizer)
	return lines

func _toggle_craft_panel() -> void:
	if _panel.visible and _panel_id == "craft":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	if _panel_id in ["class", "summary"] and _panel.visible:
		return
	_open_panel("Backpack", "craft")
	var tally := Label.new()
	var bag_lines := _bag_lines()
	tally.text = "\n".join(bag_lines) if not bag_lines.is_empty() else "Empty"
	tally.add_theme_font_size_override("font_size", 20)
	_panel_box.add_child(tally)
	var backpack_relics := _owned_relic_titles()
	var brl := Label.new()
	brl.text = "%s Relics: %s" % [CLASSES[_class_id]["title"], ", ".join(backpack_relics)]
	brl.add_theme_font_size_override("font_size", 20)
	if not backpack_relics.is_empty():
		_panel_box.add_child(brl)
	_panel_close()

func _toggle_skill_panel() -> void:
	if _panel.visible and _panel_id == "skill":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	if _panel_id in ["class", "summary"] and _panel.visible:
		return
	_open_panel("Skills  Lv%d  %d point%s to spend" % [_level,
		_skill_tree.points, "" if _skill_tree.points == 1 else "s"],
		"skill")
	for lv in range(2, _level + 1):
		var bl := Label.new()
		bl.text = "Lv%d: %s" % [lv, AutoLevels.boost(_class_id, lv)]
		bl.add_theme_font_size_override("font_size", 20)
		_panel_box.add_child(bl)
	if _class_id == "monk":
		var pl := Label.new()
		pl.text = "Passive: Born Leather (leather armor inherent)"
		pl.add_theme_font_size_override("font_size", 20)
		_panel_box.add_child(pl)
	# Skill spend (P0): points were earnable but unspendable, the
	# panel showed auto-boost text only and _unlock_skill had no
	# UI caller. Every class-allowed tree skill is a real button:
	# lit only when points, prereqs, and the level gate all pass;
	# owned reads owned; denied-for-class never renders.
	var spendable: Array = []
	for skill in _skill_tree.all_skills():
		if str(skill.get("pool")) == "tree" \
				and SkillMatrix.allowed(_class_id, str(skill.id)):
			spendable.append(skill)
	spendable.sort_custom(func(a: Resource, b: Resource) -> bool:
		return _skill_gate(a) < _skill_gate(b))
	for skill in spendable:
		var owned: bool = _skill_tree.is_unlocked(str(skill.id))
		var gate := _skill_gate(skill)
		var can: bool = not owned and _level >= gate \
			and _skill_tree.can_unlock(skill)
		var label := "%s%s  Lv%d  %d pt - %s" % [
			"✓ " if owned else "", str(skill.title), gate,
			int(skill.cost), str(skill.description)]
		var target: Resource = skill
		_panel_button(label, can, func() -> void:
			_unlock_skill(target))
	var rl := Label.new()
	var owned_relics := _owned_relic_titles()
	rl.text = "%s Relics: %s" % [CLASSES[_class_id]["title"], ", ".join(owned_relics) if not owned_relics.is_empty() else "none yet"]
	rl.add_theme_font_size_override("font_size", 20)
	_panel_box.add_child(rl)
	_panel_close()

func _skill_gate(skill: Resource) -> int:
	return SkillMatrix.level_for(str(skill.id), _class_id)

## Lit means act: a point banked for a gated skill is not ready.
func _skill_ready() -> bool:
	for skill in _skill_tree.available():
		if SkillMatrix.allowed(_class_id, str(skill.id)) \
				and _skill_tree.can_unlock(skill) \
				and _level >= _skill_gate(skill):
			return true
	return false

func _unlock_skill(skill: Resource) -> void:
	# The gate lives here, not only on the button: any caller,
	# present or future, meets the same level rule. Class spirit
	# too: a denied skill (Atlas nimble/crit/speed) never spends.
	if not SkillMatrix.allowed(_class_id, str(skill.id)):
		return
	if _level < _skill_gate(skill):
		return
	if _skill_tree.unlock(skill):
		_recompute_stats(false)
		_show_toast("Learned %s" % skill.title)
		var origin := _pause_toolkit.origin
		_toggle_skill_panel()
		_pause_toolkit.origin = origin
		_toggle_skill_panel()

func _toggle_pause_panel() -> void:
	if _panel.visible and _panel_id == "pause":
		_resume_from_pause()
		return
	_show_pause_panel()

func _show_pause_panel() -> void:
	_pause_toolkit.clear_origin()
	_open_panel("Paused", "pause")
	for entry in _pause_toolkit.pause_entries({
			"resume": _resume_from_pause,
			"bag": _toggle_bag_panel, "craft": _toggle_craft_panel,
			"skills": _toggle_skill_panel, "store": _toggle_use_panel,
			"settings": _show_settings_panel,
			"main_menu": func() -> void:
				_panel.visible = false
				_panel_id = ""
				get_tree().paused = false
				get_tree().change_scene_to_file("res://game/hub.tscn"),
			"exit": func() -> void:
				_meta.save_meta()
				_panel.visible = false
				_panel_id = ""
				get_tree().paused = false
				get_tree().change_scene_to_file("res://game/title.tscn")}):
		_panel_button(str(entry[0]), true, entry[1])

## Resume only hides the panel: _process flips tree.paused
## and snaps facing to the look direction on that tick.
func _resume_from_pause() -> void:
	_pause_toolkit.clear_origin()
	_panel.visible = false
	_panel_id = ""

## Settings from pause/main/hub: the real SettingsUI (volume
## parity with title/hub). Origin was set by _open_from;
## Back/Close returns there via _return_to_origin.
func _show_settings_panel() -> void:
	if _pause_toolkit.origin == "" and _panel_id in ["pause", "main", "hub"]:
		_pause_toolkit.origin = _panel_id
	_panel.visible = false
	_open_settings_ui()

func _open_settings_ui() -> void:
	_pause_toolkit.open_settings(_settings_res)

func _build_homestead() -> void:
	if get_node_or_null("Homestead"):
		return
	var root := Node3D.new()
	root.name = "Homestead"
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(root)
	var specs := [
		[Vector3(-10, 0.2, -6), Vector3(8, 0.4, 6), Color(0.15, 0.35, 0.65)],
		[Vector3(10, 0.3, -6), Vector3(8, 0.6, 6), Color(0.35, 0.22, 0.12)],
		[Vector3(10, 1.5, 6), Vector3(4, 3, 4), Color(0.8, 0.35, 0.1)],
		[Vector3(-10, 2, 6), Vector3(6, 4, 5), Color(0.55, 0.4, 0.25)],
	]
	for spec in specs:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = spec[1]
		mesh.mesh = box
		mesh.position = spec[0] + Vector3(0, _terrain.height_at(spec[0].x, spec[0].z) if _terrain else 0, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = spec[2]
		mesh.material_override = mat
		root.add_child(mesh)
	for i in 12:
		var sprout := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 0.3
		cone.height = 1.0
		sprout.mesh = cone
		var px := 7.0 + float(i % 4) * 2.0
		var pz := -8.0 + float(i / 4) * 2.0
		sprout.position = Vector3(px, (_terrain.height_at(px, pz) if _terrain else 0) + 1.0, pz)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.3, 0.85, 0.35)
		sprout.material_override = smat
		root.add_child(sprout)

func _clear_act_buffs() -> void:
	# Food and battle elixir share the clock (Micheal
	# 2026-12-16/18): act changes keep both while their time
	# runs, _end_run death clears both. Only the loadout meal
	# affix is act-scoped, and _apply_food_buff re-derives it.
	_apply_food_buff()
	_apply_elixir_buff()
	_class_zones.clear()
	_star_timer = 8.0
	_break_player_stealth()
	_phantom_veil = 0.0
	_apply_player_stealth_visual()
	_healer_grace = 0

func _consumable_damage_bonus() -> float:
	return _meal_damage_bonus + _elixir_damage_bonus

## "of_embers +16%" -> 0.16. Unknown or empty affix -> 0.
func _affix_pct(affix: String) -> float:
	var at := affix.find("+")
	if at < 0:
		return 0.0
	return float(affix.substr(at + 1).trim_suffix("%")) / 100.0

## Tiered food buff, matches only, until death or last act.
func _apply_food_buff() -> void:
	if _meta.active_food != "" and not _meta.active_food_death_only \
			and int(Time.get_unix_time_from_system()) >= _meta.active_food_until:
		_meta.active_food = ""
		_meta.save_meta()
	var e := Foods.effect(_meta.active_food)
	_meal_damage_bonus = float(e["damage"])
	_meal_heal_bonus = float(e["heal"])
	_meal_haste = float(e["haste"])

## Battle elixir buff from the persistent clock. Expired base
## elixirs clear; ad-extended ones run until death.
func _apply_elixir_buff() -> void:
	if _meta.battle_elixir_active():
		_elixir_damage_bonus = 0.15
		_elixir_haste = 0.15
	else:
		if _meta.active_elixir_until > 0 \
				and not _meta.active_elixir_death_only:
			_meta.clear_battle_elixir()
			_meta.save_meta()
		_elixir_damage_bonus = 0.0
		_elixir_haste = 0.0

func _eat_food(tier: String) -> void:
	if int(_meta.food_stock.get(tier, 0)) <= 0:
		_show_toast("No %s in stock. Craft it at the furnace." % tier)
		return
	_meta.food_stock[tier] = int(_meta.food_stock[tier]) - 1
	_meta.active_food = tier
	_meta.active_food_death_only = _meta.meal_double_ready
	_meta.active_food_until = int(Time.get_unix_time_from_system()) \
		+ Foods.duration_sec(_meta.meal_double_ready)
	_meta.meal_double_ready = false
	_meta.save_meta()
	_apply_food_buff()
	_heal_player(_max_health * 0.2)
	_show_toast(Foods.describe(tier, _meta.active_food_doubled))
	_panel.visible = false

## One food buff at a time, this act: eating replaces the old affix.
func _apply_meal() -> void:
	_meal_damage_bonus = 0.0
	_meal_heal_bonus = 0.0
	_meal_haste = 0.0
	var pct := _affix_pct(_meta.meal_affix)
	if _meta.meal_affix.begins_with("of_embers") or _meta.meal_affix.begins_with("of_thorns") or _meta.meal_affix.begins_with("of_ash"):
		_meal_damage_bonus = pct
	elif _meta.meal_affix.begins_with("of_haste"):
		_meal_haste = pct
	elif _meta.meal_affix.begins_with("of_fortune"):
		_meal_damage_bonus = pct * 0.5
		_meal_heal_bonus = pct * 0.5
	else:
		_meal_heal_bonus = pct
	_heal_player(_max_health * 0.2)
	_show_toast("Meal buff this act: %s." % (
		_meta.meal_affix if _meta.meal_affix != "" else "healing only"))
	_panel.visible = false

## Battle elixir: +15% damage, +15% haste, heal 30%, on the
## food clock (25 min, ad 75 then death only). Every potion
## is a battle elixir; drinking again refreshes, never stacks.
## of_the_furnace meal affix raises the heal, cap after multiplier
## is the health bar itself.
func _apply_potion() -> void:
	var started: Dictionary = _meta.start_battle_elixir()
	_meta.save_meta()
	_apply_elixir_buff()
	_recompute_stats(false)
	_heal_player(_max_health * 0.3 * (1.0 + _meal_heal_bonus))
	_show_toast("Battle elixir: +15%% damage, +15%% haste, heal. %s" % (
		"75 min, removed only by death" if bool(started["death_only"])
		else "25 min"))
	_panel.visible = false

## Use one loaded slot in-match. Unused slots are lost on death
## (_end_run clears the loadout); farm stock stays safe.
func _use_loadout(kind: String) -> void:
	var at: int = _meta.loadout.find(kind)
	if at < 0 or not _started:
		return
	if kind in ["potion", "meal"] and not _consumable_ready():
		_show_toast("Consumable cooldown.")
		return # refusal never consumes
	_meta.loadout.remove_at(at)
	_meta.save_meta()
	if kind == "potion":
		_start_consumable_gcd()
		_apply_potion()
	elif kind == "meal":
		_start_consumable_gcd()
		_apply_meal()

func _show_farm() -> void:
	_build_homestead()
	var now := int(Time.get_unix_time_from_system())
	var FarmRules := preload("res://game/farm_rules.gd")
	var ticked: Array = FarmRules.tick(now, _meta.farm_timestamp, _meta.farm_carry_sec, FarmRules.BASE_CAP_SEC)
	_meta.farm_herbs += int(ticked[0])
	_meta.farm_carry_sec = int(ticked[1])
	_meta.farm_timestamp = now
	_meta.save_meta()
	_open_panel("Homestead Farm\nHerbs: %d   Battle Elixirs: %d\nMatches feed the farm. Farm feeds matches." % [_meta.farm_herbs, _meta.potions], "farm")
	_panel_button("Walk Around Farm", true, _enter_farm)
	var storage_bits: Array[String] = []
	for id in Meta.HEIRLOOMS:
		if _meta.storage_count(id) > 0 or _meta.has_heirloom(id):
			storage_bits.append("%s %d/%d%s" % [id, _meta.storage_count(id),
				int(Meta.HEIRLOOMS[id]["need"]),
				" (%s)" % Meta.HEIRLOOMS[id]["title"] if _meta.has_heirloom(id) else ""])
	_panel_button("Farm storage: %s" % (", ".join(storage_bits) if not storage_bits.is_empty() else "empty - win a run carrying crafted weapons"),
		false, func() -> void: pass)
	_panel_button("Tend plots (offline growth, 8h cap)", false, func() -> void:
		_meta.farm_herbs += 3
		_meta.save_meta()
		_show_farm())
	_panel_button("Brew battle elixir (3 herbs -> 1 battle elixir)", _meta.farm_herbs >= 3, func() -> void:
		_meta.farm_herbs -= 3
		_meta.potions += 1
		_meta.save_meta()
		_show_farm())
	_panel_button("Drink battle elixir (+15% damage, +15% haste, heal, 25 min)", _meta.potions > 0 and _started, func() -> void:
		_meta.potions -= 1
		_meta.save_meta()
		_apply_potion())
	_panel_button("Build Furnace (4 iron from matches)", not _meta.furnace and _bag.count("iron_ore") >= 4, func() -> void:
		_bag.remove("iron_ore", 4)
		_meta.furnace = true
		_meta.save_meta()
		_show_farm())
	_panel_button("Cook meal at Furnace (1 fish)", _meta.furnace and _meta.fish_total() > 0, func() -> void:
		_meta.take_fish()
		_meta.meals += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = _meta.runs * 7919 + _meta.meals * 104729
		_meta.meal_affix = "of_embers +%d%%" % rng.randi_range(12, 20) if rng.randf() < 0.5 else "of_the_furnace +%d%%" % rng.randi_range(15, 25)
		_meta.save_meta()
		_show_farm())
	_panel_button("Eat meal (one food buff, this act) affix %s" % _meta.meal_affix, _meta.meals > 0 and _started, func() -> void:
		_meta.meals -= 1
		_meta.save_meta()
		_apply_meal())
	if _meta.endless_food_bonus:
		for tier in Foods.ORDER:
			var food_tier: String = tier
			_panel_button("Eat %s anytime (x%d) - %s" % [
				str(Foods.TIERS[food_tier]["title"]),
				int(_meta.food_stock.get(food_tier, 0)),
				Foods.describe(food_tier, _meta.meal_double_ready)],
				int(_meta.food_stock.get(food_tier, 0)) > 0 and _started,
				func() -> void: _eat_food(food_tier))
	_panel_button("Use loadout battle elixir (%d loaded)" % _meta.loadout.count("potion"),
		_started and _meta.loadout.has("potion"), _use_loadout.bind("potion"))
	_panel_button("Use loadout meal (%d loaded) affix %s" % [_meta.loadout.count("meal"), _meta.meal_affix],
		_started and _meta.loadout.has("meal"), _use_loadout.bind("meal"))
	_panel_button("Load battle elixir into loadout (%d/3)" % _meta.loadout.size(), _meta.potions > 0 and _meta.loadout.size() < 3, func() -> void:
		_meta.potions -= 1
		_meta.loadout.append("potion")
		_meta.save_meta()
		_show_farm())
	_panel_button("Load meal into loadout (%d/3) affix %s" % [_meta.loadout.size(), _meta.meal_affix], _meta.meals > 0 and _meta.loadout.size() < 3, func() -> void:
		_meta.meals -= 1
		_meta.loadout.append("meal")
		_meta.save_meta()
		_show_farm())
	_panel_button("Back to Main Menu", true, _show_class_select)
	_panel_close()

func _toggle_bag_panel() -> void:
	if _panel.visible and _panel_id == "bag":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	_open_panel("Bag", "bag")
	var bag_relics := _owned_relic_lines()
	if not bag_relics.is_empty():
		_panel_button("%s Relics (%d):" % [CLASSES[_class_id]["title"], bag_relics.size()], false, func() -> void: pass)
		for line in bag_relics:
			_panel_button(line, false, func() -> void: pass)
	var lines := _bag_lines()
	if lines.is_empty() and bag_relics.is_empty():
		_panel_button("Empty", false, func() -> void: pass)
	for line in lines:
		_panel_button(line, false, func() -> void: pass)
	if _bag.count("bandage") > 0:
		_panel_button("Use bandage: instant 20%% heal (x%d)" % _bag.count("bandage"), true, _use_bandage)
	if _bag.count("cooked_meat") > 0:
		_panel_button("Eat cooked meat: 50%% heal over 12s (x%d)" % _bag.count("cooked_meat"), true, _use_cooked_meat)
	_panel_close()

func _toggle_use_panel() -> void:
	if _panel.visible and _panel_id == "use":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	if _panel_id in ["class", "summary"] and _panel.visible:
		return
	# Relics are portal-granted only; no shrine choice.
	if true:
		_open_panel("Store - Soul Shards: %d" % _meta.shards, "use")
		for row in _archetype_rows():
			if str(row["id"]) in ["shield", "archer"]:
				continue
			var class_btn := _panel_button("Unlock %s (%d shards)%s%s" % [row["title"],
				int(row["cost"]), "  owned" if row["owned"] else "",
				"  [%s]" % str(row["reason"])
					if str(row["reason"]) != "" else ""],
				bool(row["can_unlock"]),
				_buy_archetype.bind(str(row["id"])))
			# Ready light: green when buyable now, gold owned.
			if bool(row["owned"]):
				class_btn.modulate = Color(1.0, 0.85, 0.45)
			elif bool(row["can_unlock"]):
				class_btn.modulate = Color(0.55, 1.0, 0.6)
			if false:
				class_btn.modulate = Color(1.0, 0.85, 0.45)
		for id in Meta.UNLOCKS:
			if id.begins_with("class_"):
				continue
			var info: Dictionary = Meta.UNLOCKS[id]
			var owned: bool = _meta.has_unlock(id)
			var feat_tier := int(info.get("feat_tier", -1))
			var wins: Array = _diablo_wins()
			var feat_ok: bool = feat_tier < 0 or _meta.soulshard_purchases_unlocked() or (feat_tier < wins.size() and int(wins[feat_tier]) >= 1)
			var afford: bool = not owned and feat_ok and _meta.shards >= int(info["cost"])
			var store_btn := _panel_button("%s (%d shards): %s%s" % [info["title"], info["cost"],
				info["desc"], "  owned" if owned else "  [Beat %s]" % ["Normal", "Hard", "Hell"][feat_tier] if not feat_ok else ""],
				afford, _buy_unlock.bind(id))
			if afford:
				store_btn.modulate = Color(0.55, 1.0, 0.6)
			elif owned:
				store_btn.modulate = Color(1.0, 0.85, 0.45)
	_panel_close()

## Active relics: this run's five. Another class shows only
## its one prestige kept relic. Old forever-collections are
## archived in meta.class_relics, inactive.
func _owned_relic_ids(class_id: String = "") -> Array:
	var owner := _class_id if class_id == "" else class_id
	if owner == _class_id and not _run_relics.is_empty():
		return _run_relics.duplicate()
	var kept: Dictionary = _meta.kept_relic_for(owner)
	return [str(kept["id"])] if not kept.is_empty() else []

func _owned_relic_titles() -> Array:
	var out: Array = []
	var owned := _owned_relic_ids()
	for relic in _relics:
		if relic.id in owned: out.append(relic.title)
	return out

func _relic_level(relic_id: String) -> int:
	var kept: Dictionary = _meta.kept_relic_for(_class_id)
	return int(kept.get("level", 1)) if str(kept.get("id", "")) == relic_id else 1

func _owned_relic_lines() -> Array:
	var out: Array = []
	var by_id := _relics_by_id()
	for id in _owned_relic_ids():
		var relic: Resource = by_id.get(str(id))
		if relic != null:
			out.append("%s Lv%d [%s]: %s" % [relic.title,
				_relic_level(str(id)), RelicSynergy.tag_of(str(id)),
				relic.description])
	return out

func _sync_relic_tree() -> void:
	for relic in _relics:
		if relic.id in _run_relics:
			_skill_tree.grant(relic)
		else:
			_skill_tree.revoke(relic.id)
	_recompute_stats(false)

## Run start: bring in the one prestige kept relic for this
## character, counting toward the five. Nothing else carries.
func _restore_owned_relics() -> void:
	_meta.migrate_legacy_relics(_class_id)
	var kept: Dictionary = _meta.kept_relic_for(_class_id)
	_run_relics = [str(kept["id"])] if not kept.is_empty() else []
	_sync_relic_tree()

## Grant into the run, cap five, unique. Never saved: only the
## Act 4 victory retain choice writes meta.
func _grant_relic(relic: Resource) -> bool:
	if relic == null or relic.id in _run_relics \
			or _run_relics.size() >= RelicSynergy.PLAYER_RELIC_CAP:
		return false
	_run_relics.append(relic.id)
	_sync_relic_tree()
	return true

func _remove_run_relic(relic_id: String) -> bool:
	if relic_id not in _run_relics:
		return false
	_run_relics.erase(relic_id)
	_sync_relic_tree()
	return true

## Double options, synergy aligned (Micheal): two random
## relics, first aligned to class tag or a tag already owned.
func _draw_relic_options() -> Array:
	var pool: Array = []
	for relic in _relics:
		if relic.id not in _run_relics:
			pool.append(relic.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = RunConfig.derive_seed(run_seed, act) + 31337 \
		+ _run_relics.size() * 104729 + _meta.runs * 7919 + hash(_class_id)
	var ids := RelicSynergy.draw_two_options(pool, _run_relics, _class_id, rng)
	var by_id := _relics_by_id()
	var out: Array = []
	for id in ids:
		out.append(by_id[str(id)])
	return out

func _draw_relic() -> Resource:
	var options := _draw_relic_options()
	return options[0] if not options.is_empty() else null

## End-of-act relic screen: animated cards, name, description,
## OK take / swap any at five / Delete / Continue. The next
## act hotloads behind the countdown only after the choice,
## with the usual cleanup in the transition.
func _show_relic_screen(after: Callable) -> void:
	_relic_options = _draw_relic_options()
	_relic_screen_after = after
	if _relic_options.is_empty():
		_show_toast("Relic pool complete. Onward.")
		after.call()
		return
	_open_panel("Relic %d/%d - choose one" % [_run_relics.size(),
		RelicSynergy.PLAYER_RELIC_CAP], "relic")
	_panel.offset_top = -250.0
	_panel.offset_bottom = 250.0
	_relic_cards.clear()
	_relic_reveal = DraftReveal.new()
	add_child(_relic_reveal)
	_relic_reveal.start(_relic_options.size())
	for i in _relic_options.size():
		var relic: Resource = _relic_options[i]
		var aligned := RelicSynergy.tag_of(relic.id) == \
			str(RelicSynergy.ARCHETYPE_TAG.get(_class_id, "")) \
			or int(RelicSynergy.count_tags(_run_relics).get(
				RelicSynergy.tag_of(relic.id), 0)) >= 1
		var card := _panel_button("%s [%s]%s\n%s" % [relic.title,
			RelicSynergy.tag_of(relic.id),
			" synergy" if aligned else "", relic.description],
			true, _choose_relic_option.bind(i))
		card.custom_minimum_size.y = 84
		_relic_cards.append(card)
	_panel_button("Delete both", true, _finish_relic_screen)
	_panel_button("Continue", true, _finish_relic_screen)

func _choose_relic_option(index: int) -> void:
	if index < 0 or index >= _relic_options.size():
		return
	if _relic_reveal and not _relic_reveal.all_revealed():
		_relic_reveal.tick(10.0)
	var relic: Resource = _relic_options[index]
	if _run_relics.size() < RelicSynergy.PLAYER_RELIC_CAP:
		_grant_relic(relic)
		if _meta.has_unlock("shrine_mastery"):
			_heal_player(_max_health)
		_show_toast("OK: %s gained." % relic.title)
		_finish_relic_screen()
		return
	# Five total: swap any one out for the new relic.
	_open_panel("Five relics - swap one for %s\n%s" % [relic.title,
		relic.description], "relic_swap")
	var by_id := _relics_by_id()
	for id in _run_relics.duplicate():
		var old: Resource = by_id[str(id)]
		_panel_button("Swap out %s Lv%d [%s]" % [old.title,
			_relic_level(str(id)), RelicSynergy.tag_of(str(id))],
			true, _swap_relic.bind(str(id), relic.id))
	_panel_button("Delete %s" % relic.title, true, _finish_relic_screen)
	_panel_button("Continue", true, _finish_relic_screen)

func _swap_relic(old_id: String, new_id: String) -> void:
	_remove_run_relic(old_id)
	_grant_relic(_relics_by_id()[new_id])
	_show_toast("Swapped in %s." % str(_relics_by_id()[new_id].title))
	_finish_relic_screen()

func _finish_relic_screen() -> void:
	_relic_options = []
	_relic_cards.clear()
	if _relic_reveal and is_instance_valid(_relic_reveal):
		_relic_reveal.queue_free()
	_relic_reveal = null
	_panel.visible = false
	_panel_id = ""
	var after := _relic_screen_after
	_relic_screen_after = Callable()
	if after.is_valid():
		after.call()

## Act 4 victory: retain ONE of the five as this character's
## prestige kept relic, saved immediately. Then the weekly
## upgrade offer: one relic, one class, once per week.
func _show_retain_screen() -> void:
	_open_panel("Victory - retain ONE relic for %s" % \
		CLASSES[_class_id]["title"], "relic_retain")
	var by_id := _relics_by_id()
	for id in _run_relics.duplicate():
		var relic: Resource = by_id[str(id)]
		_panel_button("Retain %s Lv%d [%s]\n%s" % [relic.title,
			_relic_level(str(id)), RelicSynergy.tag_of(str(id)),
			relic.description], true, _retain_choice.bind(str(id)))
	if _run_relics.is_empty():
		_panel_button("Continue", true, func() -> void: _end_run(true))

func _retain_choice(relic_id: String) -> void:
	var kept: Dictionary = _meta.retain_relic(_class_id, relic_id)
	_meta.save_meta() # victory saved: death cannot take it now
	_show_toast("Retained %s Lv%d for %s." % [
		str(_relics_by_id()[relic_id].title),
		int(kept.get("level", 1)), CLASSES[_class_id]["title"]])
	var week: String = _meta.season_week
	if _meta.weekly_upgrade_available(week) \
			and int(kept.get("level", 1)) < RelicSynergy.RELIC_LEVEL_CAP:
		_open_panel("Weekly upgrade: one relic, one class, once a week.\n%s Lv%d -> Lv%d: stats +25%%, behavior grows at Lv3 and Lv5." % [
			str(_relics_by_id()[relic_id].title),
			int(kept.get("level", 1)), int(kept.get("level", 1)) + 1],
			"relic_upgrade")
		_panel_button("OK - upgrade %s" % str(_relics_by_id()[relic_id].title),
			true, func() -> void:
				var lvl: int = _meta.upgrade_kept_relic(_class_id, week)
				_meta.save_meta()
				_show_toast("Upgraded to Lv%d. Next upgrade next week." % lvl)
				_end_run(true))
		_panel_button("Delete - save upgrade for another class",
			true, func() -> void: _end_run(true))
		_panel_button("Continue", true, func() -> void: _end_run(true))
	else:
		_end_run(true)

func _buy_archetype(id: String) -> void:
	var wins := [0, 0, 0, 0]
	var remap := {0: 0, 1: 1, 2: 2, 3: 3}
	for key in _meta.victories_by_difficulty:
		if remap.has(int(key)):
			wins[remap[int(key)]] = int(
				_meta.victories_by_difficulty[key])
	var state := {"classes_won": _meta.classes_won,
		"best_act": _meta.best_act, "victories_by_tier": wins, "soulshard_purchases": _meta.soulshard_purchases_unlocked()}
	var outcome := ArchetypeUnlocks.buy(state, _meta.shards,
		_meta.unlocks, id)
	if bool(outcome.get("applied", false)):
		_meta.shards = int(outcome["shards_after"])
		var grant := str(outcome["unlock_id"])
		if grant == "":
			grant = "class_" + id
		if grant not in _meta.unlocks:
			_meta.unlocks.append(grant)
		_meta.save_meta()
		_show_toast("Unlocked %s" % id.capitalize())
		_recompute_stats(false)
	else:
		_show_toast(str(outcome.get("reason", "Locked.")))
	_toggle_use_panel()
	_toggle_use_panel()

func _buy_unlock(id: String) -> void:
	if _meta.buy_unlock(id):
		var reveal := UnlockReveal.new()
		add_child(reveal)
		reveal.trigger(id, str(Meta.UNLOCKS[id]["title"]))
		reveal.finished.connect(reveal.queue_free)
		_show_toast("Unlocked %s" % Meta.UNLOCKS[id]["title"])
		_recompute_stats(false)
	var origin := _pause_toolkit.origin
	_toggle_use_panel()
	_pause_toolkit.origin = origin
	_toggle_use_panel()

func _consumable_ready() -> bool:
	return Time.get_ticks_msec() >= _consumable_ready_at

func _start_consumable_gcd() -> void:
	_consumable_ready_at = Time.get_ticks_msec() + int(HealRules.GCD_SECONDS * 1000.0)
	if _hotbar and _hotbar.has_method("start_gcd"):
		_hotbar.start_gcd()

func _use_bandage() -> void:
	if not _consumable_ready():
		_show_toast("Consumable cooldown.")
		return
	if _bag.remove("bandage", 1):
		_start_consumable_gcd()
		var heal_mult := 1.0 + _effect("heal_mult") + (0.5 if _class_id == "healer" else 0.0)
		_heal_player(HealRules.bandage_heal(_max_health, heal_mult))
		_show_toast("Bandaged +20%.")
	_panel.visible = false

func _use_cooked_meat() -> void:
	if not _consumable_ready():
		_show_toast("Consumable cooldown.")
		return
	if _bag.remove("cooked_meat", 1):
		_start_consumable_gcd()
		_meat_hot_left = HealRules.MEAT_SECONDS
		_show_toast("Eating: 50% heal over 12s.")
	_panel.visible = false

func _tick_meat_hot(delta: float) -> void:
	if _meat_hot_left <= 0.0 or _run_over:
		return
	var step := minf(delta, _meat_hot_left)
	_meat_hot_left -= step
	var heal_mult := 1.0 + _effect("heal_mult")
	_heal_player(HealRules.meat_tick(_max_health, step, heal_mult))

func _effect(name: String) -> float:
	# Auto-level boosts apply here, one modular fold: every
	# consumer of _effect reads skill tree + relics + the
	# class auto-boosts earned up to the current level.
	var total: float = _skill_tree.effect_total(name) \
		+ AutoLevels.effect(_class_id, _level, name)
	## Synergy tier bonus on top of the relics' own effects, which
	## the tree already counted. Same tags rivals build with.
	var owned: Array = []
	for relic in _relics:
		if _skill_tree.is_unlocked(relic.id):
			owned.append(relic.id)
	# Prestige kept relic level scales its stats: the tree
	# counted level 1, add the level delta on top.
	var level_delta := 0.0
	var kept: Dictionary = _meta.kept_relic_for(_class_id)
	if not kept.is_empty() and str(kept["id"]) in _run_relics:
		var relic: Resource = _relics_by_id().get(str(kept["id"]))
		if relic != null:
			level_delta = float(relic.effects.get(name, 0.0)) \
				* (RelicSynergy.level_mult(int(kept.get("level", 1))) - 1.0)
	return total + level_delta + float(RelicSynergy.synergy_bonus(owned).get(name, 0.0))

## Leveled kept relic behavior: proc rate, extra targets,
## radius, blades, heal cap grow at Lv3 and Lv5.
func _relic_behavior() -> Dictionary:
	var kept: Dictionary = _meta.kept_relic_for(_class_id)
	if kept.is_empty() or str(kept["id"]) not in _run_relics:
		return RelicSynergy.behavior("", 1)
	return RelicSynergy.behavior(str(kept["id"]), int(kept.get("level", 1)))

## Mobility gates (Micheal): levels 1-2 normal dash (3s CD)
## and normal jump (no CD) for every class, player and NPC.
## Level 3 unlocks the class dash, level 5 the class jump;
## icons swap then. Class dash cooldowns in seconds:
const CLASS_DASH_COOLDOWNS := {"shield": 3.0, "archer": 8.0,
	"climber": 0.5, "bomber": 8.0, "mage": 1.0, "healer": 10.0,
	"phantom": 30.0, "monk": 2.0, "starfall": 1.2, "grunt": 3.0}

## Live rabbits inside the 10m bond radius, capped at 3.
## Horizontal distance: a rabbit on the slope beside her counts
## the same as one on flat ground at the same map distance.
func _artemis_rabbit_stack_count(at: Vector3) -> int:
	var stacks := 0
	for creature in _creatures:
		if not is_instance_valid(creature) \
				or creature.kind != "rabbit" or not creature.alive:
			continue
		var flat := Vector2(creature.global_position.x - at.x,
			creature.global_position.z - at.z)
		if flat.length() <= ARTEMIS_RABBIT_RADIUS:
			stacks += 1
			if stacks >= ARTEMIS_RABBIT_MAX_STACKS:
				break
	return stacks

static func _artemis_rabbit_mult(stacks: int) -> float:
	return 1.0 + ARTEMIS_RABBIT_BONUS \
		* float(clampi(stacks, 0, ARTEMIS_RABBIT_MAX_STACKS))

## Refresh the player's stacks from the live rabbit positions.
## Recompute only on a stack change, so movement and attack
## cadence track rabbits arriving, leaving, or dying without
## paying a full stat recompute every frame.
func _tick_artemis_rabbit_bonus() -> void:
	var stacks := _artemis_rabbit_stack_count(_player.global_position) \
		if _class_id == "archer" and _started \
		and _player_health.health > 0.0 else 0
	if stacks != _artemis_rabbit_stacks:
		_artemis_rabbit_stacks = stacks
		_recompute_stats(false)

func _apply_mobility() -> void:
	if _player_attacker:
		_player_attacker.cooldown_override = MONK_SWING_CD \
			if _class_id == "monk" else 0.0
		_player_attacker.base_cooldown_mult = \
			1.0 / _artemis_rabbit_mult(_artemis_rabbit_stacks) \
			if _class_id == "archer" else 1.0
	var class_dash := _level >= CLASS_DASH_LEVEL
	var class_jump := _level >= CLASS_JUMP_LEVEL
	# Jump traits: plain until level 5.
	_player.float_mult = (0.12 if _class_id in ["archer", "healer"] else 1.5 if _class_id == "shield" else 0.25) if class_jump else 0.25
	_player.jump_speed_mult = (1.8 if _class_id == "shield" else 1.414 if _class_id == "healer" else 1.0) if class_jump else 1.0
	_player.air_jumps = (2 if _class_id in ["climber", "monk", "phantom"] else 1) if class_jump else 1
	# Dash traits: plain 3s dash until level 3.
	_player.dash_time_mult = (2.0 if _class_id in ["monk", "archer"] else 1.0) if class_dash else 1.0
	_player.dash_reverse = class_dash and _class_id == "archer"
	_player.dash_up_walls = class_dash and _class_id == "climber"
	_player.dash_speed_mult = (1.5 if _class_id == "monk" else 1.0) if class_dash else 1.0
	if class_dash:
		_player.dash_cooldown_mult = float(CLASS_DASH_COOLDOWNS.get(_class_id, 1.0)) \
			* (0.7 if _meta.has_unlock("swift_boots") and _class_id not in ["shield", "archer", "phantom"] else 1.0) \
			* (1.0 if _class_id in ["shield", "archer", "phantom"] else clampf(1.0 + _effect("dash_cooldown"), 0.3, 1.0))
	else:
		# Player DASH_COOLDOWN base is 1.0s; mult 3 = 3s flat.
		_player.dash_cooldown_mult = NORMAL_DASH_COOLDOWN / _player.DASH_COOLDOWN
	if _touch:
		_touch.dash_class_unlocked = class_dash
		_touch.jump_class_unlocked = class_jump or _class_id == "archer"
		_touch.locked["dash"] = false
		_touch.locked["jump"] = false

## NPC mobility, same gates: normal dash 3s and normal jump
## levels 1-2; class dash cooldown at 3, class jump rule at 5
## (archer/mage/bomber jump button is their class ability, so
## plain jumping stops, same as the player classes).
func _apply_rival_mobility(rival: Node3D, archetype: String, level: int) -> void:
	var cd := NORMAL_DASH_COOLDOWN if level < CLASS_DASH_LEVEL else float(CLASS_DASH_COOLDOWNS.get(archetype, 3.0))
	rival.dash_cooldown = cd
	rival.auto_dash_cooldown = cd
	if rival.attacker:
		rival.attacker.cooldown_override = MONK_SWING_CD \
			if archetype == "monk" else 0.0
		rival.attacker.base_cooldown_mult = \
			1.0 / _artemis_rabbit_mult(
				_artemis_rabbit_stack_count(rival.global_position)) \
			if archetype == "archer" else 1.0
	rival.abilities.can_dash = true
	rival.abilities.can_jump = archetype != "archer" and (level < CLASS_JUMP_LEVEL or archetype not in ["mage", "bomber"])
	rival.abilities.can_climb = level >= CLASS_JUMP_LEVEL \
		and archetype in ["climber", "phantom"]

## The supply cache the player can buy: 7 wood, 6 grasses,
## 4 stone, 1 meat. One table, player and rivals identical.
func _grant_supply_cache(bag: Node) -> void:
	var cache: Dictionary = SUPPLY_CACHE_TIER2 if _meta.bundle_owned else SUPPLY_CACHE
	for id in cache:
		bag.add(_items[id], int(cache[id]))

func _recompute_stats(full_heal: bool) -> void:
	var old_max := _max_health
	_max_health = 100.0 + _effect("max_health")
	if _class_id == "shield":
		_max_health += 40.0
	elif _class_id == "climber":
		_max_health -= 10.0
	elif _class_id == "mage":
		_max_health -= 30.0
	elif _class_id == "archer":
		_max_health -= 20.0
	elif _class_id == "bomber":
		_max_health -= 35.0
	elif _class_id == "healer":
		_max_health -= 25.0
	elif _class_id == "starfall":
		_max_health -= 40.0
	elif _class_id == "phantom":
		_max_health -= 30.0
	if _meta.has_unlock("iron_skin"):
		_max_health += 15.0
	_max_health *= 1.0 + _effect("max_health_pct")
	_max_health = maxf(_max_health, 20.0)
	_player_health.max_health = _max_health
	_player_health.health = _max_health if full_heal else clampf(
		_player_health.health + (_max_health - old_max), 1.0, _max_health)
	_health = _player_health.health
	_apply_mobility()
	var climb_rule := ClimbRules.rule_for(_class_id)
	_player.allow_climb = bool(climb_rule["can_climb"]) and _level >= CLASS_JUMP_LEVEL
	_player.climb_speed = float(climb_rule["climb_speed"])
	_player.floor_max_angle = deg_to_rad(float(climb_rule["floor_angle_deg"])) # terrain all levels; wall climb stays level 5
	_player.speed_mult = (1.25 if _class_id == "climber" else 1.15 if _class_id == "phantom" else 0.90 if _class_id == "shield" else ARTEMIS_SPEED_MULT if _class_id == "archer" else 0.80 if _class_id == "bomber" else 1.15 if _class_id == "starfall" else 1.0) \
		* (_artemis_rabbit_mult(_artemis_rabbit_stacks) \
			if _class_id == "archer" else 1.0) \
		* (1.0 + _effect("move_speed")) * (1.0 + _meal_haste + _elixir_haste) \
		* (STEALTH_SPEED_MULT if _player_stealthed() else 1.0)
	# dash_cooldown_mult is owned by _apply_mobility above.
	var crit := CritTable.row("player", _class_id,
		str(_equipped.title) if _equipped != null else "")
	_abilities.crit_chance = float(crit["chance"]) + _effect("crit_chance")
	_abilities.crit_mult = float(crit["mult"]) + _effect("crit_mult")
	_abilities.back_attack_bonus = maxf(_effect("ambush") - 1.0, 0.0) + _effect("deadeye_back") + (1.0 if _class_id == "climber" else 1.5 if _class_id == "phantom" else 0.0)
	_abilities.projectile_speed_scale = (1.5 if _class_id in ["mage", "archer", "starfall"] else 1.0) * (1.0 + _effect("projectile_speed"))
	_player_attacker.secondary_damage_scale = 1.0 + _effect("secondary_damage")
	_abilities.dash_chance = _effect("dash_chance")
	_abilities.crouch_crit = _effect("crouch_crit") > 0.0
	_abilities.thorns = _effect("thorns") > 0.0
	_abilities.ambush = _effect("ambush") > 0.0
	_abilities.armor = 1.0 + _effect("armor") + (3.0 if _class_id == "shield" else 0.0)
	_apply_armor_stats()
	_player_health.dodge_chance = clampf((0.30 if _class_id == "phantom" else 0.25 if _class_id == "climber" else 0.0) + _effect("elusive_bonus"), 0.0, 0.60)
	_player_health.back_damage_mult = 0.5 if _class_id == "climber" else 1.0
	_player_health.back_immune = _class_id == "shield"
	var shield_want := _effect("shield") + (20.0 if _class_id == "mage" else 0.0)
	_player_health.shield_refill_delay = 10.0 if _class_id == "shield" else 15.0
	if shield_want > _player_health.shield_max:
		_player_health.add_shield(shield_want - _player_health.shield_max)
	if _class_id == "shield":
		for rival in _rivals:
			var entry: Dictionary = _meta.rival_state.get(rival.rival_name, {})
			if str(entry.get("disposition", "")) == "friend" and rival.alive and rival.health_node:
				var friend_bubble := 20.0 + _effect("bulwark_friend_bubble")
				rival.health_node.shield_max = maxf(rival.health_node.shield_max, friend_bubble)
				rival.health_node.shield = maxf(rival.health_node.shield, friend_bubble) # friendly_bubble
				if rival.get_node_or_null("bubble_visual") == null:
					var bubble := MeshInstance3D.new()
					bubble.name = "bubble_visual"
					var sphere := SphereMesh.new()
					sphere.radius = 1.2
					sphere.height = 2.4
					bubble.mesh = sphere
					var bmat := StandardMaterial3D.new()
					bmat.albedo_color = Color(0.4, 0.8, 1.0, 0.25)
					bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					bubble.material_override = bmat
					bubble.position = Vector3(0, 1.2, 0)
					rival.add_child(bubble)

func _gain_xp(amount: int, at: Vector3 = Vector3.INF) -> void:
	# XP drops as green orbs, magnet to player. Bounded: at cap the
	# oldest orb is recycled to where the XP was earned, amount
	# merged, instead of growing nodes (lag root). Merging into a
	# distant oldest orb in place froze the bar: earned XP was
	# hostage to an orb across the map (Atlas level 4 stall).
	var origin: Vector3 = _player.global_position if at == Vector3.INF else at
	if _xp_orbs.size() >= 32:
		var entry: Dictionary = _xp_orbs.pop_front()
		entry["amount"] = int(entry["amount"]) + amount
		var recycled: Node3D = entry["node"]
		if is_instance_valid(recycled):
			recycled.global_position = origin + Vector3(
				_rng.randf_range(-1.5, 1.5), 0.6, _rng.randf_range(-1.5, 1.5))
		_xp_orbs.append(entry)
		return
	var left := amount
	while left > 0:
		var chunk: int = mini(left, 10)
		left -= chunk
		if _xp_orbs.size() >= 32:
			_gain_xp(chunk + left, origin)
			return
		var orb := MeshInstance3D.new()
		# Shared mesh/material: per-orb sphere+material was churn.
		if _xp_orb_mesh == null:
			_xp_orb_mesh = SphereMesh.new()
			_xp_orb_mesh.radius = 0.16
			_xp_orb_mesh.height = 0.32
			_xp_orb_mesh.radial_segments = 10
			_xp_orb_mesh.rings = 6
			_xp_orb_mat = StandardMaterial3D.new()
			_xp_orb_mat.albedo_color = Color(0.3, 1.0, 0.35)
			_xp_orb_mat.emission_enabled = true
			_xp_orb_mat.emission = Color(0.2, 0.9, 0.25)
		orb.mesh = _xp_orb_mesh
		orb.material_override = _xp_orb_mat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.scale = Vector3.ONE * ((0.12 + float(chunk) * 0.02) / 0.16)
		add_child(orb)
		orb.global_position = origin + Vector3(_rng.randf_range(-1.5, 1.5), 0.6, _rng.randf_range(-1.5, 1.5))
		_xp_orbs.append({"node": orb, "amount": chunk})
	return

## Auto-farm: walk up to a node and swings happen. The right tool
## swings faster; fists work, slowly. No clicking a tree.
func _nearest_node(from: Vector3, kinds: Array = []) -> Node3D:
	var best: Node3D = null
	var best_dist := 1e9
	for node in _nodes:
		if node.depleted() or (not kinds.is_empty() and node.kind not in kinds):
			continue
		var dist := from.distance_to(node.global_position)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best

## Mining nodes: pickaxe country, gold included (Micheal:
## Lilith checked her dagger before mining gold despite owning
## a pickaxe, because gold was missing from every mine list).
const MINING_NODE_KINDS := ["rock", "iron", "gold"]
func _farm_swing_seconds(abilities: Resource, node_kind: String) -> float:
	var want := "chop" if node_kind == "tree" else \
		"mine" if node_kind in MINING_NODE_KINDS else ""
	if want != "":
		for weapon in abilities.weapons:
			if str(weapon.kind) == want:
				return 0.35
	return 0.45

## Micheal law: default always fists, upgrading through weapons
## period. Equipped is ALWAYS the highest class-line weapon
## owned, else the class starting weapon (Artemis stone dagger,
## no fists), else fists. Axe/pickaxe tools only, never equipped.
static func _weapon_id(title: String) -> String:
	var id := title.to_lower().replace(" ", "_")
	return {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(id, id)

func _best_weapon() -> Resource:
	var CW := load("res://game/class_weapons.gd")
	var line: Array = CW.LINES.get(_class_id, [])
	for i in range(line.size() - 1, -1, -1):
		for weapon in _abilities.weapons:
			if _weapon_id(str(weapon.title)) == line[i]:
				return weapon
	var starting_id: String = str(CW.STARTING.get(_class_id, ""))
	if starting_id != "":
		for weapon in _abilities.weapons:
			if _weapon_id(str(weapon.title)) == starting_id:
				return weapon
	for weapon in _abilities.weapons:
		if str(weapon.title) == "Fists":
			return weapon
	for weapon in _abilities.weapons:
		if str(weapon.kind) not in ["chop", "mine"]:
			return weapon
	return _equipped

## Sync equipped/attacker/held/hotbar to the law weapon. During
## farming the attacker holds the tool; equipped stays weapon.
func _sync_equipped_weapon() -> void:
	var weapon := _best_weapon()
	if weapon == null:
		return
	_equipped = weapon
	if not _farming:
		_player_attacker.weapon = weapon
	if _hotbar:
		_hotbar.set_slot(0, _weapon_id(str(weapon.title)))
	_refresh_player_weapon()
	_refresh_hotbar()

func _has_title(abilities: Resource, title: String) -> bool:
	for weapon in abilities.weapons:
		if str(weapon.title) == title:
			return true
	return false

func _cycle_weapon() -> void:
	var weapons: Array = _abilities.weapons
	_equipped = weapons[(weapons.find(_best_weapon()) + 1) % weapons.size()]

## Healer / Starfall / Phantom tick. Sanctuary heals and burns,
## Starfall drops a star on the toughest foe in the facing arc,
## Phantom veil decays. Zones expire on their own clock.
func _in_class_zone(kind: String, at: Vector3) -> bool:
	for zone in _class_zones:
		if str(zone["kind"]) == kind and Vector2(at.x, at.z).distance_to(
				Vector2(zone["pos"].x, zone["pos"].z)) <= float(zone["radius"]):
			return true
	return false

func _healer_kill_grace(at: Vector3) -> void:
	if _class_id != "healer" or not _in_class_zone("sanctuary", at):
		return
	_healer_grace += 1
	_heal_player(_max_health * 0.05)
	if _healer_grace >= 5:
		_healer_grace -= 5
		_player._dash_cooldown = 0.0

func _tick_new_classes(delta: float) -> void:
	_phantom_veil = maxf(_phantom_veil - delta, 0.0)
	_apply_player_stealth_visual()
	for c in _creatures:
		if is_instance_valid(c) and bool(c.get_meta("summoned", false)) and c.alive:
			c.visible = not _player_stealthed()
	_trap_cooldown = maxf(_trap_cooldown - delta, 0.0)
	for i in range(_class_zones.size() - 1, -1, -1):
		var zone: Dictionary = _class_zones[i]
		zone["left"] = float(zone["left"]) - delta
		if float(zone["left"]) <= 0.0:
			_class_zones.remove_at(i)
			continue
		_class_zones[i] = zone
		if str(zone["kind"]) == "fire":
			_burst(zone["pos"] + Vector3(0, 0.5, 0), Color(1.0, 0.45, 0.1), 2, 3.0)
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(zone["pos"]) < float(zone["radius"]):
					foe.health_node.take_hit({"damage": 6.0 * delta, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true})
		if str(zone["kind"]) in ["rope_trap", "vines_trap"]:
			# Armed instantly; triggers once, then consumed.
			# Player trap catches rivals, rival trap catches
			# the player. Rope: one target, 90% for 2s.
			# Vines: every rival in the vicinity, graded
			# 90% -> 10% over 5s (slow_decay in creature tick).
			var vines := str(zone["kind"]) == "vines_trap"
			if str(zone.get("owner", "player")) == "player":
				var caught: Array = []
				for rival in _rivals:
					if not is_instance_valid(rival) or not rival.alive:
						continue
					var d: float = rival.global_position.distance_to(zone["pos"])
					if vines and d <= VINES_AOE_RADIUS:
						caught.append(rival)
					elif not vines and d <= float(zone["radius"]):
						caught.append(rival)
						break
				var triggered := false
				for rival in caught:
					if rival.global_position.distance_to(zone["pos"]) <= float(zone["radius"]):
						triggered = true
						break
				if triggered:
					for rival in caught:
						rival.set_meta("slow_left",
							VINES_SLOW_TIME if vines else ROPE_TRAP_SLOW_TIME)
						rival.set_meta("slow_amount", ROPE_TRAP_SLOW)
						rival.set_meta("slow_decay", vines)
					_ring(zone["pos"] + Vector3(0, 0.2, 0),
						Color(0.35, 0.85, 0.35) if vines else Color(0.8, 0.6, 0.3),
						VINES_AOE_RADIUS if vines else ROPE_TRAP_TRIGGER_RADIUS)
					_class_zones.remove_at(i)
					continue
			elif _player.global_position.distance_to(zone["pos"]) <= float(zone["radius"]):
				_player.set_meta("slow_left",
					VINES_SLOW_TIME if vines else ROPE_TRAP_SLOW_TIME)
				_player.set_meta("slow_amount", ROPE_TRAP_SLOW)
				_player.set_meta("slow_decay", vines)
				_class_zones.remove_at(i)
				continue
		if str(zone["kind"]) == "sanctuary":
			if _in_class_zone("sanctuary", _player.global_position):
				var heal := _max_health * 0.03 * delta
				var room: float = _max_health - _player_health.health
				_heal_player(minf(heal, room))
				if heal > room:
					# Overheal becomes shield, capped at 30 total.
					var want := minf(30.0, _player_health.shield + heal - room)
					if want > _player_health.shield:
						_player_health.add_shield(want - _player_health.shield)
				_health = _player_health.health
			for foe in _foe_candidates(_player):
				if Vector2(foe.global_position.x, foe.global_position.z).distance_to(
						Vector2(zone["pos"].x, zone["pos"].z)) <= float(zone["radius"]):
					foe.health_node.take_hit({"damage": 8.0 * delta, "kind": "blunt",
						"mode": "melee", "team": "player", "from": _player, "chain": true})
	if _class_id != "starfall":
		return
	_star_timer -= delta
	if _star_timer > 0.0:
		return
	var eclipse := phase == "eclipse"
	_star_timer = 5.0 if eclipse else 10.0 if phase == "day" else 8.0
	var forward := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
	var best: Node3D = null
	for foe in _foe_candidates(_player):
		var to_foe: Vector3 = foe.global_position - _player.global_position
		to_foe.y = 0.0
		if to_foe.length() > 24.0 or to_foe.length() < 0.01:
			continue
		if forward.dot(to_foe.normalized()) < 0.0:
			continue
		if best == null or foe.health_node.health > best.health_node.health:
			best = foe
	if best == null:
		_star_timer = 1.0
		return
	var radius := 4.5 if eclipse else 3.5
	var damage := 50.0 if eclipse else 25.0 if phase == "day" else 35.0
	var at: Vector3 = best.global_position
	for foe in _foe_candidates(_player):
		if foe.global_position.distance_to(at) <= radius:
			foe.health_node.take_hit({"damage": damage, "kind": "blunt",
				"mode": "projectile", "team": "player", "from": _player, "chain": true})
	_class_zones.append({"pos": at, "left": 6.0 if eclipse else 4.0,
		"radius": radius, "kind": "starlight"})
	_ring(at + Vector3(0, 0.3, 0), Color(0.85, 0.8, 1.0), radius)
	_burst(at + Vector3(0, 2.5, 0), Color(0.85, 0.8, 1.0), 64, 9.0)
	if _sound:
		_sound.play_at("explode", at)

## Auto-farm: walk up and the Attacker swings at the node. Kind
## multipliers make axe chop and pickaxe mine bite harder.
## Player swing clock: Wukong 0.15 in hand, stretched by an
## enemy Wukong melee slow on the player (attack speed -30%),
## shortened by Artemis rabbit stacks (+10% attack speed each,
## cap 3). This gate, not just the Attacker wait, is what the
## held-attack cadence actually feels.
func _swing_cooldown(weapon: Resource) -> float:
	var base: float = MONK_SWING_CD if _class_id == "monk" \
		else float(weapon.cooldown)
	if _class_id == "archer":
		base /= _artemis_rabbit_mult(_artemis_rabbit_stacks)
	if float(_player.get_meta("monk_melee_slow_left", 0.0)) > 0.0:
		base /= MONK_MELEE_SLOW_MULT
	return base

func _is_monk_body(body: Variant) -> bool:
	if body == _player:
		return _class_id == "monk"
	return body != null and is_instance_valid(body) \
		and str(body.get_meta("archetype", "")) == "monk"

## Serpent kick slow: movement halved. Melee slow: movement
## and attack speed -30%. Separate metas so they stack
## (0.5 x 0.7 movement) instead of overwriting each other.
func _apply_monk_kick_slow(foe: Node3D) -> void:
	foe.set_meta("monk_kick_slow_left", MONK_SLOW_TIME)

func _apply_monk_melee_slow(foe: Node3D) -> void:
	foe.set_meta("monk_melee_slow_left", MONK_SLOW_TIME)

func _monk_uppercut() -> void:
	if _class_id != "monk" or not _started or _run_over:
		return
	if float(get_meta("monk_stomp_cooldown", 0.0)) > 0.0:
		return
	set_meta("monk_stomp_cooldown", MONK_FOF_CD)
	_monk_aoe(MONK_FOF_RADIUS * (1.0 + 0.5 * _effect("stomp_shockwave")), 40.0 * (1.0 + _effect("fists_of_fury")), "FISTS OF FURY")

## Clamp one FSK flight step: map bound, terrain-height cap,
## structure obstacles. Returns {pos, blocked}: blocked means
## map edge or obstacle stopped the flight, land there.
func _clamp_monk_kick_flight(from: Vector3, to: Vector3) -> Dictionary:
	var pos := to
	var blocked := false
	var clamped_x := clampf(pos.x, -MAP_BOUND, MAP_BOUND)
	var clamped_z := clampf(pos.z, -MAP_BOUND, MAP_BOUND)
	if clamped_x != pos.x or clamped_z != pos.z:
		blocked = true
	pos.x = clamped_x
	pos.z = clamped_z
	# Obstacles: swept segment vs structure anchor circles, so a
	# 21 m/s kick cannot tunnel a hut between physics steps.
	# Starting inside a circle (kick launched beside a structure)
	# does not trap him: only entering from outside blocks.
	var a := Vector2(from.x, from.z)
	var b := Vector2(pos.x, pos.z)
	for anchor in _structure_anchors:
		var c: Vector2 = anchor
		if a.distance_to(c) <= MONK_KICK_OBSTACLE_RADIUS:
			continue
		var ab := b - a
		var len2 := ab.length_squared()
		var t := 0.0 if len2 <= 0.0001 else clampf(
			(c - a).dot(ab) / len2, 0.0, 1.0)
		if (a + ab * t).distance_to(c) <= MONK_KICK_OBSTACLE_RADIUS \
				and b.distance_to(c) <= MONK_KICK_OBSTACLE_RADIUS:
			# Stop at the exact segment-circle entry point.
			var rel := a - c
			var qa := len2
			var qb := 2.0 * rel.dot(ab)
			var qc := rel.length_squared() \
				- MONK_KICK_OBSTACLE_RADIUS * MONK_KICK_OBSTACLE_RADIUS
			var disc := maxf(qb * qb - 4.0 * qa * qc, 0.0)
			var entry_t := clampf((-qb - sqrt(disc)) / (2.0 * qa),
				0.0, 1.0) if qa > 0.0001 else 0.0
			var edge := a + ab * entry_t
			pos.x = edge.x
			pos.z = edge.y
			blocked = true
			break
	# Height: low flight over terrain, follows map height down
	# slopes and up them, never sky-launched, never sunk.
	if _terrain:
		var ground: float = _terrain.height_at(pos.x, pos.z)
		pos.y = clampf(pos.y, ground + 0.1,
			ground + MONK_KICK_MAX_HEIGHT)
	return {"pos": pos, "blocked": blocked}

func _tick_monk_landing(delta: float) -> void:
	if _class_id != "monk" or not _started or _run_over:
		return
	var pending := float(get_meta("monk_dash_landing", 0.0))
	if pending > 0.0:
		# Fly-through: corridor as wide as the launch/landing
		# AoE (diameter), swept segment last tick to now so a
		# fast dash cannot tunnel past an enemy unslowed.
		var from: Vector3 = get_meta("monk_kick_from",
			_player.global_position)
		var flight := _clamp_monk_kick_flight(from,
			_player.global_position)
		_player.global_position = flight["pos"]
		if _player.velocity.y > 0.0:
			_player.velocity.y = 0.0
		_monk_kick_corridor(from, _player.global_position)
		set_meta("monk_kick_from", _player.global_position)
		pending = 0.0 if bool(flight["blocked"]) else pending - delta
		set_meta("monk_dash_landing", pending)
		if pending <= 0.0:
			_monk_aoe(MONK_KICK_RADIUS, 20.0 * (1.0 + _effect("roundhouse")), "ROUNDHOUSE", true)
	set_meta("monk_stomp_cooldown", maxf(float(get_meta("monk_stomp_cooldown", 0.0)) - delta, 0.0))
	var airborne := not _player.is_on_floor()
	set_meta("monk_was_airborne", airborne)

## Enemies the serpent kick passes through: horizontal
## distance to the swept segment within the AoE radius
## (corridor width = AoE diameter). Slow only, no damage;
## launch and landing carry the damage.
func _monk_kick_corridor(from: Vector3, to: Vector3) -> void:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var ab := b - a
	var len2 := ab.length_squared()
	for foe in _foe_candidates(_player):
		var fp := Vector2(foe.global_position.x,
			foe.global_position.z)
		var t := 0.0 if len2 <= 0.0001 else clampf(
			(fp - a).dot(ab) / len2, 0.0, 1.0)
		if fp.distance_to(a + ab * t) <= MONK_KICK_RADIUS:
			_apply_monk_kick_slow(foe)

func _monk_aoe(radius: float, damage: float, _label: String,
		kick: bool = false) -> void:
	var hit_any := false
	for foe in _foe_candidates(_player):
		if foe.global_position.distance_to(_player.global_position) < radius:
			if kick:
				_apply_monk_kick_slow(foe)
			foe.health_node.take_hit({"damage": damage, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true})
			hit_any = true
	if true:
		_ring(_player.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.7, 0.3), radius)
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.3), 64, 9.0)
		_player.spin_offset = TAU
		_player.press_attack()
		Input.vibrate_handheld(40)
		if _sound:
			_sound.play_at("swing", _player.global_position)

## One farm swing presentation, every vegetation kind:
## face the node, arm swing completes on the farm interval,
## swing indicator arc at vegetation height for the full
## interval. Instant farm used to bypass Attacker entirely,
## so arms moved with no indicator (Micheal correction).
func _play_farm_swing(tool: Resource, node: Node3D,
		interval: float, indicator_only: bool = false) -> void:
	_snap_facing(node.global_position)
	var anim := _body_anim(_player)
	if anim != null and anim.has_method("play_farm"):
		anim.play_farm(tool, interval)
	if indicator_only:
		var dir: Vector3 = node.global_position - _player.global_position
		var at := node.global_position + Vector3(0,
			0.55 if node.kind == "herb" else 1.0, 0)
		_player_attacker.show_swing_indicator(tool, dir, interval, at)

func _farm_tool_for(node: Node3D) -> Resource:
	var hand_tool: Resource = null
	for weapon in _abilities.weapons:
		if str(weapon.mode) != "projectile":
			hand_tool = weapon
			break
	if hand_tool == null:
		return null
	if node.kind == "herb" or _class_id == "monk":
		return hand_tool
	for weapon in _abilities.weapons:
		if str(weapon.mode) == "projectile":
			continue
		if node.kind == "tree" and str(weapon.kind) == "chop":
			return weapon
		if node.kind in MINING_NODE_KINDS and str(weapon.kind) == "mine":
			return weapon
	var best := _best_weapon()
	return best if str(best.mode) != "projectile" else hand_tool

func _auto_farm() -> void:
	if not _started or _run_over:
		return
	if _touch != null and _touch.attack_held:
		return
	var node := _nearest_node(_player.global_position)
	if node == null or _player.global_position.distance_to(node.global_position) > 2.2:
		if _farming:
			_farming = false
			_sync_equipped_weapon()
		return
	var tool := _farm_tool_for(node)
	if tool == null:
		return # no projectile farms anything, ever
	_snap_facing(node.global_position)
	if _class_instant_farms(node):
		if _farm_cooldown > 0.0:
			return
		if _farming:
			_farming = false
			_sync_equipped_weapon()
		_farm_cooldown = 0.35
		_play_farm_swing(tool, node, 0.35, true)
		_player.press_attack()
		_instant_farm_node(node)
		return
	if str(tool.title) == "Fists" and _class_id != "monk" and node.kind != "herb" and (node.kind not in ["tree", "rock"] or int(node.get_meta("tier", 1)) > 1):
		return # fists only pine, stone, and grasses hand cut
	if not _farming:
		_pre_farm_weapon = _equipped
		_farming = true
	_player_attacker.weapon = tool
	_refresh_player_weapon() # tool out only while farming
	_refresh_hotbar()
	if _farm_cooldown > 0.0:
		return # farm swing speed, not weapon cooldown speed
	_player_attacker.damage_scale = 30.0 if _class_id == "monk" else 1.0
	var interval: float = (0.35 if str(tool.kind) in ["chop", "mine"] or _class_id == "monk" or node.kind == "herb" else 0.45) * (1.8 if node.has_meta("ironwood") else 1.0)
	var dir: Vector3 = node.global_position - _player.global_position
	var at := node.global_position + Vector3(0,
		0.55 if node.kind == "herb" else 1.0, 0)
	if _player_attacker.attack_farm(dir, interval, at):
		_farm_cooldown = interval
		_play_farm_swing(tool, node, interval)
		_player.press_attack()

## Auto-attack: hold Attack, Attacker auto-aims nearest enemy in
## reach, bow shoots real projectiles with drop and lead.
func _try_attack() -> void:
	if not _started or _run_over or _transition_stage >= 0 or _attack_cooldown > 0.0:
		return
	var weapon: Resource = _best_weapon()
	if _class_id in ["healer", "mage"] and str(weapon.title) != "Fists":
		_attack_cooldown = 0.1
		var dps := float(weapon.damage) * float(get_meta("auto_damage_mult", 1.0)) / maxf(float(weapon.cooldown), 0.01)
		var tick := dps * 0.1 * (0.5 if _class_id == "mage" else 1.0)
		# Laser snap reads camera forward like projectiles, sticky
		# while held; facing_yaw cone missed side targets entirely
		# (video: foe on screen, no laser). Reach is weapon reach.
		var fwd := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
		var best_foe: Node3D = AimSnap.select(_aim.device,
			_player.global_position, fwd, float(weapon.reach),
			_foe_candidates(_player), _rivals, false, _aim_snap_target)
		_aim_snap_target = best_foe
		if best_foe != null:
			_snap_facing(best_foe.global_position)
		for creature in _creatures:
			if is_instance_valid(creature) and creature.kind == "beast":
				var to_rat: Vector3 = creature.global_position - _player.global_position
				if to_rat.length() < 14.0 and fwd.dot(to_rat.normalized()) > 0.7:
					creature.set_meta("charmed", true)
					creature.set_meta("charm_until", Time.get_ticks_msec() / 1000.0 + 0.3)
					creature.health_node.health = minf(creature.health_node.max_health, creature.health_node.health + tick * 0.5)
		var beam_color := Color(0.5, 0.85, 1.0) if _class_id == "mage" else Color(0.4, 1.0, 0.55)
		var beam_from := _player.global_position + Vector3(0, 1.2, 0)
		if best_foe != null:
			if _class_id == "mage":
				best_foe.set_meta("merlin_dot_stacks", mini(5, int(best_foe.get_meta("merlin_dot_stacks", 0)) + 1))
			best_foe.health_node.take_hit({"damage": tick, "kind": "beam", "mode": "beam", "team": "player", "from": _player})
			_beam_cylinder(beam_from, best_foe.global_position + Vector3(0, 1.0, 0), beam_color)
		else:
			# Attack held always lasers, target or not: visible beam
			# down camera forward, no damage, never farms anything.
			_beam_cylinder(beam_from, beam_from + fwd * float(weapon.reach), beam_color)
		_player_attacker.mark_attacking(0.15)
		_player.press_attack()
		return
	_attack_cooldown = _swing_cooldown(weapon)
	_player_attacker.weapon = weapon
	var class_damage := 0.0
	if _class_id == "mage":
		class_damage = -0.25 if str(weapon.mode) == "melee" else 0.30
	elif _class_id == "starfall":
		class_damage = -0.50 if str(weapon.mode) == "melee" else 0.40
	elif _class_id == "healer":
		class_damage = -0.20
	# Lilith opener: first weapon swing from stealth (or shadow
	# step stab window) gets full backstab + crouch crit bonus
	# guaranteed, any angle, no crouch posture. Veil double on
	# top when stealthed. Flags ride the swing to contact frame.
	var lilith_opener: bool = _class_id == "phantom" and (_phantom_veil > 0.0 or float(get_meta("stab_boost_until", 0.0)) > Time.get_ticks_msec() / 1000.0)
	if _class_id == "phantom" and _phantom_veil > 0.0:
		# Veil strike x2 (auto L5) stacks on the stealth double.
		class_damage += 1.0 + _effect("veil_strike")
	if lilith_opener:
		_player_attacker.next_hit_flags = {"force_back": true, "force_crit": true}
	if _in_class_zone("starlight", _player.global_position):
		class_damage += 0.20
	_player_attacker.damage_scale = float(get_meta("auto_damage_mult", 1.0)) + _effect("damage") + _consumable_damage_bonus() + float(_skill_tree.unlocked_skills().size()) * 0.02 + (2.0 if _class_id == "monk" and str(_best_weapon().title) == "Fists" else 0.0) + class_damage
	# Projectile snap reads camera forward, not movement facing:
	# kiting sideways/backwards, facing is the run direction and
	# the cone missed the chaser on screen (Artemis snap poor).
	var forward := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw)) if str(weapon.mode) == "projectile" else Vector3(-sin(_player.facing_yaw), 0, -cos(_player.facing_yaw))
	# Hyperion chakram returns to player position damaging any
	# hostile hit, both passes. Returning Favor heirloom:
	# return pass double damage.
	_player.set_meta("chakram_return_mult",
		2.0 if _meta.has_heirloom("chakram") else 1.0)
	var fired: bool = _player_attacker.attack(_player_aim(weapon, forward))
	if lilith_opener:
		if fired:
			set_meta("stab_boost_until", 0.0)
			_break_player_stealth()
		else:
			_player_attacker.next_hit_flags = {}
	if fired and bool(get_meta("blink_crit_ready", false)):
		set_meta("blink_crit_ready", false)
		_recompute_stats(false)
	if fired and _sound:
		_sound.play("firecracker_fuse" if str(weapon.title) == "Firecracker" else "bomb_fuse" if str(weapon.title) in ["Iron Bomb", "Cluster Bomb"] else "rocket_whoosh" if str(weapon.title) == "Mithril Rocket" else "shoot" if str(weapon.mode) == "projectile" else "swing")
	if str(weapon.title) in ["Firecracker", "Iron Bomb", "Cluster Bomb", "Mithril Rocket"]:
		_pose("bomb_drop", 0.35)
	_player.press_attack()

## Player aim: nearest enemy inside a forward cone, else camera
## forward. Attacker.aim picks any direction, which made the bow
## shoot sideways at whatever stood nearest.
func _player_aim(weapon: Resource, forward: Vector3) -> Vector3:
	var candidates: Array = []
	for rival in _rivals:
		if rival.alive and not _body_stealthed(rival):
			candidates.append(rival)
	for creature in _creatures:
		if creature.alive and creature.kind != "turret":
			candidates.append(creature)
	var melee := str(weapon.mode) == "melee"
	if AimSnap.profile_for(_aim.device) == "mouse" and _camera:
		# PC exact: tight cone around the cursor ray, else the
		# shot goes exactly at the clicked point. No lead.
		var ray_origin := _camera.project_ray_origin(_aim.mouse_pos)
		var ray_dir := _camera.project_ray_normal(_aim.mouse_pos)
		var pick_m := AimSnap.select(_aim.device, _player.global_position,
			ray_dir, float(weapon.reach), candidates, _rivals, melee)
		if pick_m != null:
			_snap_facing(pick_m.global_position)
			return _player_attacker.lead(
				pick_m.global_position + Vector3(0, 1.0, 0), weapon)
		var point := AimSnap.click_point(ray_origin, ray_dir,
			_player.global_position.y + 0.8)
		_snap_facing(point)
		return _player_attacker.lead(point, weapon)
	# Touch / pad / keyboard: snap to a target in the cone,
	# intercept lead, facing snaps with the shot and sticks.
	var pick := AimSnap.select(_aim.device, _player.global_position,
		forward, float(weapon.reach), candidates, _rivals, melee,
		_aim_snap_target if not melee else null)
	if pick == null:
		if not melee:
			_aim_snap_target = null
		return (forward + Vector3.UP * 0.06).normalized()
	if not melee:
		_aim_snap_target = pick
	_snap_facing(pick.global_position)
	return _player_attacker.lead(pick.global_position + Vector3(0, 1.0, 0)
		+ AimSnap.lead_offset(_aim.device, _player.global_position,
			pick, weapon, float(_abilities.get("projectile_speed_scale"))), weapon)

func _snap_facing(point: Vector3) -> void:
	var to := point - _player.global_position
	to.y = 0.0
	if to.length() > 0.1:
		_player.facing_yaw = atan2(-to.x, -to.z)

func _body_anim(body: Node3D) -> Node:
	return body.get_node_or_null("LimbAnim") if body != null else null

func _disable_body(body: Node3D) -> void:
	if body.get("brain") != null:
		body.brain.enabled = false
	body.set_physics_process(false)
	for child in body.get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)

func _enable_body(body: Node3D) -> void:
	body.set_physics_process(true)
	for child in body.get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", false)
	if body.get("brain") != null and _started:
		body.brain.enabled = true

## Readable explosion art: colored burst plus expanding ring.
## Nova used to call _blood, so the god-mode video showed red
## splatter where the explosion should read. Never again.
func _beam_cylinder(from: Vector3, to: Vector3, color: Color) -> void:
	# Bounded pool: beam classes fire every tick; allocating a mesh,
	# material and timer per tick was act-long growth.
	var entry: Dictionary = {}
	for e in _beam_pool:
		if float(e.get("left", 0.0)) <= 0.0 and is_instance_valid(e.get("node")):
			entry = e; break
	if entry.is_empty():
		if _beam_pool.size() >= 16: return
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new(); cyl.top_radius = 0.15; cyl.bottom_radius = 0.15; cyl.height = 1.0
		mesh.mesh = cyl
		mesh.material_override = StandardMaterial3D.new()
		add_child(mesh)
		entry = {"node": mesh, "left": 0.0}
		_beam_pool.append(entry)
	var beam: MeshInstance3D = entry["node"]
	var mat: StandardMaterial3D = beam.material_override
	mat.albedo_color = color; mat.emission_enabled = true; mat.emission = color; mat.emission_energy_multiplier = 2.5; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.visible = true
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.global_position = (from + to) * 0.5
	# Scale AFTER look_at: look_at rebuilds the basis and ate the
	# length scale, leaving a 1m stub (laser not lasering video).
	beam.look_at(to, Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	beam.scale = Vector3(1, maxf(from.distance_to(to), 0.01), 1)
	entry["left"] = 0.12

func _burst(at: Vector3, color: Color, amount: int, speed: float) -> void:
	if _suppress_relic_vfx:
		return
	# Bounded pool, ticked in _tick_popups, no per-hit timer/material/
	# mesh allocation. Cap 24 live bursts; excess is dropped visual.
	var entry: Dictionary = {}
	for e in _burst_pool:
		if float(e.get("left", 0.0)) <= 0.0 and is_instance_valid(e.get("node")):
			entry = e; break
	if entry.is_empty():
		if _burst_pool.size() >= 8: return
		var particles := GPUParticles3D.new()
		particles.lifetime = 0.45; particles.one_shot = true; particles.explosiveness = 0.92
		var mat := ParticleProcessMaterial.new()
		mat.direction = Vector3(0, 1, 0); mat.spread = 70.0; mat.gravity = Vector3(0, -6.0, 0)
		mat.scale_min = 0.08; mat.scale_max = 0.30
		particles.process_material = mat
		var quad := QuadMesh.new(); quad.size = Vector2(0.22, 0.22)
		var qmat := StandardMaterial3D.new(); qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		quad.material = qmat; particles.draw_pass_1 = quad
		add_child(particles)
		entry = {"node": particles, "left": 0.0}
		_burst_pool.append(entry)
	var particles2: GPUParticles3D = entry["node"]
	var mat2: ParticleProcessMaterial = particles2.process_material
	mat2.initial_velocity_min = speed * 0.4; mat2.initial_velocity_max = speed; mat2.color = color
	var qmat2: StandardMaterial3D = (particles2.draw_pass_1 as QuadMesh).material
	qmat2.albedo_color = color; qmat2.emission_enabled = true; qmat2.emission = color
	particles2.amount = clampi(amount, 4, 16)
	particles2.global_position = at
	particles2.visible = true
	particles2.restart()
	entry["left"] = 0.55

const RING_CAP := 24
func _ring(at: Vector3, color: Color, radius: float) -> void:
	if _suppress_relic_vfx:
		return
	# Pooled torus+material, same reason as popups.
	var entry: Dictionary = {}
	for e in _vfx:
		if float(e.get("left", 0.0)) <= 0.0 and is_instance_valid(e.get("node")):
			entry = e
			break
	if entry.is_empty():
		if _vfx.size() >= RING_CAP:
			entry = _vfx[0]
		else:
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.82
			torus.outer_radius = 1.0
			ring.mesh = torus
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := StandardMaterial3D.new()
			mat.emission_enabled = true
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ring.material_override = mat
			add_child(ring)
			entry = {"node": ring, "left": 0.0, "radius": radius, "mat": mat, "color": color}
			_vfx.append(entry)
	var ring2: MeshInstance3D = entry["node"]
	var mat2: StandardMaterial3D = entry["mat"]
	mat2.albedo_color = Color(color, 0.85)
	mat2.emission = color
	ring2.visible = true
	ring2.global_position = at
	ring2.scale = Vector3(0.3, 0.3, 0.3)
	entry["left"] = 0.45
	entry["radius"] = radius
	entry["color"] = color

func _blood(at: Vector3, amount: float) -> void:
	_burst(at, Color(0.75, 0.05, 0.08), clampi(int(amount), 6, 64), 5.0)

func _score_act_key() -> String:
	if _endless_loop > 0:
		return "Endless %d Act %d" % [_endless_loop, act + 1]
	return "Act %d" % (act + 1)

func _score_row() -> Dictionary:
	var key := _score_act_key()
	if not _scoreboard.has(key):
		_scoreboard[key] = {"rival_damage": 0.0, "player_damage": 0.0,
			"healing": 0.0, "rival_kills": 0, "rivals": {}}
	return _scoreboard[key]

## Rival rows key by archetype, display normalized name plus
## class title (Iris, Atlas), never the Apex Champion rename.
func _score_rival_row(rival: Node3D) -> Dictionary:
	var rivals: Dictionary = _score_row()["rivals"]
	var archetype := str(rival.get_meta("archetype", ""))
	if archetype == "":
		archetype = _rival_archetype(_rivals.find(rival))
	if not rivals.has(archetype):
		var entry := RivalRoster.entry_for(archetype)
		rivals[archetype] = {"dealt": 0.0, "taken": 0.0, "kills": 0,
			"archetype": archetype,
			"name": str(entry.get("name", rival.rival_name)),
			"title": str(entry.get("title", archetype))}
	return rivals[archetype]

func _score_icon(title: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(28, 28)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var path := "res://assets/icons/portrait_%s.png" % title.to_lower()
	if ResourceLoader.exists(path):
		icon.texture = load(path)
	return icon

func _score_row_live(row: Dictionary) -> bool:
	return float(row.get("rival_damage", 0.0)) > 0.0 \
		or float(row.get("player_damage", 0.0)) > 0.0 \
		or float(row.get("healing", 0.0)) > 0.0 \
		or int(row.get("rival_kills", 0)) > 0

## Persistent rival entry for stat cards, created on first
## contact if an older save predates the name. Disposition
## re-derives from the locked seed, never invented per rival.
func _rival_entry(rival_name: String) -> Dictionary:
	if _meta.rival_state.get(rival_name) is Dictionary:
		return _meta.rival_state[rival_name]
	var kind := "enemy"
	if rival_name in RivalState.NAMES:
		kind = str(RivalState.assign(_meta.world_seed).get(
			rival_name, "enemy"))
	var entry := RivalState.fresh(kind, _meta.world_seed)
	_meta.rival_state[rival_name] = entry
	return entry

func _rival_name_of(rival: Node3D) -> String:
	var archetype := str(rival.get_meta("archetype", ""))
	var entry := RivalRoster.entry_for(archetype)
	if not entry.is_empty():
		return str(entry["name"])
	return str(rival.rival_name)

## Lifetime card stats ride the same recording point as the
## scoreboard, so the card and the board can never disagree
## about what happened. Rounded whole HP, actual loss only.
func _record_rival_damage(rival: Node3D, amount: float,
		to_player: bool) -> void:
	if amount <= 0.0:
		return
	var entry := _rival_entry(_rival_name_of(rival))
	entry["met"] = true
	var key := "damage_to_player" if to_player \
		else "damage_from_player"
	entry[key] = int(entry.get(key, 0)) + int(round(amount))

func _on_rival_healed(amount: float, rival: Node3D) -> void:
	if amount <= 0.0 or not _started:
		return
	var entry := _rival_entry(_rival_name_of(rival))
	entry["healing_done"] = int(entry.get("healing_done", 0)) \
		+ int(round(amount))

## Player kill on a rival: lifetime kills and grudge rise.
## Killing a rival at truce or better is betrayal, remembered
## as a permanent friendship cap drop (rival_state.betray).
func _record_rival_kill(rival: Node3D) -> void:
	ClassStats.record(_meta.class_stats, _class_id, "kills", 1)
	var entry := _rival_entry(_rival_name_of(rival))
	entry["met"] = true
	entry["kills_by_player"] = int(entry.get("kills_by_player", 0)) + 1
	entry["grudge"] = int(entry.get("grudge", 0)) + 1
	if int(entry.get("friendship", 0)) >= 400:
		RivalState.betray(entry)
	_meta.save_meta()

## One recording point for damage scoreboard rows. Called from
## rival/creature damaged and player damaged, bleed ticks
## included via StatusEffects damaged emit.
func _score_damage(amount: float, hit: Dictionary, body: Node3D) -> void:
	if amount <= 0.0 or not _started:
		return
	var from: Variant = hit.get("from", null)
	if body == _player:
		if from != null and is_instance_valid(from) and from in _rivals:
			_score_row()["rival_damage"] = float(_score_row()["rival_damage"]) + amount
			var row := _score_rival_row(from)
			row["taken"] = float(row["taken"]) + amount
			_record_rival_damage(from, amount, true)
	elif from == _player:
		# Scoreboard player damage is rivals only (Micheal):
		# creature damage never inflates the board total.
		# Lifetime class damage still counts everything.
		ClassStats.record(_meta.class_stats, _class_id,
			"damage", amount)
		if body in _rivals:
			_score_row()["player_damage"] = float(_score_row()["player_damage"]) + amount
			var row := _score_rival_row(body)
			row["dealt"] = float(row["dealt"]) + amount
			_record_rival_damage(body, amount, false)

## Actual HP restored only: overheal past the bar never counts.
func _heal_player(amount: float) -> float:
	if amount <= 0.0 or _player_health.health <= 0.0:
		return 0.0
	var before: float = _player_health.health
	_player_health.health = minf(_max_health, before + amount)
	_health = _player_health.health
	var healed: float = _player_health.health - before
	if healed > 0.0 and _started:
		_score_row()["healing"] = float(_score_row()["healing"]) + healed
		ClassStats.record(_meta.class_stats, _class_id,
			"healing", healed)
	return healed

func _on_body_damaged(amount: float, hit: Dictionary, body: Node3D) -> void:
	_score_damage(amount, hit, body)
	if bool(hit.get("status_tick", false)):
		# Bleed/poison tick: scoreboard + stealth only. The
		# stacked tick number is the feedback; no popup,
		# lifesteal, or chain procs per tick.
		if amount > 0.0:
			if hit.get("from") == _player:
				_break_player_stealth()
			if body in _rivals:
				_break_rival_stealth(body)
		return
	# Stealth breaks on damage dealt or taken. Relic damage
	# (hit.relic) never breaks it, either direction for rival.
	# Fan of bats is the stealth-entry strike; it never breaks
	# the stealth it just started.
	if amount > 0.0 and not bool(hit.get("relic", false)) \
			and not bool(hit.get("fan_bats", false)):
		if body == _player:
			_break_player_stealth()
		elif hit.get("from") == _player:
			_break_player_stealth()
		if body in _rivals:
			_break_rival_stealth(body)
		var dealer: Variant = hit.get("from")
		if dealer != null and is_instance_valid(dealer) and dealer in _rivals:
			_break_rival_stealth(dealer)
	if body in _creatures and body.kind == "beast" and amount > 0.0:
		var attacker2: Variant = hit.get("from")
		if attacker2 != null and is_instance_valid(attacker2) and body.brain:
			body.brain.enabled = true
			body.brain._cached_foe = attacker2
			body.set_meta("aggro_until", Time.get_ticks_msec() / 1000.0 + 10.0)
	# Auto-retaliate: melee in hand, facing the attacker, in range.
	# Wukong always retaliates in melee range, any facing
	# (Micheal 2026-12-18), even mid swing-cooldown.
	if body == _player and _started and not _run_over \
			and not bool(hit.get("retaliation", false)):
		var attacker: Variant = hit.get("from")
		var weapon: Resource = _best_weapon()
		if attacker != null and is_instance_valid(attacker) and str(weapon.mode) == "melee":
			var to: Vector3 = attacker.global_position - _player.global_position
			to.y = 0.0
			var forward := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
			var atlas: bool = _class_id == "shield"
			var now: float = Time.get_ticks_msec() / 1000.0
			var icd_ok: bool = not atlas or now >= float(get_meta("atlas_retaliate_until", 0.0))
			# Atlas retaliates only on a back attack (Micheal
			# 2026-12-18): attacker behind him, flag on the hit
			# or geometry says behind. Front hits never proc it.
			var back_attack: bool = bool(hit.get("back", false)) \
				or (to.length() > 0.01 and forward.dot(to.normalized()) < -0.5)
			var monk: bool = _class_id == "monk"
			if icd_ok and to.length() <= float(weapon.reach) + 0.5 and to.length() > 0.01 \
					and (monk or (atlas and back_attack) or (not atlas and forward.dot(to.normalized()) > 0.5)):
				_player_attacker.weapon = weapon
				var widowmaker: bool = str(weapon.title) == "Dagger" and _meta.has_heirloom("dagger")
				var base_scale: float = _player_attacker.damage_scale
				if atlas:
					_player_attacker.damage_scale = base_scale * 3.0
				elif widowmaker:
					_player_attacker.damage_scale = base_scale * 2.0
				if atlas:
					# Max bleed, one slow stack (Micheal): the
					# retaliation does not instant-cap the slow.
					_player_attacker.next_hit_flags = {
						"bleed_stacks": 5, "slow_stacks": 1}
				elif monk:
					_player_attacker.next_hit_flags = {"retaliation": true}
					_player_attacker._wait = 0.0
				var retaliated: bool = _player_attacker.attack(to)
				_player_attacker.damage_scale = base_scale
				if retaliated:
					if atlas:
						set_meta("atlas_retaliate_until", now + 8.0)
					_player.press_attack()
	if body in _rivals and _started and not _run_over \
			and not bool(hit.get("retaliation", false)) \
			and _is_monk_body(body) and body.alive \
			and hit.get("from") != null \
			and is_instance_valid(hit.get("from")):
		var r_attacker: Node3D = hit.get("from")
		var r_to: Vector3 = r_attacker.global_position \
			- body.global_position
		r_to.y = 0.0
		var r_weapon: Resource = body.best_weapon()
		if r_weapon != null and str(r_weapon.mode) == "melee" \
				and r_to.length() > 0.01 \
				and r_to.length() <= float(r_weapon.reach) + 0.5:
			body.attacker.weapon = r_weapon
			body.attacker.next_hit_flags = {"retaliation": true}
			body.attacker._wait = 0.0
			body.attacker.attack(r_to)
	if amount > 0.0 and hit.get("from") == _player and _class_id == "phantom" and body != _player:
		# Fan of bats lifesteal is double her normal rates.
		var rate := (FAN_BATS_LIFESTEAL_VS_BAT if bool(hit.get("fan_bats", false)) and str(body.get("kind")) == "bat" \
			else FAN_BATS_LIFESTEAL if bool(hit.get("fan_bats", false)) \
			else 0.30 if str(body.get("kind")) == "bat" else 0.15) \
			+ _effect("lifesteal_bonus")
		_heal_player(amount * rate)
	if amount > 0.0 and hit.get("from") == _player and body != _player and _effect("blood_pact") > 0.0 and not bool(hit.get("chain", false)):
		_heal_player(minf(amount * 0.10 * float(_relic_behavior()["stat_mult"]), 3.0 * float(_relic_behavior()["heal_cap_mult"])))
	# Wukong melee damage slows movement and attack speed
	# 30% (Micheal 2026-12-18); weapon swings only, the
	# kick/FoF chain AoE carries its own slow rules. The old
	# monk_slow meta was set here and read by nobody.
	if amount > 0.0 and body != hit.get("from") \
			and str(hit.get("mode", "")) == "melee" \
			and hit.get("weapon") != null \
			and not bool(hit.get("chain", false)) \
			and _is_monk_body(hit.get("from")):
		_apply_monk_melee_slow(body)
	var kb := float(hit.get("knockback", 0.0))
	if kb > 0.0 and hit.get("direction") != null and body is CharacterBody3D:
		body.velocity += Vector3(hit["direction"].x, 0, hit["direction"].z) * kb
	if amount > 0.0:
		_blood(body.global_position + Vector3(0, 1.2, 0), amount)
		var body_anim := _body_anim(body)
		if body_anim != null:
			body_anim.flinch(hit.get("direction", Vector3.ZERO), bool(hit.get("crit", false)))
			body_anim.hit_flash(bool(hit.get("crit", false)))
		if body.get("_visual") != null:
			body._visual.scale = Vector3(1.15, 0.85, 1.15)
		_popup(body.global_position + Vector3(0, 2.4, 0),
			str(int(round(amount))),
			Color(1.0, 0.4, 0.2) if bool(hit.get("crit", false)) else Color(1.0, 0.85, 0.4))
		_sound.play_at("hit", body.global_position)
	if hit.get("from") == _player and (_effect("static_core") > 0.0 \
			or str(_best_weapon().title) == "Arc Staff") \
			and not bool(hit.get("chain", false)):
		var from_body: Node3D = body
		var hit_set := [body]
		for bounce in 4:
			var next_foe: Node3D = null
			for foe in _foe_candidates(_player):
				if foe not in hit_set and foe.global_position.distance_to(from_body.global_position) < 8.0:
					next_foe = foe
					break
			if next_foe == null:
				break
			hit_set.append(next_foe)
			next_foe.health_node.take_hit({"damage": 8.0 - bounce, "kind": "pierce",
				"mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
			from_body = next_foe
	if hit.get("from") == _player and _effect("crit_explosion") > 0.0 and bool(hit.get("crit", false)):
		for foe in _foe_candidates(_player):
			if foe != body and foe.global_position.distance_to(body.global_position) < 6.0:
				foe.health_node.take_hit({"damage": 16.0, "kind": "blunt",
					"mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true})
	if hit.get("from") == _player and body != _player and not bool(hit.get("chain", false)):
		if _effect("stormglass_lens") > 0.0:
			body.set_meta("slow_left", 1.5)
		if bool(hit.get("crit", false)):
			if _effect("crit_cascade") > 0.0:
				_player._dash_cooldown = 0.0
			if _effect("deadeye_lens") > 0.0:
				body.set_meta("slow_left", 2.0)
		if _effect("tempest_heart") > 0.0:
			var hits := int(get_meta("tempest_hits", 0)) + 1
			set_meta("tempest_hits", hits)
			if hits % 5 == 0:
				body.health_node.take_hit({"damage": 16.0, "kind": "pierce", "mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
				_burst(body.global_position + Vector3(0, 2.0, 0), Color(0.7, 0.85, 1.0), 32, 8.0)
	if body.has_method("refresh_label"):
		body.refresh_label()
		body.refresh_weapon_visual() if body.has_method("refresh_weapon_visual") else null

func _bomber_death_boom(pos: Vector3, source: Node3D) -> void:
	# Death boom x2 (auto L10) is the player's boom only.
	var boom_damage := 25.0 * (1.0 + (_effect("death_boom") if source == _player else 0.0))
	_ring(pos + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.15), 3.5)
	_burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.5, 0.15), 64, 9.0)
	for foe in _foe_candidates(source):
		if foe != source and foe.global_position.distance_to(pos) < 3.5:
			foe.health_node.take_hit({"damage": boom_damage, "kind": "blunt", "mode": "melee", "team": "enemy", "from": source, "chain": true, "blast": true})
	if _player.global_position.distance_to(pos) < 3.5 and source != _player:
		_player_health.take_hit({"damage": 25.0, "kind": "blunt", "mode": "melee", "team": "enemy", "from": source, "chain": true, "blast": true})

## Face Nemesis: the toolkit plans the arena by disposition
## lookup (never rivals[0]), opens it exactly once, and this
## dispatch builds Act 5 and marks the duel bodies. The choice
## panel closes first, so no live button can rebuild the arena.
func _face_nemesis() -> void:
	if act != 3 or _run_over or _rivals.is_empty():
		return
	var choice: Dictionary = NemesisAct5.choose({"apex_dead": true,
		"act": act, "rivals": _meta.rival_state,
		"difficulty": _meta.difficulty}, "face_nemesis")
	if not bool(choice.get("ok", false)):
		return
	var names: Array = []
	for entry in _rival_roster():
		names.append(str(entry["name"]))
	var plan: Dictionary = _nemesis_toolkit.begin_arena(
		names, _meta.rival_state)
	if not bool(plan.get("ok", false)):
		return
	set_meta("nemesis_choice", choice)
	_panel.visible = false
	_panel_id = ""
	act = NemesisToolkit.ACT5_INDEX
	build_act(act)
	var scaling: Dictionary = choice.get("scaling", {})
	var nemesis_idx := int(plan.get("nemesis_index", -1))
	if nemesis_idx >= 0 and nemesis_idx < _rivals.size():
		var nemesis: Node3D = _rivals[nemesis_idx]
		if str(plan.get("nemesis_name", "")) != "":
			nemesis.rival_name = str(plan["nemesis_name"])
		nemesis.set_meta("nemesis_body", true)
		nemesis.max_health *= float(scaling.get("hp_mult", 1.0)) \
			* NemesisAct5.strength_mult()
		nemesis.health = nemesis.max_health
		if nemesis.attacker:
			nemesis.attacker.damage_scale *= float(
				scaling.get("damage_mult", 1.0))
		nemesis.scale = Vector3.ONE * 1.2
		nemesis.visible = true
		nemesis.refresh_label()
	var ally_idx := int(plan.get("ally_index", -1))
	if ally_idx >= 0 and ally_idx < _rivals.size() \
			and ally_idx != nemesis_idx:
		var ally: Node3D = _rivals[ally_idx]
		ally.visible = true
		ally.health_node.team = "player"
		ally.set_meta("nemesis_ally", true)
		ally.refresh_label()
	_show_toast("Face Nemesis: %s" % _nemesis_toolkit.nemesis_name)

## Premium claim: the toolkit bounds it to exactly one offered
## choice. A refused kept-relic upgrade does not spend the claim,
## so another choice stays live. Claiming closes the panel and
## ends the run; repeat clicks land on a spent claim and do
## nothing, which ends the unbounded +0.5.
func _apply_nemesis_premium(choice: String) -> void:
	if not _nemesis_toolkit.premium_pending():
		return
	if choice == "kept_relic_upgrade":
		var lvl: int = _meta.upgrade_kept_relic(
			_class_id, _meta.season_week)
		if lvl == 0:
			_show_toast("Weekly relic upgrade already spent.")
			return
	var claim: Dictionary = _nemesis_toolkit.claim_premium(choice)
	if not bool(claim.get("ok", false)):
		return
	set_meta("nemesis_premium", choice)
	if choice == "epic_cartridge" \
			and "bubble_trappers" not in _meta.owned_cartridges:
		_meta.owned_cartridges.append("bubble_trappers")
	elif choice == "main_ability_upgrade":
		set_meta("auto_damage_mult",
			float(get_meta("auto_damage_mult", 1.0)) + 0.5)
	_meta.save_meta()
	_panel.visible = false
	_panel_id = ""
	_show_toast(choice)
	_end_run(true)

## Kill bats (Micheal, reverting vengeful spirits): simple.
## Player kills anything, 2 normal bats spawn to roost.
## Exception: killing a bat spawns nothing, vengeful bats
## cannot spawn vengeful bats (no chain).
## Before the swarm: roost height, brain off, melee cannot
## reach. At the 1-minute-left mark the swarm starts: normal
## bats come for the player, whatever the phase.
## No ghost, no special hunt, no XP-only drop. Cap is lag
## bound only: spawned roost bats live at once.
const MAX_ROOST_BATS := 16

## Bat swarm boundary (Micheal 2026-12-18): bats roost until
## 1 minute left in the act, then swarm the player. Phase no
## longer gates them; dusk/night/eclipse alone do not start it.
func _bat_swarm_active() -> bool:
	return _started and RunConfig.endgame_active(act, elapsed)

## Wild bats hunt only in the swarm; a summoned player bat
## (Vampiric Swarm) hunts whenever it exists.
func _bat_hunting(creature: Node3D) -> bool:
	return bool(creature.get_meta("summoned", false)) or _bat_swarm_active()
func _spawn_roost_bats(at: Vector3) -> Array:
	var live := 0
	for c in _creatures:
		if is_instance_valid(c) and bool(c.get_meta("kill_roost_bat", false)) and c.alive:
			live += 1
	var spawned: Array = []
	for offset in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0)]:
		if live + spawned.size() >= MAX_ROOST_BATS:
			break
		var bat: Node3D = Creature.new()
		bat.setup("bat")
		bat.health_node.max_health *= Meta.enemy_hp_mult(_meta.difficulty)
		bat.health_node.health = bat.health_node.max_health
		bat.attacker.damage_scale = Meta.enemy_damage_mult(_meta.difficulty)
		bat.refresh_label()
		bat.set_meta("kill_roost_bat", true)
		_wire_brain(bat)
		bat.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(bat)
		var bx := clampf(at.x + offset.x, -MAP_BOUND, MAP_BOUND)
		var bz := clampf(at.z + offset.z, -MAP_BOUND, MAP_BOUND)
		bat.global_position = _terrain.ground_position(bx, bz, Creature.BAT_ROOST_HEIGHT) if _terrain else Vector3(bx, at.y + Creature.BAT_ROOST_HEIGHT, bz)
		var hunting: bool = _bat_swarm_active()
		bat.brain.enabled = hunting
		bat.set_meta("flight_height", Creature.bat_flight_height(hunting))
		bat.health_node.damaged.connect(_on_body_damaged.bind(bat))
		bat.health_node.died.connect(_on_creature_died.bind(bat))
		_creatures.append(bat)
		_cull_range(bat, 44.0)
		spawned.append(bat)
	return spawned

func _spawn_summon(at: Vector3) -> void:
	# Bounded summons: vampiric kills appended a creature
	# forever, each with brain/anim/labels ticking all act.
	var live := 0
	for c in _creatures:
		if is_instance_valid(c) and bool(c.get_meta("summoned", false)) and c.alive: live += 1
	if live >= 6: return
	var bat: Node3D = Creature.new()
	bat.setup("bat")
	add_child(bat)
	bat.global_position = at + Vector3(0, 2, 0)
	bat.health_node.team = "player"
	bat.set_meta("summoned", true)
	bat.visible = not _player_stealthed()
	_wire_brain(bat)
	bat.brain.enabled = true
	bat.health_node.died.connect(_on_creature_died.bind(bat))
	_creatures.append(bat)
	_cull_range(bat, 44.0)

func _on_rival_died(rival: Node3D) -> void:
	if _rivals.find(rival) >= 0 and _rival_archetype(_rivals.find(rival)) == "bomber":
		_bomber_death_boom(rival.global_position, rival)
	_blood(rival.global_position + Vector3(0, 1.2, 0), 40.0)
	var finish_nemesis_repeat := false
	if act >= 4 and bool(rival.get_meta("nemesis_body", false)):
		# Toolkit resolves the kill once; the reward week persists
		# now, before any choice, so death/restart/repeat clicks
		# can never re-offer this week's premium.
		var reward: Dictionary = _nemesis_toolkit.begin_reward(
			_meta.season_week, _meta.nemesis_reward_week)
		if bool(reward.get("ok", false)):
			set_meta("nemesis_reward", reward)
			_meta.nemesis_reward_week = str(reward.get("reward_week", ""))
			_meta.save_meta()
			_show_toast("Nemesis down")
			var nemesis_premium: Array = reward.get("reward_choices", [])
			if not nemesis_premium.is_empty():
				_open_panel("Nemesis Reward", "nemesis_premium")
				for choice in nemesis_premium:
					_panel_button(str(choice), true,
						_apply_nemesis_premium.bind(str(choice)))
			var nemesis_repeat: Dictionary = reward.get("repeat_reward", {})
			if not nemesis_repeat.is_empty():
				_earn_shards(int(nemesis_repeat.get("shards", 0)), "nemesis")
				_meta.gems += int(nemesis_repeat.get("gems", 0))
				_meta.save_meta()
				finish_nemesis_repeat = true
	elif act == 3 and bool(rival.get_meta("apex_champion", false)):
		_champion_dead = true
		var nemesis_offer: Dictionary = NemesisAct5.offer({"apex_dead": true, "act": act, "rivals": _meta.rival_state, "difficulty": _meta.difficulty})
		set_meta("nemesis_offer", nemesis_offer)
		_show_toast("Extract or Face Nemesis")
		_open_panel("Nemesis", "nemesis_choice")
		_panel_button("Extract", true, func() -> void: set_meta("nemesis_choice", NemesisAct5.choose({"apex_dead": true, "act": act, "rivals": _meta.rival_state, "difficulty": _meta.difficulty, "banked_shards": _meta.shards}, "extract")); _panel.visible = false; _panel_id = ""; _end_run(true))
		_panel_button("Face Nemesis", true, _face_nemesis)
	var rival_anim := _body_anim(rival)
	if rival_anim != null:
		rival_anim.start_death_fall()
	else:
		rival.visible = false
	rival.set_meta("respawn_left", 12.0)
	if rival.health_node.last_attacker == _player and _effect("feather_step") > 0.0:
		_player._dash_cooldown = 0.0
	if rival.health_node.last_attacker == _player and _effect("vampiric_swarm") > 0.0:
		_heal_player(5.0)
		_spawn_summon(rival.global_position)
	if rival.health_node.last_attacker == _player:
		_on_relic_kill()
	if rival.health_node.last_attacker == _player:
		if RunEconomy.roll_gem(RunEconomy.gem_chance_enemy(true), _rng):
			_spawn_gem_drop(rival.global_position)
		_healer_kill_grace(rival.global_position)
		_gain_xp(25, rival.global_position)
		_earn_shards(5, "rival:" + rival.rival_name)
		_stats["kills"] += 1
		_score_row()["rival_kills"] = int(_score_row()["rival_kills"]) + 1
		var score_rival := _score_rival_row(rival)
		score_rival["kills"] = int(score_rival["kills"]) + 1
		_record_rival_kill(rival)
		_show_toast("Rival down. +5 shards.")
		_roll_endless_gift(true)
		for id in rival.bag.counts.keys():
			_bag.add(_items[id], int(rival.bag.counts[id]) / 2)
		rival.bag.counts.clear()
		rival.bag.items.clear()
		_spawn_roost_bats(rival.global_position)
	if finish_nemesis_repeat:
		# Repeat-week kill: small reward banked above, run ends
		# here once kill credit and loot have landed.
		_panel.visible = false
		_panel_id = ""
		_end_run(true)

func _on_relic_kill() -> void:
	if _effect("crimson_aegis") > 0.0:
		_player_health.add_shield(6.0 * float(_relic_behavior()["stat_mult"]))
	if _effect("bloodrush") > 0.0:
		_heal_player(2.0 * float(_relic_behavior()["heal_cap_mult"]))

## Endless heart gifts: rare drops, Endless only, saved to
## mail rivals for hearts at the farm mailbox.
func _roll_endless_gift(rival_kill: bool) -> void:
	var gift_id := EndlessGifts.roll_drop(_endless, rival_kill, _rng)
	if gift_id == "":
		return
	_meta.gift_stock[gift_id] = int(_meta.gift_stock.get(gift_id, 0)) + 1
	_meta.save_meta()
	_show_toast("Rare gift: %s. Mail it at the farm." % EndlessGifts.title_of(gift_id))

func _on_creature_died(creature: Node3D) -> void:
	if bool(creature.get_meta("summoned", false)):
		_creatures.erase(creature)
		creature.queue_free()
		return
	if creature.health_node.last_attacker == _player and _effect("feather_step") > 0.0:
		_player._dash_cooldown = 0.0
	if creature.health_node.last_attacker == _player and _effect("vampiric_swarm") > 0.0:
		_heal_player(5.0)
		_spawn_summon(creature.global_position)
	if creature.health_node.last_attacker == _player:
		_on_relic_kill()
	var impact := ImpactFeedback.new()
	add_child(impact)
	impact.trigger("kill")
	get_tree().create_timer(1.0).timeout.connect(impact.queue_free)
	_blood(creature.global_position + Vector3(0, 1.0, 0), 30.0)
	_disable_body(creature)
	var creature_anim := _body_anim(creature)
	if creature_anim != null:
		creature_anim.start_death_fall()
	else:
		creature.visible = false
	if _sound:
		_sound.play_at("die", creature.global_position)
	if creature.health_node.last_attacker == _player:
		if RunEconomy.roll_gem(RunEconomy.gem_chance_enemy(false), _rng):
			_spawn_gem_drop(creature.global_position)
		_healer_kill_grace(creature.global_position)
		_gain_xp(12, creature.global_position)
		_earn_shards(2, "creature")
		var hide_chance := 0.40 if creature.kind in ["rat", "rabbit"] else 0.10 if creature.kind == "bat" else 1.0 if creature.kind == "beast" else 0.0
		if _rng.randf() < hide_chance:
			_bag.add(_items["hide"], _rng.randi_range(1, 3) if creature.kind == "beast" else 1)
		_bag.add(_items["meat"], 1)
		ClassStats.record(_meta.class_stats, _class_id, "kills", 1)
		_meta.save_meta()
		_show_toast("%s down. +meat +2 shards" % creature.SPECS[creature.kind]["title"])
		_roll_endless_gift(false)
		if creature.kind != "bat":
			_spawn_roost_bats(creature.global_position)

func _on_player_damaged(amount: float, hit: Dictionary) -> void:
	_score_damage(amount, hit, _player)
	if amount > 0.0 and not bool(hit.get("relic", false)):
		_break_player_stealth()
	if bool(hit.get("status_tick", false)):
		_health = _player_health.health
		return
	if _class_id == "phantom" and hit.get("from") != null and is_instance_valid(hit.get("from")) and str(hit.get("from").get("kind")) == "bat":
		_heal_player(amount)
		return
	_health = _player_health.health
	if bool(hit.get("dodged", false)):
		return
	if amount > 0.0:
		_blood(_player.global_position + Vector3(0, 1.2, 0), amount)
		var player_anim := _body_anim(_player)
		if player_anim != null:
			player_anim.flinch(hit.get("direction", Vector3.ZERO), bool(hit.get("crit", false)))
			player_anim.hit_flash(bool(hit.get("crit", false)))
		_shake = 0.35 * _impact_scale()
		_beep(110.0, 0.12)

## Shards bank the second they are earned, no pile at risk.
## Featured season act pays x1.5; every earn ceils, no remainder.
func _earn_shards(amount: int, source: String = "misc") -> void:
	if _gambit.is_empty():
		_gambit = Gambit.new_state()
	_gambit["unbanked"] = _meta.unbanked_shards
	var unix := int(Time.get_unix_time_from_system())
	# Ceil to whole shard, no remainder math. Responsive earn.
	var exact := GambitOutcome.featured_earn(amount, unix, act + 1) * 0.5 * (1.0 + 0.25 * _endless_loop)
	var base := int(ceil(exact))
	var added := 0
	if source.begins_with("rival:"):
		added = Gambit.earn_rival_kill(_gambit,
			source.trim_prefix("rival:"), _meta.difficulty)
	else:
		added = Gambit.earn(_gambit, base, source, _meta.difficulty)
	if source.begins_with("rival:"):
		added = int(ceil(added * 0.5))
	_stats["shards"] += added
	# No bank, no lose-half: shards are yours the second earned.
	_meta.earn(added)
	_meta.unbanked_shards = 0
	_gambit["unbanked"] = 0

func _damage_player(amount: float) -> void:
	if _run_over:
		return
	_player_health.take_hit({"damage": amount, "kind": "blunt", "mode": "melee"})
	_health = _player_health.health

## Full Brain wiring: finders, policy, phase utility bias.
## Day farms, night hunts, same utility shape as the toolbox.
func _wire_brain(body: Node3D) -> void:
	var brain: Node = body.brain
	brain.behaviour = "hunt"
	brain.auto_gather = true
	brain.gather_types = ["wood", "stone", "herb", "iron_ore"]
	brain.resource_finder = func(type_id: String) -> Node3D:
		return _nearest_resource_for(body, type_id)
	brain.resource_candidates = func(type_id: String) -> Array:
		return _resource_candidates(body, type_id)
	brain.target_finder = func() -> Node3D:
		return _nearest_foe_for(body)
	brain.target_candidates = func() -> Array:
		var out: Array = []
		for foe in _foe_candidates(body):
			var h: Node = foe.get_node_or_null("Health")
			out.append({"node": foe,
				"dist": body.global_position.distance_to(foe.global_position),
				"rel_hp": float(h.health) / maxf(float(h.max_health), 1.0) if h else 1.0,
				"is_animal": foe in _creatures, "seen": brain.sees_finder.call(foe) if brain.sees_finder.is_valid() else true, "avoid": false})
		return out
	brain.recipes = _recipes.duplicate()
	var archetype := "assassin"
	if body in _rivals:
		archetype = _rival_archetype(_rivals.find(body))
		body.set_meta("archetype", archetype)
	match archetype:
		"climber":
			brain.craft_priority = ["stone_dagger", "iron_dagger", "mithril_double_daggers", "axe", "bandage"]
		"archer":
			brain.craft_priority = ["rope", "bow", "ironwood_bow", "repeater_crossbow", "axe", "bandage"]
		"mage":
			brain.craft_priority = ["wooden_staff", "arc_staff", "heartwood_staff", "axe", "bandage"]
		"shield":
			brain.craft_priority = ["wooden_sword", "sword", "greatsword", "pickaxe", "axe", "bandage"]
		"bomber":
			brain.craft_priority = ["firecracker", "bomb", "cluster_bomb", "axe", "pickaxe", "bandage"]
		"healer":
			brain.craft_priority = ["acolyte_staff", "ironwood_staff", "heartwood_staff", "axe", "bandage"]
		"phantom":
			brain.craft_priority = ["stone_dagger", "iron_dagger", "mithril_double_daggers", "axe", "bandage"]
		"monk":
			brain.craft_priority = ["leather_gloves", "iron_knuckles", "mithril_knuckles", "axe", "bandage"]
		"starfall":
			# Iron chakram inherent at start, upgraded from there.
			brain.craft_priority = ["mithril_chakram", "axe", "bandage"]
		_:
			brain.craft_priority = ["wooden_sword", "axe", "pickaxe", "sword", "bandage"]
	brain.must_have = "bandage"
	brain.heal_policy = [{"id": "bandage", "below": 0.8}]
	if str(body.get("kind")) == "bat":
		# Bats do not farm or craft bandages. Auto-gather made
		# night bats pick farm goals over the player, and the
		# motor ate the tick's chase velocity: bats barely came.
		brain.auto_gather = false
		brain.gather_types = []
		brain.recipes = []
		brain.craft_priority = []
		brain.must_have = ""
		brain.heal_policy = []
	brain.sight = 25.0
	brain.engage_range = 25.0
	if body.get_node_or_null("Navigator") == null:
		var nav: Node = preload("res://addons/nav/navigator.gd").new()
		nav.name = "Navigator"
		body.add_child(nav)
	body.get_node("Navigator").grid = _nav_grid
	brain.navigator = body.get_node("Navigator")
	brain.sees_finder = func(t: Node3D) -> bool:
		if t == null or not is_instance_valid(t):
			return false
		if _body_stealthed(t):
			return false
		if body.global_position.distance_to(t.global_position) > brain.sight:
			return false
		var space := body.get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(
			body.global_position + Vector3(0, 1.4, 0),
			t.global_position + Vector3(0, 1.0, 0))
		query.exclude = [body.get_rid()] if body is CollisionObject3D else []
		var hit := space.intersect_ray(query)
		return hit.is_empty() or hit.get("collider") == t
	brain.aggression = 0.75
	brain.aggression_vs_player = true
	brain.u_farm = 55.0
	brain.u_fight = 25.0
	brain.enabled = _started
	# Stat cards: rival carried heals land on their card.
	if body in _rivals and brain.has_signal("healed") \
			and not brain.healed.is_connected(_on_rival_healed.bind(body)):
		brain.healed.connect(_on_rival_healed.bind(body))
	if body.get("bag") != null:
		body.bag.max_slots = 12
	if body.health_node != null and body.get("abilities") != null:
		body.health_node.armor = float(body.abilities.armor)
	if body in _creatures or body.get("kind") != null:
		var kind := str(body.get("kind"))
		if kind in ["turret", "beast", "bat"]:
			brain.auto_gather = false
			brain.behaviour = "hunt"
			brain.u_fight = 200.0
		elif kind in ["rat", "rabbit"]:
			brain.auto_gather = false
			brain.behaviour = "flee"
		if kind == "turret":
			body.health_node.invulnerable = true
			body.remove_from_group("targets")
		if kind == "bat":
			body.set_meta("flight_height", Creature.bat_flight_height(true))

func _nearest_resource_for(body: Node3D, type_id: String) -> Node3D:
	var kind: String = {"wood": "tree", "stone": "rock",
		"iron_ore": "iron", "herb": "herb", "hide": "rat"}.get(type_id, "")
	if kind == "rat":
		var best: Node3D = null
		var best_dist := 1e9
		for creature in _creatures:
			if creature.kind == "rat" and creature.alive:
				var d := body.global_position.distance_to(creature.global_position)
				if d < best_dist:
					best_dist = d
					best = creature
		return best
	return _nearest_node(body.global_position, [kind])

## Bounded candidate scan (lag probe end Act 1): herbs alone
## are 84 nodes at 4x grasses; sorting every one with a fresh
## distance_to per comparison, per gather type, per Brain think
## was a CPU root. Brain only walks the list until the first
## usable entry, so nearest 8 with cached squared distance is
## the whole need.
const RESOURCE_CANDIDATE_CAP := 8
func _resource_candidates(body: Node3D, type_id: String) -> Array:
	var kind: String = {"wood": "tree", "stone": "rock",
		"iron_ore": "iron", "herb": "herb"}.get(type_id, "")
	var scored: Array = []
	var from := body.global_position
	for node in _nodes:
		if node.kind == kind and not node.depleted():
			scored.append([from.distance_squared_to(node.global_position), node])
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]))
	var out: Array = []
	for i in mini(scored.size(), RESOURCE_CANDIDATE_CAP):
		out.append(scored[i][1])
	return out

func _foe_candidates(body: Node3D) -> Array:
	var out: Array = []
	if body in _rivals:
		# Disposition gates hunting: neutral and friendly
		# rivals never hunt the player. Enemy and nemesis do.
		var disp := str(_rival_entry(body.rival_name).get(
			"disposition", "enemy"))
		if _started and not _run_over and not body.get_meta("nemesis_ally", false) and not _player_stealthed() and disp in ["enemy", "nemesis", "aggressive"]:
			out.append(_player)
		for rival in _rivals:
			if rival != body and rival.alive and not _body_stealthed(rival) \
					and not _synergy_protected(body, rival):
				out.append(rival)
		for creature in _creatures:
			if creature.alive and creature.kind in ["beast", "bat"]:
				out.append(creature)
	elif body in _creatures:
		if body.kind == "turret":
			for rival in _rivals:
				if rival.alive and not _body_stealthed(rival):
					out.append(rival)
			for creature in _creatures:
				if creature.alive and creature.kind in ["beast", "bat"]:
					out.append(creature)
		elif _started and not _run_over and not _player_stealthed():
			out.append(_player)
	elif body == _player:
		for rival in _rivals:
			if rival.alive and not _body_stealthed(rival):
				out.append(rival)
		for creature in _creatures:
			if creature.alive and creature.kind != "turret":
				out.append(creature)
	return out

func _nearest_foe_for(body: Node3D) -> Node3D:
	var best: Node3D = null
	var best_dist := 1e9
	for foe in _foe_candidates(body):
		var d := body.global_position.distance_to(foe.global_position)
		if d < best_dist:
			best_dist = d
			best = foe
	return best

## Lively center preference (Micheal): each act the roster
## rivals draw seeded portal drives, eager/normal/reluctant in
## the old 3/2/2 proportion scaled to roster size (3 rivals:
## 1/1/1, 9 rivals: 4/2/3). Every rival begins to favor the
## center at the 1-minute-left mark and pulls hard inside
## 15 s; reluctant rivals barely care and mostly keep farming
## or fighting. Same seed, act, and roster size replay the
## same draw.
func _portal_drive(rival_index: int) -> Dictionary:
	var n := maxi(_rivals.size(), 1)
	var eager := maxi(1, roundi(n * 3.0 / 7.0))
	var reluctant := maxi(1, roundi(n * 2.0 / 7.0))
	var order: Array = []
	for i in eager:
		order.append("eager")
	for i in maxi(n - eager - reluctant, 0):
		order.append("normal")
	for i in reluctant:
		order.append("reluctant")
	var rng := RandomNumberGenerator.new()
	rng.seed = RunConfig.derive_seed(run_seed, act * 17 + 991)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: String = order[i]
		order[i] = order[j]
		order[j] = tmp
	var label: String = order[clampi(rival_index, 0, order.size() - 1)]
	match label:
		"eager":
			return {"label": label, "mult": 1.35, "start": 60.0}
		"reluctant":
			return {"label": label, "mult": 0.12, "start": 60.0}
		_:
			return {"label": label, "mult": 1.0, "start": 60.0}

## Team Synergy beta (Micheal 2026-12-18): AI Brain class
## synergies, then team synergy. Every class inherently helps
## a friend and a friend helps back. Policy (who is an ally,
## death-and-distance pick, cooldowns) lives in
## game/team_synergy.gd; bodies and effects live here.
## Disposition decides the team: a friend rival helps the
## player, every other rival helps the other rivals, and
## Vesta always heals injured rivals within 20 m, not the
## player. No synergy ever damages its ally.
func _synergy_now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _synergy_protected(actor: Node3D, body: Node3D) -> bool:
	return int(body.get_meta("synergy_ally_of", 0)) == actor.get_instance_id() \
		and float(body.get_meta("synergy_ally_until", 0.0)) > _synergy_now()

func _is_player_friend(body: Node3D) -> bool:
	return body in _rivals and TeamSynergy.is_friend_disposition(
		str(_rival_entry(_rival_name_of(body)).get("disposition", "")))

func _synergy_health(body: Node3D) -> Node:
	return _player_health if body == _player else body.health_node

func _synergy_allies(actor: Node3D, archetype: String) -> Array:
	var disp := str(_rival_entry(_rival_name_of(actor)).get(
		"disposition", "enemy"))
	if TeamSynergy.ally_side(archetype, disp) == "player":
		return [_player] if _player_health.health > 0.0 else []
	var out: Array = []
	for rival in _rivals:
		if rival != actor and rival.alive:
			out.append(rival)
	return out

## Foes threatening an ally: anyone alive near the ally who is
## not the actor, not the ally, and not on the ally's side.
## Creatures count; a stealthed body is not a visible threat.
func _synergy_threats(actor: Node3D, ally: Node3D, allies: Array) -> Array:
	var out: Array = []
	var bodies: Array = [_player] + _rivals + _creatures
	for body in bodies:
		if body == actor or body == ally or body in allies:
			continue
		if not is_instance_valid(body) or _body_stealthed(body):
			continue
		var h: Node = _synergy_health(body) if body == _player or body in _rivals \
			else body.health_node
		if h == null or float(h.health) <= 0.0:
			continue
		if body in _creatures and str(body.get("kind")) not in ["beast", "bat"]:
			continue
		out.append(body)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(ally.global_position) \
			< b.global_position.distance_to(ally.global_position))
	return out

func _synergy_shield(body: Node3D, amount: float) -> void:
	var h := _synergy_health(body)
	h.shield_max = maxf(float(h.shield_max), amount)
	h.shield = maxf(float(h.shield), amount)

func _synergy_hit_threats(actor: Node3D, ally: Node3D, threats: Array,
		radius: float, damage: float, stun: float = 0.0,
		slow: float = 0.0, knockback: float = 0.0) -> int:
	var hit_count := 0
	for threat in threats:
		if threat.global_position.distance_to(ally.global_position) > radius:
			continue
		if damage > 0.0:
			_synergy_health(threat).take_hit({"damage": damage, "kind": "blunt",
				"mode": "melee", "team": "rival", "from": actor,
				"chain": true, "synergy": true})
		if stun > 0.0:
			threat.set_meta("stun_left", stun)
			if threat in _rivals or threat in _creatures:
				threat.brain.enabled = false
		if slow > 0.0:
			threat.set_meta("slow_left", slow)
			threat.set_meta("slow_amount", 0.90)
			threat.set_meta("slow_decay", false)
		if knockback > 0.0 and threat is CharacterBody3D:
			var away: Vector3 = threat.global_position - ally.global_position
			away.y = 0.0
			if away.length() > 0.01:
				threat.velocity += away.normalized() * knockback
		hit_count += 1
	return hit_count

## Atlas landing: shield the friend, slam only their foes.
func _synergy_atlas_land(actor: Node3D, ally: Node3D) -> void:
	if not is_instance_valid(ally):
		return
	_synergy_shield(ally, TeamSynergy.ATLAS_SHIELD)
	_ring(ally.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.4), 7.5)
	_burst(ally.global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 48, 6.0)
	var allies := _synergy_allies(actor, "shield")
	_synergy_hit_threats(actor, ally,
		_synergy_threats(actor, ally, allies), 7.5, 18.0, 1.0)

func _synergy_fire(actor: Node3D, archetype: String, ally: Node3D,
		threats: Array) -> void:
	var action := str(TeamSynergy.synergy_for(archetype)["action"])
	ally.set_meta("synergy_ally_of", actor.get_instance_id())
	ally.set_meta("synergy_ally_until", _synergy_now() + 12.0)
	actor.set_meta("synergy_last_action", action)
	actor.set_meta("synergy_last_ally", ally)
	match action:
		"shield_leap":
			# Heroic leap onto the friend: real arc movement,
			# shield and slam land when the leap timer ends.
			var to_ally: Vector3 = ally.global_position - actor.global_position
			to_ally.y = 0.0
			var dist := maxf(to_ally.length(), 0.01)
			actor.velocity = to_ally / dist * clampf(dist / 0.85, 4.0, 18.0)
			actor.velocity.y = 9.0
			actor.set_meta("synergy_leap_ally", ally)
			actor.set_meta("synergy_leap_left", 0.85)
		"heal_rival":
			var h := _synergy_health(ally)
			var before := float(h.health)
			h.health = minf(float(h.max_health),
				before + float(h.max_health) * TeamSynergy.VESTA_HEAL_FRAC)
			var healed := float(h.health) - before
			_synergy_shield(ally, TeamSynergy.VESTA_BUBBLE)
			_beam_cylinder(actor.global_position + Vector3(0, 1.2, 0),
				ally.global_position + Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.55))
			_ring(ally.global_position + Vector3(0, 0.3, 0), Color(0.4, 1.0, 0.55), 4.5)
			_synergy_hit_threats(actor, ally, threats, 4.5, 0.0, 0.0, 0.0, 12.0)
			if healed > 0.0 and actor.brain != null:
				actor.brain.healed.emit(healed)
		"cover_trap":
			if not threats.is_empty():
				var pursuer: Node3D = threats[0]
				pursuer.set_meta("slow_left", ROPE_TRAP_SLOW_TIME)
				pursuer.set_meta("slow_amount", ROPE_TRAP_SLOW)
				pursuer.set_meta("slow_decay", false)
				_ring(pursuer.global_position + Vector3(0, 0.2, 0),
					Color(0.8, 0.6, 0.3), ROPE_TRAP_TRIGGER_RADIUS)
				actor.velocity += (actor.global_position \
					- pursuer.global_position).normalized() * 6.0
		"grapple_peel":
			if not threats.is_empty():
				var foe: Node3D = threats[0]
				var to_foe: Vector3 = foe.global_position - actor.global_position
				to_foe.y = 0.0
				actor.velocity = to_foe.normalized() * 14.0
				actor.velocity.y = 7.0
				_synergy_hit_threats(actor, ally, [foe], 6.0, 0.0, 3.0)
		"blast_peel":
			actor.velocity.y = 9.0
			_ring(ally.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.5, 0.15), 6.0)
			_burst(ally.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.5, 0.15), 48, 8.0)
			_synergy_hit_threats(actor, ally, threats, 6.0, 15.0, 0.0, 3.0, 12.0)
		"frost_peel":
			var dest: Vector3 = ally.global_position + Vector3(1.5, 0, 0)
			actor.global_position = _terrain.ground_position(dest.x, dest.z, 0.1) \
				if _terrain else dest
			_ring(ally.global_position + Vector3(0, 0.4, 0), Color(0.6, 0.9, 1.0), 4.0)
			_burst(ally.global_position + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0), 48, 8.0)
			_synergy_hit_threats(actor, ally, threats, 4.0, 20.0, 0.0, 3.0)
		"backstab_peel":
			if not threats.is_empty():
				var foe2: Node3D = threats[0]
				var fwd: Vector3 = foe2.get("facing") \
					if foe2.get("facing") != null else Vector3(0, 0, -1)
				fwd.y = 0.0
				if fwd.length() < 0.01:
					fwd = Vector3(0, 0, -1)
				actor.global_position = foe2.global_position \
					- fwd.normalized() * 1.5 + Vector3(0, 0.5, 0)
				_synergy_hit_threats(actor, ally, [foe2], 6.0, 18.0, 2.0)
		"roundhouse_peel":
			_ring(ally.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.7, 0.3), 2.5)
			_synergy_hit_threats(actor, ally, threats, 2.5, 20.0, 1.0, 0.0, 8.0)
		"light_peel":
			var dest2: Vector3 = ally.global_position + Vector3(-1.5, 0, 0)
			actor.global_position = _terrain.ground_position(dest2.x, dest2.z, 0.1) \
				if _terrain else dest2
			_burst(ally.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.4), 40, 6.0)
			_synergy_hit_threats(actor, ally, threats, 8.0, 20.0, 2.0)

## Decision tick, throttled to 4 Hz (lag law): cooldowns and
## the Atlas leap timer run every call, ally picks do not.
func _tick_team_synergy(delta: float) -> void:
	if not _started or _run_over or not _revealed:
		return
	for rival in _rivals:
		if not is_instance_valid(rival):
			continue
		rival.set_meta("synergy_cd",
			maxf(float(rival.get_meta("synergy_cd", 0.0)) - delta, 0.0))
		var leap_left := float(rival.get_meta("synergy_leap_left", 0.0))
		if leap_left > 0.0:
			leap_left -= delta
			rival.set_meta("synergy_leap_left", leap_left)
			if leap_left <= 0.0:
				var ally: Variant = rival.get_meta("synergy_leap_ally", null)
				rival.set_meta("synergy_leap_ally", null)
				if ally != null and is_instance_valid(ally):
					_synergy_atlas_land(rival, ally)
	_synergy_tick_left -= delta
	if _synergy_tick_left > 0.0:
		return
	_synergy_tick_left = 0.25
	for rival in _rivals:
		if not is_instance_valid(rival) or not rival.alive:
			continue
		if rival.brain == null or not rival.brain.enabled:
			continue
		if float(rival.get_meta("synergy_cd", 0.0)) > 0.0:
			continue
		var archetype := str(rival.get_meta("archetype", ""))
		var row: Dictionary = TeamSynergy.synergy_for(archetype)
		if row.is_empty():
			continue
		var allies := _synergy_allies(rival, archetype)
		var candidates: Array = []
		for ally in allies:
			var h := _synergy_health(ally)
			var threats := _synergy_threats(rival, ally, allies)
			candidates.append({"node": ally,
				"hp_frac": float(h.health) / maxf(float(h.max_health), 1.0),
				"dist": rival.global_position.distance_to(ally.global_position),
				"threat_dist": threats[0].global_position.distance_to(
					ally.global_position) if not threats.is_empty() else 1e9,
				"threats": threats})
		var pick: Dictionary = TeamSynergy.pick_ally(archetype, candidates)
		if pick.is_empty():
			continue
		rival.set_meta("synergy_cd", float(row["cooldown"]))
		_synergy_fire(rival, archetype, pick["node"], pick["threats"])

func _tick_rivals(delta: float) -> void:
	for rival in _rivals:
		if is_instance_valid(rival):
			var rxp := float(rival.get_meta("xp", 0.0)) + delta * 2.0
			var rlevel := int(rival.get_meta("level", 1))
			while rlevel < 10 and rxp >= NPC_XP_PER_LEVEL * rlevel:
				rxp -= NPC_XP_PER_LEVEL * rlevel
				rlevel += 1
				# Auto-boost delta lands with the level, same
				# table as the player (HP/damage/speed/crit).
				var rarch := _rival_archetype(_rivals.find(rival))
				var delta_fx := AutoLevels.effects_at(rarch, rlevel)
				var hp_gain := 10.0 + float(delta_fx.get("max_health", 0.0))
				rival.max_health += hp_gain
				rival.health_node.max_health = rival.max_health
				rival.health_node.health = minf(rival.max_health,
					rival.health_node.health + hp_gain)
				if rival.attacker:
					rival.attacker.damage_scale += float(
						delta_fx.get("damage", 0.0))
				rival.set_meta("auto_move_speed",
					AutoLevels.effect(rarch, rlevel, "move_speed"))
				if rival.abilities:
					rival.abilities.crit_chance += float(
						delta_fx.get("crit_chance", 0.0))
			rival.set_meta("xp", rxp)
			rival.set_meta("level", mini(rlevel, 10))
			_apply_rival_mobility(rival, _rival_archetype(_rivals.find(rival)), mini(rlevel, 10))
	for rival in _rivals:
		var flat := Vector2(rival.global_position.x, rival.global_position.z)
		if flat.length() > 57.0:
			var clamped := flat.normalized() * 57.0
			rival.global_position.x = clamped.x
			rival.global_position.z = clamped.y
	for rival in _rivals:
		if not rival.alive:
			# Champion, nemesis, and downed ally never respawn:
			# the offer/arena resolves from their death, and a
			# respawned nemesis could be re-killed for rewards.
			if bool(rival.get_meta("apex_champion", false)) \
					or bool(rival.get_meta("nemesis_body", false)) \
					or bool(rival.get_meta("nemesis_ally", false)):
				continue
			var left := float(rival.get_meta("respawn_left", 12.0)) - delta
			rival.set_meta("respawn_left", left)
			if left <= 0.0:
				var at := _spawns[_rivals.find(rival) + 1]
				rival.respawn(_terrain.ground_position(at.x, at.y, 0.1))
				_set_rival_stealth(rival, false)
				_enable_body(rival)
			continue
		var tech_rush := 1.6 if elapsed < 60.0 else 1.0
		# Bias + portal drive are act-constant (relics and the
		# seeded drive draw change between acts, never within);
		# recomputing them per rival per frame rebuilt an RNG
		# and reshuffled the roster 60x a second (lag hunt).
		var owned: Array = _rival_relics[_rivals.find(rival)]
		var bias_key := hash(owned)
		var bias: Dictionary = rival.get_meta("brain_bias_cache", {})
		if bias.is_empty() or int(rival.get_meta("brain_bias_key", 0)) != bias_key:
			bias = RelicSynergy.brain_bias(owned)
			rival.set_meta("brain_bias_cache", bias)
			rival.set_meta("brain_bias_key", bias_key)
		rival.brain.u_farm = 55.0 * RunConfig.mult(phase, "farm") \
			* tech_rush * float(bias["u_farm"])
		rival.brain.u_fight = 25.0 * RunConfig.mult(phase, "fight") \
			* float(bias["u_fight"])
		rival.brain.sight = 25.0 * RunConfig.mult(phase, "sight") \
			* float(bias["sight"])
		rival.brain.engage_range = rival.brain.sight
		# Center relic preference from the 1-minute mark,
		# harder inside 15 s, lively drive: some come, some do not.
		var drive_key := "%d:%d:%d" % [_run_serial, act, _rivals.size()]
		var drive: Dictionary = rival.get_meta("portal_drive_cache", {})
		if drive.is_empty() or str(rival.get_meta("portal_drive_key", "")) != drive_key:
			drive = _portal_drive(_rivals.find(rival))
			rival.set_meta("portal_drive_cache", drive)
			rival.set_meta("portal_drive_key", drive_key)
		rival.set_meta("portal_drive", drive["label"])
		rival.brain.u_portal = rival.brain.portal_weight(
			RunConfig.act_length(act) - elapsed,
			float(drive["mult"]), float(drive["start"]))
		rival.brain.portal_pos = Vector3.ZERO
		# Predator: wounded player gets hunted, third-party cleanup.
		if _health < _max_health * 0.35:
			rival.brain.u_fight *= 3.0
			rival.brain.aggression = 1.0
		else:
			rival.brain.aggression = clampf(0.75
				+ float(bias["aggression"]), 0.0, 1.0)
		# Brain class kits: Archer kites/traps range, Climber height/speed,
		# Bomber slow distance + big bomb/death boom awareness.
		var arch: String = _rival_archetype(_rivals.find(rival))
		if arch == "archer":
			var rabbit_mult := _artemis_rabbit_mult(
				_artemis_rabbit_stack_count(rival.global_position))
			rival.speed_scale = ARTEMIS_SPEED_MULT * rabbit_mult \
				* (1.0 + float(rival.get_meta("relic_move_speed", 0.0)))
			if rival.attacker:
				rival.attacker.base_cooldown_mult = 1.0 / rabbit_mult
			rival.brain.kite_scale = 1.6
		elif arch == "climber":
			rival.speed_scale = 1.26
			rival.brain.kite_scale = 0.7
		elif arch == "bomber":
			rival.speed_scale = 0.70
			rival.brain.kite_scale = 1.4
		elif arch == "phantom":
			rival.speed_scale = 1.15
			rival.brain.kite_scale = 0.8
		elif arch == "starfall":
			rival.speed_scale = 1.15
			rival.brain.kite_scale = 1.5
		elif arch == "shield":
			rival.speed_scale = 0.90
			rival.brain.kite_scale = 0.8
		else:
			rival.speed_scale = 1.0
		# Auto-level speed folds on every class, archer included
		# (its branch already folded relic speed; auto is apart).
		rival.speed_scale *= 1.0 + float(
			rival.get_meta("auto_move_speed", 0.0))
		if bool(rival.get_meta("stealthed", false)):
			var stealth_left := float(rival.get_meta("stealth_left", 0.0)) - delta
			rival.set_meta("stealth_left", stealth_left)
			if stealth_left <= 0.0:
				_set_rival_stealth(rival, false)
		# Rival kit abilities, player-matching cooldowns.
		var kit_cd := float(rival.get_meta("kit_cd", 0.0)) - delta
		rival.set_meta("kit_cd", kit_cd)
		var dist_p: float = rival.global_position.distance_to(_player.global_position)
		if kit_cd <= 0.0 and dist_p < 12.0:
			if arch == "archer" and dist_p < 5.0:
				var rival_vines := int(rival.get_meta("level", 1)) >= CLASS_JUMP_LEVEL
				rival.set_meta("kit_cd", VINES_COOLDOWN if rival_vines else ROPE_TRAP_COOLDOWN)
				rival.velocity += (rival.global_position - _player.global_position).normalized() * 10.0
				_class_zones.append({"pos": rival.global_position,
					"left": TRAP_ARMED_TIME,
					"radius": VINES_TRIGGER_RADIUS if rival_vines else ROPE_TRAP_TRIGGER_RADIUS,
					"kind": "vines_trap" if rival_vines else "rope_trap",
					"owner": "rival"})
			elif arch == "climber":
				rival.set_meta("kit_cd", 6.0)
				rival.velocity.y = 9.0
			elif arch == "phantom" and dist_p < 12.0:
				rival.set_meta("kit_cd", 30.0)
				# Only an enemy Phantom vanishes to hunt.
				# Neutral/friendly Lilith stays visible.
				var pdisp := str(_rival_entry(rival.rival_name).get(
					"disposition", "enemy"))
				if pdisp in ["enemy", "nemesis", "aggressive"]:
					_set_rival_stealth(rival, true)
			elif arch == "monk" and dist_p < 3.0:
				# Roundhouse: player monk dash landing, rival cadence.
				# AoE doubled with the player kick, kick slow too.
				rival.set_meta("kit_cd", 6.0)
				for foe in _foe_candidates(rival):
					if foe.global_position.distance_to(rival.global_position) < MONK_KICK_RADIUS:
						_apply_monk_kick_slow(foe)
						foe.health_node.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "enemy", "from": rival, "chain": true})
			elif arch == "starfall" and dist_p < 6.0:
				# Blink out to chakram range, player distance 8m.
				rival.set_meta("kit_cd", 8.0)
				var away: Vector3 = (rival.global_position - _player.global_position)
				away.y = 0.0
				if away.length() > 0.1:
					var dest: Vector3 = rival.global_position + away.normalized() * 8.0
					rival.global_position = _terrain.ground_position(dest.x, dest.z, 0.1)
			elif arch == "bomber" and dist_p < 6.0:
				rival.set_meta("kit_cd", 10.0)
				rival.velocity.y = 9.0
				for foe in _foe_candidates(rival):
					if foe.global_position.distance_to(rival.global_position) < 3.0:
						foe.set_meta("slow_left", 3.0)
						foe.health_node.take_hit({"damage": 15.0, "kind": "blunt", "mode": "melee", "team": "enemy", "from": rival, "chain": true})
		rival.refresh_label()
		rival.refresh_weapon_visual()
	_tick_team_synergy(delta)

## Purple diamond premium drop (docs/RUN_ECONOMY.md): faceted
## violet octahedron, white-hot core, halo ring, orbiting
## sparkles, spinning and bobbing. Ground drop, never
## instant-banked; walk over it to bank one gem.
func _spawn_gem_drop(at: Vector3) -> void:
	if _gem_drops.size() >= 12:
		_gem_drops[0]["amount"] = int(_gem_drops[0].get("amount", 1)) + 1
		return
	var root := Node3D.new()
	add_child(root)
	root.global_position = at + Vector3(0, 0.9, 0)
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.42, 0.72, 0.42)
	gem.mesh = prism
	gem.rotation_degrees = Vector3(0, 45, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.25, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.2, 1.0)
	mat.emission_energy_multiplier = 1.6
	mat.metallic = 0.35
	mat.roughness = 0.15
	gem.material_override = mat
	root.add_child(gem)
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	core.mesh = sphere
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1, 0.95, 1)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1, 0.9, 1)
	core_mat.emission_energy_multiplier = 2.5
	core.material_override = core_mat
	root.add_child(core)
	var halo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.42
	halo.mesh = torus
	halo.rotation_degrees = Vector3(90, 0, 0)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(0.85, 0.6, 1.0, 0.75)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.emission_enabled = true
	halo_mat.emission = Color(0.7, 0.4, 1.0)
	halo.material_override = halo_mat
	root.add_child(halo)
	var sparkles: Array = []
	for i in 3:
		var sp := MeshInstance3D.new()
		var ss := SphereMesh.new()
		ss.radius = 0.035
		ss.height = 0.07
		sp.mesh = ss
		sp.material_override = core_mat
		root.add_child(sp)
		sparkles.append(sp)
	for part in [gem, core, halo] + sparkles:
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gem_drops.append({"amount": 1, "node": root, "gem": gem, "halo": halo,
		"sparkles": sparkles, "t": _rng.randf() * TAU})
	if _sound:
		_sound.play_at("pickup", at)
	_popup(at + Vector3(0, 2.4, 0), "◆", Color(0.85, 0.55, 1.0))

func _tick_gem_drops(delta: float) -> void:
	for entry in _gem_drops.duplicate():
		var root: Node3D = entry["node"]
		if not is_instance_valid(root):
			_gem_drops.erase(entry)
			continue
		entry["t"] = float(entry["t"]) + delta
		var t: float = entry["t"]
		var ground: float = _terrain.height_at(
			root.global_position.x, root.global_position.z) + 0.9
		root.global_position.y = ground + 0.18 * sin(t * 2.6)
		(entry["gem"] as Node3D).rotate_y(delta * 2.8)
		(entry["halo"] as Node3D).rotate_z(delta * 1.4)
		var sparkles: Array = entry["sparkles"]
		for i in sparkles.size():
			var a := t * 3.2 + TAU * float(i) / float(sparkles.size())
			(sparkles[i] as Node3D).position = Vector3(
				cos(a) * 0.5, 0.22 * sin(t * 4.0 + float(i)), sin(a) * 0.5)
		var gem_dist := root.global_position.distance_to(
			_player.global_position + Vector3(0, 0.9, 0))
		if _started and gem_dist < 7.0:
			root.global_position = root.global_position.move_toward(
				_player.global_position + Vector3(0, 0.9, 0), delta * 10.0)
		if _started and gem_dist < 1.5:
			var gem_amount := int(entry.get("amount", 1))
			_meta.earn_gems(gem_amount)
			_stats["gems"] += gem_amount
			_show_toast("◆ +%d gem (bank: %d)" % [gem_amount, _meta.gems])
			if _sound:
				_sound.play("pickup")
			root.queue_free()
			_gem_drops.erase(entry)

func _collect_xp(amount: int) -> void:
	_xp += amount
	while _level < 10 and _xp >= PLAYER_XP_PER_LEVEL * _level:
		_xp -= PLAYER_XP_PER_LEVEL * _level
		_level += 1
		_skill_tree.add_points(1)
		# Auto-boost applies now, not as panel text: recompute
		# folds the new level's totals (HP/damage/speed/crit)
		# before the full heal lands on the grown bar.
		_recompute_stats(false)
		_apply_mobility()
		_player_health.health = _max_health
		_health = _max_health
		_show_toast("Level %d: %s. Full HP, skill point earned." % [
			_level, AutoLevels.boost(_class_id, _level)])
		var lb2 := LevelupBurst.new()
		add_child(lb2)
		lb2.trigger(_level)
		lb2.finished.connect(lb2.queue_free)
	if _sound:
		_sound.play("pickup")

## Spectral blade skin: tapered violet steel, white-hot edge,
## gold guard, dark grip, glowing core gem. Shared meshes and
## materials across all three blades, shadows off, cull 44m.
func _make_spectral_blade() -> Node3D:
	if _blade_meshes.is_empty():
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.62, 0.55, 0.95)
		steel.metallic = 0.85
		steel.roughness = 0.22
		steel.emission_enabled = true
		steel.emission = Color(0.38, 0.22, 0.85)
		steel.emission_energy_multiplier = 0.7
		var edge := StandardMaterial3D.new()
		edge.albedo_color = Color(0.95, 0.92, 1.0)
		edge.emission_enabled = true
		edge.emission = Color(0.85, 0.75, 1.0)
		edge.emission_energy_multiplier = 2.2
		edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.92, 0.68, 0.22)
		gold.metallic = 0.9
		gold.roughness = 0.3
		var grip := StandardMaterial3D.new()
		grip.albedo_color = Color(0.16, 0.10, 0.24)
		grip.roughness = 0.8
		var body := BoxMesh.new()
		body.size = Vector3(0.05, 0.78, 0.20)
		var tip := CylinderMesh.new()
		tip.top_radius = 0.0
		tip.bottom_radius = 0.11
		tip.height = 0.30
		tip.radial_segments = 4
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.02, 0.86, 0.035)
		var guard := BoxMesh.new()
		guard.size = Vector3(0.10, 0.07, 0.34)
		var grip_mesh := CylinderMesh.new()
		grip_mesh.top_radius = 0.035
		grip_mesh.bottom_radius = 0.04
		grip_mesh.height = 0.24
		var gem := SphereMesh.new()
		gem.radius = 0.055
		gem.height = 0.11
		_blade_meshes = {"body": body, "tip": tip, "edge": edge_mesh,
			"guard": guard, "grip": grip_mesh, "gem": gem,
			"steel": steel, "edge_mat": edge, "gold": gold,
			"grip_mat": grip}
	var root := Node3D.new()
	root.name = "SpectralBlade"
	var parts := [
		["body", "steel", Vector3(0, 0.12, 0), Vector3.ZERO],
		["tip", "steel", Vector3(0, 0.66, 0), Vector3(0, PI / 4.0, 0)],
		["edge", "edge_mat", Vector3(0, 0.16, 0.115), Vector3.ZERO],
		["guard", "gold", Vector3(0, -0.30, 0), Vector3.ZERO],
		["grip", "grip_mat", Vector3(0, -0.45, 0), Vector3.ZERO],
		["gem", "edge_mat", Vector3(0, -0.60, 0), Vector3.ZERO],
	]
	for part in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = _blade_meshes[part[0]]
		mi.material_override = _blade_meshes[part[1]]
		mi.position = part[2]
		mi.rotation = part[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 44.0
		root.add_child(mi)
	return root


func _tick_orbitals(delta: float) -> void:
	_tick_gem_drops(delta)
	var collected_xp := 0
	for entry in _xp_orbs.duplicate():
		var orb: MeshInstance3D = entry["node"]
		var dist := orb.global_position.distance_to(_player.global_position)
		var suck: bool = _portal_open or _act_cleared
		var magnet: bool = suck or dist < 4.5
		var ground: float = _terrain.height_at(orb.global_position.x, orb.global_position.z) + 0.4
		# Ground settle only while idle: clamping a magneting orb
		# fights the pull uphill and can stall collection.
		if orb.global_position.y > ground and not magnet:
			orb.global_position.y = maxf(orb.global_position.y - delta * 6.0, ground)
		if magnet:
			orb.global_position = orb.global_position.move_toward(
				_player.global_position + Vector3(0, 1, 0), delta * (18.0 if suck else 9.0))
		# Collect measured after the move, to the magnet target
		# point, not pre-move to the feet.
		if orb.global_position.distance_to(_player.global_position + Vector3(0, 1, 0)) < 1.1:
			collected_xp += int(entry["amount"])
			_collect_xp(int(entry["amount"]))
			orb.queue_free()
			_xp_orbs.erase(entry)
	if collected_xp > 0:
		# Number only, no words: collection is undeniable.
		_popup(_player.global_position + Vector3(0, 2.6, 0),
			"+%d" % collected_xp, Color(0.72, 0.38, 1.0))
	# Blob shadows under every actor.
	var actors: Array = [_player] + _rivals + _creatures
	while _blob_shadows.size() < actors.size():
		var disc := MeshInstance3D.new()
		if _blob_mesh == null:
			_blob_mesh = CylinderMesh.new()
			_blob_mesh.top_radius = 0.55
			_blob_mesh.bottom_radius = 0.55
			_blob_mesh.height = 0.02
			_blob_mat = StandardMaterial3D.new()
			_blob_mat.albedo_color = Color(0, 0, 0, 0.45)
			_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		disc.mesh = _blob_mesh
		disc.material_override = _blob_mat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.visibility_range_end = 44.0
		add_child(disc)
		_blob_shadows.append(disc)
	for i in actors.size():
		var actor: Node3D = actors[i]
		_blob_shadows[i].visible = actor.visible and not _body_stealthed(actor) \
			and actor.global_position.distance_squared_to(_player.global_position) < 52.0 * 52.0
		_blob_shadows[i].global_position = Vector3(actor.global_position.x,
			(_terrain.height_at(actor.global_position.x, actor.global_position.z) if _terrain else actor.global_position.y) + 0.06,
			actor.global_position.z)
	for entry in _pending_hits.duplicate():
		if entry.has("tracer") and is_instance_valid(entry["tracer"]) and is_instance_valid(entry["target"]):
			var from_pos: Vector3 = _orbitals[0].global_position if not _orbitals.is_empty() else _player.global_position + Vector3(0, 2, 0)
			var to_pos: Vector3 = entry["target"].global_position + Vector3(0, 1, 0)
			var beam: MeshInstance3D = entry["tracer"]
			beam.global_position = (from_pos + to_pos) * 0.5
			beam.look_at(to_pos, Vector3.UP)
			beam.rotate_object_local(Vector3.RIGHT, PI / 2.0)
			var pulse := 1.0 + sin(Time.get_ticks_msec() / 30.0) * 0.8
			beam.scale = Vector3(pulse, from_pos.distance_to(to_pos), pulse)
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			_pending_hits.erase(entry)
			if entry.has("tracer") and is_instance_valid(entry["tracer"]):
				entry["tracer"].queue_free()
				continue
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(_player.global_position) < 12.0:
					foe.health_node.take_hit({"damage": float(entry["damage"]),
						"kind": "slash", "mode": "projectile", "team": "player",
						"from": _player, "chain": true})
					break
	# Fall damage: track peak height while airborne, dash negates.
	if not _player.is_on_floor():
		_fall_peak = maxf(_fall_peak, _player.global_position.y)
		if _player.leap_active:
			_leap_was_active = true
	elif _fall_peak > 0.0 or _leap_was_active:
		var drop := _fall_peak - _player.global_position.y
		# Heroic leap landing always slams (stun 1s in
		# _shield_slam), even landing uphill with a small drop.
		if _class_id == "shield" and _leap_was_active:
			_shield_slam()
		elif _class_id == "shield":
			_atlas_landing_thud(drop)
		if _class_id == "climber" and drop > 1.2:
			_zephyr_landing_slam(drop)
		if _class_id != "climber" and drop > 8.0 and not _player.dashing:
			_damage_player((drop - 8.0) * 4.0)
			_show_toast("Fall damage. Dash at landing to negate.")
		_fall_peak = 0.0
		_leap_was_active = false
	var want := (1 if _meta.has_unlock("companion") else 0) + int(_effect("orbitals")) + (int(_relic_behavior()["extra_blades"]) if _effect("orbitals") > 0.0 else 0)
	while _orbitals.size() < want:
		if _orbitals.is_empty() and _meta.has_unlock("companion"):
			var orb := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.2
			sphere.height = 0.4
			orb.mesh = sphere
			orb.material_override = Textures.material("metal", Color(0.6, 0.85, 1.0), 0.4)
			add_child(orb)
			_orbitals.append(orb)
		else:
			var blade := _make_spectral_blade()
			add_child(blade)
			_orbitals.append(blade)
	while _orbitals.size() > want:
		_orbitals.pop_back().queue_free()
	if _class_id == "climber" and (_skill_tree.is_unlocked("fan_of_knives") or _effect("fan_of_knives") > 0.0) and _started and not _run_over:
		var fan: float = float(_player.get_meta("fan_left", 30.0)) - delta
		if fan <= 0.0:
			_player.set_meta("fan_left", 30.0)
			for foe in _foe_candidates(_player):
				if foe.get("kind") not in ["rat", "rabbit"] and foe.global_position.distance_to(_player.global_position) < 8.0:
					foe.health_node.take_hit({"damage": 14.0, "kind": "slash", "mode": "projectile", "team": "player", "from": _player, "chain": true})
			_ring(_player.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4), 8.0)
			_burst(_player.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 40, 8.0)
		else:
			_player.set_meta("fan_left", fan)
	_orbital_shot -= delta * (2.0 if _effect("proc_doubler") > 0.0 else 1.0) * float(_relic_behavior()["proc_mult"])
	if want > 0 and _orbital_shot <= 0.0:
		_orbital_shot = 1.0
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 8.0 and foe.get("kind") != "bat":
				foe.health_node.take_hit({"damage": 9.0, "kind": "pierce",
					"mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
				_orb_recoil = 1.0
				var tracer := MeshInstance3D.new()
				var ts := CylinderMesh.new()
				ts.top_radius = 0.035
				ts.bottom_radius = 0.035
				ts.height = 1.0
				tracer.mesh = ts
				var tmat := StandardMaterial3D.new()
				tmat.albedo_color = Color(0.5, 0.9, 1.0)
				tmat.emission_enabled = true
				tmat.emission = Color(0.4, 0.85, 1.0)
				tracer.material_override = tmat
				add_child(tracer)
				tracer.global_position = _orbitals[0].global_position if not _orbitals.is_empty() else _player.global_position + Vector3(0, 2, 0)
				tracer.visible = not _player_stealthed()
				_pending_hits.append({"left": 0.45, "damage": 0.0, "tracer": tracer, "target": foe})
				if _sound:
					_sound.play("shoot")
				break
	var t := Time.get_ticks_msec() / 1000.0
	var right := Vector3(cos(_cam_yaw), 0, -sin(_cam_yaw))
	var back := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	_orb_recoil = maxf(_orb_recoil - delta * 5.0, 0.0)
	for i in _orbitals.size():
		if i == 0 and _meta.has_unlock("companion"):
			# Familiar hovers over the shoulder, recoils when it shoots.
			_orbitals[i].global_position = _player.global_position \
				+ right * 0.9 + back * (0.4 + _orb_recoil * 0.35) \
				+ Vector3(0, 2.1 + sin(t * 3.0) * 0.15 + _orb_recoil * 0.2, 0)
			_orbitals[i].scale = Vector3.ONE * (1.0 + _orb_recoil * 0.5)
		else:
			# Three spectral blades, one speed: blade index
			# excludes the companion familiar so spacing stays
			# an even 120 degrees and every blade moves alike.
			var blade_i := i - (1 if _meta.has_unlock("companion") else 0)
			var blade_n := maxi(_orbitals.size() - (1 if _meta.has_unlock("companion") else 0), 1)
			var angle := t * BLADE_ORBIT_SPEED + TAU * float(blade_i) / float(blade_n)
			_orbitals[i].global_position = _player.global_position \
				+ Vector3(cos(angle) * BLADE_ORBIT_RADIUS, BLADE_ORBIT_HEIGHT, sin(angle) * BLADE_ORBIT_RADIUS)
			_orbitals[i].rotation = Vector3(0, -angle, t * 9.0)
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_orbitals[i].global_position) < 2.0:
				foe.health_node.take_hit({"damage": 6.0, "kind": "slash",
					"mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true})
	_suppress_relic_vfx = _player_stealthed()
	var proc_rate := (2.0 if _effect("proc_doubler") > 0.0 else 1.0) * (1.4 if _class_id == "mage" else 1.0) * float(_relic_behavior()["proc_mult"])
	# Auto abilities on long cooldowns: nova, volley, big shot.
	if _effect("auto_nova") > 0.0:
		_auto_timers["nova"] = float(_auto_timers["nova"]) - delta * proc_rate
		if float(_auto_timers["nova"]) <= 0.0:
			_auto_timers["nova"] = 12.0
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(_player.global_position) < 7.0:
					foe.health_node.take_hit({"damage": 22.0, "kind": "blunt",
						"mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true})
			_burst(_player.global_position + Vector3(0, 1, 0), Color(1.0, 0.55, 0.2), 80, 10.0)
			_ring(_player.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.55, 0.2), 7.0)
			if not _player_stealthed(): _shake = maxf(_shake, 0.25)
			if _sound:
				_sound.play_at("explode", _player.global_position)
	if _effect("auto_volley") > 0.0:
		_auto_timers["volley"] = float(_auto_timers["volley"]) - delta * proc_rate
		if float(_auto_timers["volley"]) <= 0.0:
			_auto_timers["volley"] = 8.0
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(_player.global_position) < 16.0:
					foe.health_node.take_hit({"damage": 10.0, "kind": "pierce",
						"mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
					_burst(foe.global_position + Vector3(0, 1.5, 0), Color(0.95, 0.9, 0.4), 24, 6.0)
	if _effect("auto_bigshot") > 0.0:
		_auto_timers["bigshot"] = float(_auto_timers["bigshot"]) - delta * proc_rate
		if float(_auto_timers["bigshot"]) <= 0.0:
			_auto_timers["bigshot"] = 15.0
			var toughest: Node3D = null
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(_player.global_position) < 24.0 \
						and (toughest == null or foe.health > toughest.health):
					toughest = foe
			if toughest != null:
				toughest.health_node.take_hit({"damage": 45.0, "kind": "pierce",
					"mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
				_burst(toughest.global_position + Vector3(0, 1.5, 0), Color(1.0, 0.35, 0.3), 64, 9.0)
				_ring(toughest.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.35, 0.3), 3.0)
				if _sound:
					_sound.play("shoot")
	if _effect("gravity_vortex") > 0.0:
		_auto_timers["vortex"] = float(_auto_timers.get("vortex", 14.0)) - delta * proc_rate
		if float(_auto_timers["vortex"]) <= 0.0:
			_auto_timers["vortex"] = 14.0
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(_player.global_position) < 18.0:
					foe.global_position = foe.global_position.move_toward(_player.global_position, 6.0)
			_ring(_player.global_position + Vector3(0, 0.5, 0), Color(0.7, 0.5, 1.0), 10.0)
			_burst(_player.global_position + Vector3(0, 1.5, 0), Color(0.7, 0.5, 1.0), 56, 7.0)
	for spec in [["cyclone_sigil", 10.0], ["auto_mortar", 11.0], ["auto_mend", 9.0], ["auto_snare", 10.0], ["auto_lance", 6.0]]:
		var rid: String = spec[0]
		if _effect(rid) <= 0.0:
			continue
		_auto_timers[rid] = float(_auto_timers.get(rid, float(spec[1]))) - delta * proc_rate
		if float(_auto_timers[rid]) > 0.0:
			continue
		_auto_timers[rid] = float(spec[1])
		var radius := float(_relic_behavior()["radius_mult"])
		match rid:
			"cyclone_sigil":
				for foe in _foe_candidates(_player):
					var to_foe: Vector3 = foe.global_position - _player.global_position
					if to_foe.length() < 9.0 * radius:
						foe.health_node.take_hit({"damage": 12.0, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true, "knockback": 6.0, "direction": to_foe.normalized()})
				_ring(_player.global_position + Vector3(0, 0.5, 0), Color(0.65, 0.85, 1.0), 9.0 * radius)
			"auto_mortar":
				var toughest: Node3D = null
				for foe in _foe_candidates(_player):
					if foe.global_position.distance_to(_player.global_position) < 22.0 and (toughest == null or foe.health > toughest.health):
						toughest = foe
				if toughest != null:
					for foe in _foe_candidates(_player):
						if foe.global_position.distance_to(toughest.global_position) < 4.5 * radius:
							foe.health_node.take_hit({"damage": 26.0, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true, "blast": true})
					_burst(toughest.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.25), 48, 9.0)
			"auto_mend":
				if _player_health.health < _max_health:
					_heal_player(_max_health * 0.04 * float(_relic_behavior()["heal_cap_mult"]))
				else:
					_player_health.add_shield(8.0)
			"auto_snare":
				for foe in _foe_candidates(_player):
					if foe.global_position.distance_to(_player.global_position) < 12.0 * radius:
						foe.set_meta("slow_left", 2.5)
				_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.55, 0.9, 0.6), 8.0 * radius)
			"auto_lance":
				var nearest: Node3D = null
				for foe in _foe_candidates(_player):
					if foe.global_position.distance_to(_player.global_position) < 18.0 and (nearest == null or foe.global_position.distance_to(_player.global_position) < nearest.global_position.distance_to(_player.global_position)):
						nearest = foe
				if nearest != null:
					nearest.health_node.take_hit({"damage": 20.0, "kind": "pierce", "mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
					_burst(nearest.global_position + Vector3(0, 1.5, 0), Color(1.0, 0.9, 0.55), 28, 8.0)
	if _effect("storm_crown") > 0.0:
		_storm_timer -= delta * (2.0 if _effect("proc_doubler") > 0.0 else 1.0) * float(_relic_behavior()["proc_mult"])
		if _storm_timer <= 0.0:
			_storm_timer = 3.0
			var best: Node3D = null
			for foe in _foe_candidates(_player):
				if foe.global_position.distance_to(_player.global_position) < 15.0 \
						and (best == null or foe.health > best.health):
					best = foe
			if best != null:
				best.health_node.take_hit({"damage": 18.0, "kind": "pierce",
					"mode": "projectile", "team": "player", "from": _player, "chain": true, "relic": true})
				_burst(best.global_position + Vector3(0, 2.0, 0), Color(0.7, 0.85, 1.0), 48, 8.0)
				if _sound:
					_sound.play_at("explode", _player.global_position)

	_suppress_relic_vfx = false

func _tick_run_loop(_delta: float) -> void:
	if act >= 4 and not _run_over \
			and elapsed >= RunConfig.act_length(act) \
			and not _nemesis_toolkit.premium_pending():
		# Arena clock out with the nemesis alive: it slips away,
		# run ends with no premium. No portal, no Act 4 retain
		# loop, no softlock waiting on an unreachable kill.
		_show_toast("The Nemesis slips away.")
		_end_run(true)
		return
	if not _portal_open and act < 4 \
			and elapsed >= RunConfig.act_length(act):
		if act < 3 or _champion_dead:
			_portal_open = true
			_show_toast("Portal open at the shrine.")
			_beep(880.0, 0.25)
	if _shrine_gem != null and is_instance_valid(_shrine_gem):
		var pulse := 1.0 + (0.25 * sin(Time.get_ticks_msec() / 180.0) if _portal_open else 0.0)
		_shrine_gem.scale = Vector3.ONE * pulse
		_shrine_gem.rotation.y += _delta * (2.2 if _portal_open else 0.4)
	if _shrine_column != null and is_instance_valid(_shrine_column):
		_shrine_column.visible = _portal_open or phase == "eclipse"
	if _shrine_rune_mat != null:
		var wake := 1.6 + 0.7 * sin(Time.get_ticks_msec() / 220.0) if _portal_open else 0.4
		_shrine_rune_mat.emission_energy_multiplier = wake
		_shrine_rune_mat.albedo_color.a = 0.85 if _portal_open else 0.35
	if _portal_open and not _act_cleared and Vector2(
			_player.global_position.x, _player.global_position.z).length() < 3.2:
		# Relic center block (Micheal, 2026-12-18): an enemy
		# rival holding the center blocks the relic and the
		# end of the match. Neutral and friend never block.
		# Clear the center, then the portal takes you.
		var blockers := _center_blockers()
		if blockers.is_empty():
			_complete_act()
		elif Time.get_ticks_msec() - int(get_meta("center_block_toast_at", 0)) > 3000:
			set_meta("center_block_toast_at", Time.get_ticks_msec())
			_show_toast("Center held by %s. Clear it to claim the relic." % ", ".join(blockers))

## Center zone: the shrine ring rivals converge on. An alive
## enemy or nemesis rival inside it blocks the portal relic;
## neutral and friendly rivals never block, dead never block.
const CENTER_BLOCK_RADIUS := 7.0
func _center_blockers() -> Array:
	var out: Array = []
	for rival in _rivals:
		if not is_instance_valid(rival) or not rival.alive:
			continue
		if Vector2(rival.global_position.x,
				rival.global_position.z).length() > CENTER_BLOCK_RADIUS:
			continue
		var disp := str(_rival_entry(rival.rival_name).get(
			"disposition", "enemy"))
		if disp in ["enemy", "nemesis", "aggressive"]:
			out.append(rival.rival_name)
	return out

func _portal_blocked() -> bool:
	return not _center_blockers().is_empty()

func _complete_act() -> void:
	if _act_cleared:
		return
	_act_cleared = true
	_portal_open = false
	_stats["acts"] += 1
	_meta.record_act_clear(act, _meta.difficulty)
	# Ten total Nightmare endless days survived earns
	# eat-anytime. Unannounced easter egg: no toast here.
	_meta.record_endless_day_survived(_endless)
	_earn_shards(10, "act")
	# Relic screen first (double synergy options, OK/Delete/
	# Continue, swap at five), then countdown + hotload +
	# cleanup, or on Act 4 victory the retain-one choice.
	if act >= 3 and not _endless:
		_show_relic_screen(_show_retain_screen)
		return
	_heal_player(_max_health * 0.3)
	if act >= 3 and _endless:
		_endless_loop += 1
		_show_toast("Endless loop %d. Harder, richer." % _endless_loop)
		act = -1
	_show_relic_screen(_advance_act)

func _advance_act() -> void:
	if _meta.endless_prize_pending:
		_show_endless_prize_popup()
		return
	## Rivals are auto-granted real relics from the same pool, weighted toward
	## their synergy and archetype. No flat stat drip: a rival who
	## drafts Blood Pact hits harder and heals worse, same as you.
	var drafted: Array[String] = []
	var by_id := _relics_by_id()
	for i in _rivals.size():
		if _rival_relics[i].size() >= RelicSynergy.PLAYER_RELIC_CAP:
			continue
		var pool: Array = []
		for relic in _relics:
			if relic.id not in _rival_relics[i]:
				pool.append(relic.id)
		var rng := RandomNumberGenerator.new()
		rng.seed = RunConfig.derive_seed(run_seed, act) + 424243 + i * 7919
		var pick := RelicSynergy.draft_pick(pool, _rival_relics[i],
			_rival_archetype(i), rng)
		if pick != "":
			_rival_relics[i].append(pick)
			drafted.append("%s: %s" % [_rivals[i].rival_name,
				str(by_id[pick].title)])
	if not drafted.is_empty():
		_show_toast("Rivals gain relics. " + ", ".join(drafted))
	_panel.visible = false
	_panel_id = ""
	_sell_all_barehanded()
	_begin_act_transition(act + 1)

## Act win: sell all materials for gold, next act barehanded.
## Level/skills and run relics stay for the run only.
func _sell_all_barehanded() -> void:
	var tiers := {"wood": 1, "stone": 1, "herb": 1, "iron_ore": 2,
		"hide": 2, "meat": 2, "rope": 2, "bandage": 2,
		"cooked_meat": 3, "gold_ore": 5}
	var haul: Array = []
	for id in tiers:
		if _bag.count(id) > 0:
			haul.append({"tier": int(tiers[id]), "count": _bag.count(id)})
			_bag.remove(id, _bag.count(id))
	var gold := RunEconomy.convert_home(haul, true)
	if gold > 0:
		_meta.earn_gold(gold)
		_stats["gold"] += gold
		_show_toast("Act win: materials sold for %d gold. Tools and weapons keep building." % gold)
	_refresh_player_weapon()
	_refresh_hotbar()

var _player_dying := false

## Player death fall: body falls for 0.6s before the summary panel.
## Input/physics stop now; the panel waits for the fall.
func _on_player_died() -> void:
	# Revive Grace (auto L10, interpretation flagged): once per
	# run, death becomes a 50% revive instead of run over.
	if _effect("revive_grace") > 0.0 \
			and not bool(get_meta("revive_grace_used", false)) \
			and not _run_over:
		set_meta("revive_grace_used", true)
		_player_health.health = _max_health * 0.5
		_health = _player_health.health
		_ring(_player.global_position + Vector3(0, 0.4, 0),
			Color(0.4, 1.0, 0.55), 4.5)
		_burst(_player.global_position + Vector3(0, 1.0, 0),
			Color(0.4, 1.0, 0.55), 64, 7.0)
		_show_toast("Revive Grace.")
		return
	if _class_id == "bomber":
		_bomber_death_boom(_player.global_position, _player)
	if _touch: _touch.release_all()
	if _run_over or _player_dying:
		return
	ClassStats.record(_meta.class_stats, _class_id, "deaths", 1)
	_meta.save_meta()
	_player_dying = true
	_run_over = true
	_shake = 0.5
	_player.velocity = Vector3.ZERO
	_player.move_input = Vector2.ZERO
	_player.set_physics_process(false)
	var anim := _body_anim(_player)
	if anim != null:
		anim.start_death_fall(0.6)
	else:
		_player.visible = false
	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		_end_run(false)
		_player_dying = false)

func _scoreboard_totals() -> Dictionary:
	var totals := {"rival_damage": 0.0, "player_damage": 0.0,
		"healing": 0.0, "rival_kills": 0}
	for row in _scoreboard.values():
		for key in totals:
			totals[key] = float(totals[key]) + float(row.get(key, 0.0)) \
				if key != "rival_kills" else int(totals[key]) + int(row.get(key, 0))
	return totals

func _score_label(text: String, color: Color, size: int = 16,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

## Scoreboard panel section: per act separated, rival damage
## to player, player damage, total healing, rival kills, and
## each rival's dealt/taken/kills inside that act. Character
## icons and normalized names on every row: player archetype
## in the header, rival person only per row, never the class.
## No clutter: zero acts and zero rivals never render.
func _add_scoreboard() -> void:
	var gold := Color(1.0, 0.82, 0.35)
	var cream := Color(0.96, 0.92, 0.82)
	var muted := Color(0.72, 0.68, 0.78)
	var player_title := str(CLASSES.get(_class_id, {}).get(
		"title", _class_id))
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	head_row.add_child(_score_icon(player_title))
	head_row.add_child(_score_label(
		"SCOREBOARD · You, %s" % player_title, gold, 20,
		HORIZONTAL_ALIGNMENT_LEFT))
	_panel_box.add_child(head_row)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_box.add_child(grid)
	grid.add_child(_score_label("", gold, 15))
	for title in ["Act / Rival", "Rival dmg to you", "Your damage",
			"Healing", "Rival kills"]:
		grid.add_child(_score_label(title, gold, 15,
			HORIZONTAL_ALIGNMENT_LEFT if title == "Act / Rival"
			else HORIZONTAL_ALIGNMENT_RIGHT))
	var keys: Array = _scoreboard.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return a.naturalnocasecmp_to(b) < 0)
	var any_live := false
	for key in keys:
		var row: Dictionary = _scoreboard[key]
		if not _score_row_live(row):
			continue
		any_live = true
		grid.add_child(_score_icon(player_title))
		grid.add_child(_score_label(key, cream, 17, HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(_score_label(str(int(round(float(row["rival_damage"])))), cream, 17))
		grid.add_child(_score_label(str(int(round(float(row["player_damage"])))), cream, 17))
		grid.add_child(_score_label(str(int(round(float(row["healing"])))), Color(0.55, 1.0, 0.65), 17))
		grid.add_child(_score_label(str(int(row["rival_kills"])), cream, 17))
		var rivals: Dictionary = row.get("rivals", {})
		var names: Array = rivals.keys()
		names.sort_custom(func(a: String, b: String) -> bool:
			var ra: Dictionary = rivals[a]
			var rb: Dictionary = rivals[b]
			if int(ra["kills"]) != int(rb["kills"]):
				return int(ra["kills"]) > int(rb["kills"])
			return float(ra["dealt"]) > float(rb["dealt"]))
		for name_key in names:
			var rival_row: Dictionary = rivals[name_key]
			if float(rival_row.get("dealt", 0.0)) <= 0.0 \
					and float(rival_row.get("taken", 0.0)) <= 0.0 \
					and int(rival_row.get("kills", 0)) <= 0:
				continue
			var entry := RivalRoster.entry_for(
				str(rival_row.get("archetype", name_key)))
			var display_name := str(rival_row.get("name",
				entry.get("name", name_key)))
			var display_title := str(rival_row.get("title",
				entry.get("title", "")))
			# Tap the rival (icon or name) and their farm stat
			# card opens over the board; Back returns here.
			var arch := str(rival_row.get("archetype", name_key))
			var icon_btn := TextureButton.new()
			icon_btn.custom_minimum_size = Vector2(28, 28)
			icon_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			icon_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_btn.ignore_texture_size = true
			icon_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
			var icon_path := "res://assets/icons/portrait_%s.png" \
				% display_title.to_lower()
			if ResourceLoader.exists(icon_path):
				icon_btn.texture_normal = load(icon_path)
			icon_btn.tooltip_text = "%s stat card" % display_name
			icon_btn.pressed.connect(_show_rival_card.bind(arch))
			grid.add_child(icon_btn)
			var name_btn := Button.new()
			# Person only, never the mantle (Micheal): Nyx,
			# not Nyx the Lilith. Icon carries the look.
			name_btn.text = "    %s  ›" % display_name
			name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_btn.flat = true
			name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_btn.add_theme_font_size_override("font_size", 15)
			name_btn.add_theme_color_override("font_color", muted)
			name_btn.add_theme_color_override("font_hover_color", gold)
			name_btn.add_theme_color_override("font_pressed_color", gold)
			name_btn.tooltip_text = "%s stat card" % display_name
			name_btn.pressed.connect(_show_rival_card.bind(arch))
			grid.add_child(name_btn)
			grid.add_child(_score_label(str(int(round(float(rival_row["taken"])))), muted, 15))
			grid.add_child(_score_label(str(int(round(float(rival_row["dealt"])))), muted, 15))
			grid.add_child(_score_label("", muted, 15))
			grid.add_child(_score_label(str(int(rival_row["kills"])), muted, 15))
	if not any_live:
		return
	var totals := _scoreboard_totals()
	grid.add_child(_score_icon(player_title))
	grid.add_child(_score_label("TOTAL", gold, 18, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(_score_label(str(int(round(float(totals["rival_damage"])))), gold, 18))
	grid.add_child(_score_label(str(int(round(float(totals["player_damage"])))), gold, 18))
	grid.add_child(_score_label(str(int(round(float(totals["healing"])))), Color(0.55, 1.0, 0.65), 18))
	grid.add_child(_score_label(str(int(totals["rival_kills"])), gold, 18))

## Rival farm stat card over the scoreboard (Micheal): tap a
## rival row, card opens; Back closes it and the board is
## exactly as it was underneath. Disposition reads plainly on
## the card: this is how neutrals and the nemesis get tracked.
func _show_rival_card(archetype: String) -> void:
	_close_rival_card()
	var roster_entry := RivalRoster.entry_for(archetype)
	if roster_entry.is_empty():
		return
	var state_entry := _rival_entry(str(roster_entry["name"]))
	var card := RivalCard.build(roster_entry, state_entry,
		RivalCard.run_totals(_scoreboard, archetype),
		str(_meta.weekly_friend.get("name", "")) if str(_meta.weekly_friend.get("week", "")) == _meta.season_week else "")
	var gold := Color(1.0, 0.82, 0.35)
	var cream := Color(0.96, 0.92, 0.82)
	var disp_colors := {"friendly": Color(0.55, 1.0, 0.65),
		"neutral": Color(0.55, 0.85, 1.0),
		"enemy": Color(1.0, 0.62, 0.45),
		"nemesis": Color(1.0, 0.3, 0.3)}
	var panel := PanelContainer.new()
	panel.name = "RivalCard"
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var view := get_viewport().get_visible_rect().size
	var half_w := minf(330.0, view.x * 0.46)
	var half_h := minf(300.0, view.y * 0.46)
	panel.offset_left = -half_w
	panel.offset_right = half_w
	panel.offset_top = -half_h
	panel.offset_bottom = half_h
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.04, 0.14, 0.97)
	style.border_color = Color(0.85, 0.65, 0.2)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	_layer.add_child(panel)
	_rival_card_panel = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 96)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var portrait_path := "res://assets/icons/portrait_%s.png" \
		% str(card["title"]).to_lower()
	if ResourceLoader.exists(portrait_path):
		portrait.texture = load(portrait_path)
	head.add_child(portrait)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_box)
	var name_label := Label.new()
	# Only Nyx. No class names on cards (Micheal): the card
	# is about the person, the mantle was just worn that run.
	name_label.text = str(card["name"])
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.add_theme_color_override("font_color", gold)
	title_box.add_child(name_label)
	var disp_label := Label.new()
	disp_label.text = str(card["disposition_label"]).to_upper()
	disp_label.add_theme_font_size_override("font_size", 20)
	disp_label.add_theme_color_override("font_color",
		disp_colors.get(str(card["disposition"]), cream))
	title_box.add_child(disp_label)
	for line in RivalCard.lines(card):
		if str(line).begins_with("Disposition:"):
			continue
		var label := Label.new()
		label.text = str(line)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", cream)
		box.add_child(label)
	var back := Button.new()
	back.text = "Back to scoreboard"
	back.custom_minimum_size = Vector2(0, 48)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(_close_rival_card)
	box.add_child(back)

func _close_rival_card() -> void:
	if _rival_card_panel != null and is_instance_valid(_rival_card_panel):
		_rival_card_panel.queue_free()
	_rival_card_panel = null

func _end_run(victory: bool) -> void:
	if _run_over and not _player_dying:
		return
	_run_over = true
	_meta.save_meta() # lifetime class stats ride along
	if not victory:
		# Act 4 incomplete / death: Acts 1-3 run relics lost.
		# The prestige kept relic was saved on its victory and
		# stays; it is the only relic that survives death.
		var kept: Dictionary = _meta.kept_relic_for(_class_id)
		_run_relics = [str(kept["id"])] if not kept.is_empty() else []
		_sync_relic_tree()
	var st := SummaryTimeline.new()
	add_child(st)
	st.start(victory)
	if victory:
		_earn_shards(25, "victory")
		var won := GambitOutcome.settle(_gambit, "victory")
		_gambit = won["state_after"]
		_meta.earn(int(won["bank_delta"]))
		_meta.record_victory()
		if _class_id not in _meta.classes_won:
			_meta.classes_won.append(_class_id)
		_meta.save_meta()
	if not victory and not _extracted:
		_meta.active_food = ""
		_meta.active_food_doubled = false
		_meta.active_food_until = 0
		_meta.active_food_death_only = false
		_meta.clear_battle_elixir()
		_meta.save_meta()
	_clear_act_buffs()
	var carried: Array = []
	for weapon in _abilities.weapons:
		carried.append(weapon.resource_path.get_file().get_basename())
	var forged: Array = _meta.bring_home(carried, victory or _extracted)
	# Run economy: unused materials convert to gold home on a win,
	# duplicate family weapons melt to gold (one counts per trip).
	var gold_home := 0
	if victory or _extracted:
		var material_tiers := {"wood": 1, "stone": 1, "herb": 1,
			"iron_ore": 2, "hide": 2, "meat": 2, "rope": 2,
			"bandage": 2, "cooked_meat": 3}
		var haul: Array = []
		for id in material_tiers:
			if _bag.count(id) > 0:
				haul.append({"tier": int(material_tiers[id]),
					"count": _bag.count(id)})
		gold_home += RunEconomy.convert_home(haul, true)
		var seen_families := {}
		for id in carried:
			if id in Meta.HEIRLOOMS:
				if seen_families.has(id):
					gold_home += RunEconomy.duplicate_weapon_gold(
						4 if int(Meta.HEIRLOOMS[id]["need"]) == 3 else 2)
				seen_families[id] = true
		if gold_home > 0:
			_meta.earn_gold(gold_home)
			_stats["gold"] += gold_home
	if not victory and not _extracted:
		_meta.loadout.clear()
	if not victory and not _extracted:
		var died := GambitOutcome.settle(_gambit, "death")
		_gambit = died["state_after"]
		_meta.earn(int(died["bank_delta"]))
		if int(died["lost"]) > 0:
			_show_toast("Death: lost %d unbanked shards, banked %d." % [
				int(died["lost"]), int(died["bank_delta"])])
	_meta.unbanked_shards = int(_gambit.get("unbanked", 0))
	_meta.save_meta()
	for id in forged:
		_show_toast("Heirloom forged: %s - %s" % [Meta.HEIRLOOMS[id]["title"],
			Meta.HEIRLOOMS[id]["effect"]])
	if not victory and not _extracted:
		_meta.death_return = true
		_meta.save_meta()
	# Death and Act 4 victory both land on the scoreboard
	# (Micheal): no instant scene change hiding the run.
	var end_title := "Victory. The Apex falls." if victory else \
		"Extracted safe." if _extracted else \
		"Death. %s claims you." % _score_act_key()
	_open_panel(end_title, "summary")
	var view := get_viewport().get_visible_rect().size
	_panel.offset_left = -view.x * 0.47
	_panel.offset_right = view.x * 0.47
	_panel.offset_top = -view.y * 0.47
	_panel.offset_bottom = view.y * 0.47
	var summary := Label.new()
	var home_bits: Array[String] = []
	if victory:
		for id in carried:
			if id in Meta.HEIRLOOMS:
				home_bits.append("%s %d/%d" % [id, _meta.storage_count(id),
					int(Meta.HEIRLOOMS[id]["need"])])
	summary.text = "Acts cleared: %d   Kills: %d   Crafted: %d   Farmed: %d   Time: %d:%02d   Seed: %s\nShards earned: %d (bank: %d)   Gold home: %d (bank: %d)   ◆ gems found: %d (bank: %d)\nBrought home: %s" % [
		_stats["acts"], _stats["kills"], _stats["crafted"], _stats["farmed"],
		int(_run_time) / 60, int(_run_time) % 60,
		RunConfig.seed_code(run_seed),
		_stats["shards"], _meta.shards,
		_stats["gold"], _meta.gold, _stats["gems"], _meta.gems,
		", ".join(home_bits) if not home_bits.is_empty() else "nothing"]
	summary.add_theme_font_size_override("font_size", 17)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_box.add_child(summary)
	_add_scoreboard()
	for end_button in [
			_panel_button("Leave match - Hub", true, func() -> void: get_tree().paused = false; get_tree().change_scene_to_file("res://game/hub.tscn")),
			_panel_button("Restart - choose archetype/seed", true, func() -> void: get_tree().paused = false; get_tree().change_scene_to_file("res://game/matches.tscn")),
			_panel_button("Retry seed %s" % RunConfig.seed_code(run_seed), true, _reset_run.bind(false))]:
		end_button.custom_minimum_size.y = 42
	# Rewarded ad hooks on the results page only, never in a live
	# match or on death (docs/AD_REWARDS.md).
	for placement_id in (["results_gold", "results_gems"] if victory else []):
		var pid: String = placement_id
		_panel_button(_meta.ad_button_label(pid), true, func() -> void:
			# Remove Ads: claim with no ad, extras included,
			# same shared daily cap as the farm dropdown.
			if not (_meta.remove_ads or _dev_mode or OS.is_debug_build()):
				_show_toast("Ads are not wired yet. No reward taken.")
				return
			var stamp := int(Time.get_unix_time_from_system() * 1000.0)
			var result: Dictionary = _meta.claim_ad_reward(pid, "results",
				("adfree:%s:%d" % [pid, stamp]) if _meta.remove_ads
				else ("dev:%s:%d" % [pid, stamp]),
				not _meta.remove_ads)
			var extra := ""
			if int(result.get("shards", 0)) > 0:
				extra = " +%d premium gems +%d shards" % [
					int(result.get("premium_gems", 0)),
					int(result.get("shards", 0))]
			_show_toast(("◆ +%d %s%s from reward." % [
				int(result["amount"]), str(result["currency"]), extra]) \
				if bool(result["ok"]) else "Reward: %s." % str(result["reason"])))

func _reset_run(new_seed: bool) -> void:
	if new_seed:
		_rng.randomize()
		run_seed = _rng.randi_range(0, 1073741823)
	_run_over = false
	_nemesis_toolkit.reset()
	_rival_relics = _fresh_rival_relics()
	_player_dying = false
	_player.visible = true
	_revealed = false
	_pending_class_hp = false
	if _loading_overlay: _loading_overlay.visible = false
	_player.set_physics_process(true)
	var reset_anim := _body_anim(_player)
	if reset_anim != null:
		reset_anim.reset_pose()
	_started = false
	_run_time = 0.0
	_stats = {"kills": 0, "crafted": 0, "farmed": 0, "shards": 0, "acts": 0, "gold": 0, "gems": 0}
	_scoreboard.clear()
	_bag.counts.clear()
	_bag.items.clear()
	_bag.changed.emit()
	_abilities.weapons.clear()
	_abilities.weapons.append(load("res://data/weapons/fists.tres"))
	_equipped = null
	_xp = 0
	_level = _start_level()
	_run_serial += 1
	_apply_mobility()
	_skill_tree.queue_free()
	_skill_tree = SkillTree.new()
	add_child(_skill_tree)
	var skills: Array = []
	for path in ["vitality", "vitality2", "sharpness", "sharpness2", "swift",
			"swift2", "nimble", "bulwark", "deadly_eye", "deadly_eye2",
			"killer_blow", "offhand", "second_wind", "second_wind2",
			"track_ambush", "crossbow", "fan_of_knives", "thorns_poise",
			"ballistics", "roundhouse"]:
		skills.append(load("res://data/skills/%s.tres" % path))
	skills.append_array(_relics)
	_skill_tree.load_skills(skills)
	_skill_tree.add_points(_level - 1) # skipped start levels
	_restore_owned_relics()
	for ri in _rivals.size():
		var rival: Node3D = _rivals[ri]
		rival.bag.counts.clear()
		rival.bag.items.clear()
		rival.abilities.weapons.clear()
		var start_id: String = str({"archer": "stone_dagger",
			"starfall": "iron_chakram"}.get(
			_rival_archetype(ri), "fists"))
		rival.abilities.weapons.append(load(
			"res://data/weapons/%s.tres" % start_id))
		rival.attacker.weapon = rival.abilities.weapons[0]
		rival.max_health = 100.0
		if rival.rival_name == "Apex Champion":
			rival.rival_name = str(_rival_roster()[0]["name"])
	build_act(0)
	_refresh_hotbar()
	_refresh_player_weapon()
	_show_class_select()

## Feel: floating popups, hit beeps synthesized in code, camera
## shake on player damage. No audio files, same as textures.
const POPUP_CAP := 32
func _popup(at: Vector3, text: String, color: Color) -> void:
	# Pooled: allocating a Label3D (text mesh rebuild) per hit
	# and freeing it 0.9s later was act-long churn.
	var entry: Dictionary = {}
	for e in _popups:
		if float(e.get("left", 0.0)) <= 0.0 and is_instance_valid(e.get("node")):
			entry = e
			break
	if entry.is_empty():
		if _popups.size() >= POPUP_CAP:
			entry = _popups[0] # recycle oldest live
		else:
			var fresh := Label3D.new()
			fresh.font_size = 48
			fresh.outline_size = 10
			fresh.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			fresh.visibility_range_end = 40.0
			add_child(fresh)
			entry = {"node": fresh, "left": 0.0}
			_popups.append(entry)
	var label: Label3D = entry["node"]
	label.text = text
	label.pixel_size = 0.01 * clampf(_cam_dist / 14.0, 0.6, 1.2)
	label.modulate = color
	label.visible = true
	label.global_position = at
	entry["left"] = 0.9

func _tick_popups(delta: float) -> void:
	for entry in _burst_pool + _beam_pool:
		if float(entry.get("left", 0.0)) > 0.0:
			entry["left"] = float(entry["left"]) - delta
			if float(entry["left"]) <= 0.0 and is_instance_valid(entry.get("node")):
				entry["node"].visible = false
	for entry in _vfx:
		if float(entry["left"]) <= 0.0:
			continue
		entry["left"] = float(entry["left"]) - delta
		var t := 1.0 - clampf(float(entry["left"]) / 0.45, 0.0, 1.0)
		var r := lerpf(0.3, float(entry["radius"]), t)
		entry["node"].scale = Vector3(r, r, r)
		entry["mat"].albedo_color = Color(entry["color"], 0.85 * (1.0 - t))
		if float(entry["left"]) <= 0.0:
			entry["node"].visible = false
	for entry in _popups:
		if float(entry["left"]) <= 0.0:
			continue
		entry["left"] = float(entry["left"]) - delta
		var label: Label3D = entry["node"]
		label.global_position.y += delta * 1.4
		label.pixel_size = 0.01 * clampf(_cam_dist / 14.0, 0.6, 1.2)
		label.modulate.a = clampf(float(entry["left"]) / 0.9, 0.0, 1.0)
		if float(entry["left"]) <= 0.0:
			label.visible = false

func _beep(freq: float, seconds: float) -> void:
	if _sound:
		_sound.play("hit" if freq < 300.0 else "pickup" if freq < 700.0 else "level")
		return
	if _audio == null:
		return
	var rate := 22050
	var frames := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / rate
		var envelope := 1.0 - float(i) / frames
		var sample := int(sin(TAU * freq * t) * envelope * 9000.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	_audio.stream = stream
	_audio.play()

## Weapon hotbar: tap to equip, Q cycles. Equipped weapon is what
## Attack swings and what the skin holds.
func _build_hotbar(layer: CanvasLayer) -> void:
	_hotbar = preload("res://addons/ui/hotbar.gd").new()
	_hotbar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_hotbar)
	layer.move_child(_touch, layer.get_child_count() - 1)
	_hotbar.bind(_bag, _player)
	_hotbar.consumable_requested.connect(func(id: String) -> void:
		if id == "cooked_meat":
			_use_cooked_meat()
		elif id == "bandage":
			_use_bandage())
	_hotbar.slot_used.connect(func(_i: int, _id: String) -> void:
		_equipped = _player_attacker.weapon
		_equip_weapon(_player_attacker.weapon))

func _refresh_hotbar() -> void:
	if _hotbar and _hotbar.has_method("_refresh"):
		_hotbar._refresh()

func _equip_weapon(weapon: Resource) -> void:
	_equipped = weapon
	_player_attacker.weapon = weapon
	_refresh_player_weapon()
	_refresh_hotbar()
	_show_toast("Weapon: %s" % weapon.title)

## Worn armor stats in one place: flat value replaces base
## (never wiped by recompute), blast fraction for health.
func _apply_armor_stats() -> void:
	var CW := load("res://game/class_weapons.gd")
	var armor_id := str(get_meta("armor_id", ""))
	var worn := 0.0
	if armor_id in CW.ARMOR:
		worn = CW.ARMOR_VALUES[CW.ARMOR.find(armor_id) + 1] + _effect("armor")
	_player_health.armor = maxf(_abilities.armor, worn)
	_player_health.blast_frac = CW.blast_taken_frac(_class_id, armor_id)

## No armor skin visual (Micheal 2026-12-18): worn armor is
## stats and slot 4 only, never a box strapped over the
## vessel and mantle body.

func _refresh_player_weapon() -> void:
	if _player_weapon_node != null and is_instance_valid(_player_weapon_node):
		_player_weapon_node.queue_free()
		_player_weapon_node = null
	var held: Resource = _player_attacker.weapon if _farming and _player_attacker.weapon != null else _best_weapon()
	var title := str(held.title).to_lower().replace(" ", "_")
	# Creator vessel body nests Visual/Character/Rig/ArmR
	# (rival lookup already knew); old Visual/Rig/ArmR missed
	# it and held weapons never attached.
	var joint: Node3D = _player.get_node_or_null(
		"Visual/Character/Rig/ArmR")
	if joint == null:
		joint = _player.get_node_or_null("Visual/Rig/ArmR")
	if joint == null:
		joint = _player.find_child("ArmR", true, false) as Node3D
	if joint != null and title != "fists":
		WeaponVisual.set_quality(_texture_quality)
		_player_weapon_node = WeaponVisual.attach(joint, title)

## Spawn safe window: nothing hostile inside the 25m aggro range
## of the player spawn, any seed. Pushing straight away then
## clamping to the map edge could pull a spawn back inside 25m
## near the border, so walk directions around the spawn until
## a full 26m candidate fits inside the map.
func _safe_spawn_pos(x: float, z: float) -> Vector2:
	var at := Vector2(x, z)
	if at.distance_to(_spawns[0]) >= 25.0:
		return at
	var away: Vector2 = (at - _spawns[0]).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	for i in 16:
		var cand: Vector2 = _spawns[0] + away.rotated(TAU * float(i) / 16.0) * 26.0
		if absf(cand.x) <= MAP_BOUND and absf(cand.y) <= MAP_BOUND:
			return cand
	return _spawns[0] + Vector2.LEFT * 26.0

## Creatures: bats swarm at 1 minute left, rats graze and bite when
## cornered, beasts charge, shrine turrets shoot rivals and beasts.
func _spawn_creatures(act_seed: int) -> void:
	for creature in _creatures.duplicate():
		_free_now(creature)
	_creatures.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed + 777
	# Wildlife only: no old raider actors in matches (Micheal).
	var plan := {"bat": 5, "rat": 8, "rabbit": 6, "beast": 2 + act}
	for kind in plan:
		for i in int(plan[kind]):
			var creature: Node3D = Creature.new()
			creature.setup(kind)
			## Difficulty scales hostile creatures on the same table
			## as rivals: HP +30%/tier, damage +20%/tier. Prey
			## (rabbit) and the friendly turret do not scale.
			if kind in ["bat", "rat", "beast"]:
				creature.health_node.max_health *= Meta.enemy_hp_mult(_meta.difficulty)
				creature.health_node.health = creature.health_node.max_health
				creature.attacker.damage_scale = Meta.enemy_damage_mult(_meta.difficulty)
				creature.refresh_label()
			var angle := rng.randf_range(0.0, TAU)
			var radius := rng.randf_range(14.0, 48.0)
			var x := cos(angle) * radius
			var z := sin(angle) * radius
			if kind != "rabbit":
				var safe := _safe_spawn_pos(x, z)
				x = safe.x
				z = safe.y
			_wire_brain(creature)
			creature.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(creature)
			creature.global_position = _terrain.ground_position(x, z,
				5.0 if kind == "bat" else 0.1)
			creature.health_node.died.connect(_on_creature_died.bind(creature))
			creature.health_node.damaged.connect(_on_body_damaged.bind(creature))
			_creatures.append(creature)

func _tick_creatures(_delta: float) -> void:
	_player.visible = _started
	if float(_player.get_meta("slow_left", 0.0)) > 0.0:
		var p_slow_left := float(_player.get_meta("slow_left", 0.0)) - _delta
		_player.set_meta("slow_left", p_slow_left)
		var p_slow_amt := float(_player.get_meta("slow_amount", 0.5))
		if bool(_player.get_meta("slow_decay", false)):
			p_slow_amt = lerpf(0.10, 0.90, clampf(p_slow_left / VINES_SLOW_TIME, 0.0, 1.0))
		_player.slow_mult = 1.0 - p_slow_amt if p_slow_left > 0.0 else 1.0
	else:
		_player.slow_mult = 1.0
	# Wukong slows on the player (rival monk): kick halves
	# movement, melee -30% movement and attack speed, stacked.
	var p_kick := float(_player.get_meta("monk_kick_slow_left", 0.0))
	if p_kick > 0.0:
		_player.set_meta("monk_kick_slow_left", p_kick - _delta)
		_player.slow_mult *= MONK_KICK_SLOW_MULT
	var p_melee := float(_player.get_meta("monk_melee_slow_left", 0.0))
	if p_melee > 0.0:
		_player.set_meta("monk_melee_slow_left", p_melee - _delta)
		_player.slow_mult *= MONK_MELEE_SLOW_MULT
	# Hyperion chakram slow stacks on the player (rival
	# Hyperion): 20% a hit, 0.5s each, stacking.
	_player.slow_mult *= Projectile.tick_chakram_slow(
		_player, _delta)
	# Rival Atlas sword slow on the player: status_effects
	# publishes slow_mult meta (15% a stack, cap 3); fold it
	# into the movement var or it never touches the player.
	_player.slow_mult *= float(_player.get_meta("slow_mult", 1.0))
	# Attacking slows movement 15%, everyone except Atlas
	# (Micheal): the tank keeps his feet while swinging.
	if _class_id != "shield" and _player_attacker \
			and _player_attacker.is_attacking():
		_player.slow_mult *= _player_attacker.ATTACK_MOVE_SLOW_MULT
	if _player_attacker:
		_player_attacker.cooldown_mult = 1.0 / MONK_MELEE_SLOW_MULT \
			if p_melee > 0.0 else 1.0
	for body in _rivals + _creatures:
		if float(body.get_meta("stun_left", 0.0)) > 0.0:
			body.set_meta("stun_left", float(body.get_meta("stun_left", 0.0)) - _delta)
			body.velocity = Vector3.ZERO
			if float(body.get_meta("stun_left", 0.0)) <= 0.0 and body.brain:
				body.brain.enabled = true
		if float(body.get_meta("slow_left", 0.0)) > 0.0:
			var slow_left := float(body.get_meta("slow_left", 0.0)) - _delta
			body.set_meta("slow_left", slow_left)
			var slow_amt := float(body.get_meta("slow_amount", 0.5))
			if bool(body.get_meta("slow_decay", false)):
				slow_amt = lerpf(0.10, 0.90, clampf(slow_left / 5.0, 0.0, 1.0))
			body.velocity *= 1.0 - slow_amt
		# Atlas sword slow stacks: status_effects publishes
		# slow_mult 0.85^stacks (cap 3), consumed here or the
		# slow never touches movement.
		var sm := float(body.get_meta("slow_mult", 1.0))
		if sm < 1.0:
			body.velocity.x *= sm
			body.velocity.z *= sm
		# Wukong slows stack: kick x0.5, melee x0.7 movement
		# and attack speed (cooldown stretched by 1/0.7).
		var kick_left := float(body.get_meta(
			"monk_kick_slow_left", 0.0))
		if kick_left > 0.0:
			body.set_meta("monk_kick_slow_left",
				kick_left - _delta)
			body.velocity.x *= MONK_KICK_SLOW_MULT
			body.velocity.z *= MONK_KICK_SLOW_MULT
		var melee_left := float(body.get_meta(
			"monk_melee_slow_left", 0.0))
		if melee_left > 0.0:
			body.set_meta("monk_melee_slow_left",
				melee_left - _delta)
			body.velocity.x *= MONK_MELEE_SLOW_MULT
			body.velocity.z *= MONK_MELEE_SLOW_MULT
		if body.get("attacker") != null:
			body.attacker.cooldown_mult = \
				1.0 / MONK_MELEE_SLOW_MULT if melee_left > 0.0 \
				else 1.0
		# Hyperion chakram slow stacks: 20% a hit, 0.5s
		# each, stacking multiplicatively.
		var chakram_mult := Projectile.tick_chakram_slow(
			body, _delta)
		if chakram_mult < 1.0:
			body.velocity.x *= chakram_mult
			body.velocity.z *= chakram_mult
		# Attacking slows movement 15%, rivals and creatures
		# too, except Atlas rivals (archetype shield).
		if str(body.get_meta("archetype", "")) != "shield" \
				and body.get("attacker") != null \
				and body.attacker.is_attacking():
			body.velocity.x *= body.attacker.ATTACK_MOVE_SLOW_MULT
			body.velocity.z *= body.attacker.ATTACK_MOVE_SLOW_MULT
	for creature in _creatures:
		if bool(creature.get_meta("charmed", false)) and float(creature.get_meta("charm_until", 0.0)) < Time.get_ticks_msec() / 1000.0:
			creature.set_meta("charmed", false)
		if bool(creature.get_meta("charmed", false)):
			var nearest: Node3D = null
			var nd := 999.0
			for rival in _rivals:
				if is_instance_valid(rival) and creature.global_position.distance_to(rival.global_position) < nd:
					nd = creature.global_position.distance_to(rival.global_position)
					nearest = rival
			if nearest != null:
				creature.velocity = (nearest.global_position - creature.global_position).normalized() * 6.0
				if nd < 1.5 and float(creature.get_meta("charm_cd", 0.0)) <= 0.0:
					nearest.health_node.take_hit({"damage": 5.0, "kind": "bite", "mode": "melee", "team": "player", "from": creature})
					creature.set_meta("charm_cd", 0.5)
			creature.set_meta("charm_cd", float(creature.get_meta("charm_cd", 0.0)) - _delta)
		var never: bool = ((creature.kind == "beast" and _class_id == "archer") or (creature.kind == "rat" and _class_id == "healer") or (creature.kind == "bat" and _class_id == "phantom"))
		if never and creature.brain:
			creature.brain.enabled = false
			creature.brain._cached_foe = null
	# Rabbits never run from Artemis (Micheal): attracted to
	# her like bats at night. Nearest Artemis (player or rival)
	# inside 25m turns flee off and pulls the rabbit in
	# at bat speed, stopping at her feet. No Artemis in sight,
	# normal flee brain resumes.
	for creature in _creatures:
		if creature.kind != "rabbit" or not creature.alive:
			continue
		if bool(creature.get_meta("charmed", false)):
			continue
		var artemis: Node3D = null
		var artemis_d := RABBIT_ATTRACT_RADIUS
		if _class_id == "archer" and _started and _player_health.health > 0.0:
			var pd: float = creature.global_position.distance_to(_player.global_position)
			if pd <= artemis_d:
				artemis = _player
				artemis_d = pd
		for ri in _rivals.size():
			if _rival_archetype(ri) != "archer" or not _rivals[ri].alive:
				continue
			var rd: float = creature.global_position.distance_to(_rivals[ri].global_position)
			if rd <= artemis_d:
				artemis = _rivals[ri]
				artemis_d = rd
		if artemis != null:
			if creature.brain:
				creature.brain.enabled = false
				creature.brain._cached_foe = null
			if float(creature.get_meta("stun_left", 0.0)) <= 0.0:
				var to_her: Vector3 = artemis.global_position - creature.global_position
				to_her.y = 0.0
				if to_her.length() > 1.8:
					creature.velocity.x = to_her.normalized().x * 4.5
					creature.velocity.z = to_her.normalized().z * 4.5
					creature.facing = to_her.normalized()
				else:
					creature.velocity.x = 0.0
					creature.velocity.z = 0.0
		elif creature.brain and _started and float(creature.get_meta("stun_left", 0.0)) <= 0.0:
			creature.brain.enabled = true
	# Bomber firecracker: single nearest rat/rabbit, no AoE.
	if _class_id == "bomber":
		var target = null
		var best := 6.0
		for creature in _creatures:
			if creature.kind in ["rat", "rabbit"] and creature.alive:
				var d: float = creature.global_position.distance_to(_player.global_position)
				if d < best:
					best = d
					target = creature
		if target != null:
			_sound.play_at("hit", target.global_position)
			target.health_node.take_hit({"damage": 9999.0, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true})
	for rival in _rivals:
		rival.health_node.invulnerable = false
		if rival.alive and _started and rival.velocity.length() < 0.2:
			var stuck: float = float(rival.get_meta("stuck_left", 5.0)) - _delta
			if stuck <= 0.0:
				rival.global_position = _terrain.ground_position(rival.global_position.x + 3.0, rival.global_position.z + 3.0, 0.5)
				rival.brain.enabled = true
				rival.set_meta("stuck_left", 5.0)
			else:
				rival.set_meta("stuck_left", stuck)
	for trap in _traps.duplicate():
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(trap.global_position) < 1.6:
				foe.health_node.take_hit({"damage": 30.0, "kind": "pierce", "mode": "melee", "team": "player", "from": _player, "chain": true})
				trap.queue_free()
				_traps.erase(trap)
				break
	for creature in _creatures:
		if creature.kind == "beast":
			creature.speed_scale = 0.8
			var chase: float = float(creature.get_meta("chase_left", 5.0))
			if creature.global_position.distance_to(_player.global_position) < 20.0:
				chase -= _delta
				if chase <= 0.0:
					creature.brain.enabled = false
					creature.set_meta("chase_left", 5.0)
					creature.set_meta("rest_left", 5.0)
				else:
					creature.set_meta("chase_left", chase)
			var rest: float = float(creature.get_meta("rest_left", 0.0))
			if rest > 0.0:
				creature.set_meta("rest_left", rest - _delta)
				if rest - _delta <= 0.0:
					creature.brain.enabled = _started
		if creature.kind == "bat" and _bat_swarm_active() and not bool(creature.get_meta("summoned", false)) and not _player_stealthed():
			var to_player: Vector3 = _player.global_position - creature.global_position
			to_player.y = 0.0
			if to_player.length() > 2.0:
				creature.velocity.x = to_player.normalized().x * 4.5
				creature.velocity.z = to_player.normalized().z * 4.5
		if creature.kind == "turret" and _started:
			var shot: float = float(creature.get_meta("shot_left", 0.0)) - _delta
			if shot <= 0.0:
				creature.set_meta("shot_left", 1.0)
				for foe in _foe_candidates(creature):
					if foe.global_position.distance_to(creature.global_position) < 18.0:
						foe.health_node.take_hit({"damage": 12.0, "kind": "pierce",
							"mode": "projectile", "team": "player", "from": creature, "chain": true})
						break
			else:
				creature.set_meta("shot_left", shot)
	for creature in _creatures:
		if not creature.alive:
			continue
		# No refresh_label here: creature _process polls it.
		if creature.kind == "beast":
			var cornered: bool = creature.health < creature.max_health * 0.35
			creature.brain.behaviour = "hunt" if cornered else "flee"
			creature.attacker.damage_scale = (3.0 if cornered else 1.0) * Meta.enemy_damage_mult(_meta.difficulty)
			if cornered and _started and not _player_stealthed() and creature.global_position.distance_to(_player.global_position) < 1.8:
				creature.attacker.attack(_player.global_position - creature.global_position)
		elif creature.kind == "bat":
			creature.brain.enabled = _bat_hunting(creature)
			creature.set_meta("flight_height", Creature.bat_flight_height(creature.brain.enabled))
			var ground_y: float = _terrain.height_at(creature.global_position.x, creature.global_position.z)
			var want_y: float = ground_y + Creature.bat_flight_height(creature.brain.enabled)
			creature.velocity.y = clampf((want_y - creature.global_position.y) * 2.0, -4.0, 4.0)
