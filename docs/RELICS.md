# Relics

Micheal 2026-12-18 overhaul, act gating 2026-12-19. Gold
act bands 0/0.5/1/2% (halved across the board
2026-12-20, chests with it): Act 1 has no gold, iron,
ironwood, beasts, or chests. The guaranteed floor node
is a seeded 25% roll where gold is allowed.

Rivals start Act 1 with zero relics at every difficulty
and gain one between acts, capped at five total. The
nemesis tops up to the difficulty ladder at arena setup:
Normal 1, Hard 2, Hell 3, Nightmare 4, Endless 5, and
never loses relics above the ladder.

Player: earn the relic, keep the relic, period (Micheal
2026-12-20). Only five relics owned at a time per class,
so only five ever show or activate on class cards, and
all earned relics stay on the character always inside
the active cap. Active cap: 2 until beat Normal, 3 after
Normal, 4 after Hard; Hell and Nightmare hold four,
and the fifth slot unlocks on Endless day 21. End of each act, a relic
screen animates in two random options, the first
synergy-aligned to your class tag or a tag you already
own. Cards show name, tag, and description. OK takes
one; at five owned, swap any one out by your choice;
Delete or Continue takes neither. Chests never reroll a
player's kit: at the active cap a chest pays jewels and
touches nothing, under cap it grants only a relic
neither active nor owned. Then the countdown hotloads
the next act with the usual cleanup behind the loading
cover.

Every earned relic is recorded to its class and saved at
earn time. Death, incomplete Act 4, and new runs delete
nothing. Apex Champion is removed; Act Four progression
success is the gambit: choose one grey relic to turn
uncommon and pick its affix. On Act 4 victory, choose one
relic as that character's prestige upgrade target. That
choice never deletes the other earned relics.

Weekly upgrade: one relic, one class, once per week. Offered
after the upgrade-target choice and through the nemesis
premium; the first upgrade that week spends it for every
class. Relic levels run 1-5: stats scale +25% per level,
levels 3 and 5 add new abilities: level 3 adds an extra
target, wider radius, an extra orbiting blade, and a higher
lifesteal cap; level 5 adds two more targets, two more
blades, and double proc rate. Levels 2 and 4 amplify what
you have (faster procs, wider radius), not new behavior.

Weekly reset keeps earned relics and frees the upgrade
slot.

Two relics of a tag give synergy tier 1; three or more tier 2.
Synergy bonuses and Brain bias are unchanged.

## Pool audit and redesign

| Relic | Tag | Effect | Audit |
|---|---|---|---|
| Blood Pact | blood | Hits heal 10% of damage dealt, max 3; healing items half | Was a damage stat stick; now lifesteal play |
| Vampiric Swarm | blood | Kills heal 5 and raise a shadow bat; healing items 25% weaker | Kept, creature kills now count too |
| Feather Step | dash | Kills refresh dash; +12% move speed; -15 max health | Was stat-only; now kill-chain mobility |
| Blink Strike | dash | Dash teleports behind nearest rival; next attack always crits | Crit-ready claim now actually wired |
| Dash Nova | dash | Dashing blasts foes passed | Kept, build-defining |
| Glass Cannon | crit | Back attacks +0.5 multiplier; half max health | Kept, description corrected |
| Crit Explosion | crit | Crits explode into nearby foes | Kept |
| Overcharge | crit | Relic abilities fire twice as often; -20 max health | Now covers autos, vortex, storm, orbital shots |
| Stormcaller Crown | storm | Lightning strikes toughest nearby foe every 3s | Kept |
| Static Core | storm | Hits arc lightning through nearby foes | Kept |
| Gravity Vortex | storm | Every 14s foes are pulled together | Kept |
| Auto Nova | auto | Shockwave around player every 12s | Kept |
| Auto Volley | auto | Arrows rain on nearby foes every 8s | Kept |
| Auto Big Shot | auto | Huge bolt hits toughest foe every 15s | Kept |
| Orbiting Blade Storm | auto | Three spectral blades circle at one speed and shred foes; instant-farms whole herb nodes while equipped | Kept |
| Tempest Heart | storm | Every 5th hit lightning; +15% projectile speed | New, pool doubled |
| Cyclone Sigil | storm | Every 10s knockback blast; +5% move | New |
| Stormglass Lens | storm | Hits slow; +15% secondary, +10% projectile speed | New |
| Auto Mortar | auto | Every 11s AoE shell on toughest foe | New |
| Auto Mend | auto | Every 9s heal 4% or shield; +10 HP | New |
| Auto Snare | auto | Every 10s slow nearby foes | New |
| Auto Lance | auto | Every 6s lance nearest foe; +4% damage | New |
| Dash Aegis | dash | Dash grants shield; +8 HP | New |
| Dash Trail | dash | Dash slows/damages nearby foes | New |
| Slipstream | dash | Dash -20% cooldown, +6% move, +10% sidestep | New |
| Crimson Aegis | blood | Rival kills grant 3 decaying shield; +8 shield, +5 HP | Reworked round 39 |
| Bloodrush | blood | Kills heal 2; +5% damage | New |
| Keen Edge | crit | +8% crit chance, +0.25 crit multiplier | New |
| Crit Cascade | crit | Crits refresh dash; +4% crit chance | New |
| Deadeye Lens | crit | Crits slow; +5% crit, +20% projectile speed | New |

Pool doubled 15 to 30 (Micheal 2026-12-18), every tag doubled:
storm 6, auto 8, dash 6, blood 4, crit 6. New relics carry
stats that scale with prestige level plus a behavior hook
(hit, kill, dash, crit, or periodic), so leveling changes
numbers and, at Lv3/Lv5, proc rate/radius/heal cap.

Every effect above has a live consumer in `game/main.gd`; bag
display lists title, tag, and description for each owned relic.
Vengeful Spirits was removed permanently from the pool and every
collection. Universal mechanic instead (Micheal): player kills
anything, 2 normal bats spawn to roost; at the 1-minute-left
mark the swarm starts and they come for the player. Separate
law: wild bats roost in every act, floor five; wolves are
nemesis-stage only.
Shrine Mastery now fully heals on portal relic grant instead of
rerolling a draft that no longer exists.
