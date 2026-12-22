# Round ninety-six: spectral blades herbs, Vulcan back reflect

Baseline `415828c`. Micheal 2026-12-22 06:34 EST:
"Spinning spectral blade relic, instant farms herbs
if equipped. Vulcan, 60 seconds internal cooldown,
back attack only. When Vulcan gets hit from the
back, 0 damage taken, damage is reflected as a fire
damage DoT on attacker and stuns attacker for 3
seconds."

## Level audit

The reflect rides L9 Living Fuse, the late tanky
tier beside +40 HP and regen 4 HP/s. L8 and below
take the back hit normally. Bram parity at L9.
Name already fits: hit him in the back, the fuse
lights.

## Landed

- Orbiting Blade Storm equipped instant-farms whole
  herb nodes for any class, through the same
  `_class_instant_farms` seam as Artemis/Vesta.
  Herbs only, never trees. Relic text and
  `docs/RELICS.md` promise it.
- Rival parity: a rival carrying the relic takes
  the whole herb node into their own bag on the
  first swing (`_on_node_damaged` branch,
  `_instant_farm_node` generalized to any farmer).
- Whole node never pays zero: a tier-1 herb node
  holds 18 HP against 24 vegetation yield damage
  (halved 2026-12-20), so floor math paid nothing
  for Artemis/Vesta instant herbs. Instant farm
  pays one yield minimum. Halving above that
  stands. Stale neighbor counts moved to current
  law: Vesta tier-3 herbs 8, Wukong tier-2 tree 6.
- Vulcan L9 Living Fuse in Health, both sides:
  back attack only (behind geometry dot < -0.5 or
  force_back), hostile only, 60s internal
  cooldown ticked in physics, act start clean
  resets it. Zero damage taken, bubble untouched,
  attacker bleed never applied. The whole hit,
  back bonus included, reflects as fire damage
  over 3s (status stack, orange tick numbers,
  kill credit Vulcan) and StunGate stuns the
  attacker 3s. Front hits never spend the ICD.
  Second back hit inside the window lands normal.
- Behind geometry now reads for weaponless kit
  hits too, so a back kit hit flags back and can
  trigger the reflect. Atlas back immunity still
  suppresses the back flag and bonus.
- Passive table, detail, and effects carry
  `back_reflect` at L9; main arms it from the
  passive table only, player and Bram, never a
  relic or gear key.

## Proof

- Pin `tests/test_overnight_round96_1219.gd`
  13/13, red-first 6 FAIL (blades herb, relic
  text, zero damage, fire DoT, stun, Bram
  absent on Normal roster). Manifest rows pin
  13 and shot.
- Eyes: `docs/shots/round96_vulcan_living_fuse.png`
  viewed, Lv9 Living Fuse row reads "+40 HP,
  regen 4 HP/s, back-hit reflect" inside the
  panel. Detail text is in the pin's table read.
- Neighbors green: class instant farm 15/15,
  orbiting blades 19/19, passive table 17/17,
  Atlas retaliation 12/12, bleed kill 18/18,
  round seventy-six 8/8.
- Named neighbor mismatch, untouched:
  auto-leveling pin 10/13, armor reads 3 from
  saved gear in the VM save, not this round.
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red. INDEX 1,573 files triplicated
  md5 `96001649...`.

Phone verdicts owed: blades herb swing feel,
back reflect fire/stun read, L9 timing feel.
