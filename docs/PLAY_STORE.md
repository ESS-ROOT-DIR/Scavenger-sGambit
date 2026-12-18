# Play Store release path

Serious business. This is the one release path; no side doors.
Pin: `tests/test_play_release.gd`.

## What exists now

- `export_presets.cfg` preset **Android Release**: Gradle build,
  export format AAB (`gradle_build/export_format=1`), signed,
  arm64-v8a only, min SDK 24, **target SDK 36** (Play requires API 36
  for new apps/updates since 2026-08-31; Godot 4.8's own Android
  template already defaults compile/target 36, min 24, verified in
  the installed `android_source.zip` `config.gradle`).
- Package `com.essrootdir.scavengersgambit`. This is permanent once
  uploaded; changing it later means a new listing.
- Launcher icon `assets/icon_512.png` (512, from title art),
  boot splash title art, feature graphic
  `docs/feature_graphic_1024x500.png` (1024x500, listing only,
  excluded from the package).
- Every preset excludes `tests/*`, `docs/*` (38M of screenshots),
  `addons/dev_tools/*`, INDEX copies, and readmes. Dev tools are
  out of shipped code entirely; restore by addon only
  (`addons/dev_tools/README.md`).
- Permissions: vibrate only. **Internet is off.** No accounts, no
  analytics, no ads SDK, no billing SDK in the package today, so
  data safety is the simplest honest form: no data collected,
  no data shared. That changes the day ads/billing wire in.
- `.gitignore` blocks keystores and signing property files.
  The release keystore never enters the repo, chat, or this VM.

## Signing: Micheal's hands

Play App Signing: Google holds the app signing key; we upload with
an **upload keystore** Micheal creates and keeps. Losing it is
recoverable through Play support, leaking it is not fun. Create it
once, back it up in two places, passwords in his password manager.

CI reads exactly three secrets (repo Settings, Actions secrets):

- `ANDROID_KEYSTORE_BASE64` (base64 of the upload keystore)
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Godot receives them as `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`,
`_USER`, `_PASSWORD` env vars at export time. The preset's keystore
fields stay empty on purpose; no secret ever lands in
`export_presets.cfg`.

## Cutting a build

1. Bump `version/code` in the Android Release preset (strictly
   increasing, every upload, no exceptions) and `version/name`
   when the player-facing version changes. Keep
   `project.godot` `config/version` in step.
2. Suite green exact, INDEX rebuilt, push. The AAB is cut from
   pushed main, never from a dirty tree.
3. GitHub Actions, **Release AAB** workflow, Run workflow. It
   refuses to run without the three secrets, installs Godot 4.8 +
   templates + JDK 17 + Android SDK 36, installs the Gradle build
   template, exports signed AAB, uploads it as a workflow artifact.
4. Verify before upload: bundletool or Play's App bundle explorer
   shows targetSdk 36, version code is the new one, package id
   exact. Check the artifact, not the preset; Play reads the AAB.
5. Upload to a testing track first. Production only after the
   same version code passed closed/internal testing on a real
   phone (Micheal's verdict closes, suite does not).

Local export needs JDK 17 + Android SDK on the machine; this VM
has neither Java nor the SDK, so local AAB export is unproven here
by construction. CI is the path until that changes.

## Console work only Micheal can do

- Play developer account (one-time fee), identity verification.
- Create the app, package id above, category Games.
- Listing: icon 512 (done), feature graphic (done), phone
  screenshots (need fresh captures from the current build, at
  least 2, landscape), short + full description, contact email.
- Content rating questionnaire, target audience, ads declaration
  (no ads today), data safety (no collection today).
- Privacy policy URL: required if ads/billing/accounts ever wire
  in, and Play may ask regardless; cheapest honest move is a
  one-page policy before first production submission.
- Personal accounts created after 2023-11-13 generally must run
  closed testing with at least 12 testers opted in for 14 days
  before production access. Verify the exact requirement in
  Play Console for his account; plan the calendar around it,
  it is the long pole, not the build.
- Tax/banking profile before any paid/IAP revenue.

## Monetization gate: decide before submitting

Today the store/ad buttons are honest placeholders: tap charges
nothing, grants nothing, billing and ads are not wired, internet
permission is off. Shipping placeholder purchase UI to Play risks
a misleading-content rejection. Two clean options, Micheal's call:

- **Fast v1**: hide cash/ad entry points in the release build,
  ship free with no IAP/ads declarations, wire monetization in
  an update.
- **Full**: wire Play Billing (current library version Play
  requires at submission) and/or AdMob + UMP consent, turn on
  internet permission, privacy policy, data-safety update, ads
  declaration, test purchases on a license-tester account.
  The $9.99 bundle is still tentative and conflicts with the
  Store Charter as written; final call before it can be sold.

## Known gaps, honest list

- No AAB has ever been built from this tree. First CI run is the
  proof; editor-settings seeding in the workflow is best-effort
  until that run goes green.
- arm64-only release excludes 32-bit-only devices. Deliberate
  size/simplicity trade; revisit if tester hardware demands it.
- Icon is a title-art crop, readable at 512, not yet judged at
  launcher size on Micheal's phone.
- Screenshots for the listing do not exist yet as a curated set.
- No crash reporting/analytics. Fine for v1; Play vitals covers
  the basics.
