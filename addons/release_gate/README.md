# release_gate

What a store release build may show before the services
behind it exist. Billing, rewarded ads, and account
sign-in start unwired, so release builds hide their
entry points instead of shipping placeholder
purchase/ad/sign-in UI to a store. Debug and editor
builds keep every surface visible.

```gdscript
const ReleaseGate := preload("res://addons/release_gate/release_gate.gd")

ReleaseGate.cash_store_visible_now()          # gate the cash store button
ReleaseGate.ad_rewards_visible_now(owned)     # gate rewarded-ad entry points
ReleaseGate.profile_state_text_now(signed_in) # profile line, caller texts optional
ReleaseGate.data_safety()                     # store data-safety answers
ReleaseGate.privacy_summary()                 # in-settings privacy line
```

Remove-ads owned keeps ad rewards visible in release:
the no-ad claim is real functionality, same caps.

Flipping `BILLING_WIRED` / `ADS_WIRED` / `SIGN_IN_WIRED`
is the wiring landing, never a display tweak: the same
landing adds the SDK, the internet permission, the
hosted privacy policy, and the store declarations.
`data_safety()` and `privacy_summary()` derive from
the flags, so neither can drift from the build; the
no-ads/no-tracking summary only ships while nothing
is wired. Privacy contact address is caller data,
kept out of the pack on purpose.

API: `is_release_build`, `cash_store_visible`,
`ad_rewards_visible`, `profile_state_text`,
`data_safety_for`, `data_safety`,
`privacy_summary_for`, `privacy_summary`, plus
`*_now` conveniences. Library-only, tested in
test_release_gate. Install: one preload line.

Round 114: profile texts normalize (strip, empty
reads the shipped line, length capped); gate and
data-safety/privacy derivation unchanged.

Round 149: release junk values are inert
(Variant entry points, explicit-bool
flags, junk profile text reads shipped,
numbers never stringify).

Round 188: release junk second pass is inert
(wrapped/keyed/packed profile text lands;
flags stay explicit bool only, numeric and
junk text reads the shipped line).
