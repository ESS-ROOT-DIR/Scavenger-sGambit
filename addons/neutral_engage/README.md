# neutral_engage

Disposition policy for who hunts the player. Pure
decision; the caller owns bodies, rolls, and clocks.

- `NeutralEngageToolkit.hunts_player(disposition, roll,
  provoked_until_at, now, engage_chance = 0.5)`:
  enemy/aggressive always engage; neutral engages when
  its once-per-encounter roll lands under the chance,
  or at full while provoked; friendly and unknown
  never engage.
- `provoked_until(now, linger = 10.0)`: stamp on any
  player hit attempt on a neutral; defense holds
  until that clock time regardless of the roll.
- Junk rolls never engage unprovoked; junk chance
  falls back to the default; chance clamps 0..1.

Install: copy the folder, one preload line.
Tested by `tests/test_neutral_engage.gd`.

Junk is inert, never a hunt: dispositions normalize
(case/whitespace), rolls outside 0..1 never engage
unprovoked, linger caps at a day and never
overflows the stamp to INF, junk chance reads
shipped. Friendly and unknown never engage.

Round 140: neutral engage junk values are inert
(Variant entry points, bool/string is not a
roll, chance, or clock, junk stamp is NAN).

Round 179: neutral engage junk second pass is
inert (string/container roll, chance, clocks,
and stamp land, wrapped dispositions land,
bool is not a number, friendly never hunts).
