# Anim

Procedural life before any rig exists. No skeletal
animation; nodes move the visual themselves. Nothing
here is an autoload or a `class_name`: preload the
script and instantiate it.

Alignment (round 171): `frost_crystals.gd`,
`vfx_pool.gd` and `tool_poses.gd` are byte-identical
to the clean catalog; shipped vfx caps and lives stay
at the main caller (ring cap 16, burst life 0.6,
particle lifetime 0.45). `class_signatures.gd`,
`shield_bubble.gd` and `limb_anim.gd` take catalog
junk guards and caller vars while shipped game law
stays, so the addon is diverged-approved exact in
`docs/COMPLIANCE_MANIFEST.json`.

- `capsule_anim.gd`: set `body` to the motor and
  `visual` to the node it may move. Leans, bobs,
  squashes on landing, swings on attack, lowers for
  a crouch. Touches only the visual's own transform.
- `limb_anim.gd`: jointed-skin sibling. Set `body`
  and `rig`. Pantheon class flavor, held_weapon
  single owner, kind gaits, pose flags,
  follow-through and eased attack curves are shipped
  law; flash, flinch and death caller vars ship the
  settled defaults. Gait bands idle/walk/jog/sprint
  from actual speed, junk speed reads idle.
- `class_signatures.gd`: per-class signature VFX
  read off the body (blink capsule ghost, rocket,
  fan, spin, glide, slam). Smoke, dust and wind
  counts and lifetimes are caller vars at the halved
  phone-lag defaults. Haptics preload is the
  consumer `haptics.gd` beside it.
- `shield_bubble.gd`: bubble around a sibling Health
  node, every pool counts so a Wisp-only bubble
  shows. Class tints and silhouette fit are shipped
  law (Merlin cyan, Atlas gold, Vesta green); junk
  pool reads zero.
- `frost_crystals.gd`: shards erupt around a caster,
  lock around a target's feet for the hold, shatter
  on thaw. Pausable, caller vars, junk clamps.
- `vfx_pool.gd`: pooled burst and ring VFX, tiered
  amounts, priority cap, dropped sparks counted and
  return null. Caps, lives and tiers are caller vars.
- `impact_feedback.gd`, `levelup_burst.gd`,
  `draft_reveal.gd`, `unlock_reveal.gd`,
  `summary_timeline.gd`: impact, level-up, draft,
  unlock and summary beats as data and nodes.
- `tool_poses.gd`: farm tool poses as data. Hoe,
  watering can, fishing rod and seed scatter poses
  must pass the head-angle, grip and arc rules;
  farm ships it.
- `haptics.gd` (consumer-only): one pattern table,
  one trigger call, throttled, no-op safe headless.
  Generic upstream value: the pattern vocabulary and
  throttle shape; catalog carries its own haptics
  addon, this copy stays beside its callers.
- `pantheon_identity.gd` (consumer-only): roster
  palettes, gear silhouettes and idle flavor per
  class. Game-specific; generic upstream value is
  only the roster and detail table shape.

Cosmetic only throughout: hit timing, shield math
and class law live with their owners, never here.
