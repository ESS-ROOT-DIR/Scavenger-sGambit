# Gaps round fifty-two

Micheal 2026-12-20 10:08 EST: grey uncraftable
cooking row tap shows a pop-up with the recipe,
just the recipe, click anywhere else closes.
Hoeing elbow bending wrong way. 10:09: arms
stuck hoeing after walking away, same weird
fishing arms. 10:12: guy and editor in the
Google Play card perfect, remove duplicate from
bottom-right farm panel, shrink panel between
the artworks.

- Recipe popup: all six grey cooking rows (bread
  bait, glow grub, battle elixir, fish dinner,
  meal tiers, farm recipes) open a centered
  gold-trim popup, title plus ingredients only,
  no owned counts. Dim overlay click anywhere
  else closes. Lit rows still craft, positive
  control pinned. Eyes:
  docs/shots/round52_recipe_popup.png, Fishing
  Meal recipe readable over the grey grill menu.
- Hoe elbow mechanism: body turns 90 degrees, so
  body front is +side; the old right-arm IK pole
  rode +side and threw the right elbow forward
  past the handle every phase (pin measured
  +0.13..+0.22m forward). Poles now -side (behind
  the turned body), down, slight outward. Hands
  stay on grips, cycle untouched. Eyes lift /
  bite / drag: round52_hoe_*.png.
- Pose release mechanism: IK writes the full arm
  basis; hoe clear() only reset the rig, fishing
  and watering poses had no clear at all, so arm
  yaw and elbow bend stuck after walking away,
  idle, or tool expiry. All three poses capture
  arm/elbow rest and restore on clear; farm
  caller clears fishing on idle/swap and watering
  on swap/expiry. Fishing and watering elbow
  poles audited: already back and outward, no
  change. Eyes: round52_walkaway.png, arms down.
- Hub: HomesteadPortraitRow (face, pencil, Your
  Scavenger) deleted from the farm panel; guy and
  editor stay in the Google Play profile card.
  Farm panel 372 to 332 wide, portrait row gone,
  fits right of the logo under the greenhouse.
  Eyes: round52_hub.png. Neighbor pins moved
  with the law: round32 portrait checks now read
  the profile card, round38 viewport check drops
  the deleted homestead viewport.
- Pin tests/test_overnight_round52_1219.gd 41/41,
  red first (6 FAIL: right elbow forward five
  phases, popup missing). Neighbors green: hoe
  tend 14/14, round48 14/14, round51 20/20,
  round32 13/13. Suite 561 PASS exact, floor
  561, boot clean, controls 1 green + 6 red.
- INDEX triplicated md5-identical
  6209fa871743033faa0ca8408991f7ad, 1419 files.
  Manifest rows added, uid/import pairs present.
- Phone verdicts: popup tap and dismiss feel,
  hoe elbow in motion, arms free after hoeing /
  fishing / watering, hub panel fit.
