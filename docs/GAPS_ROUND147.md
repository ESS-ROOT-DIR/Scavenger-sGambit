# Round one hundred forty-seven: Wisp shield reads, leap breaks stun, nemesis stops double-stacking

Micheal 2026-12-23, after beating Nightmare Act
Four: he does not see the shield overlay on the
HP bar from Wisp; Atlas Heroic Leap jump is
meant to free him of CC on use; the Nightmare
Nemesis was nigh impossible to kill and he asks
what the nemesis bonus is.

## Wisp shield overlay

Audit firsthand: the pool was never missing.
Wisp grants into its own "wisp" bubble pool,
Health.bubble_total() sums every pool plus
overheal, main passes that total to the HUD,
and the overlay geometry was right: right edge
pinned at authored x462, width 332 times
bubble over max HP, 33.2px authored at 10% and
66.4px at 20%, +N on the label, numbers on
top. The pin proves all of that through the
real mend path at full HP and damaged.

What was broken was read. Fill was alpha 0.55
cyan over red HP, a white shield gloss over
its top, and the HP gloss drawn after the
shield, washing it again, all at 0.7 frame
scale. Enlarged before eyes
(docs/shots/round147_wisp_overlay.png is the
after; before rendered the same way) read as a
pale pill inset in the bar, not a shield
growing over HP. At phone scale in a Nightmare
fight, that is easy to miss entirely.

Fix, hud_toolkit only: HP gloss now draws
under the shield, fill is saturated cyan at
alpha 0.84 (0.94 over max), border 3px near
white, stronger cyan shadow, shield gloss
thinner and fainter. Geometry, +N, and label
order untouched; numbers stay last, on top.
After eyes: hard blue block at 10% and 20%,
full and damaged, numbers clear.

Named limit: if the phone shows no +N at all
in a fight, that is a different hunt
(companion posture or bubble soaked as fast as
it lands). This round fixes the overlay read
when the bubble is there. Phone verdict owed.

## Atlas Heroic Leap breaks CC

Round 124 landed leap sheds CC on launch, but
the jump button itself returned early while
stunned, so a stunned Atlas could never press
the break. Same hole rival side: the rival
tick gated all kit dispatch while stunned, so
Iris never reached her leap.

Fix, Atlas only:

- Player: _atlas_leap_ready() is shield class,
  level 5+, leap cooldown ready. Stun gates
  the jump button only when the leap is not
  ready. Ready leap falls through to the
  existing branch: cooldown arms, Cleanse
  sheds stun/root/slow and stacking slows,
  leap travels as before, DoTs keep ticking.
  On cooldown, below level 5, or any other
  class, stun still gates the button. Regular
  jump is not a CC break.
- Rival Iris parity: rival_tick lets a stunned
  shield rival dispatch only when level 5+ and
  the leap slot is ready. Dispatch then forces
  the leap plan whatever the offensive distance
  band says, so close foe cannot turn the break
  into a bash, and a leap slot on cooldown
  refuses instead of fallback-bashing. Combo
  steps do not escape stun. Every other kit
  stays tick-gated while stunned; direct
  dispatch cleanse semantics from round 124
  (ascension, blink) are preserved.

Pin covers stunned, rooted, and slowed player
leap with DoTs ticking, cooldown refusal,
non-Atlas refusal, below-level refusal, Iris
through the real rival tick, close-foe leap
not bash, leap-cooldown no fallback bash, and
non-Atlas rival kit gated.

## Nightmare Nemesis bonus: the exact answer

It was double-stacked. That is the whole
story, and it is why it felt nigh impossible.

The arena body is an Act Four rival first.
Rival placement and relic application already
put difficulty on the body: Nightmare enemy
HP x1.6, damage x1.4, folded with level,
auto-level, relic, armor affix, and passive
totals. NemesisAct5.scaling() is a total
table versus the unscaled roster body:
difficulty plus farm growth. Nightmare at
farm growth zero returns HP 1.6, damage 1.4.
_face_nemesis then multiplied the already
scaled body by that total again, times the
named strength multiplier 1.5 on HP.

Actual bonus versus the same Act Four
Nightmare rival, measured live in the pin
(Mara, level 10, four relics pre-topped):
HP 131.5 to 315.6, x2.4. Damage scale 1.9 to
2.66, x1.4. Versus the unscaled base the
difficulty stack alone was HP x3.84 and
damage x1.96 before relic and flat totals.

Intended bonus: strength x1.5 HP, damage x1.0
versus the Act Four body at farm growth zero,
plus the arena extras below. Farm growth in
the total table would make the arena ratio
HP 1.5 times (1.6 + 0.5 farm) over 1.6 and
damage (1.4 + 0.3 farm) over 1.4; live face
path passes farm growth zero today, so the
immediate intended Nightmare bonus is HP
x1.5, damage x1.0 over Act Four.

Fix: NemesisAct5.arena_bonus() returns that
ratio, scaling() stays the total table, and
_face_nemesis applies the bonus. No new nerf
invented; the named strength multiplier and
the farm-growth formula are preserved. The
double application of difficulty is removed.

Representative floor, Iris/Atlas level 10, no
relic or affix totals, before arena relic
top-up: base HP 140, auto HP +100, level flat
+90, soft flat bonus 125. Act Four Nightmare
HP 349. Old arena HP 837.6. Fixed arena HP
523.5. Damage scale Act Four 1.9, old arena
2.66, fixed 1.9. Player Atlas level 10 sits
at 220 HP before relics, so even the fixed
nemesis is a long kill with movement, misses,
armor, and the extras below. It should feel
like a boss, not a wall. If it still feels
wrong on the phone, the one tuning lever is
strength_mult() 1.5; that is Micheal's call,
not a silent change.

Arena extras, unchanged, on top of the bonus:

- Relics topped up to the ladder before arena
  scaling: Normal 1, Hard 2, Hell 3, Nightmare
  4, Endless 5. Never removes above ladder.
  Relic HP/damage ride under the HP bonus.
- Companion always, random of the trio, same
  numbers. Nightmare rivals already had one.
- Wolf pack 9 to 12 in the arena, difficulty
  scaling once: Nightmare HP x1.6, damage
  x1.4.
- Body scale 1.2. Level, archetype passives,
  worn armor and affixes, crit/dodge/shield
  pools carry from the run. Mirror before
  prestige wears the player farm skin, no
  class skin, worst-enemy mechanics.
- Timer 4:30 reverse. Timeout or death loses
  the arena settlement; the Act Four victory
  and difficulty unlock stay banked. Nemesis
  never respawns; only the Nightmare nemesis
  kill prestiges. Befriended friend at 500+
  friendship can ally; bystanders stay hidden
  and inert.

## Proof

- Red first: pin 14 PASS / 5 FAIL on the
  three mechanisms (overlay contrast/order,
  player stunned leap, Iris stunned leap,
  missing arena bonus seam, live ratios x2.4
  HP and x1.4 damage). Fixture staging fixed
  first so the live ratio measured Nightmare,
  not a clamped Normal body.
- Green: tests/test_overnight_round147_1219.gd
  19/19 through the truth gate.
- Eyes: before and after enlarged HP bar,
  full +10%, full +20%, 90% +20%, 60% +20%.
  After at docs/shots/round147_wisp_overlay.png.
- Neighbors: bubble overlay 12/12, hud
  toolkit 15/15, round 124 cleanse 10/10,
  round 145 Wisp 14/14, rival class dispatch
  18/18, rival tick 13/13, nemesis act5 9/9,
  nemesis toolkit 15/15, nemesis wire 3/3,
  round 133 9/9, round 101 7/7 on rerun
  (first run 6/7, wolf-sight flake, no FAIL
  line; rerun clean).
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
  INDEX 1,720 files, triplicated identical.
  Not pushed here; parent pipes and reports
  the hash.

## Phone verdict owed

Pull, then: Wisp bubble shows as a hard blue
block growing left on the HP bar at 10% then
20%, +N stepping, full and damaged. Atlas
leap pressed while stunned, rooted, and
slowed breaks free and travels; leap on
cooldown does not. Iris parity if seen.
Nightmare Nemesis kill and prestige feel:
boss-long is intended, wall is not. If still
wall, strength_mult() is the lever and the
call is Micheal's.
