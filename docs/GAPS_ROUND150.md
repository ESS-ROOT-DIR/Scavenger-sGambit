# Round 150: Merlin Blink, Wisp Shield, Shield Armor, Ascension

Baseline `1c8704a` (round 149). Micheal 2026-12-23
12:49 EST: "Merlin Blink was meant to remove CC as
well, if you don't mind. I don't see the Wisp shield
either. I want to add a function to all shields and
bubbles, flat for all across the board, all sources
and skills. While having a shield, armor is increased
by 5." Clarifications: every source named (Bulwark,
relics, Wisp, Merlin latent, Vesta dash bubble,
Hyperion flash bubble, Crimson Aegis), and Ascension
is a different thing: completely invulnerable while
active, clears all debuffs, CC, DoTs, bleeds. He had
killed Vesta while her Ascension bubble was on.

## Merlin Blink CC break

Blink already cleansed CC and DoTs on arrival, but
the dash button returned early while stunned, so a
stunned Merlin could never press it. Same hole
rival-side: the rival tick gated all kit dispatch
while stunned, and Koda's offensive plan only blinks
inside 5m anyway.

Player: `_merlin_blink_ready()` is mage, dash level
unlocked, dash cooldown ready. Stun gates dash only
when blink is not ready. Cooldown, below-level, and
Hyperion blink stay gated; no broadening. Rival:
tick dispatch may run stunned for mage with dash
slot ready, and fire forces the blink plan whatever
the distance band says; slot on cooldown refuses
frost and combo steps. Arrival cleanse, phase,
travel, and structure rules unchanged.

## Wisp shield root

Round 147 fixed contrast. The deeper root was
ordering: the familiar only spawned when the
orbitals array was empty. Blades orbiting first
(Endless companion revive, blade relic already up)
meant no familiar ever spawned, slot zero stayed a
blade, and the mend tick returned on the name check.
No bubble ever landed. A queued-for-deletion old
familiar also owned the name for a frame, so Godot
uniquified the new Wisp into `@Node3D` and every
name read missed her.

Fix: the familiar owns slot zero always. Wrong-kind
familiar from a previous pick is replaced, queued
names are renamed out of the way, and the mend tick
searches the orbitals for the familiar and mends
even if the body node is missing. The shield
overlay now covers the full HP bar height instead
of the inset, hard blue block growing left, numbers
on top. Eyes: `docs/shots/round150_wisp_overlay.png`
at 10%, 20%, 90% HP, 60% HP, enlarged.

## Shield armor +5

`Health.effective_armor()` is armor plus exactly 5
while `bubble_total() > 0`. Every pool counts:
Bulwark, Merlin latent, relic static, Wisp, Vesta
hearth, Hyperion flash, Crimson Aegis decaying,
proc bubbles. Overheal counts too, named choice: it
folds into the same visible shield overlay, so
visible shield means the bonus. Pools never stack
the bonus. The seam is `take_hit`, read before soak
so the breaking hit benefits and the next hit does
not. Armor penetration eats the bonus like armor.
Minimum poke stays 1. Blast keeps its percent
pipeline and subtracts only the shield bonus flat
after it, penetration first. Skills gear line shows
live effective armor in parentheses.

## Ascension complete invulnerability

Root of the Sable kill: `_tick_creatures` set every
rival `invulnerable = false` every frame,
unconditionally. Ascension set it true, the next
creature tick cleared it, and she died inside her
gold bubble. Player side, the per-frame invulnerable
recompute read dash, Luigi float, and blink phase,
never ascension itself. Ascension also could not be
pressed while stunned, either side.

Fix: rival invulnerability preserves ascension and
blink phase deadlines; phase expiry respects
ascension; player recompute includes ascension.
Ascension is pressable through stun when unlocked
and off cooldown, player and Sable, and the jump
cancel works ascended. Body meta `ascent_until` is
the one stamp both sides. While ascended, slow,
stacking slow, stun, and DoT application refuse at
their central seams, shadow step's direct stun
included, and `take_hit` returns before soak, so
direct hits, bombs, autos, procs, zones, reflect,
creatures, rivals, nemesis, and fall damage cannot
reduce HP or shield or kill her. This is distinct
from ordinary shield +5 armor: ascension takes no
damage at all.

## Proof

Red first: 12 PASS / 15 FAIL. Green:
`tests/test_overnight_round150_1219.gd` 27/27 truth
gate, manifest row added; shot row added. Neighbors:
round 147 pin 19/19, round 145 pin 14/14, round 124
pin 10/10, round 123 pin 15/15, bubble overlay
12/12, hud toolkit 15/15. Round 124 and 147
fixtures made hermetic where the new law and fresh
save state changed their setup; check counts
unchanged. Full suite 561 PASS exact, floor 561,
boot clean, controls 1 green + 6 red. INDEX 1,728
files, three copies md5-identical.

## Phone verdict owed

Merlin blink through stun, root, and slow; Koda
same. Wisp blue block and +N at 10% then 20%, full
and damaged, including after Endless companion
revive with blades up. Shielded hits read 5 less
post-armor. Vesta and Sable ascension: press
through stun, nothing lands, nothing hurts, until
she lands.
