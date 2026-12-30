# Hero Controller 2D

The 2D sibling of the 3D controller. Same feel rules, different
tuning. Nothing here is an autoload or a `class_name`: preload the
scripts and instantiate them, the way `demo/gym_2d.gd` does.

## The motor

`hero_motor_2d.gd` is a `CharacterBody2D`. Set `feel` before it
enters the tree, drive it with `move_input` (x = right, y unused),
`press_jump()`, and `release_jump()`. It preloads the same
`addons/hero_controller/jump_logic.gd` as the 3D motor, so coyote
time, jump buffering, and the variable jump behave the same. Units
are pixels. The tuning lives in `data/feel_2d.tres` (run 360 px/s,
jump 140 px). An optional `abilities` resource gates move and jump
the same way as in 3D. Signals: `jumped`, `landed`. There is no
dash or crouch in the 2D motor.

## The camera

`camera_2d.gd` follows the target smoothly and looks ahead in the
direction it moves or faces. Set `limits` to the room's `bounds()`
and the camera clamps inside it on each axis where the limits are
larger than the viewport; a room smaller than the screen cannot be
clamped that way and will show past its walls. Empty `limits`
means no limits.

## The room kit

`room_kit.gd`: `build(rects, color)` builds a gray-box room from
rectangles: each rect gets a colored polygon and a `StaticBody2D`
with a rectangle collider, so the room is both the art and the
level. `bounds()` is the union of the solids, for the camera
limits. `background(colors)` adds a parallax background, one layer
per color. A new room is a new list of rects.

## The input

`hero_input_2d.gd` is the touch, keyboard, and gamepad driver: set
`motor`; a move stick on the left, a jump button on the right, keys
from a bindings resource (see `addons/input/`; it makes a default
one when none is given). No look and no attack; a 2D game adds its
own action buttons the same way the jump button is built here.

## What is not here

Climbing, mantling, dash and crouch are 3D-only for now. Combat,
inventory, and AI are not shared with 2D as shipped: the attacker,
projectile and Brain are built around 3D bodies and 3D physics, so
a 2D game needs its own versions. The Health node itself is plain
numbers and signals and would carry over, but nothing in the 2D
demo wires it up.

Junk cannot poison or void the 2D velocity:
the motor reads run/acceleration/slope
through guarded clamps (NAN reads the
shipped default for the feel's units), a
null/impostor feel drives on shipped pixel
defaults (run 360, jump 140 px, fall cap
900), speed_scale/move_input/delta/
velocity/facing junk reads inert or
default, and junk abilities never unlock.
Set `pixel_units = true` on a pixel-tuned
feel (as `data/feel_2d.tres` does) so the
shared feel/jump bands widen past metre
scale; metre tuning is unchanged.

Junk cannot poison the camera, drive or room:
camera tuning/delta/facing/limits/zoom read
through guarded clamps (NAN reads shipped
defaults, a junk limits axis is skipped), the
input only calls a live motor that has the
method and reads keys through a real bindings
or shipped defaults (junk press/drag/stick
reads inert), and the room skips junk or
degenerate rects and colors while freed solids
drop out of `solid_count()`/`bounds()`.
