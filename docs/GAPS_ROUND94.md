# Round ninety-four: assets compliance catalog

Baseline `ad271a6`. Catalog first, then adopt: asset
manifest with waivers, UiScale duplication removed,
debt ratcheted. Parent pipes and reports hash.

## Catalog

- 520 files under `assets/`, 117,579,731 bytes.
  140 shipped, 210 Godot sidecars, 101 generation
  records and 69 image/video sources export-excluded.
  Icons are 83.3 MiB of the tree, mostly excluded
  webp generation sources; audio 23.2 MiB shipped.
- No duplicate asset payloads by md5 outside
  sidecars/records. Every shipped image/audio has
  its `.import` pair; the boot `.ogv` uses a `.uid`
  sidecar instead, waived in the manifest.
- Two orphan `.import` files whose webp sources are
  gone. Kept, waived, ratcheted at 2: remove or
  restore, count may only fall.
- Nine unverified-provenance files: eight shipped
  mp3 tracks and the boot logo jpg. No license or
  source proof cataloged for them. Waived as
  compliance debt, ratcheted at 9. This is the
  real pre-ship compliance gap; proof or replace
  before store submission. Nothing here invents a
  license for them.
- Everything else cataloged project-generated or
  authored, generation records retained as the
  provenance trail and export-excluded.

## Landed

- `docs/ASSET_MANIFEST.tsv`: every `assets/` file
  exactly once with bytes, kind, disposition,
  provenance, waiver. Excluded, orphan, and
  unverified rows must carry a waiver. A new asset
  without a manifest row fails the pin same landing.
- `tests/debt_budget.txt`: orphan imports 2,
  unverified provenance 9, duplicate scale
  formulas 0, unmanifested assets 0. Counts may
  only fall; raising a budget to green a red is
  the failure this exists to prevent.
- UiScale duplication: the 720p layout clamp lived
  verbatim in touch_layout, safe_area_cluster, and
  touch_controls. One home now,
  `UiScale.layout_factor`, all three adopt it,
  values exact (720p 1.0, floor 0.55, cap 1.6).
  Portrait/landscape `UiScale.factor` unchanged.

## Proof

- Pin `test_overnight_round94_1219.gd` 9/9:
  manifest exact coverage, waivers present, debt
  at or under budget, layout factor values,
  adopters agree with UiScale.
- Suite and INDEX in the handoff. Phone verdict:
  none, no player-facing change; touch geometry
  values identical by pin.
