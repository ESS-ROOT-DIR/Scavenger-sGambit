# music_loop

Looped scene music with one owner. MP3 imports can
ship `loop=false` and leave silence after one play.

- `make(parent, path)` builds an AudioStreamPlayer on
  the default bus, duplicates the stream before
  flipping loop on (the cached import is shared;
  mutating it would leak looping into every other
  consumer), and plays. Pass `autostart=false` when
  the caller owns the start tick, then `player.play()`.
- `set_track(player, path)` swaps tracks on a live
  player; a missing file returns false and leaves the
  old stream playing.
- `ensure_bus(bus)` creates the bus sending to master
  when it does not exist yet; routing to a missing bus
  would silently stay on Master.
- Default/master bus names and meta keys are caller
  vars with shipped defaults.

Install: copy the folder, one preload line.
Tested by `tests/test_music_loop.gd`.

Junk is inert, never a script error: blank bus names
and blank meta keys read shipped defaults (no blank
bus is created), a non-audio resource loads as
missing with the old stream kept, and junk finished
meta never replays.

Round 147: music junk values are inert
(Variant entry points and caller vars,
padded/StringName bus, path and meta keys
land, junk autostart never plays, junk
looped reads shipped looped).

Round 186: music junk second pass is inert
(wrapped/keyed bus, parent, path, player,
meta keys, and master land, explicit-bool
autostart/looped only, junk inert).
