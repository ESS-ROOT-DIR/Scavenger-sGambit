# Round seventy

Baseline 466d218. Micheal 2026-12-21 09:59-10:15 EST.
No push, no pipe; parent pipes and reports hash.

## Pip dragged and toppling (09:59)

Mechanisms, both reproduced from code: Pip's root rode
the player's Y plus 0.24 while his leg bottoms sit 0.29
under root, so feet started 5cm buried on flat ground
and worse on any slope, since terrain at Pip's own xz
was never sampled. Toppling was `_tick_orby` calling
`look_at` on every companion toward foes 1m over Pip's
head, pitching and rolling him.

Fix: `Companions.pet_step` ground-follow. Feet on
terrain at Pip's own xz (two-pass sample), chase speed
4.5 to 9.0 by distance, snap beside owner past 12m
instead of dragging across the map, trot bob and
diagonal leg swing ride distance traveled, tail wag,
upright yaw-only rotation facing travel. `look_at` is
Orby-only now; Wisp also stays upright circling.
Eyes sequence round70_pip_0/1/2 plus enlarged crops:
upright, legs and feet on dirt, chirping beside owner.
Probe numbers: feet 0.02-0.03 over ground (bob) at
each shot, rotation x/z exactly 0.

## Vulcan bombs (10:04, 10:09)

Both bombs fuse 3s: ability bomb joins death bomb on
`BIG_BOMB_FUSE`. Weapon cost +1 iron +2 hide on both
bomb tiers (interpretation named): Iron Bomb 3 iron +
1 herb + 2 hide, Mithril Rocket 1 mithril + 3 iron +
2 hide.

Ability bomb zero damage reproduced live: brain-on
rival chases Vulcan out of the 6m radius during the
fuse, bomb explodes empty, dealt exactly 0.0. Pinned
rival at 2m took 13.3 (45 raw x Atlas blast_frac 0.3),
so the damage path itself was sound. Fix shaping for
his verdict: proximity trigger. After 0.8s arm, a foe
crossing 3m of the bomb detonates it; 3s fuse stays
the max wait. Same probe after fix: dealt 13.3 while
running away. Death bomb shares the trigger.

## Rival companions (10:13)

Nightmare rivals each get a random companion, nemesis
always a random companion at any difficulty, seeded
per run so kinds hold across acts. Same trio, same
numbers: Orby 9 pierce every 0.8s, Pip stuns attacker
2s ICD 10, Wisp mends under 70% heal 5 bubble 10
CD 20. Pip ground-follows rival owners too. Autos law
rides `_foe_candidates`: neutral owners never start on
the player unprovoked. Stealthed or dead owners hide
and hold. Probe Nightmare: 9 rivals, 9 companions,
kinds mixed sprite/pet that seed.

## Nemesis relics audit and ladder (10:13, 10:14)

Audit of setup as found: `_fresh_rival_relics` sizes to
roster, Act 1 clean for everyone. Between acts every
rival drafts one synergy-weighted relic from the same
pool, cap 5, seeded; stats fold in
`_apply_rival_relics`, procs tick at player parity.
Rival relics are plain ids, no affix or rarity rolls.
Nemesis arena reuses a roster slot (mirror repurposes
the worst-enemy archetype slot), so the nemesis carried
that slot's drafts, typically 3 by arena time, drafted
for the slot's original archetype synergy, not the
mirror's. No nemesis bonus existed. Named risk: stale
roster check wipes `_rival_relics` fresh if body
archetypes stop matching roster, which a mirror body
can cause on a later build.

Ladder landed: Normal 1, Hard 2, Hell 3, Nightmare 4,
Endless 5. Arena setup tops the nemesis slot up to the
ladder with synergy-weighted drafts (mirror archetype
when mirrored) before arena scaling, so relic HP and
damage ride under the nemesis multipliers. It never
removes drafted relics above the ladder.

## Merlin blink (10:15)

Blink CD 5 base (was 1.0 in the class dash table),
L7 passive_dash_cd -20% cuts it to 4.0, player and
rival Merlin; rival blink plan cooldown aligned 5.0.

## Relic minimap and Merlin stacks (10:17)

Center relic minimap icon is a pulsing purple faceted
diamond with gold trim and bright core, replacing the
gold dot. Eyes enlarged crop
round70_minimap_relic_big.png: reads clear against red
rival dots and teal landmarks. Merlin beam stack pay
10% to 15% per stack past the first, shaping: five
stacks x1.6 instead of x1.4, first weapon included.

Vesta dash bubble flash CD +5 base (10:19 EST):
healer dash 10 to 15s, rival hearth plan aligned,
L7 -20% still cuts on top.

## Proof

Pin tests/test_overnight_round70_1219.gd 24/24
red-first. Neighbors: round65 45/45, round66 21/21,
player autos 11/11 after updating one stale
expectation (Orby period 1.0 to Micheal's 0.8 law
from round 65). Round63 pin red is the pre-existing
rocket text failure named in round 66, untouched.
Suite and INDEX below after final run.

Phone verdicts owed: Pip trot feel on slopes, bomb
proximity trigger feel, rival companions on
Nightmare and nemesis, nemesis relic ladder feel,
Merlin blink pace.
