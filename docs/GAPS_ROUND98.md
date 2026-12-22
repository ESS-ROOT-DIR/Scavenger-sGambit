# Round ninety-eight: walking forward, jump right

Baseline round ninety-seven unpushed. Micheal
2026-12-22 07:01 EST: "wasn't holding attack.
literally walking forward and would jump backwards
and now right." Round ninety-seven's attack-snap
premise is withdrawn: no attack held.

## Mechanism

Probe matrix through real main, stick forward, no
attack, camera aligned and swung, real spawn:
plain jump, rocket, leap all travel clean when
facing and wish agree. The phone state is facing
split from wish (earlier snap, farm swing, camera
swing): facing-travel abilities read the stale
facing while he walks forward. Reproduced red:
rocket drift right (0, 7.55), rocket backwards
(-7.55, 0), leap right, blink right, visual body
dot travel -0.73 when stick turned mid-rocket.

## Landed

- `travel_dir()` in player.gd: stick pushed into
  the forward half, travel reads the walking wish;
  standing, backpedal, or strafe, character facing
  buys travel (round seventy-five law preserved,
  backpedal rocket never travels backward).
  Dash, heroic leap/rocket boost, Merlin/Hyperion
  blink all read it. Artemis disengage reverse
  reads it too. Blink Strike cone stays facing
  by explicit law.
- Body aligned with travel: leap/dash press sets
  facing on travel, main holds facing through the
  arc (`_travel_locked`), aim snap cannot rotate
  the body mid-flight.
- Round ninety-one pin fixture clears stale
  leap/dash state before its strafe section, same
  count. Round ninety-seven standing-snap check
  flaked once on foe-death timing, green on rerun.

## Proof

- Pin `tests/test_overnight_round98_1219.gd` 8/8,
  red-first 6 FAIL. Probes round98_probe,
  probe2, probe3 and shot kept, manifest rows.
- Eyes: round98 Vulcan jump back/side crops viewed,
  body back to camera, visual front correct.
- Neighbors: round97 7/7, round95 10/10,
  round92 7/7, round91 9/9, round89 7/7.
- Suite and INDEX in round ninety-nine doc
  (landed same push).

Phone verdict owed: walking forward rocket/jump
travels forward, backpedal rocket still forward,
body aligned through arc.
