# Pantheon character sheets

Code truth audit, 2026-12-17, shared rules updated through
2026-12-19 rulings; per-class sheets not re-audited in the
2026-12-19 pass, so where a class sheet disagrees with the
shared rules or `docs/PASSIVE_LEVELS_PROPOSAL.md`, the newer
text wins. Source tree: `~/workspace/scavengers-gambit`
(INDEX.json queried first: 824 files / 2,871 functions at audit time).
Nothing below is invented design. Where a system is display-only, dormant,
or contradictory, the sheet says so and the gap list at the end collects
every call that is Micheal's to make.

Internal ids never changed: shield, archer, climber, bomber, mage, healer,
phantom, monk, starfall.

## Shared rules (all nine)

- Start: fists (3 dmg, 0.45s cd shaping, 1.5m reach, 100 degree arc default,
  knockback 1, back x2). Tools axe/pickaxe craftable by everyone
  (3 wood + 2 stone each; axe 7 dmg chop, pickaxe 6 dmg mine, both
  0.60s cd, 2.0m reach). Herbs hand-cut fast by every class.
- Crafting is auto-craft only, checked once a second, priority:
  axe, pickaxe, class weapon line in order, armor next tier, cooked
  meat, bandage. There is no manual craft button in a match.
  Weapon upgrade does **not** consume the previous tier in code,
  despite the class_weapons comment: the old weapon stays in the list
  and `_best_weapon` picks highest damage. Recrafting the same weapon
  id bumps its tier counter (damage x1.5 at II, x2.2 at III, title
  gains II/III); ironwood_bow is forced to tier II on first craft.
- Damage pipeline: weapon damage x class scale, ceiled, then
  +/-20% variance, accuracy/toughness (both default 10, net zero),
  crit roll, back-attack multiplier (only vs Brain defenders, only
  team player), opposite-mode counter x1.5 (melee vs projectile or
  reverse), flat armor subtraction, minimum 1 poke. Shield bubble
  soaks before health; bubble refills 2 HP/s after the refill delay.
  Every bubble shows on the HP bar as an icy cyan overlay growing
  right to left (player frame, rival and creature bars), width =
  bubble / max HP, over-max clamps full and brightens.
- Crit: dagger +5% only when the weapon title is exactly "Dagger".
  Stone/Iron/Mithril daggers get **no** dagger crit bonus in code.
- Armor actual effect is flat: cloth 2, leather 4, iron 6, mithril 8
  (Micheal 2026-12-19), written onto health.armor at craft time,
  replacing base armor only when higher. Base armor: Atlas 5,
  Hyperion 3, Wukong 4, Vulcan 2, Artemis 2, Zephyr/Merlin/
  Vesta/Lilith 1, player and rival parity. The percent reduction table
  (5/10/20/35%) and blast resist table (2/10/25/50%, Atlas x0.30
  taken) exist in class_weapons.gd but nothing in combat calls them.
  `_recompute_stats` (level up / auto-level recompute) resets health.armor to
  base, silently dropping crafted armor value until next craft.
- Armor recipes (class_weapons ARMOR_RECIPES): cloth 6 herb,
  leather 3 hide, iron 3 iron_ore + 1 hide,
  mithril 4 mithril + 2 iron_ore + 2 hide. Hide drops: rat/rabbit
  40% x1, bat 10% x1, beast 100% x1-3. Cloth armor auto-craft first
  tries to make cloth items (2 herb each, recipe not loaded into the
  match catalog, so that step never fires) then charges 6 herb.
  Armor sits in hotbar slot 4. Two tiers per class, lines below.
- Adorned / permanent armor: built 2026-12-19. Chest jewels
  can adorn armor (+1 flat, permanent per class); the Armory
  forges permanent legendary armor and weapon per owned class
  from wolf fur, jewels, gold, and shards, with affix rerolls.
  Apex Champion is removed. Before first prestige the nemesis
  is the Mirror; Act Four success offers the gambit affix
  upgrade, then Extract vs Face Nemesis. No named nemesis
  armor exists in code.
- Bleed: live and stacking, numbers popping with splatter,
  never a word label. Atlas bleed is double base from level 1,
  cap 5/10/20 by passive level; Lilith cap 10 at double scale
  with base lifesteal from bleed. Sword bleed slows 15% per
  stack capped at 3; dagger bleed never slows. Poison stacks
  to 5 and cannot be mitigated; rats poison from Act 3.
  Slow stacks multiplicatively where the kit says so.
  Stuns route through the stun gate: one lands, then 2s of
  freedom after expiry, no refresh chain.
- Levels: cap 10, XP to next = per-level-by-stop x level
  (player Normal 35 / Hard-stop 45 / Hell-stop 55 /
  Nightmare 65; rivals 45/35/25/15), full HP on level,
  auto-leveling only, no skill points or level choices
  (Micheal 2026-12-19; the 2026-12-18 spend panel is removed,
  tree skills and the skill matrix are parked in quarantine).
  Auto boosts:
  auto_levels boosts apply through `AutoLevels.totals()` folded into
  `_effect()` (damage/HP/speed/crit/shield/heal/armor plus named
  L5/L10 ability sites; Arcane Nova/Starfall barrage/Eclipse ride
  the auto_nova/auto_volley/auto_bigshot procs, Fan of Knives the
  climber fan tick, Revive Grace once-per-run 50% revive).
  Passive table wired round four: NAMES/TABLE/DETAIL/EFFECTS.
  Atlas L10 Bulwark is his own 50 bubble, refills after 10s
  clean; Heroic Leap bubbles the ally for 20, never himself.
  The Skills panel is a readout: named rows, tap for detail
  under the row, no spend buttons, no ready light.
  Rivals get the same auto totals (HP/damage/speed/crit)
  plus +10 HP per level.
- Attacking slows movement 15% while the swing/shot window is
  live, everyone except Atlas: Atlas keeps full movement while
  attacking, player and rival alike.
- Movement base: speed 6.0 m/s, jump 5.2, gravity 14, dash speed 14,
  dash time 0.18s, dash cooldown 1.0s, all scaled per class below.
  Everyone gets 1 air jump (2 total jumps); Zephyr/Lilith/Wukong get
  2 air jumps (3 total). Fall damage over 8m drop: (drop-8) x 4,
  dashing negates, Zephyr immune.
- Icons: every portrait is square 512. Skill (dash) icons square 256
  except Vesta 512. Weapon/armor hotbar icons square 512, looked up
  by title: Iron Bomb has no `iron_bomb.png` (bomb.png exists, never
  matched), so Vulcan tier 2 hotbar icon is blank. Jump button icons:
  Artemis trap 256, Vulcan big_bomb 512, Merlin frost_nova 512,
  Vesta jump_healer 512, everyone else generic jump 256.
  Attack icons: Artemis 256, Vesta 512, everyone else generic.
- Animations: procedural limb rig for all. Per class: lean, swing
  amplitude, bounce, impact scale from pantheon_identity DETAIL;
  idle names (planted/scan/bounce/stoke/ponder/tend/prowl/scratch/
  radiate) and grip/layer strings are data only, the rig does one
  breathing idle for everyone. Attack style is by weapon title:
  Sword/Wooden Sword chop, Greatsword heavy_cleave, Bow bow,
  Repeater recoil, Arc Staff staff_thrust, Chakram spin_throw
  (only the exact title Chakram, not Stone/Iron/Mithril).
  Every other class weapon punches. Held-weapon visual: WeaponVisual
  only knows axe/pickaxe/spear/hammer/net/crossbow/bomb/wand/scimitar,
  so every class weapon except tools renders an empty node in hand.
  Pose flags exist for trap_place, disengage, bomb_drop, rocket_tuck,
  shield_slam, climber_slam. Signature VFX: Zephyr fan knives,
  Merlin/Hyperion/Lilith blink ghost, Vulcan rocket smoke, Atlas
  slam cracks, Wukong spin ribbon, Artemis glide wind.
  Skins: Atlas/Artemis/Zephyr/Merlin/Vulcan/Vesta have own skin ids;
  Wukong reuses player, Hyperion reuses mage, Lilith reuses climber,
  all recolored plus pantheon gear pieces (globe crown, moon
  circlet, wind scarf, forge goggles, wizard hat, hearth wreath,
  bat wings, golden circlet + tail, sun halo).

## Atlas (shield, male tank)

- Unlock: free starter.
- Stats: 140 HP, speed x0.90 (5.4 m/s), crit 10% x2.0, base armor
  flat 5, bubble refill delay 10s (others 15s).
- Dash: ground pound, 5.0s cd, lands 0.18s after dash start:
  18 dmg blunt, 5m radius, 1s stun, brain disabled during stun.
  Swift Boots shorten Atlas dash like every class (10% CDR on
  abilities and relics, +10% attack speed, +5% move); Nimble
  does **not** shorten Atlas dash (excluded).
- Jump: jump speed x1.414 (double height), 1 air jump.
  Landing from drop over 2.5m triggers the same slam free.
- Inherent: blast taken x0.30 exists only in the uncalled
  blast_taken_frac; in live combat Atlas has no blast resistance
  beyond flat armor. Bulwark bubble is skill-gated, not inherent,
  and skills cannot be bought yet (see shared).
- Weapons (melee slash, back x2): weapon damage slow stacks,
  15% movement slow per sword-line hit, multiplicative,
  capped at 3 stacks (0.85^3). Back-attack extra damage
  immune (base damage still lands). Retaliation: back
  attack only, 3x fresh damage scale, max current bleed (5/10/20 by level), double-base bleed, one
  slow stack, 5s ICD stamped only on connect. Plain
  landing thud: tiny damage scaled between
  weapon damage and drop height (10% weapon per meter, capped
  at bat roost height 5m), one slow stack, radius 3m.
  - Wooden Sword: 3 wood + 3 grasses (herb). 8 dmg, 0.50s, 2.5m, 100 deg, kb 2.
  - Sword: 4 iron_ore + 2 wood. 14 dmg, 0.40s, 2.5m, 100 deg, kb 3.
  - Greatsword: 3 mithril + 3 iron_ore + 2 hide + 1 ironwood.
    26 dmg, 1.10s, 3.0m, 160 deg, kb 6.
- Armor: iron (3 iron + 1 hide, flat 6) then mithril
  (4 mithril + 2 iron + 2 hide, flat 8). No cloth/leather.
- Auto-level text (display only): L2 +25% dmg, L3 +40 HP, L4 +5%
  speed, L5 slam stun +1s, L6 +25% dmg, L7 +60 HP, L8 armor +2,
  L9 +5% speed, L10 Bulwark 50HP bubble.
- Skills allowed (10): vitality, sharpness, offhand, vitality2,
  track_ambush, sharpness2, second_wind, thorns_poise, second_wind2,
  bulwark. Denied nimble/deadly_eye/deadly_eye2/killer_blow/
  ballistics/swift/swift2/crossbow/fan_of_knives/roundhouse.
  Gates compress to L1 vitality ... L10 bulwark.
- Anim: planted, lean -0.08, swing 0.55, bounce 0, impact 1.5,
  shield_slam pose, chop/heavy_cleave. Globe crown, bronze cuirass.

## Artemis (archer, female hunt)

- Unlock: free starter.
- Stats: 80 HP, base speed x1.155, bow base attack speed -20% (repeater unaffected), crit 25% x2.5, projectile speed
  x1.5. Beasts never aggro her. Rabbits never run from her; attracted within 25m. Each live rabbit within 10m gives +10% movement and +10% attack speed, capped at 3 stacks (+30%). Starts with stone dagger in hand, no fists; hunting bow is her first craft.
- Dash: Disengage, reverse leap (dash time x2), 8.0s cd, scatter:
  foes within 6m in front take 16 pierce and slow_left 2s (50%
  default). Swift Boots apply (10% CDR, all classes); Nimble excluded.
- Jump button: she starts with NO jump, ever. The button is her
  trap from level 1, free, instant place at feet, armed instantly,
  trigger radius 2.5m, armed 12s, consumed on trigger. Rope trap
  (levels 1-4): slows ONE rival 90% for 2s, CD 20s, built for
  dropping while running from a chaser. Level 5 entangling vines:
  AoE every rival within 5m of the trap, graded 90% -> 10%
  movement reduction over 5s, CD 15s. No tier purchase; the old
  trap_tier save field is inert.
- Weapons (projectile pierce):
  - Hunting Bow (title Bow): 2 wood + 3 herb in code.
    **Memory/Micheal ruling says 2 wood + 1 rope; code disagrees.**
    16 dmg, pen 1, 0.70s, reach 18, speed 24 (36 with class scale),
    drop 9.8, back x4, kb 3 default.
  - Ironwood Bow: 2 ironwood + 6 herb. 22.5 dmg, pen 2,
    0.70s, reach 18, speed 28, drop 9.8, back x4, arc 35, kb 1.
  - Repeater Crossbow: 6 iron + 4 wood + 6 herb. 12 dmg,
    pen 3, 0.28s, reach 12, speed 42, drop 2, back x2,
    arc 160, kb 6.
    No pierce in projectile code despite kind pierce; single hit.
- Armor: leather (3 hide, flat 4) then iron (flat 6).
- Auto-level text: +25% dmg, +15% crit, +4% speed, scatter volley,
  +25% dmg, +20% crit, +4% speed, trap cd -30%, deadeye back x4.
- Skills allowed (16): all except bulwark/thorns_poise/roundhouse/
  fan_of_knives. Gates L1 vitality/sharpness ... L10 second_wind2.
- Anim: scan, lean 0.14, swing 0.95, bounce 0.03, impact 0.9,
  bow draw for Bow only (Ironwood Bow II and Repeater punch/recoil),
  disengage and trap_place poses, glide wind. Moon circlet, long hair.

## Zephyr (climber, wind acrobat, gender nb in code)

- Unlock: 240 shards, purchasable in Normal, no feat.
- Stats: 90 HP (code -10; class select text says -25, stale),
  speed x1.25 (7.5), crit 15% x2.25, 25% dodge all hits,
  back-attack damage taken x0.5, back bonus +1 added to weapon
  back multiplier, zero fall damage.
- Dash: grapple only. Dash does nothing unless climbing or on a
  wall. On wall: raycast scan up to 24m high, 12m forward, pulls to
  anchor over 0.6s, collision off during pull, lands on top.
  0.5s cd. Climber_slam pose 0.6s after.
- Jump: 2 air jumps. Full climb: climb speed 3.6, floor angle 45
  degrees, only class that climbs freely.
- Landing slam: drop over 1.2m, weapon damage x2 (x3 over 2.2m),
  radius 2.5m, ring excludes foes closer than 0.7m.
- Fan of Knives: coded (14 dmg, 8m, every 30s, skips rat/rabbit)
  but gated on fan_of_knives skill which never loads. Dead.
- Weapons (melee slash, 1.8m, 35 deg, kb 1, back x4):
  - Stone Dagger: 2 stone + 1 wood. 6 dmg, 0.35s.
  - Iron Dagger: 2 iron + 1 wood. 9 dmg, 0.35s.
  - Mithril Double Daggers: 1 mithril + 1 iron. 7 dmg, 0.35s.
    HITS=2 constant exists, nothing reads it; one hit per swing,
    so tier 3 is weaker than tier 2 as coded. No dagger crit bonus
    (title check), no bleed.
- Armor: cloth (6 herb, flat 2) then leather (3 hide, flat 4).
- Auto-level text: +25% dmg, +4% speed, +30 HP, grapple slam,
  +25% dmg, +4% speed, elusive dodge+, landing slam x3, fan.
- Skills allowed (16): all except bulwark/ballistics/crossbow/
  roundhouse.
- Anim: bounce idle, lean 0.28, swing 1.35, bounce 0.10, impact 0.8,
  grapple arms-up pose, climber_slam, daggers punch (no stab style
  except exact "Dagger"). Wind scarf.

## Vulcan (bomber, male forge)

- Unlock: 350 shards after beating Hard.
- Stats: 65 HP, speed x0.80 (4.8), crit 10% x2.0.
  Firecracker auto-kills nearest rat/rabbit within 6m, no AoE,
  not consumed (coded as a per-frame check while class is bomber,
  not tied to firing; verify intent).
- Dash: rocket jump, 8.0s cd (memory says 10 then 8; code 8).
  Launch AoE 15 dmg, 3m, slow decaying 90% to 10% over 5s,
  velocity.y 9, then +30% speed for 1s leaving fire trail zones
  (3s life, 1.2m radius, 6 dps) every 0.15s while grounded.
- Jump button: big bomb, 24s cd, 5s fuse with visible countdown,
  radius 6m, damage lerps 60 center to 15 edge, blast flag set but
  blast resistance uncalled. No jump.
- Death: explodes 25 dmg, 3.5m, player Vulcan too; can hurt the
  player from a rival bomber, not self.
- Weapons (projectile slash template: reach 18, 35 deg, kb 1,
  back x4, speed 30, drop 0). **No explosion AoE on any bomb
  projectile; single-target hit like an arrow.**
  - Firecracker: 1 stone + 1 herb. 7 dmg, 5.0s swing cd (round 72).
  - Iron Bomb: 2 iron + 1 herb. 11 dmg, 3.0s attack cd (round 72). Icon blank
    (iron_bomb.png missing). Title mismatch also breaks auto-craft
    skip, so it recrafts and drains mats, tier rising to III.
  - Mithril Rocket: 1 mithril + 2 iron. 16 dmg, 3.0s attack cd (round 72).
    Same recraft drain (title vs cluster_bomb id).
  - Turret is in his allowed list (40 dmg, 3s, reach 13.2) but has
    no recipe and is never granted. Dead entry.
- Armor: leather then iron.
- Auto-level text: +25% dmg, +40 HP, +4% speed, big bomb +50%
  radius, +25% dmg, fire trail +50%, +40 HP, rocket cd -25%,
  death boom x2.
- Skills allowed (16): all except nimble/fan_of_knives/roundhouse/
  deadly_eye2.
- Anim: stoke, lean 0.10, swing 0.65, bounce 0, impact 1.6,
  rocket_tuck and bomb_drop poses, bombs punch. Forge goggles.

## Merlin (mage, male wizard)

- Unlock: 400 shards after beating Hard.
- Stats: 70 HP, speed x1.0 (6.0), crit 10% x2.0, projectile speed
  x1.5, projectile damage +30%, melee -25%, proc rate x1.4,
  latent 20 HP bubble, refill delay 15s.
- Dash: blink 7.56m (14 x 0.18 x 3) toward camera, 1.0s cd,
  invulnerable 1.5s after (phase). No travelling dash.
- Jump button: Frost Nova, 20s cd, radius 4m, 20 dmg blunt blast,
  100% slow 3s, frost crystals at feet. No jump.
- Arc Staff chain: on hit, up to 4 bounces within 8m, 8/7/6/5 dmg.
  Same chain from static_core relic for anyone.
- Weapons (projectile):
  - Wooden Staff: 2 wood. 7 dmg, 0.90s, reach 18, back x4,
    template row (35 deg, kb 1, speed 30, drop 0).
  - Arc Staff: 2 heartwood + 4 iron + 4 herb. 16 dmg, 0.90s,
    reach 20, speed 32, drop 0, back x2, arc 160, kb 6, pierce kind.
  - Heartwood Staff: 1 heartwood + 1 ironwood. 18 dmg, 0.90s,
    reach 18, back x4, template row. Shared with Vesta tier 3.
- Armor: cloth then leather.
- Auto-level text: +25% dmg, bubble +20HP, +4% speed, nova freeze
  +1s, +25% dmg, +15% crit, blink phase +0.5s, +30 HP, arcane nova.
- Skills allowed (15): all except bulwark/crossbow/ballistics/
  roundhouse/thorns_poise.
- Anim: ponder, lean 0.05, swing 0.60, bounce 0.01, impact 1.1,
  staff_thrust only for Arc Staff, blink ghost. Wizard hat, beard
  is a gear piece, robe sway is not in the rig.

## Vesta (healer, female hearth)

- Unlock: 500 shards after beating Hell.
- Stats: 75 HP, speed x1.0, crit 10% x2.0, weapon damage -20%
  (beam bypasses that scale, see below), bandage heal +50%,
  rats never aggro her.
- Dash button: bubble heal in place, 10.0s cd. Heals 20% max HP,
  sets bubble to 50 (cap 50, refill by recasting, no auto-refresh
  beyond the generic 2 HP/s after 15s), knockback foes within
  4.5m at velocity 12. No travel, no friendly heal coded
  (memory design says heals friendlies just outside melee; code
  heals self only).
- Jump: single press at x1.414 speed (double height), 1 air jump
  also available in code, float_mult 0.12 while falling and holding
  jump (Luigi float). Memory says single jump only; code allows
  the air jump too.
- Attack: continuous beam, 0.1s ticks, dps = weapon damage /
  cooldown, range 14m, forward cone dot over 0.7, single best foe.
  No friendly healing beam coded. Beasts (not rats) in cone:
  charmed 0.3s refreshed while beaming, healed at half tick rate,
  charmed beast bites nearest rival 5 dmg per 0.5s, will not
  attack Artemis (aggro exception is by player class, and charm
  targeting picks rivals only).
- Sanctuary zone + Grace: fully coded tick (heal 3% max/s, overheal
  to shield cap 30, burn foes 8 dps, kill grace +5% heal, 5 grace
  resets dash) but **nothing ever creates a sanctuary zone** since
  dash became bubble heal. Dead system.
- Weapons (projectile template rows, 0.90s, reach 18, back x4):
  - Acolyte Staff: 2 wood + 1 herb. 6 dmg. Beam dps 6.7.
  - Ironwood Staff: 2 ironwood. 10 dmg. Beam dps 11.1.
  - Heartwood Staff: 1 heartwood + 1 ironwood. 18 dmg. Beam 20.
- Armor: cloth then leather.
- Auto-level text: +25% dmg, +40 HP, heal +50%, sanctuary grace,
  +25% dmg, +4% speed, bandage +50%, +40 HP, revive grace.
- Skills allowed (16): all except killer_blow/fan_of_knives/
  ballistics/roundhouse.
- Anim: tend, lean 0.08, swing 0.75, bounce 0.02, impact 0.7,
  staves punch, no beam visual in code (ring at target only).
  Hearth wreath, long hair. Skill icon 512, others 256.

## Lilith (phantom, female vampire)

- Unlock: 600 shards after beating Hell.
- Stats: 70 HP, speed x1.15 (6.9), crit 20% x2.5, 25% dodge,
  back bonus +1.5, lifesteal 15% of damage dealt, 30% vs bats,
  bats deal zero to her (damage refunded as heal), bats never aggro.
- Dash: vanish, 30.0s cd, invisible 8s (body hidden, smoke burst),
  first attack from veil +100% damage and ends veil.
  Swift Boots apply (10% CDR, all classes); Nimble excluded.
- Jump: 2 air jumps. Veil-cling climb: climb speed 2.4, floor
  angle 36 degrees (mid slopes), slower than Zephyr.
- Weapons: same dagger line as Zephyr (stone 6 / iron 9 /
  mithril double 7, 0.35s, 1.8m, 35 deg, back x4, recipes same).
  Same gaps: no dagger crit bonus, double daggers single hit,
  tier 3 weaker than tier 2, no bleed/poison.
- Armor: cloth then leather.
- Auto-level text: +25% dmg, lifesteal +5%, +4% speed, veil strike
  x2, +25% dmg, lifesteal +5%, elusive dodge+, +30 HP, nightmare veil.
- Skills allowed (15): same as Merlin.
- Anim: prowl, lean 0.32, swing 1.15, bounce 0.04, impact 1.0,
  blink ghost VFX on vanish position jump check, daggers punch.
  Bat wings, long hair, climber skin recolored.

## Wukong (monk, male monkey)

- Unlock: 800 shards after beating Nightmare.
- Stats: 100 HP (no adjustment), speed x1.0, crit 15% x2.25.
- Fists: damage scale x3 total (1 + 2.0 bonus) when best weapon is
  Fists, so 9 dmg before variance/crit. Swings at 0.15s in any
  fist-line weapon (Micheal 2026-12-18). Always retaliates in
  melee range, any facing, even mid swing-cooldown. Melee damage
  slows movement and attack speed 30% for 2s, stacking with the
  serpent kick slow. Fists are tool and weapon: farm swing
  0.35s, farm damage scale 30 (one-shots regular nodes).
  Gloves/knuckles lose the x3 fist bonus; iron knuckles 8,
  mithril 12.
- Dash: flying serpent kick, 2.0s cd, dash speed x1.5, dash
  time x2, 20 dmg blunt radius 5.0m (doubled) at launch and
  again 0.45s later on landing; fly-through corridor as wide
  as the AoE diameter. Everyone it starts on, passes through,
  or lands on moves at half speed for 2s. Dash icon is the
  serpent kick medallion, distinct from jump.
- Jump: 2 air jumps, plus Fists of Fury uppercut AoE on jump
  press: 40 dmg, radius 3.6m (doubled), 2.0s cooldown, spin
  visual. Jump still happens. Jump icon is the flaming
  uppercut medallion, distinct from dash.
- Born leather: armor_id leather_armor, armor_step 2 (no armor
  crafting), hotbar slot 4 shows it, passive listed in skills
  panel. But health.armor is never set to leather value 2;
  _recompute_stats leaves it at base 1. Inherent armor is display
  only as coded. ARMOR_LINES still lists monk cloth to leather.
- Weapons (melee slash template, 1.8m, 35 deg, kb 1, back x4,
  0.15s):
  - Leather Gloves: 2 hide. 5 dmg.
  - Iron Knuckles: 2 iron + 1 hide. 8 dmg.
  - Mithril Knuckles: 1 mithril + 1 iron. 12 dmg.
- Armor: born leather (display), no craft line in practice.
- Auto-level text: +25% dmg, +4% speed, +40 HP, roundhouse,
  +25% dmg, +15% crit, +4% speed, stomp shockwave, fists of fury x2.
- Skills allowed (15): all except crossbow/ballistics/deadly_eye/
  deadly_eye2/fan_of_knives. Roundhouse allowed at gate L1 but no
  roundhouse skill file exists.
- Anim: scratch, lean 0.18, swing 1.45, bounce 0.12, impact 1.2,
  spin ribbon/whiff, monk_spinning pose arms out, punch style.
  Golden circlet, tail, player skin recolored.

## Hyperion (starfall, male titan light)

- Unlock: 1000 shards after beating Nightmare, cost override in
  archetype_unlocks (no store entry).
- Stats: 60 HP, speed x1.15 (6.9), crit 15% x2.0, projectile speed
  x1.5, projectile damage +40%, melee -50%.
- Dash: blink 8m toward camera, 1.2s cd, no phase invulnerability.
- Jump: normal jump, 1 air jump. Level 5 Flash of Light
  fires on a single press with the jump, 30s cd, 10m radius:
  heal 20% max HP and bubble 20% max HP (no regen, no cap)
  for Hyperion and friend allies inside, foes stunned 5s,
  neutral and friend never harmed. On cooldown, plain jump.
- Starfall inherent: every 10s day / 8s dusk-night / 5s eclipse,
  star hits toughest foe within 24m in front hemisphere:
  25 dmg day / 35 other / 50 eclipse, radius 3.5m (4.5 eclipse),
  leaves starlight zone 4s (6 eclipse) granting +20% damage while
  standing in it. No foe: retry in 1s.
- Weapons (projectile slash template, 0.55s, reach 18, 35 deg,
  kb 1, back x4, speed 30, drop 0):
  - Iron Chakram: inherent at match start, no fists, mid-chain.
    6 dmg (base damage halved 2026-12-18).
  - Mithril Chakram: 1 mithril + 1 iron, consumes the iron.
    9 dmg. Stone tier is below his start, never crafted.
  - Donut projectile 1.32m across, hit tolerance 1.5m (both
    3 fold), pierces out, returns to his current position
    damaging any hostile both passes, caught on arrival.
    Every hit slows movement 20% for 0.5s, stacking
    (each stack its own timer, x0.8 movement per stack).
  - Icons: dash previous starfall medallion, jump spin cone,
    attack chakram donut.
- Armor: cloth then leather.
- Auto-level text: +25% dmg, +4% speed, +15% crit, starfall
  barrage, +25% dmg, +30 HP, blink +50% distance, +15% crit,
  eclipse artillery.
- Skills allowed (16): all except bulwark/crossbow/roundhouse/
  thorns_poise.
- Anim: radiate, lean -0.05, swing 0.70, bounce 0.02, impact 1.4,
  blink ghost, chakram projectile spins, held visual empty.
  Sun halo, mage skin recolored.

## Gaps and Micheal calls (no inventing, flagged only)

1. RESOLVED 2026-12-19: auto-leveling only, level choices
   and skill points removed by Micheal's ruling; auto boosts
   apply, tree skills parked in dormant quarantine.
   Interpretations flagged for Micheal: Revive Grace once-per-run
   50%, Deadeye back +2.0 bonus. Elusive resolved
   2026-12-19: 25 inherent +10 L6 +10 L9, 45% cap.
   Bulwark resolved: L10 own 50 bubble, leap ally 20,
   never himself from the leap.
2. RESOLVED 2026-12-18: Artemis trap is free from level 1
   (rope, CD 20), entangling vines at level 5 (CD 15), no jump.
3. Hunting Bow recipe code 2 wood + 3 herb vs ruling 2 wood + 1 rope.
4. Vesta sanctuary/Grace dead (no zone creation), friendly beam
   heal absent, air jump present despite single-jump design.
5. Armor percent/blast tables uncalled; flat armor overwritten by
   recompute; Wukong born leather not applied to health.armor;
   cloth armor herb/cloth cost path broken (cloth recipe unloaded).
6. Adorned permanent tier3 / nemesis tier4 armor: declaration only.
   Nemesis Act 5 module uncalled. Heart of the Mountain drop
   (0.05% gold) and Armory permanence from memory: resource_drops
   table exists, permanence wiring not found in this audit.
7. Dagger crit bonus title-exact, double daggers one hit and weaker
   than iron, gloves weaker than Wukong fists, Iron Bomb icon blank,
   Vulcan bomb recraft mat drain, turret allowed but unobtainable,
   chakram return/spin title-exact, bomb projectiles no AoE,
   pierce kind does not pierce.
8. Bleed absent, poison blowgun-only, slows overwrite not stack,
   monk_slow unread.
9. Class select descriptions stale vs code (Zephyr -25 HP text vs
   -10 code, unlock prices in text vs meta costs, Merlin autos
   40% faster text vs proc x1.4, Vesta sanctuary text, Hyperion
   +40% projectile text matches damage not speed).
10. Held weapons render empty except tools; attack styles punch for
    most class weapons; idle/grip/layer flavor data unused;
    Wukong/Hyperion/Lilith reuse other skins.
11. Weapon upgrade keeps previous tier in inventory (comment says
    consumes); auto-craft is the only craft path in match.
12. Vulcan rat/rabbit auto-kill runs per frame while bomber,
    not on firecracker shot. Verify intent.
