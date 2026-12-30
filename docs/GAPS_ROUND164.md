# Gaps round 164: alignment slice four

Micheal 2026-12-29: ensure Scavenger stays up to date
and aligned while staying its own game. Baseline
3baa853. Slices one to three landed at debt 41.

## Synced byte-identical

fat_slider, ui_scale, release_gate: .gd and README
copied from the clean catalog (GodotSpike b1d69a3,
threedassests 769568c, mirrors verified identical
for all three). release_gate also gains the catalog
plugin.cfg/plugin.gd shell it was missing. Diffs
audited firsthand with call sites:

- fat_slider: Variant entry point, junk slider/opts
  refused or read shipped, string/container numerics
  and named/array/dict colors land, exact opts keys
  beat padded twins, grabber clamps 8..256, height/
  corner/margin clamp. Defaults unchanged: height
  56, grabber 44, fill/rim/hot/track/area palette,
  corner 8, track margin 8. Callers (settings rows,
  pause aggression, gamepad deadzone, touch sliders,
  ui_kit factory with custom colors) untouched;
  ui_kit opts land exact, pinned.
- ui_scale: junk sizes read portrait, never
  landscape or NAN; junk base/clamps read shipped
  720 and 0.55/1.6, inverted clamp pair swaps, INF
  size clamps to hi. Settled geometry unchanged:
  portrait 1x, landscape 2x, square 1x, layout_factor
  720 short side clamped 0.55..1.6. Exactly one
  class_name UiScale after the sync; the
  addons/ui shim geometry reads identical to the
  leaf. The round159 junk-base neighbor expectation
  moved to catalog law (junk base reads 720).
- release_gate: Variant entry points, flags count
  only as explicit bool, wrapped/keyed/packed
  profile text lands, junk/numbers read the shipped
  line, privacy_summary() derived from wired flags.
  Release hiding law unchanged: unwired cash/ads/
  sign-in hidden in release, debug shows all, Remove
  Ads claim stays visible, data safety derives from
  flags. FLAG, not quiet: the catalog genericized
  the profile line (Online/Local profile) and
  dropped PRIVACY_CONTACT/PRIVACY_SUMMARY consts.
  Shipped surfaces keep their exact text by adapter:
  hub passes the shipped Local scavenger / Google
  Play lines as caller texts, title owns the
  PRIVACY_CONTACT address, title and settings read
  privacy_summary() whose unwired text is byte-equal
  to the old const. Privacy, Terms, contact,
  summary, and profile text pinned byte-exact.
  PLAY_GAMES_WIRED is SIGN_IN_WIRED now; neighbor
  pins (release gate privacy, round105 contact,
  scaffold) moved to the new API, same assertions.

Approved tweaks, game-only addons, and unused
catalog tools stayed out.

## Settings and title eyes

docs/shots/round164_settings.png,
round164_settings_privacy.png, round164_title.png,
round164_title_privacy.png at 2400x1080 before and
after the sync, enlarged and read: settings fat
sliders cream grabbers sage fill, privacy row exact
under Cooldown display; title footer Privacy
Policy / Terms of Use / Credits / Dev News inside
the frame with Build 0.1.0; Privacy panel text and
Close. Title, title privacy, and settings privacy
shots zero differing pixels before/after. Settings
top shot differed in one row only: the SFX volume
grabber sat further right after, same disc, colors,
and track; the saved SFX value settled on first
settings open between runs, and a rerun after the
sync diffed zero. No styling drift shipped.

## Manifest and ratchet truth

Manifest: fat_slider, ui_scale, release_gate
identical with exact reasons, vendored_from
b1d69a3, audited round164. Checker against the real
catalog measures identical 12, diverged-approved
15, diverged-debt 38, game-only-approved 11,
unapproved 0, missing 44. Ratchet lowered 41 to
the measured 38 in tests/compliance_debt.txt, may
only fall.

## Proof

Red first: pin 14 PASS / 5 FAIL, settled slider,
scale, gate, and text neighbors green; reds were
hub profile-text adapter, ui_scale junk size and
tuning, fat_slider and release_gate Variant entry.
After: tests/test_overnight_round164_1219.gd 26/26
truth gate, manifest row exact 26 plus shot row,
.uid pairs present, shot .import pairs present.

Neighbors green: fat slider 6/6, release gate
privacy 21/21 failures 0, round105 contact 6/6,
round157 26/26, settings fix green, round159 green
after manifest and junk-base updates. Named stale
red: hub profile 15 PASS / 5 FAIL, button geometry
rows in untouched layout code; every profile-text
check in it passes.

Full suite 561 PASS exact / floor 561 / boot clean,
controls 1 green + 6 red, compliance gate green.
INDEX rebuilt triplicated, 1,791 files, three
copies identical. Phone verdict owed: settings
sliders fat and exact, privacy row under Cooldown
display, title footer Privacy panel with contact,
hub profile line still Google Play / Local
scavenger in hand.
