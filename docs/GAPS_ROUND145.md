# Round one hundred forty-five: Wisp mend stacks, and says so

Micheal 2026-12-23 07:41 EST: after the
Wisp/Orby beam fix, not sure he is getting
the Wisp heal or stacking bubble.

Audit firsthand, heal landed all along:
5% max HP every 10s, no overheal, CD gate
honest, act start clears the pool and the
timer, HUD bubble overlay and +N read the
pool total. Two real defects hid it:

- The bubble never stacked. Both mend paths
  called top_up_bubble at the 20% cap, so
  the first mend granted the whole cap at
  once (28 on Atlas) and SPRITE_BUBBLE_FRAC
  10% was dead code. Nothing ever visibly
  stacked, and after a soak one mend silently
  refilled everything. Now each mend grants
  one 10% stack toward the 20% cap in the
  Wisp's own pool, player and rival alike
  (grant_bubble_capped). Rival mend extracted
  to _rival_sprite_mend, same numbers.
- Stealth held the mend. _tick_player_autos
  returned early stealthed, so a veiled
  Lilith got no heal and no bubble for the
  whole veil; rival sprite owners had the
  same gate. Mend is not fire: damage autos
  still hold stealthed, the Wisp still
  mends, node hidden rival side.
  Interpretation named; his call if a veil
  should starve the mend too.

Feedback: number-only popups at the mend,
green for health back, pale cyan for bubble
stacked, nothing when nothing gained. No
words, no icons, XP popup precedent. Ring
and chime unchanged.

Proof: pin test_overnight_round145_1219
14/14 through the truth gate, red-first
5 FAIL (first mend 28 not 14, no popup,
refill to cap in one mend, act-start mend
full cap; stealth check wedged on a pin bug
fixed same round). Neighbors round65 45/45,
round75 10/10, round81 14/14, round143 7/7.

Phone verdict owed: Wisp out, watch the
green and cyan numbers every 10s, bubble
+N on the frame stepping 10% then 20%,
mend landing through a Lilith veil.
