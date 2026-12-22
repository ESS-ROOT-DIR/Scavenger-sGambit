# Round one hundred eight: relic JSON, hearts home, final gifts

Baseline da0bc97. Micheal 2026-12-22: classes card relic
click showed JSON. Claude audit lane: gift field, PC,
hearts, neutral raid, daily gems, favors, pre AAB.
Radio and Victrola final gifts prepared same round.

## Relic detail

- Mechanism: hub appended the raw affix dictionary.
- Fix: GearAffixes.label, plain words. Eyes:
  docs/shots/round108_relic_detail.png reads
  "Affix: Legendary Stormheart (+12% damage, +20%
  projectile speed)". No braces, no keys.

## Hearts and weekly favor

- Crime: Endless heart gifts dropped and meta could
  spend them, but no live UI called mail_gift or
  choose_weekly_friend after mailbox went mail-only.
- Home: hub Rivals cards. Gift buttons +1/+2/+3 with
  stock, disabled at zero stock, nemesis, or max hearts.
  Weekly friend pick locks the week; nemesis refuses;
  stale week tag hidden. Header shows gift stock.
- Eyes caught actions buried under twenty stat rows;
  actions now sit above the table.
  docs/shots/round108_rivals.png.

## Share, trade, raid ready state

- RivalFarms.interact_preview is the same truth without
  mutating stock. Buttons disable grey with the exact
  reason: already today, need 100 gold, nothing stocked.
  Lit exactly when the tap pays.

## Gift field, radio, Victrola

- Gift field had no unlock source and plot positions
  clamped at eight, so plots nine to fifteen could
  never render. Both fixed.
- Legendary order now ends sprinkler, gift field,
  farm radio, Victrola. Radio and Victrola ownership
  persists in meta and clears on New Game like other
  friend gifts. Playback wiring waits for their assets;
  no fake player shipped.
- Shaping interpretation, Micheal feel call: gift
  field trigger is the weekly-friend legendary after
  sprinkler.

## PC shelf

- Owning the first cartridge collapsed the nine-game
  shelf to owned games only. Shelf stays whole.
- Named tension: docs call Home PC a legendary gift,
  live farm grants it by default since round work that
  refused a room with no interactable. Not reversed
  without Micheal word.

## Daily gems

- Audit clean: one shared cap group, three claims of
  +20 gems a day across farm, Gem Store, results.
  Per-placement cooldown separation stays intentional.

## Pins and proof

- tests/test_overnight_round108_1219.gd 14/14, red
  first on JSON, unknown gift field, plot cap.
- Neighbor pins green: rival farms 11/11, endless
  gifts 40/40 after updating two stale assertions to
  current law (Nightmare nemesis prestige gate, hearts
  on Rivals cards), PC tap 4/4, ad rewards 16/16.
- Suite 561 PASS exact, floor 561, truth-gate controls
  1 green + 6 red, boot clean. First suite run also
  caught string-pin ratchet five over from new source
  checks; converted, total back under budget. Bow aim
  check failed once at x -0.166 against 0.15 bound and
  passed on rerun; named flaky, untouched.
- INDEX rebuilt, three copies identical. Count in the
  round report.

## Phone verdicts owed

- Classes relic detail plain words.
- Rivals gift buttons, weekly pick, trade/raid grey
  reasons, actions above table feel.
- Gift field plots nine to fifteen when reached.
- PC shelf whole after owning a cartridge.
