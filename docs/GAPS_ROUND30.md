# Gaps round thirty

Micheal exact 2026-12-20 03:11 EST: "how did our sexy
difficulty buttons with our nice lock icons turn into a
useless slider?" Plus 03:12 EST: "The back and seed
buttons need to be readjusted to fit bottom right corner."

## Fixed

- Difficulty slider removed entirely from the Play screen.
  Four sexy difficulty buttons restored, stacked vertically
  top right: Normal, Hard, Hell, Nightmare. Acts and
  Endless stay centered side by side, Shard Shop below.
  Difficulty buttons never on the class screen.
- Gold padlock asset (assets/icons/lock.png) on the right
  side of every locked tier, no tofu glyph. Selected tier
  lit gold with a bright border, locked tiers dimmed.
- Beat previous opens next, unchanged gate logic. Locked
  tap refuses selection and names the gate under the stack,
  for example "Hard unlocks: beat Normal."
- Selection persists through meta save, pinned by reload.
- Difficulty only on the buttons, no rival count, surprise
  law kept. Graded-down numbers untouched: Normal x0.85
  shaping, Hard 1.3/1.2, Hell 1.3/1.2, Nightmare 1.6/1.4.
  Roster, start levels, and XP unchanged.
- Dead slider code removed, not quarantined: slider UI,
  FatSlider preload in matches.gd, difficulty_slider_shot
  tool and its shot (kept in git history), manifest row.
  Fat slider toolkit itself stays, settings still use it.
- Seed, Paste seed, and Back fitted to the bottom right
  corner on the class screen: small 260x48 buttons, 16px
  corner margin, fat targets over the 44px minimum, clear
  of the class grid. Play screen Back also pulled to a
  16px corner fit, clear of the difficulty stack and
  Shard Shop.

## Proof

- Baseline untouched first: suite 561 PASS exact, floor
  561, controls 1 green + 6 red, boot clean.
- Pin first: tests/test_overnight_round30_1219.gd red
  16 FAIL with controls green (Acts, Endless, Back,
  graded numbers, class screen clean), green 26/26 after.
- Neighbors green at manifest counts: difficulty buttons
  visible 8/8 (rewritten to the restored law), matches
  layout 24/24, round 29 pin 28/28, difficulty gates
  16/16, difficulty select 11/11.
- Eyes: docs/shots/round30_play.png and
  docs/shots/round30_classes_corner.png at 1280x720,
  personally inspected. Buttons and padlocks read sexy
  top right, gate text readable after a locked tap,
  corner stack tucked bottom right with no overlap.
  Import pairs present for both shots.

## Named, not guessed

- Gate label sits under the stack only after a locked tap;
  whether it should always show the next gate is Micheal's
  call.
- Paste seed rides with Seed and Back in the corner stack;
  if he wants only Seed and Back there, say so.
- Historical docs still mention the Dec 19 slider trial;
  left as record, this doc supersedes.

## Phone verdicts owed

- Difficulty buttons sexy again at phone size, padlocks
  visible, selected tier obvious at a glance.
- Locked tap refusal and gate wording feel right.
- Seed and Back corner fit with thumb reach, no safe-area
  clipping on his phone.
- Acts and Endless flow unchanged after picking a tier.

## Additions while Micheal hunted verdicts

- Food and elixir buffs freeze while a match is paused
  (03:21 EST). Wall expiry shifts forward by the paused
  duration every frame, remaining time and chips hold
  still. Recipe buff rides the same freeze. Expired
  buffs never resurrect. Farm, hub, and closed time keep
  the plain wall clock. Pin red 5 FAIL first, controls
  green: unpaused expiry still clears, elixir wall clock
  unchanged outside pause.
- Zephyr stun hunt (03:23 EST, "how is Zephyr stunning
  me?? still."). Mechanism proven headless, two paths,
  neither a relic: rival Zephyr grapple applied a 5s
  stun to foes near her target the instant the grapple
  fired, any level; team synergy grapple peel stunned
  the threat 3s. Player Zephyr grapple arrival also
  stunned 5s. Kit as ruled has no stun, so all three
  are out. Grapple still slams and bleeds at L5, peel
  now knocks back instead. Positive controls: Hyperion
  flash and Lilith shadow step still stun.
- Act 1 start clean (03:24 EST, "match start, act one,
  shouldn't have relics nor anything of that sort.").
  Rivals no longer start with relics at any difficulty,
  superseding the Dec 18 Hard 1 / Hell 2 / Nightmare 3
  start counts, dead code removed. Rivals draft one
  between acts, same as the player. Player prestige
  kept relic no longer enters Act 1; it joins at Act 2.
  That interaction is Micheal's call if prestige should
  break the clean start. This was not the Zephyr stun
  source; no relic stuns, the grapple did.
- Boar Act 4 only (03:29 EST correction, "boar not
  until act four was the decision."). Removed from the
  Act 3 creature table, exactly-four seeding moved to
  Act 4, nemesis stage still allows boar. Stag, rats,
  and poison Act 3 unchanged. Checklist doc updated.
- Dead roaming / respawn under map (03:33-03:35 EST).
  Micheal theory confirmed as the live mechanism class:
  respawn placed bodies flush at ground+0.1 with brain,
  marker, and center blocker live immediately, so a body
  buried by terrain or a structure roamed under the map
  unslowed, invisible, still blocking exit. Fix his way:
  respawn drops from 3m above ground, brain/marker/
  blocker wait on a settling flag until the body lands,
  collision verified on. Floor failsafe: floor height
  from the actual heightmap, any rival, player, or
  creature below it lifts to a drop above it, nothing
  exists under the map. Above-floor bodies untouched.
- Classes panel fully on screen (03:36 EST): panel
  clamps to viewport minus safe margin at any phone
  aspect, content scrolls inside, Close fat target
  visible. Eyes: docs/shots/round30_classes_panel.png.
