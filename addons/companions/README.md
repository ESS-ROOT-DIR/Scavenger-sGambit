# companions

A damage floater, a guard pet, and a mend sprite, each
with its own talk script and synthesized voice. Big
reactions only, no routine chatter. The caller owns
bodies, combat, and audio playback.

- `valid_kind`, `cards`, `line(kind, event, seed)` and
  `chirp(kind, event)` serve the choice cards, speech
  bubbles, and note patterns; `deals_damage` and
  `rival_companion_kind` answer the combat questions.
- `follow_offset(kind, t, right, back, recoil)` places
  each companion around its owner; `pet_step` walks the
  ground pet over terrain with catch-up and far snap;
  `blink_amount(t)` drives the floater eye.
- `expression(kind, event)` answers the floater
  expression row (lid/pupil/iris/bubble) as a
  copy; unknown events and non-expressive
  kinds answer neutral. Shoot/kill lines and
  chirps ride the same event names.
- Kinds, cards, scripts, chirps, expressions,
  and every tuning
  number are caller vars with shipped defaults.

Install: copy the folder, one preload line.
Tested by `tests/test_companions.gd`.

Round 113: kinds, events and table keys normalize
(padded/StringName match clean), junk script/chirp/
expression rows read defaults, NaN/INF/huge tuning,
time and positions cap finite.

Round 145: companions junk values are inert
(Variant entry points and caller vars,
bool/string is not time/difficulty/seed/
nemesis, padded expression keys hit,
Vector2/int spots and chirp notes land).

Round 184: companions junk second pass is
inert (string/container times/difficulty/
seed land, wrapped kinds/tables/rows land,
vector/chirp shapes land, junk inert).
