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
const HeightFast := preload("res://game/height_fast.gd")
const Textures := preload("res://addons/skins/textures.gd")
const Player := preload("res://game/player.gd")
const TouchControls := preload("res://game/touch_controls.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const ControlsPanel := preload("res://game/controls_panel.gd")
const TouchConfig := preload("res://game/touch_controls_config.gd")
const SettingsRes := preload("res://addons/save/settings.gd")
const PauseToolkit := preload("res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsUI := preload("res://addons/save/settings_ui.gd")
const FatScrollbar := preload(
	"res://addons/fat_scrollbar/fat_scrollbar.gd")
const ScoreboardToolkit := preload("res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
const HudToolkit := preload("res://addons/hud_toolkit/hud_toolkit.gd")
const CraftingHotbarToolkit := preload(
	"res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")
const RelicDraftToolkit := preload(
	"res://addons/relic_draft_toolkit/relic_draft_toolkit.gd")
const RivalGlueToolkit := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
const RivalRelicProcs := preload(
	"res://addons/rival_relic_procs/rival_relic_procs.gd")
const RivalClassAbilities := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const Cleanse := preload(
	"res://addons/cleanse/cleanse.gd")
## Cleanse adapter (round174): caller-named CC
## keys the generic cleanse sheds with stun and
## the shared slow slots. Monk slows and chakram
## stacks are this game's CC, named here.
const CLEANSE_CC_TIMERS := ["monk_kick_slow_left",
	"monk_melee_slow_left"]
const CLEANSE_CC_ARRAYS := ["chakram_slow_stacks"]
const Companions := preload(
	"res://addons/companions/companions.gd")
const PlayerAutosToolkit := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")
const TeamSynergyToolkit := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
const TransitionToolkit := preload(
	"res://addons/transition_toolkit/transition_toolkit.gd")
const TitleBorder := preload(
	"res://addons/title_border/title_border.gd")
const CountdownRing := preload(
	"res://addons/countdown_ring/countdown_ring.gd")
const DamageReactionToolkit := preload(
	"res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
const RivalTickToolkit := preload(
	"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
const ContactGate := preload(
	"res://addons/contact_gate/contact_gate.gd")
const TalkBubble := preload(
	"res://addons/talk_bubble/talk_bubble.gd")
const SlowToolkit := preload(
	"res://addons/slow_toolkit/slow_toolkit.gd")
const LootChestToolkit := preload(
	"res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")
## Loot adapter (round175): shipped spawn, contents,
## and depleting timer over the generic catalog kit.
const LootChestAdapter := preload(
	"res://game/loot_chest_adapter.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")
const MusicLoop := preload("res://addons/music_loop/music_loop.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
const SafeAreaCluster := preload("res://game/safe_area_cluster.gd")
const NemesisToolkit := preload("res://addons/nemesis_toolkit/nemesis_toolkit.gd")
const CooldownSettingsRow := preload("res://game/cooldown_settings_row.gd")
const Inventory := preload("res://addons/inventory/inventory.gd")
const Crafting := preload("res://addons/crafting/crafting.gd")
const SkillTree := preload("res://addons/skills/skill_tree.gd")
const Meta := preload("res://game/meta.gd")
const RunEconomy := preload("res://game/run_economy.gd")
const Foods := preload("res://game/foods.gd")
const ResourceNode := preload("res://game/resource_node.gd")
const ResourceSpawn := preload("res://game/resource_spawn.gd")
const FloorClamp := preload(
	"res://addons/floor_clamp/floor_clamp.gd")
const NeutralEngage := preload(
	"res://addons/neutral_engage/neutral_engage.gd")
const Rival := preload("res://game/rival.gd")
const RivalRoster := preload("res://game/rival_roster.gd")
const RivalCard := preload("res://game/rival_card.gd")
const RivalState := preload("res://game/rival_state.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const EndlessMode := preload(
	"res://addons/endless_mode/endless_mode.gd")
const Health := preload("res://addons/combat/health.gd")
const Attacker := preload("res://addons/combat/attacker.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
const Platform := preload("res://addons/procgen/platform.gd")
const SoundBank := preload("res://addons/audio/sound_bank.gd")
const AudioManager := preload("res://addons/audio/audio_manager.gd")
const Creature := preload("res://game/creature.gd")
const WorldLandmarks := preload("res://game/world_landmarks.gd")
const LandmarkLoreDisplay := preload(
	"res://game/landmark_lore_display.gd")
const SeasonalAnimals := preload("res://game/seasonal_animals.gd")
const RelicSynergy := preload("res://game/relic_synergy.gd")
const AimSnap := preload("res://game/aim_snap.gd")
const AimDevice := preload("res://game/aim_device.gd")
const ActSeeds := preload("res://game/act_seeds.gd")
const MatchLoops := preload("res://game/match_loops.gd")
const ResourceDrops := preload("res://game/resource_drops.gd")
const WorldDetail := preload("res://game/world_detail.gd")
const BodyCollision := preload("res://game/body_collision.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")
const ClassStats := preload("res://game/class_stats.gd")
const MiniQuests := preload("res://game/mini_quests.gd")
const AutoLevels := preload("res://game/auto_levels.gd")
const Projectile := preload("res://addons/combat/projectile.gd")
const CCVisuals := preload("res://addons/cc_visuals/cc_visuals.gd")
const EdgeSmoke := preload(
	"res://addons/edge_smoke/edge_smoke.gd")
const StunGate := preload(
	"res://addons/stun_gate/stun_gate.gd")
const SkyhookToolkit := preload(
	"res://addons/skyhook_toolkit/skyhook_toolkit.gd")
const ArmorToolkit := preload(
	"res://addons/armor_toolkit/armor_toolkit.gd")
const ClassWeapons := preload("res://game/class_weapons.gd")
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")
const BeamStackPips := preload(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const GearAffixes := preload("res://game/gear_affixes.gd")
const RelicMastery := preload(
	"res://game/relic_mastery.gd")
const ActGating := preload("res://game/act_gating.gd")
const MirrorNemesis := preload("res://game/mirror_nemesis.gd")
const PermanentLegendary := preload(
	"res://game/permanent_legendary.gd")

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
## Bag cap in stacks (round one hundred one):
## 12 stacks under 26 distinct material/reagent
## types silently refused late ironwood/mithril
## and blocked the mithril weapon. 40 covers the
## whole catalog with headroom; stacks hold 99.
const BAG_MAX_SLOTS := 40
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
var _player: CharacterBody3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _hud: Label
var _minimap: Control
var _pause_btn: Button
var _buff_pause_last := 0.0
var _buff_pause_frac := 0.0
var _layer: CanvasLayer
var _hp_bar: ProgressBar
var _xp_bar: ProgressBar
var _touch: Control
var _toast := ""
var _toast_left := 0.0
var _fist_refusal_key := ""
var _fist_refusal_left := 0.0
var _toast_label: Label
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
var _transition_serial := 0 ## bumps at each boundary; old-act timers refuse
var _pending_act := 0
## Transition build queue: one step per frame, terrain rows
## time-budgeted, so no single frame freezes the countdown
## (Act 2 entry froze ~2 s and the numbers skipped, Micheal
## 2026-12-18). Reveal waits for timer AND queue.
var _transition_queue: Array = []
var _defer_terrain_mesh := false
var _build_info := {}
var _build_seed := 0
## Chunked transition build state (setup/structures/
## resources/spires/actors):
## each step is a resumable state machine with its seeded RNG
## held across ticks, so chunking changes frame pacing only,
## never placement, counts, or RNG order. Synchronous
## build_act drives the same steps to completion in a loop.
var _setup_state := {}
var _structures_state := {}
var _scatter_state := {}
var _spires_state := {}
var _actors_state := {}
var _creatures_state := {}
var _rivals_state := {}
var _countdown_label: Label
var _loading_timer_label: Label
var _countdown_ring: Control
var _countdown_shown := ""
var _beam_pool: Array = []
var _beam_pips: Node3D
## Burst/ring VFX single owner (addons/anim/vfx_pool.gd),
## created lazily on first burst/ring, survives act cleanup.
var _vfx_pool: Node
var _farm_mode := false
var _health := 100.0
var _max_health := 100.0
var _xp := 0
var _level := 1
## XP curve (Micheal 2026-12-19): player XP per level by
## difficulty Normal 35x, Hard 45x, Hell 55x, Nightmare
## 65x. Rival XP per level by difficulty: Normal 45x,
## Hard 35x, Hell 25x, Nightmare 15x.
const PLAYER_XP_PER_LEVEL_BY_DIFFICULTY := [35, 45, 55, 65]
func _player_xp_per_level() -> int:
	return PLAYER_XP_PER_LEVEL_BY_DIFFICULTY[
		clampi(_meta.difficulty if _meta else 0, 0, 3)]
const NPC_XP_PER_LEVEL_BY_DIFFICULTY := [45.0, 35.0, 25.0, 15.0]
func _npc_xp_per_level() -> float:
	return NPC_XP_PER_LEVEL_BY_DIFFICULTY[
		clampi(_meta.difficulty if _meta else 0, 0, 3)]
## Gold pays 25 XP per yield (Micheal 2026-12-19, was
## 10), across the board, all actors: player orbs and
## rival XP alike. Any other node yield pays 1.
const GOLD_XP_MULT := 25
## Player unit frame geometry lives in the HUD toolkit.
const PLAYER_LEVEL_BADGE_SIZE := HudToolkit.PLAYER_LEVEL_BADGE_SIZE
const PLAYER_LEVEL_BADGE_CENTER := HudToolkit.PLAYER_LEVEL_BADGE_CENTER
const PLAYER_XP_SEGMENT_MAX := HudToolkit.PLAYER_XP_SEGMENT_MAX
## Start level by difficulty, player and rivals (Micheal
## 2026-12-18): Normal 1, Hard 2, Hell 3, Nightmare 5.
const START_LEVELS := [1, 2, 3, 5]
func _start_level() -> int:
	return START_LEVELS[clampi(_meta.difficulty if _meta else 0, 0, 3)]
const NORMAL_DASH_COOLDOWN := 3.0
## Swift Boots (Micheal 2026-12-19 shard ruling, 800):
## 10% cooldown reduction on abilities and relics, every
## class including the normal dash and the classes the
## old dash-only boots excluded (Atlas/Artemis/Lilith);
## +10% attack speed, +5% move speed. Durations x0.9
## through _swift_cd at every ability site and fader
## denominator; relic timers tick at 1/0.9 rate through
## the autos toolkit cdr_mult state, same x0.9 period.
## Nimble/gear dash_cooldown keeps its own exclusion.
const SWIFT_CDR_MULT := 0.9
const SWIFT_ATTACK_SPEED_MULT := 1.1
const SWIFT_MOVE_MULT := 1.05
func _swift_owned() -> bool:
	return _meta != null and _meta.has_unlock("swift_boots")
func _swift_cd(duration: float) -> float:
	return duration * SWIFT_CDR_MULT if _swift_owned() else duration
func _swift_cdr_mult() -> float:
	return SWIFT_CDR_MULT if _swift_owned() else 1.0
## L7 passive jump cut: every class, jump-button ability
## cooldowns (leap, bomb, nova, flash, shadow step, trap,
## FoF) run 20% shorter from level 7. Dash half rides
## dash_cooldown_mult in _apply_mobility. Faders divide
## by this same helper so the arc tells the truth.
func _jump_cd(duration: float) -> float:
	return _swift_cd(duration) * clampf(
		1.0 + _effect("passive_jump_cd"), 0.3, 1.0)
const CLASS_DASH_LEVEL := 3
const CLASS_JUMP_LEVEL := 5
const HYPERION_SPIN_CD := 30.0
const HYPERION_SPIN_RADIUS := 10.0
const HYPERION_SPIN_HEAL_FRAC := 0.20
const HYPERION_SPIN_BUBBLE_FRAC := 0.20
const HYPERION_SPIN_STUN := 5.0
const SUPPLY_CACHE := {"wood": 7, "herb": 6, "stone": 4, "meat": 1}
## Tier 2 (bundle): +2 meat +3 herbs +2 wood +4 iron +5 mithril.
const SUPPLY_CACHE_TIER2 := {"wood": 9, "herb": 9, "stone": 4,
	"meat": 3, "iron_ore": 4, "mithril": 5}
## Artemis (Micheal): no jump ever. Jump button is her trap
## from level 1: rope trap free, instant place, armed instantly,
## slows ONE rival 90% for 2s, CD 20s. Level 5 entangling
## vines: AoE on every rival in the vicinity, graded 90% -> 10%
## movement reduction over 5s, CD 15s.
## Rabbit bond (Micheal 2026-12-19 scaling): NOT a base buff.
## Each live rabbit within 10m gives movement and attack speed:
## +4% per rabbit capped at 3 inherent, +6% capped at 4 from
## L6, +7% capped at 5 from L9. Base speed stays 1.155 and
## base attack cadence stays unmodified with no rabbits near.
const ARTEMIS_SPEED_MULT := 1.155
const ARTEMIS_RABBIT_RADIUS := 10.0
const ARTEMIS_RABBIT_BONUS := 0.04
const ARTEMIS_RABBIT_BONUS_L6 := 0.06
const ARTEMIS_RABBIT_BONUS_L9 := 0.07
const ARTEMIS_RABBIT_MAX_STACKS := 3
const ARTEMIS_RABBIT_MAX_STACKS_L6 := 4
const ARTEMIS_RABBIT_MAX_STACKS_L9 := 5
## Artemis bow base attack speed -20% (Micheal 2026-12-19):
## Bow and Ironwood Bow cooldown x1.25 before rabbit scaling.
## Repeater Crossbow is unaffected. Rabbits still scale both
## movement and attack cadence on top.
const ARTEMIS_BOW_COOLDOWN_MULT := 1.25
## Rival base attack speed -20% (Micheal correction
## 2026-12-19): every rival archetype, never the player.
const RIVAL_ATTACK_COOLDOWN_MULT := 1.25
static func _artemis_attack_cooldown_mult(weapon: Resource,
		stacks: int, level: int = 1) -> float:
	# Repeater is unaffected by rabbits, full stop
	# (Micheal): no bow penalty, no rabbit cadence.
	if weapon != null and str(weapon.get("title")) == "Repeater Crossbow":
		return 1.0
	# Artemis dagger swings at hunting bow speed
	# (Micheal 2026-12-21 08:28 EST): bow 0.7 x1.25
	# over dagger 0.10 base, rabbits on top.
	if weapon != null and str(weapon.get("title")) \
			== "Stone Dagger":
		return 8.75 / _artemis_rabbit_mult(stacks, level)
	var bow_mult := ARTEMIS_BOW_COOLDOWN_MULT if weapon != null \
		and str(weapon.get("title")) in ["Bow", "Ironwood Bow"] else 1.0
	return bow_mult / _artemis_rabbit_mult(stacks, level)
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
## Traps are ground zones, not spheres (Micheal
## 2026-12-19, rooted on a roof from far): horizontal
## reach plus a height gate, so a ground trap never
## catches a roof and a roof trap never catches ground.
const TRAP_HEIGHT_GATE := 1.6
const TRAP_ARMED_TIME := 12.0
var _farm_cooldown := 0.0
var _attack_cooldown := 0.0
var _nodes: Array = []
var _rivals: Array = []
## Relic ids each rival has drafted this run, by rival index.
## Rivals draft real relics between acts; tags bend their Brains.
var _rival_relics: Array = []
## Cached hooks dict for the rival proc dispatch toolkit,
## built once (per-frame tick must not allocate it).
var _rival_hooks_cache: Dictionary = {}
## Cached hooks dict for the rival class-ability
## dispatch toolkit, built once.
var _rival_kit_hooks_cache: Dictionary = {}
## Cached state/hooks dicts for the player autos/orbitals
## toolkit, built once (per-frame tick must not allocate
## them). Arrays/dicts inside are shared refs; floats
## sync in and out around the tick.
var _player_autos_state: Dictionary = {}
var _player_autos_hooks_cache: Dictionary = {}
## Cached hooks dict for the team synergy dispatch
## toolkit, built once. Rival/creature arrays are shared
## refs; player and terrain arrive as callables so the
## cache never goes stale across acts.
var _synergy_hooks_cache: Dictionary = {}
## Cached state/hooks dicts for the transition
## orchestration toolkit, built once (per-frame tick
## must not allocate them). Queue array is shared by
## reference; stage/countdown floats sync in and out.
var _transition_state: Dictionary = {}
var _transition_hooks_cache: Dictionary = {}
## Cached state/hooks dicts for the damage reaction
## toolkit, built once (damage events must not allocate
## them). Rival/creature arrays are shared refs; player
## and attacker arrive as callables; started/run_over/
## class/facing_yaw sync in around the call.
var _damage_state: Dictionary = {}
var _damage_hooks_cache: Dictionary = {}
## Cached state/hooks dicts for the rival tick toolkit,
## built once (per-frame tick must not allocate them).
## Rival/spawn arrays are shared refs; elapsed/act/phase/
## health and the relic draft sync in around the call.
var _rival_tick_state: Dictionary = {}
var _rival_tick_hooks_cache: Dictionary = {}
## Player relics: five active total. Earned relics are
## kept, period (Micheal 2026-12-20), recorded at earn
## time, death-safe. Act 1 clean, earned join Act 2.
## Act 4 victory picks one prestige upgrade target only.
var _run_relics: Array = []
## Gear affixes on run relics (Micheal 2026-12-19): grey
## plain, green defense pick, purple offense, legendary
## one synergy. Different from food affixes.
var _run_relic_affixes: Dictionary = {}
## Tier 3/4 armor affix (Micheal 2026-12-20): rolled
## at craft, rides the worn piece for the run, next
## tier replaces it, fresh run clears it.
var _armor_affix: Dictionary = {}
var _kept_relic_pending := false
var _relic_option_affixes: Array = []
var _pending_relic_affix: Dictionary = {}
var _relic_options: Array = []
var _relic_screen_after: Callable
var _relic_reveal: Node
var _relic_cards: Array = []
const DraftReveal := preload("res://addons/anim/draft_reveal.gd")
var _spawns: Array[Vector2] = []
var _panel: PanelContainer
var _panel_box: VBoxContainer
var _panel_scroll: ScrollContainer
var _rng := RandomNumberGenerator.new()
var _portal_open := false
var _run_over := false
var _gambit: Dictionary = {}
var _extracted := false
var _nemesis_timeout := false
## Act Four victory banked (Micheal 2026-12-21
## 13:30 EST): beating Act Four unlocks the next
## difficulty at once; the nemesis after it is
## free loot if you win, and arena death or
## timeout settles the loadout, never the unlock.
var _act4_victory_recorded := false
var _endless := false
var _endless_loop := 0
## Endless built (round eighty-eight): one act, day
## clock, center shrine/shop/safe zone, turrets,
## gem sinks, secret nemesis respawns. Rules live in
## addons/endless_mode; this state is the live run.
var _endless_day := 1
## Relic Mastery overflow bank for this Endless day:
## settles at morning, leave, and death.
var _relic_xp_bank := 0
var _nemesis_roll_day := 0
var _mastery_settlement_lines: Array = []
var _endless_turrets: Array = []
var _endless_rebuilds := 0
var _endless_safe_drop_until := 0.0
var _endless_safe_expand_until := 0.0
var _endless_safe_ring: MeshInstance3D
var _endless_reroll_next := false
var _endless_respawn_delay_next := 0.0
var _endless_companion_down := false
var _endless_leave := false
var _endless_safe_held := false
var _run_serial := 0 ## bumps each reset; rival cache grant key
var _meat_hot_left := 0.0
var _consumable_ready_at := 0.0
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
var _hud_nodes := {}
var _bindings: Resource
var _pad: RefCounted
var _touch_cfg: RefCounted
var _bindings_ui: Control
var _settings_res: Resource
## Pause/settings contract (origin return, settings parity,
## pause entries) lives in the toolkit addon, not here.
var _pause_toolkit := PauseToolkit.new()
## Crafting/hotbar kit instance (round175): catalog
## defaults are shipped table, Empty, Relics, font 20.
var _crafting_hotbar := CraftingHotbarToolkit.new()
## Forced-choice panels (round166 caller adapter): the
## catalog pause kit takes the list as caller data. A
## choice the run is waiting on must never be replaced
## by a user toggle, or its continuation is lost.
const FORCED_PANELS := ["relic", "relic_affix",
	"relic_swap", "relic_retain", "relic_upgrade",
	"gambit_relic", "gambit_affix", "nemesis_choice",
	"nemesis_premium", "summary", "confirm", "prize",
	"loading"]
## Scoreboard kit instance (round166): portrait icons
## are caller config, shipped template exact.
var _scoreboard_toolkit := _make_scoreboard_toolkit()

func _make_scoreboard_toolkit() -> RefCounted:
	var board = ScoreboardToolkit.new()
	board.icon_path_template = \
		"res://assets/icons/portrait_%s.png"
	return board
## HUD kit instance (round167): portrait template,
## default title and the hard-blue shield color are
## caller config, shipped values exact.
var _hud_toolkit := _make_hud_toolkit()

func _make_hud_toolkit() -> RefCounted:
	var hud = HudToolkit.new()
	hud.portrait_path_template = \
		"res://assets/icons/portrait_%s.png"
	hud.default_title = "Atlas"
	hud.shield_color = Color(0.08, 0.66, 1.0, 0.84)
	return hud

## Nemesis Act 5 contract (arena identity, one-claim
## premium) lives in the toolkit addon; terrain table
## and ally/reward rules are game data in
## NemesisAct5, injected as resolvers (round167).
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
## Landmarks (2026-12-18): three seeded rows per act built as
## real structures between ring and spawn, lore toast on
## approach, minimap diamonds. Act 5 arena stays clean.
var _landmarks: Array = []
## Hidden loot chests (Micheal 2026-12-19): rooms/tops
## only, as often as gold, live 5s channel, no menu.
var _loot_chests: Array = []
var _chest_interrupt := false
var _lore_display: RefCounted = LandmarkLoreDisplay.new()
var _lore_toast_text := ""
var _current_season := "spring"
var _biome := "meadow"
var _panel_id := ""
var _panel_scroll_by_id := {}
var _act_cleared := false
var _structure_anchors: Array = []
var _orbitals: Array = []
var _rival_companions: Array = []
var _effect_totals_cache := {}
var _effect_cache_key: Array = []
var _relics_by_id_cache := {}
var _relics_by_id_source: Array = []
var _foe_snapshot := {}
var _ally_snapshot := {}
var _beep_pool: Array = []
var _beep_next := 0
var _summary_timeline: Node
var _resource_meshes := {}
var _dead_spawn_plan: Array = []
## Orbiting Blade Storm (Micheal, 2026-12-18): three blades,
## one shared orbit speed, one radius, even 120 degree spacing.
const BLADE_ORBIT_SPEED := 3.2
const BLADE_ORBIT_RADIUS := 2.0
const BLADE_ORBIT_HEIGHT := 1.2
var _blade_meshes: Dictionary = {}
var _storm_timer := 0.0
var _pending_hits: Array = []
## -INF = grounded / not tracking. Terrain sits below y=0 in
## places, so 0.0 as the sentinel ate every landing whose
## whole fall stayed under y=0 (thud, slam, fall damage).
var _fall_peak := -INF
var _leap_was_active := false
var _orbital_shot := 0.0
var _farming := false
var _dash_bar: ProgressBar
var _orb_recoil := 0.0
var _xp_orbs: Array = []
var _xp_orb_mesh: SphereMesh
var _xp_orb_mat: StandardMaterial3D
var _gem_drops: Array = []
var _gem_box: HBoxContainer
var _blob_shadows: Array = []
var _blob_mesh: CylinderMesh
var _blob_mat: StandardMaterial3D
var _auto_timers := {"nova": 12.0, "volley": 8.0, "bigshot": 15.0}
# Farm consumable buffs. Tiered food and battle elixirs share
# meals 20 min, elixirs 60, ad triples: act changes and
# death keep them, clocks tick closed. Loadout meal act-scoped.
# Meal affix and elixir promises must be real numbers in damage/heal,
# never label-only. Loadout slots are usable in-match, lost unused
# on death.
var _meal_damage_bonus := 0.0
var _meal_heal_bonus := 0.0
var _meal_haste := 0.0
var _elixir_damage_bonus := 0.0
var _elixir_haste := 0.0
var _elixir_heal_bonus := 0.0
## Legacy grilled-meal affix, its own vars so it stacks
## over the tiered food buff instead of clobbering it.
var _legacy_meal_damage := 0.0
var _legacy_meal_heal := 0.0
var _legacy_meal_haste := 0.0
## Farm recipe buff (Micheal 2026-12-19): one active
## recipe on the food clock, synergy baked at eat time.
var _recipe_damage_bonus := 0.0
var _recipe_heal_bonus := 0.0
var _recipe_haste := 0.0
# New-class state. Zones are {pos,left,radius,kind}; kind is
# "sanctuary" (Healer) or "starlight" (Starfall). Cleared per act
# by build_act alongside the other act-scoped buffs.
var _class_zones: Array = []
var _zone_gate: Dictionary = {} ## foe+kind contact ticks
var _traps: Array = []
var _nav_grid: Variant = null
var _star_timer := 8.0
var _phantom_veil := 0.0
## Lilith stealth (Micheal): player always sees herself faded
## like a cooldown; every other entity cannot see her at all.
## Dealing or taking damage breaks it; relic damage does not
## and relic animations stay hidden while stealthed.
const STEALTH_FADE := 0.65 ## GeometryInstance transparency
## Stealth movement 40% slower (Micheal 07:11 EST):
## Lilith 1.15 base to 0.69 stealthed.
const STEALTH_SPEED_MULT := 0.60
## Entering stealth triggers Fan of black bats: foes within
## 8m take 2x weapon damage (scaled with the dagger tier),
## lifesteal doubled from her normal 15%/30%-vs-bats rates
## to 30%/60%. Fan damage does not break her own stealth.
const FAN_BATS_RADIUS := 12.0
const FAN_BATS_DAMAGE_MULT := 2.0
const FAN_BATS_LIFESTEAL := 0.30
const FAN_BATS_LIFESTEAL_VS_BAT := 0.60
var _suppress_relic_vfx := false
# Merlin blink phase: invulnerable until this tick time.
# The per-frame assignment ORs it in; a bare
# invulnerable=true was overwritten next frame.
var _phase_until := 0.0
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
	var stealth_anim := _body_anim(_player)
	if stealth_anim != null:
		stealth_anim.set_held_fade(
			STEALTH_FADE if _player_stealthed() else 0.0)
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
	# Dash vanish clears DoTs (Micheal
	# 2026-12-22): no tick breaks the stealth
	# she just entered. CC stays.
	Cleanse.clear_dots(_player)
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
	# Only Lilith veils. Any other rival asking to vanish
	# is a leak, refused loud in the open (Vex invisible
	# right in front, Micheal 2026-12-19).
	if on and str(rival.get_meta("archetype", "")) != "phantom":
		rival.set_meta("stealthed", false)
		rival.set_meta("stealth_left", 0.0)
		rival.visible = rival.alive
		return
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
	"shield": {"title": "Atlas", "desc": "Unstoppable. +40 HP, armor, Heroic Leap clears CC, landing slam shockwave, instant-mines rock except Gold. Con: slow."},
	"archer": {"title": "Artemis", "desc": "Deadeye. Fast projectiles, +15% crit, instant-farms whole Herbs nodes, rope trap slows a chasing rival, entangling vines at level 5. Con: -10 HP, no jump."},
	"climber": {"title": "Zephyr", "desc": "Apex Predator. Only full climber. +20% speed, dash often, back +100%. Con: -30 HP. Unlock 340 shards in Normal."},
	"mage": {"title": "Merlin", "desc": "Conduit. Dash blinks 3x distance and cleanses, +30% damage, autos 40% faster, instant-farms vegetation that is not Herbs, never trees. Con: -20 HP. Beat Normal, unlock 910 shards."},
	"bomber": {"title": "Vulcan", "desc": "Demolitionist. +20 HP. Dash rocket-jumps, places turret/traps. Beat Normal, unlock 550 shards."},
	"monk": {"title": "Wukong", "desc": "Fists of Fury: fists count as tool and weapon, instant-farms whole trees, one-shot regular rocks, huge fist damage, mob farmer, roundhouse dash. Con: no ranged. Beat Hell + 2360 shards."},
	"healer": {"title": "Vesta", "desc": "Sanctuary. Dash leaves a healing kill-zone, bandages 50% stronger, kills there build Grace, instant-farms whole Herbs nodes, ascension removes CC and all DoTs. +5 HP. Con: -20% weapon damage. Beat Hard, unlock 1320 shards."},
	"starfall": {"title": "Hyperion", "desc": "Eclipse artillery. Stars fall on the toughest foe you face, blink 8m, +40% projectile. Con: -5 HP, -50% melee. Beat Hell + 3000 shards."},
	"phantom": {"title": "Lilith", "desc": "Veilwalker. Veil-cling wall climb. Dash vanish clears DoTs, stealth 40% slower (1.15 to 0.69), faded to you and invisible to foes until you deal or take damage, fan of black bats on entry for 2x weapon damage with double lifesteal, 30s cooldown, strike from the veil for double with full backstab and guaranteed crit, shadow step from stealth, back +150%. Dagger armor pen: stone 0, iron 1, mithril 2 (Lilith only). Con: -30 HP. Beat Hard, unlock 1990 shards."},
}
## Rival roster by difficulty lives in rival_roster.gd:
## Normal Atlas/Artemis/Zephyr, Hard +Vulcan/Merlin,
## Hell +Vesta/Lilith, Nightmare +Wukong/Hyperion.
func _rival_roster() -> Array:
	# Endless is all nine rivals whatever the dial
	# says (round eighty-eight).
	if _endless:
		return RivalRoster.roster_for(
			EndlessMode.roster_difficulty())
	return RivalRoster.roster_for(_meta.difficulty if _meta else 0)
func _fresh_rival_relics() -> Array:
	# Act 1 start clean (Micheal 2026-12-20): match
	# start, act one, nobody has relics nor anything
	# of that sort, any difficulty. Rivals draft one
	# between acts like the player drafts.
	var out: Array = []
	for entry in _rival_roster():
		out.append([])
	return out
func _rival_archetype(i: int) -> String:
	return RivalGlueToolkit.archetype_at(_rival_roster(), i)
# Auto-leveling only (Micheal 2026-12-19): no level choices,
# no skill points, nothing to spend. Skill matrix and tree
# skill data are parked in the dormant quarantine, not loaded.
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const ClimbRules := preload("res://game/climb_rules.gd")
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
	# Focus loss / app pause (call, notification shade, alt-tab):
	# release touch, save, and auto-pause a live match. The old
	# flow only released touch, so the match clock and rivals
	# kept running behind whatever stole focus. A panel already
	# open is already paused; never toggle it closed here.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		if _touch:
			_touch.release_all()
		if _meta != null:
			_meta.save_meta()
		if ((_started and _revealed) or _farm_mode) \
				and not _run_over and _panel != null \
				and not _panel.visible \
				and not _pause_toolkit.settings_open() \
				and not (_bindings_ui != null \
				and _bindings_ui.visible):
			_show_pause_panel()
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_apply_safe_area()
	# Android back mid-match opens pause, never quits.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST \
			and ((_started and _revealed) or _farm_mode) and not _run_over:
		# Back stack (round twenty-eight): settings,
		# then bindings, then the open panel, then
		# pause. Back used to replace an open bag/
		# craft/store panel with pause.
		if _pause_toolkit.settings_open():
			_pause_toolkit.settings_ui.close()
		elif _bindings_ui != null and _bindings_ui.visible:
			_bindings_ui.visible = false
			_open_settings_ui()
		elif _panel != null and _panel.visible \
				and _panel_id not in ["pause", "loading"] \
				and PauseToolkit.can_user_replace(
					_panel_id, true, "back", FORCED_PANELS):
			if _panel_scroll != null:
				_panel_scroll_by_id[_panel_id] = \
					_panel_scroll.scroll_vertical
			_panel.visible = false
			_panel_id = ""
			if _touch: _touch.release_all()
		else:
			_toggle_pause_panel()

## Safe area: HUD label, unit frame, gem counter, and
## minimap shift inside the display safe rect (notch /
## gesture bar), same insets the touch cluster anchors
## by. Zero insets reproduce the pinned geometry exactly;
## flipping the phone moves the insets to the other side
## and resize reapplies them.
var _safe_insets_cache: Dictionary = {}
func _apply_safe_area(force: bool = false) -> void:
	if _hud == null or _minimap == null:
		return
	var insets := SafeAreaCluster.insets_from_display(
		get_viewport().get_visible_rect().size,
		Rect2(DisplayServer.get_display_safe_area()),
		Vector2(DisplayServer.window_get_size()))
	if not force and insets == _safe_insets_cache:
		return
	_safe_insets_cache = insets
	var left := float(insets["left"])
	var top := float(insets["top"])
	var right := float(insets["right"])
	var bottom := float(insets["bottom"])
	_hud.position = Vector2(16.0 + left, 12.0 + top)
	var unit_nodes: Array = _hud_nodes.get("unit_nodes", [])
	if not unit_nodes.is_empty() and is_instance_valid(unit_nodes[0]):
		var unit_root: Control = unit_nodes[0].get_parent()
		if unit_root != null:
			unit_root.position = Vector2(left, top)
	if _gem_box != null:
		_gem_box.offset_left = -430.0 - right
		_gem_box.offset_right = -178.0 - right
		_gem_box.offset_top = 14.0 + top
		_gem_box.offset_bottom = 64.0 + top
	_minimap.offset_left = -166.0 - right
	_minimap.offset_right = -16.0 - right
	_minimap.offset_top = 16.0 + top
	_minimap.offset_bottom = 166.0 + top
	if _dash_bar != null:
		_dash_bar.position = Vector2(16.0 + left, 194.0 + top)
	# Pause rides under the minimap: same right/top
	# insets, so notch side never eats it either.
	if _pause_btn != null:
		_pause_btn.offset_left = -90.0 - right
		_pause_btn.offset_right = -16.0 - right
		_pause_btn.offset_top = 176.0 + top
		_pause_btn.offset_bottom = 232.0 + top
	# Buff chips ride under the gem box: same insets,
	# or the notch eats chips while gems move.
	var buff_box: Control = _hud_nodes.get("buff_box", null)
	if buff_box != null:
		buff_box.offset_left = -430.0 - right
		buff_box.offset_right = -178.0 - right
		buff_box.offset_top = 68.0 + top
		buff_box.offset_bottom = 104.0 + top
	if _hotbar != null and _hotbar.has_method("set_safe_insets"):
		_hotbar.set_safe_insets(left, right, bottom)

## Settings fields with real consumers (diagnostic P1):
## quality picks the texture tier, camera distance sets the
## orbit, sensitivity scales drag orbit, reduce motion kills
## camera shake. Volumes/frame cap ride Settings.apply().
func _apply_live_settings() -> void:
	if _settings_res == null:
		return
	_texture_quality = ["best", "ultra", "maximum"][
		clampi(int(_settings_res.quality), 0, 2)]
	Textures.set_quality(_texture_quality)
	Platform.set_quality(_texture_quality)
	_cam_dist = clampf(float(_settings_res.camera_distance),
		6.0, 30.0)

## Shard count that can never amputate a panel:
## stale meta.gd without effective_shards falls
## back to the raw count (round twenty-nine, same
## guard as matches.gd after Micheal lost the Play
## and Acts screens to a mid-build script error).
func _shards() -> int:
	if _meta != null and _meta.has_method("effective_shards"):
		return int(_meta.call("effective_shards"))
	return int(_meta.shards) if _meta != null else 0

## Matches only: cap phones at 60 fps to limit heat and
## throttling. Only uncapped (Max) is pulled down; a
## player's own 30/60 setting is never raised. Restored
## on leaving, so the farm is unchanged.
var _prior_max_fps := 0
var _fps_capped := false
func _enter_tree() -> void:
	_prior_max_fps = Engine.max_fps
	_fps_capped = OS.has_feature("mobile") \
		and (_prior_max_fps == 0 or _prior_max_fps > 60)
	if _fps_capped:
		Engine.max_fps = 60

func _exit_tree() -> void:
	if _fps_capped and Engine.max_fps == 60:
		Engine.max_fps = _prior_max_fps

func _ready() -> void:
	get_tree().quit_on_go_back = false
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
	# Run seed is its own field; legacy saves fall back to
	# world_seed (the old conflated pick) exactly once.
	if _meta.run_seed > 0:
		run_seed = _meta.run_seed
	elif _meta.world_seed > 0:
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
	_bag.max_slots = BAG_MAX_SLOTS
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
	var shield_bubble := _player.get_node_or_null(
		"ShieldBubble")
	if shield_bubble != null:
		shield_bubble.bind_health(_player_health)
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
	# Relics only ride the skill tree holder now; tree
	# skills are parked, auto-level boosts are the leveling.
	_skill_tree.load_skills(_relics)
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	var layer := _layer
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_minimap = preload("res://game/minimap.gd").new()
	_minimap.main = self
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.offset_left = -166
	_minimap.offset_right = -16
	_minimap.offset_top = 16
	_minimap.offset_bottom = 166
	var shard_icon := TextureRect.new()
	shard_icon.name = "SoulShardIcon"
	shard_icon.texture = preload(
		"res://assets/icons/soul_shard.png")
	shard_icon.custom_minimum_size = Vector2(40, 40)
	shard_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shard_icon.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shard_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_nodes = _hud_toolkit.build(layer,
		preload("res://game/gem_icon.gd").new(), _minimap,
		shard_icon)
	_adapt_hud_nodes()
	_hud = _hud_nodes["hud"]
	# Dedicated toast line, centered top clear of the unit
	# frame: lore, drops, and craft feedback render here.
	# (Toast state existed but nothing painted it.)
	_toast_label = Label.new()
	_toast_label.name = "ToastLabel"
	_toast_label.anchor_left = 0.22
	_toast_label.anchor_right = 0.78
	# Below the act line: centered toast at top 12 sat
	# on the act/HUD text and both went unreadable.
	_toast_label.offset_top = 84.0
	_toast_label.offset_bottom = 148.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 22)
	_toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast_label.add_theme_constant_override("outline_size", 6)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.visible = false
	layer.add_child(_toast_label)
	_gem_box = _hud_nodes["gem_box"]
	_hp_bar = _hud_nodes["hp_bar"]
	_xp_bar = _hud_nodes["xp_bar"]
	_dash_bar = _hud_nodes["dash_bar"]
	set_meta("shield_overlay", _hud_nodes["shield_overlay"])
	set_meta("shield_overlay_gloss", _hud_nodes["shield_gloss"])
	set_meta("hp_label", _hud_nodes["hp_label"])
	set_meta("xp_center_fill", _hud_nodes["xp_fill"])
	set_meta("xp_center_fill_r", _hud_nodes["xp_fill_r"])
	set_meta("xp_level_label", _hud_nodes["xp_level_label"])
	_apply_safe_area()
	_touch = TouchControls.new()
	_touch.name = "TouchControls"
	load("res://game/cooldown_config.gd").load_config().apply_to(_touch)
	_touch_cfg = TouchConfig.load_config()
	_touch_cfg.apply_to(_touch)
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
		var sens := clampf(float(_settings_res.sensitivity), 0.25, 2.0) if _settings_res else 1.0
		_cam_yaw -= relative.x * 0.0025 * sens
		_cam_pitch = clampf(_cam_pitch + relative.y * 0.0025 * sens, 0.08, 1.35))
	_touch.zoom_changed.connect(func(amount: float) -> void:
		_cam_dist = clampf(_cam_dist + amount, 6.0, 30.0))
	_settings_res = SettingsRes.new()
	_settings_res.load_settings()
	_settings_res.apply()
	_apply_live_settings()
	# Act music starts at reveal, never on a load timer,
	# and breathes 5s between repeats (shipped shape, so
	# looped=false and the restart lives here). Endless
	# runs get their own track, SG_Endless, which sat
	# unreferenced until the diagnostic sweep.
	_audio = MusicLoop.make(self,
		"res://assets/audio/SG_Endless.mp3" if _endless \
			else "res://assets/audio/SG_Acts.mp3",
		"Music", false, false)
	# Pause pauses game AND music (Micheal 2026-12-19):
	# main runs ALWAYS for panels, so the music player
	# must opt back into pausable or it plays through
	# the pause panel. The breath timer is pause-aware,
	# so the 5s breath is unpaused time and a pause
	# across it cannot kill act music (audit 2026-12-19).
	_audio.process_mode = Node.PROCESS_MODE_PAUSABLE
	_audio.finished.connect(func():
		if _revealed:
			get_tree().create_timer(5.0, false).timeout.connect(func():
				if _revealed and not get_tree().paused:
					_audio.play()))
	_sound = AudioManager.new()
	var bank: Resource = SoundBank.new()
	bank.make_placeholders()
	bank.load_from_folder("res://data/sfx")
	_sound.bank = bank
	add_child(_sound)
	_build_panel(layer)
	# Toast above the panel (round twenty-eight): it
	# was added before the panel, so craft/forge/
	# unlock feedback sat half-buried behind it.
	layer.move_child(_toast_label, -1)
	_bindings_ui = ControlsPanel.new()
	_bindings_ui.name = "BindingsUI"
	_bindings_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(_bindings_ui)
	_bindings_ui.bind(_bindings, _pad, _touch_cfg)
	_bindings_ui.changed.connect(func() -> void:
		InputCompliance.apply_all(_bindings, _pad)
		_touch_cfg.apply_to(_touch))
	_bindings_ui.closed.connect(func() -> void:
		InputCompliance.apply_all(_bindings, _pad)
		_open_settings_ui())
	# Pause Settings is the real SettingsUI via the toolkit:
	# volume/frame parity with title/hub, Back returns origin.
	var cd_row := CooldownSettingsRow.new()
	cd_row.bind(load("res://game/cooldown_config.gd").load_config())
	cd_row.changed.connect(func(cfg): cfg.save(); cfg.apply_to(_touch))
	var settings_ui := SettingsUI.new()
	_pause_toolkit.build_settings_ui(layer, settings_ui,
		_settings_res,
		func() -> void: _settings_res.apply(); _apply_live_settings(),
		_return_to_origin,
		func() -> void: _bindings_ui.open(),
		[cd_row])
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
	# Force: the boot call cached insets before hotbar
	# and pause existed, and cache equality then skipped
	# them until the insets changed (a flip).
	_apply_safe_area(true)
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
	for id in SeasonalAnimals.REAGENT_ITEMS:
		_items[id] = load("res://data/items/%s.tres" % id)
	for id in ["wooden_sword", "axe", "pickaxe", "bow", "ironwood_bow", "sword", "bandage", "cooked_meat", "arc_staff", "greatsword", "repeater_crossbow", "stone_dagger", "iron_dagger", "mithril_double_daggers", "leather_gloves", "iron_knuckles", "mithril_knuckles", "firecracker", "bomb", "cluster_bomb", "wooden_staff", "heartwood_staff", "acolyte_staff", "ironwood_staff", "stone_chakram", "iron_chakram", "mithril_chakram", "rope", "cloth"]:
		_recipes.append(load("res://data/recipes/%s.tres" % id))
	for id in ["glass_cannon", "blood_pact", "feather_step", "stormcallers_crown", "orbiting_blades", "vampiric_swarm", "static_core", "auto_nova", "auto_volley", "auto_bigshot", "gravity_vortex", "blink_strike", "crit_explosion", "dash_nova", "proc_doubler", "tempest_heart", "cyclone_sigil", "stormglass_lens", "auto_mortar", "auto_mend", "auto_snare", "auto_lance", "dash_aegis", "dash_trail", "slipstream", "crimson_aegis", "bloodrush", "keen_edge", "crit_cascade", "deadeye_lens"]:
		_relics.append(load("res://data/relics/%s.tres" % id))

func _impact_scale() -> float:
	return float(PantheonIdentity.detail(_class_id).get("impact", 1.0))

func _pose(flag: String, duration: float = 0.45) -> void:
	_player.pose_flag = flag
	var pose_serial := _transition_serial
	get_tree().create_timer(duration, false).timeout.connect(func() -> void:
		if pose_serial == _transition_serial \
				and _player.pose_flag == flag:
			_player.pose_flag = "")

func _hyperion_spin_flash() -> void:
	_player.facing_yaw += PI
	_burst(_player.global_position + Vector3(0, 1.0, 0),
		Color(1.0, 0.9, 0.4), 64, 10.0)
	_ring(_player.global_position + Vector3(0, 0.4, 0),
		Color(1.0, 0.9, 0.4), HYPERION_SPIN_RADIUS)
	_heal_player(_max_health * HYPERION_SPIN_HEAL_FRAC)
	_player_health.add_bubble_no_regen(_max_health * HYPERION_SPIN_BUBBLE_FRAC, "hyperion_flash")
	for rival in _rivals:
		if not is_instance_valid(rival) or not rival.alive or not _rival_live(rival):
			continue
		if rival.global_position.distance_to(_player.global_position) \
				> HYPERION_SPIN_RADIUS:
			continue
		var disp := str(_rival_entry(rival.rival_name).get(
			"disposition", "enemy"))
		if disp in ["friend", "friendly"] \
				or bool(rival.get_meta("nemesis_ally", false)): # heals friend only

			rival.health_node.health = minf(rival.health_node.max_health,
				rival.health_node.health + rival.health_node.max_health * HYPERION_SPIN_HEAL_FRAC)
			rival.health_node.add_bubble_no_regen(rival.health_node.max_health * HYPERION_SPIN_BUBBLE_FRAC, "hyperion_flash")
		elif disp == "neutral":
			pass # flash never harms neutral or friend
		else:
			if StunGate.apply(rival, HYPERION_SPIN_STUN) \
					and rival.brain:
				rival.brain.enabled = false
	# Creatures read the foe policy too: summoned bats,
	# charmed beast, and turret are allies, not enemies
	# (DETAIL: stuns enemies).
	for creature in _foe_candidates(_player):
		if creature in _creatures and creature.alive \
				and creature.global_position.distance_to(
					_player.global_position) <= HYPERION_SPIN_RADIUS:
			if StunGate.apply(creature, HYPERION_SPIN_STUN) \
					and creature.brain:
				creature.brain.enabled = false

## Player stun consumer (Micheal 2026-12-19, Atlas stun
## not working): rival bash/leap set stun_left on the
## player, but nothing read it, so the player moved and
## attacked straight through. One gate for move/attack/
## dash/jump/farm; _tick_creatures runs the clock.
func _player_stunned() -> bool:
	return _player != null and float(
		_player.get_meta("stun_left", 0.0)) > 0.0

## Menu pause gate (audit 2026-12-19): game AND music
## pause when paused (Micheal), but touch input runs
## under the ALWAYS layer, so jump/dash/attack fired on
## a frozen world through the pause panel. One gate for
## every ability entry; panel state counts, not just
## tree.paused, which flips a frame after the panel opens.
func _menu_paused() -> bool:
	return get_tree().paused \
		or (_panel != null and _panel.visible \
			and _panel_id != "loading") \
		or _pause_toolkit.settings_open() \
		or (_bindings_ui != null and _bindings_ui.visible)

## Heroic Leap is Atlas's CC break (Micheal
## 2026-12-23): pressable through stun/root/slow
## when unlocked and off cooldown, and the launch
## sheds CC. Regular jump and every other class
## stay gated while stunned.
func _atlas_leap_ready() -> bool:
	return _class_id == "shield" \
		and _level >= CLASS_JUMP_LEVEL \
		and float(get_meta("leap_cd", 0.0)) \
			<= GameClock.now()

## Merlin Blink is his CC break (Micheal
## 2026-12-23): pressable through stun when
## the class dash is unlocked and off cooldown;
## arrival cleanses CC and DoTs. Hyperion
## blink does not broaden.
func _merlin_blink_ready() -> bool:
	return _class_id == "mage" \
		and _level >= CLASS_DASH_LEVEL \
		and _player != null \
		and _player._dash_cooldown <= 0.0

## Vesta Ascension is her CC break and complete
## invulnerability (Micheal 2026-12-23):
## pressable through stun when unlocked and
## off cooldown; jump again cancels it.
func _vesta_ascent_ready() -> bool:
	return _class_id == "healer" \
		and _level >= CLASS_JUMP_LEVEL \
		and float(get_meta("vesta_ascent_cd", 0.0)) \
			<= GameClock.now()

func _on_jump() -> void:
	if _menu_paused() or _transition_stage >= 0:
		return
	if _player_stunned() and not _atlas_leap_ready() \
			and not _vesta_ascent_ready() \
			and not _vesta_ascended():
		return
	if _class_id == "healer" and _vesta_ascended():
		# Jump again cancels ascension, instant drop
		# (Micheal 08:07 EST).
		set_meta("vesta_ascent_until", 0.0)
		_player.set_meta("ascent_until", 0.0)
		_player_health.invulnerable = false
		_player.pose_flag = ""
		_player.velocity.y = -14.0
		var bubble3 := get_node_or_null("VestaGoldBubble")
		if bubble3: bubble3.visible = false
		return
	if _class_id == "healer" and _level >= CLASS_JUMP_LEVEL:
		# Ascension from L5 (Micheal 08:04 EST):
		# regular jump until then. Bat roost height,
		# 5s invulnerable, gold bubble wraps her,
		# slow fall, CD30.
		_vesta_ascent()
		return
	if _class_id == "healer":
		_player.press_jump()
		return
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
		if float(get_meta("lilith_blink_cd", 0.0)) > GameClock.now():
			return
		# Search first, burn on step: no foe used to eat
		# the whole 45s for nothing (round nineteen).
		# Shadow step: enemy rivals and nemesis only,
		# never neutral, friendly, or creatures. No
		# target, no cooldown (Micheal 07:15 EST).
		var nearest: Node3D = null
		for foe in _rivals:
			if not is_instance_valid(foe) or not foe.alive:
				continue
			if str(_rival_entry(_rival_name_of(foe)).get(
					"disposition", "enemy")) \
					not in ["enemy", "nemesis"]:
				continue
			if nearest == null or foe.global_position.distance_to(_player.global_position) < nearest.global_position.distance_to(_player.global_position):
				nearest = foe
		if nearest != null:
			set_meta("lilith_blink_cd", GameClock.now() + _jump_cd(45.0))
			# Shadow step: land behind the foe's facing, face the
			# foe, stealth stays up. Just a dagger swing after.
			var foe_fwd: Vector3 = nearest.get("facing") if nearest.get("facing") != null else Vector3(0, 0, -1)
			foe_fwd.y = 0.0
			if foe_fwd.length() < 0.01: foe_fwd = Vector3(0, 0, -1)
			foe_fwd = foe_fwd.normalized()
			var step_dest: Vector3 = nearest.global_position - foe_fwd * 1.5
			_player.global_position = _landing(
				_player.global_position, step_dest, false,
				nearest.global_position.y + 0.1)
			var to_foe: Vector3 = nearest.global_position - _player.global_position
			_player.facing_yaw = atan2(-to_foe.x, -to_foe.z)
			# MUST port behind, MUST stun, MUST attack
			# (Micheal 07:18 EST): stun lands direct,
			# no gate refusal, then the dagger swings.
			if float(nearest.get_meta("ascent_until", 0.0)) \
					<= GameClock.now():
				nearest.set_meta("stun_left", 3.0)
				if nearest.brain:
					nearest.brain.enabled = false
			set_meta("stab_boost_until", GameClock.now() + 2.0)
			_attack_cooldown = 0.0
			_try_attack()
	elif _class_id == "starfall":
		# Level 5 Flash of Light is reactive on ONE press
		# (Micheal 2026-12-18): the old optional double-press
		# ate clicks as plain jumps. Flash fires immediately
		# with the jump when ready; on its 30s cooldown the
		# button is a plain jump so mobility never dies.
		# AOE 10m: heal 20% max HP and bubble 20% max HP
		# (no regen, no cap) for you and friend allies inside,
		# foes stunned 5s, neutral and friend never harmed.
		var now := GameClock.now()
		if float(get_meta("hyperion_spin_cd", 0.0)) <= now:
			set_meta("hyperion_spin_cd", now + _jump_cd(HYPERION_SPIN_CD))
			_player.spin_offset = TAU
			_hyperion_spin_flash()
		_player.press_jump()
	elif _class_id == "healer":
		_vesta_ascent()
	else:
		if _class_id == "shield":
			if float(get_meta("leap_cd", 0.0)) > GameClock.now():
				return
			set_meta("leap_cd", GameClock.now() + _jump_cd(10.0))
			# Heroic Leap clears CC (Micheal
			# 2026-12-22, stun press 2026-12-23):
			# stun/root/slow shed on launch,
			# DoTs keep ticking.
			Cleanse.clear_cc(_player, false,
				CLEANSE_CC_TIMERS, CLEANSE_CC_ARRAYS)
			_player.press_heroic_leap()
		elif _class_id == "monk":
			_monk_uppercut()
			_player.press_jump()
		else:
			# Zephyr double jump etc: plain class jump,
			# never monk uppercut / heroic leap.
			_player.press_jump()

const VESTA_ASCENT_CD := 30.0
const VESTA_ASCENT_TIME := 5.0

func _vesta_ascent() -> void:
	if float(get_meta("vesta_ascent_cd", 0.0)) \
			> GameClock.now():
		return
	set_meta("vesta_ascent_cd",
		GameClock.now() + _jump_cd(VESTA_ASCENT_CD))
	set_meta("vesta_ascent_until",
		GameClock.now() + VESTA_ASCENT_TIME)
	_player.set_meta("ascent_until",
		GameClock.now() + VESTA_ASCENT_TIME)
	_player.start_luigi_float()
	# Ascension removes CC and all DoTs
	# (Micheal 2026-12-22): full cleanse.
	Cleanse.clear_cc(_player, true,
		CLEANSE_CC_TIMERS, CLEANSE_CC_ARRAYS)
	_player_health.invulnerable = true
	_player.velocity.y = 4.0
	_pose("princess_float", VESTA_ASCENT_TIME + 2.0)
	_burst(_player.global_position + Vector3(0, 0.4, 0),
		Color(0.55, 1.0, 0.65), 40, 5.0)
	_ring(_player.global_position + Vector3(0, 0.3, 0),
		Color(0.55, 1.0, 0.65), 2.0)

## Rise to bat roost height, hover the 5s, slow fall.
## Air attack heals whatever; she deals no damage and
## takes none while ascended (Micheal 06:52/06:54 EST).
func _tick_vesta_ascent() -> void:
	if _class_id != "healer" or _player == null:
		return
	var until := float(get_meta("vesta_ascent_until", 0.0))
	if until <= 0.0:
		return
	var ground: float = _terrain.height_at(
		_player.global_position.x,
		_player.global_position.z) if _terrain \
		else _player.global_position.y - 5.0
	var target: float = ground + Creature.BAT_ROOST_HEIGHT
	if _player.global_position.y > ground + 1.0:
		set_meta("vesta_ascent_airborne", true)
	if GameClock.now() < until and not (
			_player.is_on_floor() and bool(get_meta(
				"vesta_ascent_airborne", false))):
		_player_health.invulnerable = true
		# Gold bubble wraps her and follows her in
		# the air (Micheal 2026-12-22 15:33 EST; it
		# sat on the ground as a landing mark and
		# she left it behind).
		_vesta_bubble_follow()
		if _player.global_position.y < target - 0.1:
			_player.velocity.y = 3.2
		else:
			_player.global_position.y = target \
				+ sin(GameClock.now() * 2.0) * 0.12
			_player.velocity.y = 0.0
	elif not _player.is_on_floor():
		_player.velocity.y = maxf(_player.velocity.y, -1.1)
		_vesta_bubble_follow()
	else:
		set_meta("vesta_ascent_until", 0.0)
		set_meta("vesta_ascent_airborne", false)
		_player.set_meta("ascent_until", 0.0)
		_player_health.invulnerable = false
		_player.pose_flag = ""
		var bubble2 := get_node_or_null("VestaGoldBubble")
		if bubble2: bubble2.visible = false

## Gold ascension bubble: created once, then pinned
## to her body centre every tick she is airborne.
func _vesta_bubble_follow() -> void:
	var bubble := get_node_or_null(
		"VestaGoldBubble") as MeshInstance3D
	if bubble == null:
		bubble = MeshInstance3D.new()
		bubble.name = "VestaGoldBubble"
		var bs := SphereMesh.new()
		bs.radius = 1.25
		bs.height = 2.5
		bubble.mesh = bs
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(1.0, 0.72, 0.12, 0.22)
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
		bubble.material_override = bm
		add_child(bubble)
	bubble.visible = true
	bubble.global_position = _player.global_position \
		+ Vector3(0, 0.95, 0)

func _vesta_ascended() -> bool:
	return float(get_meta("vesta_ascent_until", 0.0)) \
		> GameClock.now()

## Dash flash: expanding globe that pops (Micheal
## 06:52 EST).
func _expanding_globe(at: Vector3, color: Color) -> void:
	var globe := MeshInstance3D.new()
	globe.name = "DashGlobe"
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	globe.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	globe.material_override = mat
	globe.position = at + Vector3(0, 1.0, 0)
	add_child(globe)
	var tween := create_tween()
	tween.tween_property(globe, "scale",
		Vector3.ONE * 16.0, 0.35)
	tween.parallel().tween_property(mat, "albedo_color:a",
		0.0, 0.35)
	tween.tween_callback(globe.queue_free)

## Artemis traps visible (Micheal): rope coil / vine ring
## on the ground the whole armed life, ensnaring burst on
## trigger, one-time use, visual garbage-collected on
## trigger, expiry, act cleanup, and reset.
func _trap_visual(kind: String, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "TrapVisual"
	root.position = pos + Vector3(0, 0.06, 0)
	var vines := kind == "vines_trap"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.72, 0.28) if vines \
		else Color(0.72, 0.52, 0.28)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 0.35
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.05
	ring.mesh = torus
	ring.material_override = mat
	ring.rotation_degrees.x = 90
	root.add_child(ring)
	for k in 6:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.07
		cone.height = 0.55 if vines else 0.3
		spike.mesh = cone
		spike.material_override = mat
		var a := TAU * float(k) / 6.0
		spike.position = Vector3(cos(a) * 0.95, 0.2, sin(a) * 0.95)
		spike.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
		root.add_child(spike)
	add_child(root)
	return root

func _free_trap_zone(zone: Dictionary) -> void:
	var visual: Variant = zone.get("visual")
	if visual is Node and is_instance_valid(visual):
		_free_now(visual)
	zone.erase("visual")

func _clear_class_zones() -> void:
	for zone in _class_zones:
		if zone is Dictionary:
			_free_trap_zone(zone)
	_class_zones.clear()
	_zone_gate.clear()

func _ensnare_animation(body: Node3D, vines: bool) -> void:
	var color := Color(0.3, 0.9, 0.35) if vines \
		else Color(0.85, 0.65, 0.35)
	_ring(body.global_position + Vector3(0, 0.25, 0), color, 1.6)
	_burst(body.global_position + Vector3(0, 0.7, 0), color, 28, 4.5)

## Free ability, instant place, armed instantly (Micheal).
## Rope below level 5, entangling vines at 5. No tier purchase.
func _archer_trap() -> void:
	if _trap_cooldown > 0.0:
		return
	var vines := _level >= CLASS_JUMP_LEVEL
	_trap_cooldown = _jump_cd((VINES_COOLDOWN if vines else ROPE_TRAP_COOLDOWN) * (1.0 + _effect("trap_cooldown")))
	_pose("trap_place")
	var trap_kind := "vines_trap" if vines else "rope_trap"
	_class_zones.append({"pos": _player.global_position,
		"left": TRAP_ARMED_TIME,
		"radius": VINES_TRIGGER_RADIUS if vines else ROPE_TRAP_TRIGGER_RADIUS,
		"kind": trap_kind, "owner": "player",
		"owner_body": _player,
		"visual": _trap_visual(trap_kind, _player.global_position)})
	_ring(_player.global_position + Vector3(0, 0.2, 0),
		Color(0.35, 0.85, 0.35) if vines else Color(0.8, 0.6, 0.3),
		VINES_AOE_RADIUS if vines else ROPE_TRAP_TRIGGER_RADIUS)

func _mage_frost_nova() -> void:
	if float(get_meta("frost_nova_cd", 0.0)) > GameClock.now():
		return
	set_meta("frost_nova_cd", GameClock.now() + _jump_cd(20.0))
	_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.6, 0.9, 1.0), 4.0)
	_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0), 64, 8.0)
	var frost := FrostCrystals.new()
	add_child(frost)
	frost.erupt(_player.global_position)
	for foe in _foe_candidates(_player):
		if foe.global_position.distance_to(_player.global_position) < 4.0:
			SlowToolkit.apply(foe,
				3.0 + _effect("frost_freeze"), 1.0,
				false, "cold")
			frost.attach_feet(foe, 3.0 + _effect("frost_freeze"))
			foe.health_node.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "player", "from": _player, "chain": true, "blast": true})

## Both Vulcan bombs fuse exactly 3s (Micheal
## 2026-12-21 10:04 EST): ability and death alike,
## no proximity fuse at all. Ability damage 100
## center to 25 rim; death double, 200 to 50,
## falloff ratio preserved.
const BIG_BOMB_FUSE := 3.0
const BIG_BOMB_DAMAGE := 100.0
const BIG_BOMB_RIM_DAMAGE := 25.0
## Auto-Cracker L10 auto-all interval (Micheal
## 2026-12-21 10:37 EST): L10 auto volley 5s,
## own seam, never blocks manual weapon shots.
## Any Vulcan auto checks 20m (11:00 EST): below
## L10 rabbits/rats only, at L10 rivals only.
const AUTO_CRACKER_CD := 5.0
const AUTO_CRACKER_RANGE := 20.0
const MERLIN_STACK_BONUS := 0.15

func _bomber_big_bomb() -> void:
	if float(get_meta("big_bomb_cd", 0.0)) > GameClock.now():
		return
	set_meta("big_bomb_cd", GameClock.now() + _jump_cd(24.0))
	_pose("bomb_drop")
	_drop_big_bomb(_player.global_position, _player,
		1.0, BIG_BOMB_FUSE)

func _on_dash() -> void:
	if _menu_paused() or _transition_stage >= 0:
		return
	if _player_stunned() and not _merlin_blink_ready():
		return
	if _level < CLASS_DASH_LEVEL:
		# Normal dash for every class, 3s cooldown, until the
		# class dash unlocks at level 3. No gate text.
		if _player._dash_cooldown <= 0.0:
			_blink_strike_first()
			_player.press_dash()
			_dash_relic_procs()
		else:
			set_meta("dash_buffer_until",
				GameClock.now() + 0.15)
		return
	if _player._dash_cooldown > 0.0:
		# Early press buffered, fires when cooldown ends.
		set_meta("dash_buffer_until",
			GameClock.now() + 0.15)
		return
	if _class_id == "climber" and _level >= 7 \
			and _effect("skyhook") > 0.0 \
			and _zephyr_skyhook():
		_blink_strike_first()
		_class_dash_tech()
		_dash_relic_procs()
		var grapple_serial := _transition_serial
		get_tree().create_timer(0.6, false).timeout.connect(
			func() -> void:
				if grapple_serial == _transition_serial:
					_pose("climber_slam", 0.5))
		get_tree().create_timer(0.6, false).timeout.connect(
			func() -> void:
				if grapple_serial == _transition_serial:
					_zephyr_grapple_arrival())
		return
	if _class_id == "climber" and not (_player.climbing or _player.is_on_wall()):
		return
	if _class_id in ["mage", "healer"]:
		_blink_strike_first()
		# No travelling dash: blink / bubble heal in place.
		if not _player.consume_dash():
			return
	else:
		_blink_strike_first()
		_player.press_dash()
	_class_dash_tech()
	if _class_id == "climber":
		var grapple_serial := _transition_serial
		get_tree().create_timer(0.6, false).timeout.connect(func() -> void:
			if grapple_serial == _transition_serial:
				_pose("climber_slam", 0.5))
		# Grapple arrival slam only. Zephyr stun is
		# out entirely (Micheal 04:35 final).
		get_tree().create_timer(0.6, false).timeout.connect(func() -> void:
			if grapple_serial == _transition_serial:
				_zephyr_grapple_arrival())
	# Atlas class dash is shield bash: after dash travel it
	# damages and stuns 1s (Micheal: stun gone, restore).
	# Distinct from ground stomp pound, which fires ONLY
	# when heroic leap lands, never dash/other landing.
	if _class_id == "shield":
		var bash_serial := _transition_serial
		get_tree().create_timer(0.18, false).timeout.connect(func() -> void:
			if bash_serial == _transition_serial \
					and _class_id == "shield":
				_shield_bash())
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
	_dash_relic_procs()

## Dash relic procs fire on every consumed dash
## (round 27): normal L1-2 dash and Skyhook dash
## skipped Nova/Aegis/Trail/Blink Strike while
## rivals procced at any level.
## Blink Strike triggers first, then the dash ability
## that triggered it (Micheal 07:21): port behind the
## faced rival, then dash travel/tech/procs resolve
## from the new spot.
## Displacement landing seam (round eighty): every
## teleport/knockback landing resolves XZ against
## structure footprints (phase passes through, never
## lands inside; non-phase stops at the face, never
## tunnels) and Y against terrain, never buried
## uphill. base_y is the caller's floor (foe Y for
## behind-ports, body Y for knockbacks).
func _landing(from: Vector3, dest: Vector3,
		phase_through: bool = false,
		base_y: float = -1e9) -> Vector3:
	var out := BlinkToolkit.resolve(from, dest,
		_structure_anchors, phase_through)
	out.x = clampf(out.x, -MAP_BOUND, MAP_BOUND)
	out.z = clampf(out.z, -MAP_BOUND, MAP_BOUND)
	if _terrain:
		out.y = maxf(base_y,
			_terrain.height_at(out.x, out.z) + 0.1)
	return out

func _blink_strike_first() -> void:
	if _effect("blink_strike") > 0.0:
		# Blink Strike targets rivals only (Micheal
		# 2026-12-20): _foe_candidates carries creatures,
		# so dashing teleported him behind roosting bats
		# and he flew. Animals/nodes never blink targets.
		var nearest: Node3D = null
		var facing: Vector3 = _player.facing
		for foe in _rivals:
			if not foe.alive or _body_stealthed(foe) \
					or not _player_side_foe(foe):
				continue
			# Facing cone only (Micheal 07:19): never port
			# to an enemy behind or beside you. Dot > 0.5
			# shaping, 60 degrees either side of facing.
			var to_foe: Vector3 = foe.global_position \
				- _player.global_position
			to_foe.y = 0.0
			if to_foe.length() < 0.01 \
					or facing.dot(to_foe.normalized()) <= 0.5:
				continue
			if nearest == null or foe.global_position.distance_to(_player.global_position) < nearest.global_position.distance_to(_player.global_position):
				nearest = foe
		if nearest != null and nearest.global_position.distance_to(_player.global_position) < 16.0:
			var behind: Vector3 = nearest.global_position - facing * 1.5
			# Terrain/footprint landing (round eighty):
			# foe Y + 0.5 buried him uphill/behind walls,
			# the shadow-step twin round 78 missed.
			_player.global_position = _landing(
				_player.global_position, behind, false,
				nearest.global_position.y + 0.1)
			# One-shot flag, never a stat pin: pinning
			# crit_chance leaked into every beam tick
			# and retaliation swing until a recompute.
			set_meta("blink_crit_ready", true)

func _dash_relic_procs() -> void:
	if _effect("dash_nova") > 0.0:
		_suppress_relic_vfx = _player_stealthed()
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 7.5:
				foe.health_node.take_hit({"damage": 14.0, "kind": "blunt",
					"mode": "melee", "team": "player", "from": _player, "chain": true, "relic": true})
		_ring(_player.global_position + Vector3(0, 0.4, 0), Color(0.5, 0.9, 1.0), 5.0)
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.5, 0.9, 1.0), 40, 7.0)
		_suppress_relic_vfx = false
	if _effect("dash_aegis") > 0.0:
		_player_health.grant_bubble(12.0 * float(_relic_behavior("dash_aegis")["stat_mult"]), "dash_aegis")
	if _effect("dash_trail") > 0.0:
		_suppress_relic_vfx = _player_stealthed()
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 6.0 * float(_relic_behavior("dash_trail")["radius_mult"]):
				SlowToolkit.apply(foe, 2.0, 0.5)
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
				SlowToolkit.apply_stacking(foe,
					"disengage", 2.0, 0.5)
		_ring(_player.global_position + forward * 3.0, Color(0.6, 1.0, 0.6), 3.0)
	elif _class_id == "healer":
		# Dash radius 8m: heal, bubble, damage,
		# knockback, globe, ring, sanctuary all
		# ride it (Micheal 06:57-06:58 EST).
		var dash_r := 8.0
		var heal_amt := _max_health * 0.20 \
			* (1.0 + _effect("heal_mult"))
		_heal_player(heal_amt)
		# Sanctuary Grace (auto L5): the hearth leaves a real
		# sanctuary zone (heals you, burns foes, kill Grace).
		if _effect("sanctuary_grace") > 0.0:
			_class_zones.append({"pos": _player.global_position,
				"left": 6.0, "radius": dash_r, "kind": "sanctuary",
				"owner": "player", "owner_body": _player})
		# Hearth bubble: capped top-up, no regen,
		# never shrinks a bigger bubble (round 23;
		# was a permanent 50 regen ceiling that
		# also cut Hyperion stacks down to 50).
		_player_health.top_up_bubble(50.0, "vesta_hearth")
		_expanding_globe(_player.global_position,
			Color(0.45, 1.0, 0.60))
		_ring(_player.global_position + Vector3(0, 0.3, 0), Color(0.4, 1.0, 0.55), dash_r)
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.55), 64, 7.0)
		# Team Synergy inherent: the hearth heals and bubbles
		# the friend too, and its knockback spares them.
		for rival in _rivals:
			if rival.alive and _rival_live(rival) and _is_player_friend(rival) \
					and rival.global_position.distance_to(
						_player.global_position) < dash_r:
				var before_hp: float = rival.health_node.health
				rival.health_node.health = minf(rival.max_health,
					rival.health + rival.max_health * 0.20
						* (1.0 + _effect("heal_mult")))
				_record_rival_healing(rival,
					rival.health_node.health - before_hp)
				_synergy_shield(rival, TeamSynergy.VESTA_BUBBLE)
		for foe in _foe_candidates(_player):
			if _is_player_friend(foe):
				continue
			var to_foe: Vector3 = foe.global_position - _player.global_position
			to_foe.y = 0.0
			if to_foe.length() < dash_r:
				# Damage equals the heal (shaping).
				# Displacement, not velocity: the
				# brain overwrites velocity next tick.
				foe.health_node.take_hit({
					"damage": heal_amt, "kind": "holy",
					"mode": "melee", "team": "player",
					"from": _player, "chain": true})
				if to_foe.length() > 0.01:
					foe.global_position = _landing(
						foe.global_position,
						foe.global_position
							+ to_foe.normalized() * 5.0,
						false, foe.global_position.y)
	elif _class_id == "phantom":
		_enter_player_stealth()
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.35, 0.33, 0.4, 0.8), 80, 6.0) # smoke screen
		_burst(_player.global_position + Vector3(0, 1.0, 0), Color(0.65, 0.7, 1.0), 40, 5.0)
	elif _class_id in ["mage", "starfall"]:
		var from := _player.global_position
		# Travel dir: stick wish walking, facing
		# standing (round ninety-eight).
		var dir: Vector3 = _player.travel_dir()
		var blink_distance: float = 8.0 * (1.0 + _effect("blink_distance")) if _class_id == "starfall" else 14.0 * 0.18 * 3.0
		# Footprint truth lives in the blink toolkit:
		# Hyperion cannot cross a structure, landing
		# beside one is fine, Merlin phases through.
		var dest: Vector3 = BlinkToolkit.dest(
			_class_id != "starfall",
			from, dir, blink_distance, _structure_anchors)
		# Merlin phases through, never lands inside a
		# structure (round eighty); Hyperion dest is
		# already footprint-blocked by the toolkit.
		if _class_id == "mage":
			dest = BlinkToolkit.resolve(from, dest,
				_structure_anchors, true)
		dest.x = clampf(dest.x, -MAP_BOUND, MAP_BOUND)
		dest.z = clampf(dest.z, -MAP_BOUND, MAP_BOUND)
		dest.y = _terrain.height_at(dest.x, dest.z) + 0.5 if _terrain else dest.y
		_burst(from + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 36, 5.0)
		_player.global_position = dest
		_burst(dest + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 36, 5.0)
		_ring(dest + Vector3(0, 0.4, 0), Color(0.8, 0.6, 1.0), 2.5)
		if _class_id == "mage":
			# Blink cleanses (Micheal 2026-12-22):
			# CC and bleed/poison shed on arrival.
			Cleanse.clear_cc(_player, true,
				CLEANSE_CC_TIMERS, CLEANSE_CC_ARRAYS)
			_phase_until = GameClock.now() \
				+ 1.5 + _effect("blink_phase")
			_player_health.invulnerable = true
	elif _class_id == "bomber":
		_pose("rocket_tuck", 0.6)
		# Rocket boost rides Atlas Heroic Leap
		# trajectory magnitude exactly (Micheal
		# 2026-12-21 06:22 EST), cooldown 8s base,
		# L7 passive cuts it 20%.
		_player.press_heroic_leap()
		_burst(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.2), 48, 7.0)
		_ring(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.2), 3.5)
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(_player.global_position) < 3.0:
				SlowToolkit.apply(foe, 5.0, 0.5, true)
				foe.health_node.take_hit({"damage": 15.0, "kind": "blunt",
					"mode": "melee", "team": "player", "from": _player, "chain": true})
		_player.rocket_speed_left = 1.0
		if _sound:
			_sound.play_at("explode", _player.global_position)

## Zephyr synergy (Micheal 2026-12-20 11:19): landing
## from double-jump height does 3x weapon damage, a
## higher drop 5x. No bleed: dagger hits never bleed
## (04:36 final) and the slam rides the same law; the
## damage itself stays. No stun, ever (04:35 final).

func _zephyr_landing_mult(drop: float) -> float:
	# Landing slam x3 (auto L8) stacks on the base 3x/5x.
	return (5.0 if drop > 2.2 else 3.0) + _effect("landing_slam_bonus")

func _zephyr_landing_slam(drop: float) -> void:
	var mult := _zephyr_landing_mult(drop)
	var weapon: Resource = _best_weapon()
	var slam_dmg := float(weapon.damage) * mult
	_ring(_player.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.8, 0.4), 2.5)
	_burst(_player.global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 40, 6.0)
	for foe in _foe_candidates(_player):
		# Sphere hitbox (Micheal 2026-12-20 03:55):
		# height counts, tower escapes ground AoE.
		if foe.global_position.distance_to(
				_player.global_position) < 2.5:
			foe.health_node.take_hit({"damage": slam_dmg, "kind": "slash",
				"mode": "melee", "team": "player", "from": _player,
				"chain": true, "weapon": weapon})
	_player.air_jump_used = false

## Skyhook L7 (Micheal): grapple targets an enemy and
## pulls Zephyr TO the enemy, never reverse. Enemy does
## not move. Wall grapple still works with no target.
func _zephyr_skyhook_target() -> Node3D:
	return SkyhookToolkit.pick_target(
		_player.global_position, _player.facing_yaw,
		_foe_candidates(_player),
		func(foe: Node3D) -> bool:
			return _is_player_friend(foe))

func _zephyr_skyhook() -> bool:
	var foe := _zephyr_skyhook_target()
	if foe == null or _player._dash_cooldown > 0.0:
		return false
	if not _player.consume_dash():
		return false
	var enemy_at := foe.global_position
	var anchor := SkyhookToolkit.anchor_for(
		_player.global_position, enemy_at, 1.2, 0.5)
	_player.grappling = true
	_player._dash_dir = (anchor - _player.global_position).normalized()
	_player._dash_left = SkyhookToolkit.PULL_TIME
	_player.collision_layer = 0
	_player.collision_mask = 0
	_ring(enemy_at + Vector3(0, 0.3, 0),
		Color(0.6, 0.9, 1.0), 1.6)
	var skyhook_serial := _transition_serial
	get_tree().create_timer(SkyhookToolkit.PULL_TIME, false).timeout.connect(func() -> void:
		if skyhook_serial == _transition_serial \
				and is_instance_valid(_player):
			_player.grappling = false
			_player.global_position = anchor
			_player.velocity = Vector3.ZERO
			_player.collision_layer = 2
			_player.collision_mask = 1)
	return true

## Mirror identity rides the meta become_mirror stamps,
## never the display name: a rename cannot un-mirror
## the body or make a named rival read as the mirror.
func _is_mirror(rival: Node3D) -> bool:
	return rival != null and bool(
		rival.get_meta("mirror_nemesis", false))

## Rival talk bubbles (Micheal): any rival near the
## player for 2s may start talking. Fully random,
## no context coding (06:52): a laughing emoji can
## fire while the player is dying, that is the joke.
## Runic unintelligible lines, noticeable ? and !,
## a few emojis for surprise, confusion, laughing,
## proper speech bubble shape (2026-12-20 06:51).
## The nemesis (mirror included) talks whatever weapon
## the mantle carries: a bow or staff mirror is still
## you, scheming out loud. A bubble never outlives the
## body or reveals a stealthed one.
func _tick_rival_talk_bubbles(delta: float) -> void:
	if not _started or not _revealed or _run_over:
		return
	var now := GameClock.now()
	for rival in _rivals:
		if not is_instance_valid(rival) or not _rival_live(rival):
			continue
		var bubble: Node3D = rival.get_node_or_null("TalkBubble")
		if not rival.alive or _body_stealthed(rival):
			if bubble:
				bubble.visible = false
			rival.set_meta("talk_near_since", 0.0)
			continue
		if bubble:
			TalkBubble.tick(bubble, now)
		var near: bool = rival.global_position.distance_to(
			_player.global_position) < 3.2
		if not near:
			rival.set_meta("talk_near_since", 0.0)
			continue
		if float(rival.get_meta("talk_near_since", 0.0)) <= 0.0:
			rival.set_meta("talk_near_since", now)
			continue
		if now - float(rival.get_meta("talk_near_since", now)) < 2.0:
			continue
		if now < float(rival.get_meta("talk_cooldown_until", 0.0)):
			continue
		if bubble == null:
			bubble = TalkBubble.build(rival)
		TalkBubble.show_content(bubble,
			TalkBubble.roll_content(_rng), now)
		rival.set_meta("talk_until", now + TalkBubble.LIFE_SEC)
		# Varied cooldown, paranoia never metronome.
		rival.set_meta("talk_cooldown_until",
			now + _rng.randf_range(6.0, 14.0))
		rival.set_meta("talk_near_since", now)

## Rival Zephyr landing slam parity (Micheal
## 2026-12-20 11:19): Vex landing from height does
## the same 3x/5x weapon damage, no bleed, foes
## inside 2.5m sphere. Rival tick tracks the drop.
func _rival_zephyr_landing_slam(rival: Node3D,
		drop: float) -> void:
	var bonus := AutoLevels.effect("climber",
		int(rival.get_meta("level", 1)),
		"landing_slam_bonus")
	var mult := (5.0 if drop > 2.2 else 3.0) + bonus
	var weapon: Resource = rival.best_weapon()
	var slam_dmg := float(weapon.damage) * mult
	_ring(rival.global_position + Vector3(0, 0.4, 0),
		Color(1.0, 0.8, 0.4), 2.5)
	for foe in _foe_candidates(rival):
		if foe.global_position.distance_to(
				rival.global_position) < 2.5:
			var hn: Variant = foe.get("health_node")
			if hn == null:
				hn = foe.get_node_or_null("Health")
			if hn != null:
				hn.take_hit({"damage": slam_dmg,
					"kind": "slash", "mode": "melee",
					"team": str(rival.health_node.team), "from": rival,
					"chain": true, "weapon": weapon})

func _zephyr_grapple_arrival() -> void:
	# Zephyr stun OUT entirely (Micheal 2026-12-20
	# 04:35, final): no success condition, no path.
	# Grapple arrival keeps the L5 slam only.
	if _effect("grapple_slam") > 0.0:
		_zephyr_landing_slam(0.0)

## Atlas dash shield bash (level 3 class dash): 18 damage,
## stun 1s, radius 7.5. Distinct trigger from leap stomp.
const SHIELD_BASH_RADIUS := 8.0
func _shield_bash() -> void:
	_pose("shield_slam")
	_ring(_player.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.4), SHIELD_BASH_RADIUS)
	_burst(_player.global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 48, 6.0)
	for foe in _foe_candidates(_player):
		if _is_player_friend(foe):
			continue
		if foe.global_position.distance_to(_player.global_position) < SHIELD_BASH_RADIUS:
			foe.health_node.take_hit({"damage": 18.0, "kind": "blunt",
				"mode": "melee", "team": "player", "from": _player, "chain": true})
			if StunGate.apply(foe,
					1.0 + _effect("slam_stun")) and foe.brain:
				foe.brain.enabled = false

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
		if rival.alive and _rival_live(rival) and _is_player_friend(rival) \
				and rival.global_position.distance_to(
					_player.global_position) < 7.5:
			_synergy_shield(rival, TeamSynergy.ATLAS_SHIELD)
	for foe in _foe_candidates(_player):
		if _is_player_friend(foe):
			continue
		if foe.global_position.distance_to(_player.global_position) < 7.5:
			foe.health_node.take_hit({"damage": 18.0, "kind": "blunt",
				"mode": "melee", "team": "player", "from": _player, "chain": true})
			if StunGate.apply(foe,
					1.0 + _effect("slam_stun")) and foe.brain:
				foe.brain.enabled = false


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
	_sync_toast()

## Toast paint + placement, one seam (round one
## hundred thirty-three): an open panel pauses
## _process before the old HUD sync, so the label
## froze with its pre-panel text sitting on the
## panel title (Bat down over Nemesis Reward).
## Sync runs on show, on panel open, and every
## _process frame before the pause return. The
## toast moves clear of the panel: above it when
## there is room, below it when there is room
## there, hidden while a full-height panel leaves
## no room either way (state kept, it paints when
## the panel closes).
func _sync_toast() -> void:
	if _toast_label == null:
		return
	_toast_label.text = _toast
	var show: bool = _toast_left > 0.0 and _toast != "" \
		and _started and _revealed and not _run_over
	var top := 84.0
	if _panel != null and _panel.visible:
		var rect := _panel.get_global_rect()
		var view_y := get_viewport() \
			.get_visible_rect().size.y
		if rect.position.y >= 76.0:
			top = rect.position.y - 68.0
		elif view_y - rect.end.y >= 76.0:
			top = rect.end.y + 4.0
		else:
			show = false
	_toast_label.offset_top = top
	_toast_label.offset_bottom = top + 64.0
	_toast_label.visible = show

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

func _rival_live(body: Variant) -> bool:
	return body != null and is_instance_valid(body) \
		and not bool(body.get_meta("arena_bystander", false))

func _stop_callbacks(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	for child in node.get_children():
		_stop_callbacks(child)

func _free_rival_orbitals(rival: Node) -> void:
	RivalRelicProcs.free_blades(rival)

func _clear_rival_companions(only_owner: Variant = null) -> void:
	var kept: Array = []
	for entry in _rival_companions:
		if only_owner == null or entry.get("owner") == only_owner:
			_free_now(entry.get("node"))
		else:
			kept.append(entry)
	_rival_companions = kept

func _invalidate_foe_snapshot() -> void:
	_foe_snapshot.clear()
	_ally_snapshot.clear()

## Nemesis bystanders park out of tree (round 148):
## index alignment in _rivals is preserved, but no
## body, brain, relic blade, companion, shadow,
## physics shape, or group target remains live.
func _park_bystander(rival: Node3D) -> void:
	rival.set_meta("arena_bystander", true)
	_free_rival_orbitals(rival)
	_clear_rival_companions(rival)
	var se: Node = rival.get_node_or_null("StatusEffects")
	if se != null and se.has_method("clear_all"):
		se.clear_all()
	SlowToolkit.clear(rival)
	rival.set_meta("stun_left", 0.0)
	rival.set_meta("slow_mult", 1.0)
	rival.velocity = Vector3.ZERO
	rival.move_input = Vector2.ZERO
	if rival.brain != null:
		rival.brain.enabled = false
		rival.brain._cached_foe = null
	if rival.attacker != null and rival.attacker.has_method("reset_swing"):
		rival.attacker.reset_swing()
	rival.visible = false
	rival.collision_layer = 0
	rival.collision_mask = 0
	for child in rival.get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	if rival.is_in_group("targets"):
		rival.remove_from_group("targets")
	if rival.is_in_group("collectors"):
		rival.remove_from_group("collectors")
	_stop_callbacks(rival)
	rival.process_mode = Node.PROCESS_MODE_DISABLED
	if rival.get_parent() != null:
		rival.get_parent().remove_child(rival)
	_invalidate_foe_snapshot()

func _unpark_rival(rival: Node3D) -> void:
	if not rival.is_inside_tree():
		add_child(rival)
	rival.process_mode = Node.PROCESS_MODE_PAUSABLE
	rival.set_process(true)
	rival.set_physics_process(true)
	if not rival.is_in_group("targets"):
		rival.add_to_group("targets")
	if not rival.is_in_group("collectors"):
		rival.add_to_group("collectors")
	rival.collision_layer = 4
	rival.collision_mask = 1

func _cleanup_between_acts() -> void:
	_invalidate_foe_snapshot()
	_clear_rival_companions()
	for rival in _rivals:
		if is_instance_valid(rival):
			_free_rival_orbitals(rival)
	_nodes.clear()
	_loot_chests.clear() # roots die with _world children
	_chest_interrupt = false
	for child in _world.get_children().duplicate():
		_free_now(child)
	for creature in _creatures.duplicate():
		_free_now(creature)
	_creatures.clear()
	for creature in _dead_spawn_plan.duplicate():
		_free_now(creature)
	_dead_spawn_plan.clear()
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
		# Gem drops credit the same way: premium currency
		# is never deleted unpaid by the portal.
		var gem_total := 0
		for entry in _gem_drops:
			if entry is Dictionary: gem_total += int(entry.get("amount", 1))
		if gem_total > 0: _earn_premium_class(gem_total)
	for entry in _popups:
		entry["left"] = 0.0
		if is_instance_valid(entry.get("node")):
			entry["node"].visible = false
	if _vfx_pool != null and is_instance_valid(_vfx_pool):
		_vfx_pool.clear_live()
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
	# arrays. Pooled beam nodes and the VfxPool node (burst/ring
	# children live under it) are cached across acts: freeing
	# them left invalid pool entries, bursts died after Act 2
	# and the pool array grew stale (Act 3 lag).
	for child in get_children().duplicate():
		if bool(child.get_meta("transition_transient", false)):
			_free_now(child)
	var pooled: Array = []
	for entry in _beam_pool:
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
	_beam_pool = _beam_pool.filter(func(e): return is_instance_valid(e.get("node")))
	_nodes.clear()
	_structures.clear()
	_structure_anchors.clear()
	_clear_class_zones()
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
	for entry in _beam_pool:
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
	# Vine/gem border over the cover art, same frame
	# as title and hub (Micheal 11:01).
	var border := TitleBorder.new()
	border.name = "LoadingBorder"
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_overlay.add_child(border)
	# Animated countdown ring behind the number: arc
	# drains exactly with the real 5s timer.
	_countdown_ring = CountdownRing.new()
	_countdown_ring.name = "CountdownRing"
	_countdown_ring.set_anchors_preset(Control.PRESET_CENTER)
	_countdown_ring.offset_left = -150
	_countdown_ring.offset_right = 150
	_countdown_ring.offset_top = -150
	_countdown_ring.offset_bottom = 150
	_loading_overlay.add_child(_countdown_ring)
	_loading_overlay.add_child(_loading_timer_label)

## Countdown display, one owner: number from the
## transition toolkit (holds at 1 on a long build),
## ring arc exact left/total, number pops each whole
## second and settles. Accurate first, sexy second.
func _update_countdown(left: float) -> void:
	if _countdown_ring:
		_countdown_ring.set_left(left,
			TransitionToolkit.COUNTDOWN_SECONDS)
	if _loading_timer_label == null:
		return
	var text := TransitionToolkit.countdown_text(left)
	_loading_timer_label.text = text
	if text != _countdown_shown:
		_countdown_shown = text
		_loading_timer_label.pivot_offset = Vector2(220, 60)
		_loading_timer_label.scale = Vector2(1.35, 1.35)
		var pop := create_tween()
		pop.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		pop.tween_property(_loading_timer_label,
			"scale", Vector2.ONE, 0.45) \
			.set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)

func _start_act_music() -> void:
	# Track follows the mode at reveal: toggling Endless
	# on class select swaps SG_Acts for SG_Endless (and
	# back), a missing file keeps the old track playing.
	var want := "res://assets/audio/SG_Endless.mp3" \
		if _endless else "res://assets/audio/SG_Acts.mp3"
	if _audio and str(_audio.get_meta("music_path", "")) != want:
		MusicLoop.set_track(_audio, want, false)
		_act_music_started = false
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
	TransitionToolkit.thaw_body(_player, 2, 1)
	_player.move_input = Vector2.ZERO
	if _pending_class_hp:
		_pending_class_hp = false
		_recompute_stats(true)
	if _terrain:
		for rival in _rivals:
			if bool(rival.get_meta("arena_bystander", false)):
				continue
			# Same drop height every spawn (Micheal
			# 2026-12-21): placement respawn drops
			# rivals SPAWN_DROP_HEIGHT + 0.1 over
			# ground, reveal used
			# to cancel the drop and flush-place at
			# ground + 0.2 with brain live and
			# settling still set. Reveal keeps the
			# drop; brain/marker wait for landing,
			# exactly like a death respawn.
			rival.global_position = _terrain.ground_position(rival.global_position.x, rival.global_position.z, 0.1 + Rival.SPAWN_DROP_HEIGHT)
			rival.set_meta("respawn_settling", true)
			rival.velocity = Vector3.ZERO
			rival.collision_layer = 4
			rival.collision_mask = 1
			rival.process_mode = Node.PROCESS_MODE_PAUSABLE
			rival.set_physics_process(true)
			rival.set_process(true)
			# Go-live means a whole body (round
			# eighty-six): a death-disabled shape
			# never rides reveal into the act.
			for child in rival.get_children():
				if child is CollisionShape3D:
					child.set_deferred("disabled", false)
			# Reveal never inherits a hidden cached body:
			# alive and not veiled means visible, period.
			rival.visible = rival.alive and not bool(
				rival.get_meta("stealthed", false))
			if rival.brain: rival.brain.enabled = false
		for creature in _creatures:
			creature.global_position = _terrain.ground_position(creature.global_position.x, creature.global_position.z, 5.0 if creature.kind == "bat" else 0.1)
			creature.velocity = Vector3.ZERO
			creature.collision_layer = 8
			creature.collision_mask = 1
			creature.process_mode = Node.PROCESS_MODE_PAUSABLE
			creature.set_process(true)
			creature.set_physics_process(true)
			for child in creature.get_children():
				if child is CollisionShape3D:
					child.set_deferred("disabled", false)
			# Reveal never inherits a hidden cached
			# creature either (round eighty-seven,
			# rival parity above): visible = alive.
			creature.visible = creature.alive
			if creature.brain: creature.brain.enabled = creature.kind != "bat" or _bat_hunting(creature)
	_revealed = true
	if _endless:
		_roll_endless_nemesis()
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
## Orchestration (queue, countdown, budget, freeze, reveal
## gate) lives in the transition_toolkit addon; the chunked
## build state machines stay here and arrive as step hooks.
## Main keeps thin dispatch, same wrapper names at call sites.
func _begin_act_transition(next_act: int) -> void:
	if _touch: _touch.release_all()
	# Old-act transients die at the boundary, never land
	# in the new act: armed buffers, rocket window, pose,
	# leap/grapple state, and every timer that captured
	# the old serial (bash, grapple arrival, skyhook, bomb).
	_transition_serial += 1
	# Bleed/poison/slow/stun never carry across acts
	# (Micheal 2026-12-20: bleeds Act 1 into Act 2).
	_clear_act_transients()
	# Axe/pickaxe out farming never rides the
	# transition into combat (round eighty-five):
	# tool away, best weapon back in hand. The
	# tool itself stays owned across acts.
	if _farming:
		_farming = false
		_sync_equipped_weapon()
	set_meta("dash_buffer_until", 0.0)
	set_meta("rocket_speed_until", 0.0)
	set_meta("fire_trail_next", 0.0)
	if _player:
		_player.rocket_speed_left = 0.0
	set_meta("monk_dash_landing", 0.0)
	if _player:
		_player.jump_buffer_left = 0.0
		_player._clear_leap()
		_player.climbing = false
		_player.dashing = false
		_player.jump_arc_active = false
		_player.luigi_float_active = false
		_player.pose_flag = ""
		_player.cancel_grapple()
	_revealed = false
	_transition_stage = 0
	if _loading_overlay: _loading_overlay.visible = true
	if _loading_timer_label: _loading_timer_label.visible = true
	if _countdown_label: _countdown_label.visible = false
	_open_panel("Loading...", "loading")
	var begun := TransitionToolkit.begin(next_act)
	_pending_act = int(begun["pending_act"])
	_transition_left = float(begun["left"])
	_transition_stage = int(begun["stage"])
	_transition_queue = begun["queue"]
	_setup_state = {}
	_structures_state = {}
	_scatter_state = {}
	_spires_state = {}
	_actors_state = {}
	_creatures_state = {}
	_rivals_state = {}
	_countdown_shown = ""
	_update_countdown(_transition_left)
	_player.move_input = Vector2.ZERO
	_player.velocity = Vector3.ZERO
	_cleanup_between_acts()
	_freeze_transition_actors()
	Textures.warm_async(["grass", "dirt", "sand", "snow", "stone", "cobble", "bark", "leaf", "cloth", "metal"])

func _transition_hooks() -> Dictionary:
	if not _transition_hooks_cache.is_empty():
		return _transition_hooks_cache
	_transition_hooks_cache = {
		"setup": func() -> bool:
			_defer_terrain_mesh = true
			if _setup_step_budgeted(_pending_act):
				_defer_terrain_mesh = false
				return true
			return false,
		"terrain": func() -> bool:
			return TransitionToolkit.terrain_budgeted(
				func() -> bool: return _terrain.build_step(4)),
		"structures": func() -> bool:
			return _structures_step_budgeted(_build_seed,
				str(_build_info["scaffold_biome"])),
		"resources": func() -> bool:
			return _scatter_step_budgeted(_build_seed),
		"spires": func() -> bool:
			return _spires_step_budgeted(_build_seed),
		"actors": func() -> bool:
			var actors_done := _actors_step_budgeted(_build_seed)
			# Freeze every body built so far, every tick:
			# a creature/rival created in an early slice
			# must not process behind the cover while
			# later slices are still building.
			_freeze_transition_actors()
			return actors_done,
		"textures": func() -> bool:
			build_act(_pending_act, 4)
			return true,
		"cleanup": func() -> bool:
			_cleanup_between_acts_transients_only()
			return true,
		"on_tick": func(left: float) -> void:
			if _countdown_label:
				_countdown_label.visible = false
			_update_countdown(left)
			_player.move_input = Vector2.ZERO
			_player.velocity = Vector3.ZERO,
		"on_reveal": func() -> void:
			if _touch: _touch.release_all() # go: no held attack carries in
			_transition_stage = -1
			elapsed = 0.0
			_reveal_act(),
	}
	return _transition_hooks_cache

func _tick_act_transition(delta: float) -> bool:
	_transition_state["stage"] = _transition_stage
	_transition_state["left"] = _transition_left
	_transition_state["pending_act"] = _pending_act
	_transition_state["queue"] = _transition_queue
	var owned := TransitionToolkit.tick(delta,
		_transition_state, _transition_hooks())
	_transition_stage = int(_transition_state["stage"])
	_transition_left = float(_transition_state["left"])
	return owned

## Bodies built during the transition stay frozen behind
## the cover until reveal re-enables them.
## Every body starts the new act clean: bleed, poison,
## slow slot (root rides it), stun and its ICD.
func _clear_act_transients() -> void:
	# Act start clean, all actors (Micheal 2026-12-21
	# 10:43 EST): CDs reset, DoTs/HoTs removed, HP
	# full, swinging stops clean.
	_meat_hot_left = 0.0
	_trap_cooldown = 0.0
	for cd_meta in ["lilith_blink_cd",
			"hyperion_spin_cd", "leap_cd",
			"vesta_ascent_cd", "frost_nova_cd",
			"big_bomb_cd", "auto_cracker_next",
			"orby_next", "pet_next", "sprite_next"]:
		set_meta(cd_meta, 0.0)
	if _player != null:
		_player._dash_cooldown = 0.0
	if _player_attacker != null:
		_player_attacker.reset_swing()
	if _player_health != null:
		_player_health.health = \
			_player_health.max_health
		_player_health.reset_bubbles_act_clean()
	var bodies: Array = [_player]
	bodies.append_array(_rivals)
	bodies.append_array(_creatures)
	for body in bodies:
		if body == null or not is_instance_valid(body):
			continue
		var se: Node = body.get_node_or_null("StatusEffects")
		if se != null and se.has_method("clear_all"):
			se.clear_all()
		SlowToolkit.clear(body)
		body.set_meta("stun_left", 0.0)
		body.set_meta("stun_icd_left", 0.0)
		body.set_meta("slow_mult", 1.0)
		body.set_meta("slow_stacks", 0)
		body.set_meta("bleed_stacks", 0)
		body.set_meta("kit_cd", 0.0)
		body.set_meta("kit_dash_cd", 0.0)
		body.set_meta("kit_jump_cd", 0.0)
		body.set_meta("combo_next", "")
		body.set_meta("ascent_until", 0.0)
		body.set_meta("auto_cracker_next", 0.0)
		body.set_meta("merlin_kb_cd", 0.0)
		body.set_meta("vesta_kb_cd", 0.0)
		var atk: Node = body.get("attacker")
		if atk != null and atk.has_method("reset_swing"):
			atk.reset_swing()
		var hn: Node = body.get("health_node")
		if hn != null and body != _player \
				and bool(body.get("alive")):
			hn.health = hn.max_health
			hn.reset_bubbles_act_clean()


func _freeze_transition_actors() -> void:
	# Player included: bleed/poison, HoT, motor and
	# Health froze for rivals but ticked (and could
	# kill) on the player behind the cover.
	TransitionToolkit.freeze_bodies([_player])
	TransitionToolkit.freeze_bodies(_rivals)
	TransitionToolkit.freeze_bodies(_creatures)

func _cleanup_between_acts_transients_only() -> void:
	for entry in _popups:
		entry["left"] = 0.0
		if is_instance_valid(entry.get("node")):
			entry["node"].visible = false
	if _vfx_pool != null and is_instance_valid(_vfx_pool):
		_vfx_pool.clear_live()
	for arr in [_pending_hits]:
		for entry in arr.duplicate():
			if entry is Dictionary:
				_free_now(entry.get("node"))
				_free_now(entry.get("tracer"))
		arr.clear()

## Build one act: terrain from the derived seed, spawn ring pads,
## shrine pad at center, rivals on their pads, seeded scatter.
## Setup is a resumable state machine (_setup_step): the
## transition drives one phase per tick behind the cover,
## synchronous build_act drives the same phases to completion.
## Phase order and every seeded choice are unchanged.
func build_act(new_act: int, part: int = -1) -> void:
	if part > 0:
		_build_act_part(part)
		return
	# Synchronous build owns the whole act now: a transition
	# setup interrupted mid-slice must not leave the terrain
	# mesh deferred or stale chunk state behind.
	_defer_terrain_mesh = false
	_structures_state = {}
	_scatter_state = {}
	_spires_state = {}
	_actors_state = {}
	_creatures_state = {}
	_rivals_state = {}
	_setup_state = {}
	while not _setup_step(new_act):
		pass
	if part == 0:
		return
	_build_act_part(1)
	_build_act_part(2)
	_build_act_part(5)
	_build_act_part(3)
	_build_act_part(4)

## Transition driver: setup steps until the build budget is
## spent, always at least one step so the queue cannot wedge.
func _setup_step_budgeted(new_act: int) -> bool:
	return TransitionToolkit.budgeted(
		Callable(self, "_setup_step").bind(new_act))

## One setup phase per call; true when setup is complete.
## Phases: prepare, walkable gate (one steepness check per
## call), pads/landmarks/paths, terrain begin + shrine,
## edge smoke.
func _setup_step(new_act: int) -> bool:
	if _setup_state.is_empty():
		_setup_state = {"phase": 0, "act": new_act}
	var phase_i: int = int(_setup_state["phase"])
	match phase_i:
		0:
			act = clampi(new_act, 0, RunConfig.ACTS.size() - 1)
			_clear_act_buffs()
			set_meta("oathkeeper_spent", false)
			elapsed = 0.0
			phase = ""
			_portal_open = false
			_act_cleared = false
			_fall_peak = -INF
			_leap_was_active = false
			_meta.best_act = maxi(_meta.best_act, act + 1)
			_meta.save_meta()
			_cleanup_between_acts()
			var info: Dictionary = RunConfig.ACTS[act]
			_build_info = info
			_biome = str(info["scaffold_biome"])
			var act_seed := RunConfig.derive_seed(run_seed, act)
			_build_seed = act_seed
			_terrain = Heightmap.new(act_seed, MAP_SIZE,
				str(info["scaffold_biome"]))
			# Chaos profile per act lives in the NemesisAct5
			# table: five rows for five acts. The arena row was
			# missing, so build_act(4) indexed past the table
			# and crashed Act 5.
			var profile: Array = NemesisAct5.terrain_profile(act)
			_terrain.set_shaping(profile[0], profile[1], 4)
			var steep: float = profile[5]
			_terrain.set_features(profile[2], profile[3],
				profile[4], steep)
			_setup_state["profile"] = profile
			_setup_state["steep"] = steep
			_setup_state["phase"] = 1
			return false
		1:
			# Generation gate: shipped country must cross corner
			# to corner. Wilder acts back steepness off until it
			# does, deterministically. The check itself is
			# sliced (grid rows, then BFS pops) so no tick pays
			# the whole corner-to-corner proof at once.
			var profile: Array = _setup_state["profile"]
			var steep: float = float(_setup_state["steep"])
			if steep <= 1.0:
				_setup_state["phase"] = 2
				return false
			if not _setup_state.has("walkable"):
				_setup_state["walkable"] = \
					_terrain.walkable_begin(2.0)
			var walkable: Dictionary = _setup_state["walkable"]
			if not _terrain.walkable_step(walkable, 4):
				return false
			_setup_state.erase("walkable")
			if not bool(walkable["result"]):
				steep = maxf(1.0, steep - 0.15)
				_terrain.set_features(profile[2], profile[3],
					profile[4], steep)
				_setup_state["steep"] = steep
				return false
			_setup_state["phase"] = 2
			return false
		2:
			var act_seed := _build_seed
			_spawns.clear()
			var spawn_count := _rival_roster().size() + 1
			for i in spawn_count:
				var angle := TAU * float(i) / float(spawn_count)
				var at := Vector2(cos(angle), sin(angle)) \
					* SPAWN_RING_RADIUS
				_spawns.append(at)
				_terrain.add_pad(at, 4.0, 6.0)
			var spawns := _spawns
			_terrain.add_pad(Vector2.ZERO, 6.0, 7.0)
			for i in 6:
				var sangle := TAU * float(i) / 6.0 + 0.4
				_terrain.add_pad(
					Vector2(cos(sangle), sin(sangle)) * 24.0,
					7.0, 8.0)
			# Landmarks: three seeded kinds between ring and
			# spawn, flattened pads so structures sit level.
			# Act 5 is the Nemesis arena; no landmarks, no
			# lore, clean duel ground.
			_landmarks = WorldLandmarks.landmarks(act_seed, act) \
				if act < 4 else []
			_lore_display.reset(_landmarks)
			_lore_toast_text = ""
			for row in _landmarks:
				var at: Vector2 = row["position"]
				_terrain.add_pad(at, 6.0, 7.0)
			# Worn paths: shrine spokes to structures and
			# spawns, baked into terrain vertex colours.
			# Navigation aid, zero meshes.
			var path_color: Color = {
				"meadow": Color(0.5, 0.42, 0.3),
				"forest": Color(0.42, 0.34, 0.24),
				"desert": Color(0.68, 0.52, 0.34),
				"snow": Color(0.62, 0.68, 0.78)}.get(_biome,
					Color(0.5, 0.42, 0.3))
			for i in 6:
				var sangle2 := TAU * float(i) / 6.0 + 0.4
				_terrain.add_path(Vector2.ZERO,
					Vector2(cos(sangle2), sin(sangle2)) * 24.0,
					1.9, path_color)
			for at in spawns:
				_terrain.add_path(Vector2.ZERO, at, 1.5, path_color)
			Textures.warm_async(["grass", "dirt", "sand", "snow",
				"stone", "cobble", "bark", "leaf", "cloth", "metal"])
			_setup_state["phase"] = 3
			return false
		3:
			var info: Dictionary = _build_info
			if _defer_terrain_mesh:
				_terrain.build_begin(_world, _ground_material(
					str(info["scaffold_biome"])))
			else:
				_terrain.build(_world, _ground_material(
					str(info["scaffold_biome"])))
			_build_shrine()
			_setup_state["phase"] = 4
			return false
		_:
			_build_edge_smoke()
			_setup_state = {}
			return true

## Edge smoke: rising streams past the rim, shared
## toolkit with the farm (addons/edge_smoke). Parented
## to _world so act cleanup frees them with terrain;
## rebuilt every act, never duplicated.
func _build_edge_smoke() -> void:
	_edge_smoke = EdgeSmoke.build(_world, MAP_SIZE * 0.5,
		EDGE_SMOKE_AMOUNT, EDGE_SMOKE_RANGE)

func _build_act_part(part: int) -> void:
	var info: Dictionary = _build_info
	var act_seed := _build_seed
	match part:
		1: # structures (chunked in transition; synchronous
			# here drives the same steps to completion, nav
			# grid included as the final structures phase)
			_build_structures(act_seed, str(info["scaffold_biome"]))
		2: # resources (chunked in transition; synchronous
			# here drives the same steps to completion)
			_scatter(act_seed)
		5: # spires + ground overlay (chunked in transition)
			_spires(act_seed)
		3: # actors (chunked in transition; synchronous
			# here drives the same steps to completion)
			while not _actors_step(act_seed):
				pass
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
	for body in _creatures:
		if is_instance_valid(body):
			# Deer/boar are the act's headline
			# animals (round eighty-seven): rival
			# silhouette parity at 72m, not the
			# 44m small-creature trim that hid
			# them past the fog line.
			_cull_range(body, 72.0 if body.kind in
				["stag", "fawn", "boar", "wolf"] else 44.0)
	# Rivals are people, never scenery (Micheal 2026-12-19:
	# Vex invisible most times). She is the fastest roamer
	# and spent most of a sampled act past the old flat
	# 44m actor cull, body, HP bar, and badge all gone.
	# Silhouette parts (no range yet) draw to 72m; the
	# actor-skin detail ranges (20m/32m) stay exactly as
	# authored, so distance cost is a handful of big
	# parts per rival, not the whole 100-mesh rig.
	for body in _rivals:
		if is_instance_valid(body):
			_cull_rival_silhouette(body)

const RIVAL_SILHOUETTE_RANGE := 72.0
func _cull_rival_silhouette(node: Node) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.extra_cull_margin = maxf(gi.extra_cull_margin, 1.5)
		# Cape/scarf/ribbon sheets are silhouette even if a
		# detail range rode in on them (Vex wings).
		if gi.visibility_range_end <= 0.0 \
				or str(node.name).begins_with("WindRibbon") \
				or str(node.name) in ["ScarfTail", "Cape"]:
			gi.visibility_range_end = RIVAL_SILHOUETTE_RANGE
			gi.visibility_range_end_margin = 8.0
	if node is Label3D:
		(node as Label3D).visibility_range_end = \
			RIVAL_SILHOUETTE_RANGE
	for child in node.get_children():
		_cull_rival_silhouette(child)

## CPU LOD on the 250ms bucket: far actors stop posing rigs and
## polling labels, brains think slower. Physics/combat unchanged.
func _lod_tick() -> void:
	if _player == null:
		return
	for body in _rivals + _creatures:
		if not is_instance_valid(body) \
				or bool(body.get_meta("arena_bystander", false)) \
				or not bool(body.get("alive")):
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
##
## Resumable state machine: one ring/landmark structure
## planned per step, Platform build one piece per step,
## proc scatter a slice of attempts per step, anchor shift
## a slice of nodes per step, one landmark marker per
## step, nav grid last. The seeded RNG lives in the state
## across ticks, so the transition budget changes pacing
## only: same picks, same pieces, same order as the
## synchronous build. _build_structures drives the steps
## to completion.
func _build_structures(act_seed: int, biome: String) -> void:
	_structures_state = {}
	while not _structures_step(act_seed, biome):
		pass

## Transition driver: steps until the build budget is
## spent, always at least one step so the queue cannot wedge.
func _structures_step_budgeted(act_seed: int,
		biome: String) -> bool:
	return TransitionToolkit.budgeted(
		Callable(self, "_structures_step").bind(act_seed, biome))

func _structures_step(act_seed: int, biome: String) -> bool:
	if _structures_state.is_empty():
		_structures_state = {"phase": 0, "index": 0}
	var index: int = int(_structures_state["index"])
	match int(_structures_state["phase"]):
		0: # prepare data + seeded RNG
			_structures.clear()
			var rng := RandomNumberGenerator.new()
			rng.seed = act_seed ^ 0x57A7
			_structures_state["rng"] = rng
			_structures_state["data"] = {"seed": act_seed,
				"size": MAP_SIZE, "ramps": [], "platforms": [],
				"cover": [], "walls": [], "clusters": [],
				"biome": biome,
				"biomes": {0: biome, 1: biome, 2: biome,
					3: biome},
				"placed_kinds": [], "no_ground": true}
			Platform.set_quality(_texture_quality)
			_structure_anchors.clear()
			_structures_state["phase"] = 1
			_structures_state["index"] = 0
			return false
		1: # ring structures, one planned per step
			if index >= 6:
				# Ring kinds are _structures (six, pinned);
				# landmarks join the same Platform data so
				# scatter clears their pieces and the anchor
				# height shift seats them, but stay their own
				# list. Row scale drives the ground ring +
				# minimap diamond, not the footprint: scaling
				# whole structures 2x would eat the
				# spawn/structure clearance the placement pin
				# proves.
				_structures = _structures_state["data"][
					"placed_kinds"].duplicate()
				_structures_state["phase"] = 2
				_structures_state["index"] = 0
				return false
			var rng: RandomNumberGenerator = \
				_structures_state["rng"]
			var data: Dictionary = _structures_state["data"]
			var angle := TAU * float(index) / 6.0 + 0.4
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
			_structures_state["index"] = index + 1
			return false
		2: # landmarks, one planned per step
			if index >= _landmarks.size():
				_structures_state["build_state"] = \
					Platform.build_begin(_world,
						_structures_state["data"], _terrain)
				_structures_state["phase"] = 3
				_structures_state["index"] = 0
				return false
			var row: Dictionary = _landmarks[index]
			var at: Vector2 = row["position"]
			_structure_anchors.append(at)
			Platform.structure(str(row["kind"]),
				_structures_state["rng"],
				_structures_state["data"], at,
				float(row["angle"]) + PI)
			_structures_state["index"] = index + 1
			return false
		3: # Platform build, one piece per step
			if not Platform.build_step(
					_structures_state["build_state"]):
				return false
			_structures_state["built"] = \
				_structures_state["build_state"]["built"]
			_structures_state["phase"] = 4
			_structures_state["index"] = 0
			return false
		4: # proc scatter, a slice of attempts per step
			# no_ground makes Platform.build return before its
			# scatter pass, so run the biome scatter here:
			# tufts/stones/flowers rooted at sampled terrain
			# height, clear of structures. Anchor shift below
			# must never touch this root.
			if not _structures_state.has("scatter_state"):
				var scatter_root := Node3D.new()
				scatter_root.name = "ProcScatter"
				var stale_scatter := \
					_world.get_node_or_null("ProcScatter")
				if stale_scatter:
					# Queue-freed sibling would mangle the
					# new root's name.
					_world.remove_child(stale_scatter)
					stale_scatter.free()
				_world.add_child(scatter_root)
				_structures_state["scatter_state"] = \
					Platform._scatter_begin(scatter_root,
						_structures_state["data"], _terrain)
				return false
			if not Platform._scatter_step(
					_structures_state["scatter_state"], 16):
				return false
			# Flatten built nodes in the exact key/node order
			# the one-shot anchor shift walked them.
			var shift: Array = []
			var built: Dictionary = _structures_state["built"]
			for key in built:
				for node in built[key]:
					shift.append([key, node])
			_structures_state["shift"] = shift
			_structures_state["phase"] = 5
			_structures_state["index"] = 0
			return false
		5: # anchor height shift, a slice of nodes per step
			var shift: Array = _structures_state["shift"]
			var stop := mini(index + 24, shift.size())
			while index < stop:
				var key: String = shift[index][0]
				var node: Variant = shift[index][1]
				index += 1
				if key in ["ground"]:
					node.queue_free()
				elif key in ["scatter"]:
					# Scatter roots at sampled terrain height
					# already; the anchor shift would
					# float/sink the whole scatter sheet by
					# one pad's height. Leave it.
					pass
				elif node is Node3D:
					var anchor: Vector2 = _structure_anchors[0]
					var best := 1e9
					for a in _structure_anchors:
						var d := Vector2(node.position.x,
							node.position.z).distance_to(a)
						if d < best:
							best = d
							anchor = a
					node.position.y += _terrain.height_at(
						anchor.x, anchor.y) - 0.15
			_structures_state["index"] = index
			if index < shift.size():
				return false
			_structures_state["phase"] = 6
			_structures_state["index"] = 0
			return false
		6: # landmark markers, one per step
			if index >= _landmarks.size():
				_structures_state["phase"] = 7
				_structures_state["index"] = 0
				return false
			_build_landmark_marker(index)
			_structures_state["index"] = index + 1
			return false
		7: # hidden loot chests in rooms / on tops
			_spawn_loot_chests(act_seed)
			_structures_state["phase"] = 8
			return false
		_: # nav grid last, structures are its obstacles
			_nav_grid = preload(
				"res://addons/nav/nav_grid.gd").new()
			_nav_grid.bounds = Rect2(-57, -57, 114, 114)
			_nav_grid.cell = 2.0
			_nav_grid.height_func = _terrain.height_at
			_nav_grid.slope_func = _terrain.slope_at
			# Slopes traversable (Micheal 2026-12-19):
			# Act 2 terrain reaches grade 2.73 (69.9
			# degrees), past the old 65 degree floor
			# limit, so edges blocked normal walking.
			# Bodies now walk 75 degrees and nav routes
			# over the same country; walls stay walls.
			_nav_grid.max_slope = 2.8
			_structures_state = {}
			return true

func _build_landmark_marker(i: int) -> void:
	var row: Dictionary = _landmarks[i]
	var at: Vector2 = row["position"]
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	var radius := 3.4 * float(row["scale"])
	torus.inner_radius = radius - 0.18
	torus.outer_radius = radius
	ring.mesh = torus
	ring.position = _terrain.ground_position(at.x, at.y, 0.25)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.95, 0.85, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.9, 0.8)
	mat.emission_energy_multiplier = 0.7
	ring.material_override = mat
	ring.name = "LandmarkMarker%d" % i
	_world.add_child(ring)
	# Floating gem over the roofline: the ground ring alone
	# hides under big footprints (treehouse shot proof).
	var gem := MeshInstance3D.new()
	var prism := PrismMesh.new()
	var gem_size := 0.55 * float(row["scale"])
	prism.size = Vector3(gem_size, gem_size * 1.8, gem_size)
	gem.mesh = prism
	gem.position = _terrain.ground_position(
		at.x, at.y, 5.2 * float(row["scale"]))
	gem.rotation_degrees = Vector3(0, 45, 180)
	gem.material_override = mat
	gem.name = "LandmarkGem%d" % i
	_world.add_child(gem)

## Lore toast on approach: show inside 6m once per act per
## landmark, hide past 9m. Hide only clears the toast if it
## still shows that lore; a newer toast is never erased.
func _tick_landmark_lore() -> void:
	if _landmarks.is_empty() or not _started or _run_over \
			or not _revealed or _transition_stage >= 0:
		return
	var result: Dictionary = _lore_display.update(
		Vector2(_player.global_position.x, _player.global_position.z))
	if str(result["action"]) == "show":
		_lore_toast_text = str(result["text"])
		_show_toast(_lore_toast_text)
		_toast_left = 4.0
	elif str(result["action"]) == "hide" and _toast == _lore_toast_text:
		_toast = ""
		_toast_left = 0.0
		_lore_toast_text = ""

## Candidate spots from built structure pieces: tops are
## platform pieces big enough to stand on (deck roofs,
## towers, bridges, stairs tops), rooms are structure
## anchors with walls around them. One spot per anchor:
## the highest standable top, else the room floor.
func _loot_chest_spots() -> Array:
	var spots: Array = []
	var platforms: Array = []
	for child in _world.get_children():
		if str(child.name) == "ProcPlatform" and child is Node3D:
			platforms.append(child)
	for anchor in _structure_anchors:
		var best: Node3D = null
		var best_top := -INF
		for plat in platforms:
			var flat := Vector2(plat.global_position.x,
				plat.global_position.z)
			if flat.distance_to(anchor) > 9.0:
				continue
			var mesh := plat.get_child(0) as MeshInstance3D
			if mesh == null or not (mesh.mesh is BoxMesh):
				continue
			var size: Vector3 = (mesh.mesh as BoxMesh).size
			if size.x < 3.0 or size.z < 2.4:
				continue
			var top: float = plat.global_position.y + size.y * 0.5
			if top > best_top:
				best_top = top
				best = plat
		if best != null and best_top > _terrain.height_at(
				anchor.x, anchor.y) + 1.2:
			spots.append({"at": Vector3(best.global_position.x,
				best_top, best.global_position.z),
				"kind": "top"})
		else:
			spots.append({"at": _terrain.ground_position(
				anchor.x, anchor.y, 0.0), "kind": "room"})
	return spots

func _spawn_loot_chests(act_seed: int) -> void:
	_loot_chests.clear()
	if not ActGating.chests_allowed(act):
		return # Act 1 no chests; arena stays clean duel ground.
	var rng := RandomNumberGenerator.new()
	rng.seed = act_seed ^ 0x1007C4E57
	var spots := _loot_chest_spots()
	var count := LootChestAdapter.roll_count(
		MatchLoops.chest_chance(act, _meta.difficulty),
		spots.size(), rng)
	for spot in LootChestToolkit.pick_spots(spots, count, rng):
		var parts := LootChestToolkit.build_chest()
		var root: Node3D = parts["root"]
		root.position = spot["at"]
		root.rotation.y = rng.randf_range(0.0, TAU)
		_world.add_child(root)
		_loot_chests.append({"parts": parts,
			"state": LootChestToolkit.new_state(),
			"kind": str(spot["kind"]), "paid": false})

func _tick_loot_chests(delta: float) -> void:
	if _loot_chests.is_empty() or not _started \
			or not _revealed or _run_over:
		_chest_interrupt = false
		return
	for chest in _loot_chests:
		var parts: Dictionary = chest["parts"]
		var root: Node3D = parts["root"]
		if not is_instance_valid(root):
			continue
		var state: Dictionary = chest["state"]
		var dist := root.global_position.distance_to(
			_player.global_position)
		var result := LootChestToolkit.channel_tick(
			state, delta, dist, _chest_interrupt)
		LootChestAdapter.paint_channel(parts,
			float(state["progress"]), bool(state["opened"]))
		if result == "channeling" \
				and float(state["progress"]) <= delta \
					/ LootChestToolkit.DEFAULT_CHANNEL_SECONDS + 0.001:
			_show_toast("Unlocking... hold the ground.")
		if result == "opened" and not bool(chest["paid"]):
			chest["paid"] = true
			_pay_loot_chest(root.global_position)
	_chest_interrupt = false

## Payout: gold, shards, jewels instant-banked; tiny
## mithril and supplies to the bag; chance events for a
## new/rerolled relic and an armor adornment. No menu.
func _pay_loot_chest(at: Vector3) -> void:
	var loot := LootChestAdapter.roll_loot(act, _rng)
	var chest_gold := _earn_gold_class(int(loot["gold"]))
	var chest_shards := _earn_shards(
		int(loot["shards"]), "chest")
	_earn_premium_class(int(loot["jewels"]))
	_bag.add(_items["mithril"], int(loot["mithril"]))
	_bag.add(_items["bandage"], int(loot["bandage"]))
	_bag.add(_items["cooked_meat"], int(loot["cooked_meat"]))
	_burst(at + Vector3(0, 1.0, 0), Color(0.72, 0.35, 1.0), 28, 6.0)
	_ring(at + Vector3(0, 0.3, 0), Color(0.95, 0.72, 0.2), 2.2)
	if _sound:
		_sound.play("pickup")
	_popup(at + Vector3(0, 2.0, 0), "+%d gold" % chest_gold,
		Color(1.0, 0.85, 0.3))
	var lines := ["Chest: +%d gold, +%d shards, +%d jewels, +%d mithril" % [
		chest_gold, chest_shards,
		int(loot["jewels"]), int(loot["mithril"])]]
	if bool(loot["relic_event"]):
		lines.append(_chest_relic_event())
	if bool(loot["adorn_event"]):
		lines.append(_chest_adorn_event())
	_show_toast(" ".join(lines))

## Relic chance: under cap a new relic joins the
## run. The chest has no authority over the player
## kit (Micheal 2026-12-22, urgent): no random
## rerolls, never removes or replaces a relic, and
## never grants one already owned in the bag.
## At cap or duplicate, the event pays jewels.
func _chest_relic_event() -> String:
	if _run_relics.size() >= _meta.relic_cap():
		_earn_premium_class(2)
		return "+2 jewels (relic kit full)."
	var owned: Array = _meta.relics_for_class(_class_id)
	for option in _draw_relic_options():
		if option.id in owned or option.id in _run_relics:
			continue
		if _grant_relic(option):
			return "Relic: %s." % option.title
	_earn_premium_class(2)
	return "+2 jewels (no new relic)."

## Armor adornment chance: permanent jewel-setting for
## this class's armor, +1 flat armor while worn (or
## inherent). Already adorned converts to jewels so the
## roll never pays nothing.
func _chest_adorn_event() -> String:
	if _class_id in _meta.adorned_armor:
		_earn_premium_class(3)
		return "+3 jewels (armor already adorned)."
	_meta.adorned_armor.append(_class_id)
	_meta.save_meta()
	_apply_armor_stats()
	return "Armor adorned: +1 armor, permanent."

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
		# Brazier flame layered teardrop, red core
		# center (Micheal 2026-12-20, fire not lava).
		for spec in [[0.26, 0.65, 1.45, Color(1.0, 0.42, 0.06), 2.2],
				[0.16, 0.48, 1.40, Color(1.0, 0.82, 0.28), 2.8],
				[0.09, 0.32, 1.34, Color(0.92, 0.12, 0.04), 3.2]]:
			var flame := MeshInstance3D.new()
			var fcone := CylinderMesh.new()
			fcone.top_radius = 0.02
			fcone.bottom_radius = float(spec[0])
			fcone.height = float(spec[1])
			flame.mesh = fcone
			flame.position = _terrain.ground_position(
				side * 2.6, 2.6, float(spec[2]))
			var fmat := StandardMaterial3D.new()
			fmat.albedo_color = spec[3]
			fmat.emission_enabled = true
			fmat.emission = spec[3]
			fmat.emission_energy_multiplier = float(spec[4])
			fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flame.material_override = fmat
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flame.name = "BrazierFlame"
			_world.add_child(flame)

## Actors as a resumable state machine: creatures one per
## step, player placement, rivals created/placed one per
## step, champion, phase. Order and every seeded choice
## match the synchronous build_act part 3 exactly; the
## transition budget changes pacing only.
func _actors_step_budgeted(act_seed: int) -> bool:
	return TransitionToolkit.budgeted(
		Callable(self, "_actors_step").bind(act_seed))

func _actors_step(act_seed: int) -> bool:
	if _actors_state.is_empty():
		_actors_state = {"phase": 0}
	match int(_actors_state["phase"]):
		0: # creatures, one spawned per step
			if not _creatures_step(act_seed):
				return false
			_actors_state["phase"] = 1
			return false
		1: # player on spawn pad zero, camera facing out
			_player.global_position = _terrain.ground_position(
				_spawns[0].x, _spawns[0].y, 0.2)
			_player.velocity = Vector3.ZERO
			_cam_yaw = atan2(_spawns[0].x, _spawns[0].y)
			_actors_state["phase"] = 2
			return false
		2: # rivals, one created/placed per step
			if not _rivals_step(_spawns):
				return false
			_actors_state["phase"] = 3
			return false
		_:
			_update_phase(true)
			_actors_state = {}
			return true

## Rival placement as a resumable state machine: roster
## prepare, one body created per step (cached bodies skip
## creation whole), one rival placed per step, champion
## last. _place_rivals drives the steps to completion.
func _place_rivals(spawns: Array[Vector2]) -> void:
	_rivals_state = {}
	while not _rivals_step(spawns):
		pass

func _rivals_step(spawns: Array[Vector2]) -> bool:
	if _rivals_state.is_empty():
		_rivals_state = {"phase": 0, "index": 0}
	var index: int = int(_rivals_state["index"])
	match int(_rivals_state["phase"]):
		0: # roster + stale-body check
			var roster := _rival_roster()
			_rivals_state["roster"] = roster
			# Bodies are cached across acts, but the roster
			# is the difficulty: a size or archetype mismatch
			# means the tier changed since these bodies were
			# built, rebuild them.
			var body_archetypes: Array = []
			for rival in _rivals:
				body_archetypes.append(
					str(rival.get_meta("archetype", "")))
			var stale := RivalGlueToolkit.roster_stale(
				body_archetypes, roster)
			if stale:
				for rival in _rivals:
					if is_instance_valid(rival):
						if rival.get_parent() != null:
							rival.get_parent().remove_child(rival)
						rival.queue_free()
				_rivals.clear()
				_rival_relics = _fresh_rival_relics()
			_rivals_state["creating"] = _rivals.is_empty()
			_rivals_state["phase"] = 1
			_rivals_state["index"] = 0
			return false
		1: # create bodies, one per step (cached: none)
			var roster: Array = _rivals_state["roster"]
			if not bool(_rivals_state["creating"]) \
					or index >= roster.size():
				if _rival_relics.size() != roster.size():
					_rival_relics = _fresh_rival_relics()
				_rivals_state["phase"] = 2
				_rivals_state["index"] = 0
				return false
			var entry: Dictionary = roster[index]
			var rival: Node3D = Rival.new()
			rival.name = "Rival%d" % (index + 1)
			# Endless rivals: random creator skins per
			# loop, no visual cue/marker (Micheal).
			rival.setup(str(entry["name"]),
				RivalGlueToolkit.body_color(index),
				str(entry["archetype"]),
				index + (1000 + _endless_loop * 97
					+ int(_meta.world_seed) % 89) if _endless else index)
			# Inherent starting weapons, player parity:
			# Artemis stone dagger in hand, Hyperion iron
			# chakram.
			var start_weapon := RivalGlueToolkit.start_weapon(
				str(entry["archetype"]))
			if start_weapon != "":
				rival.abilities.weapons.clear()
				rival.abilities.weapons.append(load(
					"res://data/weapons/%s.tres" % start_weapon))
				rival.attacker.weapon = \
					rival.abilities.weapons[0]
			rival.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(rival)
			rival.health_node.died.connect(
				_on_rival_died.bind(rival))
			rival.health_node.damaged.connect(
				_on_body_damaged.bind(rival))
			rival.health_node.hit_attempted.connect(
				_provoke_neutral.bind(rival))
			rival.dashed.connect(_on_rival_dashed.bind(rival))
			_rivals.append(rival)
			_rivals_state["index"] = index + 1
			return false
		2: # place rivals, one per step
			var roster: Array = _rivals_state["roster"]
			if index >= _rivals.size():
				_rivals_state["phase"] = 3
				_rivals_state["index"] = 0
				return false
			var i := index
			if int(_rivals[i].get_meta("level_run", -1)) \
					!= _run_serial:
				_rivals[i].set_meta("level_run", _run_serial)
				_rivals[i].set_meta("level", _start_level())
				_rivals[i].set_meta("xp", 0.0)
			_wire_brain(_rivals[i])
			_apply_rival_mobility(_rivals[i],
				_rival_archetype(i),
				int(_rivals[i].get_meta("level", 1)))
			# Acts 2-4 and nemesis arena: tier 1 once
			# per act; Nightmare/Endless tier 2 stacks.
			if act >= 1:
				var cache_key := "%d:%d:%d" % [_run_serial,
					_endless_loop, act]
				if str(_rivals[i].get_meta(
						"supply_cache_act", "")) != cache_key:
					_rivals[i].set_meta("supply_cache_act",
						cache_key)
					_grant_supply_cache(_rivals[i].bag,
						_meta.difficulty >= 3
						or _endless)
			var at := spawns[i + 1]
			_unpark_rival(_rivals[i])
			_rivals[i].respawn(_terrain.ground_position(
				at.x, at.y, 0.1))
			_rivals[i].scale = Vector3.ONE
			# Arena marks never carry across acts or runs:
			# team and identity reset here, _face_nemesis
			# re-marks the duel.
			_rivals[i].health_node.team = TeamSynergy.rival_team(
				str(_meta.rival_state.get(
					str(roster[i]["name"]), {}).get(
					"disposition", "enemy")),
				str(roster[i]["name"]))
			_rivals[i].set_meta("nemesis_body", false)
			_rivals[i].set_meta("endless_nemesis", false)
			if _rivals[i].has_meta("endless_base_relics"):
				_rivals[i].remove_meta("endless_base_relics")
			_rivals[i].set_meta("nemesis_ally", false)
			_rivals[i].set_meta("arena_bystander", false)
			_rivals[i].set_meta("apex_champion", false)
			if true: # no Apex Champion: Act 4 rivals are rivals
				_rivals[i].rival_name = str(roster[i]["name"])
				_rivals[i].max_health = float(roster[i]["hp"]) \
					* Meta.enemy_hp_mult(_meta.difficulty)
				_rivals[i].health = _rivals[i].max_health
				_apply_rival_relics(i, float(roster[i]["hp"]))
				_rivals[i].refresh_label()
			_rivals_state["index"] = index + 1
			return false
		_: # Act 4 progression is the gambit, no champion
			_rivals_state = {}
			return true

func _relics_by_id() -> Dictionary:
	if _relics_by_id_source != _relics:
		_relics_by_id_source = _relics.duplicate()
		_relics_by_id_cache.clear()
		for relic in _relics:
			_relics_by_id_cache[relic.id] = relic
	return _relics_by_id_cache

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
	# Rival auto-level parity: same table, same totals, folded
	# into HP/damage/speed/crit so a level 5 rival is not a
	# level 1 body with a badge. The stat block math lives in
	# the rival glue toolkit; applying it to the body is here.
	var arch := _rival_archetype(i)
	var rlevel := int(rival.get_meta("level", 1))
	var auto := AutoLevels.totals(arch, rlevel)
	var totals := RivalGlueToolkit.merged_totals(
		RelicSynergy.effect_totals(_relics_by_id(), owned),
		auto, rlevel)
	# Tier 3/4 armor affix parity (round 55): same
	# effect keys as relic affixes, folded once here.
	var armor_affix: Dictionary = rival.get_meta(
		"armor_affix", {})
	var armor_totals := GearAffixes.effect_totals([armor_affix])
	for stat in armor_totals:
		totals[stat] = float(totals.get(stat, 0.0)) \
			+ float(armor_totals[stat])
	var endless := RivalGlueToolkit.endless_mult(
		_endless_loop if _endless else 0)
	var nemesis_hp := EndlessMode.NEMESIS_HP_MULT \
		if bool(rival.get_meta("endless_nemesis", false)) \
		else 1.0
	var nemesis_dmg := EndlessMode.NEMESIS_DAMAGE_MULT \
		if bool(rival.get_meta("endless_nemesis", false)) \
		else 1.0
	var block := RivalGlueToolkit.stat_block(base_hp,
		Meta.enemy_hp_mult(_meta.difficulty)
			* float(endless["hp"]) * nemesis_hp,
		Meta.enemy_damage_mult(_meta.difficulty)
			* float(endless["damage"]) * nemesis_dmg,
		totals, auto,
		float(CritTable.row("rival", arch, str(rival.attacker.weapon.title) if rival.attacker and rival.attacker.weapon else "")["chance"]),
		RelicSynergy.brain_bias(owned))
	var frac := 1.0
	if rival.health_node.max_health > 0.0:
		frac = clampf(rival.health_node.health
			/ rival.health_node.max_health, 0.0, 1.0)
	rival.health_node.max_health = float(block["max_health"])
	rival.health_node.recap_shield()
	rival.health_node.health = rival.health_node.max_health * frac
	rival.attacker.damage_scale = float(block["damage_scale"])
	rival.set_meta("base_damage_scale", float(block["damage_scale"]))
	rival.speed_scale = float(block["speed_scale"])
	rival.set_meta("relic_move_speed",
		float(block["relic_move_speed"]))
	rival.set_meta("auto_move_speed",
		float(block["auto_move_speed"]))
	if rival.abilities:
		rival.abilities.crit_chance = float(block["crit_chance"])
		# Class base captured once, relic bonus folded over
		# it every apply, so reapplying never stacks.
		if not rival.has_meta("base_projectile_speed"):
			rival.set_meta("base_projectile_speed",
				float(rival.abilities.projectile_speed_scale))
			rival.set_meta("base_back_attack_bonus",
				float(rival.abilities.back_attack_bonus))
		rival.abilities.crit_mult = float(
			CritTable.row("rival", arch)["mult"]) \
			+ float(block["crit_mult_bonus"])
		rival.abilities.projectile_speed_scale = float(
			rival.get_meta("base_projectile_speed", 1.0)) \
			* float(block["projectile_speed_mult"])
		rival.abilities.dash_chance = float(block["dash_chance"])
		# Assign, never OR: reapply after relic loss
		# clears the crouch flag (round twenty-eight).
		rival.abilities.ambush = bool(
			block.get("ambush", false))
		rival.abilities.back_attack_bonus = float(
			rival.get_meta("base_back_attack_bonus", 0.0)) \
			+ float(block["back_attack_bonus"]) \
			+ float(block.get("deadeye_back", 0.0)) \
			+ (1.0 if arch == "climber" else 1.5 if arch == "phantom" else 0.0)
	# Dodge parity: same inherent + Elusive fold and
	# 45% cap as the player; rivals had zero dodge.
	rival.health_node.dodge_chance = clampf(
		(0.30 if arch == "phantom" else 0.25 if arch == "climber" else 0.0)
		+ float(block.get("elusive_bonus", 0.0)),
		0.0, 0.45 if arch in ["climber", "phantom"] else 0.60)
	rival.health_node.back_damage_mult = 0.5 if arch == "climber" else 1.0
	rival.health_node.back_reflect = AutoLevels.effect(
		arch, rlevel, "back_reflect") > 0.0
	if rival.attacker:
		rival.attacker.secondary_damage_scale = float(
			block.get("secondary_damage_scale", 1.0))
	rival.set_meta("lifesteal_bonus",
		float(block.get("lifesteal_bonus", 0.0)))
	rival.dash_cooldown_scale = float(block["dash_cooldown_scale"])
	# Bulwark refill 10s both sides (DETAIL); rival
	# Atlas sat on the Health default 15.
	rival.health_node.shield_refill_delay = \
		10.0 if arch == "shield" else \
		0.0 if arch == "mage" else 15.0
	# Bubble pools each to their own (round
	# eighty-one): class bubble and relic/gear
	# static shield are separate pools with
	# separate refill rules. Merlin latent used
	# to overwrite relic shield entirely.
	var auto_shield := AutoLevels.effect(
		arch, rlevel, "shield")
	rival.health_node.set_inherent_bubble(
		"latent", float(block["max_health"]) * 0.20
		if arch == "mage" else 0.0, 0.0)
	rival.health_node.set_inherent_bubble(
		"bulwark", auto_shield
		if arch == "shield" else 0.0, 10.0)
	rival.health_node.set_inherent_bubble(
		"static", maxf(float(block["shield"])
			- auto_shield, 0.0), 15.0)
	# Worn armor parity (round twelve): rivals craft
	# their armor line out of their own bag through
	# the armor toolkit, worn replaces base only when
	# higher, passive rides both sides, same formula
	# as the player. Blast follows the worn tier.
	rival.set_meta("passive_armor",
		float(block.get("armor", 0.0)))
	rival.health_node.armor = ArmorToolkit.effective_armor(
		arch, float(block.get("armor", 0.0)),
		str(rival.get_meta("armor_id", "")))
	rival.health_node.blast_frac = ArmorToolkit.blast_frac(
		arch, str(rival.get_meta("armor_id", "")),
		AutoLevels.effect(arch,
			int(rival.get_meta("level", 1)),
			"blast_resist"))
	rival.brain.dash_bonus = float(block["dash_bonus"])
	rival.brain.kite_scale = float(block["kite_scale"])

## Rival relic procs: rivals draft real relics, so the
## relics fire on rival bodies at player-parity numbers.
## Plans and dispatch live in the rival_relic_procs
## toolkit; main passes its world in as hooks and keeps
## thin dispatch only. Foes come from _foe_candidates,
## so disposition still gates hunting the player and a
## nemesis ally's procs work for the player side.
func _rival_proc_hooks() -> Dictionary:
	if not _rival_hooks_cache.is_empty():
		return _rival_hooks_cache
	_rival_hooks_cache = {
		"foe_candidates": Callable(self, "_foe_candidates"),
		"disposition": func(rival: Node3D) -> String:
			return str(_rival_entry(rival.rival_name).get(
				"disposition", "enemy")),
		"add_zone": func(zone: Dictionary) -> void:
			_class_zones.append(zone),
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
		"stealthed": Callable(self, "_body_stealthed"),
		"burst": Callable(self, "_burst"),
		"ring": Callable(self, "_ring"),
		"arc": Callable(self, "_beam_cylinder"),
		"make_blade": Callable(self, "_make_spectral_blade"),
		"parent": self,
		"orbit_speed": BLADE_ORBIT_SPEED,
		"orbit_radius": BLADE_ORBIT_RADIUS,
		"orbit_height": BLADE_ORBIT_HEIGHT,
		"ground": func(dest: Vector3) -> Vector3:
			return _terrain.ground_position(dest.x, dest.z, 0.5) \
				if _terrain else dest,
		"spawn_summon": Callable(self, "_spawn_summon"),
		"structure_anchors": func() -> Array:
			return _structure_anchors,
	}
	return _rival_hooks_cache

func _rival_owned(rival: Node3D) -> Array:
	return RivalRelicProcs.owned_for(_rivals, _rival_relics, rival)

## Live relic effect total for one rival (round
## twenty-eight): bandage/hearth heal_mult penalties
## (Blood Pact, Vampiric Swarm) were dead rival-side
## because the folds read auto levels only.
func _rival_relic_effect(rival: Node3D,
		key: String) -> float:
	return float(RelicSynergy.effect_totals(
		_relics_by_id(), _rival_owned(rival)).get(
		key, 0.0))

func _tick_rival_relic_procs(delta: float) -> void:
	RivalRelicProcs.tick_all(_rivals, _rival_relics, delta,
		_rival_proc_hooks())

func _on_rival_dashed(rival: Node3D) -> void:
	RivalRelicProcs.on_dashed(rival, _rival_owned(rival),
		_started, _run_over, _rival_proc_hooks())

func _rival_relic_hit_procs(rival: Node3D, body: Node3D,
		amount: float, hit: Dictionary) -> void:
	RivalRelicProcs.hit_procs(rival, _rival_owned(rival), body,
		amount, hit, _rival_proc_hooks())

func _rival_relic_kill(killer: Node3D, at: Vector3,
		victim_person: bool = false) -> void:
	RivalRelicProcs.kill(killer, at, _rivals, _rival_relics,
		_rival_proc_hooks(), victim_person)

## Player autos/orbitals: timed relic autos, Stormcaller
## Crown, Orbiting Blade Storm plus companion familiar,
## and the Fan of Knives auto. Dispatch lives in the
## player_autos_toolkit addon; main passes its world in
## as cached state/hooks and keeps thin dispatch only.
func _player_autos_hooks() -> Dictionary:
	if not _player_autos_hooks_cache.is_empty():
		return _player_autos_hooks_cache
	_player_autos_hooks_cache = {
		"effect": Callable(self, "_effect"),
		"behavior": Callable(self, "_relic_behavior"),
		"foe_candidates": Callable(self, "_foe_candidates"),
		"disposition": func(rival: Node3D) -> String:
			return str(_rival_entry(rival.rival_name).get(
				"disposition", "enemy")),
		"provoked": func(rival: Node3D) -> bool:
			return elapsed < float(rival.get_meta(
				"neutral_provoked_until", -1.0)),
		"stealthed": Callable(self, "_player_stealthed"),
		"set_suppress_relic_vfx": Callable(self,
			"_set_suppress_relic_vfx"),
		"burst": Callable(self, "_burst"),
		"ring": Callable(self, "_ring"),
		"make_blade": Callable(self, "_make_spectral_blade"),
		"make_familiar": Callable(self,
			"_make_companion_familiar"),
		"parent": self,
		"orbit_speed": BLADE_ORBIT_SPEED,
		"orbit_radius": BLADE_ORBIT_RADIUS,
		"orbit_height": BLADE_ORBIT_HEIGHT,
		"ground_height": func(x: float,
				z: float) -> float:
			return _terrain.height_at(x, z) \
				if _terrain else 0.0,
		"heal_player": Callable(self, "_heal_player"),
		"structure_anchors": func() -> Array:
			return _structure_anchors,
		"play": Callable(self, "_play_autos_sound"),
		"play_at": Callable(self, "_play_autos_sound_at"),
	}
	return _player_autos_hooks_cache

func _set_suppress_relic_vfx(value: bool) -> void:
	_suppress_relic_vfx = value

func _play_autos_sound(name: String) -> void:
	if _sound:
		_sound.play(name)

func _play_autos_sound_at(name: String, at: Vector3) -> void:
	if _sound:
		_sound.play_at(name, at)

## Orby the companion (Micheal 2026-12-21 06:28
## EST correction): bought once, stays with the
## owner, not the class. Wheatley eye that follows
## the action, Sims-style reactive bubble with
## gibberish and punctuation, cooldown so no spam.
func _make_companion_familiar(
		kind_override: String = "") -> Node3D:
	var kind := Companions.valid_kind(
		kind_override if kind_override != "" \
		else _meta.companion_choice)
	if kind != "orby":
		var pet_sprite := _make_pet_sprite_familiar(kind)
		pet_sprite.set_meta("companion_kind", kind)
		return pet_sprite
	var root := Node3D.new()
	root.name = "Orby"
	root.set_meta("companion_kind", "orby")
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	orb.mesh = sphere
	orb.material_override = Textures.material(
		"metal", Color(0.92, 0.94, 0.96), 0.35)
	root.add_child(orb)
	var iris := MeshInstance3D.new()
	iris.name = "OrbyIris"
	var iris_mesh := SphereMesh.new()
	iris_mesh.radius = 0.11
	iris_mesh.height = 0.22
	iris.mesh = iris_mesh
	iris.material_override = Textures.material(
		"metal", Color(0.15, 0.55, 1.0), 0.2)
	iris.position = Vector3(0, 0, -0.16)
	root.add_child(iris)
	var pupil := MeshInstance3D.new()
	pupil.name = "OrbyPupil"
	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.05
	pupil_mesh.height = 0.10
	pupil.mesh = pupil_mesh
	pupil.material_override = Textures.material(
		"metal", Color(0.02, 0.02, 0.05), 0.1)
	pupil.position = Vector3(0, 0, -0.25)
	root.add_child(pupil)
	# Wheatley eyelids (Micheal 08:29): lids over the
	# iris, toolkit blinks them on a slow cycle.
	for lid_name in ["OrbyLidTop", "OrbyLidBottom"]:
		var lid := MeshInstance3D.new()
		lid.name = lid_name
		var lid_mesh := SphereMesh.new()
		lid_mesh.radius = 0.13
		lid_mesh.height = 0.26
		lid.mesh = lid_mesh
		lid.material_override = Textures.material(
			"metal", Color(0.55, 0.58, 0.62), 0.4)
		lid.scale = Vector3(1.15, 0.28, 0.55)
		lid.position = Vector3(0,
			0.13 if lid_name == "OrbyLidTop" else -0.13,
			-0.17)
		root.add_child(lid)
	var bubble := Label3D.new()
	bubble.name = "OrbyBubble"
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 72
	bubble.pixel_size = 0.006
	bubble.position = Vector3(0, 0.55, 0)
	bubble.modulate = Color(1.0, 0.98, 0.9)
	bubble.outline_size = 14
	bubble.visible = false
	root.add_child(bubble)
	return root

## Pip and Wisp bodies (Micheal 07:47-07:49):
## cute pet with ears, glowing sprite with wings.
## Neither deals damage; pet stuns, sprite mends.
func _make_pet_sprite_familiar(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Pip" if kind == "pet" else "Wisp"
	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.20 if kind == "pet" else 0.16
	sphere.height = sphere.radius * 2.0
	body.mesh = sphere
	body.material_override = Textures.material(
		"fur" if kind == "pet" else "glow",
		Color(0.95, 0.62, 0.35) if kind == "pet"
		else Color(0.55, 1.0, 0.65), 0.3)
	if kind == "sprite":
		# Translucent smokey Wisp (Micheal 08:26):
		# see-through body, smoke puffs trailing its
		# circle around you, death-walk wisp energy.
		var sm := StandardMaterial3D.new()
		sm.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color = Color(0.55, 1.0, 0.65,
			Companions.WISP_ALPHA)
		sm.emission_enabled = true
		sm.emission = Color(0.35, 0.9, 0.5)
		sm.emission_energy_multiplier = 0.8
		body.material_override = sm
		for i in 4:
			var puff := MeshInstance3D.new()
			puff.name = "WispSmoke"
			var pm := SphereMesh.new()
			pm.radius = 0.13 - float(i) * 0.02
			pm.height = pm.radius * 2.0
			puff.mesh = pm
			var pmat := StandardMaterial3D.new()
			pmat.transparency = \
				BaseMaterial3D.TRANSPARENCY_ALPHA
			pmat.albedo_color = Color(0.7, 0.95,
				0.8, 0.30 - float(i) * 0.06)
			puff.material_override = pmat
			puff.position = Vector3(
				sin(float(i) * 1.7) * 0.10,
				-0.14 - float(i) * 0.13,
				cos(float(i) * 1.7) * 0.10)
			root.add_child(puff)
	root.add_child(body)
	if kind == "pet":
		for side in [-1.0, 1.0]:
			var ear := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.07
			cone.height = 0.16
			ear.mesh = cone
			ear.material_override = body.material_override
			ear.position = Vector3(side * 0.11, 0.22, 0)
			ear.rotation.z = -side * 0.35
			root.add_child(ear)
		# Ground walker love (Micheal 08:24): four
		# stubby legs and a tail, Pip walks not hovers.
		var leg_i := 0
		for lx in [-0.11, 0.11]:
			for lz in [-0.11, 0.11]:
				var leg := MeshInstance3D.new()
				leg.name = "PipLeg"
				# Diagonal pairs swing together.
				leg.set_meta("phase",
					PI if leg_i in [1, 2] else 0.0)
				leg_i += 1
				var leg_mesh := CylinderMesh.new()
				leg_mesh.top_radius = 0.045
				leg_mesh.bottom_radius = 0.05
				leg_mesh.height = 0.18
				leg.mesh = leg_mesh
				leg.material_override = \
					body.material_override
				leg.position = Vector3(lx, -0.20, lz)
				root.add_child(leg)
		var tail := MeshInstance3D.new()
		tail.name = "PipTail"
		var tail_mesh := CylinderMesh.new()
		tail_mesh.top_radius = 0.02
		tail_mesh.bottom_radius = 0.045
		tail_mesh.height = 0.28
		tail.mesh = tail_mesh
		tail.material_override = body.material_override
		tail.position = Vector3(0, 0.10, 0.24)
		tail.rotation.x = 0.9
		root.add_child(tail)
	else:
		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(0.34, 0.18)
			wing.mesh = quad
			wing.material_override = Textures.material(
				"glow", Color(0.8, 1.0, 0.85, 0.7), 0.2)
			wing.position = Vector3(side * 0.22, 0.06, 0.05)
			wing.rotation = Vector3(0, side * 0.7,
				side * 0.5)
			root.add_child(wing)
	var bubble := Label3D.new()
	bubble.name = "OrbyBubble"
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 72
	bubble.pixel_size = 0.006
	bubble.position = Vector3(0, 0.55, 0)
	bubble.modulate = Color(1.0, 0.98, 0.9)
	bubble.outline_size = 14
	bubble.visible = false
	root.add_child(bubble)
	return root

## Synthesized companion voice (Micheal 07:49): note
## patterns only, no samples. Only Orby beep-boops,
## pet chirps/growls, sprite chimes.
func _play_companion_chirp(kind: String,
		event: String) -> void:
	for note in Companions.chirp(kind, event):
		_beep(float(note[0]), float(note[1]))
		await get_tree().create_timer(
			float(note[1]) * 0.9).timeout

## Orby talk (Micheal 2026-12-21 07:44 EST):
## substantially longer cooldown, big reactions
## only, routine gold/kill chatter cut.
const ORBY_TALK_COOLDOWN := 30.0

## Wisp mend (Micheal 07:49, reworked 10:45 EST):
## always mends, no 70% trigger, heal 5% max HP
## no overheal, bubble stacks to 20%
## max HP, CD 10, no damage ever.
func _tick_sprite_mend(kind: String) -> void:
	if kind != "sprite" or not _started or _run_over \
			or _endless_companion_down:
		return
	var now_s := GameClock.now()
	if float(get_meta("sprite_next", 0.0)) > now_s:
		return
	if _player_health.health <= 0.0:
		return
	set_meta("sprite_next", now_s + Companions.SPRITE_CD)
	var healed: float = _heal_player(_max_health
		* Companions.SPRITE_HEAL_FRAC)
	# Wisp pool is its own (round eighty-one):
	# cap counts Wisp bubble only, never Bulwark
	# or relic shield beside it. Each mend adds
	# one 10% stack toward the 20% cap (round
	# one hundred forty-five: top_up granted the
	# whole cap in one mend, so stacking never
	# read and Micheal could not tell it landed).
	var bubble_before: float = _player_health.bubble_pool(
		"wisp")
	_player_health.grant_bubble_capped(_max_health
		* Companions.SPRITE_BUBBLE_FRAC,
		_max_health
		* Companions.SPRITE_SHIELD_CAP_FRAC, "wisp")
	var bubble_gained: float = _player_health.bubble_pool(
		"wisp") - bubble_before
	_ring(_player.global_position + Vector3(0, 0.4, 0),
		Color(0.55, 1.0, 0.65), 1.6)
	# Number only, no words or icons: green is
	# health back, pale cyan is bubble stacked.
	# Nothing gained, no popup.
	if healed >= 0.5:
		_popup(_player.global_position
			+ Vector3(-0.7, 2.6, 0),
			"+%d" % int(round(healed)),
			Color(0.45, 1.0, 0.55))
	if bubble_gained >= 0.5:
		_popup(_player.global_position
			+ Vector3(0.7, 2.6, 0),
			"+%d" % int(round(bubble_gained)),
			Color(0.65, 0.95, 1.0))
	_play_companion_chirp("sprite", "act")

## Wheatley expression (Micheal 2026-12-22):
## lids, iris, pupil read the event; bubble pops.
## Shared player and rival Orby.
func _orby_express(orby: Node3D, event: String) -> void:
	var ex: Dictionary = Companions.expression(
		"orby", event)
	orby.set_meta("expr_event", event)
	orby.set_meta("expr_until",
		GameClock.now() + 1.2)
	var iris := orby.get_node_or_null(
		"OrbyIris") as Node3D
	if iris:
		var isc := float(ex.get("iris", 1.0))
		iris.scale = Vector3(isc, isc, 1.0)
	var pupil := orby.get_node_or_null(
		"OrbyPupil") as Node3D
	if pupil:
		var psc := float(ex.get("pupil", 1.0))
		pupil.scale = Vector3(psc, psc, 1.0)
	var bubble := orby.get_node_or_null(
		"OrbyBubble") as Label3D
	if bubble and bubble.visible:
		var bsc := float(ex.get("bubble", 1.0))
		bubble.scale = Vector3(bsc, bsc, bsc)

func _orby_lids(orby: Node3D, t: float) -> void:
	var blink := Companions.blink_amount(t)
	var lid_amt := blink
	if float(orby.get_meta("expr_until", 0.0)) \
			> GameClock.now():
		var ex: Dictionary = Companions.expression(
			"orby", str(orby.get_meta(
				"expr_event", "act")))
		lid_amt = clampf(blink
			+ float(ex.get("lid", 0.0)), -0.3, 1.0)
	for lid_name in ["OrbyLidTop", "OrbyLidBottom"]:
		var lid: Node3D = orby.get_node_or_null(lid_name)
		if lid:
			var sgn := 1.0 if lid_name \
				== "OrbyLidTop" else -1.0
			lid.position.y = sgn * lerpf(
				0.13, 0.035, clampf(lid_amt, 0.0, 1.0)) \
				+ sgn * maxf(-lid_amt, 0.0) * 0.05
			lid.scale.y = lerpf(0.28, 0.85,
				clampf(lid_amt, 0.0, 1.0))

## Smooth facing: slerp toward the look target,
## never the old instant look_at snap.
func _orby_face(orby: Node3D, look: Vector3,
		delta: float) -> void:
	if orby.global_position.distance_to(look) <= 0.5:
		return
	var want := orby.global_transform.looking_at(
		look, Vector3.UP)
	var cur := orby.global_transform
	var wq := want.basis.get_rotation_quaternion()
	var cq := cur.basis.get_rotation_quaternion()
	var q := cq.slerp(wq, clampf(delta * 10.0, 0.0, 1.0))
	orby.global_transform = Transform3D(
		Basis(q).scaled(cur.basis.get_scale()),
		cur.origin)
	# Iris darts toward the look side.
	var local: Vector3 = orby.global_basis.inverse() \
		* (look - orby.global_position).normalized()
	var iris := orby.get_node_or_null(
		"OrbyIris") as Node3D
	if iris:
		iris.position = Vector3(
			clampf(local.x, -1.0, 1.0) * 0.045,
			clampf(local.y, -1.0, 1.0) * 0.04, -0.16)
	var pupil := orby.get_node_or_null(
		"OrbyPupil") as Node3D
	if pupil:
		pupil.position = Vector3(
			clampf(local.x, -1.0, 1.0) * 0.06,
			clampf(local.y, -1.0, 1.0) * 0.05, -0.25)

func _tick_orby(delta: float = 0.016) -> void:
	if _orbitals.is_empty() \
			or not _meta.has_unlock("companion"):
		return
	var orby: Node3D = null
	for orb in _orbitals:
		if is_instance_valid(orb) \
				and bool(orb.get_meta(
					"player_familiar", false)):
			orby = orb
			break
	var kind := Companions.valid_kind(
		_meta.companion_choice)
	if orby == null:
		# Mend is not the body: a missing familiar
		# node never starves the Wisp shield.
		_tick_sprite_mend(kind)
		return
	_tick_sprite_mend(kind)
	var look := _player.global_position + Vector3(
		-sin(_player.facing_yaw), 1.0,
		-cos(_player.facing_yaw)) * 6.0
	var best := 18.0
	var best_foe: Node3D = null
	for foe in _foe_candidates(_player):
		var d: float = foe.global_position.distance_to(
			_player.global_position)
		if d < best:
			best = d
			best_foe = foe
			look = foe.global_position + Vector3(0, 1.0, 0)
	# Eye follows the action is Orby only (Pip
	# stays upright, round seventy). Smooth now.
	if kind == "orby":
		_orby_face(orby, look, delta)
		_orby_lids(orby, GameClock.now())
		# Shoot expression on recoil rising; the
		# shot sound rides autos, chirp on talk CD.
		var recoil := float(_player_autos_state.get(
			"orb_recoil", 0.0))
		if recoil > float(get_meta(
				"orby_recoil_seen", 0.0)) + 0.5:
			_orby_express(orby, "shoot")
			if best_foe != null and not bool(
					best_foe.get("alive")):
				_orby_express(orby, "kill")
		set_meta("orby_recoil_seen", recoil)
	var bubble := orby.get_node_or_null(
		"OrbyBubble") as Label3D
	if bubble == null:
		return
	var now_s := GameClock.now()
	if float(get_meta("orby_bubble_until", 0.0)) <= now_s:
		bubble.visible = false
		bubble.scale = Vector3.ONE
	if float(get_meta("orby_next", 0.0)) > now_s:
		return
	var hp_frac: float = _player_health.health \
		/ maxf(_max_health, 1.0)
	var event := ""
	if hp_frac < 0.25:
		event = "near_death"
	elif best < 5.0:
		event = "danger"
	elif int(get_meta("orby_act_seen", -1)) != act:
		event = "act"
		set_meta("orby_act_seen", act)
	if event == "":
		return
	var line := Companions.line(kind, event,
		int(now_s * 7.0))
	_play_companion_chirp(kind, event)
	set_meta("orby_next", now_s + ORBY_TALK_COOLDOWN)
	set_meta("orby_bubble_until", now_s + 1.6)
	bubble.text = line
	bubble.visible = true
	if kind == "orby":
		_orby_express(orby, event)

## Rival companions (Micheal 2026-12-21 10:13
## EST): Nightmare rivals each a random companion,
## nemesis always a random companion. Same trio,
## same numbers as the player's: Orby shoots 9
## pierce every 0.8s, Pip stuns the attacker 2s
## ICD 10, Wisp always mends CD 10, heal 5% and bubble
## cap 20% max HP. Autos law rides
## _foe_candidates: neutral owners never start on
## the player unprovoked, friendly never targeted.
func _sync_rival_companions() -> void:
	_rival_companions = _rival_companions.filter(func(entry): return is_instance_valid(entry.get("owner")) and is_instance_valid(entry.get("node")) and _rival_live(entry.get("owner")))
	var want: Array = []
	for i in _rivals.size():
		var rival: Node3D = _rivals[i]
		if not _rival_live(rival):
			continue
		var disp := str(_rival_entry(
			_rival_name_of(rival)).get(
			"disposition", "enemy"))
		var is_nemesis := disp == "nemesis" \
			or bool(rival.get_meta("nemesis_body",
				false)) \
			or bool(rival.get_meta("endless_nemesis",
				false))
		var kind := Companions.rival_companion_kind(
			3 if _endless else (_meta.difficulty if _meta else 0),
			is_nemesis, int(run_seed) + i * 131)
		if kind != "":
			want.append([rival, kind])
	var have: Array = []
	for entry in _rival_companions:
		if is_instance_valid(entry.get("owner")) \
				and is_instance_valid(entry.get("node")):
			have.append([entry["owner"],
				entry["kind"]])
	if have == want:
		return
	for entry in _rival_companions:
		if is_instance_valid(entry.get("node")):
			entry["node"].queue_free()
	_rival_companions.clear()
	for pair in want:
		var node := _make_companion_familiar(pair[1])
		node.set_meta("transition_transient", true)
		node.set_meta("companion_kind", pair[1])
		node.set_meta("companion_owner", pair[0])
		add_child(node)
		node.global_position = \
			pair[0].global_position + Vector3(0, 2, 0)
		_rival_companions.append({
			"owner": pair[0], "kind": pair[1],
			"node": node, "next": 0.0, "phase": 0.0,
			"yaw": 0.0,
			"prev_hp": pair[0].health_node.health})

## Pip guard, event-true (round one hundred
## twenty-one): hp polling froze prev_hp while the
## owner was dead or Pip was on ICD and
## last_attacker never expired, so a later hp drop
## stunned a stale killer: Hyperion stunned after
## killing a rival. A live owner taking a real hit
## stuns that hit's attacker; a killing blow, a
## stealthed owner, and a bystander stun nobody.
func _pip_guard(body: Node3D, hit: Dictionary) -> void:
	if body not in _rivals or not bool(body.get("alive")) \
			or _body_stealthed(body) \
			or bool(body.get_meta("arena_bystander", false)):
		return
	var attacker: Variant = hit.get("from", null)
	if attacker == null or not is_instance_valid(attacker) \
			or attacker == body:
		return
	if _started:
		_sync_rival_companions()
	for entry in _rival_companions:
		if entry["owner"] != body \
				or str(entry["kind"]) != "pet":
			continue
		var t := GameClock.now()
		if float(entry["next"]) > t:
			return
		entry["next"] = t + Companions.PET_ICD
		StunGate.apply(attacker, Companions.PET_STUN)
		return

func _tick_rival_companions(delta: float) -> void:
	if _rivals.is_empty() or not _started:
		return
	_sync_rival_companions()
	var t := GameClock.now()
	for entry in _rival_companions:
		if not is_instance_valid(entry.get("owner")) or not is_instance_valid(entry.get("node")) or not _rival_live(entry.get("owner")):
			continue
		var owner: Node3D = entry["owner"]
		var node: Node3D = entry["node"]
		var kind := str(entry["kind"])
		if not is_instance_valid(owner) \
				or not owner.alive \
				or not owner.visible:
			node.visible = false
			continue
		if _body_stealthed(owner):
			# Mend is not fire (round one
			# hundred forty-five): a stealthed
			# owner's Wisp still mends, node
			# hidden, damage autos hold.
			node.visible = false
			if kind == "sprite" and not _run_over \
					and float(entry["next"]) <= t:
				_rival_sprite_mend(entry, owner, t)
			continue
		node.visible = true
		var facing: Vector3 = owner.get("facing") \
			if owner.get("facing") != null \
			else Vector3.FORWARD
		var yaw := atan2(-facing.x, -facing.z)
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var back := Vector3(sin(yaw), 0, cos(yaw))
		if kind == "pet":
			var target: Vector3 = \
				owner.global_position \
				+ Companions.follow_offset(kind, t,
					right, back)
			var probe: Dictionary = \
				Companions.pet_step(
					node.global_position, target,
					0.0, delta,
					float(entry["phase"]) / 9.0)
			var gy: float = _terrain.height_at(
				probe["pos"].x, probe["pos"].z) \
				if _terrain else owner.global_position.y
			var stepped: Dictionary = \
				Companions.pet_step(
					node.global_position, target,
					gy, delta,
					float(entry["phase"]) / 9.0)
			entry["phase"] = float(entry["phase"]) \
				+ Vector2(stepped["pos"].x
					- node.global_position.x,
					stepped["pos"].z
					- node.global_position.z) \
					.length() * 4.5
			node.global_position = stepped["pos"]
			if bool(stepped["moving"]):
				entry["yaw"] = lerp_angle(
					float(entry["yaw"]),
					float(stepped["yaw"]),
					clampf(delta * 10.0, 0.0, 1.0))
			node.rotation = Vector3(0,
				float(entry["yaw"]), 0)
			for part in node.get_children():
				if part.name == "PipLeg":
					part.rotation.x = sin(
						float(entry["phase"])
						+ float(part.get_meta(
							"phase", 0.0))) * 0.55 \
						* float(stepped["speed_frac"])
				elif part.name == "PipTail":
					part.rotation.z = sin(t * 6.0) \
						* 0.35
		else:
			node.global_position = \
				owner.global_position \
				+ Companions.follow_offset(kind, t,
					right, back)
			if kind == "orby":
				_orby_lids(node, t)
				var rlook: Vector3 = \
					owner.global_position \
					+ facing * 6.0 + Vector3(0, 1, 0)
				var rbest := 18.0
				for foe in _foe_candidates(owner):
					if foe == owner:
						continue
					var fd: float = \
						foe.global_position.distance_to(
							owner.global_position)
					if fd < rbest:
						rbest = fd
						rlook = foe.global_position \
							+ Vector3(0, 1, 0)
				_orby_face(node, rlook, delta)
				var rbubble := node.get_node_or_null(
					"OrbyBubble") as Label3D
				if rbubble:
					if float(entry.get(
							"bubble_until", 0.0)) <= t:
						rbubble.visible = false
						rbubble.scale = Vector3.ONE
					var ohp: float = \
						owner.health_node.health \
						/ maxf(owner.health_node.max_health, 1.0)
					var revent := ""
					if ohp < 0.25:
						revent = "near_death"
					elif rbest < 5.0:
						revent = "danger"
					if revent != "" and float(entry.get(
							"talk_next", 0.0)) <= t:
						entry["talk_next"] = t \
							+ ORBY_TALK_COOLDOWN
						entry["bubble_until"] = t + 1.6
						rbubble.text = Companions.line(
							"orby", revent, int(t * 7.0))
						rbubble.visible = true
						_orby_express(node, revent)
						_play_companion_chirp(
							"orby", revent)
		if _run_over or float(entry["next"]) > t:
			continue
		var team := "player" if bool(owner.get_meta(
			"nemesis_ally", false)) else str(owner.health_node.team)
		if kind == "orby":
			entry["next"] = t \
				+ Companions.ORBY_SHOT_PERIOD
			var best: Node3D = null
			var best_d := 8.0
			for foe in _foe_candidates(owner):
				if foe == owner:
					continue
				var d: float = \
					foe.global_position.distance_to(
						owner.global_position)
				if d < best_d:
					best_d = d
					best = foe
			if best != null:
				var fh: Variant = \
					RivalRelicProcs.health_of(best)
				if fh != null:
					fh.take_hit({"damage": 9.0,
						"kind": "pierce",
						"mode": "projectile",
						"team": team, "from": owner,
						"chain": true})
					_ring(best.global_position
						+ Vector3(0, 1, 0),
						Color(0.5, 0.9, 1.0), 0.8)
					_orby_express(node, "shoot")
					_orby_face(node,
						best.global_position
						+ Vector3(0, 1, 0), 1.0)
					var tracer := MeshInstance3D.new()
					tracer.mesh = _orby_tracer_mesh()
					add_child(tracer)
					tracer.global_position = node.global_position
					# Name the shooter (round one
					# hundred forty-three): a rival
					# Orby beam must never anchor at
					# the player's own companion.
					_pending_hits.append({"left": 0.45,
						"damage": 0.0, "tracer": tracer,
						"target": best,
						"from_node": node,
						"from_pos": node.global_position})
		elif kind == "pet":
			# Guard is event-true in _pip_guard;
			# no hp polling, no stale attacker.
			pass
		elif kind == "sprite":
			_rival_sprite_mend(entry, owner, t)

## Rival Wisp mend, player numbers exact: heal
## 5% no overheal, bubble adds one 10% stack
## toward the 20% cap in its own pool.
func _rival_sprite_mend(entry: Dictionary,
		owner: Node3D, t: float) -> void:
	var max_hp: float = owner.health_node.max_health
	entry["next"] = t + Companions.SPRITE_CD
	owner.health_node.health = minf(
		max_hp, owner.health_node.health
		+ max_hp * Companions.SPRITE_HEAL_FRAC)
	owner.health_node.grant_bubble_capped(max_hp
		* Companions.SPRITE_BUBBLE_FRAC,
		max_hp * Companions.SPRITE_SHIELD_CAP_FRAC,
		"wisp")
	_ring(owner.global_position + Vector3(0, 0.4, 0),
		Color(0.55, 1.0, 0.65), 1.6)

func _tick_player_autos(delta: float) -> void:
	# Stealthed Lilith: relics and companions hold
	# fire (Micheal 07:01 EST). Mend is not fire
	# (round one hundred forty-five): the Wisp
	# still mends stealthed, or a long veil reads
	# as no heal and no bubble at all.
	if _player_stealthed():
		if _meta.has_unlock("companion"):
			_tick_sprite_mend(Companions.valid_kind(
				_meta.companion_choice))
		return
	if _player_autos_state.is_empty():
		_player_autos_state = {
			"orbitals": _orbitals,
			"pending_hits": _pending_hits,
			"auto_timers": _auto_timers,
		}
	_player_autos_state["orbital_shot"] = _orbital_shot
	_player_autos_state["orb_recoil"] = _orb_recoil
	_player_autos_state["storm_timer"] = _storm_timer
	_player_autos_state["shake"] = _shake
	_player_autos_state["companion"] = \
		_meta.has_unlock("companion") \
		and not _endless_companion_down
	_player_autos_state["companion_kind"] = \
		Companions.valid_kind(_meta.companion_choice)
	_player_autos_state["fan_unlocked"] = \
		_class_id == "climber" and \
		(_skill_tree.is_unlocked("fan_of_knives") or \
			_effect("fan_of_knives") > 0.0)
	_player_autos_state["started"] = _started
	_player_autos_state["run_over"] = _run_over
	_player_autos_state["class_id"] = _class_id
	_player_autos_state["cam_yaw"] = _cam_yaw
	_player_autos_state["cdr_mult"] = _swift_cdr_mult()
	_player_autos_state["max_health"] = _max_health
	_player_autos_state["player_health"] = _player_health
	PlayerAutosToolkit.tick(_player, _player_autos_state,
		_player_autos_hooks(), delta)
	_orbital_shot = float(_player_autos_state["orbital_shot"])
	_orb_recoil = float(_player_autos_state["orb_recoil"])
	_storm_timer = float(_player_autos_state["storm_timer"])
	_shake = float(_player_autos_state["shake"])
	_tick_orby(delta)

## Resource scatter as a resumable state machine: one
## placement attempt per step, guarantee passes (gold floor,
## extra herbs, ironwood, tier-3 floor) as their own steps.
## The seeded RNG lives in the state across ticks, so the
## transition budget changes pacing only: same tries, same
## rolls, same nodes in the same order as the synchronous
## scatter. _scatter drives the steps to completion.
func _scatter(act_seed: int) -> void:
	_scatter_state = {}
	while not _scatter_step(act_seed):
		pass

## Transition driver: steps until the build budget is spent,
## always at least one step so the queue cannot wedge.
func _scatter_step_budgeted(act_seed: int) -> bool:
	return TransitionToolkit.budgeted(
		Callable(self, "_scatter_step").bind(act_seed))

func _scatter_step(act_seed: int) -> bool:
	if _scatter_state.is_empty():
		_nodes.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = act_seed + 999
		_scatter_state = {"phase": 0, "rng": rng, "placed": 0,
			"tries": 0, "herb_count": 0, "extra_herbs": 0,
			"herb_tries": 0,
			"footprints": ResourceSpawn.footprints(_world)}
	var rng: RandomNumberGenerator = _scatter_state["rng"]
	match int(_scatter_state["phase"]):
		0:
			if int(_scatter_state["placed"]) >= 110 \
					or int(_scatter_state["tries"]) >= 3000:
				_scatter_state["phase"] = 1
				return false
			_scatter_state["tries"] = int(_scatter_state["tries"]) + 1
			# Kind and tier roll first, position second:
			# rarer tends toward center (Micheal
			# 2026-12-20), common spreads wide.
			var roll := rng.randf()
			var kind := "tree"
			# Act1 iron halved again (Micheal 2026-12-16 too
			# much): band width 2% of 110 nodes, about 2 iron.
			var gold_chance: float = MatchLoops.gold_chance(
				act, _meta.difficulty)
			# Gold cap two per map (Micheal 2026-12-20
			# 08:59): past the cap the roll falls through
			# to iron/rock/herb bands as rock.
			if int(_scatter_state.get("gold_placed", 0)) \
					>= MatchLoops.GOLD_CAP:
				gold_chance = 0.0
			var iron_chance: float = MatchLoops.iron_chance(act)
			if roll < gold_chance:
				kind = "gold"
			elif roll < gold_chance + iron_chance:
				kind = "iron"
			elif roll < gold_chance + iron_chance \
					+ MatchLoops.rock_chance(act):
				kind = "rock"
			elif roll < gold_chance + iron_chance \
					+ MatchLoops.rock_chance(act) \
					+ MatchLoops.herb_chance(act):
				kind = "herb"
			var tier := 1
			if kind in ["tree", "iron", "rock", "herb"]:
				tier = mini(MatchLoops.roll_tier(act, rng.randf()),
					ActGating.max_tier(act))
			var pos := ResourceSpawn.sample(rng, kind, tier)
			var x := pos.x
			var z := pos.y
			if Vector2(x, z).length() < 9.0:
				return false
			if ResourceSpawn.buried(pos,
					_scatter_state["footprints"],
					_structure_anchors):
				return false
			if not _terrain.placeable(x, z):
				return false
			var node := _make_node(kind, x, z, rng)
			if kind in ["tree", "iron", "rock", "herb"]:
				if tier > 1:
					node.set_meta("tier", tier)
					if tier >= 3:
						# Brain contract: tool-less bodies skip
						# highest-tier nodes instead of punching
						# 3x-HP heartwood/mithril barefisted.
						node.set_meta("highest_tier", true)
					node.item = _items[
						MatchLoops.tier_item(kind, tier)]
					if kind == "tree" and tier >= 2:
						# Ironwood rust-red, heartwood pale gold.
						node.set_meta("ironwood" if tier == 2
							else "heartwood", true)
						for child in node.get_children():
							if child is MeshInstance3D \
									and child.position.y > 2.0:
								child.material_override = \
									Textures.material("leaf",
										Color(0.62, 0.25, 0.16)
										if tier == 2 else
										Color(0.95, 0.75, 0.35), 0.9)
					if tier >= 3 and kind in ["iron", "rock"]:
						node.set_meta("mithril", true)
						_apply_mithril_visual(node)
					_apply_tier_scale(node, tier)
					node.health_node.max_health *= tier
					node.health_node.health = \
						node.health_node.max_health
			_nodes.append(node)
			if kind == "gold":
				_scatter_state["gold_placed"] = \
					int(_scatter_state.get(
						"gold_placed", 0)) + 1
			_scatter_state["placed"] = \
				int(_scatter_state["placed"]) + 1
			return false
		1:
			# No gold floor (Micheal 2026-12-20 08:59):
			# no minimum, just a chance. Zero gold maps
			# are fine.
			var has_gold := true
			for node in _nodes:
				if node.kind == "gold":
					has_gold = true
			if not has_gold:
				var rocks: Array = _nodes.filter(
					func(n: Node) -> bool: return n.kind == "rock")
				if not rocks.is_empty():
					rocks.sort_custom(func(a: Node, b: Node) -> bool:
						return Vector2(a.position.x, a.position.z).length() \
							< Vector2(b.position.x, b.position.z).length())
					var pick: Node3D = rocks[0]
					for child in pick.get_children():
						if child is MeshInstance3D:
							pick.remove_child(child)
							child.free()
					pick.kind = "gold"
					pick.item = _items["gold_ore"]
					pick.health_node.max_health = 20.0
					pick.health_node.health = 20.0
					_apply_gold_visual(pick, rng)
			# Herbs doubled again (Micheal): extra herb pass
			# is 3x the first pass, exact 4x original herb
			# count. Herbs only, nothing else touched.
			var herb_count := 0
			for node in _nodes:
				if node.kind == "herb":
					herb_count += 1
			_scatter_state["herb_count"] = herb_count
			_scatter_state["phase"] = 2
			return false
		2:
			if int(_scatter_state["extra_herbs"]) \
					>= int(_scatter_state["herb_count"]) * 3 \
					or int(_scatter_state["herb_tries"]) >= 9000:
				_scatter_state["phase"] = 3
				return false
			_scatter_state["herb_tries"] = \
				int(_scatter_state["herb_tries"]) + 1
			var hx := rng.randf_range(-54.0, 54.0)
			var hz := rng.randf_range(-54.0, 54.0)
			if Vector2(hx, hz).length() < 9.0:
				return false
			if ResourceSpawn.buried(Vector2(hx, hz),
					_scatter_state["footprints"],
					_structure_anchors) \
					or not _terrain.placeable(hx, hz):
				return false
			var herb_node := _make_node("herb", hx, hz, rng)
			var herb_tier := mini(MatchLoops.roll_tier(act, rng.randf()),
				ActGating.max_tier(act))
			if herb_tier > 1:
				herb_node.set_meta("tier", herb_tier)
				herb_node.item = _items[
					MatchLoops.tier_item("herb", herb_tier)]
				_apply_tier_scale(herb_node, herb_tier)
				herb_node.health_node.max_health *= herb_tier
				herb_node.health_node.health = \
					herb_node.health_node.max_health
			_nodes.append(herb_node)
			_scatter_state["extra_herbs"] = \
				int(_scatter_state["extra_herbs"]) + 1
			return false
		3:
			# Ironwood guarantee from Act 2 (Act 1 none,
			# Micheal 2026-12-19): rare, never absent after.
			var has_ironwood := act <= 0
			for node in _nodes:
				if node.has_meta("ironwood"):
					has_ironwood = true
			if not has_ironwood:
				var trees: Array = _nodes.filter(
					func(n: Node) -> bool: return n.kind == "tree")
				if not trees.is_empty():
					trees.sort_custom(func(a: Node, b: Node) -> bool:
						return Vector2(a.position.x, a.position.z).length() \
							< Vector2(b.position.x, b.position.z).length())
					var pick: Node3D = trees[0]
					pick.set_meta("tier", 2)
					pick.set_meta("ironwood", true)
					pick.item = _items["ironwood"]
					_apply_tier_scale(pick, 2)
					pick.health_node.max_health *= 2.0
					pick.health_node.health = \
						pick.health_node.max_health
					for child in pick.get_children():
						if child is MeshInstance3D \
								and child.position.y > 2.0:
							child.material_override = \
								Textures.material("leaf",
									Color(0.62, 0.25, 0.16), 0.9)
			_scatter_state["phase"] = 4
			return false
		4:
			# Tier-3 begins Act 3 (Micheal 2026-12-20):
			# floor 0/0/2/3, and the floor always includes
			# mithril and heartwood both, so neither top
			# resource is absent from Acts 3-4.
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
			if act >= 2:
				want_tier3 = maxi(want_tier3, 2)
			if tier3_count < want_tier3 or (act >= 2
					and (mithril_count < 1
						or heartwood_count < 1)):
				var candidates: Array = _nodes.filter(
					func(n: Node) -> bool:
						return n.kind in ["tree", "iron", "rock"] \
							and int(n.get_meta("tier", 1)) < 3)
				# Deterministic order from the act seed
				# instead of a global shuffle.
				# Guarantees land closest to center:
				# rarest nearest the middle.
				candidates.sort_custom(
					func(a: Node, b: Node) -> bool:
						return Vector2(a.position.x,
							a.position.z).length() < Vector2(
							b.position.x, b.position.z).length())
				# Needed kind first: mithril from rock/iron,
				# heartwood from trees, then fill the floor.
				var ordered: Array = []
				if mithril_count < 1:
					ordered.append_array(candidates.filter(
						func(n: Node) -> bool:
							return n.kind in ["iron", "rock"]))
				if heartwood_count < 1:
					ordered.append_array(candidates.filter(
						func(n: Node) -> bool:
							return n.kind == "tree"))
				for node in candidates:
					if node not in ordered:
						ordered.append(node)
				for node in ordered:
					if tier3_count >= want_tier3 \
							and mithril_count >= 1 \
							and heartwood_count >= 1:
						break
					if tier3_count >= want_tier3 and act < 2:
						break
					var old_tier := int(node.get_meta("tier", 1))
					node.set_meta("tier", 3)
					node.set_meta("highest_tier", true)
					node.item = _items[
						MatchLoops.tier_item(node.kind, 3)]
					if node.kind == "tree":
						node.set_meta("heartwood", true)
						for child in node.get_children():
							if child is MeshInstance3D \
									and child.position.y > 2.0:
								child.material_override = \
									Textures.material("leaf",
										Color(0.95, 0.75, 0.35),
										0.9)
					else:
						node.set_meta("mithril", true)
						_apply_mithril_visual(node)
					_apply_tier_scale(node, 3)
					node.health_node.max_health *= \
						3.0 / float(old_tier)
					node.health_node.health = \
						node.health_node.max_health
					tier3_count += 1
					if node.has_meta("mithril"):
						mithril_count += 1
					if node.has_meta("heartwood"):
						heartwood_count += 1
			_scatter_state["phase"] = 5
			return false
		_:
			# Iron floor (round seventy-eight dice
			# audit): mithril/ironwood guaranteed,
			# iron was not, Act 2/3 zero-iron maps
			# in sample. Convert plain rocks closest
			# to centre, never mithril/heartwood.
			var iron_count := 0
			for node in _nodes:
				if node.kind == "iron" \
						and not node.has_meta("mithril"):
					iron_count += 1
			var want_iron := MatchLoops.iron_floor(act)
			if iron_count < want_iron:
				var rocks: Array = _nodes.filter(
					func(n: Node) -> bool:
						return n.kind == "rock" \
							and int(n.get_meta("tier", 1)) < 3 \
							and not n.has_meta("mithril"))
				rocks.sort_custom(
					func(a: Node, b: Node) -> bool:
						return Vector2(a.position.x,
							a.position.z).length() < Vector2(
							b.position.x, b.position.z).length())
				for node in rocks:
					if iron_count >= want_iron:
						break
					node.kind = "iron"
					node.item = _items["iron_ore"]
					node.set_meta("resource_kind", "iron")
					node.set_meta("foe_type", "iron")
					node.health_node.max_health = 24.0
					node.health_node.health = 24.0
					for child in node.get_children():
						if child is MeshInstance3D:
							child.material_override = \
								Textures.material("stone",
									Color(0.72, 0.52, 0.38), 0.9)
							break
					for i in 3:
						var fleck := MeshInstance3D.new()
						var box := BoxMesh.new()
						box.size = Vector3.ONE * 0.22
						fleck.mesh = box
						fleck.position = Vector3(
							-0.3 + 0.3 * i, 0.7, 0.2)
						fleck.material_override = \
							Textures.material("metal",
								Color(0.9, 0.55, 0.3), 1.2)
						node.add_child(fleck)
					iron_count += 1
			_scatter_state = {}
			return true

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

func _shared_cyl(key: String, top: float, bottom: float, height: float) -> CylinderMesh:
	if not _resource_meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top; mesh.bottom_radius = bottom; mesh.height = height
		_resource_meshes[key] = mesh
	return _resource_meshes[key]

func _shared_sphere(key: String, radius: float, height: float) -> SphereMesh:
	if not _resource_meshes.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = radius; mesh.height = height
		_resource_meshes[key] = mesh
	return _resource_meshes[key]

func _shared_box(key: String, size: Vector3) -> BoxMesh:
	if not _resource_meshes.has(key):
		var mesh := BoxMesh.new(); mesh.size = size
		_resource_meshes[key] = mesh
	return _resource_meshes[key]

func _make_node(kind: String, x: float, z: float, rng: RandomNumberGenerator) -> Node3D:
	var node: Node3D = ResourceNode.new()
	var item_id: String = {"tree": "wood", "rock": "stone",
		"iron": "iron_ore", "herb": "herb", "gold": "gold_ore"}[kind]
	var hits: int = {"tree": 6, "rock": 6, "iron": 4, "herb": 3,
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
			trunk.mesh = _shared_cyl("tree_trunk", 0.16, 0.24, 1.7)
			trunk.position.y = 0.85
			trunk.material_override = Textures.material("bark", tint["trunk"], 0.8)
			trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(trunk)
			var canopy := MeshInstance3D.new()
			canopy.mesh = _shared_cyl("tree_canopy", 0.05, 1.25, 2.9)
			canopy.position.y = 3.0
			canopy.material_override = Textures.material("leaf", tint["canopy"], 0.9)
			canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(canopy)
			if _biome in ["snow", "sanctum"]:
				var cap := MeshInstance3D.new()
				cap.mesh = _shared_cyl("tree_cap", 0.04, 0.55, 1.1)
				cap.position.y = 4.15
				cap.material_override = Textures.material("snow", Color(0.94, 0.96, 1.0), 0.9)
				cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(cap)
			elif _biome in ["desert", "wastes"]:
				canopy.scale = Vector3(0.55, 0.7, 0.55)
				for side in [-1.0, 1.0]:
					var branch := MeshInstance3D.new()
					branch.mesh = _shared_cyl("tree_branch", 0.04, 0.09, 1.3)
					branch.position = Vector3(side * 0.45, 2.2, 0)
					branch.rotation_degrees.z = side * 55.0
					branch.material_override = Textures.material("bark", tint["trunk"], 0.8)
					branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					node.add_child(branch)
			WorldDetail.tree_detail(node, tint)
		"rock", "iron":
			var rock := MeshInstance3D.new()
			rock.mesh = _shared_sphere("rock", 0.85, 1.25)
			rock.position.y = 0.4
			rock.material_override = Textures.material("stone",
				Color(0.72, 0.52, 0.38) if kind == "iron" else tint["rock"], 0.9)
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(rock)
			if kind == "iron":
				for i in 3:
					var fleck := MeshInstance3D.new()
					fleck.mesh = _shared_box("iron_fleck", Vector3.ONE * 0.22)
					fleck.position = Vector3(rng.randf_range(-0.5, 0.5),
						rng.randf_range(0.4, 0.95), rng.randf_range(-0.5, 0.5))
					fleck.material_override = Textures.material("metal",
						Color(0.9, 0.55, 0.3), 1.2)
					node.add_child(fleck)
			WorldDetail.rock_detail(node, tint, kind)
		"herb":
			for i in 5:
				var sprig := MeshInstance3D.new()
				sprig.mesh = _shared_cyl("herb_sprig", 0.02, 0.16, 0.7)
				sprig.position = Vector3(rng.randf_range(-0.45, 0.45), 0.35,
					rng.randf_range(-0.45, 0.45))
				sprig.material_override = Textures.material("leaf",
					tint["herb"], 1.2)
				sprig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(sprig)
			if act >= 2:
				# Companion seed visual, farm plot gate
				# Act 3 (Micheal 2026-12-20): Act3 ember
				# pepper, Act4 frost mint.
				var companion: String = ActSeeds.seed_for_act(act)
				var cap := MeshInstance3D.new()
				cap.mesh = _shared_sphere("herb_cap", 0.28, 0.42)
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
	# First Stick heirloom: farm nodes take one fewer swing.
	# The first player swing on a node bites one hit unit
	# (6 HP) deeper; yield banked from it is the node's own
	# health, so total yield is unchanged, only faster.
	# Respawn clears the mark in _on_node_died.
	var bonus := 0.0
	if hit.get("from") == _player and _meta.has_heirloom("wooden_sword") \
			and not bool(node.get_meta("first_stick_bitten", false)):
		node.set_meta("first_stick_bitten", true)
		bonus = minf(6.0, node.health_node.health)
		node.health_node.health = maxf(
			node.health_node.health - bonus, 0.0)
	# Hearthsplitter heirloom: chopping a tree with the axe
	# also damages foes near the tree.
	if hit.get("from") == _player and node.kind == "tree" \
			and hit.get("weapon") != null \
			and str(hit["weapon"].get("title")) == "Axe" \
			and _meta.has_heirloom("axe"):
		for foe in _foe_candidates(_player):
			if foe.global_position.distance_to(
					node.global_position) < 3.5:
				foe.health_node.take_hit({"damage": 6.0,
					"kind": "chop", "mode": "melee",
					"team": "player", "from": _player,
					"chain": true, "heirloom": true})
	# Spectral blades rival parity: a rival carrying
	# Orbiting Blade Storm takes the whole herb node
	# into their own bag on the first swing.
	var hitter: Variant = hit.get("from")
	if node.kind == "herb" and hitter in _rivals:
		var ri := _rivals.find(hitter)
		if ri >= 0 and ri < _rival_relics.size() \
				and "orbiting_blades" in _rival_relics[ri]:
			_instant_farm_node(node, hitter, amount)
			return
	# Yield is earned by damage dealt: one yield per 12
	# damage, 24 for vegetation (halved 2026-12-20).
	# Punching a rock chips it, it does not pay out per punch.
	var per_yield_damage := MatchLoops.yield_damage(node.kind)
	var banked: float = float(node.get_meta("yield_bank", 0.0)) \
		+ amount + bonus
	if banked < per_yield_damage:
		node.set_meta("yield_bank", banked)
		return
	node.set_meta("yield_bank", banked - per_yield_damage)
	_grant_node_yields(node, hit.get("from"), 1)

## Grant whole yield units through the one node economy: item
## amount, seed/gem rolls per yield, XP, popup. Instant class
## farming passes every remaining yield in the node at once.
func _grant_node_yields(node: Node3D, from: Variant, yields: int) -> void:
	_meta.stats_dirty = true
	if yields <= 0:
		return
	if from != null and is_instance_valid(from):
		var bag: Node = from.get_node_or_null("Inventory")
		if bag:
			var per_yield: int = int(node.get_meta("tier", 1)) + (1 if node.kind == "herb" else 0)
			if node.kind == "iron":
				per_yield = 1 if node.kind == "iron" else per_yield # 2 iron/node Act2
			var gold_paid := 0
			if node.kind == "gold" and from == _player:
				# Premium payout live (SG1-95): each gold yield
				# rolls 80-120, averaging the old fixed 100, so
				# the economy holds and the node feels alive.
				for yield_i in yields:
					gold_paid += ResourceDrops.gold_payout("gold", _rng)
				_earn_gold_class(gold_paid, true)
			else:
				# Popup/quest read what landed, never
				# what was offered (round 101: full
				# bag ate ironwood/mithril silently
				# behind a +N popup).
				var refused: int = bag.add(node.item,
					per_yield * yields)
				node.set_meta("last_refused", refused)
			if from in _rivals and not _is_mirror(from):
				var farm_entry := _rival_entry(
					_rival_name_of(from))
				farm_entry["met"] = true
				farm_entry["farmed"] = int(
					farm_entry.get("farmed", 0)) + yields
				if node.kind == "gold":
					farm_entry["gold_earned"] = int(
						farm_entry.get("gold_earned", 0)) \
						+ yields * 100
			if from == _player:
				_stats["farmed"] += yields
				ClassStats.record(_meta.class_stats, _class_id,
					"farmed", yields)
				# Mini quest quotas ride the same grant:
				# actual items collected, gold yields count
				# as gold collected (Micheal 2026-12-19).
				MiniQuests.record(_meta.collected,
					str(node.item.id),
					yields if node.kind == "gold"
					else per_yield * yields
						- int(node.get_meta(
							"last_refused", 0)))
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
					("+%d 🪙 gold" % gold_paid)
					if node.kind == "gold"
					else "+%d %s" % [per_yield * yields
						- int(node.get_meta(
							"last_refused", 0)),
						node.item.title]
						if per_yield * yields
							- int(node.get_meta(
								"last_refused", 0)) > 0
						else "Bag full", 
					Color(1.0, 0.85, 0.3) if node.kind == "gold"
					else Color(0.7, 1.0, 0.7))
			elif from in _rivals:
				# Rivals farm their own levels (round
				# ninety-three): every yield pays the
				# rival the player's XP, gold at 25
				# across the board (Micheal 2026-12-19).
				from.set_meta("xp",
					float(from.get_meta("xp", 0.0))
					+ yields * (GOLD_XP_MULT
						if node.kind == "gold" else 1))

## Class instant farming (Micheal 2026-12-19): Artemis and
## Vesta take a whole Herbs node in one swing, and so does
## anyone with Orbiting Blade Storm equipped (Micheal
## 2026-12-22, spinning spectral blades instant farm
## herbs; rival Bram parity in _on_node_damaged), Merlin takes
## whole vegetation that is not Herbs and never trees,
## Wukong takes whole trees, Atlas instantly mines any rock
## resource (stone, iron, mithril) except Gold. Whole node
## means every yield unit left in it through the normal node
## economy. Match vegetation today is only herbs and
## trees, both excluded for Merlin, so no current match node
## qualifies for him; a new vegetation kind joins
## VEGETATION_NODE_KINDS and Merlin takes it whole at once.
const VEGETATION_NODE_KINDS := ["herb", "tree"]
func _class_instant_farms(node: Node3D) -> bool:
	if node.kind == "herb" and _effect("orbitals") > 0.0:
		return true # spectral blades equipped
	match _class_id:
		"archer", "healer":
			return node.kind == "herb"
		"mage":
			return node.kind in VEGETATION_NODE_KINDS \
				and node.kind not in ["herb", "tree"]
		"monk":
			return node.kind == "tree"
		"shield":
			return node.kind in ["rock", "iron"]
	return false

func _instant_farm_node(node: Node3D,
		from: Variant = null, dealt: float = 0.0) -> void:
	if from == null:
		from = _player
	var banked: float = float(node.get_meta("yield_bank", 0.0)) \
		+ dealt + node.health_node.health
	var per_yield_damage := MatchLoops.yield_damage(node.kind)
	# Whole node never pays zero: a tier-1 herb node
	# holds 18 HP against 24 vegetation yield damage
	# (halved 2026-12-20), so floor math paid nothing
	# for Artemis/Vesta instant herbs. One yield min.
	var yields := maxi(1, int(banked / per_yield_damage)) \
		if banked > 0.0 else 0
	node.set_meta("yield_bank",
		banked - float(yields) * per_yield_damage)
	node.shake()
	if _sound:
		_sound.play_at("hit", node.global_position)
	_burst(node.global_position + Vector3(0, 1.2, 0), {"tree": Color(0.45, 0.3, 0.15), "rock": Color(0.6, 0.6, 0.65), "iron": Color(0.85, 0.55, 0.3), "herb": Color(0.35, 0.85, 0.4)}.get(node.kind, Color.WHITE), 10, 5.0)
	_grant_node_yields(node, from, yields)
	node.health_node.last_attacker = from
	node.health_node.health = 0.0
	node.health_node.died.emit()

func _on_node_died(node: Node3D) -> void:
	node.visible = false
	# Gold one-and-done (Micheal 2026-12-20 08:59):
	# never respawns, like chests.
	node.respawn_left = node.RESPAWN_SECONDS \
		if node.respawns(node.kind) else 0.0
	node.set_process(node.respawns(node.kind))
	node.set_meta("first_stick_bitten", false)
	if node.health_node.last_attacker == _player:
		var node_shards := _earn_shards(1, "node")
		# Deep Delver heirloom: an iron node the player
		# depletes drops one extra iron ore.
		if node.kind == "iron" and _meta.has_heirloom("pickaxe"):
			_bag.add(_items["iron_ore"], 1)
		# Toast states the paid amount: at the per-act
		# cap the node pays zero and says so by silence.
		var toast := "%s depleted.%s" % [
			"Ironwood" if node.has_meta("ironwood")
			else node.kind.capitalize(),
			" +%d shard%s" % [node_shards,
				"s" if node_shards != 1 else ""]
			if node_shards > 0 else ""]
		# Premium payout (SG1-95): depleting mithril or
		# heartwood sometimes pays bonus gold on top.
		var premium_kind := "mithril" if node.has_meta("mithril") \
			else "heartwood" if node.has_meta("heartwood") else ""
		if premium_kind != "":
			var premium := ResourceDrops.gold_payout(premium_kind, _rng)
			if premium > 0:
				premium = _earn_gold_class(premium)
				toast += "  +%d 🪙 premium" % premium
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
		if node.kind == "tree" \
				and not node.has_meta("ironwood") \
				and not node.has_meta("heartwood"):
			# Spice source (Micheal 2026-12-21 08:18
			# EST): tree table carried spice 2% but no
			# caller ever rolled it, so the common
			# battle elixir had no Act 1 source. Plain
			# tree depletion rolls it home now.
			if ResourceDrops.roll("tree", _rng) == "spice":
				_meta.crop_stock["spice"] = int(
					_meta.crop_stock.get("spice", 0)) + 1
				_meta.save_meta()
				toast += "  +spice"
		if node.has_meta("ironwood"):
			# Act 2 elixir ingredient (Micheal
			# 2026-12-21 07:33): ironwood drops
			# mushroom and spice home to crop stock.
			var idrop := ResourceDrops.roll(
				"ironwood", _rng,
				_meta.has_unlock("armory"))
			if idrop in ["mushroom", "spice"]:
				_meta.crop_stock[idrop] = int(
					_meta.crop_stock.get(idrop, 0)) + 1
				_meta.save_meta()
				toast += "  +%s" % idrop
		if node.has_meta("heartwood"):
			# Placeholder 0.5% pole, Micheal tunes.
			var drop := ResourceDrops.roll("heartwood", _rng, _meta.has_unlock("armory"))
			if drop == "heartwood_pole" and not _meta.has_heartwood_rod:
				_meta.has_heartwood_rod = true
				_meta.save_meta()
				toast += "  Heartwood Rod!"
			elif drop != "" and drop != "heartwood_pole":
				# Seed/spice are ingredients, not bait: bait_stock
				# filtered them out on farm entry and they
				# evaporated. crop_stock lists in the farm bag
				# and survives the save round-trip.
				_meta.crop_stock[drop] = int(_meta.crop_stock.get(drop, 0)) + 1
				_meta.save_meta()
				toast += "  +%s" % drop.replace("_", " ")
		_show_toast(toast)

## Rock spires on the steep country: chaos silhouette where
## the slope contract already says climb or go around.
## Scenery, not resources, so they may stand on climbable and
## blocked ground, never on pads. Resumable like the scatter:
## one placement attempt per step, then the ground overlay
## in budgeted tuft slices, seeded RNG held across ticks so
## chunking changes pacing only. The overlay instance joins
## the world only when complete.
func _spires(act_seed: int) -> void:
	_spires_state = {}
	while not _spires_step(act_seed):
		pass

## Transition driver: steps until the build budget is spent,
## always at least one step so the queue cannot wedge.
func _spires_step_budgeted(act_seed: int) -> bool:
	return TransitionToolkit.budgeted(
		Callable(self, "_spires_step").bind(act_seed))

func _spires_step(act_seed: int) -> bool:
	if _spires_state.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = act_seed + 4242
		_spires_state = {"phase": 0, "rng": rng, "placed": 0,
			"tries": 0, "overlay": {}}
	if int(_spires_state["phase"]) == 0:
		if int(_spires_state["placed"]) >= 26 \
				or int(_spires_state["tries"]) >= 500:
			_spires_state["overlay"] = \
				WorldDetail.ground_overlay_begin(
					_terrain, _biome, act_seed)
			_spires_state["phase"] = 1
			return false
		_spires_state["tries"] = int(_spires_state["tries"]) + 1
		var rng: RandomNumberGenerator = _spires_state["rng"]
		var x := rng.randf_range(-56.0, 56.0)
		var z := rng.randf_range(-56.0, 56.0)
		if Vector2(x, z).length() < 11.0:
			return false
		if _terrain.slope_at(x, z) < 0.35:
			return false
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = rng.randf_range(0.9, 1.8)
		cone.height = rng.randf_range(3.0, 7.0)
		spire.mesh = cone
		spire.position = _terrain.ground_position(
			x, z, cone.height * 0.32)
		spire.rotation_degrees = Vector3(
			rng.randf_range(-7, 7), rng.randf_range(0, 360),
			rng.randf_range(-7, 7))
		spire.material_override = Textures.material("stone",
			BIOME_TINTS.get(_biome,
				BIOME_TINTS["meadow"])["spire"], 0.55)
		spire.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(spire)
		_spires_state["placed"] = int(_spires_state["placed"]) + 1
		return false
	# Overlay slices: 60 tuft attempts per step, the budgeted
	# driver decides how many steps a tick gets.
	var overlay: Dictionary = _spires_state["overlay"]
	if WorldDetail.ground_overlay_step(overlay, 60):
		_world.add_child(overlay["inst"])
		_spires_state = {}
		return true
	return false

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
		if rival.alive and _rival_live(rival) and float(rival.best_weapon().damage) > 3.0:
			armed += 1
	var objective := ""
	if _run_over:
		objective = "Run over"
	elif _endless and _portal_open and _portal_blocked():
		objective = "Day %d relic held: enemy in the circle. Clear it." % _endless_day
	elif _endless and _portal_open:
		objective = "Day %d relic open at the shrine. Claim it." % _endless_day
	elif _endless:
		objective = "Endless Day %d: survive to the relic (%ds). Shrine shop at center." % [_endless_day, int(maxf(EndlessMode.DAY_SECONDS - elapsed, 0.0))]
	elif act == 3:
		objective = "Act Four: survive (%ds to portal), then take it" % int(maxf(RunConfig.act_length(act) - elapsed, 0.0))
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
		if not _rival_live(rival):
			continue
		var bv = rival.get_node_or_null("bubble_visual")
		if bv and (not rival.alive or rival.health_node.shield <= 0.0 or TeamSynergy.atlas_friend_bubble_cap(str(_meta.rival_state.get(rival.rival_name, {}).get("disposition", ""))) <= 0.0):
			bv.queue_free()
	var remain := maxi(0, int((EndlessMode.DAY_SECONDS if _endless else RunConfig.act_length(act)) - elapsed))
	var bubble_now: float = \
		_player_health.bubble_total() \
		if _player_health else 0.0
	var applied_portrait: String = _hud_toolkit.update(_hud_nodes, {
		"health": _health, "max_health": _max_health,
		"bubble": bubble_now,
		"started": _started, "revealed": _revealed,
		"run_over": _run_over, "hub_mode": _farm_mode,
		"class_title": str(CLASSES[_class_id]["title"]),
		"class_id": _class_id,
		"portrait_class": str(get_meta("portrait_class", "")),
		"level": _level, "xp": _xp,
		"xp_per_level": _player_xp_per_level(),
		"dash_frac": 1.0 - clampf(_player._dash_cooldown / maxf(_player.DASH_COOLDOWN * _player.dash_cooldown_mult, 0.01), 0.0, 1.0),
		"currency_a": _meta.gems,
		"currency_b": _shards(),
		"buffs": _buff_chips(),
		"hud_text": ("Endless Day %d  %d:%02d" % [_endless_day, remain / 60, remain % 60]) if _endless else "Act %d  %s  %d:%02d" % [act + 1, info["name"], remain / 60, remain % 60]})
	_fix_shield_overlay(bubble_now)
	_sync_toast()
	if applied_portrait != "":
		set_meta("portrait_class", applied_portrait)
	_touch.cooldowns["jump"] = 1.0 # normal jump: no cooldown
	if _class_id == "archer":
		_touch.cooldowns["jump"] = clampf(1.0 - _trap_cooldown / _jump_cd((VINES_COOLDOWN if _level >= CLASS_JUMP_LEVEL else ROPE_TRAP_COOLDOWN) * (1.0 + _effect("trap_cooldown"))), 0.0, 1.0)
	if _level >= CLASS_JUMP_LEVEL and _class_id == "bomber":
		_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("big_bomb_cd", 0.0)) - GameClock.now(), 0.0) / _jump_cd(24.0), 0.0, 1.0)
	_touch.cooldowns["dash"] = 1.0 - clampf(_player._dash_cooldown / maxf(_player.DASH_COOLDOWN * _player.dash_cooldown_mult, 0.01), 0.0, 1.0)
	if _level >= CLASS_JUMP_LEVEL:
		if _class_id == "mage":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("frost_nova_cd", 0.0)) - GameClock.now(), 0.0) / _jump_cd(20.0), 0.0, 1.0)
		elif _class_id == "monk":
			_touch.cooldowns["jump"] = 1.0 - clampf(float(get_meta("monk_stomp_cooldown", 0.0)) / _jump_cd(MONK_FOF_CD), 0.0, 1.0)
		elif _class_id == "shield":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("leap_cd", 0.0)) - GameClock.now(), 0.0) / _jump_cd(10.0), 0.0, 1.0)
		elif _class_id == "phantom":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("lilith_blink_cd", 0.0)) - GameClock.now(), 0.0) / _jump_cd(45.0), 0.0, 1.0)
		elif _class_id == "starfall":
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("hyperion_spin_cd", 0.0)) - GameClock.now(), 0.0) / _jump_cd(HYPERION_SPIN_CD), 0.0, 1.0)
		elif _class_id == "healer":
			# Ascension CD on the button (Micheal
			# 2026-12-22): healer had no branch, so
			# it always read ready while the real
			# 30s gate refused the second click.
			_touch.cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("vesta_ascent_cd", 0.0)) - GameClock.now(), 0.0) / _jump_cd(VESTA_ASCENT_CD), 0.0, 1.0)
	_touch.cooldowns["attack"] = 1.0 - clampf(_attack_cooldown / maxf(_swing_cooldown(_best_weapon()), 0.01), 0.0, 1.0)
	# Bag and Skills never highlight (Micheal 2026-12-19:
	# double green highlight on Bag, never highlighted;
	# Skills never). TouchControls also refuses the ring
	# for menu buttons, so no path can light them.
	_touch.cooldowns["craft"] = 0.0
	_touch.cooldowns["skill"] = 0.0
	_touch.skill_class = _class_id
	var can_buy := false
	for id in Meta.UNLOCKS:
		if not _meta.has_unlock(id) and _shards() >= int(Meta.UNLOCKS[id]["cost"]):
			can_buy = true
	_touch.cooldowns["interact"] = 1.0 if can_buy or (_bag.count("bandage") > 0 and _player_health.health < _max_health * 0.95) else 0.0
	# Dash/jump are never locked or gray: normal versions work
	# from level 1, icons swap to class art at levels 3 and 5.
	_touch.locked["dash"] = false
	_touch.locked["jump"] = false
	_touch.dash_class_unlocked = _level >= CLASS_DASH_LEVEL
	_touch.jump_class_unlocked = _level >= CLASS_JUMP_LEVEL or _class_id == "archer"
	_touch.queue_redraw()
func _physics_process(delta: float) -> void:
	# Heal ticks on physics frames so HoT actually heals at a
	# fixed rate regardless of render frame rate. Pause
	# means pause: main is ALWAYS, so without the menu
	# gate HoT and regen healed to full behind the panel
	# (round fifteen).
	if _started and _revealed and not _run_over \
			and not _menu_paused():
		_tick_meat_hot(delta)
		_tick_hp_regen(delta)

## Auto-healing from available items (Micheal): bandage for
## moderate hurt, cooked meat for deep hurt, craft cheap
## instant when hurt with nothing usable. No waste at high
## HP, no stacking over a ticking HoT except emergency.
## Returns true when it acted this tick.
func _auto_heal_tick() -> bool:
	if not _started or not _revealed or _run_over or _transition_stage >= 0:
		return false
	if _menu_paused():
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

## Armory gate (Micheal 2026-12-19): every tier-3 weapon
## (crossbow repeater included) and the top armor of
## each class line needs The Armory purchase. Tier 1/2
## weapons and first armor stay open. Rivals are not
## gated: the Armory is the player's blueprint shop.
func _armory_owned() -> bool:
	return _meta != null and _meta.has_unlock("armory")

func _armory_gated_weapon(weapon_id: String) -> bool:
	if _armory_owned():
		return false
	var CW: GDScript = ClassWeapons
	for class_id in CW.LINES:
		var line: Array = CW.LINES[class_id]
		if line.size() >= 3 and str(line[2]) == weapon_id:
			return true
	return false

func _armory_gated_armor(armor_step: int, armor_line: Array) -> bool:
	return not _armory_owned() and armor_line.size() > 1 \
		and armor_step >= armor_line.size() - 1

func _armor_affix_total(name: String) -> float:
	if _armor_affix.is_empty():
		return 0.0
	return float(GearAffixes.effect_totals(
		[_armor_affix]).get(name, 0.0))

## Gear readout for Skills (Micheal 2026-12-20,
## Armory unlocked): current weapon and armor, the
## next tier of each with its cost, Armory lock named
## while gated. Auto-craft is silent no longer: the
## craft toasts name what landed, these rows show
## what is coming.
func _gear_lines() -> Array:
	var lines: Array = []
	var CW: GDScript = ClassWeapons
	var line: Array = CW.LINES.get(_class_id, [])
	var highest := -1
	for i in line.size():
		if _abilities.weapons.any(func(w): return _weapon_id(str(w.title)) == line[i]):
			highest = i
	var best := _best_weapon()
	lines.append("Weapon: %s" % (str(best.title)
		if best != null else "Fists"))
	if highest + 1 < line.size():
		var next_id := str(line[highest + 1])
		var recipe: Resource = null
		for r in _recipes:
			if r.id == next_id:
				recipe = r
		var title := next_id.replace("_", " ").capitalize()
		if recipe != null and recipe.output_weapon != null:
			title = str(recipe.output_weapon.title)
		if _armory_gated_weapon(next_id):
			lines.append("Next: %s (needs The Armory)" % title)
		elif recipe != null:
			lines.append("Next: %s (%s)" % [title,
				ArmorToolkit.cost_text(recipe.inputs)])
	else:
		lines.append("Weapon line complete")
	var armor_id := str(get_meta("armor_id", ""))
	var worn := ArmorToolkit.title_of(armor_id)
	if not _armor_affix.is_empty() \
			and str(_armor_affix.get("affix_id", "")) != "":
		worn += ", " + GearAffixes.label(_armor_affix)
	lines.append("Armor: %s (%d)" % [worn,
		int(round(_player_health.effective_armor()))])
	var armor_step := int(get_meta("armor_step", 0))
	var armor_line := ArmorToolkit.line_for(_class_id)
	var next_armor := ArmorToolkit.next_armor(
		_class_id, armor_step)
	if next_armor == "":
		lines.append("Armor line complete")
	elif _armory_gated_armor(armor_step, armor_line):
		lines.append("Next: %s (needs The Armory)"
			% ArmorToolkit.title_of(next_armor))
	else:
		lines.append("Next: %s (%s)" % [
			ArmorToolkit.title_of(next_armor),
			ArmorToolkit.cost_text(
				ArmorToolkit.costs_for(next_armor))])
	return lines

## Craft the first affordable recipe in priority order.
## True when something crafted (one craft per tick).
func _craft_first(priority: Array) -> bool:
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
				return true
	return false

func _auto_craft_tick() -> void:
	if not _started or _run_over or _transition_stage >= 0:
		return
	if _menu_paused():
		return
	# Priorities: axe, pickaxe, weapon next tier, armor
	# next, bandage, cooked meat. The armor block used to
	# run before the whole priority list, so cloth ate
	# Artemis's bow herbs and armor outranked the weapon
	# tier it was supposed to follow.
	# Artemis exception (Micheal): hunting bow is her first
	# craft, so rope (bow prerequisite) then bow outrank tools.
	var priority := ["axe", "pickaxe"]
	var CW: GDScript = ClassWeapons
	var line: Array = CW.LINES.get(_class_id, [])
	var highest := -1
	for i in line.size():
		if _abilities.weapons.any(func(w): return _weapon_id(str(w.title)) == line[i]):
			highest = i
	if highest + 1 < line.size() \
			and not _armory_gated_weapon(str(line[highest + 1])):
		priority.append(line[highest + 1])
	if _class_id == "archer" and highest < 0:
		priority = ["rope", "bow", "axe", "pickaxe"]
	if _craft_first(priority):
		return
	# Armor before bandage: cloth from herbs first.
	# The walk itself is the armor toolkit, shared
	# with rival armor crafting (round twelve).
	var armor_step := int(get_meta("armor_step", 0))
	var armor_line := ArmorToolkit.line_for(_class_id)
	if armor_step < armor_line.size() \
			and not _armory_gated_armor(armor_step, armor_line):
		var armor_id := ArmorToolkit.next_armor(
			_class_id, armor_step)
		if armor_id == "cloth_armor" and _bag.count("cloth") < 3 and _bag.count("herb") >= 2:
			for recipe in _recipes:
				if recipe.id == "cloth" and _crafting.can_craft(recipe, _bag, _player):
					_craft_recipe(recipe)
					return
		var crafted := ArmorToolkit.try_craft(
			_bag, _class_id, armor_step)
		if bool(crafted["crafted"]):
			_stats["crafted"] = int(_stats["crafted"]) + 1
			set_meta("armor_step",
				int(crafted["armor_step"]))
			set_meta("armor_id", str(crafted["armor_id"]))
			if _hotbar:
				_hotbar.set_slot(3, str(crafted["armor_id"]))
			# Tier 3/4 armor affix roll; next tier
			# replaces the previous piece's affix.
			_armor_affix = ArmorToolkit.roll_affix(
				str(crafted["armor_id"]), _rng)
			_apply_armor_stats()
			_recompute_stats(false)
			var armor_toast := "Crafted %s" \
				% ArmorToolkit.title_of(
					str(crafted["armor_id"]))
			if str(_armor_affix.get("affix_id", "")) != "":
				armor_toast += ", " \
					+ GearAffixes.label(_armor_affix)
			_show_toast(armor_toast)
			# Armor never steals weapon selection/attacker/held.
			_sync_equipped_weapon()
			return
	# Consumable order law: bandage stock restocked first,
	# cooked meat second, same as auto-heal checks.
	_craft_first(["bandage", "cooked_meat"])

## Floor clamp (Micheal 2026-12-20 07:47): Act 3
## heightmap bounced rivals and player. Terrain
## untouched. Sunk bodies settle at the floor with
## damped vertical velocity and a repeat-lift
## cooldown, never teleported up to fall again.
## Rivals included; flying bodies exempt.
func _floor_failsafe() -> void:
	if _terrain == null or not _started or _farm_mode:
		return
	var bodies: Array = []
	if _player != null:
		bodies.append(_player)
	bodies.append_array(_rivals)
	bodies.append_array(_creatures)
	var now := Time.get_ticks_msec() / 1000.0
	for body in bodies:
		if not is_instance_valid(body) \
				or bool(body.get_meta("arena_bystander", false)) \
				or (body != _player and not bool(body.get("alive"))) \
				or body.has_meta("flight_height"):
			continue
		var floor_y: float = HeightFast.height_at_fast(_terrain,
			body.global_position.x, body.global_position.z)
		var verdict: Dictionary = FloorClamp.decide(
			body.global_position.y, floor_y, now,
			float(body.get_meta("floor_lift_at", -99.0)),
			body is CharacterBody3D and body.is_on_floor())
		if bool(verdict["lift"]):
			body.global_position.y = float(verdict["y"])
			body.set_meta("floor_lift_at", now)
			if body is CharacterBody3D:
				body.velocity.y = float(verdict["vy"])

func _process(delta: float) -> void:
	# Toast sync before every pause/transition
	# return: panel open must never freeze it on
	# the panel title (round one hundred
	# thirty-three).
	_sync_toast()
	# Safe-area flip poll, 1x/s: a 180-degree sensor
	# landscape flip keeps the same size, so no resize
	# event is guaranteed and insets would stay on the
	# wrong side (round nineteen). Cached compare
	# inside _apply_safe_area makes this near-free.
	var safe_sec := int(Time.get_ticks_msec() / 1000)
	if safe_sec != int(get_meta("safe_poll_sec", -1)):
		set_meta("safe_poll_sec", safe_sec)
		_apply_safe_area()
		# Lifetime stats flush: hard-kill loss bounded to
		# ~10s instead of since last incidental save.
		if _meta != null and _meta.stats_dirty \
				and safe_sec % 10 == 0:
			_meta.save_meta()
		# Neutral proximity reputation: +50 shaping
		# spread over time spent near, diminishing.
		if _started and not _run_over and _player != null:
			for rival in _rivals:
				if is_instance_valid(rival) and rival.alive and _rival_live(rival) \
						and rival.global_position.distance_to(
							_player.global_position) < 10.0:
					_neutral_rep_add(rival, 50.0 / 60.0)
		if _touch != null and _touch.has_method("_refresh_safe_insets"):
			_touch._refresh_safe_insets()
	# Menu pause freezes gameplay in _process too: main
	# runs ALWAYS for panels, so dash buffer, auto
	# heal/craft, and the rocket multiplier must check
	# the menu gate themselves (audit 2026-12-19).
	var menu_paused := _menu_paused()
	_freeze_buff_clocks(menu_paused and _started \
		and _revealed and not _run_over and not _farm_mode,
		Time.get_unix_time_from_system())
	var in_transition := _transition_stage >= 0
	if not menu_paused and not in_transition:
		_tick_vesta_ascent()
	_floor_failsafe()
	if float(get_meta("dash_buffer_until", 0.0)) > 0.0:
		if menu_paused or in_transition \
				or GameClock.now() > float(get_meta("dash_buffer_until", 0.0)):
			set_meta("dash_buffer_until", 0.0)
		elif _player != null and _player._dash_cooldown <= 0.0 \
				and _started and not _run_over:
			set_meta("dash_buffer_until", 0.0)
			_on_dash()
	if _panel_id == "relic" and _relic_reveal:
		_relic_reveal.tick(delta)
		for i in _relic_cards.size():
			var card: Button = _relic_cards[i]
			if is_instance_valid(card):
				card.modulate.a = _relic_reveal.alpha(i)
				card.scale = Vector2.ONE * _relic_reveal.card_scale(i)
	if int(GameClock.now() * 4.0) != int(get_meta("auto_craft_sec", -1)):
		set_meta("auto_craft_sec", int(GameClock.now() * 4.0))
		if not menu_paused and not _auto_heal_tick():
			_auto_craft_tick()
		if not in_transition:
			_lod_tick()
	# Invisible boundary walls: nobody leaves map / falls void.
	# Pause means pause: no clamp, no separation push
	# behind the panel either.
	for body in ([_player] + _rivals + _creatures) \
			if not menu_paused and not in_transition else []:
		if is_instance_valid(body) and not bool(body.get_meta("arena_bystander", false)):
			body.global_position.x = clampf(body.global_position.x, -MAP_BOUND, MAP_BOUND)
			body.global_position.z = clampf(body.global_position.z, -MAP_BOUND, MAP_BOUND)
	# Horizontal body separation only: vertical pass-through, no
	# head standing. Separation radius is bigger than the damage
	# capsule on purpose and separate from it: rivals cannot run
	# through the player, the runner is pushed out, and ammo that
	# visually misses still misses. See game/body_collision.gd.
	if _player and not menu_paused and not in_transition:
		for body in _rivals + _creatures:
			if is_instance_valid(body) and not bool(body.get_meta("arena_bystander", false)) and bool(body.get("alive")):
				body.global_position += BodyCollision.push_for(
					_player.global_position, body.global_position)
	if not menu_paused and not in_transition and _class_id == "bomber" and _player.rocket_speed_left > 0.0:
		if _player.is_on_floor() and float(get_meta("fire_trail_next", 0.0)) <= GameClock.now():
			set_meta("fire_trail_next", GameClock.now() + 0.15)
			_class_zones.append({"pos": _player.global_position, "left": 3.0, "radius": 1.2 * (1.0 + _effect("fire_trail")), "burn_mult": 1.0 + _effect("fire_trail"), "kind": "fire", "owner_body": _player})
	# Auto-Cracker (Micheal 2026-12-21 10:37 and
	# 11:00 EST): below L10 nearest rabbit/rat only;
	# at L10 every eligible rival, nothing else.
	# Any auto checks 20m. Own seam so it never
	# blocks manual shots. Rival Vulcan parity.
	if not menu_paused and not in_transition \
			and _started and _class_id == "bomber" \
			and float(get_meta("auto_cracker_next", 0.0)) \
				<= GameClock.now():
		set_meta("auto_cracker_next",
			GameClock.now() + AUTO_CRACKER_CD)
		_auto_cracker_volley(_player, "player",
			_effect("auto_cracker") > 0.0)
	if not menu_paused and not in_transition \
			and _started:
		for rival in _rivals:
			if not rival.alive or not _rival_live(rival) \
					or str(rival.get_meta(
						"archetype", "")) != "bomber" \
					or float(rival.get_meta(
						"auto_cracker_next", 0.0)) \
						> GameClock.now():
				continue
			rival.set_meta("auto_cracker_next",
				GameClock.now() + AUTO_CRACKER_CD)
			_auto_cracker_volley(rival, str(rival.health_node.team),
				AutoLevels.effect("bomber",
					int(rival.get_meta("level", 1)),
					"auto_cracker") > 0.0)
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
	if _world:
		# Visible behind the opaque loading cover during the
		# transition (Act 2 lag hunt): hidden-until-reveal made
		# the reveal frame compile every new biome material and
		# upload every texture at once, the act-start spike.
		# The cover (CanvasLayer 100, opaque bg + title art)
		# still hides the build from the player exactly as
		# before; HUD/minimap/player gates below are unchanged.
		_world.visible = _started
	_hud_toolkit.set_live(_hud_nodes, _hotbar, _touch, _minimap,
		_pause_btn, live, _farm_mode, want_paused,
		_pause_toolkit.settings_open(),
		_bindings_ui != null and _bindings_ui.visible)
	if _player:
		_player.visible = live or _farm_mode or _player_dying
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
	# Panel keys toggle both ways: they must read above
	# the want_paused return or they are open-only.
	# Handlers gate forced-choice panels themselves.
	if _started and _revealed and not _run_over \
			and not _pause_toolkit.settings_open() \
			and not (_bindings_ui != null and _bindings_ui.visible):
		if Input.is_action_just_pressed("craft"):
			_toggle_craft_panel()
		if Input.is_action_just_pressed("interact"):
			_toggle_use_panel()
		if Input.is_action_just_pressed("bag"):
			_toggle_bag_panel()
		if Input.is_action_just_pressed("skills"):
			_toggle_skill_panel()
		if Input.is_action_just_pressed("shards"):
			_toggle_use_panel()
		want_paused = (_panel != null and _panel.visible \
			and _panel_id != "loading") \
			or _pause_toolkit.settings_open()
		if get_tree().paused != want_paused:
			get_tree().paused = want_paused
	if _tick_act_transition(delta):
		_update_camera(Vector3.ZERO)
		return
	if want_paused:
		_update_camera(Vector3.ZERO)
		return
	if _started and not _run_over:
		elapsed += delta
		_run_time += delta
		# Game clock (round seven): cooldowns tick only
		# here, live and unpaused, so pause freezes them.
		GameClock.tick(delta)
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
		_tick_rival_relic_procs(delta)
		_tick_creatures(delta)
		_tick_landmark_lore()
		_tick_loot_chests(delta)
		_tick_rival_talk_bubbles(delta)
		_tick_orbitals(delta)
		# No nametags in matches (Micheal): HP bars only.
	_toast_left = maxf(_toast_left - delta, 0.0)
	_fist_refusal_left = maxf(_fist_refusal_left - delta, 0.0)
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
	_player.move_input = input.limit_length(1.0) if ((_started and _revealed) or _farm_mode) and not _run_over and not _player_stunned() else Vector2.ZERO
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
		# Backpedal spin sensitivity down (Micheal): pulling
		# the stick toward you turns the camera at half
		# rate, so kiting does not whip-spin.
		var backpedal := input.y < -0.2
		_cam_yaw = lerp_angle(_cam_yaw, target_yaw,
			minf(delta * (0.35 if backpedal else 0.7), 1.0))
		# Character facing turns to the wish, any
		# direction. Round ninety-one held facing on
		# backpedal/strafe as kiting; Micheal corrected
		# the premise (2026-12-21 21:17 EST, standing
		# straight, not kiting), so the kiting facing
		# law is reverted. The regular jump arc steers
		# by the camera-relative stick, never facing,
		# so facing can never buy backward jump travel
		# (2026-12-22 06:22 EST). Attack snap still
		# wins below. Leap/rocket/dash arc holds
		# facing on travel (round ninety-eight):
		# stick turning mid-flight rotated the body
		# away from where it was flying.
		if not _travel_locked():
			_player.facing_yaw = lerp_angle(
				_player.facing_yaw, target_yaw,
				minf(delta * 12.0, 1.0))
	elif (_started or _farm_mode) and not _travel_locked():
		# Standing: face where the camera looks, so attacks and
		# retaliation read off the same clock. While running this
		# must not run, or it drags facing back to the lagging
		# camera every frame and the spin fights itself.
		_player.facing_yaw = lerp_angle(_player.facing_yaw, _cam_yaw, minf(delta * 12.0, 1.0))
	# Projectile snap facing wins over the movement turn while
	# Attack is held: kiting Artemis faces her target, not her
	# run direction, and the snap is not overwritten same frame.
	if _aim_snap_target != null:
		if not is_instance_valid(_aim_snap_target) or not bool(_aim_snap_target.get("alive")) \
				or _is_friendly_body(_aim_snap_target):
			_aim_snap_target = null
		elif _touch != null and _touch.attack_held and str(_best_weapon().mode) == "projectile":
			_snap_facing(_aim_snap_target.global_position)
	_player.move_yaw = _cam_yaw
	_player_health.invulnerable = _player.dashing \
		or _player.luigi_float_active \
		or _vesta_ascended() \
		or GameClock.now() < _phase_until
	if _started and _revealed and not _run_over and Input.is_action_just_pressed("jump"):
		_on_jump()
		if _sound:
			_sound.play("jump")
	if _started and _revealed and not _run_over and Input.is_action_just_pressed("dash"):
		_on_dash()
	if Input.is_action_just_pressed("attack"):
		_on_attack()
	_shake = maxf(_shake - delta, 0.0)
	_tick_popups(delta)
	var shake_offset := Vector3.ZERO if (_settings_res and bool(_settings_res.reduce_motion)) else Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake * 0.35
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
		var sens := clampf(float(_settings_res.sensitivity), 0.25, 2.0) if _settings_res else 1.0
		_cam_yaw -= event.relative.x * 0.0025 * sens
		_cam_pitch = clampf(_cam_pitch + event.relative.y * 0.0025 * sens, 0.08, 1.35)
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
	# Grow both ways from center: a long unwrapped
	# line must never shove the panel off right
	# (Micheal 2026-12-21 07:52, Skills relics).
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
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
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	# One fat styled bar for bag/craft/skills/shop/
	# pause: same panel, same geometry, no squeeze
	# on the pinned pause screen (round157).
	FatScrollbar.apply(scroll)
	scroll.scroll_deadzone = 4
	_panel_scroll = scroll
	_panel.add_child(scroll)
	_panel_box = VBoxContainer.new()
	_panel_box.add_theme_constant_override("separation", 8)
	_panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Gutter margin inside the scroll: rows never run
	# under the always-shown 48px bar or reflow when
	# content grows (round nineteen eyes).
	var gutter := MarginContainer.new()
	gutter.add_theme_constant_override("margin_right", 56)
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(gutter)
	gutter.add_child(_panel_box)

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
	if _panel_scroll != null:
		# Scroll belongs to the panel, not the reused
		# container. Remember per panel id (round
		# twenty-eight): toggle-twice refresh closed
		# the panel and zeroed _panel_id first, so the
		# same-panel check never saw a refresh and
		# deep store rows jumped to the top per spend.
		if _panel_id != "":
			_panel_scroll_by_id[_panel_id] = \
				_panel_scroll.scroll_vertical
		_panel_scroll.scroll_vertical = int(
			_panel_scroll_by_id.get(panel_id, 0)) \
			if panel_id != _panel_id else \
			_panel_scroll.scroll_vertical
	_panel_id = panel_id
	for child in _panel_box.get_children():
		# Remove now, not queue_free alone: a pressed button left
		# in the tree until frame end keeps its pressed/loading
		# look over the rebuilt panel.
		_panel_box.remove_child(child)
		child.queue_free()
	var head := Label.new()
	head.text = title
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 26)
	_panel_box.add_child(head)
	_panel.visible = true
	_sync_toast()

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
			_panel_id = ""
			if _touch: _touch.release_all())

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
	_open_panel("New Game?\nWipe back to day 1:\nshards, relics, abilities, farm, all of it.\nPurchases you paid for are kept.\nThis cannot be undone.", "confirm")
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
	return ArchetypeUnlocks.rows(state, _shards(), _meta.unlocks)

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
		var locked: bool = not bool(row.get("owned", false))
		var lock_text := ""
		if locked:
			lock_text = " [LOCKED: %s]" % (str(row["reason"])
				if str(row["reason"]) != "" else
				"unlock in Store, %d shards" % int(row["cost"]))
		_panel_button("%s: %s%s" % [info["title"], info["desc"], lock_text],
			not locked, _start_run.bind(id))
	_panel_button("✨ Endless ✨ GOLD: one act, days, shrine shop" if _endless else ("▶ Acts: four acts, then the Nemesis" if _meta.endless_unlocked() else "🔒 Endless: unlocks at first prestige"), _endless or _meta.endless_unlocked(), func() -> void: _endless = not _endless; _show_class_select())
	if _meta.endless_prize_pending:
		_show_endless_prize_popup()
		return
	_panel_button("Seeds / Difficulty", true, _show_match_settings)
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
	_open_panel("Settings\nSeed %s\nDifficulty: %s (rewards x%.2f, enemy HP +%d%%, damage +%d%%)\n%s" % [
		RunConfig.seed_code(run_seed),
		Meta.DIFFICULTY_NAMES[d], Meta.reward_mult(d),
		int(round((Meta.enemy_hp_mult(d) - 1.0) * 100.0)),
		int(round((Meta.enemy_damage_mult(d) - 1.0) * 100.0)),
		_meta.next_difficulty_gate_text()], "settings")
	_panel_button("Random Seed", true, func() -> void: run_seed = randi(); build_act(act); _show_match_settings())
	# No second difficulty selector: the Matches slider
	# owns difficulty (Normal/Nightmare labels only,
	# Micheal). This panel listed all four names.
	_panel_button("Difficulty: Matches slider", false, func() -> void: pass)
	_panel_button("Back to Classes", true, _show_class_select)
	_panel_button("Exit to Home", true, func() -> void: _meta.save_meta(); get_tree().paused = false; get_tree().change_scene_to_file("res://game/title.tscn"))

## Class starting weapon, inherent at match start, no fists:
## Artemis stone dagger, Hyperion iron chakram mid-chain.
## Idempotent: a line weapon ABOVE the starting tier means it
## is already consumed and never comes back; line tiers below
## the start (stone chakram) are stripped, never crafted.
## Other classes keep fists and never carry either starter.
func _apply_starting_weapon() -> void:
	var CW: GDScript = ClassWeapons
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
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player.set_physics_process(true)
	_player.set_process(true)
	_player.visible = true
	_player.velocity = Vector3.ZERO
	_player.move_input = Vector2.ZERO
	_player.slow_mult = 1.0
	_player.remove_meta("slow_left")
	_player.remove_meta("slow_amount")
	_player.remove_meta("slow_decay")
	_player._dash_left = 0.0
	_player._lunge = Vector3.ZERO
	_player._clear_leap()
	_player.grappling = false
	_player.collision_layer = 2
	_player.collision_mask = 1
	var anim := _body_anim(_player)
	if anim != null:
		anim.reset_pose()

## Survivalist kit (Micheal 2026-12-19, 1000 shards, id
## stays herbalist): the old 2 herbs + bandage, plus
## 1 meat, 2 hide, 2 iron ore, 2 ironwood, every run.
func _grant_survivalist_kit() -> void:
	_bag.add(_items["herb"], 2)
	_bag.add(_items["bandage"], 1)
	_bag.add(_items["meat"], 1)
	_bag.add(_items["hide"], 2)
	_bag.add(_items["iron_ore"], 2)
	_bag.add(_items["ironwood"], 2)

func _start_run(class_id: String) -> void:
	# Tampered/legacy selected difficulty above the win
	# ceiling clamps at launch (round 27): rewards,
	# roster, and prestige records read _meta.difficulty.
	if _meta != null:
		_meta.difficulty = mini(_meta.difficulty,
			_meta.max_difficulty())
	# Duplicate start (double tap / reentry) must not
	# squash the board with phantom runs.
	if _started and not _run_over and _class_id == class_id \
			and _run_time > 0.0:
		return
	_restore_player_body()
	_run_over = false
	_player_dying = false
	# Arm transition before _started: the _process reveal-sync
	# must never reveal a run whose transition has not begun.
	_revealed = false
	_transition_stage = 0
	_transition_left = TransitionToolkit.COUNTDOWN_SECONDS
	if _loading_overlay: _loading_overlay.visible = true
	if _loading_timer_label:
		_loading_timer_label.visible = true
	_countdown_shown = ""
	_update_countdown(_transition_left)
	_class_id = class_id
	set_meta("revive_grace_used", false)
	_artemis_rabbit_stacks = 0
	_scoreboard.clear()
	_meta.last_class = class_id
	_player.set_class(class_id)
	_gambit = Gambit.new_state()
	_gambit["unbanked"] = _meta.unbanked_shards
	_extracted = false
	_act4_victory_recorded = false
	_endless_loop = 0 # loop count is per run, never carried
	# Endless runs the Act Four map profile (all
	# tiers, chests, boar) as one act that never
	# transitions; the day clock replaces acts.
	if _endless:
		act = 3
	_endless_day = 1
	_relic_xp_bank = 0
	_nemesis_roll_day = 0
	_mastery_settlement_lines = []
	_endless_turrets.clear()
	_endless_rebuilds = 0
	_endless_safe_drop_until = 0.0
	_endless_safe_expand_until = 0.0
	_endless_reroll_next = false
	_endless_respawn_delay_next = 0.0
	_endless_companion_down = false
	_endless_leave = false
	_endless_safe_held = false
	_meta.runs += 1
	ClassStats.record(_meta.class_stats, _class_id, "runs", 1)
	_meta.save_meta()
	_panel.visible = false
	_panel_id = ""
	_started = true
	# Every start lands on the difficulty start level
	# (round 117 XP audit): keeping the old level on a
	# same-scene restart read as fast leveling, rivals
	# already reset. Duplicate-start guard above is
	# what protects a live run, not level carryover.
	_level = _start_level()
	_xp = 0
	_run_time = 0.0
	for rival in _rivals:
		rival.set_meta("level", _start_level())
		rival.set_meta("xp", 0.0)
		# Once-per-run passives re-arm per run, never
		# per respawn or act (Revive Grace parity).
		rival.set_meta("revive_grace_used", false)
		rival.set_meta("fan_left", 30.0)
	_trap_tier = _meta.trap_tier
	for rival in _rivals:
		if _rival_live(rival):
			rival.brain.enabled = true
	for creature in _creatures:
		creature.brain.enabled = creature.kind != "bat" or _bat_hunting(creature)
	if _meta.has_unlock("supply_cache"):
		_grant_supply_cache(_bag, _meta.bundle_owned)
	if not _meta.loadout.is_empty():
		_show_toast("Loadout ready in Farm panel: %s (unused lost on death)" % ", ".join(_meta.loadout))
	_meta.apply_prestige_start() # prestige perks: bait/embers
	if _meta.has_unlock("herbalist"):
		_grant_survivalist_kit()
	# Fresh run, fresh armor (round twelve): unworn
	# except Wukong born leather, rivals likewise.
	_fresh_player_armor()
	for ri in _rivals.size():
		_fresh_rival_armor(_rivals[ri], _rival_archetype(ri))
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
		# Born leather already set by fresh armor.
		_apply_armor_stats()
	_begin_act_transition(act) # Act1 launch counts too, every reload

func _craft_recipe(recipe: Resource) -> void:
	if recipe.output_weapon != null:
		var weapon_id: String = recipe.output_weapon.resource_path.get_file().get_basename()
		if not WeaponRestrictions.can_use(_class_id, weapon_id):
			return
		if _armory_gated_weapon(weapon_id):
			return
	if _crafting.craft(recipe, _bag, _player):
		# Summary Crafted was printed but never counted.
		_stats["crafted"] = int(_stats["crafted"]) + 1
		if recipe.output_weapon != null:
			var wid2: String = recipe.output_weapon.resource_path.get_file().get_basename()
			var tier := 2 if recipe.id == "ironwood_bow" else mini(int(_weapon_tiers.get(wid2, 0)) + 1, 3)
			_weapon_tiers[wid2] = tier
			# Upgrade consumes previous tier: remove every lower
			# tier of this class line and any same-id duplicate,
			# so wooden sword never survives iron sword craft.
			var CW2: GDScript = ClassWeapons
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
			# Auto-craft names what landed (Micheal
			# 2026-12-20: see the new weapons).
			if wid2 not in ["axe", "pickaxe"]:
				_show_toast("Crafted %s"
					% str(upgraded.title))
		_gain_xp(6)

## Bag display lines and Backpack/Bag panel bodies live in
## the crafting/hotbar toolkit addon (modular chunk 3);
## panel open/close state and healing stay here.
func _bag_lines() -> Array[String]:
	# Materials found this run only, never recipes, seeds,
	# bait, or fertilizer (Micheal 2026-12-19).
	return _crafting_hotbar.bag_lines(_bag)

func _toggle_craft_panel() -> void:
	# Forced-choice panels are never user-replaced.
	if not PauseToolkit.can_user_replace(_panel_id,
			_panel != null and _panel.visible, "craft", FORCED_PANELS):
		return
	if _panel.visible and _panel_id == "craft":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	if _panel_id in ["class", "summary"] and _panel.visible:
		return
	_open_panel("Backpack", "craft")
	_crafting_hotbar.build_craft_panel(_panel_box,
		_bag_lines(), CLASSES[_class_id]["title"],
		_owned_relic_titles())
	_add_relic_rows()
	# No recipes in matches (Micheal 2026-12-20
	# 03:51): Backpack is materials and relics only.
	# Recipes live at the farm tiki cooking yard.
	_panel_close()

## Tappable relic rows (Micheal 2026-12-20): clicking
## a relic in the bag shows its description.
func _add_relic_rows() -> void:
	var by_id := _relics_by_id()
	for id in _owned_relic_ids():
		var relic: Resource = by_id.get(str(id))
		if relic == null:
			continue
		var rid := str(id)
		var btn := _panel_button(
			"◆ %s" % str(relic.title), true,
			func() -> void: _show_relic_detail(rid))
		btn.name = "RelicRow_" + rid


func _relic_detail_text(relic_id: String) -> String:
	var relic: Resource = _relics_by_id().get(relic_id)
	if relic == null:
		return ""
	var row := _relic_row(relic)
	var lines: Array[String] = []
	lines.append(str(relic.title))
	var tag := str(row.get("tag", ""))
	if tag != "":
		lines.append("Synergy: " + tag.capitalize())
	lines.append(str(row.get("description", "")))
	var level := _relic_level(relic_id)
	if level > 1:
		lines.append("Level %d" % level)
	return "\n".join(lines)


func _show_relic_detail(relic_id: String) -> void:
	var relic: Resource = _relics_by_id().get(relic_id)
	if relic == null:
		return
	_open_panel(str(relic.title), "relic_detail")
	var label := Label.new()
	label.name = "RelicDetail"
	label.text = _relic_detail_text(relic_id)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 20)
	_panel_box.add_child(label)
	var back := _panel_button("Back", true,
		func() -> void:
			_panel_id = ""
			_toggle_craft_panel())
	back.custom_minimum_size = Vector2(0, 64)
	_panel_close()


func _toggle_skill_panel() -> void:
	# Forced-choice panels are never user-replaced.
	if not PauseToolkit.can_user_replace(_panel_id,
			_panel != null and _panel.visible, "skill", FORCED_PANELS):
		return
	if _panel.visible and _panel_id == "skill":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	if _panel_id in ["class", "summary"] and _panel.visible:
		return
	_open_panel("Skills  Lv%d" % _level, "skill")
	# Named passives, click for the guts: each row is a
	# button, the detail label under the list carries
	# numbers, caps, and cooldowns for the tapped passive.
	# Readout only, everything already applied, no spend.
	var detail_label := Label.new()
	detail_label.name = "PassiveDetail"
	detail_label.text = "Tap a passive for its guts."
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.add_theme_font_size_override("font_size", 18)
	_panel_box.add_child(detail_label)
	for lv in range(2, _level + 1):
		var row_lv := lv
		var btn := _panel_button("Lv%d %s" % [lv,
			AutoLevels.boost(_class_id, lv)], true,
			func() -> void:
				detail_label.text = "Lv%d %s\n%s" % [row_lv,
					AutoLevels.passive_name(_class_id, row_lv),
					AutoLevels.detail(_class_id, row_lv)])
		# Detail rides under the tapped row, never below
		# the fold where nobody reads it. Second connect:
		# the first lambda cannot capture btn before it
		# exists.
		btn.pressed.connect(func() -> void:
			var target := btn.get_index() + 1
			if detail_label.get_index() < btn.get_index():
				target -= 1
			_panel_box.move_child(detail_label, target)
			# Guts under the tapped row must be readable
			# without a manual scroll hunt (round 21).
			if _panel_scroll:
				_panel_scroll.ensure_control_visible\
					.call_deferred(detail_label))
	if _class_id == "monk":
		var pl := Label.new()
		pl.text = "Passive: Born Leather (leather armor inherent)"
		pl.add_theme_font_size_override("font_size", 20)
		_panel_box.add_child(pl)
	# Auto-level readout only: boosts above are already
	# applied, nothing here is a choice to spend.
	var rl := Label.new()
	var owned_relics := _owned_relic_titles()
	rl.text = "%s Relics (%d/%d active, %d locked): %s" % [CLASSES[_class_id]["title"], mini(_run_relics.size(), _meta.relic_cap()), _meta.relic_cap(), 5 - _meta.relic_cap(), ", ".join(owned_relics) if not owned_relics.is_empty() else "none yet"]
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rl.clip_text = true
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.add_theme_font_size_override("font_size", 20)
	_panel_box.add_child(rl)
	# Gear rows: weapon and armor now, next tier and
	# cost coming, Armory lock named (round 55).
	var gl := Label.new()
	gl.name = "GearLines"
	gl.text = "Gear:\n" + "\n".join(_gear_lines())
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gl.add_theme_font_size_override("font_size", 20)
	_panel_box.add_child(gl)
	# Active elixir + meal buffs (Micheal 08:36):
	# names, timers, effects, right in Skills.
	var buff_lines := _active_buff_lines()
	var bl := Label.new()
	bl.name = "ActiveBuffs"
	bl.text = "Buffs:\n" + ("\n".join(buff_lines)
		if not buff_lines.is_empty() else "none active")
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", 20)
	_panel_box.add_child(bl)
	_panel_close()

func _active_buff_lines() -> Array:
	var lines: Array = []
	var now := int(Time.get_unix_time_from_system())
	if _meta.active_food != "" and _meta.active_food_until > now:
		lines.append("🍽️ Meal (%s %s) %dm left" % [
			_meta.active_food_rarity, _meta.active_food,
			maxi(1, int(ceil((_meta.active_food_until - now) / 60.0)))])
	if _meta.battle_elixir_active():
		lines.append("🧪 Battle Elixir (%s) %dm left, +8%% damage, +8%% haste" % [
			_meta.active_elixir_rarity,
			maxi(1, int(ceil((_meta.active_elixir_until - now) / 60.0)))])
	if _meta.active_recipe != "" and _meta.active_recipe_until > now:
		var r := FarmRecipes.recipe(_meta.active_recipe)
		var icon := "🧪" if str(r.get("kind", "")) == "elixir" else "🍽️"
		lines.append("%s %s %dm left" % [icon,
			str(r.get("title", _meta.active_recipe)),
			maxi(1, int(ceil((_meta.active_recipe_until - now) / 60.0)))])
	return lines

func _toggle_pause_panel() -> void:
	# Esc / Android back / pause button must never
	# replace a forced choice (relic draft, nemesis).
	if not PauseToolkit.can_user_replace(_panel_id,
			_panel != null and _panel.visible, "pause", FORCED_PANELS):
		return
	if _panel.visible and _panel_id == "pause":
		_resume_from_pause()
		return
	_show_pause_panel()

func _show_pause_panel() -> void:
	_pause_toolkit.clear_origin()
	_open_panel("Paused", "pause")
	# Pause only: Resume, Settings, Main Menu (Micheal
	# 2026-12-19). Bag/Craft/Skills keep their own buttons.
	for entry in _pause_toolkit.pause_entries({
			"resume": _resume_from_pause,
			"settings": _show_settings_panel,
			"main_menu": func() -> void:
				_meta.save_meta()
				_panel.visible = false
				_panel_id = ""
				get_tree().paused = false
				get_tree().change_scene_to_file("res://game/hub.tscn")},
			[{"label": "Settings", "key": "settings"}],
			[{"label": "Main Menu", "key": "main_menu"}]):
		_panel_button(str(entry[0]), true, entry[1])

## Resume only hides the panel: _process flips tree.paused
## and snaps facing to the look direction on that tick.
func _resume_from_pause() -> void:
	_pause_toolkit.clear_origin()
	_panel.visible = false
	_panel_id = ""
	# A press that began inside the menu never fires on
	# the first unpaused frame.
	if _touch: _touch.release_all()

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
	# Meals 20, elixirs 60 (Micheal 2026-12-19): act changes
	# and death keep both while time runs. Only loadout meal
	# affix is act-scoped, and _apply_food_buff re-derives it.
	_apply_food_buff()
	_apply_elixir_buff()
	_apply_recipe_buff()
	_legacy_meal_damage = 0.0
	_legacy_meal_heal = 0.0
	_legacy_meal_haste = 0.0
	_clear_class_zones()
	_star_timer = 8.0
	_break_player_stealth()
	_phantom_veil = 0.0
	_apply_player_stealth_visual()
	_healer_grace = 0

func _consumable_damage_bonus() -> float:
	return _meal_damage_bonus + _elixir_damage_bonus \
		+ _recipe_damage_bonus + _legacy_meal_damage


## Healing bonus every consumable heal reads: food,
## recipe, elixir affixes, legacy meal. One fold.
func _consumable_heal_bonus() -> float:
	return _meal_heal_bonus + _recipe_heal_bonus \
		+ _elixir_heal_bonus + _legacy_meal_heal

## "of_embers +16%" -> 0.16. Unknown or empty affix -> 0.
func _affix_pct(affix: String) -> float:
	var at := affix.find("+")
	if at < 0:
		return 0.0
	return float(affix.substr(at + 1).trim_suffix("%")) / 100.0

## Tiered food buff, matches only, until its clock ends.
func _apply_food_buff() -> void:
	if _meta.active_food != "" \
			and int(Time.get_unix_time_from_system()) >= _meta.active_food_until:
		_meta.active_food = ""
		_meta.active_food_rarity = "grey"
		_meta.active_food_affixes = []
		_meta.save_meta()
	var e := Foods.effect(_meta.active_food, _meta.active_food_affixes)
	_meal_damage_bonus = float(e["damage"])
	_meal_heal_bonus = float(e["heal"])
	_meal_haste = float(e["haste"])

## Battle elixir buff from the persistent clock. Expired
## elixirs clear; death never does.
func _apply_elixir_buff() -> void:
	if _meta.battle_elixir_active():
		_elixir_damage_bonus = float(
			FarmRecipes.BATTLE_EFFECT["damage"])
		_elixir_haste = float(
			FarmRecipes.BATTLE_EFFECT["haste"])
		_elixir_heal_bonus = 0.0
		for a in _meta.active_elixir_affixes:
			_elixir_damage_bonus += float(a.get("damage", 0.0))
			_elixir_haste += float(a.get("haste", 0.0))
			_elixir_heal_bonus += float(a.get("heal", 0.0))
	else:
		if _meta.active_elixir_until > 0:
			_meta.clear_battle_elixir()
			_meta.save_meta()
		_elixir_damage_bonus = 0.0
		_elixir_haste = 0.0
		_elixir_heal_bonus = 0.0

## Farm recipe buff from the persistent clock. Expired
## recipes clear on expiry; death keeps them.
## Buff icons top right (Micheal 2026-12-19): active
## food, battle elixir, and recipe buffs as icon +
## minutes remaining chips beside premium and shards.
## Buff clock expiry inside an act: re-derive every
## consumable buff the second its clock ends, not at
## act change. Round fifteen fixed food only; elixir
## and recipe bonuses kept paying after their chips
## hid (round seventeen).
## Food/elixir buffs freeze while a match is paused
## (Micheal 2026-12-20): pause means pause. Wall
## expiry shifts forward by the paused duration each
## frame, so remaining time and chips hold still.
## Only buffs still active shift; an expired buff is
## never resurrected. Farm, hub, and closed time keep
## the plain wall clock, unchanged.
func _freeze_buff_clocks(paused_now: bool,
		wall_now: float) -> void:
	if not paused_now or _meta == null:
		_buff_pause_last = 0.0
		_buff_pause_frac = 0.0
		return
	if _buff_pause_last <= 0.0:
		_buff_pause_last = wall_now
		return
	var shift := wall_now - _buff_pause_last \
		+ _buff_pause_frac
	_buff_pause_last = wall_now
	if shift < 1.0:
		_buff_pause_frac = maxf(shift, 0.0)
		return
	var whole := int(shift)
	_buff_pause_frac = shift - float(whole)
	var moved := false
	if _meta.active_food != "" \
			and _meta.active_food_until > int(wall_now) - whole:
		_meta.active_food_until += whole
		moved = true
	if _meta.active_elixir_until > int(wall_now) - whole:
		_meta.active_elixir_until += whole
		moved = true
	if _meta.active_recipe != "" \
			and _meta.active_recipe_until > int(wall_now) - whole:
		_meta.active_recipe_until += whole
		moved = true
	if moved:
		_meta.save_meta()

func _tick_buff_expiry() -> void:
	var now := int(Time.get_unix_time_from_system())
	var expired := false
	if _meta.active_food != "" \
			and now >= _meta.active_food_until:
		_apply_food_buff()
		expired = true
	if _meta.active_elixir_until > 0 \
			and now >= _meta.active_elixir_until:
		_apply_elixir_buff()
		expired = true
	if _meta.active_recipe != "" \
			and now >= _meta.active_recipe_until:
		_apply_recipe_buff()
		expired = true
	if expired:
		_recompute_stats(false)
	_auto_eat_brought_meal()

func _buff_chips() -> Array:
	var chips: Array = []
	var now := int(Time.get_unix_time_from_system())
	if _meta.active_food != "" and _meta.active_food_until > now:
		var left: int = _meta.active_food_until - now
		chips.append("🍽️ %dm" % maxi(1,
			int(ceil(left / 60.0))))
	if _meta.battle_elixir_active():
		var left2: int = _meta.active_elixir_until - now
		chips.append("🧪 %dm" % maxi(1,
			int(ceil(left2 / 60.0))))
	if _meta.active_recipe != "" and _meta.active_recipe_until > now:
		var r := FarmRecipes.recipe(_meta.active_recipe)
		# Meal dinner set, elixir flask, no stray diamond
		# (Micheal 07:17). Recipe kind decides, not bread.
		var chip_icon := "🧪" if str(r.get("kind", "")) == "elixir" else "🍽️"
		chips.append("%s %dm" % [chip_icon,
			maxi(1, int(ceil((_meta.active_recipe_until - now) / 60.0)))])
	return chips

func _apply_recipe_buff() -> void:
	if _meta.active_recipe != "" \
			and int(Time.get_unix_time_from_system()) \
				>= _meta.active_recipe_until:
		_meta.active_recipe = ""
		_meta.active_recipe_synergy = false
		_meta.active_recipe_rarity = "grey"
		_meta.active_recipe_affixes = []
		_meta.save_meta()
	var e := FarmRecipes.effect(_meta.active_recipe,
		_meta.active_recipe_synergy, _meta.active_recipe_affixes)
	_recipe_damage_bonus = float(e["damage"])
	_recipe_heal_bonus = float(e["heal"])
	_recipe_haste = float(e["haste"])

## One food buff at a time, this act: eating replaces the old affix.
func _apply_meal() -> void:
	_legacy_meal_damage = 0.0
	_legacy_meal_heal = 0.0
	_legacy_meal_haste = 0.0
	var pct := _affix_pct(_meta.meal_affix)
	if _meta.meal_affix.begins_with("of_embers") or _meta.meal_affix.begins_with("of_thorns") or _meta.meal_affix.begins_with("of_ash"):
		_legacy_meal_damage = pct
	elif _meta.meal_affix.begins_with("of_haste"):
		_legacy_meal_haste = pct
	elif _meta.meal_affix.begins_with("of_fortune"):
		_legacy_meal_damage = pct * 0.5
		_legacy_meal_heal = pct * 0.5
	else:
		_legacy_meal_heal = pct
	_heal_player(_max_health * 0.2)
	_show_toast("Meal buff this act: %s." % (
		_meta.meal_affix if _meta.meal_affix != "" else "healing only"))
	_panel.visible = false

## Battle elixir: BATTLE_EFFECT damage/haste, heal 30%, on the
## elixir clock (60 min, ad triples to 180). Every potion
## is a battle elixir; drinking again refreshes, never stacks.
## of_the_furnace meal affix raises the heal, cap after multiplier
## is the health bar itself.
func _apply_potion() -> void:
	var started: Dictionary = _meta.start_battle_elixir()
	_meta.save_meta()
	_apply_elixir_buff()
	_recompute_stats(false)
	_heal_player(_max_health * 0.3
		* (1.0 + _consumable_heal_bonus()))
	_show_toast("%s battle elixir: affixes ride damage/haste, heal. %s" % [FarmRecipes.item_label({"rarity": _meta.active_elixir_rarity, "affixes": _meta.active_elixir_affixes}),
		"180 min (ad tripled)" if bool(started.get("extended", false))
		else "60 min"])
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
		if not _meta.loadout_potion_items.is_empty():
			var item: Dictionary = _meta.loadout_potion_items.pop_front()
			_meta.active_elixir_rarity = str(item.get("rarity", "grey"))
			_meta.active_elixir_affixes = item.get("affixes", [])
		_start_consumable_gcd()
		_apply_potion()
	elif kind == "meal":
		_start_consumable_gcd()
		_apply_meal()

func _toggle_bag_panel() -> void:
	# Forced-choice panels are never user-replaced.
	if not PauseToolkit.can_user_replace(_panel_id,
			_panel != null and _panel.visible, "bag", FORCED_PANELS):
		return
	if _panel.visible and _panel_id == "bag":
		_pause_toolkit.origin = ""
		_panel.visible = false
		_panel_id = ""
		return
	_open_panel("Bag", "bag")
	# Materials found this run only, never recipes
	# (Micheal 2026-12-19). Recipe uses live in Backpack.
	_crafting_hotbar.build_bag_panel(
		_bag_lines(), _panel_button)
	_add_relic_rows()
	_panel_close()

## Endless center shop (round eighty-eight): shard
## shop lives at the shrine in Endless, gems buy
## staying alive longer. Ready light green exactly
## when buyable now.
func _endless_shop_refresh() -> void:
	var origin: String = str(_pause_toolkit.origin)
	_toggle_use_panel()
	_pause_toolkit.origin = origin
	_toggle_use_panel()

func _endless_shop_row(text: String, enabled: bool,
		action: Callable) -> void:
	var btn := _panel_button(text, enabled, action)
	if enabled:
		btn.modulate = Color(0.55, 1.0, 0.6)

func _endless_shop_rows() -> void:
	var prices: Dictionary = EndlessMode.GEM_PRICES
	var leave_btn := _panel_button(
		"Leave Endless - keep everything", true,
		_endless_leave_run)
	leave_btn.modulate = Color(0.55, 1.0, 0.6)
	var mastery: bool = _meta.has_unlock("shrine_mastery")
	var heal_cost := 0 if mastery else int(
		prices["shrine_heal"])
	_endless_shop_row("Shrine heal full (%s)" % (
		"Shrine Mastery" if mastery else "%d gems" % heal_cost),
		_player_health.health < _max_health
		and _meta.gems >= heal_cost,
		_endless_buy.bind("shrine_heal"))
	var damaged := false
	var dead_turret := false
	for turret in _endless_turrets:
		if not is_instance_valid(turret):
			continue
		if turret.alive and turret.health_node.health \
				< turret.health_node.max_health:
			damaged = true
		if not turret.alive:
			dead_turret = true
	if _meta.endless_turrets_unlocked:
		_endless_shop_row("Repair turrets (%d gems)" % int(
			prices["turret_repair"]),
			damaged and _meta.gems >= int(
				prices["turret_repair"]),
			_endless_buy.bind("turret_repair"))
		var rebuild_cost := EndlessMode.turret_rebuild_cost(
			_endless_rebuilds)
		_endless_shop_row(
			"Rebuild turret (%d gems)" % rebuild_cost,
			dead_turret and _meta.gems >= rebuild_cost,
			_endless_buy.bind("turret_rebuild"))
	_endless_shop_row("Reroll center relic (%d gems)" % int(
		prices["relic_reroll"]),
		not _endless_reroll_next and _meta.gems >= int(
			prices["relic_reroll"]),
		_endless_buy.bind("relic_reroll"))
	_endless_shop_row(
		"Delay next rival respawn +15s (%d gems)" % int(
			prices["respawn_delay"]),
		_endless_respawn_delay_next <= 0.0
		and _meta.gems >= int(prices["respawn_delay"]),
		_endless_buy.bind("respawn_delay"))
	_endless_shop_row(
		"Expand safe zone 60s (%d gems)" % int(
			prices["safe_expand"]),
		not _endless_safe_expanded()
		and _meta.gems >= int(prices["safe_expand"]),
		_endless_buy.bind("safe_expand"))
	_endless_shop_row("Revive companion (%d gems)" % int(
		prices["companion_revive"]),
		_endless_companion_down and _meta.gems >= int(
			prices["companion_revive"]),
		_endless_buy.bind("companion_revive"))
	_endless_shop_row("Bandage (%d shards)" % int(
		EndlessMode.SHARD_PRICES["bandage"]),
		_meta.shards >= int(
			EndlessMode.SHARD_PRICES["bandage"]),
		_endless_buy.bind("bandage"))
	_endless_shop_row("Cooked meat (%d shards)" % int(
		EndlessMode.SHARD_PRICES["cooked_meat"]),
		_meta.shards >= int(
			EndlessMode.SHARD_PRICES["cooked_meat"]),
		_endless_buy.bind("cooked_meat"))

func _endless_buy(id: String) -> void:
	var prices: Dictionary = EndlessMode.GEM_PRICES
	match id:
		"bandage", "cooked_meat":
			var cost := int(EndlessMode.SHARD_PRICES[id])
			if _meta.shards < cost:
				return
			_meta.shards -= cost
			_meta.save_meta()
			_bag.add(_items[id], 1)
			_show_toast("Bought %s." % id.replace("_", " "))
		"turret_rebuild":
			var rcost := EndlessMode.turret_rebuild_cost(
				_endless_rebuilds)
			if not _meta.spend_gems(rcost):
				return
			for turret in _endless_turrets:
				if is_instance_valid(turret) \
						and not turret.alive:
					turret.set_meta("death_handled", false)
					turret.health_node.health = \
						turret.health_node.max_health
					turret.global_position = \
						_endless_turret_pos(int(turret.get_meta(
							"endless_turret_slot", 0)))
					turret.visible = true
					_enable_body(turret)
					turret.refresh_label()
					_ring(turret.global_position
						+ Vector3(0, 0.4, 0),
						Color(0.45, 1.0, 0.65), 2.5)
					break
			_endless_rebuilds += 1
			_show_toast("Turret rebuilt.")
		_:
			var cost := int(prices.get(id, 0))
			if id == "shrine_heal" and _meta.has_unlock(
					"shrine_mastery"):
				cost = 0
			if cost > 0 and not _meta.spend_gems(cost):
				return
			match id:
				"shrine_heal":
					_heal_player(_max_health)
					_health = _player_health.health
					_ring(_player.global_position
						+ Vector3(0, 0.4, 0),
						Color(0.55, 1.0, 0.65), 3.0)
					_show_toast("Shrine heal.")
				"turret_repair":
					for turret in _endless_turrets:
						if is_instance_valid(turret) \
								and turret.alive:
							turret.health_node.health = \
								turret.health_node.max_health
							turret.refresh_label()
					_show_toast("Turrets repaired.")
				"relic_reroll":
					_endless_reroll_next = true
					_show_toast("Center relic rerolled.")
				"respawn_delay":
					_endless_respawn_delay_next = 15.0
					_show_toast(
						"Next rival respawn delayed.")
				"safe_expand":
					_endless_safe_expand_until = \
						GameClock.now() \
						+ EndlessMode.SAFE_EXPAND_SECONDS
					_show_toast("Safe zone expanded.")
				"companion_revive":
					_endless_companion_down = false
					_show_toast("Companion back up.")
	_endless_shop_refresh()

## Leave at the center, keep everything (Micheal
## approved the shape): settlement rides the
## extracted path, never the death path.
func _endless_leave_run() -> void:
	if _run_over:
		return
	_endless_leave = true
	_extracted = true
	_collect_all_xp_orbs()
	_panel.visible = false
	_panel_id = ""
	_end_run(false)


func _toggle_use_panel() -> void:
	# Forced-choice panels are never user-replaced.
	if not PauseToolkit.can_user_replace(_panel_id,
			_panel != null and _panel.visible, "use", FORCED_PANELS):
		return
	if _panel.visible and _panel_id == "use":
		_pause_toolkit.origin = ""
		# Save scroll before close so the toggle-twice
		# refresh reopens at the same rows.
		if _panel_scroll != null:
			_panel_scroll_by_id[_panel_id] = \
				_panel_scroll.scroll_vertical
		_panel.visible = false
		_panel_id = ""
		return
	if _panel_id in ["class", "summary"] and _panel.visible:
		return
	# Endless shard shop lives at the center shrine.
	if _endless and _started and not _endless_at_center():
		_show_toast("Shrine shop is at the center.")
		return
	if true:
		_open_panel("Endless Shrine - Day %d - Shards: %d - Gems: %d" % [_endless_day, _shards(), _meta.gems] if _endless else "Store - Soul Shards: %d" % _shards(), "use")
		if _endless:
			_endless_shop_rows()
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
			var afford: bool = not owned and feat_ok and _shards() >= int(info["cost"])
			var store_btn := _panel_button("%s (%d shards): %s%s" % [info["title"], info["cost"],
				info["desc"], "  owned" if owned else "  [Beat %s]" % ["Normal", "Hard", "Hell"][feat_tier] if not feat_ok else ""],
				afford, _buy_unlock.bind(id))
			if afford:
				store_btn.modulate = Color(0.55, 1.0, 0.6)
			elif owned:
				store_btn.modulate = Color(1.0, 0.85, 0.45)
		# Permanent legendary forge (Armory): one armor +
		# one weapon per owned class, fur/jewels/gold/shards.
		if _armory_owned():
			var owned_classes: Array = []
			for row in _archetype_rows():
				if bool(row["owned"]):
					owned_classes.append(str(row["id"]))
			for row in _archetype_rows():
				if not bool(row["owned"]):
					continue
				for slot in PermanentLegendary.SLOTS:
					var price: Dictionary = \
						PermanentLegendary.cost(slot)
					var verdict := PermanentLegendary.can_forge(
						{"wolf_fur": _meta.wolf_fur,
						"jewels": _meta.gems, "gold": _meta.gold,
						"shards": _shards(), "armory": true,
						"owned_classes": owned_classes,
						"forged": _meta.legendary_gear},
						str(row["id"]), slot)
					var forged: bool = _meta.legendary_gear.get(
						str(row["id"]), {}).has(slot)
					var forge_btn := _panel_button(
						"Legendary %s %s (%d fur, %d jewels, %d gold, %d shards)%s" % [
						row["title"], slot, int(price["wolf_fur"]),
						int(price["jewels"]), int(price["gold"]),
						int(price["shards"]),
						"  forged" if forged else ""],
						bool(verdict.get("ok", false)),
						_forge_legendary.bind(str(row["id"]), slot))
					if forged:
						forge_btn.modulate = Color(1.0, 0.85, 0.45)
					elif bool(verdict.get("ok", false)):
						forge_btn.modulate = Color(0.55, 1.0, 0.6)
	_panel_close()

func _forge_legendary(class_id: String, slot: String) -> void:
	var owned_classes: Array = []
	for row in _archetype_rows():
		if bool(row["owned"]):
			owned_classes.append(str(row["id"]))
	var result: Dictionary = _meta.forge_legendary(class_id, slot,
		owned_classes, _rng, true)
	if bool(result.get("ok", false)):
		_show_toast("Forged: %s" % str(result["piece"]["title"]))
		_recompute_stats(false)
	else:
		_show_toast("Cannot forge: %s" % str(
			result.get("reason", "")))
	# Rows re-derive after the spend (round 27): the
	# forged row stayed lit and siblings kept
	# pre-spend affordability. Same origin-preserving
	# rebuild as _buy_unlock.
	var origin: String = str(_pause_toolkit.origin)
	_toggle_use_panel()
	_pause_toolkit.origin = origin
	_toggle_use_panel()

## Active relics: this run's five. Another class shows only
## its one prestige kept relic. Old forever-collections are
## archived in meta.class_relics, inactive.
func _owned_relic_ids(class_id: String = "") -> Array:
	# Display union (Micheal 2026-12-20): earned collection
	# plus active run relics. Second earned relic was
	# invisible while pending Act 2 / swapped out because
	# display read run list only. Effects stay run-only.
	var owner := _class_id if class_id == "" else class_id
	var out: Array = []
	for id in _meta.relics_for_class(owner):
		if str(id) not in out: out.append(str(id))
	if owner == _class_id:
		for id in _run_relics:
			if str(id) not in out: out.append(str(id))
	# Owned cap five: card never shows a sixth.
	return out.slice(0, _meta.OWNED_RELIC_CAP)

## One relic data row for the draft toolkit panels:
## game data (tag, level, alignment) in, render out.
func _relic_row(relic: Resource, aligned: bool = false) -> Dictionary:
	var row := RelicDraftToolkit.row(relic.id, relic.title, RelicSynergy.tag_of(relic.id), relic.description, _relic_level(relic.id), aligned)
	# Swap/retain choices see the affix riding the relic.
	var affix_labels: Array[String] = []
	for affix in _run_affixes_for(relic.id):
		affix_labels.append(GearAffixes.label(affix)
			+ (" (dormant: wrong class)"
				if bool(affix.get("dormant", false))
				else ""))
	if not affix_labels.is_empty():
		row["description"] = "%s\n%s" % [
			"\n".join(affix_labels),
			str(row["description"])]
	# Mastery upgrade info lives at the farm Shop
	# workstation only (Micheal 2026-12-25).
	return row

## Affix list riding one run relic (mastery: up to
## three, defense/offense/synergy).
func _run_affixes_for(relic_id: String) -> Array:
	var raw: Variant = _run_relic_affixes.get(
		relic_id, [])
	if raw is Array:
		return raw
	if raw is Dictionary \
			and str(raw.get("affix_id", "")) != "":
		return [raw]
	return []

func _all_run_affixes() -> Array:
	var out: Array = []
	for id in _run_relic_affixes:
		for affix in _run_affixes_for(str(id)):
			if not bool(affix.get("dormant", false)):
				out.append(affix)
	return out

## Mastery entry behind a run relic: vault copy when
## equipped, class mastery otherwise.
func _mastery_entry_for(relic_id: String) -> Dictionary:
	for entry in _meta.vault_equipped_for(_class_id):
		if str(entry["id"]) == relic_id:
			return {"level": int(entry["level"]),
				"xp": 0, "affixes": entry["affixes"]}
	return _meta.mastery_entry(_class_id, relic_id)

func _owned_relic_titles() -> Array:
	var titles := RelicDraftToolkit.owned_titles(_relics.map(func(r): return _relic_row(r)), _owned_relic_ids())
	return titles

func _relic_level(relic_id: String) -> int:
	return int(_mastery_entry_for(relic_id)["level"])

func _owned_relic_lines() -> Array:
	var rows: Array = []
	var by_id := _relics_by_id()
	for id in _owned_relic_ids():
		var relic: Resource = by_id.get(str(id))
		if relic != null:
			rows.append(_relic_row(relic))
	return RelicDraftToolkit.owned_lines(rows)

func _sync_relic_tree() -> void:
	for relic in _relics:
		if relic.id in _run_relics:
			_skill_tree.grant(relic)
		else:
			_skill_tree.revoke(relic.id)
	_recompute_stats(false)

## Run start: Act 1 clean (Micheal 2026-12-20), no
## relics at match start. Earned relics are kept,
## period (04:50): they wait and join at Act 2,
## active cap five, collection never deleted.
func _restore_owned_relics() -> void:
	# All relics stay on character always, every act
	# incl Act1 new match (Micheal 2026-12-20 05:38,
	# supersedes Act1 clean). Max five active, choice
	# to change when over five via swap draft.
	_meta.migrate_legacy_relics(_class_id)
	_run_relics = []
	_run_relic_affixes = {}
	_kept_relic_pending = true
	_grant_kept_relic()

## Act 2 entry: every earned relic joins, cap five active.
func _grant_kept_relic() -> void:
	if not _kept_relic_pending:
		return
	_kept_relic_pending = false
	# Owned vault relics equip first (player chose
	# them at the Shop), class collection fills the
	# active cap after. Synergy affix sleeps when the
	# origin class is not the wearing class.
	for entry in _meta.vault_equipped_for(_class_id):
		if _run_relics.size() >= _meta.relic_cap():
			break
		var vid := str(entry["id"])
		if vid in _run_relics:
			continue
		_run_relics.append(vid)
		var vault_affixes: Array = []
		for affix in entry["affixes"]:
			var copy: Dictionary = affix.duplicate()
			if str(copy.get("kind", "")) == "synergy" \
					and str(entry["origin"]) != _class_id:
				copy["dormant"] = true
			vault_affixes.append(copy)
		_run_relic_affixes[vid] = vault_affixes
	var earned: Array = _meta.relics_for_class(_class_id)
	var kept: Dictionary = _meta.kept_relic_for(_class_id)
	if not kept.is_empty() \
			and str(kept["id"]) not in earned:
		earned.append(str(kept["id"]))
	for id in earned:
		if _run_relics.size() >= _meta.relic_cap():
			break
		if str(id) in _run_relics:
			continue
		_run_relics.append(str(id))
		_run_relic_affixes[str(id)] = \
			_meta.mastery_affixes(_class_id, str(id))
		_meta.record_class_relic(_class_id, str(id))
	_sync_relic_tree()

## Grant into the run, cap five active, unique. Earned
## is kept: recorded to meta and saved at earn time.
func _relic_luck() -> float:
	# Luck/grind shaping: prestige and act depth bend the
	# grey-heavy table a little, never guarantee rarity.
	return clampf(float(_meta.prestige_tier()) * 0.1
		+ float(act) * 0.05, 0.0, 1.0)

func _grant_relic(relic: Resource,
		affix: Dictionary = {}) -> bool:
	if relic == null or relic.id in _run_relics \
			or _run_relics.size() >= _meta.relic_cap():
		return false
	_run_relics.append(relic.id)
	if relic.id in _meta.relics_for_class(_class_id):
		# Re-draft of an owned relic reactivates it;
		# mastery affixes are never overwritten by a
		# fresh roll.
		_run_relic_affixes[relic.id] = \
			_meta.mastery_affixes(_class_id, relic.id)
	else:
		var rolled: Dictionary = \
			GearAffixes.clean(affix) \
			if not affix.is_empty() \
			else GearAffixes.roll(_rng, _relic_luck())
		_run_relic_affixes[relic.id] = \
			RelicMastery.merge_affix([], rolled)
		_meta.record_class_relic(_class_id,
			relic.id, rolled)
	_meta.save_meta()
	_sync_relic_tree()
	return true

func _remove_run_relic(relic_id: String) -> bool:
	if relic_id not in _run_relics:
		return false
	_run_relics.erase(relic_id)
	_run_relic_affixes.erase(relic_id)
	_sync_relic_tree()
	return true

## Double options, synergy aligned (Micheal): two random
## relics, first aligned to class tag or a tag already owned.
func _draw_relic_options() -> Array:
	var pool := RelicDraftToolkit.draft_pool(_relics.map(func(r): return r.id), _run_relics)
	var rng := RandomNumberGenerator.new()
	rng.seed = RunConfig.derive_seed(run_seed, act) + 31337 \
		+ _run_relics.size() * 104729 + _meta.runs * 7919 + hash(_class_id) \
		+ (_endless_day * 104729 if _endless else 0) \
		+ (999983 if _endless and _endless_reroll_next else 0)
	if _endless:
		_endless_reroll_next = false
	var ids := RelicSynergy.draw_two_options(pool, _run_relics, _class_id, rng)
	var by_id := _relics_by_id()
	var out: Array = []
	_relic_option_affixes = []
	for id in ids:
		out.append(by_id[str(id)])
		_relic_option_affixes.append(GearAffixes.roll(
			rng, _relic_luck()))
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
	_open_panel(RelicDraftToolkit.draft_title(_run_relics.size(), _meta.relic_cap()), "relic")
	_panel.offset_top = -250.0
	_panel.offset_bottom = 250.0
	_relic_reveal = DraftReveal.new()
	add_child(_relic_reveal)
	_relic_reveal.reduced_motion = _settings_res != null \
		and bool(_settings_res.reduce_motion)
	_relic_reveal.start(_relic_options.size())
	var class_tag := str(RelicSynergy.ARCHETYPE_TAG.get(_class_id, ""))
	var tag_counts := RelicSynergy.count_tags(_run_relics)
	var rows: Array = []
	for i in _relic_options.size():
		var r: Resource = _relic_options[i]
		var row := _relic_row(r, RelicDraftToolkit.is_aligned(
			RelicSynergy.tag_of(r.id), class_tag, tag_counts))
		if i < _relic_option_affixes.size():
			row["description"] = "%s\n%s" % [
				GearAffixes.label(_relic_option_affixes[i]),
				str(row["description"])]
		rows.append(row)
	_relic_cards = RelicDraftToolkit.build_draft_panel(rows, _panel_button, _choose_relic_option, _finish_relic_screen)

func _choose_relic_option(index: int) -> void:
	if index < 0 or index >= _relic_options.size():
		return
	if _relic_reveal and not _relic_reveal.all_revealed():
		# Cards are invisible mid-stagger; a tap there
		# chose a relic unseen. DraftReveal.pick already
		# refused this; the choose path force-ticked past.
		return
	var relic: Resource = _relic_options[index]
	var affix: Dictionary = _relic_option_affixes[index] \
		if index < _relic_option_affixes.size() else {}
	if str(affix.get("rarity", "")) == "green":
		# Uncommon affix PICK: choose one defense affix.
		_pending_relic_affix = affix
		_open_panel("Uncommon: pick a defense affix", "relic_affix")
		for affix_id in GearAffixes.roll_affix_options(
				_rng, "green", 3):
			var option := GearAffixes.affix_of("green",
				str(affix_id))
			_panel_button("%s (%s)" % [str(option["title"]),
				GearAffixes.effect_text(option)], true,
				_pick_relic_affix.bind(relic, str(affix_id)))
		return
	_pending_relic_affix = affix
	if _earn_relic(relic, affix):
		_finish_relic_screen()
		return
	# Owned five: swap/delete one owned for the new.
	_open_panel(RelicDraftToolkit.swap_title(relic.title, relic.description), "relic_swap")
	var by_id := _relics_by_id()
	var rows := _owned_relic_ids().filter(func(id): return by_id.has(str(id))).map(func(id): return _relic_row(by_id[str(id)]))
	RelicDraftToolkit.build_swap_panel(rows, relic.title, _panel_button, _swap_relic.bind(relic.id), _finish_relic_screen)

func _pick_relic_affix(relic: Resource,
		affix_id: String) -> void:
	var picked := GearAffixes.pick_affix("green", affix_id)
	if not bool(picked.get("ok", false)):
		return
	_pending_relic_affix = picked
	if _earn_relic(relic, picked):
		_finish_relic_screen()
		return
	_open_panel(RelicDraftToolkit.swap_title(relic.title,
		relic.description), "relic_swap")
	var by_id := _relics_by_id()
	var rows := _owned_relic_ids().filter(
		func(id): return by_id.has(str(id))).map(
		func(id): return _relic_row(by_id[str(id)]))
	RelicDraftToolkit.build_swap_panel(rows, relic.title,
		_panel_button, _swap_relic.bind(relic.id),
		_finish_relic_screen)

## Earn into owned five; activate if a slot is open.
## False only when owned is full and new is sixth:
## caller offers swap/delete over the owned five.
func _earn_relic(relic: Resource,
		affix: Dictionary = {}) -> bool:
	if relic.id in _owned_relic_ids():
		if _run_relics.size() < _meta.relic_cap():
			_grant_relic(relic, affix)
		return true
	if _owned_relic_ids().size() >= _meta.OWNED_RELIC_CAP:
		return false
	_meta.record_class_relic(_class_id, relic.id, affix)
	_meta.save_meta()
	if _run_relics.size() < _meta.relic_cap():
		_grant_relic(relic, affix)
	if _meta.has_unlock("shrine_mastery"):
		_heal_player(_max_health)
	_show_toast("OK: %s gained." % relic.title)
	return true

func _swap_relic(old_id: String, new_id: String) -> void:
	var was_active := old_id in _run_relics
	_remove_run_relic(old_id)
	_meta.replace_class_relic(_class_id, old_id, new_id,
		_pending_relic_affix)
	_meta.save_meta()
	if was_active or _run_relics.size() < _meta.relic_cap():
		_grant_relic(_relics_by_id()[new_id], _pending_relic_affix)
	# Shrine Mastery heals on the swap path too, not only
	# the under-cap take (Micheal 2026-12-19).
	if _meta.has_unlock("shrine_mastery"):
		_heal_player(_max_health)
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
## Extract after Act 4 (no Apex): same Act 4
## victory law as the portal, relic draft then retain one,
## then the run ends extracted. Never a bare _end_run that
## skips the retain choice and leaves _extracted dead.
func _extract_run() -> void:
	NemesisAct5.choose(
		{"act4_cleared": true, "act": act,
		"rivals": _meta.rival_state,
		"difficulty": _meta.difficulty,
		"banked_shards": _meta.shards}, "extract")
	_extracted = true
	_collect_all_xp_orbs()
	_panel.visible = false
	_panel_id = ""
	# Relic draft already paid at Act 4 clear; extract
	# goes straight to retain-one, never a second draft.
	_show_retain_screen()

func _show_retain_screen() -> void:
	_open_panel(RelicDraftToolkit.retain_title(str(CLASSES[_class_id]["title"])), "relic_retain")
	var by_id := _relics_by_id()
	var rows := _run_relics.filter(func(id): return by_id.has(str(id))).map(func(id): return _relic_row(by_id[str(id)]))
	RelicDraftToolkit.build_retain_panel(rows, _panel_button, _retain_choice, func() -> void: _end_run(true))

func _retain_choice(relic_id: String) -> void:
	var kept: Dictionary = _meta.retain_relic(_class_id, relic_id)
	var retain_affixes := _run_affixes_for(relic_id)
	_meta.relic_affixes[_class_id] = \
		GearAffixes.clean(retain_affixes[0]) \
		if not retain_affixes.is_empty() else {}
	_meta.save_meta() # victory saved: death cannot take it now
	_show_toast("Retained %s Lv%d for %s." % [
		str(_relics_by_id()[relic_id].title),
		int(kept.get("level", 1)), CLASSES[_class_id]["title"]])
	var week: String = _meta.week_key_now()
	if _meta.weekly_upgrade_available(week) \
			and int(kept.get("level", 1)) < RelicSynergy.RELIC_LEVEL_CAP:
		var title := str(_relics_by_id()[relic_id].title)
		_open_panel(RelicDraftToolkit.upgrade_title(title, int(kept.get("level", 1))), "relic_upgrade")
		RelicDraftToolkit.build_upgrade_panel(title, _panel_button, func() -> void:
				var lvl: int = _meta.upgrade_kept_relic(_class_id, week)
				_meta.save_meta()
				_show_toast("Upgraded to Lv%d. Next upgrade next week." % lvl)
				_end_run(true),
			func() -> void: _end_run(true))
	else:
		_end_run(true)

func _buy_archetype(id: String) -> void:
	# Week boundary first: stale shards never buy a
	# class after the reset (round fifteen).
	_meta.apply_weekly_season(-1, true)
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
	if _meta.buy_unlock(id, true):
		var reveal := UnlockReveal.new()
		add_child(reveal)
		reveal.trigger(id, str(Meta.UNLOCKS[id]["title"]))
		reveal.finished.connect(reveal.queue_free)
		_show_toast("Unlocked %s" % Meta.UNLOCKS[id]["title"])
		_recompute_stats(false)
	var origin: String = str(_pause_toolkit.origin)
	_toggle_use_panel()
	_pause_toolkit.origin = origin
	_toggle_use_panel()

func _consumable_ready() -> bool:
	return GameClock.ready(_consumable_ready_at)

func _start_consumable_gcd() -> void:
	_consumable_ready_at = GameClock.deadline(HealRules.GCD_SECONDS)
	if _hotbar and _hotbar.has_method("start_gcd"):
		_hotbar.start_gcd()

func _use_bandage() -> void:
	if _menu_paused():
		return
	if not _consumable_ready():
		_show_toast("Consumable cooldown.")
		return
	if _player_health.health >= _max_health:
		_show_toast("Full HP. Bandage saved.")
		return
	if _bag.remove("bandage", 1):
		_start_consumable_gcd()
		var heal_mult := 1.0 + _effect("heal_mult") + _effect("bandage_mult") + _consumable_heal_bonus() + (0.5 if _class_id == "healer" else 0.0)
		_heal_player(HealRules.bandage_heal(_max_health, heal_mult))
		_show_toast("Bandaged +20%.")
	_panel.visible = false

func _use_cooked_meat() -> void:
	if _menu_paused():
		return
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
	var heal_mult := 1.0 + _effect("heal_mult") + _consumable_heal_bonus()
	_heal_player(HealRules.meat_tick(_max_health, step, heal_mult))

## L9 HoT tier: passive HP regen per second, same rate
## rivals tick in the rival tick toolkit. Bypasses the
## healing scoreboard on purpose: regen is not healing
## done, it is the body knitting. Dead stays dead.
func _tick_hp_regen(delta: float) -> void:
	var rate := _effect("hp_regen")
	if rate <= 0.0 or _player_health.health <= 0.0:
		return
	_player_health.health = minf(_max_health,
		_player_health.health + rate * delta)
	_health = _player_health.health

func _effect_totals() -> Dictionary:
	var kept_entry: Dictionary = {}
	if _meta != null:
		kept_entry = _meta.kept_relics_by_class.get(_class_id, {})
	var key: Array = [_class_id, _level,
		hash(_skill_tree._unlocked), hash(_run_relics),
		hash(_run_relic_affixes), hash(_armor_affix),
		hash(kept_entry),
		hash(_meta.legendary_gear.get(_class_id, {})) if _meta else 0,
		hash(_meta.relic_mastery.get(_class_id, {})) if _meta else 0,
		hash(_meta.vault_relics) if _meta else 0]
	if key == _effect_cache_key and not _effect_totals_cache.is_empty():
		return _effect_totals_cache
	_effect_cache_key = key
	var skill_totals := {}
	for id in _skill_tree._unlocked:
		var skill: Resource = _skill_tree.skill(id)
		if skill == null:
			continue
		for stat in skill.effects:
			skill_totals[stat] = float(skill_totals.get(stat, 0.0)) + float(skill.effects[stat])
	var auto_totals := AutoLevels.totals(_class_id, _level)
	var owned: Array = []
	for relic in _relics:
		if _skill_tree.is_unlocked(relic.id):
			owned.append(relic.id)
	var level_totals := {}
	if _meta:
		for id in _run_relics:
			var relic: Resource = _relics_by_id().get(
				str(id))
			if relic == null:
				continue
			var mult := RelicSynergy.level_mult(
				_relic_level(str(id))) - 1.0
			if mult <= 0.0:
				continue
			for stat in relic.effects:
				level_totals[stat] = float(
					level_totals.get(stat, 0.0)) \
					+ float(relic.effects[stat]) * mult
	var affix_totals := GearAffixes.effect_totals(
		_all_run_affixes())
	var armor_totals := GearAffixes.effect_totals([_armor_affix]) if not _armor_affix.is_empty() else {}
	var legendary_totals: Dictionary = _meta.legendary_effects(_class_id) if _meta else {}
	var synergy_totals := RelicSynergy.synergy_bonus_with_affixes(owned, _all_run_affixes())
	var out := {}
	for source in [skill_totals, auto_totals, level_totals, affix_totals, armor_totals, legendary_totals, synergy_totals]:
		for stat in source:
			if stat not in out:
				out[stat] = (float(skill_totals.get(stat, 0.0)) + float(auto_totals.get(stat, 0.0))) + float(level_totals.get(stat, 0.0)) + (float(affix_totals.get(stat, 0.0)) + float(armor_totals.get(stat, 0.0))) + float(legendary_totals.get(stat, 0.0)) + float(synergy_totals.get(stat, 0.0))
	_effect_totals_cache = out
	return out

func _effect(name: String) -> float:
	return float(_effect_totals().get(name, 0.0))

## Leveled kept relic behavior: proc rate, extra targets,
## radius, blades, heal cap grow at Lv3 and Lv5. Scoped
## to the kept relic itself (diagnostic global leak: a
## Lv5 Glass Cannon used to speed every auto, widen every
## radius, and add blades). Ask for a relic by id; any
## other relic, or no id, reads neutral level 1. Fail
## closed: a missed call site loses the bonus, it never
## leaks it onto the whole build.
func _relic_behavior(relic_id: String = "") -> Dictionary:
	if relic_id == "" or relic_id not in _run_relics:
		return RelicSynergy.behavior("", 1)
	return RelicSynergy.behavior(relic_id,
		_relic_level(relic_id))

## Mobility gates (Micheal): levels 1-2 normal dash (3s CD)
## and normal jump (no CD) for every class, player and NPC.
## Level 3 unlocks the class dash, level 5 the class jump;
## icons swap then. Class dash cooldowns in seconds:
const CLASS_DASH_COOLDOWNS := {"shield": 3.0, "archer": 8.0,
	"climber": 10.0, "bomber": 8.0, "mage": 5.0, "healer": 15.0,
	"phantom": 30.0, "monk": 2.0, "starfall": 1.2, "grunt": 3.0}

## Live rabbits inside the 10m bond radius, counted up to the
## L9 cap of 5; the level cap itself applies in the mult.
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
			if stacks >= ARTEMIS_RABBIT_MAX_STACKS_L9:
				break
	return stacks

static func _artemis_rabbit_bonus(level: int) -> float:
	return ARTEMIS_RABBIT_BONUS_L9 if level >= 9 \
		else ARTEMIS_RABBIT_BONUS_L6 if level >= 6 \
		else ARTEMIS_RABBIT_BONUS

static func _artemis_rabbit_cap(level: int) -> int:
	return ARTEMIS_RABBIT_MAX_STACKS_L9 if level >= 9 \
		else ARTEMIS_RABBIT_MAX_STACKS_L6 if level >= 6 \
		else ARTEMIS_RABBIT_MAX_STACKS

static func _artemis_rabbit_mult(stacks: int,
		level: int = 1) -> float:
	return 1.0 + _artemis_rabbit_bonus(level) \
		* float(clampi(stacks, 0, _artemis_rabbit_cap(level)))

## Bleed caps through the passive tree: Atlas 5 inherent,
## 10 at L4, 20 at L9; Lilith 10 from L2. Atlas bleed is
## double base from level 1 through the tree (Micheal
## 2026-12-19), so his sword bleed is 20% weapon damage
## per stack instead of the shared 10%.
static func _bleed_cap_for(class_id: String, level: int) -> int:
	if class_id == "shield":
		return 20 if level >= 9 else 10 if level >= 4 else 5
	if class_id == "phantom":
		return 10 if level >= 2 else 5
	return 5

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
		# Swift +10% attack speed, seam two of two (the
		# Attacker wait; _swing_cooldown is seam one):
		# divide by 1.1 whatever the class/weapon, the
		# repeater rabbit exemption does not exempt Swift.
		_player_attacker.base_cooldown_mult = \
			(_artemis_attack_cooldown_mult(_player_attacker.weapon,
				_artemis_rabbit_stacks, _level) \
			if _class_id == "archer" else 1.0) \
			/ (SWIFT_ATTACK_SPEED_MULT if _swift_owned() else 1.0)
		_player_attacker.bleed_damage_mult = 2.0 \
			if _class_id == "shield" or \
			(_class_id == "phantom" and _level >= 2) else 1.0
		_player_attacker.bleed_cap = _bleed_cap_for(_class_id, _level)
		_player_attacker.spare_rabbits_on_farm = _class_id == "archer"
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
		# Swift CDR x0.9 every class, Atlas/Artemis/Lilith
		# included; Nimble/gear dash_cooldown below keeps
		# its own exclusion for those three.
		_player.dash_cooldown_mult = _swift_cd(float(CLASS_DASH_COOLDOWNS.get(_class_id, 1.0))) \
			* (1.0 if _class_id in ["shield", "archer", "phantom"] else clampf(1.0 + _effect("dash_cooldown"), 0.3, 1.0)) \
			* clampf(1.0 + _effect("passive_dash_cd"), 0.3, 1.0)
	else:
		# Player DASH_COOLDOWN base is 1.0s; mult 3 = 3s
		# flat, x0.9 with Swift (normal dash included).
		_player.dash_cooldown_mult = _swift_cd(NORMAL_DASH_COOLDOWN) / _player.DASH_COOLDOWN
	# Windstep (legendary affix) cuts every dash 20%,
	# every class and the normal dash included; it rides
	# its own key so the nimble exclusion above stands.
	_player.dash_cooldown_mult *= clampf(
		1.0 + _effect("windstep_dash_cd"), 0.3, 1.0)
	# Slipstream rides its own key the same way: a
	# relic headline must not die on Atlas, Artemis,
	# Lilith, or the plain pre-L3 dash.
	_player.dash_cooldown_mult *= clampf(
		1.0 + _effect("slipstream_dash_cd"), 0.3, 1.0)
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
	# Gate math lives in the rival glue toolkit; the live
	# rabbit bond count and applying to the body stay here.
	var archer_mult := _artemis_attack_cooldown_mult(
		rival.attacker.weapon if rival.attacker else null,
		_artemis_rabbit_stack_count(rival.global_position),
		level) \
		if archetype == "archer" else 1.0
	var block := RivalGlueToolkit.mobility(archetype, level,
		NORMAL_DASH_COOLDOWN, CLASS_DASH_LEVEL,
		CLASS_JUMP_LEVEL, CLASS_DASH_COOLDOWNS, MONK_SWING_CD,
		archer_mult)
	var dash_cd := float(block["dash_cooldown"]) * clampf(
		1.0 + AutoLevels.effect(archetype, level,
			"passive_dash_cd"), 0.3, 1.0)
	rival.dash_cooldown = dash_cd
	rival.auto_dash_cooldown = dash_cd
	if rival.attacker:
		rival.attacker.cooldown_override = \
			float(block["cooldown_override"])
		rival.attacker.base_cooldown_mult = \
			float(block["base_cooldown_mult"]) \
			* RIVAL_ATTACK_COOLDOWN_MULT
		rival.attacker.bleed_damage_mult = 2.0 \
			if archetype == "shield" or \
			(archetype == "phantom" and level >= 2) else 1.0
		rival.attacker.bleed_cap = _bleed_cap_for(archetype, level)
		rival.attacker.spare_rabbits_on_farm = archetype == "archer"
		rival.attacker.armor_pen_bonus = (1.0
			if archetype == "monk"
				and rival.attacker.weapon != null
				and str(rival.attacker.weapon.title)
					== "Fists"
			else dagger_armor_pen(archetype,
				str(rival.attacker.weapon.title)
					if rival.attacker.weapon != null
					else ""))
	rival.abilities.can_dash = bool(block["can_dash"])
	rival.abilities.can_jump = bool(block["can_jump"])
	rival.abilities.can_climb = bool(block["can_climb"])

## Supply cache (Micheal 07:04 EST supersedes 07:02):
## rivals tier 1 Acts 2-4 and nemesis arena, once per
## act, never Act 1. Nightmare and Endless stack tier 2
## on all rivals including nemesis. Below that tier 1
## only. Player bundle tier 2 unchanged.
func _grant_supply_cache(bag: Node,
		tier2: bool = false) -> void:
	var cache: Dictionary = SUPPLY_CACHE_TIER2 \
		if tier2 else SUPPLY_CACHE
	for id in cache:
		bag.add(_items[id], int(cache[id]))

func _recompute_stats(full_heal: bool) -> void:
	var old_max := _max_health
	_max_health = 100.0
	if _class_id == "shield":
		_max_health += 40.0
	elif _class_id == "climber":
		_max_health -= 30.0 # Zephyr base HP 70 (-20)
	elif _class_id == "mage":
		_max_health -= 20.0 # Merlin base HP 80
	elif _class_id == "archer":
		_max_health -= 10.0 # Artemis base HP 90
	elif _class_id == "bomber":
		_max_health += 20.0 # Vulcan starting HP 120
	elif _class_id == "healer":
		_max_health += 5.0 # Vesta base HP 105
	elif _class_id == "starfall":
		_max_health -= 5.0 # Hyperion base HP 95
	elif _class_id == "phantom":
		_max_health -= 30.0
	var hp_bonus := _effect("max_health") + (25.0 if _meta.has_unlock("iron_skin") else 0.0)
	_max_health = (_max_health + RivalGlueToolkit.soft_hp_bonus(hp_bonus)) \
		* (1.0 + minf(_effect("max_health_pct"), 0.25))
	_max_health = maxf(_max_health, 20.0)
	_player_health.max_health = _max_health
	_player_health.recap_shield()
	_player_health.health = _max_health if full_heal else clampf(
		_player_health.health + (_max_health - old_max), 1.0, _max_health)
	_health = _player_health.health
	_apply_mobility()
	var climb_rule := ClimbRules.rule_for(_class_id)
	_player.allow_climb = bool(climb_rule["can_climb"]) and _level >= CLASS_JUMP_LEVEL
	_player.climb_speed = float(climb_rule["climb_speed"])
	_player.floor_max_angle = deg_to_rad(float(climb_rule["floor_angle_deg"])) # terrain all levels; wall climb stays level 5
	_player.speed_mult = (1.25 if _class_id == "climber" else 1.15 if _class_id == "phantom" else 0.90 if _class_id == "shield" else ARTEMIS_SPEED_MULT if _class_id == "archer" else 0.80 if _class_id == "bomber" else 1.15 if _class_id == "starfall" else 1.0) \
		* (_artemis_rabbit_mult(_artemis_rabbit_stacks, _level) \
			if _class_id == "archer" else 1.0) \
		* (1.0 + _effect("move_speed")) \
		* (1.0 + _meal_haste + _elixir_haste + _recipe_haste + _legacy_meal_haste) \
		* (SWIFT_MOVE_MULT if _swift_owned() else 1.0) \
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
	# Base armor table (Atlas 5, Hyperion 3, Wukong 4,
	# Vulcan 2, others verified): game/class_weapons.gd.
	_abilities.armor = ClassWeapons.base_armor(_class_id) + _effect("armor")
	_apply_armor_stats()
	# Dodge scaling (Micheal 2026-12-19): Zephyr 25 / Lilith 30
	# inherent, Elusive +10 at L6 and +10 at L9, 45% total cap
	# for both (gear affixes cannot push past it). Other
	# classes keep the old 60% ceiling on affix dodge alone.
	_player_health.dodge_chance = clampf((0.30 if _class_id == "phantom" else 0.25 if _class_id == "climber" else 0.0) + _effect("elusive_bonus"), 0.0, 0.45 if _class_id in ["climber", "phantom"] else 0.60)
	_player_health.back_damage_mult = 0.5 if _class_id == "climber" else 1.0
	_player_health.back_immune = _class_id == "shield"
	# Vulcan L9 Living Fuse back reflect, passive
	# table only, never a relic or gear key.
	_player_health.back_reflect = AutoLevels.effect(
		_class_id, _level, "back_reflect") > 0.0
	# Atlas deflect talent: 25% shaping chance, reflect
	# full projectile damage to the shooter.
	_player_health.deflect_projectile_chance = 0.25 \
		if _class_id == "shield" else 0.0
	# Merlin latent bubble (Micheal 2026-12-21 06:28
	# EST): 20% max HP, steady refill combat or not,
	# no 15s clean timer.
	# Bubble pools each to their own (round
	# eighty-one): latent/Bulwark class pool and
	# relic/gear static pool refill separately.
	var auto_shield := AutoLevels.effect(
		_class_id, _level, "shield")
	_player_health.set_inherent_bubble(
		"latent", _max_health * 0.20
		if _class_id == "mage" else 0.0, 0.0)
	_player_health.set_inherent_bubble(
		"bulwark", auto_shield
		if _class_id == "shield" else 0.0, 10.0)
	_player_health.set_inherent_bubble(
		"static", maxf(_effect("shield")
			- auto_shield, 0.0), 15.0)
	if _class_id == "shield":
		for rival in _rivals:
			var entry: Dictionary = _meta.rival_state.get(rival.rival_name, {})
			var friend_bubble := TeamSynergy.atlas_friend_bubble_cap(
				str(entry.get("disposition", "")))
			if friend_bubble > 0.0 and rival.alive and _rival_live(rival) and rival.health_node:
				# Bulwark: capped, no regen. Top up to the
				# cap without raising shield_max, or the
				# bubble refills forever after damage.
				rival.health_node.top_up_bubble(
					friend_bubble, "atlas_ally")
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
	if amount <= 0:
		return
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
## Micheal law: default always fists, upgrading through weapons
## period. Equipped is ALWAYS the highest class-line weapon
## owned, else the class starting weapon (Artemis stone dagger,
## no fists), else fists. Axe/pickaxe tools only, never equipped.
static func _weapon_id(title: String) -> String:
	var id := title.to_lower().replace(" ", "_")
	return {"hunting_bow": "bow", "iron_bomb": "bomb", "mithril_rocket": "cluster_bomb"}.get(id, id)

func _best_weapon() -> Resource:
	var CW: GDScript = ClassWeapons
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
## Dagger armor pen is Lilith only (Micheal 07:07
## EST, corrected): stone 0, iron 1, mithril 2.
## Zephyr 0 on every dagger. Player and rivals.
static func dagger_armor_pen(class_id: String,
		weapon_title: String) -> float:
	if class_id != "phantom":
		return 0.0
	match weapon_title:
		"Iron Dagger":
			return 1.0
		"Mithril Double Daggers":
			return 2.0
		_:
			return 0.0

func _sync_equipped_weapon() -> void:
	var weapon := _best_weapon()
	if weapon == null:
		return
	_equipped = weapon
	if not _farming:
		_player_attacker.weapon = weapon
		_player_attacker.armor_pen_bonus = (1.0
			if _class_id == "monk"
				and str(weapon.title) == "Fists"
			else dagger_armor_pen(_class_id,
				str(weapon.title)))
		_apply_mobility()
	if _hotbar:
		_hotbar.set_slot(0, _weapon_id(str(weapon.title)))
	_refresh_player_weapon()
	_refresh_hotbar()

func _has_title(abilities: Resource, title: String) -> bool:
	for weapon in abilities.weapons:
		if str(weapon.title) == title:
			return true
	return false

## No manual weapon cycling: always-best is the law
## (fists upgrade through weapons, slot 1 is the best
## owned). The old cycle set _equipped only, so the
## crit row read a weapon nobody was holding while
## attacker/held/hotbar stayed best (round seventeen).

## Healer / Starfall / Phantom tick. Sanctuary heals and burns,
## Starfall drops a star on the toughest foe in the facing arc,
## Phantom veil decays. Zones expire on their own clock.
func _in_class_zone(kind: String, at: Vector3) -> bool:
	# Sphere hitbox (Micheal 2026-12-20 03:55).
	for zone in _class_zones:
		if str(zone["kind"]) == kind and at.distance_to(
				zone["pos"]) <= float(zone["radius"]):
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
	ContactGate.advance(_zone_gate, delta)
	for i in range(_class_zones.size() - 1, -1, -1):
		var zone: Dictionary = _class_zones[i]
		zone["left"] = float(zone["left"]) - delta
		if float(zone["left"]) <= 0.0:
			_free_trap_zone(zone)
			_class_zones.remove_at(i)
			continue
		_class_zones[i] = zone
		if str(zone["kind"]) == "fire":
			# Owner-general (round 21, sanctuary precedent):
			# rival trail burns the rival's foes for the
			# rival's side; player zone exact old numbers
			# at burn_mult 1, passive scales burn too.
			var fire_owner: Node3D = zone.get(
				"owner_body", _player)
			if fire_owner == null \
					or not is_instance_valid(fire_owner):
				continue
			var fire_team := "player" \
				if fire_owner == _player \
				or _is_friendly_body(fire_owner) else str(fire_owner.health_node.team)
			_burst(zone["pos"] + Vector3(0, 0.5, 0), Color(1.0, 0.45, 0.1), 2, 3.0)
			for foe in _foe_candidates(fire_owner):
				if foe.global_position.distance_to(zone["pos"]) < float(zone["radius"]) \
						and ContactGate.try_hit(_zone_gate,
							"fire:%d:%d" % [
								fire_owner.get_instance_id(),
								foe.get_instance_id()],
							ContactGate.ZONE_INTERVAL):
					var foe_health: Variant = foe.get(
						"health_node")
					if foe_health == null:
						foe_health = foe.get_node_or_null(
							"Health")
					if foe_health != null:
						foe_health.take_hit({"damage": 6.0 * float(zone.get("burn_mult", 1.0)) * ContactGate.ZONE_INTERVAL, "kind": "fire", "mode": "melee", "team": fire_team, "from": fire_owner, "chain": true})
		if str(zone["kind"]) in ["rope_trap", "vines_trap"]:
			if not zone.has("visual"):
				zone["visual"] = _trap_visual(
					str(zone["kind"]), zone["pos"])
				_class_zones[i] = zone
			# Armed instantly; triggers once, then consumed.
			# Targets are foes of the owner's side only
			# (Micheal 2026-12-19, entangling roots self
			# root): a friendly rival's vines never root
			# the player, player vines never root friend
			# or neutral rivals, owner never self-rooted.
			# Rope: one target, 90% for 2s. Vines: every
			# foe in the vicinity, graded 90% -> 10% 5s.
			var vines := str(zone["kind"]) == "vines_trap"
			var owner_body: Variant = zone.get("owner_body", null)
			if owner_body == null or not is_instance_valid(owner_body):
				owner_body = _player if str(zone.get(
					"owner", "player")) == "player" else null
			var player_side: bool = owner_body == _player \
				or (owner_body != null
					and _is_friendly_body(owner_body))
			# Owner disposition decides the target side:
			# player/friendly traps catch hostile rivals,
			# hostile traps catch player + friendly, and a
			# neutral owner's trap roots nobody (the old
			# boolean inverted and rooted friends).
			var owner_hostile := false
			if not player_side and owner_body != null:
				var od := str(_rival_entry(
					_rival_name_of(owner_body)).get(
					"disposition", "enemy"))
				owner_hostile = od in ["enemy", "nemesis",
					"aggressive"]
			var targets: Array = []
			for rival in _rivals:
				if not is_instance_valid(rival) or not rival.alive or not _rival_live(rival) \
						or rival == owner_body:
					continue
				var disp := str(_rival_entry(
					_rival_name_of(rival)).get(
					"disposition", "enemy"))
				var hostile: bool = disp in ["enemy",
					"nemesis", "aggressive"] \
					and not bool(rival.get_meta(
						"nemesis_ally", false))
				if (player_side and _player_side_foe(rival)) \
						or (owner_hostile
						and not hostile
						and TeamSynergy.is_friend_disposition(disp)):
					targets.append(rival)
			if not player_side and owner_body != null:
				var owner_disp := str(_rival_entry(
					_rival_name_of(owner_body)).get(
					"disposition", "enemy"))
				if owner_disp in ["enemy", "nemesis",
						"aggressive"]:
					targets.append(_player)
			var reach := VINES_AOE_RADIUS if vines \
				else float(zone["radius"])
			var zone_pos: Vector3 = zone["pos"]
			var caught: Array = []
			for target in targets:
				var tp: Vector3 = target.global_position
				if absf(tp.y - zone_pos.y) <= TRAP_HEIGHT_GATE \
						and Vector2(tp.x - zone_pos.x,
							tp.z - zone_pos.z).length() <= reach:
					caught.append(target)
			var triggered := false
			for target in caught:
				var tp2: Vector3 = target.global_position
				if Vector2(tp2.x - zone_pos.x,
						tp2.z - zone_pos.z).length() \
						<= float(zone["radius"]):
					triggered = true
					break
			if triggered:
				if not vines and caught.size() > 1:
					var nearest: Node3D = caught[0]
					for target in caught:
						if target.global_position.distance_to(zone["pos"]) < nearest.global_position.distance_to(zone["pos"]):
							nearest = target
					caught = [nearest]
				for target in caught:
					SlowToolkit.apply_stacking(target,
						"trap",
						VINES_SLOW_TIME if vines
						else ROPE_TRAP_SLOW_TIME,
						ROPE_TRAP_SLOW, vines)
					_ensnare_animation(target, vines)
				_ring(zone["pos"] + Vector3(0, 0.2, 0),
					Color(0.35, 0.85, 0.35) if vines
					else Color(0.8, 0.6, 0.3),
					VINES_AOE_RADIUS if vines
					else ROPE_TRAP_TRIGGER_RADIUS)
				_free_trap_zone(zone)
				_class_zones.remove_at(i)
				continue
		if str(zone["kind"]) == "sanctuary":
			# Owner-general (round twenty): a rival Vesta's
			# zone heals her and burns her foes; the player's
			# zone keeps its exact old numbers and team.
			var owner_body: Node3D = zone.get("owner_body", _player)
			if owner_body == null or not is_instance_valid(owner_body):
				continue
			var owner_health: Variant = owner_body.get("health_node")
			if owner_health == null:
				owner_health = owner_body.get_node_or_null("Health")
			var owner_max := _max_health if owner_body == _player \
				else float(owner_health.max_health)
			if owner_body.global_position.distance_to(
					zone["pos"]) <= float(zone["radius"]):
				var heal := owner_max * 0.03 * delta
				var room: float = owner_max - float(owner_health.health)
				if owner_body == _player:
					_heal_player(minf(heal, room))
				else:
					owner_health.health = minf(owner_max,
						float(owner_health.health) + minf(heal, room))
				if heal > room:
					# Overheal becomes sanctuary
					# shield, own pool capped 30.
					owner_health.grant_bubble_capped(
						heal - room, 30.0, "sanctuary")
				if owner_body == _player:
					_health = _player_health.health
			# Ally parity: sanctuary heals allies in the
			# zone at the owner rate (Vesta rule rides
			# _ally_candidates: rivals, never player).
			for ally in _ally_candidates(owner_body):
				if ally == owner_body:
					continue
				if ally.global_position.distance_to(
						zone["pos"]) > float(zone["radius"]):
					continue
				var ah: Variant = ally.get("health_node")
				if ah == null:
					ah = ally.get_node_or_null("Health")
				if ah == null:
					continue
				var ally_max := _max_health if ally == _player \
					else float(ah.max_health)
				var aheal := ally_max * 0.03 * delta
				var aroom: float = ally_max - float(ah.health)
				if ally == _player:
					_heal_player(minf(aheal, aroom))
					_health = _player_health.health
				else:
					ah.health = minf(ally_max,
						float(ah.health) + minf(aheal, aroom))
				if aheal > aroom:
					ah.grant_bubble_capped(
						aheal - aroom, 30.0, "sanctuary")
			var zone_team := "player"
			if owner_body != _player:
				zone_team = "player" if _is_player_friend(owner_body) else str(owner_body.health_node.team)
			for foe in _foe_candidates(owner_body):
				if foe.global_position.distance_to(
						zone["pos"]) <= float(zone["radius"]) \
						and ContactGate.try_hit(_zone_gate,
							"sanctuary:%d:%d" % [owner_body.get_instance_id(), foe.get_instance_id()],
							ContactGate.ZONE_INTERVAL):
					RivalRelicProcs.health_of(foe).take_hit({"damage": 8.0 * ContactGate.ZONE_INTERVAL, "kind": "blunt",
						"mode": "melee", "team": zone_team, "from": owner_body, "chain": true})
	if _class_id != "starfall":
		return
	_star_timer -= delta
	if _star_timer > 0.0:
		return
	var eclipse := phase == "eclipse"
	_star_timer = 5.0 if eclipse else 10.0 if phase == "day" else 8.0
	# Starfall cone reads character facing, never
	# camera (Micheal 2026-12-21 11:22 EST).
	var forward: Vector3 = _player.facing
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
## shortened by Artemis rabbit stacks (level-scaled bonus and
## cap). This gate, not just the Attacker wait, is what the
## held-attack cadence actually feels.
func _swing_cooldown(weapon: Resource) -> float:
	var base: float = MONK_SWING_CD if _class_id == "monk" \
		else float(weapon.cooldown)
	if _class_id == "archer":
		base *= _artemis_attack_cooldown_mult(weapon,
			_artemis_rabbit_stacks, _level)
	if float(_player.get_meta("monk_melee_slow_left", 0.0)) > 0.0:
		base /= MONK_MELEE_SLOW_MULT
	# Swift +10% attack speed, seam one of two (held
	# cadence; Attacker base_cooldown_mult is seam two).
	if _swift_owned():
		base /= SWIFT_ATTACK_SPEED_MULT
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
	set_meta("monk_stomp_cooldown", _jump_cd(MONK_FOF_CD))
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

## Enemies the serpent kick passes through: horizontal
## distance to the swept segment within the AoE radius
## (corridor width = AoE diameter). Slow only, no damage;
## launch and landing carry the damage.
func _monk_kick_corridor(from: Vector3, to: Vector3) -> void:
	# Sphere hitbox (Micheal 2026-12-20 03:55): 3D
	# segment distance, height counts.
	var ab := to - from
	var len2 := ab.length_squared()
	for foe in _foe_candidates(_player):
		var fp: Vector3 = foe.global_position
		var t := 0.0 if len2 <= 0.0001 else clampf(
			(fp - from).dot(ab) / len2, 0.0, 1.0)
		if fp.distance_to(from + ab * t) <= MONK_KICK_RADIUS:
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
		# Bow/chakram consumed the hand weapon: hands farm,
		# projectile never does (Artemis bow stopped all
		# farming, Micheal 2026-12-19).
		hand_tool = load("res://data/weapons/fists.tres")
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
	if not _started or _run_over or _player_stunned():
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
		# Fists only pine, stone, herbs. Say so once per node
		# kind instead of silently doing nothing (flagged at
		# the creature-cost landing; nearest-node sticks, so
		# silence read as a broken game).
		var need := "an axe" if node.kind == "tree" else "a pickaxe"
		var label := "Ironwood" if node.has_meta("ironwood") else "Heartwood" if node.has_meta("heartwood") else str(node.kind).capitalize()
		var key := label + need
		if key != _fist_refusal_key or _fist_refusal_left <= 0.0:
			_fist_refusal_key = key
			_fist_refusal_left = 6.0
			_show_toast("Fists cannot cut %s. Craft %s." % [label, need])
		return
	if not _farming:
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

## Fresh player damage scale for a weapon, computed at
## swing time. One source for manual swings and auto
## retaliation: the counter must never ride whatever
## stale scale a farm swing (monk 30x) or an expired
## buff left on the attacker.
func _player_damage_scale(weapon: Resource) -> float:
	var class_damage := 0.0
	if _class_id == "mage":
		class_damage = -0.25 if str(weapon.mode) == "melee" else 0.30
	elif _class_id == "starfall":
		class_damage = -0.50 if str(weapon.mode) == "melee" else 0.40
	elif _class_id == "healer":
		class_damage = -0.20
	if _class_id == "phantom" and _phantom_veil > 0.0:
		# Veil strike x2 (auto L5) stacks on the stealth double.
		class_damage += 1.0 + _effect("veil_strike")
	if _in_class_zone("starlight", _player.global_position):
		class_damage += 0.20
	return _meta.main_ability_mult \
		+ _effect("damage") + _consumable_damage_bonus() \
		+ float(_skill_tree.unlocked_skills().size()) * 0.02 \
		+ (ClassWeapons.monk_fist_bonus(str(weapon.title)) \
			if _class_id == "monk" else 0.0) \
		+ class_damage

## Friendly to the player: friend disposition, nemesis
## ally, player-team summon/turret, charmed beast. Auto
## retaliation never counters a friendly attacker.
func _is_friendly_body(body: Variant) -> bool:
	if body == null or not is_instance_valid(body):
		return false
	if body == _player:
		return true
	if body in _rivals:
		if bool(body.get_meta("nemesis_ally", false)):
			return true
		var disp := str(_rival_entry(
			_rival_name_of(body)).get("disposition", "enemy"))
		return disp in ["friend", "friendly"]
	if body in _creatures:
		if str(body.get("kind")) == "turret":
			return true
		if bool(body.get_meta("charmed", false)):
			return true
		var health: Variant = body.get("health_node")
		return health != null \
			and str(health.get("team")) == "player"
	return false

## Auto-attack: hold Attack, Attacker auto-aims nearest enemy in
## reach, bow shoots real projectiles with drop and lead.
## Beam pips adapter (round175): catalog emission
## equals its color; shipped Merlin pips emit deeper
## ice under the same albedo, pinned round156.
## Restore on the shared material after _ready builds
## the row. Game never configure()s the pips; a
## rebuild would drop this.
func _make_beam_pips() -> Node3D:
	var pips: Node3D = BeamStackPips.new()
	add_child(pips)
	for pip in pips.get_children():
		if pip is MeshInstance3D \
				and pip.material_override \
					is StandardMaterial3D:
			pip.material_override.emission = \
				Color(0.4, 0.8, 1.0)
	return pips

func _try_attack() -> void:
	if _menu_paused():
		return
	if not _started or _run_over or _transition_stage >= 0 or _attack_cooldown > 0.0:
		return
	if _player_stunned():
		return
	var weapon: Resource = _best_weapon()
	if _class_id in ["healer", "mage"] and str(weapon.title) != "Fists":
		_attack_cooldown = 0.1
		# Beam DPS folds the same fresh damage scale as a swing
		# (_effect damage, class scale, consumables, auto mult
		# inside it once, never multiplied on top again).
		var dps := float(weapon.damage) * _player_damage_scale(weapon) / maxf(float(weapon.cooldown), 0.01)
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
		# Charm is Vesta's (L4 DETAIL); Merlin's beam
		# was charming and healing beasts too.
		for creature in _creatures if _class_id == "healer" else []:
			if is_instance_valid(creature) and creature.kind in ["beast", "boar", "stag", "wolf"]:
				var to_rat: Vector3 = creature.global_position - _player.global_position
				if to_rat.length() < 14.0 and fwd.dot(to_rat.normalized()) > 0.7:
					creature.set_meta("charmed", true)
					creature.set_meta("charm_until", GameClock.now() + 0.3)
					creature.health_node.health = minf(creature.health_node.max_health, creature.health_node.health + tick * 0.5)
		var beam_color := Color(0.5, 0.85, 1.0) if _class_id == "mage" else Color(0.4, 1.0, 0.55)
		# Beam leaves the staff tip in hand, not the chest
		# (SG8-24). Fallback chest height when no visual rides.
		var beam_anim := _body_anim(_player)
		var beam_from: Vector3 = beam_anim.held_origin() \
			if beam_anim != null else \
			_player.global_position + Vector3(0, 1.2, 0)
		if best_foe != null:
			var beam_tick := tick
			if _class_id == "mage":
				# Stacks pay per stack past the first,
				# cap 5. Five stacks first weapon a
				# little more damage (10:17 EST).
				# They were write-only (flagged). Decay one per
				# second off-beam, read from the last-hit stamp
				# so no per-frame sweep over every body.
				var now_s := GameClock.now()
				var stacks := int(best_foe.get_meta("merlin_dot_stacks", 0))
				var last := float(best_foe.get_meta("merlin_dot_at", now_s))
				stacks = maxi(0, stacks - int(now_s - last))
				stacks = mini(5, stacks + 1)
				best_foe.set_meta("merlin_dot_stacks", stacks)
				best_foe.set_meta("merlin_dot_at", now_s)
				# Beam slow +5% per stack, cap 5, 25%
				# total, decays one stack per second
				# off-beam (Micheal 06:31 EST).
				SlowToolkit.apply_stacking(best_foe,
					"beam", float(stacks),
					0.05 * float(stacks))
				beam_tick = tick * (1.0 + MERLIN_STACK_BONUS * float(stacks - 1))
				# Stacks read on the foe: ice pips, no words.
				if _beam_pips == null or not is_instance_valid(_beam_pips):
					_beam_pips = _make_beam_pips()
				_beam_pips.show_stacks(
					best_foe.global_position + Vector3(0, 2.2, 0),
					stacks)
			# Vesta laser knockback 5m, ICD 2s, melee
			# range only (Micheal 06:52 EST).
			if _class_id == "healer" \
					and best_foe.global_position.distance_to(
						_player.global_position) <= 2.5 \
					and float(best_foe.get_meta(
						"vesta_kb_cd", 0.0)) <= GameClock.now():
				best_foe.set_meta("vesta_kb_cd",
					GameClock.now() + 2.0)
				var kb_dir: Vector3 = \
					best_foe.global_position \
					- _player.global_position
				kb_dir.y = 0.0
				if kb_dir.length() > 0.01:
					best_foe.global_position = _landing(
						best_foe.global_position,
						best_foe.global_position
							+ kb_dir.normalized() * 5.0,
						false, best_foe.global_position.y)
			var beam_hit := {"damage": beam_tick, "kind": "beam", "mode": "beam", "team": "player", "from": _player}
			if bool(get_meta("blink_crit_ready", false)):
				set_meta("blink_crit_ready", false)
				beam_hit["force_crit"] = true
			# Ascended: air attack heals whatever,
			# deals no damage (Micheal 06:54 EST).
			if not (_class_id == "healer" \
					and _vesta_ascended()):
				best_foe.health_node.take_hit(beam_hit)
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
	# Lilith opener: first weapon swing from stealth (or shadow
	# step stab window) gets full backstab + crouch crit bonus
	# guaranteed, any angle, no crouch posture. Veil double on
	# top when stealthed. Flags ride the swing to contact frame.
	var lilith_opener: bool = _class_id == "phantom" and (_phantom_veil > 0.0 or float(get_meta("stab_boost_until", 0.0)) > GameClock.now())
	if lilith_opener:
		_player_attacker.next_hit_flags = {"force_back": true, "force_crit": true}
	_player_attacker.damage_scale = _player_damage_scale(weapon)
	# Projectile snap reads camera forward, not movement facing:
	# kiting sideways/backwards, facing is the run direction and
	# the cone missed the chaser on screen (Artemis snap poor).
	var forward := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw)) if str(weapon.mode) == "projectile" else Vector3(-sin(_player.facing_yaw), 0, -cos(_player.facing_yaw))
	# Hyperion chakram returns to player position damaging any
	# hostile hit, both passes. Returning Favor heirloom:
	# return pass double damage.
	_player.set_meta("chakram_return_mult",
		2.0 if _meta.has_heirloom("chakram") else 1.0)
	# Oathkeeper heirloom: first sword swing each act crits.
	# Flag resets in build_act; spent only when it fires.
	var oathkeeper: bool = str(weapon.title) == "Sword" \
		and _meta.has_heirloom("sword") \
		and not bool(get_meta("oathkeeper_spent", false))
	if oathkeeper:
		var flags: Dictionary = _player_attacker.next_hit_flags.duplicate()
		flags["force_crit"] = true
		_player_attacker.next_hit_flags = flags
	# Long Memory heirloom: arrows pierce one extra foe.
	# Second Opinion heirloom: every fifth repeater bolt
	# is explosive. Projectile reads both off the shooter.
	_player.set_meta("projectile_pierce", 1 if str(weapon.title)
		in ["Bow", "Ironwood Bow"]
		and _meta.has_heirloom("bow") else 0)
	if bool(get_meta("blink_crit_ready", false)):
		var blink_flags: Dictionary = \
			_player_attacker.next_hit_flags.duplicate()
		blink_flags["force_crit"] = true
		_player_attacker.next_hit_flags = blink_flags
	var explosive_bolt := false
	if str(weapon.title) == "Repeater Crossbow" \
			and _meta.has_heirloom("repeater_crossbow"):
		var bolts := int(get_meta("repeater_bolts", 0)) + 1
		set_meta("repeater_bolts", bolts)
		explosive_bolt = bolts % 5 == 0
	_player.set_meta("explosive_bolt", explosive_bolt)
	var fired: bool = _player_attacker.attack(_player_aim(weapon, forward))
	if oathkeeper and fired:
		set_meta("oathkeeper_spent", true)
	if lilith_opener:
		if fired:
			set_meta("stab_boost_until", 0.0)
			# Stealth kill resets vanish (L10): the veil
			# breaks at swing-fire, before contact, so
			# stamp the opener for the death handlers.
			set_meta("stealth_kill_stamp", GameClock.now())
			_break_player_stealth()
		else:
			_player_attacker.next_hit_flags = {}
	if fired and bool(get_meta("blink_crit_ready", false)):
		set_meta("blink_crit_ready", false)
	elif not fired and bool(get_meta("blink_crit_ready", false)):
		# Swing refused: the flag must not ride a later
		# unrelated swing; blink stays ready for the next.
		var kept_flags: Dictionary = \
			_player_attacker.next_hit_flags.duplicate()
		kept_flags.erase("force_crit")
		_player_attacker.next_hit_flags = kept_flags
	if fired and _sound:
		_sound.play("firecracker_fuse" if str(weapon.title) == "Firecracker" else "bomb_fuse" if str(weapon.title) in ["Iron Bomb", "Cluster Bomb"] else "rocket_whoosh" if str(weapon.title) == "Mithril Rocket" else "shoot" if str(weapon.mode) == "projectile" else "swing")
	if str(weapon.title) in ["Firecracker", "Iron Bomb", "Cluster Bomb", "Mithril Rocket"]:
		_pose("bomb_drop", 0.35)
	_player.press_attack()

## Player aim: nearest enemy inside a forward cone, else camera
## forward. Attacker.aim picks any direction, which made the bow
## shoot sideways at whatever stood nearest.
func _player_aim(weapon: Resource, forward: Vector3) -> Vector3:
	# One foe policy: friendly teammate, nemesis ally,
	# charmed beast and player summons never snap.
	var candidates: Array = _foe_candidates(_player)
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
	# Vulcan weapons ground-target (bomb/rocket
	# 2026-12-21, firecracker joins 2026-12-22):
	# aim at the ground under the foe, explode on
	# any terrain or structure, never farm.
	var ground_aim := str(weapon.title) in \
		["Firecracker", "Iron Bomb", "Mithril Rocket"]
	if pick == null:
		if not melee:
			_aim_snap_target = null
		if ground_aim:
			var gp := _player.global_position \
				+ forward * 10.0
			gp.y = _player.global_position.y
			return _player_attacker.lead(gp, weapon)
		return (forward + Vector3.UP * 0.06).normalized()
	if not melee:
		_aim_snap_target = pick
	_snap_facing(pick.global_position)
	if ground_aim:
		return _player_attacker.lead(
			pick.global_position + Vector3(0, 0.1, 0),
			weapon)
	return _player_attacker.lead(pick.global_position + Vector3(0, 1.0, 0)
		+ AimSnap.lead_offset(_aim.device, _player.global_position,
			pick, weapon, float(_abilities.get("projectile_speed_scale"))), weapon)

## Leap/rocket/dash travel locks facing on the
## travel direction until landing (round
## ninety-eight).
func _travel_locked() -> bool:
	return _player != null and (_player.dashing \
		or (_player.leap_active \
			and not _player.is_on_floor()))

func _snap_facing(point: Vector3) -> void:
	# Aim snap is for the shot, never for travel
	# (Micheal 2026-12-22 06:50 EST): Vulcan holding
	# Attack with the stick forward had facing snapped
	# onto a right-front rival every frame, and his
	# rocket boost travels facing, so he jumped
	# diagonal right while running forward. While
	# the stick is held, movement owns facing; the
	# shot still aims at the target. Standing, the
	# snap still faces the target.
	if _player.move_input.length() > 0.35 \
			or _travel_locked():
		return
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
	if body.get("brain") != null and _started \
			and float(body.get_meta("stun_left", 0.0)) <= 0.0 \
			and not bool(body.get_meta("respawn_settling", false)):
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
	entry["left"] = 0.25

func _ensure_vfx_pool() -> Node:
	if _vfx_pool == null or not is_instance_valid(_vfx_pool):
		_vfx_pool = VfxPool.new()
		# Shipped feel at the caller (round 171):
		# catalog defaults are ring 8, burst life
		# 0.85, particle life 0.7.
		_vfx_pool.ring_cap = 16
		_vfx_pool.burst_life = 0.6
		_vfx_pool.particle_lifetime = 0.45
		_vfx_pool.name = "VfxPool"
		_vfx_pool.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(_vfx_pool)
	return _vfx_pool

## Thin dispatch: amount tiers, priority cap, reuse and
## lifetimes live in the VfxPool addon (SG8-24). Stealth
## suppression stays here, it is match state.
func _burst(at: Vector3, color: Color, amount: int, speed: float) -> void:
	if _suppress_relic_vfx:
		return
	_ensure_vfx_pool().burst(at, color, amount, speed)

func _ring(at: Vector3, color: Color, radius: float) -> void:
	if _suppress_relic_vfx:
		return
	_ensure_vfx_pool().ring(at, color, radius)

func _blood(at: Vector3, amount: float) -> void:
	_burst(at, Color(0.75, 0.05, 0.08), clampi(int(amount), 6, 64), 5.0)

func _score_act_key() -> String:
	if _endless:
		return "Endless Day %d" % _endless_day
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
			"name": "Mirror" if _is_mirror(rival) \
				else str(entry.get("name", rival.rival_name)),
			"title": str(entry.get("title", archetype))}
	return rivals[archetype]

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

## Card stats ride the same recording point as the
## scoreboard. Only player<->rival actions record
## (Micheal 2026-12-20): rival-on-rival and animals
## never. Rounded whole HP, actual loss only.
func _record_rival_damage(rival: Node3D, amount: float,
		to_player: bool) -> void:
	if amount <= 0.0 or _is_mirror(rival):
		return # mirror damage names no person as worst enemy
	var entry := _rival_entry(_rival_name_of(rival))
	entry["met"] = true
	var key := "damage_to_player" if to_player \
		else "damage_from_player"
	# Fractional carry: bleed ticks are sub-unit per
	# frame and per-tick rounding erased them.
	var total := float(entry.get("carry_" + key, 0.0)) + amount
	var whole := int(floor(total))
	entry["carry_" + key] = total - float(whole)
	entry[key] = int(entry.get(key, 0)) + whole

## Rival self-heal records nothing: healing on the card
## is player<->rival healing only (Micheal 2026-12-20).
func _on_rival_healed(_amount: float, _rival: Node3D) -> void:
	return

## Player<->rival healing records on that rival's card.
## Neutral reputation (Micheal 07:14 EST): intelligent,
## amenable when not damaged, never becomes friend.
## Cap 100, diminishing gains. Shaping: no-damage act
## +25, proximity +50 over time near, heal amount/2,
## bubble amount/4, assist +15. Damage resets rep to
## 0: that is the cost. Behavior stays neutral:
## engage half, center claim allowed, trade, defend
## when attacked, incidental contact.
const NEUTRAL_REP_CAP := 100.0
func neutral_rep_gain(rep: float, base: float) -> float:
	return clampf(rep + base * (1.0 - rep / NEUTRAL_REP_CAP),
		0.0, NEUTRAL_REP_CAP)

func _neutral_rep_add(rival: Node3D, base: float) -> void:
	var entry := _rival_entry(_rival_name_of(rival))
	if str(entry.get("disposition", "")) != "neutral":
		return
	entry["neutral_rep"] = neutral_rep_gain(
		float(entry.get("neutral_rep", 0.0)), base)

func _neutral_rep_reset(rival: Node3D) -> void:
	var entry := _rival_entry(_rival_name_of(rival))
	if str(entry.get("disposition", "")) == "neutral":
		entry["neutral_rep"] = 0.0
		entry["neutral_damaged_act"] = act

func _record_rival_healing(rival: Node3D, amount: float) -> void:
	_neutral_rep_add(rival, amount * 0.5)
	if amount <= 0.0 or not _started or _is_mirror(rival):
		return
	var entry := _rival_entry(_rival_name_of(rival))
	var total := float(entry.get("carry_healing_done", 0.0)) + amount
	var whole := int(floor(total))
	entry["carry_healing_done"] = total - float(whole)
	entry["healing_done"] = int(entry.get("healing_done", 0)) + whole
	_meta.stats_dirty = true

## Player kill on a rival: kills and grudge rise.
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
	_meta.stats_dirty = true
	var from: Variant = hit.get("from", null)
	if body == _player:
		# Damage taken is rivals only (Micheal 2026-12-19):
		# animals never inflate the Classes board.
		if from != null and is_instance_valid(from) and from in _rivals:
			ClassStats.record(_meta.class_stats, _class_id,
				"damage_taken", amount)
			_score_row()["rival_damage"] = float(_score_row()["rival_damage"]) + amount
			var row := _score_rival_row(from)
			row["taken"] = float(row["taken"]) + amount
			_record_rival_damage(from, amount, true)
	elif from == _player:
		# Damage dealt is rivals only (Micheal 2026-12-19),
		# board and lifetime class damage alike: animals
		# never inflate either.
		if body in _rivals:
			ClassStats.record(_meta.class_stats, _class_id,
				"damage", amount)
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
		_meta.stats_dirty = true
	return healed

## Damage reaction dispatch: applying mass lives in the
## damage_reaction_toolkit addon; main passes its world
## in as cached state/hooks and keeps thin dispatch only,
## same wrapper name at every damaged-signal call site.
## Artemis inherent dagger (Micheal 2026-12-20): the
## counter weapon, hers even with a bow in hand. The
## crafted bow consumes the starting dagger from the
## weapon list, so fall back to the authored resource.
func _inherent_dagger() -> Resource:
	for weapon in _abilities.weapons:
		if str(weapon.title) == "Stone Dagger":
			return weapon
	return load("res://data/weapons/stone_dagger.tres")

func _rival_inherent_dagger(body: Node3D) -> Resource:
	var abilities: Resource = body.get("abilities")
	if abilities != null:
		for weapon in abilities.weapons:
			if str(weapon.title) == "Stone Dagger":
				return weapon
	return load("res://data/weapons/stone_dagger.tres")

func _damage_hooks() -> Dictionary:
	if not _damage_hooks_cache.is_empty():
		return _damage_hooks_cache
	_damage_hooks_cache = {
		"host": self,
		"player": func() -> Node3D: return _player,
		"player_attacker": func() -> Node:
			return _player_attacker,
		"rivals": _rivals,
		"creatures": _creatures,
		"score_damage": Callable(self, "_score_damage"),
		"break_player_stealth": Callable(self,
			"_break_player_stealth"),
		"player_stealthed": Callable(self,
			"_player_stealthed"),
		"break_rival_stealth": Callable(self,
			"_break_rival_stealth"),
		"best_weapon": Callable(self, "_best_weapon"),
		"inherent_dagger": Callable(self,
			"_inherent_dagger"),
		"rival_inherent_dagger": Callable(self,
			"_rival_inherent_dagger"),
		"damage_scale": Callable(self, "_player_damage_scale"),
		"is_friendly": Callable(self, "_is_friendly_body"),
		"has_heirloom": func(id: String) -> bool:
			return _meta.has_heirloom(id),
		"is_dagger_title": func(title: String) -> bool:
			return CritTable.is_dagger_title(title),
		"heal_player": Callable(self, "_heal_player"),
		"effect": Callable(self, "_effect"),
		"behavior": Callable(self, "_relic_behavior"),
		"is_monk_body": Callable(self, "_is_monk_body"),
		"apply_monk_melee_slow": Callable(self,
			"_apply_monk_melee_slow"),
		"blood": Callable(self, "_blood"),
		"popup": Callable(self, "_popup"),
		"burst": Callable(self, "_burst"),
		"ring": Callable(self, "_ring"),
		"arc": Callable(self, "_beam_cylinder"),
		"body_anim": Callable(self, "_body_anim"),
		"play_at": Callable(self, "_play_autos_sound_at"),
		"foe_candidates": Callable(self, "_foe_candidates"),
		"rival_hit_procs": Callable(self,
			"_rival_relic_hit_procs"),
		"fan_lifesteal": FAN_BATS_LIFESTEAL,
		"fan_lifesteal_vs_bat": FAN_BATS_LIFESTEAL_VS_BAT,
	}
	return _damage_hooks_cache

const SHADOW_BAT_LIFESTEAL := 0.20
## Merlin melee knockback (Micheal 08:02 EST):
## melee attacker shoved 8m, internal CD 5s shaping,
## player and rival Merlin both.
const MERLIN_KB_CD := 5.0
const MERLIN_KB_DIST := 8.0

func _merlin_melee_knockback(body: Node3D,
		hit: Dictionary) -> void:
	if str(hit.get("mode", "")) != "melee":
		return
	var is_merlin := (body == _player \
		and _class_id == "mage") or (body in _rivals \
		and _rival_archetype(_rivals.find(body)) == "mage")
	if not is_merlin:
		return
	var attacker: Variant = hit.get("from", null)
	if attacker == null or not is_instance_valid(attacker) \
			or attacker == body:
		return
	if float(body.get_meta("merlin_kb_cd", 0.0)) \
			> GameClock.now():
		return
	body.set_meta("merlin_kb_cd",
		GameClock.now() + MERLIN_KB_CD)
	var dir: Vector3 = attacker.global_position \
		- body.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0, 0, -1)
	attacker.global_position = _landing(
		attacker.global_position,
		attacker.global_position
			+ dir.normalized() * MERLIN_KB_DIST,
		false, attacker.global_position.y)
	_ring(body.global_position + Vector3(0, 0.4, 0),
		Color(0.55, 0.85, 1.0), 2.2)

func _on_body_damaged(amount: float, hit: Dictionary, body: Node3D) -> void:
	# Safe zone law: attacking from inside drops the
	# hard protection for 10s. Turret fire is defense,
	# never the player's attack, and never drops it.
	if _endless and amount > 0.0 \
			and hit.get("from") == _player \
			and _endless_at_center(EndlessMode.safe_radius(
				_endless_safe_expanded())):
		_endless_safe_drop_until = GameClock.now() \
			+ EndlessMode.SAFE_DROP_SECONDS
	if amount > 0.0:
		_merlin_melee_knockback(body, hit)
		_pip_guard(body, hit)
		# Vulcan combo (Micheal 2026-12-21): attacked up
		# close, drop the bomb and blast off. Arms the
		# combo seam; big_bomb arms rocket itself.
		var attacker: Variant = hit.get("from", null)
		if body in _rivals and bool(body.get("alive")) \
				and attacker != null \
				and is_instance_valid(attacker) \
				and attacker != body \
				and str(body.get_meta("archetype", "")) \
					== "bomber" \
				and body.global_position.distance_to(
					attacker.global_position) < 6.0 \
				and str(body.get_meta("combo_next", "")) == "":
			if int(body.get_meta("level", 1)) >= 5 \
					and float(body.get_meta(
						"kit_jump_cd", 0.0)) <= 0.0:
				RivalClassAbilities.arm_combo(body,
					"big_bomb", 0.0, 2.0)
			elif int(body.get_meta("level", 1)) >= 3 \
					and float(body.get_meta(
						"kit_dash_cd", 0.0)) <= 0.0:
				RivalClassAbilities.arm_combo(body,
					"rocket", 0.0, 2.0)
	# Any damage dealt breaks stealth, bleed ticks
	# included; Fan of Bats entry is the exception
	# (Micheal 07:01 EST).
	if amount > 0.0 and hit.get("from") == _player \
			and not bool(hit.get("fan_bats", false)):
		_break_player_stealth()
	if amount > 0.0 and hit.get("from") == _player \
			and body in _rivals:
		_neutral_rep_reset(body)
	_provoke_neutral(hit, body)
	var dealer: Variant = hit.get("from", null)
	if amount > 0.0 and dealer != null and is_instance_valid(dealer) \
			and bool(dealer.get_meta("shadow_bat", false)) \
			and dealer.has_meta("summon_owner"):
		var bat_owner: Variant = dealer.get_meta("summon_owner")
		if bat_owner == _player:
			_heal_player(amount * SHADOW_BAT_LIFESTEAL)
		elif bat_owner != null and is_instance_valid(bat_owner) \
				and bat_owner.get("health_node") != null:
			var oh: Node = bat_owner.health_node
			oh.health = minf(oh.max_health, oh.health + amount * SHADOW_BAT_LIFESTEAL)
	_damage_state["started"] = _started
	_damage_state["run_over"] = _run_over
	_damage_state["class_id"] = _class_id
	_damage_state["level"] = _level
	# Body facing, not camera: retaliation geometry must
	# agree with health back-attack geometry.
	_damage_state["facing_yaw"] = _player.facing_yaw
	_damage_state["cdr_mult"] = _swift_cdr_mult()
	DamageReactionToolkit.react(amount, hit, body,
		_damage_state, _damage_hooks())

func _auto_cracker_volley(source: Node3D,
		team: String, auto_all: bool) -> void:
	var weapon: Resource = load(
		"res://data/weapons/firecracker.tres")
	var foes: Array = []
	if auto_all:
		# L10 autos rivals, nothing else. For a
		# rival Vulcan, enemy persons are the
		# player and hostile rivals; creatures,
		# prey and bats included, never qualify.
		for foe in _foe_candidates(source):
			if foe in _creatures:
				continue
			if source.global_position.distance_to(
					foe.global_position) \
					> AUTO_CRACKER_RANGE:
				continue
			if source == _player and foe in _rivals:
				var disp := str(_rival_entry(
					_rival_name_of(foe)).get(
					"disposition", "enemy"))
				if disp not in ["enemy", "nemesis"] \
						and not (disp == "neutral"
							and elapsed < float(
								foe.get_meta(
								"neutral_provoked_until",
								-1.0))):
					continue
			foes.append(foe)
	else:
		# Below L10 the always-on cracker is prey
		# control only: nearest rabbit or rat in
		# 20m. Rivals, bats and beasts never qualify.
		for creature in _creatures:
			if not creature.alive \
					or creature.kind not in [
						"rabbit", "rat"] \
					or bool(creature.get_meta(
						"charmed", false)) \
					or bool(creature.get_meta(
						"summoned", false)):
				continue
			if source.global_position.distance_to(
					creature.global_position) \
					<= AUTO_CRACKER_RANGE:
				foes.append(creature)
	if not auto_all and foes.size() > 1:
		foes.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_squared_to(
				source.global_position) \
				< b.global_position.distance_squared_to(
					source.global_position))
		foes = [foes[0]]
	for foe in foes:
		var shot := Projectile.new()
		var dir: Vector3 = (foe.global_position
			+ Vector3(0, 1.0, 0)
			- source.global_position).normalized()
		shot.setup(weapon, dir, source, team)
		add_child(shot)
		shot.global_position = source.global_position \
			+ Vector3(0, 1.2, 0)

func _bomber_death_boom(pos: Vector3, source: Node3D) -> void:
	# Death drops the same bomb, double damage, no
	# instant explode (Micheal 2026-12-21 07:50 EST).
	# Death fuse 3s radius +1m (08:28, 08:35);
	# both bombs 3s since 10:04 EST.
	_drop_big_bomb(pos, source, 2.0, BIG_BOMB_FUSE, 1.0)

## Shared big bomb drop: dash bomb 1x, Vulcan death
## bomb 2x. Same mesh, same fuse countdown label,
## same radius and falloff, doubled on death.
func _drop_big_bomb(pos: Vector3, source: Node3D,
		damage_mult: float, fuse_sec: float = BIG_BOMB_FUSE,
		radius_bonus: float = 0.0) -> void:
	var fuse_serial := _run_serial
	var fuse_act := act
	var fuse_transition := _transition_serial
	var bomb_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.7
	sphere.height = 1.4
	bomb_mesh.mesh = sphere
	bomb_mesh.material_override = Textures.material(
		"metal", Color(0.08, 0.08, 0.12), 0.3)
	bomb_mesh.set_meta("transition_transient", true)
	add_child(bomb_mesh)
	bomb_mesh.global_position = pos + Vector3(0, 0.7, 0)
	var fuse_label := Label3D.new()
	fuse_label.text = str(int(fuse_sec))
	fuse_label.font_size = 128
	fuse_label.modulate = Color(1.0, 0.85, 0.3)
	fuse_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fuse_label.set_meta("transition_transient", true)
	add_child(fuse_label)
	fuse_label.global_position = pos + Vector3(0, 2.2, 0)
	_big_bomb_fuse(pos, source, damage_mult, fuse_sec,
		radius_bonus, bomb_mesh, fuse_label,
		fuse_serial, fuse_act, fuse_transition)

## No proximity trigger (Micheal 2026-12-21
## 11:06 EST): ability bomb and death bomb both
## burn the full 3s fuse. The round-seventy
## proximity break exploded the death bomb at
## about 0.8s with the killer standing on it,
## while the label still said 3.
func _big_bomb_label(fuse_sec: float,
		fuse_label: Label3D, fuse_serial: int,
		fuse_act: int, fuse_transition: int) -> void:
	var waited := 0.0
	while waited < fuse_sec:
		await get_tree().create_timer(0.1, false).timeout
		waited += 0.1
		if fuse_serial != _run_serial \
				or fuse_act != act \
				or fuse_transition \
					!= _transition_serial \
				or not is_instance_valid(fuse_label):
			return
		fuse_label.text = str(maxi(1,
			int(ceil(fuse_sec - waited))))

func _big_bomb_fuse(pos: Vector3, source: Node3D,
		damage_mult: float, fuse_sec: float,
		radius_bonus: float, bomb_mesh: Node3D,
		fuse_label: Label3D, fuse_serial: int,
		fuse_act: int, fuse_transition: int) -> void:
	# One exact fuse timer. Sequential 0.1s timers
	# added a frame of coroutine overhead each and
	# stretched the labelled 3s fuse past 3.4s.
	_big_bomb_label(fuse_sec, fuse_label,
		fuse_serial, fuse_act, fuse_transition)
	await get_tree().create_timer(
		fuse_sec, false).timeout
	if is_instance_valid(bomb_mesh):
		bomb_mesh.queue_free()
	if is_instance_valid(fuse_label):
		fuse_label.queue_free()
	if fuse_serial != _run_serial \
			or fuse_act != act \
			or fuse_transition != _transition_serial:
		return
	var bomb_radius := (6.0 + radius_bonus) * (1.0 + (
		_effect("big_bomb_radius")
		if source == _player else 0.0))
	_ring(pos + Vector3(0, 0.4, 0),
		Color(1.0, 0.5, 0.15), bomb_radius)
	_burst(pos + Vector3(0, 1.0, 0),
		Color(1.0, 0.5, 0.15), 80, 10.0)
	var boom_team := "player" \
		if source == _player \
		or _is_friendly_body(source) else str(source.health_node.team)
	for foe in _foe_candidates(source):
		if foe == source:
			continue
		var bomb_dist: float = \
			foe.global_position.distance_to(pos)
		if bomb_dist < bomb_radius:
			var foe_health: Variant = \
				RivalRelicProcs.health_of(foe)
			if foe_health != null:
				foe_health.take_hit({
					"damage": lerpf(BIG_BOMB_DAMAGE,
						BIG_BOMB_RIM_DAMAGE,
						bomb_dist / bomb_radius)
						* damage_mult,
					"kind": "blunt", "mode": "melee",
					"team": boom_team,
					"from": source, "chain": true,
					"blast": true})

## Gambit reward (Micheal 2026-12-19): Act 4 progression
## success turns ONE grey relic uncommon. Player picks the
## relic, then picks its green defense affix; luck/grind
## repeatable every Act 4 clear. Skip keeps grey.
func _show_gambit_relic_upgrade() -> void:
	# Gambit builds affixes up the mastery ladder:
	# defense, then offense, then synergy. A relic
	# with all three is done here.
	var open_relics: Array = []
	for id in _run_relics:
		if RelicMastery.next_affix_kind(
				_run_affixes_for(str(id))) != "":
			open_relics.append(str(id))
	if open_relics.is_empty():
		_show_nemesis_offer()
		return
	_open_panel("Gambit: add an affix to one relic",
		"gambit_relic")
	var by_id := _relics_by_id()
	for id in open_relics:
		var kind := RelicMastery.next_affix_kind(
			_run_affixes_for(id))
		_panel_button("%s: add %s affix" % [
			str(by_id[id].title), kind], true,
			_gambit_pick_relic.bind(id))
	_panel_button("Skip", true, _show_nemesis_offer)

func _gambit_pick_relic(relic_id: String) -> void:
	var kind := RelicMastery.next_affix_kind(
		_run_affixes_for(relic_id))
	var rarity := str(RelicMastery.RARITY_FOR_KIND.get(
		kind, "green"))
	_open_panel("Pick a %s affix" % kind, "gambit_affix")
	for affix_id in GearAffixes.roll_affix_options(
			_rng, rarity, 3):
		var option := GearAffixes.affix_of(rarity,
			str(affix_id))
		_panel_button("%s (%s)" % [str(option["title"]),
			GearAffixes.effect_text(option)], true,
			_gambit_apply_affix.bind(relic_id,
				rarity, str(affix_id)))

func _gambit_apply_affix(relic_id: String,
		rarity: String, affix_id: String) -> void:
	var picked := GearAffixes.pick_affix(rarity, affix_id)
	if bool(picked.get("ok", false)):
		_run_relic_affixes[relic_id] = \
			RelicMastery.merge_affix(
				_run_affixes_for(relic_id), picked)
		_meta.merge_mastery_affix(_class_id,
			relic_id, picked)
		_meta.save_meta()
		_sync_relic_tree()
		_show_toast("%s gains %s" % [
			str(_relics_by_id()[relic_id].title),
			str(picked["title"])])
	_show_nemesis_offer()

## Extract vs Face Nemesis after Act 4 clears. Extract
## keeps the Act 4 victory law: retain one, then end.
func _show_nemesis_offer() -> void:
	NemesisAct5.offer(
		{"act4_cleared": true, "act": act,
		"rivals": _meta.rival_state,
		"difficulty": _meta.difficulty})
	_open_panel("Act Four beaten. Nemesis is free loot.", "nemesis_choice")
	_panel_button("Extract", true, _extract_run)
	_panel_button("Face Nemesis", true, _face_nemesis)

## Nemesis identity: mirror (farm skin, worst-enemy
## archetype) until prestige, weekly named rival after.
func _nemesis_identity() -> Dictionary:
	var name_to_arch := {}
	for entry in RivalRoster.ENTRIES:
		name_to_arch[str(entry["name"])] = str(entry["archetype"])
	# Mirror wears the skin the player is using: the live
	# player vessel, never a stale meta copy (Micheal
	# 2026-12-20, nemesis wore the original skin).
	var live_vessel: Dictionary = _player.vessel_data \
		if _player != null \
		and not _player.vessel_data.is_empty() \
		else _meta.vessel_data
	return MirrorNemesis.identity(_meta.prestige_tier(),
		_meta.rival_state, name_to_arch, _scoreboard,
		_class_id, live_vessel, _meta.class_stats)

## Nemesis relics (Micheal 2026-12-21 10:14 EST):
## Normal 1, Hard 2, Hell 3, Nightmare 4,
## Endless 5. Arena setup tops the nemesis slot
## up to the ladder, synergy-weighted draft.
static func nemesis_relic_target(difficulty: int,
		endless: bool) -> int:
	if endless:
		return 5
	return clampi(difficulty, 0, 3) + 1

## Face Nemesis: the toolkit plans the arena by disposition
## lookup (never rivals[0]), opens it exactly once, and this
## dispatch builds Act 5 and marks the duel bodies. The choice
## panel closes first, so no live button can rebuild the arena.
func _face_nemesis() -> void:
	if act != 3 or _run_over or _rivals.is_empty():
		return
	var choice: Dictionary = NemesisAct5.choose({"act4_cleared": true,
		"act": act, "rivals": _meta.rival_state,
		"difficulty": _meta.difficulty}, "face_nemesis")
	if not bool(choice.get("ok", false)):
		return
	var names: Array = []
	for entry in _rival_roster():
		names.append(str(entry["name"]))
	var identity := _nemesis_identity()
	var plan: Dictionary = _nemesis_toolkit.begin_arena(
		names, _meta.rival_state,
		func(rival_state: Dictionary) -> Dictionary:
			return NemesisAct5.ally_for(
				{"rivals": rival_state}))
	if bool(identity.get("mirror", false)):
		# Mirror body: worst-enemy archetype if fielded,
		# else repurpose slot 0; farm skin either way.
		var mirror_idx := 0
		for i in _rivals.size():
			if _rival_archetype(i) == str(identity["archetype"]):
				mirror_idx = i
				break
		plan["nemesis_index"] = mirror_idx
		plan["nemesis_name"] = "Mirror"
		plan["ok"] = not _rivals.is_empty()
	if not bool(plan.get("ok", false)):
		return
	_panel.visible = false
	_panel_id = ""
	act = NemesisAct5.ACT5_INDEX
	build_act(act)
	# Arena bonus, not total scaling (round one
	# hundred forty-seven): build_act already put
	# difficulty HP/damage on this body. Applying
	# the total table again double-stacked it.
	var bonus: Dictionary = NemesisAct5.arena_bonus({
		"difficulty": _meta.difficulty})
	var nemesis_idx := int(plan.get("nemesis_index", -1))
	if nemesis_idx >= 0 and nemesis_idx < _rivals.size():
		var nemesis: Node3D = _rivals[nemesis_idx]
		if bool(identity.get("mirror", false)):
			nemesis.become_mirror(identity["vessel"],
				str(identity["archetype"]))
			_apply_rival_mobility(nemesis,
				str(identity["archetype"]),
				int(nemesis.get_meta("level", 1)))
		elif str(plan.get("nemesis_name", "")) != "":
			nemesis.rival_name = str(plan["nemesis_name"])
		nemesis.set_meta("nemesis_body", true)
		# Nemesis relic ladder top-up before arena
		# scaling, so relic HP/damage ride under it.
		var relic_target := nemesis_relic_target(
			_meta.difficulty, _endless)
		if _rival_relics.size() == _rivals.size():
			var draft_arch := str(identity["archetype"]) \
				if bool(identity.get("mirror", false)) \
				else _rival_archetype(nemesis_idx)
			var guard := 0
			while _rival_relics[nemesis_idx].size() \
					< relic_target and guard < 8:
				guard += 1
				var pool: Array = []
				for relic in _relics:
					if relic.id not in \
							_rival_relics[nemesis_idx]:
						pool.append(relic.id)
				var rng := RandomNumberGenerator.new()
				rng.seed = RunConfig.derive_seed(
					run_seed, act) + 515151 \
					+ guard * 104729
				var pick := RelicSynergy.draft_pick(
					pool, _rival_relics[nemesis_idx],
					draft_arch, rng)
				if pick == "":
					break
				_rival_relics[nemesis_idx].append(pick)
			_apply_rival_relics(nemesis_idx,
				float(_rival_roster()[nemesis_idx]["hp"]))
		nemesis.max_health *= float(bonus.get("hp_mult", 1.0))
		nemesis.health = nemesis.max_health
		if nemesis.attacker:
			nemesis.attacker.damage_scale *= float(
				bonus.get("damage_mult", 1.0))
			nemesis.set_meta("base_damage_scale",
				float(nemesis.get_meta("base_damage_scale",
					nemesis.attacker.damage_scale))
				* float(bonus.get("damage_mult", 1.0)))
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
	# One nemesis (Micheal 2026-12-20): every other
	# rival body leaves the arena, ally excepted.
	for i in _rivals.size():
		if i == nemesis_idx or i == ally_idx:
			continue
		_park_bystander(_rivals[i])
	_sync_rival_companions()
	_show_toast("Face Nemesis: %s" % str(
		identity.get("name", _nemesis_toolkit.nemesis_name)))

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
			_class_id, _meta.week_key_now())
		if lvl == 0:
			_show_toast("Weekly relic upgrade already spent.")
			return
	var claim: Dictionary = _nemesis_toolkit.claim_premium(choice)
	if not bool(claim.get("ok", false)):
		return
	if choice == "epic_cartridge" \
			and "bubble_trappers" not in _meta.owned_cartridges:
		_meta.owned_cartridges.append("bubble_trappers")
	elif choice == "main_ability_upgrade":
		# Persisted in meta: the claim ends the run, so
		# a session-only mult paid zero (round nineteen).
		_meta.main_ability_mult += 0.5
	_meta.save_meta()
	_panel.visible = false
	_panel_id = ""
	_show_toast("Claimed: " + NemesisAct5.reward_label(choice).split("\n")[0])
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
	_invalidate_foe_snapshot()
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

func _spawn_summon(at: Vector3, team: String = "player",
		owner: Node3D = null) -> void:
	_invalidate_foe_snapshot()
	# Bounded summons: vampiric kills appended a creature
	# forever, each with brain/anim/labels ticking all act.
	# One shared cap across player and rival summons.
	var live := 0
	for c in _creatures:
		if is_instance_valid(c) and bool(c.get_meta("summoned", false)) and c.alive: live += 1
	if live >= 6: return
	var bat: Node3D = Creature.new()
	bat.setup("shadow_bat")
	bat.set_meta("shadow_bat", true)
	# Main is PROCESS_MODE_ALWAYS: without this the summon
	# inherits ALWAYS and fights behind the pause panel.
	bat.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(bat)
	bat.global_position = at + Vector3(0, 2, 0)
	bat.health_node.team = team
	bat.set_meta("summoned", true)
	bat.set_meta("summon_owner", owner if owner != null else _player)
	bat.visible = not _player_stealthed() \
		if team == "player" else not _body_stealthed(owner)
	_wire_brain(bat)
	bat.brain.enabled = true
	# Damage-reaction wiring like every other body
	# (round twenty-eight): summons had only died, so
	# procs, lifesteal, stealth-break, and feedback
	# were dead both directions.
	bat.health_node.damaged.connect(
		_on_body_damaged.bind(bat))
	bat.health_node.died.connect(_on_creature_died.bind(bat))
	_creatures.append(bat)
	_cull_range(bat, 44.0)

## Kill credit (round ninety-three): the last hit
## takes the kill, DoT tick included. Indirect
## damage credits its owner: a summon's owner, the
## player for a charmed beast or shrine turret.
## Companions already hit as their owner.
func _kill_credit(victim: Node3D) -> Variant:
	var health: Variant = _player_health \
		if victim == _player else victim.get("health_node")
	if health == null:
		return null
	var killer: Variant = health.last_attacker
	if killer == null or not is_instance_valid(killer):
		return null
	if killer.has_meta("summon_owner"):
		var owner: Variant = killer.get_meta("summon_owner")
		if owner != null and is_instance_valid(owner):
			return owner
	if bool(killer.get_meta("endless_turret", false)) \
			or str(killer.get("kind")) == "turret" \
			or bool(killer.get_meta("charmed", false)):
		return _player
	return killer

## Rivals level and farm their own (round
## ninety-three): a rival kill banks the same XP
## into its level curve and the same shards into
## its own farm bank the player would have earned.
## Loot and relic procs ride the death handlers.
func _award_rival_kill(killer: Variant, xp: int,
		shards: int) -> void:
	if killer == null or not is_instance_valid(killer) \
			or killer not in _rivals:
		return
	killer.set_meta("xp",
		float(killer.get_meta("xp", 0.0)) + float(xp))
	if _is_mirror(killer):
		return
	var entry := _rival_entry(_rival_name_of(killer))
	entry["met"] = true
	entry["shards_banked"] = int(
		entry.get("shards_banked", 0)) + shards
	entry["shards_earned"] = int(
		entry.get("shards_earned", 0)) + shards
	_meta.stats_dirty = true

## Neutral assist (round sixty-three shaping, hooked
## round ninety-three): a neutral rival landing the
## kill on an enemy rival or hostile animal earns
## reputation toward the player.
func _neutral_assist(killer: Variant,
		victim_disp: String) -> void:
	if killer == null or not is_instance_valid(killer) \
			or killer not in _rivals:
		return
	if victim_disp in ["enemy", "nemesis", "hostile"]:
		_neutral_rep_add(killer, 15.0)

func _on_rival_died(rival: Node3D) -> void:
	# Revive Grace parity (round 21): healer L10 rival
	# death becomes a 50% revive once per run, before
	# death_handled, kill credit, XP, shards, or nemesis
	# reward can pay. Ring/burst only, no toast label.
	var revive_arch := str(rival.get_meta("archetype", ""))
	var revive_level := int(rival.get_meta("level", 1))
	if RivalRelicProcs.revive_grace_applies(revive_arch,
			revive_level,
			bool(rival.get_meta("revive_grace_used", false)),
			AutoLevels.effect(revive_arch, revive_level,
				"revive_grace")) and not _run_over:
		rival.set_meta("revive_grace_used", true)
		rival.health_node.health = \
			rival.health_node.max_health * 0.5
		_ring(rival.global_position + Vector3(0, 0.4, 0),
			Color(0.4, 1.0, 0.55), 4.5)
		_burst(rival.global_position + Vector3(0, 1.0, 0),
			Color(0.4, 1.0, 0.55), 64, 7.0)
		return
	# One death, one credit, one pair of bats: a second
	# died emit for the same life pays nothing again
	# (Zephyr/Artemis double death, Micheal 2026-12-19).
	# Respawn clears the mark for the next life.
	if bool(rival.get_meta("death_handled", false)):
		return
	rival.set_meta("death_handled", true)
	var credit: Variant = _kill_credit(rival)
	# Deaths record only when the player dealt it
	# (Micheal 2026-12-20): rival-on-rival and animal
	# kills record nothing on the card.
	if not _is_mirror(rival) \
			and credit == _player:
		var dead_entry := _rival_entry(_rival_name_of(rival))
		dead_entry["met"] = true
		dead_entry["deaths"] = int(dead_entry.get("deaths", 0)) + 1
		_meta.stats_dirty = true
	if _rivals.find(rival) >= 0 and _rival_archetype(_rivals.find(rival)) == "bomber":
		_bomber_death_boom(rival.global_position, rival)
	_blood(rival.global_position + Vector3(0, 1.2, 0), 40.0)
	var finish_nemesis_repeat := false
	if act >= 4 and bool(rival.get_meta("nemesis_body", false)) \
			and credit != _player:
		# Kill credit: another hand took the nemesis.
		# No prestige, no free loot, no reward week;
		# Act Four already banked, the run settles.
		_show_toast("The Nemesis falls to another hand.")
		finish_nemesis_repeat = true
	elif act >= 4 and bool(rival.get_meta("nemesis_body", false)):
		# Free loot if you win; the Nightmare kill is
		# also the prestige divergence (13:30 EST).
		_meta.record_nemesis_kill(_meta.difficulty)
		# Toolkit resolves the kill once; the reward week persists
		# now, before any choice, so death/restart/repeat clicks
		# can never re-offer this week's premium.
		var reward: Dictionary = _nemesis_toolkit.begin_reward(
			_meta.week_key_now(), _meta.nemesis_reward_week,
			func(week: String,
					rewarded: String) -> Dictionary:
				return NemesisAct5.resolve_kill({
					"season_week": week,
					"nemesis_reward_week": rewarded}))
		if bool(reward.get("ok", false)):
			_meta.nemesis_reward_week = str(reward.get("reward_week", ""))
			_meta.save_meta()
			_show_toast("Nemesis down")
			var nemesis_premium: Array = reward.get("reward_choices", [])
			if not nemesis_premium.is_empty():
				_open_panel("Nemesis Reward", "nemesis_premium")
				# Plain labels, honest greys (round
				# one hundred thirty-three): raw ids
				# told him nothing, and a choice that
				# pays nothing (no kept relic yet,
				# cartridge already owned) must read
				# grey with its reason, never a trap.
				var sub := Label.new()
				sub.text = "Nemesis down. Choose one reward."
				sub.autowrap_mode = \
					TextServer.AUTOWRAP_WORD_SMART
				sub.add_theme_font_size_override(
					"font_size", 18)
				_panel_box.add_child(sub)
				for choice in nemesis_premium:
					var cid := str(choice)
					var label := \
						NemesisAct5.reward_label(cid)
					var enabled := true
					if cid == "kept_relic_upgrade":
						var kept: Dictionary = _meta.kept_relic_for(
							_class_id)
						if kept.is_empty():
							enabled = false
							label = "Upgrade kept relic\nNo kept relic for this class yet"
						elif int(kept.get("level", 1)) >= 5:
							enabled = false
							label = "Upgrade kept relic\nAlready level 5"
						elif not _meta.weekly_upgrade_available(
							_meta.week_key_now()):
							enabled = false
							label = "Upgrade kept relic\nThis week's upgrade already spent"
					elif cid == "epic_cartridge" \
							and "bubble_trappers" \
							in _meta.owned_cartridges:
						enabled = false
						label = "Epic cartridge: Bubble Trappers\nAlready owned"
					var btn := _panel_button(label,
						enabled,
						_apply_nemesis_premium.bind(cid))
					btn.custom_minimum_size.y = 64.0
				# Compact panel: three choices never
				# needed the full-height sheet, and
				# the shorter panel leaves the toast
				# room to sit clear above it.
				_panel.offset_top = -175.0
				_panel.offset_bottom = 175.0
				_sync_toast()
			var nemesis_repeat: Dictionary = reward.get("repeat_reward", {})
			if not nemesis_repeat.is_empty():
				_earn_shards(int(nemesis_repeat.get("shards", 0)), "nemesis")
				_earn_premium_class(int(nemesis_repeat.get("gems", 0)))
				finish_nemesis_repeat = true
	# Dead means dead: brain, motor, and collision off
	# now, so an invisible corpse never drives itself
	# into the player during the respawn wait. Respawn
	# and reveal re-enable (Vex hunt, 2026-12-19).
	rival.velocity = Vector3.ZERO
	rival.move_input = Vector2.ZERO
	_disable_body(rival)
	var rival_anim := _body_anim(rival)
	if rival_anim != null:
		rival_anim.start_death_fall()
	else:
		rival.visible = false
	rival.set_meta("respawn_left",
		12.0 + _endless_respawn_delay_next)
	_endless_respawn_delay_next = 0.0
	if _endless and bool(rival.get_meta(
			"endless_nemesis", false)) \
			and credit == _player:
		# No tell while it lived; death pays like one.
		_earn_shards(25, "nemesis")
		_earn_premium_class(5)
		_meta.grant_mastery_seal()
		_show_toast("That was no ordinary rival. +25 shards, +5 gems. Mastery seal earned: finish it at the farm Shop.")
		if _meta.endless_fireworks_unlocked:
			_endless_fireworks()
	_rival_relic_kill(credit,
		rival.global_position, true)
	_stealth_kill_reset(credit)
	if credit == _player and _effect("feather_step") > 0.0:
		_player._dash_cooldown = 0.0
	if credit == _player and _effect("vampiric_swarm") > 0.0:
		_heal_player(5.0)
		_spawn_summon(rival.global_position)
	if credit == _player:
		_on_relic_kill(true)
	if credit == _player:
		if RunEconomy.roll_gem(RunEconomy.gem_chance_enemy(true), _rng):
			_spawn_gem_drop(rival.global_position)
		_healer_kill_grace(rival.global_position)
		_gain_xp(25, rival.global_position)
		var rival_shards := _earn_shards(5,
			"rival:" + rival.rival_name)
		_stats["kills"] += 1
		_score_row()["rival_kills"] = int(_score_row()["rival_kills"]) + 1
		var score_rival := _score_rival_row(rival)
		score_rival["kills"] = int(score_rival["kills"]) + 1
		_record_rival_kill(rival)
		_show_toast("Rival down. +%d shards." % rival_shards)
		_roll_endless_gift(true)
		for id in rival.bag.counts.keys():
			_bag.add(_items[id], int(rival.bag.counts[id]) / 2)
		_spawn_roost_bats(rival.global_position)
	if credit in _rivals and credit != rival:
		_award_rival_kill(credit, 25, 5)
		for id in rival.bag.counts.keys():
			credit.bag.add(_items[id],
				int(rival.bag.counts[id]) / 2)
		_neutral_assist(credit, str(_rival_entry(
			_rival_name_of(rival)).get(
				"disposition", "enemy")))
	# Dead drops the bag whoever dealt it (round
	# eighty-five): rival-on-rival and creature
	# kills used to respawn Artemis with her whole
	# bag free, supply cache stacking on top.
	rival.bag.counts.clear()
	rival.bag.items.clear()
	if finish_nemesis_repeat:
		# Repeat-week kill: small reward banked above, run ends
		# here once kill credit and loot have landed.
		_panel.visible = false
		_panel_id = ""
		_end_run(true)

## Stealth kill resets vanish (auto L10 Nightmare
## Veil, promised both sides, wired round twenty-two):
## a kill dealt from stealth (opener stamp, fan, or
## still veiled) resets the vanish clock. Player dash
## cooldown zeroes; rival Lilith kit clock zeroes.
func _stealth_kill_reset(killer: Variant) -> void:
	if killer == null or not is_instance_valid(killer):
		return
	var stamp := float(killer.get_meta(
		"stealth_kill_stamp", -99.0)) if killer.has_meta(
		"stealth_kill_stamp") else -99.0
	var fresh: bool = GameClock.now() - stamp <= 2.0
	if killer == _player:
		if _effect("nightmare_veil") > 0.0 \
				and (fresh or _player_stealthed()):
			_player._dash_cooldown = 0.0
			killer.set_meta("stealth_kill_stamp", -99.0)
	elif killer in _rivals:
		var arch := str(killer.get_meta("archetype", ""))
		var level := int(killer.get_meta("level", 1))
		if AutoLevels.effect(arch, level,
				"nightmare_veil") > 0.0 \
				and (fresh or _body_stealthed(killer)):
			killer.set_meta("kit_cd", 0.0)
			killer.set_meta("stealth_kill_stamp", -99.0)

## Crimson Aegis (Micheal 2026-12-20, still OP):
## rival kills only, never animal farming; grant
## 3 shield shaping (was 6) and it decays away.
func _on_relic_kill(rival_kill: bool = false) -> void:
	if rival_kill and _effect("crimson_aegis") > 0.0:
		_player_health.grant_decaying_bubble(
			3.0 * float(_relic_behavior(
				"crimson_aegis")["stat_mult"]))
	if _effect("bloodrush") > 0.0:
		_heal_player(2.0 * float(_relic_behavior("bloodrush")["heal_cap_mult"]))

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
	if bool(creature.get_meta("death_handled", false)):
		return
	creature.set_meta("death_handled", true)
	_invalidate_foe_snapshot()
	var credit: Variant = _kill_credit(creature)
	if bool(creature.get_meta("endless_turret", false)):
		_disable_body(creature)
		creature.visible = false
		_burst(creature.global_position + Vector3(0, 1.0, 0),
			Color(1.0, 0.55, 0.2), 60, 8.0)
		_show_toast("Turret down. Rebuild at the shrine.")
		return
	if bool(creature.get_meta("summoned", false)):
		_creatures.erase(creature)
		creature.queue_free()
		return
	_rival_relic_kill(credit,
		creature.global_position, false)
	_stealth_kill_reset(credit)
	if credit == _player and _effect("feather_step") > 0.0:
		_player._dash_cooldown = 0.0
	if credit == _player and _effect("vampiric_swarm") > 0.0:
		_heal_player(5.0)
		_spawn_summon(creature.global_position)
	if credit == _player:
		_on_relic_kill(false)
	var impact := ImpactFeedback.new()
	impact.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(impact)
	impact.trigger("kill")
	get_tree().create_timer(1.0, false).timeout.connect(impact.queue_free)
	_blood(creature.global_position + Vector3(0, 1.0, 0), 30.0)
	_disable_body(creature)
	_creatures.erase(creature)
	if bool(creature.get_meta("spawn_plan", false)):
		_dead_spawn_plan.append(creature)
	if creature.is_in_group("targets"):
		creature.remove_from_group("targets")
	creature.set_process(false)
	creature.set_physics_process(false)
	for child in creature.get_children():
		if child.name != "LimbAnim":
			child.set_process(false)
			child.set_physics_process(false)
	var creature_anim := _body_anim(creature)
	if creature_anim != null:
		creature_anim.set_process(true)
		creature_anim.start_death_fall()
		if bool(creature.get_meta("spawn_plan", false)):
			pass # LimbAnim hides the corpse and stops
		else:
			get_tree().create_timer(0.55, false).timeout.connect(_free_now.bind(creature))
	else:
		creature.visible = false
		if not bool(creature.get_meta("spawn_plan", false)):
			_free_now(creature)
	if _sound:
		_sound.play_at("die", creature.global_position)
	if credit == _player:
		if RunEconomy.roll_gem(RunEconomy.gem_chance_enemy(false), _rng):
			_spawn_gem_drop(creature.global_position)
		_healer_kill_grace(creature.global_position)
		_gain_xp(12, creature.global_position)
		var creature_shards := _earn_shards(2, "creature")
		# Hide law: prey 40%, bat 10%, beast-skin seasonal 100%.
		var hide_chance := 0.40 if creature.kind in ["rat", "rabbit", "fawn"] else 0.10 if creature.kind == "bat" else 1.0 if creature.kind in ["beast", "boar", "stag", "wolf"] else 0.0
		if _rng.randf() < hide_chance:
			_bag.add(_items["hide"], _rng.randi_range(1, 3) if creature.kind == "beast" else 1)
		# Reagents roll seeded; venison/boar meat replace the
		# generic meat, everything else pays meat as shipped.
		var reagents := SeasonalAnimals.reagent_drops_for(
			creature.kind, _rng.randi())
		var loot_bits: Array[String] = []
		var got_meat := false
		for item_id in reagents:
			_bag.add(_items[item_id], int(reagents[item_id]))
			loot_bits.append("+%s x%d" % [
				SeasonalAnimals.title_for(item_id),
				int(reagents[item_id])])
			if item_id in ["venison", "boar_meat"]:
				got_meat = true
		if creature.kind == "wolf" and (act >= 4 or _endless):
			# Wolf fur: top-tier permanent armor material,
			# banked to meta for the Armory legendary forge.
			_meta.wolf_fur += PermanentLegendary.FUR_PER_WOLF
			loot_bits.append("+wolf fur")
		if not got_meat:
			_bag.add(_items["meat"], 1)
			loot_bits.append("+meat")
		# Kills are rivals only; animals never count.
		_meta.save_meta()
		_show_toast("%s down. %s +%d shards" % [
			creature.SPECS[creature.kind]["title"],
			" ".join(loot_bits), creature_shards])
		_roll_endless_gift(false)
		if creature.kind != "bat":
			_spawn_roost_bats(creature.global_position)
	if credit in _rivals:
		_award_rival_kill(credit, 12, 2)
		var r_hide := 0.40 if creature.kind in ["rat", "rabbit", "fawn"] else 0.10 if creature.kind == "bat" else 1.0 if creature.kind in ["beast", "boar", "stag", "wolf"] else 0.0
		if _rng.randf() < r_hide:
			credit.bag.add(_items["hide"],
				_rng.randi_range(1, 3)
				if creature.kind == "beast" else 1)
		var r_reagents := SeasonalAnimals.reagent_drops_for(
			creature.kind, _rng.randi())
		var r_meat := false
		for item_id in r_reagents:
			credit.bag.add(_items[item_id],
				int(r_reagents[item_id]))
			if item_id in ["venison", "boar_meat"]:
				r_meat = true
		if not r_meat:
			credit.bag.add(_items["meat"], 1)
		if creature.kind in ["beast", "boar", "wolf", "bat"]:
			_neutral_assist(credit, "hostile")
		if creature.kind != "bat":
			_spawn_roost_bats(creature.global_position)
func _on_player_damaged(amount: float, hit: Dictionary) -> void:
	_score_damage(amount, hit, _player)
	# Endless companion down (shaping): a hit that
	# drops you under 20% downs the companion until
	# shrine revive or morning.
	if _endless and amount > 0.0 \
			and not _endless_companion_down \
			and _meta.has_unlock("companion") \
			and _player_health.health > 0.0 \
			and _player_health.health < _max_health * 0.2:
		_endless_companion_down = true
		_show_toast("Companion down. Revive at the shrine.")
	if amount > 0.0:
		_merlin_melee_knockback(_player, hit)
	# Poison arrives Act 3 (Micheal): rat bites poison from
	# Act 3 on, never before.
	var hitter: Variant = hit.get("from", null)
	if amount > 0.0 and ActGating.poison_allowed(act) \
			and hitter != null and is_instance_valid(hitter) \
			and str(hitter.get("kind")) == "rat":
		var se: Node = _player.get_node_or_null("StatusEffects")
		if se == null:
			se = load("res://addons/status_effects/status_effects.gd").new()
			se.name = "StatusEffects"
			_player.add_child(se)
		se.apply_stack("poison", 2.0, 4.0, hitter, 5, false, "enemy")
	if amount > 0.0:
		# Chest channel is live (Micheal 2026-12-19):
		# damage breaks it. Fight or flee.
		_chest_interrupt = true
	# Bats dive Lilith but deal zero damage; her
	# lifesteal vs bats stays (Micheal 07:00 EST).
	# Zero damage never breaks her stealth.
	if _class_id == "phantom" and hit.get("from") != null and is_instance_valid(hit.get("from")) and str(hit.get("from").get("kind")) == "bat":
		_heal_player(amount)
		_health = _player_health.health
		return
	# Any damage taken breaks stealth, bleed ticks
	# included (Micheal 07:01 EST).
	if amount > 0.0:
		_break_player_stealth()
		# Pip guard (Micheal 07:49): attacker stunned
		# 2s, ICD 10, pet deals no damage. Attacker
		# already hit the owner, so disposition is
		# settled; friendly never attacks. A killing
		# blow stuns nobody (round one hundred
		# twenty-one, rival parity).
		if _player_health.health > 0.0 \
				and _meta.has_unlock("companion") \
				and not _endless_companion_down \
				and Companions.valid_kind(
					_meta.companion_choice) == "pet" \
				and hitter != null \
				and is_instance_valid(hitter) \
				and hitter != _player:
			var now_p := GameClock.now()
			if float(get_meta("pet_next", 0.0)) <= now_p:
				set_meta("pet_next",
					now_p + Companions.PET_ICD)
				StunGate.apply(hitter,
					Companions.PET_STUN)
				_play_companion_chirp("pet", "act")
	if bool(hit.get("status_tick", false)):
		_health = _player_health.health
		return
	_health = _player_health.health
	if bool(hit.get("dodged", false)):
		# No floating word labels: a dodge reads as a pale
		# ring + burst + tick, never silent like a whiff.
		_ring(_player.global_position + Vector3(0, 0.4, 0),
			Color(0.85, 0.9, 1.0), 1.6)
		_burst(_player.global_position + Vector3(0, 1.0, 0),
			Color(0.85, 0.9, 1.0), 18, 4.0)
		_beep(880.0, 0.06)
		return
	if amount > 0.0:
		_blood(_player.global_position + Vector3(0, 1.2, 0), amount)
		var player_anim := _body_anim(_player)
		if player_anim != null:
			player_anim.flinch(hit.get("direction", Vector3.ZERO), bool(hit.get("crit", false)))
			player_anim.hit_flash(bool(hit.get("crit", false)))
		_shake = 0.35 * _impact_scale()
		_beep(110.0, 0.12)

## Class economy recording (Micheal 2026-12-19): every
## gold / premium gem this class earns in a match lands in
## lifetime class stats at the same point the wallet moves.
## Record before earn_* so its save carries the stat too.
func _earn_gold_class(amount: int, exempt: bool = false) -> int:
	if amount <= 0:
		return 0
	var paid: int = _meta.earn_gold(amount, exempt)
	ClassStats.record(_meta.class_stats, _class_id,
		"gold_earned", paid)
	_stats["gold"] += paid
	return paid

func _earn_premium_class(amount: int) -> void:
	if amount <= 0:
		return
	ClassStats.record(_meta.class_stats, _class_id,
		"premium_earned", amount)
	_stats["gems"] += amount
	_meta.earn_gems(amount)

## Shards bank the second they are earned, no pile at risk.
## Featured season act pays x1.5; every earn ceils, no remainder.
func _earn_shards(amount: int, source: String = "misc") -> int:
	if amount <= 0:
		return 0
	if _gambit.is_empty():
		_gambit = Gambit.new_state()
	_gambit["unbanked"] = _meta.unbanked_shards
	var unix := int(Time.get_unix_time_from_system())
	# Ceil to whole shard, no remainder math. Responsive earn.
	# Bonus factors fold into rival kills too: featured
	# act, endless loop, prestige.
	var bonus_mult := GambitOutcome.featured_earn(1, unix, act + 1) \
		* (1.0 + 0.25 * _endless_loop) \
		* (1.0 + float(_meta.prestige_perks().get("shard_bonus_pct", 0.0)))
	var exact := amount * bonus_mult * 0.5
	var base := int(ceil(exact))
	var added := 0
	if source.begins_with("rival:"):
		added = Gambit.earn_rival_kill(_gambit,
			source.trim_prefix("rival:"), _meta.difficulty,
			bonus_mult)
	else:
		added = Gambit.earn(_gambit, base, source, _meta.difficulty)
	if source.begins_with("rival:"):
		added = int(ceil(added * 0.5))
	_stats["shards"] += added
	ClassStats.record(_meta.class_stats, _class_id,
		"shards_earned", added)
	# No bank, no lose-half: shards are yours the second earned.
	_meta.earn(added, true)
	_meta.unbanked_shards = 0
	_gambit["unbanked"] = 0
	return added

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
				"is_animal": foe in _creatures, "seen": brain.sees_finder.call(foe) if brain.sees_finder.is_valid() else true, "avoid": false,
				# Tag-team focus: the friendly teammate
				# peels foes on the player first.
				"focus": (body in _rivals and TeamSynergy.is_friend_disposition(str(_rival_entry(body.rival_name).get("disposition", "enemy"))) and foe != _player and _player != null and foe.global_position.distance_to(_player.global_position) <= 12.0) or (foe in _creatures and str(foe.get("kind")) == "turret" and _endless_safe_protected())})
		return out
	var archetype := "assassin"
	if body in _rivals:
		archetype = _rival_archetype(_rivals.find(body))
		body.set_meta("archetype", archetype)
		body.set("class_id", archetype)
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
	# Class weapon law for rival crafting too: priority
	# first in the Brain, then only allowed weapons.
	brain.recipes = WeaponRestrictions.rival_recipes(
		archetype, _recipes)
	brain.must_have = "bandage"
	# Bandage first, cooked meat second under 50%
	# (Micheal 2026-12-21 09:17): rivals carried
	# cooked meat they never ate, policy named
	# bandage only.
	brain.heal_policy = [{"id": "bandage", "below": 0.8},
		{"id": "cooked_meat", "below": 0.5}]
	# Heal parity: Vesta bandage drinks heal_mult +
	# bandage_mult + inherent, live by level, same fold
	# the player bandage uses.
	brain.heal_mult_finder = func() -> float:
		var lvl := int(body.get_meta("level", 1))
		return 1.0 + AutoLevels.effect(archetype, lvl, "heal_mult") \
			+ AutoLevels.effect(archetype, lvl, "bandage_mult") \
			+ _rival_relic_effect(body, "heal_mult") \
			+ _rival_relic_effect(body, "bandage_mult") \
			+ (0.5 if archetype == "healer" else 0.0)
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
	if str(body.get("kind")) == "shadow_bat":
		brain.sight = 999.0
		brain.engage_range = 999.0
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
		body.bag.max_slots = BAG_MAX_SLOTS
	if body.health_node != null and body.get("abilities") != null:
		# Rival base armor parity with the player table;
		# creatures keep their abilities value.
		body.health_node.armor = load(
			"res://game/class_weapons.gd").base_armor(
			str(body.get_meta("archetype", ""))) \
			if body in _rivals else float(body.abilities.armor)
	if body in _creatures or body.get("kind") != null:
		var kind := str(body.get("kind"))
		if kind in ["turret", "beast", "bat", "boar", "wolf"]:
			brain.auto_gather = false
			brain.behaviour = "hunt"
			brain.u_fight = 200.0
		elif kind in ["rat", "rabbit", "fawn", "stag"]:
			brain.auto_gather = false
			brain.behaviour = "flee"
		if kind == "turret":
			# Shrine turrets can be killed by rivals,
			# never by the player (health guard).
			body.health_node.invulnerable = not bool(
				body.get_meta("endless_turret", false))
			if body.health_node.invulnerable:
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
## are 84 nodes at 4x herbs; sorting every one with a fresh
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

## Player-side foe policy, one seam: friendly
## disposition and the nemesis ally are never targets
## for the player, turrets, or charmed creatures.
func _player_side_foe(rival: Node3D) -> bool:
	return not bool(rival.get_meta("nemesis_ally", false)) \
		and not TeamSynergy.is_friend_disposition(
			str(_rival_entry(rival.rival_name).get(
				"disposition", "enemy")))

## Player-side creature: charmed, player-team summon,
## or a friendly body's summon. Teammate, neutral,
## and nemesis ally must never hunt these (round
## twenty-eight: only charmed-for-friendly was
## excluded, so the teammate killed your bat and
## neutrals hunted your charmed beast).
func _player_side_creature(creature: Node3D) -> bool:
	if bool(creature.get_meta("charmed", false)):
		return true
	if bool(creature.get_meta("summoned", false)):
		if creature.health_node != null and \
				str(creature.health_node.team) == "player":
			return true
		var owner: Variant = creature.get_meta(
			"summon_owner") \
			if creature.has_meta("summon_owner") else null
		if owner != null and is_instance_valid(owner):
			return owner == _player \
				or _is_friendly_body(owner)
	return false

## Neutral engage roll: once per rival per act, so a
## neutral's stance holds for the act instead of
## flickering per brain tick.
func _neutral_engage_roll(body: Node3D) -> float:
	if int(body.get_meta("neutral_engage_act", -1)) != act:
		body.set_meta("neutral_engage_act", act)
		body.set_meta("neutral_engage_roll", _rng.randf())
	return float(body.get_meta("neutral_engage_roll", 1.0))

## Full defense: Micheal's own direct hit attempt on
## a neutral provokes it, dodged or soaked included,
## for the linger window. Autos never provoke.
func _provoke_neutral(hit: Dictionary, body: Node3D) -> void:
	if body not in _rivals:
		return
	var dealer: Variant = hit.get("from", null)
	if dealer == null or not is_instance_valid(dealer):
		return
	# Only Micheal's own direct hit provokes
	# (2026-12-21 07:40): autos, companions, relics,
	# summons, and charmed beasts never start it.
	# Chain/relic hits are auto hits by construction.
	if dealer != _player or bool(hit.get("chain", false)) \
			or bool(hit.get("relic", false)):
		return
	if str(_rival_entry(body.rival_name).get(
			"disposition", "enemy")) != "neutral":
		return
	body.set_meta("neutral_provoked_until",
		NeutralEngage.provoked_until(elapsed))

func _foe_stamp() -> Array:
	var stamp: Array = [Engine.get_process_frames(), Engine.get_physics_frames(), act, _started, _run_over, _player_stealthed(), _creatures.size()]
	for rival in _rivals:
		stamp.append([rival.rival_name, str(_rival_entry(rival.rival_name).get("disposition", "enemy")), rival.alive, _body_stealthed(rival), bool(rival.get_meta("arena_bystander", false)), bool(rival.get_meta("nemesis_ally", false)), float(rival.get_meta("neutral_provoked_until", -1.0))])
	return stamp

func _foe_candidates(body: Node3D) -> Array:
	if body == null or not is_instance_valid(body):
		return []
	var key := body.get_instance_id()
	var stamp := _foe_stamp()
	var hit: Dictionary = _foe_snapshot.get(key, {})
	if hit.get("stamp", []) == stamp:
		return hit["foes"]
	var foes := _foe_candidates_uncached(body)
	_foe_snapshot[key] = {"stamp": stamp, "foes": foes}
	return foes

func _foe_candidates_uncached(body: Node3D) -> Array:
	var out: Array = []
	# Arena bystanders are out of the game (round
	# one hundred one): invisible rivals everywhere
	# in the nemesis stage were bystanders still
	# hunting and hunted through foe lists.
	if bool(body.get_meta("arena_bystander", false)):
		return out
	if body in _rivals:
		# Disposition gates hunting (Micheal 2026-12-20):
		# enemy and nemesis always hunt the player,
		# neutral half as likely (per-act roll), full
		# defense when the player attacks them, friendly
		# never.
		var disp := str(_rival_entry(body.rival_name).get(
			"disposition", "enemy"))
		# Catalog neutral_engage genericized nemesis
		# out of always-hunt (round165 sync); shipped
		# law keeps nemesis hunting, mapped here.
		var hunt_disp := "enemy" if disp == "nemesis" \
			else disp
		if _started and not _run_over and not body.get_meta("nemesis_ally", false) and not _player_stealthed() and NeutralEngage.hunts_player(hunt_disp, _neutral_engage_roll(body), float(body.get_meta("neutral_provoked_until", -1.0)), elapsed):
			out.append(_player)
		for rival in _rivals:
			if rival != body and rival.alive and not _body_stealthed(rival) \
					and not bool(rival.get_meta("arena_bystander", false)) \
					and TeamSynergy.rival_foe(disp, str(
						_rival_entry(rival.rival_name).get(
						"disposition", "enemy"))) \
					and not _synergy_protected(body, rival):
				out.append(rival)
		for creature in _creatures:
			if creature.alive and (creature.kind in ["beast", "bat", "boar", "wolf"] or (creature.kind == "turret" and bool(creature.get_meta("endless_turret", false)) and (disp in ["enemy", "nemesis", "aggressive"] or elapsed < float(body.get_meta("neutral_provoked_until", -1.0))))) \
					and not (_player_side_creature(creature)
						and (disp in ["friend", "friendly",
							"neutral"]
							or bool(body.get_meta(
								"nemesis_ally", false)))) \
					and (not creature.has_meta("summon_owner")
						or creature.get_meta("summon_owner") != body):
				out.append(creature)
	elif body in _creatures:
		if body.kind == "turret":
			for rival in _rivals:
				var rdisp := str(_rival_entry(
					_rival_name_of(rival)).get(
					"disposition", "enemy"))
				if rival.alive and _rival_live(rival) and not _body_stealthed(rival) \
						and (rdisp in ["enemy", "nemesis", "aggressive"] or (rdisp == "neutral" and elapsed < float(rival.get_meta("neutral_provoked_until", -1.0)))):
					out.append(rival)
			for creature in _creatures:
				if creature.alive and creature.kind in ["beast", "bat", "boar", "wolf"] \
						and not bool(creature.get_meta("charmed", false)) \
						and not (bool(creature.get_meta("summoned", false))
							and creature.health_node.team == "player"):
					out.append(creature)
		elif bool(body.get_meta("summoned", false)):
			# A summoned bat hunts its owner's foes, exactly:
			# the old rival-side branch hunted every rival
			# except the owner, peers included (round 26).
			var owner: Variant = body.get_meta("summon_owner") \
				if body.has_meta("summon_owner") else null
			if owner != null and is_instance_valid(owner) \
					and owner != body:
				for foe in _foe_candidates(owner):
					if foe != body and foe != owner:
						out.append(foe)
			if bool(body.get_meta("shadow_bat", false)):
				for creature in _creatures:
					if creature != body and creature.alive and creature.kind != "turret" \
							and not bool(creature.get_meta("shadow_bat", false)):
						out.append(creature)
			elif body.health_node.team == "player":
				for rival in _rivals:
					if rival.alive and not _body_stealthed(rival) \
							and _player_side_foe(rival):
						out.append(rival)
			elif _started and not _run_over \
					and not _player_stealthed():
				out.append(_player)
		elif bool(body.get_meta("charmed", false)):
			# Charmed beast fights for the player: its
			# foes are player-side hostile rivals.
			for rival in _rivals:
				if rival.alive and _rival_live(rival) and not _body_stealthed(rival) \
						and _player_side_foe(rival):
					out.append(rival)
		elif _started and not _run_over and not _player_stealthed():
			out.append(_player)
	elif body == _player:
		for rival in _rivals:
			# Teammate and nemesis ally are never player
			# foes: aim, beams, stars spare them.
			if rival.alive and not _body_stealthed(rival) \
					and not bool(rival.get_meta("arena_bystander", false)) \
					and _player_side_foe(rival):
				out.append(rival)
		for creature in _creatures:
			# Bonded rabbits are not Artemis foes
			# (Micheal 2026-12-23): they gather at
			# her feet for the bond, and as aim
			# candidates snap locked the rabbit
			# 1.8m ahead so every arrow dived
			# straight into the ground, sticky
			# even turning away. Aim, autos, and
			# traps spare them; a manual shot or
			# swing can still hit one. Mara rival
			# list never carried rabbits.
			if creature.alive and creature.kind != "turret" \
					and not (_class_id == "archer"
					and creature.kind == "rabbit") \
					and not bool(creature.get_meta("charmed", false)) \
					and not (bool(creature.get_meta("summoned", false))
						and creature.health_node.team == "player"):
				out.append(creature)
	return out

## Allies for heal parity: player side is the friendly
## teammate; a friendly rival's allies are the player
## plus friendly rivals; other rivals ally with rivals
## they do not hunt. Vesta exception (beta rule): she
## heals injured rivals, never the player, so a healer
## owner's ally list never carries the player.
func _ally_candidates(body: Node3D) -> Array:
	if body == null or not is_instance_valid(body):
		return []
	var key := body.get_instance_id()
	var stamp := _foe_stamp()
	var hit: Dictionary = _ally_snapshot.get(key, {})
	if hit.get("stamp", []) == stamp:
		return hit["allies"]
	var allies := _ally_candidates_uncached(body)
	_ally_snapshot[key] = {"stamp": stamp, "allies": allies}
	return allies

func _ally_candidates_uncached(body: Node3D) -> Array:
	var out: Array = []
	if bool(body.get_meta("arena_bystander", false)):
		return out
	if body == _player:
		for rival in _rivals:
			if rival.alive and _rival_live(rival) and _is_player_friend(rival):
				out.append(rival)
		return out
	if body in _rivals:
		var disp := str(_rival_entry(body.rival_name).get(
			"disposition", "enemy"))
		var arch := str(body.get_meta("archetype", ""))
		if _is_player_friend(body) and arch != "healer":
			out.append(_player)
		for rival in _rivals:
			if rival == body or not rival.alive \
					or bool(rival.get_meta(
						"arena_bystander", false)):
				continue
			var their := str(_rival_entry(
				rival.rival_name).get("disposition", "enemy"))
			if _is_player_friend(body):
				if _is_player_friend(rival):
					out.append(rival)
			elif not TeamSynergy.rival_foe(disp, their):
				out.append(rival)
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
	# Assignment math lives in the rival glue toolkit;
	# the act seed stays here.
	return RivalGlueToolkit.portal_drive(_rivals.size(),
		rival_index,
		RunConfig.derive_seed(run_seed, act * 17 + 991))

## Team Synergy beta (Micheal 2026-12-18): AI Brain class
## synergies, then team synergy. Every class inherently helps
## a friend and a friend helps back. Policy (who is an ally,
## death-and-distance pick, cooldowns) lives in
## game/team_synergy.gd; bodies and effects live here.
## Disposition decides the team: a friend rival helps the
## player, every other rival helps the other rivals, and
## Vesta always heals injured rivals within 20 m, not the
## player. No synergy ever damages its ally.
## Team synergy dispatch: applying mass lives in the
## team_synergy_toolkit addon; pure policy stays in
## game/team_synergy.gd and arrives as hooks. Main keeps
## thin dispatch only, same wrapper names at call sites.
func _synergy_hooks() -> Dictionary:
	if not _synergy_hooks_cache.is_empty():
		return _synergy_hooks_cache
	_synergy_hooks_cache = {
		"player": func() -> Node3D: return _player,
		"player_health": func() -> Node: return _player_health,
		"rivals": _rivals,
		"creatures": _creatures,
		"disposition": func(body: Node3D) -> String:
			return str(_rival_entry(_rival_name_of(body)).get(
				"disposition", "enemy")),
		"synergy_for": func(archetype: String) -> Dictionary:
			return TeamSynergy.synergy_for(archetype),
		"ally_side": func(archetype: String, disp: String) -> String:
			return TeamSynergy.ally_side(archetype, disp),
		"pick_ally": func(archetype: String,
				candidates: Array) -> Dictionary:
			return TeamSynergy.pick_ally(archetype, candidates),
		"is_friend_disposition": func(disp: String) -> bool:
			return TeamSynergy.is_friend_disposition(disp),
		"stealthed": Callable(self, "_body_stealthed"),
		"ring": Callable(self, "_ring"),
		"burst": Callable(self, "_burst"),
		"beam": Callable(self, "_beam_cylinder"),
		"ground": func(dest: Vector3) -> Vector3:
			return _terrain.ground_position(dest.x, dest.z, 0.1) \
				if _terrain else dest,
		"foe_candidates": Callable(self, "_foe_candidates"),
		"atlas_shield": TeamSynergy.ATLAS_SHIELD,
		"vesta_heal_frac": TeamSynergy.VESTA_HEAL_FRAC,
		"vesta_bubble": TeamSynergy.VESTA_BUBBLE,
		"rope_trap_slow": ROPE_TRAP_SLOW,
		"rope_trap_slow_time": ROPE_TRAP_SLOW_TIME,
		"rope_trap_trigger_radius": ROPE_TRAP_TRIGGER_RADIUS,
		"structure_anchors": func() -> Array:
			return _structure_anchors,
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
	}
	return _synergy_hooks_cache

func _synergy_protected(actor: Node3D, body: Node3D) -> bool:
	return TeamSynergyToolkit.protected_by(actor, body)

func _is_player_friend(body: Node3D) -> bool:
	return TeamSynergyToolkit.is_player_friend(body, _synergy_hooks())

func _synergy_shield(body: Node3D, amount: float) -> void:
	TeamSynergyToolkit.shield(body, amount, _synergy_hooks())

func _tick_team_synergy(delta: float) -> void:
	var state := {"started": _started, "run_over": _run_over,
		"revealed": _revealed, "tick_left": _synergy_tick_left}
	TeamSynergyToolkit.tick(delta, state, _synergy_hooks())
	_synergy_tick_left = float(state["tick_left"])

## Rival class-ability dispatch: plan plus applying live
## in the rival_class_abilities toolkit; main passes its
## world in as cached hooks and keeps thin dispatch only.
## Foes are the disposition-gated candidates, so a
## friendly rival's kit works for the player side and
## friendly Lilith never vanishes. An engaging or
## provoked neutral reads aggressive to its kit, full
## defense included (Micheal 2026-12-20).
func _rival_kit_hooks() -> Dictionary:
	if not _rival_kit_hooks_cache.is_empty():
		return _rival_kit_hooks_cache
	_rival_kit_hooks_cache = {
		"foe_candidates": Callable(self, "_foe_candidates"),
		"ally_candidates": Callable(self, "_ally_candidates"),
		"disposition": func(rival: Node3D) -> String:
			var disp := str(_rival_entry(rival.rival_name).get(
				"disposition", "enemy"))
			if disp == "neutral" and NeutralEngage.hunts_player(
					disp, _neutral_engage_roll(rival),
					float(rival.get_meta(
						"neutral_provoked_until", -1.0)),
					elapsed):
				return "aggressive"
			return disp,
		"ring": Callable(self, "_ring"),
		"burst": Callable(self, "_burst"),
		"add_zone": func(zone: Dictionary) -> void:
			_class_zones.append(zone),
		"shield": Callable(self, "_synergy_shield"),
		"set_stealth": Callable(self, "_set_rival_stealth"),
		"monk_slow": Callable(self, "_apply_monk_kick_slow"),
		"ground": func(dest: Vector3) -> Vector3:
			return _terrain.ground_position(dest.x, dest.z, 0.1) \
				if _terrain else dest,
		"bomb_material": func() -> Material:
			return Textures.material(
				"metal", Color(0.08, 0.08, 0.12), 0.3),
		"parent": self,
		# Fuse identity: a big bomb dropped this act of
		# this run must not detonate in the next.
		"fuse_key": func() -> String:
			return "%d:%d:%s" % [_run_serial, act, str(_run_over)],
		"map_bound": MAP_BOUND,
		"structure_anchors": func() -> Array:
			return _structure_anchors,
		"jump_level": CLASS_JUMP_LEVEL,
		"trap_armed_time": TRAP_ARMED_TIME,
		"vines_trigger_radius": VINES_TRIGGER_RADIUS,
		"rope_trap_trigger_radius": ROPE_TRAP_TRIGGER_RADIUS,
		"vines_aoe_radius": VINES_AOE_RADIUS,
		"monk_kick_radius": MONK_KICK_RADIUS,
		"spin_radius": HYPERION_SPIN_RADIUS,
		"spin_heal_frac": HYPERION_SPIN_HEAL_FRAC,
		"spin_bubble_frac": HYPERION_SPIN_BUBBLE_FRAC,
		"spin_stun": HYPERION_SPIN_STUN,
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
		"weapon_damage": func(rival: Node3D) -> float:
			# Always-best law: fan/slam damage reads
			# the best weapon, not the farm tool in
			# hand (round twenty-eight).
			var best: Resource = rival.best_weapon()
			return float(best.damage) if best else 0.0,
		"weapon": func(rival: Node3D) -> Resource:
			return rival.best_weapon(),
		"heal_mult": func(rival: Node3D) -> float:
			return _rival_relic_effect(rival, "heal_mult"),
	}
	return _rival_kit_hooks_cache

## In-act rival level-up stat delta (round twenty):
## armor/shield/dodge/deadeye/lifesteal/crit_mult land
## with the level, not next act. Incremental, so worn
## armor, premium scaling, and health fraction stand.
func _apply_rival_level_delta(rival: Node3D, arch: String,
		level: int, delta_fx: Dictionary) -> void:
	if float(delta_fx.get("armor", 0.0)) != 0.0:
		rival.set_meta("passive_armor",
			float(rival.get_meta("passive_armor", 0.0))
			+ float(delta_fx["armor"]))
		rival.health_node.armor = ArmorToolkit.effective_armor(
			arch, float(rival.get_meta("passive_armor", 0.0)),
			str(rival.get_meta("armor_id", "")))
	if float(delta_fx.get("shield", 0.0)) > 0.0:
		var src := "bulwark" if arch == "shield" \
			else "latent" if arch == "mage" \
			else "static"
		rival.health_node.set_inherent_bubble(src,
			rival.health_node.bubble_pool_cap(src)
			+ float(delta_fx["shield"]),
			10.0 if arch == "shield" else
			0.0 if arch == "mage" else 15.0)
	if float(delta_fx.get("elusive_bonus", 0.0)) != 0.0:
		# Incremental like armor: recomputing from inherent
		# + auto dropped relic/affix elusive on level-up.
		rival.health_node.dodge_chance = clampf(
			float(rival.health_node.dodge_chance)
			+ float(delta_fx["elusive_bonus"]),
			0.0, 0.45 if arch in ["climber", "phantom"] else 0.60)
	if rival.abilities:
		rival.abilities.back_attack_bonus += float(
			delta_fx.get("deadeye_back", 0.0))
		rival.abilities.crit_mult += float(
			delta_fx.get("crit_mult", 0.0))
	if float(delta_fx.get("lifesteal_bonus", 0.0)) != 0.0:
		rival.set_meta("lifesteal_bonus",
			float(rival.get_meta("lifesteal_bonus", 0.0))
			+ float(delta_fx["lifesteal_bonus"]))

func _rival_class_ability(rival: Node3D, arch: String) -> void:
	RivalClassAbilities.fire(rival, arch, _rival_kit_hooks())

## Rival tick dispatch: the per-frame rival update lives
## in the rival_tick_toolkit addon; main passes its world
## in as cached state/hooks and keeps thin dispatch only,
## same wrapper name at every call site. Rival relics are
## reassigned between acts, so they ride state, never the
## cached hooks; rival/spawn arrays are shared refs.
func _rival_tick_hooks() -> Dictionary:
	if not _rival_tick_hooks_cache.is_empty():
		return _rival_tick_hooks_cache
	_rival_tick_hooks_cache = {
		"rivals": _rivals,
		"spawns": _spawns,
		"rival_archetype": Callable(self,
			"_rival_archetype"),
		"auto_effects_at": func(arch: String,
				level: int) -> Dictionary:
			return AutoLevels.effects_at(arch, level),
		"auto_effect": func(arch: String, level: int,
				key: String) -> float:
			return AutoLevels.effect(arch, level, key),
		"apply_rival_mobility": Callable(self,
			"_apply_rival_mobility"),
		"apply_level_delta": Callable(self,
			"_apply_rival_level_delta"),
		"ground": func(at: Vector2) -> Vector3:
			return _terrain.ground_position(at.x, at.y, 0.1) \
				if _terrain else Vector3(at.x, 0.1, at.y),
		"set_rival_stealth": Callable(self,
			"_set_rival_stealth"),
		"enable_body": Callable(self, "_enable_body"),
		"on_respawn": Callable(self, "_on_rival_respawned"),
		"brain_bias": func(owned: Array) -> Dictionary:
			return RelicSynergy.brain_bias(owned),
		"run_mult": func(phase_name: String,
				key: String) -> float:
			return RunConfig.mult(phase_name, key),
		"act_length": func(act_i: int) -> float:
			return RunConfig.act_length(act_i),
		"portal_drive": Callable(self, "_portal_drive"),
		"rabbit_stack_count": Callable(self,
			"_artemis_rabbit_stack_count"),
		"rabbit_mult": func(stacks: int, level: int = 1) -> float:
			return _artemis_rabbit_mult(stacks, level),
		"artemis_attack_cooldown_mult": func(weapon: Resource,
				stacks: int, level: int = 1) -> float:
			return _artemis_attack_cooldown_mult(weapon, stacks,
				level),
		"rival_class_ability": Callable(self,
			"_rival_class_ability"),
		"rival_sky_tick": func(rival: Node3D,
				delta: float) -> void:
			RivalClassAbilities.tick_sky(rival,
				_rival_kit_hooks(), delta),
		"rival_zephyr_landing_slam": Callable(self,
			"_rival_zephyr_landing_slam"),
		"tick_team_synergy": Callable(self,
			"_tick_team_synergy"),
		"npc_xp_per_level": _npc_xp_per_level(),
		"artemis_speed_mult": ARTEMIS_SPEED_MULT,
	}
	return _rival_tick_hooks_cache

## Fresh-run armor, player and rivals (round twelve
## root: reset never cleared armor, last run's mithril
## walked in free and the step sat maxed). Wukong
## born leather is the one inherent exception.
func _fresh_player_armor() -> void:
	_armor_affix = {}
	var state := ArmorToolkit.fresh_state(_class_id)
	set_meta("armor_id", str(state["armor_id"]))
	set_meta("armor_step", int(state["armor_step"]))
	if _hotbar:
		_hotbar.set_slot(3, str(state["armor_id"]))

func _fresh_rival_armor(rival: Node3D, arch: String) -> void:
	rival.set_meta("armor_affix", {})
	var state := ArmorToolkit.fresh_state(arch)
	rival.set_meta("armor_id", str(state["armor_id"]))
	rival.set_meta("armor_step", int(state["armor_step"]))
	rival.set_meta("passive_armor", 0.0)
	if rival.health_node:
		rival.health_node.armor = \
			ArmorToolkit.effective_armor(arch, 0.0,
				str(state["armor_id"]))
		rival.health_node.blast_frac = \
			ArmorToolkit.blast_frac(arch,
				str(state["armor_id"]))

## Rival armor crafting: once a second each rival
## walks its armor line out of its own bag through
## the toolkit, player parity. Rivals are not
## Armory gated (standing interpretation). One
## tier per check, materials spent exactly.
var _rival_armor_clock := 0.0
func _tick_rival_armor(delta: float) -> void:
	_rival_armor_clock += delta
	if _rival_armor_clock < 1.0:
		return
	_rival_armor_clock = 0.0
	for i in _rivals.size():
		var rival: Node3D = _rivals[i]
		if rival.health_node == null \
				or rival.health_node.health <= 0.0:
			continue
		var arch := _rival_archetype(i)
		var crafted := ArmorToolkit.try_craft(rival.bag,
			arch, int(rival.get_meta("armor_step", 0)))
		if bool(crafted["crafted"]):
			rival.set_meta("armor_id",
				str(crafted["armor_id"]))
			rival.set_meta("armor_step",
				int(crafted["armor_step"]))
			# Tier 3/4 affix parity: rivals roll the
			# same ladder, folded in _apply_rival_relics.
			rival.set_meta("armor_affix",
				ArmorToolkit.roll_affix(
					str(crafted["armor_id"]), _rng))
			rival.health_node.armor = \
				ArmorToolkit.effective_armor(arch,
					float(rival.get_meta(
						"passive_armor", 0.0))
					+ float(GearAffixes.effect_totals(
						[rival.get_meta(
							"armor_affix", {})]
						).get("armor", 0.0)),
					str(crafted["armor_id"]))
			rival.health_node.blast_frac = \
				ArmorToolkit.blast_frac(arch,
					str(crafted["armor_id"]))

## Rival respawn in Endless: random creator skin
## every time, and 20% the slot secretly comes back
## as the nemesis. No announcement, disposition and
## minimap unchanged, companion guaranteed, relics
## topped to five for that life only.
## Secret nemesis roll (Micheal 2026-12-23): one
## roll each morning for one enemy slot, chance
## graded 1% day one to 20% cap day 21, one secret
## nemesis at a time. No announcement, disposition
## and minimap unchanged, companion guaranteed,
## relics topped to five for that day only.
func _roll_endless_nemesis() -> void:
	if not _endless or _nemesis_roll_day == _endless_day:
		return
	_nemesis_roll_day = _endless_day
	for i in _rivals.size():
		var rival: Node3D = _rivals[i]
		if rival.has_meta("endless_base_relics"):
			_rival_relics[i] = rival.get_meta(
				"endless_base_relics")
			rival.remove_meta("endless_base_relics")
		rival.set_meta("endless_nemesis", false)
	var enemy_slots: Array[int] = []
	for i in _rivals.size():
		var disp := str(_rival_entry(
			_rival_name_of(_rivals[i])).get(
			"disposition", "enemy"))
		if disp in ["enemy", "nemesis", "aggressive"]:
			enemy_slots.append(i)
	if enemy_slots.is_empty() \
			or not EndlessMode.nemesis_roll(
				_rng, _endless_day):
		_sync_rival_companions()
		return
	var i: int = enemy_slots[
		_rng.randi_range(0, enemy_slots.size() - 1)]
	var rival: Node3D = _rivals[i]
	rival.set_meta("endless_nemesis", true)
	rival.set_meta("endless_base_relics",
		_rival_relics[i].duplicate())
	var pool: Array = []
	for relic in _relics:
		if relic.id not in _rival_relics[i]:
			pool.append(relic.id)
	pool.shuffle()
	while _rival_relics[i].size() \
			< EndlessMode.NEMESIS_RELIC_CAP \
			and not pool.is_empty():
		_rival_relics[i].append(pool.pop_back())
	_apply_rival_relics(i,
		float(_rival_roster()[i]["hp"]))
	_sync_rival_companions()

## Rival respawn in Endless: random creator skin
## every time. The morning's secret nemesis stays
## the nemesis through respawns that day; no new
## roll until tomorrow morning.
func _on_rival_respawned(rival: Node3D) -> void:
	if not _endless or rival not in _rivals:
		return
	var i := _rivals.find(rival)
	var is_nemesis := bool(rival.get_meta(
		"endless_nemesis", false))
	if not is_nemesis \
			and rival.has_meta("endless_base_relics"):
		_rival_relics[i] = rival.get_meta(
			"endless_base_relics")
		rival.remove_meta("endless_base_relics")
	rival.reskin(1000 + _rng.randi_range(0, 999999))
	_apply_rival_relics(i,
		float(_rival_roster()[i]["hp"]))
	rival.health_node.health = rival.health_node.max_health
	rival.refresh_label()


func _tick_rivals(delta: float) -> void:
	_tick_rival_armor(delta)
	# Difficulty can change between runs; the cached hooks
	# dict must never carry a stale rival XP rate.
	_rival_tick_hooks()["npc_xp_per_level"] = _npc_xp_per_level()
	_rival_tick_state["elapsed"] = elapsed
	_rival_tick_state["act"] = act
	_rival_tick_state["phase"] = phase
	_rival_tick_state["run_serial"] = _run_serial
	_rival_tick_state["health"] = _health
	_rival_tick_state["max_health"] = _max_health
	_rival_tick_state["rival_relics"] = _rival_relics
	RivalTickToolkit.tick(delta, _rival_tick_state,
		_rival_tick_hooks())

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
		var ground: float = HeightFast.height_at_fast(_terrain,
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
			_earn_premium_class(gem_amount)
			_show_toast("◆ +%d gem (bank: %d)" % [gem_amount, _meta.gems])
			if _sound:
				_sound.play("pickup")
			root.queue_free()
			_gem_drops.erase(entry)

func _collect_xp(amount: int) -> void:
	if amount <= 0:
		return
	_xp += amount
	while _level < 10 and _xp >= _player_xp_per_level() * _level:
		_xp -= _player_xp_per_level() * _level
		_level += 1
		# Auto-boost applies now, not as panel text: recompute
		# folds the new level's totals (HP/damage/speed/crit)
		# before the full heal lands on the grown bar.
		_recompute_stats(false)
		_apply_mobility()
		_player_health.health = _max_health
		_health = _max_health
		_show_toast("Level %d: %s. Full HP." % [
			_level, AutoLevels.boost(_class_id, _level)])
		var lb2 := LevelupBurst.new()
		add_child(lb2)
		lb2.trigger(_level)
		lb2.finished.connect(lb2.queue_free)
	if _endless and _level >= 10 and _xp > 0:
		# Overflow XP feeds Relic Mastery, settled at
		# morning, leave, and death. No fight noise.
		_relic_xp_bank += _xp
		_xp = 0
	if _sound:
		_sound.play("pickup")

## Settle the day's overflow XP into class relics.
func _settle_relic_xp() -> Array:
	if not _endless or _relic_xp_bank <= 0:
		return []
	var settled: Dictionary = _meta.settle_relic_xp(
		_class_id, _relic_xp_bank)
	_relic_xp_bank = 0
	_mastery_settlement_lines = settled["lines"]
	_sync_relic_tree()
	return _mastery_settlement_lines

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
	root.set_meta("orbital_blade", true)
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


## Every live XP orb lands now, popup numbered. The
## relic screen pauses the world tick, so portal suck
## alone never got a frame when the relic triggered at
## 4:30 with the player already at the center: orbs sat
## on the ground behind the panel (Micheal 2026-12-19).
## Magnet distance untouched; this is act-end only.
func _collect_all_xp_orbs() -> int:
	var total := 0
	for entry in _xp_orbs.duplicate():
		if entry is Dictionary:
			total += int(entry.get("amount", 0))
			if is_instance_valid(entry.get("node")):
				entry["node"].queue_free()
	_xp_orbs.clear()
	if total > 0:
		_collect_xp(total)
		_popup(_player.global_position + Vector3(0, 2.6, 0),
			"+%d" % total, Color(0.72, 0.38, 1.0))
	return total

func _tick_orbitals(delta: float) -> void:
	_tick_rival_companions(delta)
	_tick_gem_drops(delta)
	var collected_xp := 0
	for entry in _xp_orbs.duplicate():
		var orb: MeshInstance3D = entry["node"]
		var dist := orb.global_position.distance_to(_player.global_position)
		var suck: bool = _portal_open or _act_cleared
		var magnet: bool = suck or dist < 4.5
		var ground: float = HeightFast.height_at_fast(_terrain, orb.global_position.x, orb.global_position.z) + 0.4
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
	# Blob shadows under every live actor.
	var actors: Array = [_player]
	for rival in _rivals:
		if _rival_live(rival):
			actors.append(rival)
	actors.append_array(_creatures)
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
	for i in _blob_shadows.size():
		if i >= actors.size():
			_blob_shadows[i].visible = false
			continue
		var actor: Node3D = actors[i]
		_blob_shadows[i].set_meta("owner", actor)
		_blob_shadows[i].visible = actor.visible and (actor == _player or actor.get("alive") == true) and not _body_stealthed(actor) \
			and actor.global_position.distance_squared_to(_player.global_position) < 52.0 * 52.0
		if _blob_shadows[i].visible:
			_blob_shadows[i].global_position = Vector3(actor.global_position.x,
				(HeightFast.height_at_fast(_terrain, actor.global_position.x, actor.global_position.z) if _terrain else actor.global_position.y) + 0.06,
				actor.global_position.z)
	for entry in _pending_hits.duplicate():
		if entry.has("tracer") and is_instance_valid(entry["tracer"]) and is_instance_valid(entry["target"]):
			# Beam anchors at its shooter (round one
			# hundred forty-three): anchoring every
			# tracer at orbitals[0] drew rival Orby
			# shots from Micheal's Wisp across the
			# map. Last source position holds if the
			# shooter is freed mid-beam.
			var beam: MeshInstance3D = entry["tracer"]
			var from_pos: Vector3 = entry.get("from_pos",
				beam.global_position)
			var src: Variant = entry.get("from_node", null)
			if src != null and is_instance_valid(src):
				from_pos = src.global_position
				entry["from_pos"] = from_pos
			var to_pos: Vector3 = entry["target"].global_position + Vector3(0, 1, 0)
			beam.global_position = (from_pos + to_pos) * 0.5
			beam.look_at(to_pos, Vector3.UP)
			beam.rotate_object_local(Vector3.RIGHT, PI / 2.0)
			var pulse := 1.0 + sin(GameClock.now() * 33.333) * 0.8
			beam.scale = Vector3(pulse, from_pos.distance_to(to_pos), pulse)
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			_pending_hits.erase(entry)
			if entry.has("tracer") and is_instance_valid(entry["tracer"]):
				entry["tracer"].queue_free()
				continue
			# The tracer's target takes the hit, not the
			# first foe in list order (round nineteen).
			var target: Variant = entry.get("target", null)
			if target != null and is_instance_valid(target) \
					and target in _foe_candidates(_player) \
					and target.global_position.distance_to(_player.global_position) < 12.0:
				target.health_node.take_hit({"damage": float(entry["damage"]),
					"kind": "slash", "mode": "projectile", "team": "player",
					"from": _player, "chain": true})
	# Fall damage: track peak height while airborne, dash negates.
	if not _player.is_on_floor():
		_fall_peak = maxf(_fall_peak, _player.global_position.y)
		if _player.leap_active:
			_leap_was_active = true
	elif _fall_peak != -INF or _leap_was_active:
		var drop := (_fall_peak if _fall_peak != -INF \
			else _player.global_position.y) \
			- _player.global_position.y
		# Heroic leap landing always slams (stun 1s in
		# _shield_slam), even landing uphill with a small drop.
		if _class_id == "shield" and _leap_was_active:
			_shield_slam()
		elif _class_id == "shield":
			_atlas_landing_thud(drop)
		# Double-jump landing slams 3x even when slope
		# flicker ate the measured drop; higher is 5x.
		if _class_id == "climber" and _level >= 5 \
				and (drop > 1.2 or _player.air_jump_used):
			_zephyr_landing_slam(drop)
		if _class_id != "climber" and drop > 8.0 and not _player.dashing:
			_damage_player((drop - 8.0) * 4.0)
			_show_toast("Fall damage. Dash at landing to negate.")
		_fall_peak = -INF
		_leap_was_active = false
	_tick_player_autos(delta)

## Endless core (round eighty-eight). One act, day
## clock, center shrine. The relic claim at day end
## is the morning gate: draft, then the next day
## rolls with no map rebuild and no transition.
func _endless_at_center(radius: float = 12.0) -> bool:
	return _player != null and Vector2(
		_player.global_position.x,
		_player.global_position.z).length() <= radius

func _endless_safe_expanded() -> bool:
	return GameClock.now() < _endless_safe_expand_until

func _endless_safe_protected() -> bool:
	if not _endless or _player == null or not _started \
			or _run_over:
		return false
	return EndlessMode.safe_protected(Vector2(
		_player.global_position.x,
		_player.global_position.z).length(),
		GameClock.now(), _endless_safe_drop_until,
		_endless_safe_expanded())

func _ensure_endless_safe_ring() -> void:
	if _endless_safe_ring != null \
			and is_instance_valid(_endless_safe_ring):
		return
	_endless_safe_ring = MeshInstance3D.new()
	_endless_safe_ring.name = "EndlessSafeRing"
	var torus := TorusMesh.new()
	torus.inner_radius = EndlessMode.SAFE_RADIUS - 0.3
	torus.outer_radius = EndlessMode.SAFE_RADIUS + 0.3
	_endless_safe_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 1.0, 0.65, 0.75)
	mat.emission_enabled = true
	mat.emission = Color(0.45, 1.0, 0.65)
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_endless_safe_ring.material_override = mat
	# TorusMesh already lies flat around Y; rotating
	# it stood the ring up as a giant hoop overhead
	# (round eighty-eight eyes).
	_endless_safe_ring.position = Vector3(0, 0.14, 0)
	_endless_safe_ring.visible = false
	add_child(_endless_safe_ring)

func _tick_endless(_delta: float) -> void:
	_ensure_endless_safe_ring()
	_endless_safe_ring.visible = _started and not _run_over
	if _terrain:
		_endless_safe_ring.position.y = \
			_terrain.height_at(0, 0) + 1.1
	var want_radius := EndlessMode.safe_radius(
		_endless_safe_expanded())
	var ring_scale := want_radius / EndlessMode.SAFE_RADIUS
	_endless_safe_ring.scale = Vector3(
		ring_scale, 1, ring_scale)
	var mat: StandardMaterial3D = \
		_endless_safe_ring.material_override
	var protected := _endless_safe_protected()
	mat.albedo_color.a = 0.9 if protected else 0.35
	if protected:
		_player_health.invulnerable = true
		_endless_safe_held = true
	elif _endless_safe_held:
		_endless_safe_held = false
		# Never clobber blink phase or Vesta ascent.
		if GameClock.now() >= _phase_until and \
				GameClock.now() >= float(get_meta(
					"vesta_ascent_until", 0.0)):
			_player_health.invulnerable = false
	if _meta.endless_turrets_unlocked and _revealed:
		_ensure_endless_turrets()

func _endless_turret_pos(slot: int) -> Vector3:
	var angle := deg_to_rad(90.0 + float(slot) * 120.0)
	var at := Vector2(cos(angle), sin(angle)) \
		* EndlessMode.TURRET_RING_RADIUS
	return _terrain.ground_position(at.x, at.y, 0.1) \
		if _terrain else Vector3(at.x, 0.1, at.y)

func _ensure_endless_turrets() -> void:
	_endless_turrets = _endless_turrets.filter(
		func(t): return is_instance_valid(t))
	for slot in EndlessMode.TURRET_COUNT:
		var found := false
		for turret in _endless_turrets:
			if int(turret.get_meta(
					"endless_turret_slot", -1)) == slot:
				found = true
		if found:
			continue
		var turret: Node3D = Creature.new()
		turret.setup("turret")
		turret.set_meta("endless_turret", true)
		turret.set_meta("endless_turret_slot", slot)
		_wire_brain(turret)
		turret.brain.sight = 30.0
		turret.brain.engage_range = 30.0
		turret.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(turret)
		turret.global_position = _endless_turret_pos(slot)
		turret.health_node.died.connect(
			_on_creature_died.bind(turret))
		turret.health_node.damaged.connect(
			_on_body_damaged.bind(turret))
		_creatures.append(turret)
		_endless_turrets.append(turret)
		_ring(turret.global_position + Vector3(0, 0.4, 0),
			Color(0.45, 1.0, 0.65), 2.0)

func _endless_fireworks() -> void:
	# Day sixteen: cool, fun, near-useless in battle.
	for i in 5:
		var at := Vector3(randf_range(-6.0, 6.0),
			randf_range(6.0, 10.0),
			randf_range(-6.0, 6.0))
		_burst(at, [Color(1.0, 0.45, 0.7),
			Color(0.45, 0.85, 1.0), Color(1.0, 0.85, 0.3),
			Color(0.55, 1.0, 0.65),
			Color(0.8, 0.5, 1.0)][i], 90, 9.0)
		_ring(at, Color(1.0, 0.9, 0.55), 3.5)
	_beep(1320.0, 0.3)

func _endless_draft_rivals() -> void:
	var drafted: Array[String] = []
	var by_id := _relics_by_id()
	for i in _rivals.size():
		if i >= _rival_relics.size():
			break
		# Secret nemesis relics are temporary; the
		# morning draft lands on the base loadout.
		var owned: Array = _rivals[i].get_meta(
			"endless_base_relics", _rival_relics[i])
		if owned.size() >= RelicSynergy.PLAYER_RELIC_CAP:
			continue
		var pool: Array = []
		for relic in _relics:
			if relic.id not in owned:
				pool.append(relic.id)
		var rng := RandomNumberGenerator.new()
		rng.seed = RunConfig.derive_seed(run_seed, act) \
			+ 424243 + i * 7919 + _endless_day * 104729
		var pick := RelicSynergy.draft_pick(pool, owned,
			_rival_archetype(i), rng)
		if pick != "":
			owned.append(pick)
			if _rivals[i].has_meta("endless_base_relics"):
				_rivals[i].set_meta(
					"endless_base_relics", owned)
			else:
				_rival_relics[i] = owned
			drafted.append("%s: %s" % [
				_rivals[i].rival_name,
				str(by_id[pick].title)])
	if not drafted.is_empty():
		_show_toast("Rivals gain relics. "
			+ ", ".join(drafted))

func _endless_morning() -> void:
	var settled_lines := _settle_relic_xp()
	_endless_day += 1
	var old_loop := _endless_loop
	_endless_loop = EndlessMode.scale_loop(_endless_day)
	elapsed = 0.0
	_act_cleared = false
	_portal_open = false
	_panel.visible = false
	_panel_id = ""
	_endless_companion_down = false
	_meta.endless_best_day = maxi(
		_meta.endless_best_day, _endless_day)
	_meta.save_meta()
	var reward := EndlessMode.morning_reward(_endless_day)
	if reward != "":
		var line: String = _meta.apply_endless_morning(
			reward, _endless_day)
		if line != "":
			_show_toast(line)
			_beep(1180.0, 0.35)
	if _meta.endless_turrets_unlocked:
		_ensure_endless_turrets()
	if _meta.endless_fireworks_unlocked:
		_endless_fireworks()
	# Rivals draft and restock like an act boundary;
	# animals restock dead slots at the ring.
	_endless_draft_rivals()
	for rival in _rivals:
		_grant_supply_cache(rival.bag, true)
		_apply_rival_relics(_rivals.find(rival),
			float(_rival_roster()[_rivals.find(rival)]["hp"]))
	if _endless_loop > old_loop:
		var old_mult := RivalGlueToolkit.endless_mult(old_loop)
		var new_mult := RivalGlueToolkit.endless_mult(
			_endless_loop)
		for creature in _creatures:
			if creature.kind in ["bat", "rat", "beast",
					"boar", "wolf"]:
				creature.health_node.max_health *= \
					float(new_mult["hp"]) / float(old_mult["hp"])
				creature.attacker.damage_scale *= \
					float(new_mult["damage"]) \
					/ float(old_mult["damage"])
	for creature in _dead_spawn_plan.duplicate():
		_dead_spawn_plan.erase(creature)
		_creatures.append(creature)
		if not creature.is_in_group("targets"):
			creature.add_to_group("targets")
		creature.set_process(true)
		creature.set_meta("death_handled", false)
		creature.health_node.health = \
			creature.health_node.max_health
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(18.0, 44.0)
		creature.global_position = _terrain.ground_position(
			cos(angle) * radius, sin(angle) * radius,
			5.0 if creature.kind == "bat" else 0.1)
		creature.visible = true
		_enable_body(creature)
		var anim := _body_anim(creature)
		if anim != null:
			anim.set_process(true)
			anim.reset_pose()
		creature.refresh_label()
	# Morning clean, same law as act start.
	_clear_act_transients()
	_health = _player_health.health
	_roll_endless_nemesis()
	_show_toast("Endless Day %d. Next morning gift: Day %d." % [
		_endless_day,
		EndlessMode.next_morning(_endless_day + 1)])
	for line in settled_lines:
		_show_toast("Relic XP: " + str(line))


func _tick_run_loop(_delta: float) -> void:
	_tick_buff_expiry()
	if _endless:
		_tick_endless(_delta)
	if act >= 4 and not _run_over \
			and elapsed >= RunConfig.act_length(act) \
			and not _nemesis_toolkit.premium_pending():
		# Nemesis timer (Micheal 2026-12-21
		# 13:12 EST): 4:30 reverse countdown,
		# timeout loses. Arena clock out with
		# the nemesis alive is a loss settlement,
		# never victory rewards for slipping away.
		_nemesis_timeout = true
		_show_toast("The Nemesis slips away.")
		_end_run(false)
		return
	if not _portal_open and act < 4 \
			and elapsed >= RunConfig.act_length(act):
		_portal_open = true
		if true:
			_show_toast("Day %d relic open at the shrine." % _endless_day if _endless else "Portal open at the shrine.")
			_beep(880.0, 0.25)
	if _shrine_gem != null and is_instance_valid(_shrine_gem):
		var pulse := 1.0 + (0.25 * sin(GameClock.now() * 5.556) if _portal_open else 0.0)
		_shrine_gem.scale = Vector3.ONE * pulse
		_shrine_gem.rotation.y += _delta * (2.2 if _portal_open else 0.4)
	if _shrine_column != null and is_instance_valid(_shrine_column):
		_shrine_column.visible = _portal_open or phase == "eclipse"
	if _shrine_rune_mat != null:
		var wake := 1.6 + 0.7 * sin(GameClock.now() * 4.545) if _portal_open else 0.4
		_shrine_rune_mat.emission_energy_multiplier = wake
		_shrine_rune_mat.albedo_color.a = 0.85 if _portal_open else 0.35
	_ensure_relic_clear_circle()
	if _relic_clear_circle:
		_relic_clear_circle.visible = _portal_open \
			and not _act_cleared
		var pulse_c := 1.0 + 0.02 * sin(
			GameClock.now() * 4.545)
		_relic_clear_circle.scale = Vector3(pulse_c, pulse_c, 1)
	if _portal_open and not _act_cleared and Vector2(
			_player.global_position.x, _player.global_position.z).length() < 3.2:
		# Relic center block (Micheal, 2026-12-18): an enemy
		# rival holding the center blocks the relic and the
		# end of the match. Neutral and friend never block.
		# Clear the center, then the portal takes you.
		var blockers := _center_blockers()
		if blockers.is_empty():
			_complete_act()
		elif GameClock.now() - float(get_meta("center_block_toast_at", 0.0)) > 3.0:
			set_meta("center_block_toast_at", GameClock.now())
			_show_toast("Center held by %s. Clear it to claim the relic." % ", ".join(blockers))

## Center zone: the shrine ring rivals converge on. An alive
## enemy or nemesis rival inside it blocks the portal relic;
## neutral and friendly rivals never block, dead never block.
const CENTER_BLOCK_RADIUS := 7.0
var _relic_clear_circle: MeshInstance3D
func _ensure_relic_clear_circle() -> void:
	# Relic clear (Micheal): live rivals in the purple
	# circle only, nothing else. One purple ring, no
	# names, no extra markers.
	if _relic_clear_circle != null \
			and is_instance_valid(_relic_clear_circle):
		return
	_relic_clear_circle = MeshInstance3D.new()
	_relic_clear_circle.name = "RelicClearCircle"
	var torus := TorusMesh.new()
	torus.inner_radius = CENTER_BLOCK_RADIUS - 0.18
	torus.outer_radius = CENTER_BLOCK_RADIUS + 0.18
	_relic_clear_circle.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.35, 1.0, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(0.72, 0.35, 1.0)
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_relic_clear_circle.material_override = mat
	_relic_clear_circle.rotation_degrees.x = 90
	_relic_clear_circle.position = Vector3(0, 0.12, 0)
	_relic_clear_circle.visible = false
	add_child(_relic_clear_circle)
func _center_blockers() -> Array:
	var out: Array = []
	for rival in _rivals:
		if not is_instance_valid(rival) or not rival.alive:
			continue
		if bool(rival.get_meta("respawn_settling", false)):
			continue
		if Vector2(rival.global_position.x,
				rival.global_position.z).length() > CENTER_BLOCK_RADIUS:
			continue
		# Person name, not archetype: rival_name can
		# carry the class, whose entry defaults enemy
		# and made neutral/friendly block (06:56 EST).
		var person := _rival_name_of(rival)
		var disp := str(_rival_entry(person).get(
			"disposition", "enemy"))
		if disp in ["enemy", "nemesis", "aggressive"]:
			out.append(person)
	return out

func _portal_blocked() -> bool:
	return not _center_blockers().is_empty()

## Bank the Act Four victory once per run: victory
## count, difficulty unlock ceiling, class won.
## Settlement (shards, gambit, bring-home) still
## follows the Extract / arena outcome in _end_run.
func _record_act4_victory() -> void:
	if _act4_victory_recorded:
		return
	_act4_victory_recorded = true
	ClassStats.record(_meta.class_stats, _class_id,
		"victories", 1)
	_meta.record_victory()
	if _class_id not in _meta.classes_won:
		_meta.classes_won.append(_class_id)
	_meta.save_meta()

func _complete_act() -> void:
	if _act_cleared:
		return
	if _endless:
		# Day survived: center relic draft, then
		# morning. No Act Four victory, no unlock,
		# no transition, map stays.
		_act_cleared = true
		_portal_open = false
		_collect_all_xp_orbs()
		_stats["acts"] += 1
		_meta.record_endless_day_survived(true)
		_earn_shards(10, "act")
		_heal_player(_max_health * 0.3)
		_show_relic_screen(_endless_morning)
		return
	_act_cleared = true
	_portal_open = false
	_collect_all_xp_orbs()
	_stats["acts"] += 1
	ClassStats.record(_meta.class_stats, _class_id,
		"acts_cleared", 1)
	_meta.record_act_clear(act, _meta.difficulty)
	for rival in _rivals:
		if is_instance_valid(rival) and rival.alive \
				and int(_rival_entry(
					_rival_name_of(rival)).get(
					"neutral_damaged_act", -1)) != act:
			_neutral_rep_add(rival, 25.0)
	# Ten total Nightmare endless days survived earns
	# eat-anytime. Unannounced easter egg: no toast here.
	_meta.record_endless_day_survived(_endless)
	_earn_shards(10, "act")
	# Relic screen first (double synergy options, OK/Delete/
	# Continue, swap at five), then countdown + hotload +
	# cleanup, or on Act 4 victory the retain-one choice.
	if act >= 3 and not _endless:
		# Act 4 beaten: victory and the next difficulty
		# unlock bank NOW (Micheal 2026-12-21 13:30
		# EST). Extract or Face Nemesis after this is
		# loot choice, never unlock hostage.
		_record_act4_victory()
		# Act 4 progression is the gambit (no Apex): relic,
		# then Extract or Face Nemesis, then retain one.
		_show_relic_screen(_show_gambit_relic_upgrade)
		return
	_heal_player(_max_health * 0.3)
	if act >= 3 and _endless:
		_endless_loop += 1
		_show_toast("Endless loop %d. Harder, richer." % _endless_loop)
		act = -1
	_show_relic_screen(_advance_act)

func _advance_act() -> void:
	# Acts tracked per rival person (round thirty-four).
	for rival in _rivals:
		if not _is_mirror(rival):
			var act_entry := _rival_entry(_rival_name_of(rival))
			act_entry["acts"] = int(act_entry.get("acts", 0)) + 1
	_meta.stats_dirty = true
	if _meta.endless_prize_pending:
		_show_endless_prize_popup()
		return
	# Per-act shard caps and rival-kill decay reset at
	# the act boundary (endless loops included: act
	# wraps through here). They were per-run before.
	if not _gambit.is_empty():
		Gambit.new_act(_gambit)
	_grant_kept_relic()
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

## Act win: materials bank home, next act
## barehanded (Micheal 2026-12-22). No auto-sell;
## the farm shop sells by hand. Level/skills and
## run relics stay for the run only.
func _sell_all_barehanded() -> void:
	var tiers := RunEconomy.material_tiers()
	var haul := {}
	for id in tiers:
		if _bag.count(id) > 0:
			haul[id] = _bag.count(id)
			_bag.remove(id, _bag.count(id))
	var banked: int = _meta.bank_materials(haul)
	if banked > 0:
		_meta.save_meta()
		_show_toast("Act win: %d materials banked home. Tools and weapons keep building." % banked)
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
	if _run_over or _player_dying:
		return
	if _class_id == "bomber":
		_bomber_death_boom(_player.global_position, _player)
	if _touch: _touch.release_all()
	ClassStats.record(_meta.class_stats, _class_id, "deaths", 1)
	var killer: Variant = _kill_credit(_player)
	if killer != null and is_instance_valid(killer) \
			and killer in _rivals and not _is_mirror(killer):
		var killer_entry := _rival_entry(_rival_name_of(killer))
		killer_entry["met"] = true
		killer_entry["kills_of_player"] = int(
			killer_entry.get("kills_of_player", 0)) + 1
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
	get_tree().create_timer(0.65, false).timeout.connect(func() -> void:
		_end_run(false)
		_player_dying = false)

## Scoreboard panel lives in the scoreboard toolkit addon
## (modular chunk 1); main only dispatches data + hooks.
func _scoreboard_totals() -> Dictionary:
	return _scoreboard_toolkit.totals(_scoreboard)

func _add_scoreboard() -> void:
	var player_title := str(CLASSES.get(_class_id, {}).get(
		"title", _class_id))
	_scoreboard_toolkit.build(_panel_box, _scoreboard,
		player_title, _show_rival_card,
		func(archetype: String) -> Dictionary:
			return RivalRoster.entry_for(archetype))

## Rival farm stat card over the scoreboard (Micheal): tap a
## rival row, card opens; Back closes it and the board is
## exactly as it was underneath.
func _show_rival_card(archetype: String) -> void:
	_close_rival_card()
	var roster_entry := RivalRoster.entry_for(archetype)
	if roster_entry.is_empty():
		return
	var state_entry := _rival_entry(str(roster_entry["name"]))
	var card := RivalCard.build(roster_entry, state_entry, {},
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
	# Table, not prose (Micheal 2026-12-20): label column
	# left, value column right-aligned, one stat per row.
	var table := GridContainer.new()
	table.columns = 2
	table.add_theme_constant_override("h_separation", 24)
	table.add_theme_constant_override("v_separation", 2)
	box.add_child(table)
	for row in RivalCard.rows(card):
		if str(row[0]) == "Disposition":
			continue
		var k := Label.new()
		k.text = str(row[0])
		k.add_theme_font_size_override("font_size", 17)
		k.add_theme_color_override("font_color", cream)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(k)
		var v := Label.new()
		v.text = str(row[1])
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_theme_font_size_override("font_size", 17)
		v.add_theme_color_override("font_color", gold)
		table.add_child(v)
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
	if _endless:
		_collect_all_xp_orbs()
		_settle_relic_xp()
	_meta.mark_run_ended()
	_meta.last_scoreboard = _scoreboard_toolkit.clean(_scoreboard)
	_meta.save_meta() # lifetime class stats + last board ride along
	# Earned relics are kept, period: death and
	# incomplete Act 4 delete nothing.
	if _summary_timeline == null or not is_instance_valid(_summary_timeline):
		_summary_timeline = SummaryTimeline.new()
		add_child(_summary_timeline)
	_summary_timeline.start(victory)
	if victory:
		_earn_shards(25, "victory")
		var won := GambitOutcome.settle(_gambit, "victory")
		_gambit = won["state_after"]
		_meta.earn(int(won["bank_delta"]))
		# Progression already banked at Act Four clear;
		# this guard keeps extract / nemesis-kill
		# settlement from double-counting it. A victory
		# end without an Act Four record (none in the
		# normal flow) still records here.
		_record_act4_victory()
		_meta.save_meta()
	# Meals and elixirs persist through death (Micheal
	# 2026-12-19): only their clocks remove them.
	_clear_act_buffs()
	var carried: Array = []
	for weapon in _abilities.weapons:
		carried.append(weapon.resource_path.get_file().get_basename())
	# Endless keep law: leave or die, keep everything.
	var keep_home := victory or _extracted or _endless
	var forged: Array = _meta.bring_home(carried, keep_home)
	# Materials bank home on a home run, never
	# auto-sell; duplicate family weapons still
	# melt to gold (one counts per trip). Death
	# banks nothing.
	var gold_home := 0
	if keep_home:
		var material_tiers := RunEconomy.material_tiers()
		var haul := {}
		for id in material_tiers:
			if _bag.count(id) > 0:
				haul[id] = _bag.count(id)
		_meta.bank_materials(haul)
		var seen_families := {}
		for id in carried:
			if id in Meta.HEIRLOOMS:
				if seen_families.has(id):
					gold_home += RunEconomy.duplicate_weapon_gold(
						4 if int(Meta.HEIRLOOMS[id]["need"]) == 3 else 2)
				seen_families[id] = true
		if gold_home > 0:
			_earn_gold_class(gold_home)
	if not keep_home:
		_meta.loadout.clear()
	if not keep_home:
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
	if not keep_home:
		_meta.death_return = true
		_meta.save_meta()
	# Death and Act 4 victory both land on the scoreboard
	# (Micheal): no instant scene change hiding the run.
	var end_title := "Victory. The gambit pays." if victory else \
		"Left Endless Day %d. Kept everything." % _endless_day if _endless and _endless_leave else \
		"Death. Endless Day %d claims you. Kept everything." % _endless_day if _endless else \
		"Extracted safe." if _extracted else \
		"Time. The Nemesis slips away." \
		if _nemesis_timeout else \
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
	summary.text = (("Days survived: %d" if _endless else "Acts cleared: %d") + "   Kills: %d   Crafted: %d   Farmed: %d   Time: %d:%02d   Seed: %s\nShards earned: %d (bank: %d)   Gold home: %d (bank: %d)   ◆ gems found: %d (bank: %d)\nBrought home: %s") % [
		_stats["acts"], _stats["kills"], _stats["crafted"], _stats["farmed"],
		int(_run_time) / 60, int(_run_time) % 60,
		RunConfig.seed_code(run_seed),
		_stats["shards"], _meta.shards,
		_stats["gold"], _meta.gold, _stats["gems"], _meta.gems,
		", ".join(home_bits) if not home_bits.is_empty() else "nothing"]
	if _endless and not _mastery_settlement_lines.is_empty():
		summary.text += "\nRelic XP settled:\n" \
			+ "\n".join(_mastery_settlement_lines)
	summary.add_theme_font_size_override("font_size", 17)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_box.add_child(summary)
	_add_scoreboard()
	# End buttons keep the panel default 52px fat height.
	_panel_button("Leave match - Hub", true, func() -> void: get_tree().paused = false; get_tree().change_scene_to_file("res://game/hub.tscn"))
	_panel_button("Restart - choose archetype/seed", true, func() -> void: get_tree().paused = false; get_tree().change_scene_to_file("res://game/matches.tscn"))
	_panel_button("Retry seed %s" % RunConfig.seed_code(run_seed), true, _reset_run.bind(false))
	# Rewarded ad hooks on the results page only, never in a live
	# match or on death (docs/AD_REWARDS.md).
	# Release gate: no unwired ad hooks on a release results
	# page; Remove Ads entitlement keeps the real claim.
	var reward_placements: Array = ["results_gold", "results_gems"] \
		if victory and ReleaseGate.ad_rewards_visible_now(
			_meta.remove_ads) else []
	for placement_id in reward_placements:
		var pid: String = placement_id
		var ad_btn := _make_results_ad(pid)
		_refresh_results_ad(ad_btn, pid)

## Results rewarded-ad button: Remove Ads claims with
## no ad, extras included, shared daily cap.
func _make_results_ad(pid: String) -> Button:
	var ad_btn: Button = null
	ad_btn = _panel_button(_meta.ad_button_label(pid), true, func() -> void:
		if not _meta.remove_ads:
			_show_toast("Ads are not wired yet. No reward taken.")
			return
		var stamp := int(Time.get_unix_time_from_system() * 1000.0)
		var result: Dictionary = _meta.claim_ad_reward(pid, "results",
			"adfree:%s:%d" % [pid, stamp])
		var extra := ""
		if int(result.get("shards", 0)) > 0:
			extra = " +%d premium gems +%d shards" % [
				int(result.get("premium_gems", 0)),
				int(result.get("shards", 0))]
		_show_toast(("◆ +%d %s%s from reward." % [
			int(result["amount"]), str(result["currency"]), extra]) \
			if bool(result["ok"]) else "Reward: %s." % str(result["reason"]))
		_refresh_results_ad(ad_btn, pid))
	return ad_btn

## Results ad button refresh after a claim: label,
## ready-light, and disabled follow the claimable
## predicate (cap + cooldown + rollback).
func _refresh_results_ad(ad_btn: Button, pid: String) -> void:
	if ad_btn == null or not is_instance_valid(ad_btn):
		return
	ad_btn.text = _meta.ad_button_label(pid)
	var pays: bool = _meta.ad_claimable(pid)
	ad_btn.modulate = Color(0.55, 1.0, 0.6) \
		if _meta.remove_ads and pays else Color.WHITE
	ad_btn.disabled = not pays

func _reset_run(new_seed: bool) -> void:
	if new_seed:
		_rng.randomize()
		run_seed = _rng.randi_range(0, 1073741823)
	_run_over = false
	_extracted = false
	_nemesis_timeout = false
	_act4_victory_recorded = false
	_endless_loop = 0
	_endless_day = 1
	_endless_turrets.clear()
	_endless_rebuilds = 0
	_endless_safe_drop_until = 0.0
	_endless_safe_expand_until = 0.0
	_endless_reroll_next = false
	_endless_respawn_delay_next = 0.0
	_endless_companion_down = false
	_endless_leave = false
	_endless_safe_held = false
	if _endless_safe_ring != null \
			and is_instance_valid(_endless_safe_ring):
		_endless_safe_ring.visible = false
	_nemesis_toolkit.reset()
	_rival_relics = _fresh_rival_relics()
	_player_dying = false
	_player.visible = true
	_player.rocket_speed_left = 0.0
	_revealed = false
	_pending_class_hp = false
	if _loading_overlay: _loading_overlay.visible = false
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player.set_physics_process(true)
	_player.set_process(true)
	_player.collision_layer = 2
	_player.collision_mask = 1
	var reset_anim := _body_anim(_player)
	if reset_anim != null:
		reset_anim.reset_pose()
	_started = false
	_run_time = 0.0
	# Fresh run, fresh cooldowns: the game clock never
	# rewinds, so old deadlines clear here instead.
	_trap_cooldown = 0.0
	set_meta("monk_stomp_cooldown", 0.0)
	for cd_meta in ["lilith_blink_cd", "leap_cd",
			"frost_nova_cd", "big_bomb_cd",
			"hyperion_spin_cd", "stab_boost_until",
			"rocket_speed_until", "fire_trail_next",
			"dash_buffer_until"]:
		set_meta(cd_meta, 0.0)
	_phase_until = 0.0
	_consumable_ready_at = 0.0
	# Carryover audit (round eighty-four): run-scoped
	# timers, stacks, and overheal never walk into
	# the next match free on a same-scene retry.
	_meat_hot_left = 0.0
	_auto_timers = {"nova": 12.0, "volley": 8.0,
		"bigshot": 15.0}
	_storm_timer = 0.0
	_star_timer = 8.0
	_orbital_shot = 0.0
	_synergy_tick_left = 0.0
	_healer_grace = 0
	_artemis_rabbit_stacks = 0
	if _player_health:
		_player_health.overheal = 0.0
	DamageReactionToolkit.clear_cooldowns(self)
	_stats = {"kills": 0, "crafted": 0, "farmed": 0, "shards": 0, "acts": 0, "gold": 0, "gems": 0}
	_scoreboard.clear()
	_bag.counts.clear()
	_bag.items.clear()
	_bag.changed.emit()
	# Fresh run, fresh armor and weapon tiers (round
	# twelve root: mithril and a maxed step survived
	# reset into the next run, free).
	_fresh_player_armor()
	# Fresh run, fresh bubble: last run's regen
	# ceiling and shield do not walk in free.
	if _player_health:
		_player_health.shield = 0.0
		_player_health.shield_max = 0.0
	_weapon_tiers.clear()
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
	# Relics only ride the skill tree holder now; tree
	# skills are parked, auto-level boosts are the leveling.
	_skill_tree.load_skills(_relics)
	_restore_owned_relics()
	for ri in _rivals.size():
		var rival: Node3D = _rivals[ri]
		rival.bag.counts.clear()
		rival.bag.items.clear()
		_fresh_rival_armor(rival, _rival_archetype(ri))
		rival.abilities.weapons.clear()
		var start_id := RivalGlueToolkit.start_weapon(
			_rival_archetype(ri))
		if start_id == "":
			start_id = "fists"
		rival.abilities.weapons.append(load(
			"res://data/weapons/%s.tres" % start_id))
		rival.attacker.weapon = rival.abilities.weapons[0]
		rival.max_health = 100.0
		if rival.rival_name == "Apex Champion" or _is_mirror(rival):
			rival.rival_name = str(_rival_roster()[ri]["name"]) \
				if ri < _rival_roster().size() else rival.rival_name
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
	# Bursts/rings tick themselves in VfxPool._process.
	for entry in _beam_pool:
		if float(entry.get("left", 0.0)) > 0.0:
			entry["left"] = float(entry["left"]) - delta
			if float(entry["left"]) <= 0.0 and is_instance_valid(entry.get("node")):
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

## One mesh and material shared by every Orby tracer.
var _orby_mesh: CylinderMesh
func _orby_tracer_mesh() -> CylinderMesh:
	if _orby_mesh == null:
		_orby_mesh = CylinderMesh.new()
		_orby_mesh.top_radius = 0.035
		_orby_mesh.bottom_radius = 0.035
		_orby_mesh.height = 1.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.9, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.85, 1.0)
		_orby_mesh.material = mat
	return _orby_mesh

## Each distinct note is synthesized once, then replayed.
var _beep_cache := {}
func _beep(freq: float, seconds: float) -> void:
	# Always synthesize the note (Micheal 2026-12-21
	# 11:30 EST, Wisp no sound effects): the bank
	# shortcut substituted generic hit/pickup/level
	# for every companion voice, so Wisp chimes,
	# Pip chirps and Orby beep-boops never played
	# their notes.
	var key := Vector2(freq, seconds)
	var stream: AudioStreamWAV = _beep_cache.get(key)
	if stream == null:
		var rate := 22050
		var frames := int(rate * seconds)
		var data := PackedByteArray()
		data.resize(frames * 2)
		for i in frames:
			var t := float(i) / rate
			var envelope := 1.0 - float(i) / frames
			var sample := int(sin(TAU * freq * t) * envelope * 16000.0)
			data.encode_s16(i * 2, sample)
		stream = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		stream.data = data
		_beep_cache[key] = stream
	# Pooled SFX players (round 148): four voices,
	# round-robin steal only past four simultaneous.
	_beep_pool = _beep_pool.filter(func(x): return is_instance_valid(x))
	while _beep_pool.size() < 4:
		var fresh := AudioStreamPlayer.new()
		fresh.bus = "SFX"
		add_child(fresh)
		_beep_pool.append(fresh)
	var beep: AudioStreamPlayer = _beep_pool[_beep_next % _beep_pool.size()]
	_beep_next += 1
	beep.stop()
	beep.stream = stream
	if is_inside_tree():
		beep.play()

## HUD caller adapter (round167): the catalog kit
## names wallets currency_a/b and paints the shield
## overlay inset (y68, 28 tall, soft alpha). Shipped
## names and the round147/150 full-height hard-blue
## overlay stand: alias the node dict, rename the
## nodes, restore border/shadow/gloss, and keep the
## HP gloss under the shield with numbers on top.
func _adapt_hud_nodes() -> void:
	_hud_nodes["gem_box"] = _hud_nodes["wallet_box"]
	_hud_nodes["gem_hud"] = _hud_nodes["currency_a_hud"]
	_hud_nodes["premium_panel"] = \
		_hud_nodes["wallet_a_panel"]
	_hud_nodes["shard_panel"] = \
		_hud_nodes["wallet_b_panel"]
	_hud_nodes["shard_icon"] = \
		_hud_nodes["currency_b_icon"]
	_hud_nodes["shard_hud"] = _hud_nodes["currency_b_hud"]
	_hud_nodes["gem_hud"].name = "gem_hud"
	_hud_nodes["shard_hud"].name = "shard_hud"
	_hud_nodes["premium_panel"].name = "premium_panel"
	_hud_nodes["shard_panel"].name = "shard_panel"
	var overlay: Panel = _hud_nodes["shield_overlay"]
	var style := overlay.get_theme_stylebox("panel") \
		as StyleBoxFlat
	if style:
		style.border_color = Color(0.82, 0.99, 1.0, 1.0)
		style.set_border_width_all(3)
		style.set_corner_radius_all(6)
		style.shadow_color = Color(0.10, 0.75, 1.0, 0.80)
		style.shadow_size = 6
	var gloss: ColorRect = _hud_nodes["shield_gloss"]
	gloss.color = Color(1, 1, 1, 0.18)
	var unit_root: Control = _hud_nodes["unit_root"]
	var hp_gloss: Node = unit_root.get_node_or_null(
		"hp_gloss")
	if hp_gloss and hp_gloss.get_index() \
			> overlay.get_index():
		unit_root.move_child(hp_gloss,
			overlay.get_index())
	_fix_shield_overlay(0.0)

## Catalog update repaints the overlay inset every
## call; restore shipped geometry after it: full HP
## bar height (y66, 32 tall), right edge x462, hard
## alpha, gloss 7 tall. Width math stays catalog.
func _fix_shield_overlay(bubble: float) -> void:
	var overlay: Panel = _hud_nodes.get(
		"shield_overlay")
	if overlay == null:
		return
	var shield_w := overlay.size.x
	overlay.size = Vector2(shield_w, 32)
	overlay.position = Vector2(462.0 - shield_w, 66)
	var style := overlay.get_theme_stylebox("panel") \
		as StyleBoxFlat
	if style:
		style.bg_color = Color(0.08, 0.66, 1.0,
			0.94 if bubble > _max_health else 0.84)
	var gloss: ColorRect = _hud_nodes.get(
		"shield_gloss")
	if gloss:
		gloss.size = Vector2(
			maxf(shield_w - 4.0, 0.0), 7)
		gloss.position = Vector2(
			462.0 - shield_w + 2.0, 70)

## Weapon hotbar construction/wiring lives in the HUD
## toolkit addon; hooks apply consumable/slot outcomes here.
func _build_hotbar(layer: CanvasLayer) -> void:
	_hotbar = _hud_toolkit.build_hotbar(layer, _touch, _bag,
		_player,
		func(id: String) -> void:
			if id == "cooked_meat":
				_use_cooked_meat()
			elif id == "bandage":
				_use_bandage()
			elif id == "brought_meal":
				_eat_brought_meal_now(),
		func(_i: int, _id: String) -> void:
			# Weapon/tool/armor slots are readouts, not
			# equip buttons: always-best is the law and
			# tools come out as needed. Tapping one used
			# to re-equip the same weapon with a toast.
			pass)

func _refresh_hotbar() -> void:
	if _hotbar and _meta:
		_hotbar.brought_meal_count = _meta.brought_meals.size()
	_hud_toolkit.refresh_hotbar(_hotbar)

## Brought meal auto-eats when no food buff (07:13);
## uneaten survives death because it lives in meta.
func _eat_brought_meal_now() -> void:
	if _meta == null or _meta.brought_meals.is_empty():
		return
	# Manual tap eats even over a buff: clear clocks so
	# the brought meal replaces it.
	_meta.active_food = ""
	_meta.active_recipe = ""
	_auto_eat_brought_meal()
func _auto_eat_brought_meal() -> void:
	if _meta == null:
		return
	var eaten: Dictionary = _meta.eat_brought_meal()
	if eaten.is_empty():
		return
	_meta.save_meta()
	_apply_food_buff()
	_apply_recipe_buff()
	_recompute_stats(false)
	_refresh_hotbar()
	_show_toast("🍽️ Brought meal eaten")

## Worn armor stats in one place: flat value replaces base
## (never wiped by recompute), blast fraction for health.
func _apply_armor_stats() -> void:
	var armor_id := str(get_meta("armor_id", ""))
	var worn := ArmorToolkit.worn_value(armor_id)
	if worn > 0.0:
		worn += _effect("armor")
	# Armor adornment (Micheal 2026-12-19): a chest-set
	# jewel, permanent per class, +1 flat armor while
	# armor is worn or inherent (Wukong born leather).
	# Stats only, no armor skin visual, per the law.
	if _class_id in _meta.adorned_armor \
			and (worn > 0.0 or _class_id == "monk"):
		worn = maxf(worn, _abilities.armor) + 1.0
	_player_health.armor = maxf(_abilities.armor, worn)
	# Iron Skin +2 armor AFTER the maxf (Micheal
	# 2026-12-19): it stacks on worn armor, never gets
	# swallowed by the flat-replace max.
	if _meta.has_unlock("iron_skin"):
		_player_health.armor += 2.0
	_player_health.blast_frac = ArmorToolkit.blast_frac(
		_class_id, armor_id, _effect("blast_resist"))

## No armor skin visual (Micheal 2026-12-18): worn armor is
## stats and slot 4 only, never a box strapped over the
## vessel and mantle body.

func _refresh_player_weapon() -> void:
	# HeldWeapon (via the player LimbAnim) is the single
	# owner of the held visual; no second detailed mesh.
	var held: Resource = _player_attacker.weapon if _farming and _player_attacker.weapon != null else _best_weapon()
	var anim := _body_anim(_player)
	if anim != null and held != null:
		anim.held.set_quality(_texture_quality)
		anim.show_weapon(str(held.title))
		anim.set_held_fade(STEALTH_FADE if _player_stealthed() else 0.0)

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

## Anchored animal pair (round eighty-seven): the first
## two deer and first two boar spawn as a pair 16-26m
## from the player spawn, toward arena centre with a
## seeded swing, so the act's signature animals are
## actually seen (uniform 14-48m around centre put them
## a mean ~46m from the player ring, past the old cull).
## Boar anchors at 25.3-25.8m: inside the seen band,
## still outside the 25m spawn aggro window. Rest of
## each kind scatters as before. Returns NaN when this
## ordinal is not anchored. Deer kinds share one herd
## centre; pairmates stand either side of it.
func _animal_anchor_pos(kind: String, ordinal: int,
		rng: RandomNumberGenerator) -> Vector2:
	if kind not in ["stag", "fawn", "boar"] or ordinal >= 2:
		return Vector2(NAN, NAN)
	var key := "boar_anchor" if kind == "boar" \
		else "deer_anchor"
	var spawn_at: Vector2 = _spawns[0] \
		if not _spawns.is_empty() else Vector2(36, 0)
	if not _creatures_state.has(key):
		var toward := (-spawn_at).normalized()
		if toward == Vector2.ZERO:
			toward = Vector2.LEFT
		var dir := toward.rotated(
			rng.randf_range(-0.55, 0.55))
		var dist := rng.randf_range(25.3, 25.8) \
			if kind == "boar" \
			else rng.randf_range(18.0, 21.0)
		_creatures_state[key] = spawn_at + dir * dist
	var centre: Vector2 = _creatures_state[key]
	var rel := centre - spawn_at
	var side := Vector2(-rel.y, rel.x).normalized()
	if side == Vector2.ZERO:
		side = Vector2.UP
	var at := centre + side * (1.6 if ordinal == 0 else -1.6) \
		+ Vector2(rng.randf_range(-0.4, 0.4),
			rng.randf_range(-0.4, 0.4))
	# Jitter never breaks the band (or the boar aggro
	# floor): clamp the spawn distance, keep direction.
	var lo := 25.05 if kind == "boar" else 16.5
	var d := at.distance_to(spawn_at)
	if d < lo or d > 25.9:
		at = spawn_at + (at - spawn_at).normalized() \
			* clampf(d, lo, 25.9)
	at.x = clampf(at.x, -MAP_BOUND, MAP_BOUND)
	at.y = clampf(at.y, -MAP_BOUND, MAP_BOUND)
	return at

## Creatures: bats swarm at 1 minute left, rats graze and bite when
## cornered, beasts charge, shrine turrets shoot rivals and beasts.
## Seasonal plan (2026-12-18): live season scales common counts
## and adds its signature animal (fawn/boar/stag/wolf).
## Creature spawn as a resumable state machine: prepare
## (free old, seeded RNG, seasonal plan flattened in plan
## order), then one creature spawned per step. The RNG
## lives in the state across ticks, so spawn positions
## match the synchronous spawn exactly. _spawn_creatures
## drives the steps to completion.
func _spawn_creatures(act_seed: int) -> void:
	_creatures_state = {}
	while not _creatures_step(act_seed):
		pass

func _creatures_step(act_seed: int) -> bool:
	if _creatures_state.is_empty():
		for creature in _creatures.duplicate():
			_free_now(creature)
		_creatures.clear()
		for creature in _dead_spawn_plan.duplicate():
			_free_now(creature)
		_dead_spawn_plan.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = act_seed + 777
		# Wildlife only: no old raider actors in matches
		# (Micheal).
		_current_season = SeasonalAnimals.season_at(
			int(Time.get_unix_time_from_system()))
		# Endless: every animal from day one, no
		# act or season gate (round eighty-eight).
		var plan := EndlessMode.spawn_plan() if _endless \
			else SeasonalAnimals.spawn_plan(
				_current_season, act, rng)
		var kinds: Array = []
		for kind in plan:
			for i in int(plan[kind]):
				kinds.append(kind)
		_creatures_state = {"rng": rng, "kinds": kinds,
			"index": 0}
		return false
	var kinds: Array = _creatures_state["kinds"]
	var index: int = int(_creatures_state["index"])
	if index >= kinds.size():
		_creatures_state = {}
		return true
	var rng: RandomNumberGenerator = _creatures_state["rng"]
	var kind: String = str(kinds[index])
	var creature: Node3D = Creature.new()
	creature.setup(kind)
	## Difficulty scales hostile creatures on the same table
	## as rivals: HP +30%/tier, damage +20%/tier. Prey
	## (rabbit/fawn/stag) and the friendly turret do not.
	## Endless loops scale them on the rival endless
	## table too (round twelve gap: rivals looped
	## harder, creatures stayed loop-zero forever).
	if kind in ["bat", "rat", "beast", "boar", "wolf"]:
		var endless := RivalGlueToolkit.endless_mult(
			_endless_loop if _endless else 0)
		creature.health_node.max_health *= \
			Meta.enemy_hp_mult(_meta.difficulty) \
			* float(endless["hp"])
		creature.health_node.health = \
			creature.health_node.max_health
		creature.attacker.damage_scale = \
			Meta.enemy_damage_mult(_meta.difficulty) \
			* float(endless["damage"])
		creature.refresh_label()
	var angle := rng.randf_range(0.0, TAU)
	var radius := rng.randf_range(14.0, 48.0)
	var x := cos(angle) * radius
	var z := sin(angle) * radius
	var counts: Dictionary = _creatures_state.get(
		"kind_counts", {})
	var ordinal := int(counts.get(kind, 0))
	counts[kind] = ordinal + 1
	_creatures_state["kind_counts"] = counts
	var anchored := _animal_anchor_pos(kind, ordinal, rng)
	if not is_nan(anchored.x):
		x = anchored.x
		z = anchored.y
	if kind == "wolf":
		# Wolves in packs: one anchor near arena center
		# so the pack is seen (Micheal 2026-12-20 saw
		# none), packmates around it.
		if not _creatures_state.has("wolf_anchor"):
			var wr := rng.randf_range(16.0, 22.0)
			_creatures_state["wolf_anchor"] = Vector2(
				cos(angle) * wr, sin(angle) * wr)
		var anchor: Vector2 = _creatures_state["wolf_anchor"]
		x = anchor.x + rng.randf_range(-3.0, 3.0)
		z = anchor.y + rng.randf_range(-3.0, 3.0)
	if kind not in ["rabbit", "fawn", "stag"]:
		var safe := _safe_spawn_pos(x, z)
		x = safe.x
		z = safe.y
	creature.set_meta("spawn_plan", true)
	_wire_brain(creature)
	creature.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(creature)
	creature.global_position = _terrain.ground_position(x, z,
		5.0 if kind == "bat" else 0.1)
	creature.health_node.died.connect(
		_on_creature_died.bind(creature))
	creature.health_node.damaged.connect(
		_on_body_damaged.bind(creature))
	_creatures.append(creature)
	_creatures_state["index"] = index + 1
	return false

## CC tick with shipped stacking-slot visuals
## (round165): catalog cc_visuals reads only the
## single slow slot; shipped law also reads rope
## trap as root coils and disengage as slow ring.
## Mirror those slots into slow_left for the visual
## read only, restore exact after, movement code
## never sees the mirror.
func _cc_update(body: Node3D, cc_time: float) -> void:
	var trap_left := float(body.get_meta(
		"trap_slow_left", 0.0))
	var dis_left := float(body.get_meta(
		"disengage_slow_left", 0.0))
	if not is_finite(trap_left):
		trap_left = 0.0
	if not is_finite(dis_left):
		dis_left = 0.0
	if trap_left <= 0.0 and dis_left <= 0.0:
		CCVisuals.update(body, cc_time)
		return
	var had := {}
	var saved := {}
	for key in ["slow_left", "slow_amount",
			"slow_decay"]:
		had[key] = body.has_meta(key)
		saved[key] = body.get_meta(key, null)
	var slow_left := float(body.get_meta(
		"slow_left", 0.0))
	if not is_finite(slow_left):
		slow_left = 0.0
	if trap_left > 0.0:
		body.set_meta("slow_left",
			maxf(slow_left, trap_left))
		body.set_meta("slow_decay", true)
	elif slow_left <= 0.0:
		body.set_meta("slow_left", dis_left)
		body.set_meta("slow_amount", 0.0)
		body.set_meta("slow_decay", false)
	CCVisuals.update(body, cc_time)
	for key in saved:
		if had[key]:
			body.set_meta(key, saved[key])
		elif body.has_meta(key):
			body.remove_meta(key)

func _tick_creatures(_delta: float) -> void:
	_player.visible = _started
	# CC reads on the body (Micheal 2026-12-19): stun
	# stars, root coils, slow ring, player and rivals.
	var cc_time := GameClock.now()
	_cc_update(_player, cc_time)
	for rival in _rivals:
		if is_instance_valid(rival) and _rival_live(rival):
			_cc_update(rival, cc_time)
	StunGate.tick(_player, _delta)
	if _player_stunned():
		_player.set_meta("stun_left",
			float(_player.get_meta("stun_left", 0.0)) - _delta)
		_player.velocity.x = 0.0
		_player.velocity.z = 0.0
		_player.move_input = Vector2.ZERO
		_player._dash_left = 0.0 # stun cuts a live dash
	if float(_player.get_meta("slow_left", 0.0)) > 0.0:
		var p_slow_left := float(_player.get_meta("slow_left", 0.0)) - _delta
		_player.set_meta("slow_left", p_slow_left)
		var p_slow_amt := float(_player.get_meta("slow_amount", 0.5))
		if bool(_player.get_meta("slow_decay", false)):
			p_slow_amt = lerpf(0.10, 0.90, clampf(p_slow_left / VINES_SLOW_TIME, 0.0, 1.0))
		if p_slow_left > 0.0:
			_player.slow_mult = 1.0 - p_slow_amt
		else:
			SlowToolkit.clear(_player)
			_player.slow_mult = 1.0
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
	_player.slow_mult *= SlowToolkit.tick_stacking_mult(
		_player, _delta, VINES_SLOW_TIME)
	# Attacking slows movement 20%, everyone, Atlas
	# included (Micheal 2026-12-20 03:53).
	if _player_attacker and _player_attacker.is_attacking():
		_player.slow_mult *= _player_attacker.ATTACK_MOVE_SLOW_MULT
	if _player_attacker:
		_player_attacker.cooldown_mult = 1.0 / MONK_MELEE_SLOW_MULT \
			if p_melee > 0.0 else 1.0
	for body in _rivals + _creatures:
		if bool(body.get_meta("arena_bystander", false)):
			continue
		StunGate.tick(body, _delta)
		if float(body.get_meta("stun_left", 0.0)) > 0.0:
			body.set_meta("stun_left", float(body.get_meta("stun_left", 0.0)) - _delta)
			body.velocity = Vector3.ZERO
			# Motor dash overrides velocity in physics;
			# stun cuts a live dash or it rides through.
			if body.get("_dash_timer") != null:
				body.set("_dash_timer", 0.0)
				body.set("dashing", false)
			if float(body.get_meta("stun_left", 0.0)) <= 0.0 and body.brain and not bool(body.get_meta("arena_bystander", false)) and bool(body.get("alive")):
				body.brain.enabled = true
		# Slow folds into the motor target speed
		# (round 27): multiplying live velocity per
		# physics tick while the motor accelerates
		# back to full made depth depend on accel
		# and tick order, player parity broken.
		var body_slow := 1.0
		if float(body.get_meta("slow_left", 0.0)) > 0.0:
			var slow_left := float(body.get_meta("slow_left", 0.0)) - _delta
			if slow_left > 0.0:
				body.set_meta("slow_left", slow_left)
				var slow_amt := float(body.get_meta("slow_amount", 0.5))
				if bool(body.get_meta("slow_decay", false)):
					slow_amt = lerpf(0.10, 0.90, clampf(slow_left / 5.0, 0.0, 1.0))
				body_slow *= 1.0 - slow_amt
			else:
				SlowToolkit.clear(body)
		# Atlas sword slow stacks: status_effects
		# publishes slow_mult 0.85^stacks (cap 3).
		body_slow *= float(body.get_meta("slow_mult", 1.0))
		body_slow *= SlowToolkit.tick_stacking_mult(
			body, _delta, VINES_SLOW_TIME)
		# Wukong slows stack: kick x0.5, melee x0.7
		# movement and attack speed.
		var kick_left := float(body.get_meta(
			"monk_kick_slow_left", 0.0))
		if kick_left > 0.0:
			body.set_meta("monk_kick_slow_left",
				kick_left - _delta)
			body_slow *= MONK_KICK_SLOW_MULT
		var melee_left := float(body.get_meta(
			"monk_melee_slow_left", 0.0))
		if melee_left > 0.0:
			body.set_meta("monk_melee_slow_left",
				melee_left - _delta)
			body_slow *= MONK_MELEE_SLOW_MULT
		if body.get("attacker") != null:
			body.attacker.cooldown_mult = \
				1.0 / MONK_MELEE_SLOW_MULT if melee_left > 0.0 \
				else 1.0
		# Hyperion chakram slow stacks.
		body_slow *= Projectile.tick_chakram_slow(
			body, _delta)
		# Attacking slows movement 20%, Atlas included.
		if body.get("attacker") != null \
				and body.attacker.is_attacking():
			body_slow *= body.attacker.ATTACK_MOVE_SLOW_MULT
		body.slow_mult = body_slow
	for creature in _creatures:
		if bool(creature.get_meta("charmed", false)) and float(creature.get_meta("charm_until", 0.0)) < GameClock.now():
			creature.set_meta("charmed", false)
		if bool(creature.get_meta("charmed", false)) \
				and float(creature.get_meta("stun_left", 0.0)) <= 0.0:
			var nearest: Node3D = null
			var nd := 999.0
			for rival in _rivals:
				if is_instance_valid(rival) and rival.alive and _rival_live(rival) \
						and str(_rival_entry(
							_rival_name_of(rival)).get(
							"disposition", "enemy")) \
							in ["enemy", "nemesis"] \
						and creature.global_position.distance_to(rival.global_position) < nd:
					nd = creature.global_position.distance_to(rival.global_position)
					nearest = rival
			if nearest != null:
				# Charmed chase is horizontal; gravity
				# owns the vertical, never the target
				# height difference.
				var chase: Vector3 = nearest.global_position \
					- creature.global_position
				chase.y = 0.0
				creature.velocity = chase.normalized() \
					* 6.0 * creature.slow_mult \
					+ Vector3(0, creature.velocity.y, 0)
				if nd < 1.5 and float(creature.get_meta("charm_cd", 0.0)) <= 0.0:
					nearest.health_node.take_hit({"damage": 5.0, "kind": "bite", "mode": "melee", "team": "player", "from": creature})
					creature.set_meta("charm_cd", 0.5)
			creature.set_meta("charm_cd", float(creature.get_meta("charm_cd", 0.0)) - _delta)
		var never: bool = ((creature.kind in ["beast", "boar", "stag", "wolf"] and _class_id == "archer") or (creature.kind == "rat" and _class_id == "healer") )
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
			if _rival_archetype(ri) != "archer" or not _rivals[ri].alive or not _rival_live(_rivals[ri]):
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
	# Orby gone (Micheal 2026-12-21 06:22 EST):
	# firecrackers are normal aimed projectiles,
	# no auto-kill, no AoE. Companions later.
	for rival in _rivals:
		if not _rival_live(rival):
			continue
		# Ascension and blink phase are complete
		# invulnerability (Micheal 2026-12-23):
		# this reset killed ascended Sable.
		rival.health_node.invulnerable = \
			float(rival.get_meta("ascent_until", 0.0)) \
				> GameClock.now() \
			or float(rival.get_meta("phase_until", 0.0)) \
				> GameClock.now()
		if rival.alive and _started and rival.velocity.length() < 0.2 \
				and float(rival.get_meta("stun_left", 0.0)) <= 0.0:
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
		if creature.kind in ["boar", "wolf", "stag", "fawn"]:
			creature.speed_scale = {"boar": 0.9, "wolf": 1.1,
				"stag": 1.0, "fawn": 0.9}[creature.kind]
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
					creature.brain.enabled = _started and float(
						creature.get_meta("stun_left", 0.0)) <= 0.0
		if creature.kind == "bat" and _bat_swarm_active() and not bool(creature.get_meta("summoned", false)) and not _player_stealthed() and float(creature.get_meta("stun_left", 0.0)) <= 0.0:
			var to_player: Vector3 = _player.global_position - creature.global_position
			to_player.y = 0.0
			if to_player.length() > 2.0:
				creature.velocity.x = to_player.normalized().x * 4.5
				creature.velocity.z = to_player.normalized().z * 4.5
		if creature.kind == "turret" and _started and float(creature.get_meta("stun_left", 0.0)) <= 0.0:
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
			if cornered and _started and not _player_stealthed() and float(creature.get_meta("stun_left", 0.0)) <= 0.0 and creature.global_position.distance_to(_player.global_position) < 1.8:
				creature.attacker.attack(_player.global_position - creature.global_position)
		elif creature.kind == "bat":
			creature.brain.enabled = _bat_hunting(creature) \
				and float(creature.get_meta("stun_left", 0.0)) <= 0.0
			creature.set_meta("flight_height", Creature.bat_flight_height(creature.brain.enabled))
			var ground_y: float = HeightFast.height_at_fast(_terrain, creature.global_position.x, creature.global_position.z)
			var want_y: float = ground_y + Creature.bat_flight_height(creature.brain.enabled)
			creature.velocity.y = clampf((want_y - creature.global_position.y) * 2.0, -4.0, 4.0)
