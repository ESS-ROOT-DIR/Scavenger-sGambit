# Release Gate Toolkit

What a store release build may show before the services
behind it exist. Billing, rewarded ads, and Play Games
sign-in are not wired yet (no SDK, internet permission
off), so release builds hide their entry points instead
of shipping placeholder purchase/ad/sign-in UI to Play.
Debug and editor builds keep every surface visible:
that is Micheal's phone and the test pins.

Install: one preload line per caller.

```gdscript
const ReleaseGate := preload("res://addons/release_gate/release_gate.gd")
```

Use:

- `ReleaseGate.cash_store_visible_now()` gates the hub
  Gem Store button.
- `ReleaseGate.ad_rewards_visible_now(meta.remove_ads)`
  gates farm/results/Gem Store Rewards. Remove Ads owned
  keeps Rewards visible in release: the no-ad claim is
  real functionality, same daily caps.
- `ReleaseGate.profile_state_text_now(signed_in)` is the
  hub profile line; release says progress stays on this
  device instead of implying a sign-in that does not exist.
- `ReleaseGate.data_safety()` is the Play Console
  data-safety answer set, derived from the wired flags.
- `ReleaseGate.PRIVACY_SUMMARY` is the in-Settings
  privacy line.

Flipping `BILLING_WIRED` / `ADS_WIRED` /
`PLAY_GAMES_WIRED` is the wiring landing, never a
display tweak: the same landing adds the SDK, the
internet permission, the hosted privacy policy, and the
data-safety / ads / IAP declarations
(docs/PLAY_STORE.md). The pin fails if a flag flips
while the release preset still says internet=false.

Remove the preload lines and call sites to uninstall;
every placeholder surface shows in every build again.
No autoload, no reach into game state.

Pin: `tests/test_release_gate_privacy.gd`.
