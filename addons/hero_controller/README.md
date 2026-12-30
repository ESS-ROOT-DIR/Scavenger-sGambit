# Hero Controller

The 3D motor and its tuning. Nothing here is an autoload
or a `class_name`: preload the scripts and instantiate
them. The motor needs a feel resource (`hero_feel.gd`)
set before it enters the tree; `jump_logic.gd` is
preloaded by the motor itself for coyote time, jump
buffering and the variable jump. Catalog camera and
input (`orbit_camera.gd`, `camera_framing.gd`,
`hero_input.gd`) are not vendored: Scavenger's camera
and input are game-side (match camera, touch controls,
ESDF/WASD bindings), so no dead camera or input surface
ships here.

- `hero_motor_3d.gd`: a `CharacterBody3D`. Set
  `move_input` (x = right, y = back, rotated by
  `view_yaw` from the camera), call `press_jump()` /
  `release_jump()`, `dash(direction)` (brief
  invulnerability; 1 s player cooldown, 5 s when an
  enabled Brain child owns the body), and
  `set_crouch(on)` (lower capsule, half speed, refuses
  to stand without headroom). Signals: `jumped`,
  `landed`, `climb_changed(climbing)`, `dashed`,
  `crouch_changed(crouching)`. Optional `abilities`
  (`abilities.gd`) gates move/jump/climb/attack/
  collect/dash/crouch/stack and carries combat
  numbers; no abilities resource means everything is
  allowed. Put a wall in the `climbable` group to make
  it climbable; pushing into it climbs, jump pushes
  off. Collision layers are the game's call.
- `hero_feel.gd`: movement tuning resource. Jump
  height/apex derive gravity and jump speed;
  `jump_air_speed_scale` (default 1.0) scales
  horizontal speed during a jump arc only, so a
  shorter `time_to_apex` paired with the matching
  scale completes the arc faster at the same height
  and distance (`max_gap()` accounts for it). The
  motor exposes `jump_arc_active` while that arc is
  live; ledge falls never scale. Scavenger's shipped
  tuning is apex 0.38/1.5 with air scale 1.5, set at
  the rival and creature callers.

Junk cannot void or poison the jump: feel derived
values sanitize (NAN height/run read defaults, height
clamps 0..20, junk apex reads 0.38), jump_logic reads
coyote/buffer/cut/fall/max-fall through guarded
clamps, a NAN delta is inert, and a null/impostor
feel jumps on the shipped defaults.

Junk cannot poison the velocity: the motor reads
run/acceleration/slope/climb/mantle through guarded
clamps (NAN reads shipped defaults), a null/impostor
feel drives on shipped defaults, dash/crouch/speed
tuning sanitizes the same way, move_input/view_yaw/
delta/flight-meta junk reads inert, and junk
abilities never unlock.

A pixel_units feel widens the bands to pixel scale
for the 2D motor (jump 140 px, fall cap 900); metre
bands and defaults stay exact.

Shipped law the catalog generic does not carry stays
in this copy: slow_mult fold and instant cap, slope
traversal speed and grounded stick, bounce-clamp
floor snap, bat flight height above ground, 0.4 m
wall-like step-up, climb progress watchdog and fan
probe, and the lag gates on wall/step/no-stack rays.
