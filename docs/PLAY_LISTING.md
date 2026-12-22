# Play Store listing, v1

Copy and assets for the first listing. Everything here
must stay true of the release build: free, no ads, no
in-app purchases, no account, no internet. The day a
service wires in, this file, the privacy policy, and
the data safety answers change in the same landing
(docs/PLAY_STORE.md).

## App name

Scavenger's Gambit

## Short description (78 of 80 characters)

Race rivals, farm the wilds, keep your relics. A symmetric eco-race roguelite.

## Full description

Everyone drops in unarmed. Everyone races the same
wilds. What you gather is what you become.

Scavenger's Gambit is a symmetric eco-race roguelite.
You and a roster of rival scavengers land in the same
living map with nothing but your fists. Chop, mine,
hunt, and craft your way up the ladder while they do
exactly the same, on the same clock, under the same
rules. Four acts, four and a half minutes each. When
the last minute comes, the bats swarm, the rivals turn
for the center, and somebody leaves with the relic.

Nine mantles to wear, none of them gods. Atlas the
bulwark, Artemis the huntress, Zephyr the climber,
Vulcan the bomber, Merlin the frost mage, Vesta the
hearth keeper, Lilith the veil, Wukong the fist,
Hyperion the falling star. You are the scavenger
underneath. The mantle is borrowed. The face is yours.
Create your scavenger, then name your homestead.

Between matches, the homestead is yours too. Plant
crops that grow on a real clock, tend them by hand,
cook meals and brew elixirs at the tiki hut, fish the
pond, read the mail, and watch the seasons turn over
a farm that keeps living while you are gone. Food and
elixirs carry rolled affixes, so the perfect roll
is worth cooking for.

Relics are the gambit. Draft them act by act and build
something strange. Earn the relic, keep the relic: what
you earn stays on your character, and how many ride
with you grows as you beat harder difficulties. Only
five are ever yours at a time, so choose well.

Rivals are people, not targets. They farm, craft,
scheme, talk among themselves, hold grudges, and
remember what you did last week. Befriend one and it
fights beside you. Make an enemy and it will be
waiting at the center. Your first nemesis wears your
own face, under your worst enemy's mantle.

No account. No ads. No purchases. No internet. Your
progress lives on your device and nowhere else.

## Category and tags

- Category: Games, Role Playing (alt: Action)
- Tags: roguelite, farming, crafting, survival, offline

## Requirements

Truth from the Android Release preset and project
settings, pinned by round 114. Play shows most of
this itself; never publish a number the build has
not measured.

- Android 7.0 or newer (API 24 minimum).
- 64-bit ARM device (arm64-v8a only; 32-bit-only
  devices are excluded by the release preset).
- Landscape play, either way up.
- No internet, no account. Vibrate is the only
  permission.
- Download size and memory use are unknown until
  the first signed AAB is built and measured on a
  real phone. Do not quote either before then.

The About copy above is the whole public story.
Hidden systems stay hidden: listing, screenshots,
and feature graphic name none of them. Discovery
is part of the game.

## Assets

- Icon 512: `assets/icon_512.png`
- Feature graphic 1024x500:
  `docs/feature_graphic_1024x500.png`
- Phone screenshots, landscape, in
  `docs/play_listing/`, upload in order:
  1. `01_hub.png` hub, release surfaces
  2. `02_farm.png` homestead farm, daylight
  3. `03_match.png` match, center circle
  4. `04_landmark.png` landmark in the meadow
  5. `05_relic_draft.png` relic draft choice
  6. `06_creator.png` your scavenger creator
- Screenshots 1 and 2 are release-staged by
  `tests/play_listing_shot.gd`: the same nodes hidden
  that the release gate hides in a release build.
  Never upload a screenshot showing Gem Store,
  Rewards, or a Google Play sign-in line while those
  services are unwired. Recapture after any hub or
  farm layout change.

## Console answers, v1

- Ads: No. The app contains no ads.
- In-app purchases: No.
- Account creation: None. No sign-in of any kind.
- Data collected: None. Data shared: None.
- Internet: Not required, permission off.
- Content rating: fantasy combat against rival
  characters and animals, stylized blood splatter on
  bleed effects, no gore, no sexual content, no
  gambling, no user-generated content, no
  communication between players, no location sharing.
  Answer the questionnaire from the shipped build.
- Target audience: general audience, not directed at
  children. The game collects no data from anyone.
- Privacy policy: host `docs/PRIVACY_POLICY.md` at a
  public URL, fill in the hosting date, enter the URL
  in Play Console before production. Contact:
  littlextra.llc@gmail.com.

## Closed testing, the long pole

Personal developer accounts created after 2023-11-13
generally need closed testing with at least 12
testers opted in for 14 continuous days before
production access. Verify the exact requirement in
Play Console for the account and start the clock
early; it is longer than every build step combined.
Upload the first signed AAB to a closed track, recruit
testers, and keep the same version code through the
window unless a fix forces a bump.
