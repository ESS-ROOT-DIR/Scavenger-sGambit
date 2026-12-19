# Music Loop Toolkit

Looped scene music with one owner. Menu tracks used to
play once and leave silence: the MP3 imports ship
`loop=false` and title/hub/matches never restarted them.

Install: one preload line in the caller.

```gdscript
const MusicLoop := preload("res://addons/music_loop/music_loop.gd")
```

Use: `MusicLoop.make(parent, path)` builds an
AudioStreamPlayer on the Music bus, duplicates the
stream before flipping loop on (the cached import is
shared; mutating it would leak looping into rain and
every other consumer), and plays. Pass
`autostart=false` when the caller owns the start tick
(match reveal), then `player.play()`.
`MusicLoop.set_track(player, path)` swaps tracks on a
live player (act track to Endless track); a missing
file returns false and leaves the old stream playing.

Rain and thunder are not music: they live on the SFX
bus in farm.gd with their own overlap machine, and the
bus carries the settings volume (no baked-in copy).

Remove the preload and the call sites to uninstall;
scenes go back to one-shot silence. No autoload, no
reach into game state.

Pin: `tests/test_diagnostic_p2.gd`.
