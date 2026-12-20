# Gaps round fifty

Micheal 2026-12-20 09:48/09:49 EST.

- Fish Dinner requires fish + 2 grasses (farm_herbs),
  ready-light and refusal name it, grasses spent.
- Fishing Meal adds 2 fungi (shadow_cap) to fish,
  berry, swift mint, 1 ember. Neighbor round40
  exact-stock pin moved with the law.
- Farm logoff position stale mechanism: pause/focus
  notification saved meta without saving spawn first,
  and spawn otherwise saved only on the minute tick
  or clean exit. Now spawn saves before meta on
  pause, every 2s when moved, and on exit. Pin
  reproduced stale (0,8) then exact (5.25,-7.5).
- HUD bars half both dimensions: water 210x11,
  hoe 210x9, reel 210x10. Painted medallion icons
  left of each bar: watering can, new hoe icon
  (generated matching medallion style, eyes on),
  rod. Water/hoe center top, reel center top.
- Cast bar stays 600x64, wrapped gold outer and
  blue inner border.
- Perfect ember coin ding silent mechanism: farm
  sound bank was created empty and never loaded,
  so every farm SFX was silent. Bank now loads
  placeholders then data/sfx like main. Ember paid
  and tallied in bag already; ding now plays.
- Eyes: docs/shots/round50_hud.png inspected,
  medallions left, half bars center top, cast
  gold-blue wrap. Hoe icon black corners masked.
- Pin tests/test_overnight_round50_1219.gd 14/14
  red first. Suite 561 PASS exact, boot clean.
  String-pin ratchet held at 772.
- Phone verdicts: dinner grasses, fishing fungi,
  logoff position exact, bar/icon feel, cast
  border, coin ding audible.
