# Round twenty-nine: Micheal awake feedback

Baseline pushed head 28557ed, suite 561 exact.
Micheal phone-verified all six items in one batch.
Pin first: tests/test_overnight_round29_1219.gd red
16 FAIL with 12 controls green, green 28/28 after.

## Fixed

1. Farm rows greyed when gated or short.
   `_ready_light` in game/farm.gd left unready rows
   Color.WHITE, same bright read as neutral buttons.
   Now READY_GREY Color(0.45, 0.45, 0.48): green
   exactly when buyable or craftable with materials
   in hand, grey when act-gated, beat-Normal gated,
   short of currency or ingredients, or stock full.
   Greyed rows stay tappable and explain the gate or
   the missing materials, existing pattern kept.
   Three predicates completed: brew, meal craft, and
   recipe craft no longer light when the consumable
   bag is full at the 999 cap and the tap would
   refuse. Old white assertions in round5 and
   round17 pins moved to grey with the ruling.
   Eyes: docs/shots/round29_farm_grey.png, herb row
   lit green at 60 gold, every other seed, locked,
   and bait row grey.

2. Hoe body turned 90 degrees, hands on the handle.
   addons/hoe_tend_anim: rig yawed -90 degrees, left
   side to the plot, lean rides local z so the torso
   still leans toward the soil, head turns back to
   track the blade. Two-bone IK puts each hand node
   on a real grip point on the handle: right hand at
   the far end (hoe-local y 0.12), left hand low down
   the handle toward the ground (y -0.82), stretched
   and less bent than the far arm, pinned by elbow
   angle. Farm grip wraps moved to the same heights.
   Cycle rhythm, blade geometry, dirt unchanged.
   Eyes: docs/shots/round29_hoe.png, lift, bite,
   drag, recover montage at 1280x720; body side-on,
   both hands on the handle in drag and recover,
   low arm stretched down the handle.

3. Driveway touches the road border.
   addons/farm_paths: driveway route started at the
   paved road centerline, dirt ribbon overlapping
   half the road width into the highway. It now
   starts at road_z minus half the road width, just
   touching the border. Farm paths pin updated from
   centerline distance to border distance.
   Eyes: docs/shots/round29_driveway.png, dirt ends
   at the white edge line, no dirt in the asphalt.

4. Everything else looking great. Noted, untouched.

5. Home homestead buttons similar style, sizes
   swapped, edit icon by the portrait.
   Farm button 52 to 48, Your Scavenger 48 to 52.
   Your Scavenger now built by the panel toolkit
   styled_button twin, same moss, bark, cream family
   as Farm, both full width, same font. Small round
   pencil button (44x44) next to the face portrait
   in the profile card, current or default face,
   opens the vessel creator.
   Eyes: docs/shots/round29_home.png.

6. Play shard shop and difficulty gone, Acts
   classes gone. Mechanism: round twenty-eight
   matches.gd calls meta.effective_shards(), a method
   added the same round. A stale meta.gd on the
   phone (partial pull or editor cache) script-errors
   mid-build: _show_menu dies after Acts and Endless,
   before shard shop and difficulty; _show_classes
   dies at the shard tally, before the class grid.
   Exactly the reported amputation points. The VM
   tree at 28557ed is consistent and renders both
   screens whole. Fix landed anyway so it can never
   amputate again: _shards() in matches.gd and
   main.gd falls back to the raw count when the
   method is missing; weekly wipe still applies at
   apply_weekly_season and at spend. Pinned with a
   stale-meta stub. Parent still owes the phone
   check: confirm phone HEAD and file state, full
   pull, restart the editor or app so no stale
   script cache survives.
   Eyes: docs/shots/round29_play.png (Acts, Endless,
   Shard Shop, difficulty slider),
   docs/shots/round29_acts.png (all nine classes).

## Neighbor pins moved with rulings

- test_farm_paths_1219: driveway border distance.
- test_hoe_tend_anim_1219: turned rig, lean axis.
- test_hub_profile: button list gains the portrait
  pencil, Farm 48, Your Scavenger 52, secondary
  rows 48 (pin said 42, stale before this round).
- test_farm_status_panel_1219: home button height
  threshold 34 to 48; the button is 44 by the fat
  target law, pin threshold was stale.
- test_overnight_round17_1219: summary line now in
  gate format; it passed 18/18 but printed no
  countable summary.

## Named, not guessed

- Ad reward rows on the farm still white when they
  pay but ads are unwired; grey-or-cream there is
  Micheal's call, every ad row would sit grey until
  Remove Ads or the SDK lands.
- Seed-in-hand grid and mailbox rows stay cream
  neutral; they are not buy or craft rows.
- Match Store, shard shop, and hub quest rows use
  disabled plus lock icon, not grey modulate; farm
  law landed where Micheal pointed. Extending grey
  to those surfaces is its own slice.
- Hoe grip heights and side offset are shaping;
  his eyes on the phone decide the final stance.

## Phone verdicts owed

Farm shop and craft rows grey versus lit at a
glance, greyed tap explanations. Hoe stance in
motion: body turned, hands on handle, low arm
stretched, no arm pops at cycle wrap. Driveway
border at ground level. Home panel button sizes
and portrait pencil tap. Play screen shard shop
and difficulty present after a clean pull and
restart, Acts classes present.
