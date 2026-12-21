# Round seventy-five (2026-12-21 11:22 EST)

Micheal: "all classes should be character facing
and not camera facing for dashs/jumps/abilities."

Follow-up verify: Wisp heal 5, bubble 10 max HP.
Follow-up: Wisp no sound effects, reproduce.

## Landed

- Generic dash travels character facing for every
  class. Camera yaw and movement stick no longer
  steer it; backpedal dash no longer travels
  backward from facing. Archer disengage still
  reverses character facing, Zephyr grapple and
  Skyhook already read facing.
- Heroic leap and Vulcan rocket jump travel
  character facing. The round seventy-four
  backpedal reproduction is superseded: stick
  pulled back, facing forward, jump travels
  forward.
- Merlin and Hyperion blink travel character
  facing, not camera forward.
- Blink Strike relic cone and behind-the-rival
  landing read character facing, not camera.
- Hyperion starfall passive cone reads character
  facing, not camera.
- Audit left standing, named: movement itself
  stays camera-relative stick input, companion
  shoulder offsets stay camera-relative visuals,
  and basic weapon aim (projectile snap, Merlin
  and Vesta beam snap) still reads camera
  forward. Those are movement and attacks, not
  dashes, jumps or abilities. Radial abilities
  (frost nova, hearth flash, fan, flash of
  light, big bomb drop, trap) have no direction
  to read.
- Wisp verify caught flat numbers: heal was a
  flat 5 and bubble a flat 10 capped at flat 10,
  not percent of max HP. Now heal 5% max HP,
  bubble 10% max HP capped at 10% max HP, no
  overheal, CD 10, always mends, player and
  rival Wisp alike. Card and README text match.

## Proof

- Wisp silence reproduced: `_beep` short-circuited
  to the sound bank whenever `_sound` existed,
  substituting generic hit/pickup/level for every
  companion voice, so the synthesized chime notes
  never played. `_beep` always synthesizes its
  note now, amplitude raised for phone speakers.
  Pip chirps/growls and Orby beep-boops ride the
  same fix.
- Pin `tests/test_overnight_round75_1219.gd` 10/10,
  red-first: dash, leap, both blinks, Blink
  Strike and starfall cone failed against a
  camera pointing opposite the character (Archer
  reverse dash was the positive control); Wisp
  at 200 max HP healed 105 and shielded 10
  before the percent fix.
- Neighbors: round74, round65, class dash and
  round39 blink checks green; atlas leap-distance
  pin has two pre-existing stale reds (expects
  1.5x leap speed, constant is 1.35 since round
  thirty-seven), untouched.
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
- INDEX rebuilt and triplicated, 1,507 files,
  identical md5 across INDEX.json, docs/INDEX.json
  and index.json.

Phone verdicts owed: dash and jump direction
while backpedaling and strafing, blink direction
with camera swung off facing, Wisp mend size on
a high-HP class, Wisp chime audible on phone.
