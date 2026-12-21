# Round seventy-three (2026-12-21 10:37-10:47 EST)

Micheal: "his auto firecracker that's always on, has no CD
and shouldn't block my shots. did we make his cracker auto
all at level 10? when auto all at ten, same 5 sec CD. both
vulcans timer bombs at 3 seconds." Then: crackers no AoE,
cracker 30 bomb 20 rocket 35, auto cracker wasn't targeting
before push, act start CDs reset DoTs/HoTs removed HP full
swinging stops clean all actors, Wisp no overheal shield
cap 10 CD 10 no 70 trigger always, Vulcan kit no crit base
damage blast resistance only.

## Audit answers

- Yes, Auto-Cracker auto-all existed at L10, player side
  only, every 3s. Rival Vulcan had none. That missing
  always-on below L10 was the targeting report: direct
  volley targeted fine headless, but below L10 nothing
  fired at all.
- Player timer bombs already fused 3s (ability + death).
  Rival ability big bomb still fused 5s, stale parity
  comment included. Fixed to 3s, both Vulcans.
- Crackers already no AoE (splash_radius 0), pinned.

## Landed

- Auto cracker always on, both Vulcans: below L10 nearest
  enemy only, L10 auto-all, interval 5s
  (`AUTO_CRACKER_CD`), own seam, never writes the manual
  swing cooldown so it cannot block shots. Manual swing
  CD 5s and bomb attack CDs 3s unchanged (round 72).
  Neutral/friendly spared player side; rival side rides
  foe candidates.
- Damage: firecracker 30, Iron Bomb 20, Mithril Rocket
  35. Named trade: 30 no longer one-shots Nightmare rats
  (48 HP) the way 48 did; his number stands. The L2
  detail text no longer claims the one-shot.
- Act start clean, all actors, in `_clear_act_transients`
  at the transition boundary: player dash/trap/jump-tech
  and companion cooldown metas reset, meat HoT removed,
  StatusEffects DoTs cleared (already), HP full player +
  alive rivals/creatures, overheal cleared, swinging
  stops clean (`Attacker.reset_swing`: wait, secondary
  wait, attacking window, pending hits, next-swing flags
  and resolve), rival kit/auto-cracker/knockback CDs reset.
- Wisp: always mends, no 70% trigger, CD 10, heal 5 with
  no overheal, shield topped to cap 10 (existing larger
  shield untouched), player and rival parity, card text
  updated. `SPRITE_THRESHOLD` deleted.
- Vulcan kit: crit chance 0 player and rival
  (CritTable), kit damage passives removed so weapon
  damage is base 30/20/35, replaced with blast
  resistance +25% at L2 and +25% at L8 shaping
  (summed 0.5, blast taken halved at L8+), folded into
  blast_frac player and rival at every armor site.
  Relic/gear damage and crit sources untouched, kit only.

## Proof

- Pin `tests/test_overnight_round73_1219.gd` 18/18,
  red-first (3 fails: auto interval, rival fuse, text;
  positive controls green). Live behavior in pin:
  targeting enemy, nearest-only below L10, auto-all L10,
  neutral spared, act-start reset, Wisp cap/no-overheal.
- Neighbors: round72 6/6, round70 24/24, round65 45/45,
  passive table 17/17 (stale "100 fire" expectation
  updated to current death-fuse text; round63 pin text
  expectations updated to 5s/death-bomb wording).
- Suite 561/561 exact, boot clean, controls 1 green +
  6 red. Two flakes named and rerun green: bow aim,
  rival facing.
- INDEX 1,503 files, triplicated md5
  `d405830dbbebab2ea1b258bfb39f01d5`. Manifest row added
  at 18.

Phone verdicts owed: auto cracker feel below L10 and at
L10, damage numbers 30/20/35, act-start clean feel,
Wisp always-mend, Vulcan no-crit/blast-resist feel.
