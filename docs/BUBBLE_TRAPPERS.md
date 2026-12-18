# Bubble Trappers + first playable wave

Priority cartridge, built first. Shipped in the repo; this
file is the original design, kept as history.

## The game

Single-screen co-op platformer, original art and levels,
studying the trap-and-pop loop. Blow bubbles (A), trap
critters, pop the bubble before they escape angry, eat the
fruit, clear the room. Jump is B, one-way platforms, screen
wraps top to bottom, floating bubbles can be ridden.

- `game/bubble_trappers.gd` - pure deterministic sim,
  arcade_session contract, 3 hand-built levels, walker and
  hopper critters on `game/patrol_ai.gd` (patrol / chase /
  flee / angry, platform-edge rule, nearest-target split).
- Chain pops: popping one trapped bubble pops trapped
  neighbours within 96px, 100 points times chain size.
- Escape: un-popped for 7s, the critter breaks out angry,
  faster and wider-ranging. That is the pressure.
- Fruit drops on pop, 50-200, despawns in 12s.
- Level clear loads the next room, enemy speed ramps 5%
  per level, levels cycle with the ramp continuing.

## Multiplayer design

Three ways to play, one sim:

1. **Solo + AI partner** (default offer): CPU trapper hunts
   critters, blows when aligned, pops trapped bubbles, and
   rescues you first. Same downed/revive rules.
2. **Local co-op 2P**: P1 ESDF through bindings, P2 arrows
   + comma/period on the same PC. Drop-in at the shelf:
   insert cartridge, choose 1P / 1P+AI / 2P.
3. **Online co-op 2P**: host-authoritative, the ported
   Hero3D net pattern. Clients send canonical input frames
   only; the host runs the identical deterministic tick and
   broadcasts `bubble_trappers.snapshot()` (JSON-safe plain
   data, pinned) through the coop_session world_state seam
   at wire rate. `sanitize_frame()` clamps hostile client
   frames (direction clamped, non-bool buttons neutral).
   Gap named plainly: coop_session/snapshot replicate
   Node3D bodies with Vector3 state; a cartridge needs no
   body puppets because the whole sim state is the snapshot.
   The transport, wire envelope, input sender/receiver, and
   hardening carry over; the body layer does not, and should
   not be forked for this. Versus score-attack (same room,
   separate scores, steal pops) is a mode flag on the same
   sim later, not a second game.

Co-op rules that make it co-op and not two solos:

- Enemy count scales +2 per extra trapper.
- A hit downs you into a rescue bubble instead of costing
  a life; partner touch revives, 10s timer costs the life.
- Scores are per-player, level clear is shared, game over
  only when every trapper is out of lives.
- Bubble ownership: pops pay the blower, so helping is
  visible on the score line.

## First playable wave

All five run in `game/arcade_runner.tscn`, one generic
runner rendering each game's presentation draw list and
feeding bindings frames (P1) and arrow frames (P2):

- Bubble Trappers (priority, above)
- `game/serpent_trail.gd` - grid trail-grower, no-reverse
  rule, speed ramp per 5 segments
- `game/brick_paddle.gd` - paddle and bricks on
  arcade_grid bounce/paddle-angle, serve, 3 lives, levels
- `game/paddle_duel.gd` - 1P vs AI or 2P, first to 7,
  AI error grows with ball speed so rallies end
- `game/river_crossing.gd` - lane crosser on arcade_grid
  lane velocities, log riding, home bays, timer

Pins: `tests/test_bubble_trappers.gd` (trap/pop/chain/
escape, downed/revive/timer, AI partner plays, determinism
same seed+frames = same snapshot, hostile frame clamp,
runner step + cartridge swap) and
`tests/test_arcade_wave.gd` (each loop actually plays:
eat/grow/wall, serve/break/miss, rally/goal, hop/drown/
home). Plus the earlier 58 arcade PC pins and 12 ported
2D gym pins.

## Still open

- Art and sound: draw-list circles/rects and sound event
  names only; skins and sfx plug into presentation/events.
- Touch controls for the runner (hero_input_2d button
  pattern is the port source).
- Online wiring: transport vendoring (addons/net) and the
  snapshot broadcast loop; sim side is ready and pinned.
- 12 collectible cartridge titles vs 20 catalog archetypes
  decision still sits with schema/Micheal.

## Farm house PC

The PC is an interactable at the hut desk
(`game/farm_pc.gd`, demo `game/farm_pc.tscn`). It reuses
the existing interior (`farm_interior_visuals.gd` pc desk
slot, screen re-glowed DOS green) and the quest
interactable (`addons/quest/interactable.gd`, prompt
"Use PC", range 2.5, `[G] Use PC` label). farm.gd is not
edited; wiring is one call when that lane is ready:

    var pc := FarmPc.new()
    add_child(pc)
    pc.setup(interior_refs, owned_cart_ids, free_play)

Interact opens the DOS terminal: green monochrome
phosphor, scanlines, glow, boot lines, `C:\>DIR /CARTS`,
cartridge list as `NAME .CRT` rows, unowned as `????????`,
flashing block cursor after `C:\>RUN <NAME>` on the classic
1.06s blink (`game/pc_terminal.gd` pure model,
`game/pc_terminal_ui.gd` screen). Honest refusals: unowned
reads CARTRIDGE NOT FOUND, owned shelf cartridge reads
INSERTED... NO PROGRAM. Touch: tap row select, tap again
or RUN play, BACK leave; keys E/D, Enter, Esc.

In game, `game/arcade_touch.gd` overlays d-pad + A/B +
BACK, producing the same canonical frame as bindings
(merged with keys, P2 arrows still live). BACK chain:
game -> terminal -> farm, prompt restored. Pins:
`tests/test_farm_pc.gd`, 20 PASS.

Update 2026-12-15 later: PC hidden until acquired. Before
the epic gift, desk holds only the empty ghost slot, no
interactable in the group, no prompt, terminal unreachable;
`acquire()` swaps in the installed PC and reveals prompt.
DOS list populates from owned cartridges only (unowned do
not list; empty shelf reads NO CARTRIDGES FOUND. INSERT
CARTRIDGE). Arrow keys move; typing filters by title with
the typed text after C:\>; mock on-screen QWERTY keyboard
along the terminal bottom (BKSP/SPACE/ENTER/ESC/arrows)
feeds the same type_char path as physical keys. In-game
touch layout: d-pad bottom-left, SELECT/START bottom
middle (select added to the canonical frame with edges),
A/B bottom-right, BACK top-right.

## Flagship scene

`game/bubble_trappers_scene.tscn` is the textured flagship
presentation over the sim: procedural textures from
addons/skins (brick platforms, plank floor, circular-masked
scale/fur bodies), gradient night-garden backdrop with
moon, vines, stars, drifting bubbles, per-level palettes,
particles, full HUD (scores, lives, level), pause and game
over overlays, level-clear banner. Controls complete: P1
ESDF via bindings, P2 arrows + comma/period, touch d-pad
left / SELECT-START bottom middle / A-B right / BACK,
gamepad stick + buttons, START/SELECT pauses, Esc/BACK
leaves, game_finished(summary) for scores/saves lanes.
Screenshot verified with eyes under Xvfb
(`tests/shot_bubble.gd`, staged demo moment):
docs/shots/bubble_trappers_flagship.png. Pins
tests/test_bubble_scene.gd 9 PASS. Remaining before a
player sees it: farm.gd wiring (Claude lane) and push
(Micheal go); sound is event names only, no synth yet.

## ESS ROOT boot ident + DOS check

Every cartridge launch now boots through
`game/ess_root_boot.gd` first: original ESS ROOT logo
(gold ring closing, tree canopy, roots spreading, letters
rising, shine sweep, "GROW YOUR WORLD"), 2.6s, any
key/tap skips, procedural chime (generated PCM, deep
swell + E-G-B-E rise, no audio files). Wired in farm_pc
launch_game: mode boot -> finished -> game. DOS terminal
double-checked by screenshot with eyes: owned-only list,
flashing cursor, mock keyboard, scanlines
(docs/shots/dos_terminal.png, docs/shots/ess_root_boot.png).
Pins tests/test_ess_root_boot.gd 5 PASS incl chime PCM
peak/nonzero positive control.
