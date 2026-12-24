# Vendored modules

Copied from the Hero3D plug-and-play toolbox on 2026-12-14, only the
modules this game uses so far. Vendoring is the plug-and-play proof:
each module stands alone, dependencies declared, nothing welded shut.

- `addons/heightmap/` - deterministic traversable heightmap, pads,
  slope classes, mesh plus collision from identical samples.
- `addons/skills/` - skill resources, points, prerequisites, effect
  totals, and the shrine pool rule: relics are granted, never bought.
  The skill tree UI was not vendored; the shrine draft gets its own.
- `addons/draft/` - seeded weighted picks without repeats, for the
  three-choice shrine draft.
- `data/skills/vitality.tres`, `data/relics/glass_cannon.tres` -
  first tree skill and first cursed relic. Glass Cannon's ambush
  effect is 3.0 here, matching its "+3 to back-attack multiplier"
  description.

Local changes after vendoring belong in this file, one line each, so
the next sync from the toolbox knows what diverged and why.
- `addons/skins/textures.gd` - procedural texture generator, 17 kinds,
  four quality tiers. Local change: disk cache under
  `user://scavengers_gambit_textures/v1`. Game defaults to best tier
  for boot speed; maximum is opt-in until a menu can warm it.
- `addons/inventory/` (item, inventory), `addons/crafting/` (recipe,
  crafting), `addons/combat/weapon.gd`, plus item/recipe/weapon/skill
  data. Local tuning: rope and bandage take herbs; herb item is new;
  relics blood_pact and feather_step are new; Glass Cannon matches
  the toolbox ruling (ambush 1.5, description says 1.5x).
- `addons/skins/skin.gd` and `weapon_visual.gd`: primitive body skins
  (player, grunt, climber, archer, mage, healer, shield, bomber,
  critter, beast, bat, turret) and weapon visuals, best tier.
- addons/ai (brain, brain_trace), addons/anim (limb_anim),
  addons/hero_controller (motor, feel, jump, abilities),
  addons/combat attacker/health/projectile, addons/procgen
  platform structures, addons/audio synth/bank/manager plus
  data/sfx presets and data/abilities: vendored whole.
  Game wiring: Brain finders/policy in game/main.gd, phase
  utility bias day farm / night fight, structures on pads.
- addons/economy/: vendored without sell_policy, placement_payout, shop_ui. Coins not adopted; Gems only. Guarded by game/store_guard.gd.
- addons/quest/: interactable + interaction only, vendored verbatim
  2026-12-15 for farm mailbox/door/furnace/pond/plot prompts;
  quest log and dialogue not vendored. Pins in
  tests/test_interaction.gd.
- Arcade PC lane (2026-12-15, port don't reinvent): vendored
  addons/hero_controller_2d/ whole (motor, input, camera,
  room_kit; identical in threedassests and GodotSpike),
  addons/input/ (bindings + bindings_ui), addons/services/
  leaderboard.gd, addons/ui/game_flow.gd + pause_menu.gd +
  death_screen.gd, data/feel_2d.tres. Local divergence, on
  purpose: bindings.gd comes from threedassests, ESDF default
  (S/F/E/D, attack R, interact G); the GodotSpike copy
  defaults WASD and has no interact. Flagged to schema, the
  assets repo copy is the one that diverged. game/
  arcade_gym_2d.gd/.tscn port demo/gym_2d; tests/
  test_2d_port.gd ports hero3d test_2d, 12/12 green.
- addons/input/bindings_ui.gd + addons/save/settings_ui.gd local
  divergence 2026-12-16: fat-finger scrollbar via
  addons/fat_scrollbar/fat_scrollbar.gd (48px, matches main HUD panel), panel
  fit subtracts bar width so content does not run under it.
- addons/input/bindings.gd local divergence 2026-12-16:
  DEFAULT_KEYS + reset() + validate() (duplicate/unknown
  keycode detection), load_bindings sanitizes corrupt and
  duplicate binds to defaults instead of accepting any int.
- addons/character_creator/ + addons/ui_kit/ (its declared
  dependency): vendored whole verbatim 2026-12-18 from
  threedassests hero3d, pantheon presets included. Game seam
  is game/actor_skin.gd only: nine class presets as actor
  skins, rivals low tier, player medium, actor shadows off,
  detail culling by part size. Studio panel not wired in
  game; library build() seam is what actors use.
  Local divergence 2026-12-18: character_creator _rebuild()
  frees the old preview (phantom copies on every slider
  tick) and keeps turntable facing. Upstream Hero copy has
  the same bug; port the fix back when that lane opens.
  Local divergence 2026-12-18: character_creator body
  gains a separate "leg" proportion (default 1.0, studio
  slider included) so legs can shorten without the
  uniform "height" root scale shrinking the whole
  character or the "limb" factor shortening arms.

  Local divergence 2026-12-18: character_creator
  save_data() writes via addons/save/atomic_json.gd
  (temp+rename) like every other save in this repo.
- 2026-12-18 dev tools removed: character creator dev budget readout and ui_kit dev-portal actions deleted from vendored copies; restore only via a separate dev-tools addon, never in shipped code.

- addons/shop_assist/ vendored verbatim 2026-12-22 from Godot
  Spike threedassests hero3d (md5 identical at import): the
  buy/sell shop standard. Farm shop manual sell interface is
  its first caller, sell-only, material bank as inventory.
