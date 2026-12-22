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
  no data shared. Release builds also hide the unwired
  store/ad/sign-in surfaces (addons/release_gate/). That
  changes the day ads/billing wire in.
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
  screenshots (curated set in `docs/play_listing/`, recapture
  after hub/farm layout changes), short + full description
  (drafted in `docs/PLAY_LISTING.md`), contact email
  littlextra.llc@gmail.com.
- Content rating questionnaire, target audience, ads declaration
  (no ads today), data safety (no collection today).
- Privacy policy URL: host docs/PRIVACY_POLICY.md and enter
  the URL before production submission (see Data safety
  section below).
- Personal accounts created after 2023-11-13 generally must run
  closed testing with at least 12 testers opted in for 14 days
  before production access. Verify the exact requirement in
  Play Console for his account; plan the calendar around it,
  it is the long pole, not the build.
- Tax/banking profile before any paid/IAP revenue.

## Monetization gate: release builds hide the unwired surfaces

Decided in code 2026-12-18 (addons/release_gate/): a release
build shows no placeholder purchase, ad, or sign-in UI.
Billing, rewarded ads, and Play Games are not wired (no SDK,
internet off), so the release AAB hides the Gem Store cash
offers, every Rewards ad entry point (hub, farm, results),
and the Google Play sign-in line, which instead says
progress stays on this device. Debug/editor builds keep
every surface: that is Micheal's phone testing and the pins.
One exception: a save that already owns Remove Ads keeps
Rewards visible in release, because the no-ad claim is real
functionality with the same daily caps.

That makes the v1 declarations simple and true: free app,
no in-app purchases, no ads, no account. Wiring any service
later is one landing: flip the release-gate flag, add the
SDK and internet permission, host the privacy policy,
update data safety and the ads/IAP declarations, test
purchases on a license-tester account. The pin fails if a
flag flips while the preset still says internet=false.
The bundle is decided for v1: not sold in v1, never in a
release build. The $9.99 placeholder conflicts with the
Store Charter as written and stays debug-only behind the
release gate. A future bundle is a new charter-compliant
design (under $8, no power) with Micheal's final call,
landed with billing, never before it.

## Data safety and privacy, exact answers for v1

Derived in code (ReleaseGate.data_safety()) so the form
cannot drift from the build:

- Data collected: none. Data shared: none.
- Account creation: none. No sign-in of any kind.
- Ads: no. In-app purchases: no.
- Internet: not required, permission off. Vibrate only.
- Saves are local app-private files; Android backup is off
  (user_data_backup/allow=false) and data is not retained
  on uninstall, so uninstall deletes everything. New Game
  wipes progress in-app.
- Privacy policy: docs/PRIVACY_POLICY.md is the ready-to-host
  draft (collects nothing, local only, deletion by
  uninstall, contact littlextra.llc@gmail.com). Host it
  and put the URL in Play Console before production; Play
  can require a policy URL even when
  nothing is collected, and it becomes mandatory the day
  any service wires in. The same summary is in the game,
  in Settings.
- Content rating / target audience: answer from the game as
  shipped (fantasy combat, no user-generated content, no
  communication between players, no gambling mechanics, no
  ads, no purchases in v1).

## Known gaps, honest list

- No AAB has ever been built from this tree. First CI run is the
  proof; editor-settings seeding in the workflow is best-effort
  until that run goes green.
- Overnight round eight (2026-12-19) reproduced a workflow bug
  headless: `--install-android-build-template` run standalone
  installs nothing (exit 0, no `android/` directory), so the
  old verify step grepping `android/build/config.gradle`
  would have failed the first CI run. The flag now rides the
  export command, template SDK numbers verify from
  `android_source.zip`, the NDK package the template pins
  (29.0.14206865) installs in CI, and the built AAB is
  content-verified (arm64 lib, dex, manifest, no tests/docs
  payload, no signing material) before artifact upload.
- A local proof build was attempted the same night: Temurin
  JDK 17 plus the VM Android SDK (platform 36, build-tools
  36.1.0, NDK 29.0.14206865, matching the template) in a
  scratch copy with a throwaway key. Template install and
  project export worked; the Gradle daemon client died
  under VM memory pressure (under 1 GB available) through
  the egress proxy, so no local AAB exists yet. That is a
  VM limit, not a tree verdict. CI, with a dedicated
  runner and no proxy, remains the proof path.
- arm64-only release excludes 32-bit-only devices. Deliberate
  size/simplicity trade; revisit if tester hardware demands it.
- Icon is a title-art crop, readable at 512, not yet judged at
  launcher size on Micheal's phone.
- Listing copy and a curated screenshot set exist now:
  `docs/PLAY_LISTING.md` and `docs/play_listing/` (six
  landscape shots, hub and farm release-staged so no
  unwired store surface shows). Micheal's eyes on the set
  and the final description are still owed.
- No crash reporting/analytics. Fine for v1; Play vitals covers
  the basics.
