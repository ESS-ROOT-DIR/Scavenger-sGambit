# Round 132: mail dim stack, dynamic daylight, live plots

Micheal 2026-12-22 17:46 EST: "deleting a mail item
darkens the screen, each time one is deleted. gets
real dark. ah, I know why... daylight is updated
while I'm on the farm, light isn't moving
dynamically. also, plots don't appear until I leave
and come back. weird, the more I move the character,
the faster it got brighter, so my initial thoughts
might be flawed."

His first thought was half right and the movement
clue named the rest. Three mechanisms:

- Mail dim stack: deleting rebuilt the mail panel
  and its 0.25 black click-off overlay in the same
  frame. The old overlay was only queue_freed, so
  Godot auto-renamed the new sibling and find_child
  by name never saw it again. Every delete stacked
  another black sheet; every movement tap clicked
  one sheet off, so moving made it brighter. Same
  family as the round 104 shop overlay. Fix: every
  farm dim overlay (mail panel, mail popup, recipe
  popup, craft/shop/bag) carries a tag meta, and
  clearing sweeps every tagged layer out of the
  tree at once, renamed or not. One dim layer per
  tag, ever.
- Daylight: phase updated on the minute tick and
  sky/sun snapped between four phase looks; sun
  pitch was set once at farm entry and never moved.
  Fix: FarmWeather.daylight_at blends the old
  night/dawn/day/dusk keyframes smoothstep across
  the game hour (sky, sun energy, ambient), weather
  modifiers unchanged, and the sun arcs pitch and
  yaw across the day (noon keeps the old -30 yaw).
  Farm applies it every frame from the live game
  hour; phase mechanics still read phase_of.
  Night stays properly dark (ambient 0.12).
- Plots: the field was built once at entry from
  the owned count then, and the buy text even said
  re-enter to see the new bed. Fix:
  _sync_plot_field grows every per-plot array to
  the owned positions and builds a newly visible
  field's fence; _refresh_crops syncs first, and
  the buy handler refreshes crops and says the new
  bed is in the field. Bought bed stands and
  interacts in the same visit.

Eyes: docs/shots/round132_dawn.png,
round132_noon.png, round132_dusk.png, same stand.
Dawn and dusk read warm and dim with long shadows
opposite ways, noon bright. Rain in frame, weather
reset by the live clock before the freeze;
cosmetic only.

Pin tests/test_overnight_round132_1219.gd 9/9,
red-first 6 FAIL (dim layers 2 after deletes and
still 2 after clear, sun frozen, dusk equal to
noon, night ambient day-bright, new plot absent).
Neighbors: night rain lightning 6/6 (day check
moved to the live sky hour, same count), round 62
mail/plots 18/18, start plots 24/24, weather
visual truth green.

Phone verdict owed: delete several mail and watch
the screen hold one dim; stand on the farm through
dawn or dusk and watch light travel; buy a plot
and plant it without leaving.

Proof: suite 561/561 exact, boot clean, truth-gate
controls 1 green + 6 red. INDEX 1,678 files,
triplicated md5-identical 5ede5e92. Manifest rows
added for pin and shot tool.
