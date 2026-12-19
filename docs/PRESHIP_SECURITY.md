# Pre-ship security audit (2026-12-19)

Scope: god mode, save tamper, clock, ad callback, scoreboard
persistence. Pin: `tests/test_preship_security_1219.gd` (14/14,
positive controls: sdk claim grants, known unlock survives,
real hit hurts).

## Fixed

- God mode: no dev tools in shipped code (existing pin green).
  Health now rejects NaN/inf/non-positive damage and shield
  grants, so a malformed hit cannot NaN the body into
  unkillable or heal through negative damage. Player
  invulnerability is recomputed every frame from dash/float/
  phase only; nothing persists it in the save.
- Ad callback: watched-ad claims require the `sdk:` impression
  namespace; a bare fabricated id grants nothing. Ad-free
  claims require `adfree:` plus Remove Ads. Tampered ad state
  is cleaned on load and at claim: negative counts clamp to
  zero (they minted extra daily claims), unknown placements
  drop, impressions dedupe.
- Clock: ad day rollback rejects and preserves the stored
  day. Weekly season reset only fires forward; rolling the
  clock back no longer re-wipes shards and rerolls friendships
  on every toggle. Timed grants (food/elixir/recipe/boost/
  fishing) cap at load, so clock-forward-then-back cannot bank
  years of buff.
- Save tamper: wrong-typed numeric fields fall back instead of
  crashing load; unknown unlocks and classes-won drop, known
  ones keep; currencies clamp; class stats clean tolerates
  dict-valued rows.
- Scoreboard persistence: last finished run board is cleaned,
  saved in meta at run end, survives relaunch, shows as
  "Last run" on the Classes page, clears on New Game wipe.
  Board render/totals run on the cleaned board, so tampered
  rows cannot crash the panel.

## Honest limits (not fixed, by design or server-shaped)

- Offline single-player save is player-editable: entitlements,
  currencies, and death-only buff flags in `user://meta.json`
  cannot be made tamper-proof without a server or Play
  integrity/verified purchase restore. Cleaning stops crashes
  and nonsense values, not a determined editor. Ranked PvP
  must never trust this save.
- Clock forward still resets daily ad caps and matures crops:
  offline time is the player clock. AdMob server-side
  verification is the final word once ads wire in.
- Billing/ads SDKs remain unwired; release gate hides offers,
  placeholder taps grant nothing.

## Neighbor red (pre-existing, not this slice)

`tests/test_classes_page.gd` 10/12: "three primary home boxes"
expects Play/Farm/Classes top-right; Farm moved into the hub
farm panel in an earlier slice. Pin needs truthful update by
that slice's owner. Suite scaffold is 561 exact green.
