# Gaps round thirty-one (2026-12-20)

Baseline pushed 3565a25, suite 561 exact. LANDED-HEADLESS
until pushed; phone verdict closes each item.

## Spawn ladder (Micheal 03:38)

Act 1: no iron, ironwood, mithril, Heartwood, farm plot
seeds. Act 2 introduces iron and ironwood at the old 2%.
Act 3: tier 2 at 4%, mithril and Heartwood arrive at 2%,
farm plot herb and resource seeds arrive. Act 4: tier 2
6%, tier 3 6%. Tables in match_loops (IRON_CHANCE,
TIER2_CHANCE, TIER3_CHANCE, IRONWOOD_SHARE, TIER3_FLOOR)
and act_gating MAX_TIER_BY_ACT. Scatter guarantees respect
the act gate. Gold unchanged. Herb node itself stays Act 1
crafting material; only farm plot seed drops gate to Act 3.
Named question: should the herb node also wait for Act 3?

## Artemis dagger and bow hide (Micheal 03:42)

Artemis always retaliates in melee range with her inherent
dagger, player and rival, hit-attempted law, bow held or
not. Hunting Bow recipe adds 1 hide. Ironwood Bow adds 3
hide. Repeater hide cost not stated, not guessed. Craft
refuses short hide; ready-light greys when short.

## Home pencil and face (Micheal 03:46)

Big Your Scavenger button removed. Pencil edit icon sits
next to the creator face portrait in the profile panel and
opens the creator. Farm button stays. Shot
docs/shots/round31_home.png inspected: face in gold ring,
pencil adjacent, no big button.

## Zephyr grapple stun (Micheal 03:50)

Success only: a grapple that connects and arrives stuns
foes within 3m for 5s, player and rival. Button spam,
failed grapple, and cooldown whiff stun nothing. Grapple
peel stays knockback only. Stun gate law applies: one
stun, 2s freedom, no refresh. The success event was
cleanly separable in code, so no hack was needed.

## No recipes in matches (Micheal 03:51)

Leak mechanism: the match Backpack listed Craft and Use
rows for seasonal crafted recipe items, and match catalogs
loaded those recipe and item resources. Removed: panel
rows, catalog loads, craft/use paths, dead reagent buff
folds, minimap recipe sight buff. Raw reagents still drop
as materials. Farm tiki cooking recipes untouched, pinned
as positive control. Match Bag stays raw materials only.

## Attack slow 20% (Micheal 03:53)

Attacking slows movement x0.80 for everyone, Atlas
included, player and rivals. Why it read absent: rival
slow folded into motor target speed only, and accel decay
meant a short swing window barely dented full speed; Atlas
was exempt outright. Motor now caps flat speed at the
slowed target at once. Cap is to target, never a per-frame
multiply, so stacking stays sane with no compounding.
Wukong slow pin updated to the motor fold truth.

## Proof

Pin tests/test_overnight_round31_1219.gd 38/38, red first
per slice. Neighbors green: act seeds, match loops,
resource pass and tiers, damage reaction, apex mirror,
Atlas retaliation, hub profile, farm status panel, Zephyr
synergy, round thirty pin, attack move slow, Wukong kick,
landmarks seasonal wiring, open batch three. Suite 561
exact, controls green, boot clean. INDEX triplicated.

## Phone verdicts owed

Spawn scarcity feel Acts 2 to 4, farm seeds Act 3,
Artemis dagger counter with bow held, bow hide cost feel,
home face and pencil, Zephyr stun success only, match
Backpack recipe-free, attack slow feel both sides.

## Sphere hitbox (Micheal 03:55)

Stuns and stuff use sphere hitboxes: 3D distance, height
counts, a tower escapes ground AoE. Atlas bash and leap
already read 3D distance; pinned ground Atlas versus tower
foe no stun, same height stuns. Zephyr 3m grapple stun is
a sphere. Cylindrical leaks fixed: Zephyr landing slam,
sanctuary zone heal and burn, class zone membership, monk
kick corridor. Intentionally cylindrical, named: root
traps keep the ground cylinder with the 1.6m height gate,
center portal blockers and rabbit bond radius read flat
map distance by design.
