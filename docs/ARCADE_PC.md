# Arcade PC and classic cartridge schema

Status: shipped in the farm-house PC; cartridges are live in
the repo. This file is the original interface contract, kept
as history. Feel verdicts on individual cartridges are
Micheal's phone call, not this doc's.
Requested by Micheal 2026-12-15: design a PC and an interface,
look at the top 10-20 classic 2D games (Pac-Man, Astro Smash,
Brick Breaker, Galaga, BurgerTime, Donkey Kong, ...), spin them
up ready to push into the assets repo.

## The PC

The home PC is where collectible cartridges
(`game/cartridges.gd`, locked design in RIVAL_FARMS.md) get
played. The shell is a state machine, the scene layer renders
the desk and monitor around it:

```
off -> boot -> shelf <-> attract (45s idle, input wakes)
shelf -> playing <-> paused -> game_over -> shelf
shelf / paused -> settings -> shelf
```

Rules the shell enforces (`game/pc_shell.gd`):

- A cartridge launches only if inserted, and inserts only if
  owned. Ownership is the collection layer's word; the shell
  never invents it. Locked shelf rows show `???` silhouettes.
- Illegal transitions refuse without mutating state. Eject
  mid-game refuses; power-off mid-game files the credit as
  abandoned instead of silently losing it.
- Settings: volume, CRT, scanlines, palette (phosphor, amber,
  paper, midnight), reduce motion. Only settings persist; a
  loaded PC starts off with an empty slot.

## The interface

Every cartridge game is a pure module with four static funcs:

```
descriptor() -> Dictionary     catalog-shaped, validated
new_game(seed, difficulty) -> Dictionary state
tick(state, frame, dt) -> {"state": ..., "events": [...]}
presentation(state) -> Dictionary   rows for the renderer
```

The session (`game/arcade_session.gd`) owns score, lives,
level, clock, pause freeze, difficulty ramp, and the seeded
random stream. The game owns its board. The renderer owns
pixels. Events are the only way a game talks back: `score`,
`life_lost`, `extra_life`, `level_clear`, `game_over`,
`sound`, `shake`. Unknown event kinds are ignored, so a newer
cartridge on an older PC degrades instead of crashing.

Same seed plus same input frames equals same session. Random
comes only from the session stream, counter-based, so pausing
or rendering extra frames never shifts it.

Input (`game/arcade_input.gd`) is one canonical frame for
every game: `dir` (Vector2i), `axis` (Vector2), `a`, `b`,
`start`, `pause`, plus pressed-edge flags. ESDF first, WASD
fallback, arrows, touch d-pad, swipe, and gamepad axis all
normalize into it. Direction buffering (8 frames) and menu
repeat live here too, because maze corners and menus need
them in every game.

Scores (`game/arcade_scores.gd`): top-10 table per cartridge,
3-letter initials, ties keep the earlier entry ahead,
playtime and play counts, daily-seed challenge
(`daily_seed(date, game_id)`, same date same seed everywhere),
tamper clamping on load.

## The twenty

`game/arcade_catalog.gd` holds the top-20 archetypes as data:
original title, the classic it studies, genre, input profile,
orientation, board size, session minutes, lives, difficulty
ramp, score unit, and the shared modules it needs.

| id | title | studies | input | board |
|---|---|---|---|---|
| pellet_maze | Pellet Maze | Pac-Man | dpad | 28x31 |
| rockfall_blaster | Rockfall Blaster | Astro Smash | paddle | 40x30 |
| brick_paddle | Brick Paddle | Brick Breaker | paddle | 24x32 |
| formation_strike | Formation Strike | Galaga | dpad_a | 28x36 |
| stack_chef | Stack Chef | BurgerTime | dpad_a | 32x28 |
| girder_climb | Girder Climb | Donkey Kong | dpad_a | 28x32 |
| invader_rows | Invader Rows | Space Invaders | dpad_a | 28x32 |
| drift_rocks | Drift Rocks | Asteroids | stick_a | 40x30 |
| segment_crawl | Segment Crawl | Centipede | stick_a | 30x32 |
| river_crossing | River Crossing | Frogger | dpad | 15x14 |
| pyramid_hopper | Pyramid Hopper | Q*bert | dpad | 7x7 |
| tunnel_digger | Tunnel Digger | Dig Dug | dpad_a | 30x34 |
| block_drop | Block Drop | Tetris | dpad_ab | 10x20 |
| serpent_trail | Serpent Trail | Snake | dpad | 24x24 |
| paddle_duel | Paddle Duel | Pong | paddle | 40x30 |
| sky_shield | Sky Shield | Missile Command | stick_a | 40x30 |
| lance_riders | Lance Riders | Joust | dpad_a | 40x28 |
| bubble_trappers | Bubble Trappers | Bubble Bobble | dpad_ab | 32x26 |
| blast_maze | Blast Maze | Bomberman | dpad_a | 15x13 |
| crate_keeper | Crate Keeper | Sokoban | dpad | 16x14 |

Titles, art, layouts, and sounds must be ours. The loop is
the study; nothing copied ships.

## Ported Hero3D stack (port, don't reinvent)

Indexed first (`repo_index.py find "2d"`): Hero3D already had
a 2D sibling and most of the shell furniture. Vendored
verbatim into this repo, recorded in VENDORED.md:

- `addons/hero_controller_2d/` - motor (CharacterBody2D,
  shared JumpLogic coyote/buffer/variable jump), touch +
  keyboard + gamepad input, follow camera with look-ahead,
  room_kit gray-box rooms. Stands under girder_climb,
  bubble_trappers, lance_riders, stack_chef. Known gap from
  its own README: climbing, dash, crouch are 3D-only, and
  combat/projectile/Brain are 3D bodies, so ladders and 2D
  projectiles are still new work, built on this motor.
- `addons/input/bindings.gd` - owns the keys. ESDF default
  from threedassests (S/F/E/D, attack R, interact G).
  Divergence flagged: the GodotSpike copy defaults WASD with
  no interact. `arcade_input.frame_from_bindings()` adapts
  bindings into the canonical frame; no second key map.
- `addons/services/leaderboard.gd` - owns top-10 boards on
  disk, atomic JSON, Play Games backend seam.
  `arcade_scores` keeps only arcade rules (initials,
  qualifies, rank, playtime, daily seed, clamping) and
  submits through it.
- `addons/ui/game_flow.gd` + `pause_menu.gd` +
  `death_screen.gd` - menu/playing/paused/over inside a
  credit, tree pause, existing menus. Layering: pc_shell
  owns the PC (shelf, insert, attract), game_flow owns the
  credit's menus. Launch wires shell -> game_flow.start_game.
- `data/feel_2d.tres`, `game/arcade_gym_2d.gd/.tscn` (port of
  demo/gym_2d), `tests/test_2d_port.gd` (port of hero3d
  test_2d, 12/12 green unchanged: run speed, jump height,
  coyote, buffer, camera, room, touch jump).
- Already vendored earlier and reused: nav_grid (patrol_ai
  and ghost_ai path on it, 8-dir A*, no corner cutting),
  jump_logic, hero_feel, UiScale, atomic_json, settings.

What is genuinely new in this lane, because the index had
none of it: the catalog, the canonical frame, grid/bounce/
formation primitives, the session contract, the PC shell.

## Shared module build order

Counted from the catalog (`module_demand()`), most-shared
first. This is the order the assets repo grows in:

1. grid (9 games) - built: step, push, blast, wrap, bounce,
   paddle angle, formation, ramps, lanes (`arcade_grid.gd`)
2. patrol_ai (5) - next: waypoint patrol, chase/flee modes
3. projectiles (4), bounce (3, built), platforms (3)
4. blast_radius (built in grid), formation (built),
   input_buffer (built), ladders, paddle_angle (built),
   spawner, wrap (built)
5. Single-game modules last, with their game: ghost_ai,
   piece_bag, dig_tiles, barrel_paths, and the rest.

First playable wave recommendation: serpent_trail,
brick_paddle, paddle_duel, river_crossing. All four stand
only on built modules, cover dpad and paddle profiles, and
prove the whole PC loop (insert, launch, pause, game over,
initials, shelf) before any AI module exists.

## Files

- `game/arcade_catalog.gd` - the twenty as data, shelf rows,
  module demand, catalog validation
- `game/arcade_input.gd` - canonical frame, edges, buffer
- `game/arcade_grid.gd` - shared 2D primitives
- `game/arcade_session.gd` - one credit: score/lives/level/
  clock/pause/seeded random, descriptor contract
- `game/arcade_scores.gd` - high scores, daily seed, clamping
- `game/pc_shell.gd` - PC state machine and settings
- `tests/test_arcade_pc.gd` - 58 pins, standalone:
  `godot --headless -s tests/test_arcade_pc.gd`

All six modules are dependency-free RefCounted statics with
no scene, autoload, or game-specific references. Lift to the
assets repo is a folder copy into `addons/arcade/` plus a
plugin.cfg; nothing rewrites. That copy is a push decision,
not taken here.

## Wiring call sites (not built)

- Farm interior PC interactable opens the shell scene;
  `cartridges.shelf(state)` owned ids feed `insert()`.
- Catalog ids and cartridge ids are separate namespaces
  today: cartridges.gd has 12 provisional collectible titles,
  the catalog has 20 archetypes. Schema/Micheal call: map
  collectible carts onto archetypes, or replace the 12 with
  the 20. The shell takes owned ids as data either way.
- Renderer scene: monitor quad in the hut, shelf UI from
  `shelf_rows()`, game presentation rows drawn 2D inside.
- Save: shell settings + scores state join the farm save;
  both already serialize/clean.
