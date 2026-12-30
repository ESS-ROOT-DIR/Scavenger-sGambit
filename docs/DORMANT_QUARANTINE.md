# Dormant module quarantine

Locked 2026-12-18. Keep, do not trash: these modules are
parked with their evidence (their standalone pins), not
deleted. None has a shipped caller: every reference is a
test, a comment, or another quarantined module. They are
excluded from every export preset, so dormant code does
not ship in the package.

Revival rule: wiring a module back in means, in the same
landing, (1) a real shipped caller, (2) removal from this
registry, and (3) removal from the export exclude filters.
The pin in tests/test_rival_procs_heirlooms_safe_dormant.gd
fails if a quarantined module gains a shipped caller while
still listed, or if a listed module is missing from any
export preset's exclude filter.

Measured at lock: 53 modules, 7172 lines.
Revived since: `game/farm_markers.gd` wired into farm.gd
2026-12-18; `game/landmark_lore.gd`,
`game/landmark_lore_display.gd`, and
`game/seasonal_animals.gd` wired into main.gd 2026-12-18
(49 modules remain).
Parked since: `game/skill_matrix.gd` 2026-12-19, level
choices removed by Micheal's ruling, auto-leveling only
(50 modules); `game/farm_markers.gd` re-parked
2026-12-19, floating marker icons removed by Micheal's
ruling (51 modules). Audit 2026-12-19 round six found
three shipped callerless modules outside the registry
and parked them: `game/crop_progression.gd` (only dormant
preloaders), `addons/economy/catalog.gd` (no caller, no
test), `addons/services/leaderboard.gd` (test preload
only) (54 modules). Round fourteen parked
`game/farm_rules.gd`: its only shipped caller was the
dead `_show_farm` panel in main.gd, removed that round;
offline herb trickle is parked with its pins, not
deleted (55 modules). Round sixteen parked five
callerless modules that sat outside the registry
behind dead preload consts nobody used:
`game/pond_hud.gd` (farm.gd), `game/hero_level_gates.gd`
and `addons/draft/draft.gd` (main.gd),
`addons/ui/item_icon.gd` (hotbar.gd), and
`addons/economy/grant.gd` (only quarantined
wallet/catalog preload it). Dead preloads removed,
modules kept with their pins (60 modules). Round
twenty-six revived `game/crop_progression.gd` by the
rule: meta.gd save-clean whitelists call crop_kinds()
live, so registry row and export excludes came out in
the same landing (59 modules). Round179 revived the
six addons/economy modules by the rule: catalog synced
byte-identical plus claim_guard, hub Gem Store calls
game/economy_adapter.gd live, so registry rows and
export excludes came out in the same landing
(53 modules).

| Module | Lines |
| --- | --- |
| `addons/anim/capsule_anim.gd` | 49 |
| `addons/quest/interaction.gd` | 41 |
| `addons/services/leaderboard.gd` | 42 |
| `addons/ui/death_screen.gd` | 82 |
| `addons/ui/game_flow.gd` | 113 |
| `addons/ui/main_menu.gd` | 123 |
| `addons/ui/pause_menu.gd` | 257 |
| `game/affixes.gd` | 189 |
| `game/art_quality.gd` | 84 |
| `game/ascension.gd` | 129 |
| `game/backpack_grid.gd` | 262 |
| `game/bag_state.gd` | 247 |
| `game/biome_sky.gd` | 109 |
| `game/biome_surfaces.gd` | 184 |
| `game/biome_texture_truth.gd` | 56 |
| `game/camera_framing.gd` | 151 |
| `game/cartridge_saves.gd` | 274 |
| `game/collectible_signature.gd` | 67 |
| `game/difficulty_select.gd` | 89 |
| `game/ess_root_boot.gd` | 186 |
| `game/farm_hotbar_state.gd` | 212 |
| `game/farm_markers.gd` | 208 |
| `game/farm_rules.gd` | 9 |
| `game/farm_upgrade_visuals.gd` | 374 |
| `game/fish_cooking.gd` | 200 |
| `game/fish_market.gd` | 185 |
| `game/fish_tier_shop.gd` | 91 |
| `game/fish_trophies.gd` | 200 |
| `game/forecast_panel.gd` | 84 |
| `game/gambit_portal.gd` | 88 |
| `game/greenhouse_visuals.gd` | 279 |
| `game/heal_slots.gd` | 39 |
| `game/heirlooms.gd` | 151 |
| `game/input_buffer.gd` | 126 |
| `game/meal_affix_roll.gd` | 89 |
| `game/menu_stack.gd` | 226 |
| `game/meta_state.gd` | 124 |
| `game/panel_readability.gd` | 76 |
| `game/pc_shell.gd` | 199 |
| `game/pressed_feedback.gd` | 27 |
| `game/prestige_reset_preview.gd` | 88 |
| `game/season_progress.gd` | 177 |
| `game/skill_matrix.gd` | 30 |
| `game/settings_state.gd` | 207 |
| `game/store_guard.gd` | 29 |
| `game/touch_layout.gd` | 150 |
| `game/unlock_progress.gd` | 97 |
| `game/visit_weather.gd` | 73 |
| `game/weekly_season_reset.gd` | 69 |
| `addons/draft/draft.gd` | 73 |
| `addons/ui/item_icon.gd` | 38 |
| `game/hero_level_gates.gd` | 94 |
| `game/pond_hud.gd` | 94 |
