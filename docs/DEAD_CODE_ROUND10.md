# Dead Code Audit, Round Ten

Overnight round ten, 2026-12-19. Method: every private
`func _name` in game/ and addons/ cross-checked against
every caller in ship and tests; member vars assigned but
never read; constants with a single occurrence. Engine
virtuals (`_get_drag_data`, `_can_drop_data`, `_drop_data`,
`_unhandled_key_input`) are callbacks, not dead code, and
stay. API-data constants (RunConfig rules, gamepad
bindings, prestige tiers, season year) stay: they are the
published table even where today's caller reads a sibling.
Dormant-quarantine modules were not touched; their dead
constants are part of the parked evidence.

## Removed: dead private functions

- main: `_build_landmark_markers` (plural wrapper; the
  chunked transition calls `_build_landmark_marker`
  one per step), `_rival_proc_hit`, `_rival_foes_in`,
  `_fire_rival_timed`, `_tick_rival_orbitals` (the four
  dead rival-proc wrappers flagged since SG8-08; live
  dispatch is `_tick_rival_relic_procs` into the toolkit),
  `_farm_swing_seconds` (swing interval is computed at
  the farm call site).
- farm: `_calendar_line` (hub/farm panels read
  FarmStatus directly).
- brain: `_rel_hp` (candidate scoring reads rel_hp from
  the finder, as its own comment admitted).
- hotbar: `_place_first_free` (set_slot/select_item are
  the live placement paths).

## Removed: write-only member vars

- main: `_hud_tick`, `_projectiles`, `_q_was`,
  `_champion_dead` and `_rerolled` (Apex/reroll residue,
  reset every act, read never), `_banished` (no banish
  path exists in ship code), `_pre_farm_weapon`
  (assigned on farm start, read never; farm return
  re-equips through `_sync_equipped_weapon` best-weapon
  law, pinned as the positive control).
- farm: `rewards_offer`, `_refresh_clock`.
- meta: `farm_hotbar` (declared and wipe-reset, never
  saved, loaded, or read; the dormant farm_hotbar_state
  module owns that shape if it ever revives).

## Removed: superseded constants

- farm `TEND_SECONDS := 30` (seasonal tend ladder
  superseded the flat 30; the dead const contradicted
  spring 40 / summer 30).
- fishing `EMBERS_KOI` / `EMBERS_KOI_PERFECT` (koi
  payout is tier-based through Gear.embers_for_tier).
- main `TRANSITION_BUILD_BUDGET_MS` alias and
  `BLADE_COUNT` (transition toolkit owns the budget;
  orbital count comes from the relic effect).

## Manifest truth

- pin_manifest scaffold row expected 557, stale against
  suite_floor 561 since the floor moved. Row now 561 and
  the round-ten pin asserts row equals floor file, so
  the two cannot drift apart silently again.

## Kept on purpose, named

- `trap_tier`: saved/loaded/copied, inert, already
  documented in the character sheets. Removing a save
  field is a save-compat call, not a cleanup.
- Read-only metas from round nine (`highest_tier`,
  `immobile`, `swoop_y`) still need their own behavior
  slice and verdict; untouched here.

Pin: tests/test_overnight_round10_1219.gd, 11 checks,
removals paired with positive controls (landmark markers
built, rival proc tick dispatched, farm return best
weapon, gold mining kind, hotbar set_slot, meta save
roundtrip). Eyes: docs/shots/round10_landmark.png,
teal ring and floating gem over the landmark roofline.
