# Gaps round forty-three

Micheal 2026-12-20 07:59 EST: "Nemesis was original
skin, not the one the player is using. I FUCKING BEAT
ACT FOUR AND THE NEMESIS!"

## Nemesis mirror skin

- Mechanism: the face-nemesis dispatch handed
  `become_mirror` the meta vessel copy and tagged the
  rig with the archetype preset; the identity vessel
  was computed and then ignored. A stale or guest meta
  copy reads as the original skin.
- Fix: `_nemesis_identity` sources the live player
  vessel (`_player.vessel_data`, the skin the player
  is using), dispatch passes `identity["vessel"]`,
  and `become_mirror` tags the rig "vessel", stores
  `mirror_vessel`, clears flash meshes. Worst-enemy
  archetype kit unchanged.
- Pin `tests/test_overnight_round43_1219.gd` 7/7,
  red first on the stale source. Custom vessel skin
  tone, hair style/color, outfit primary/secondary/
  trim all land on the nemesis body, one rig, Mirror
  name and phantom archetype kept.
- Eyes: `docs/shots/round43_nemesis_mirror.png`,
  player farm body and nemesis mirror twins, same
  blue outfit, red braid, dark skin.
- Neighbors green: vessel 21/21, apex mirror gating
  23/23, round42 29/29.
- Phone verdict owed: nemesis wears your current
  character next Act Four clear.

## Nemesis stage audit (08:01 EST)

- Mirror now player skin/face/hair under worst-enemy
  archetype outfit (mantle_data), not farm clothes.
- Nemesis stage spawn plan is wolves pack 3-5 only:
  no stag, boar, bats, rabbits, beasts, rats. Wolf
  anchor 16-22m from center so the pack is seen.
- Arena hides/disables every non-nemesis rival body,
  ally excepted: one nemesis.
- Stag guaranteed Act 3 and Act 4, boar exactly
  four Act 4, none Act 3. Pinned.
- Neighbor apex mirror pin moved with wolves-only law.

## Class card relics (08:01 EST)

- Class card lists every earned relic for the class
  (relics_for_class), count header, kept marked,
  each row a fat button. Tap opens detail: title,
  synergy, description, affix, Close, same read as bag.
- Eyes: docs/shots/round43_class_relics.png, Atlas
  Relics 3 rows readable. Nemesis shot shows player
  blue farm body, mirror red archetype outfit same
  skin/hair, wolf pack behind.
