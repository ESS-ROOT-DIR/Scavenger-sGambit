# Relics

One shared pool for every class. No choice and no shrine draft:
survive the act clock, reach the purple portal alive, and one
unowned relic is automatically granted. Acts 1-4 therefore grant
four relics in a full clear. The artwork loading screen and gold
countdown carry the player into the next act.

Relics stay forever in the collection of the class that earned
them: Atlas relics work only for Atlas, Artemis must earn her own.
Draws are without replacement within each class, so one class is
never granted the same relic twice, while another class may earn it
for its own collection. Legacy shared relics migrate to the
last-played class with no loss. There
is no cap yet. A cap and a prestige keeper choice are later design
decisions, not invented here. Weekly reset does not wipe relics.

Rivals are auto-granted from the same pool between acts into
their own archetype/class collection, weighted toward synergy tags. Two relics of a tag give synergy
tier 1; three or more give tier 2.

## Pool audit and redesign

| Relic | Tag | Effect | Audit |
|---|---|---|---|
| Blood Pact | blood | Hits heal 10% of damage dealt, max 3; healing items half | Was a damage stat stick; now lifesteal play |
| Vampiric Swarm | blood | Kills heal 5 and raise a shadow bat; healing items 25% weaker | Kept, creature kills now count too |
| Feather Step | dash | Kills refresh dash; +12% move speed; -15 max health | Was stat-only; now kill-chain mobility |
| Blink Strike | dash | Dash teleports behind nearest foe; next attack always crits | Crit-ready claim now actually wired |
| Dash Nova | dash | Dashing blasts foes passed | Kept, build-defining |
| Glass Cannon | crit | Back attacks +0.5 multiplier, crouched ambush; half max health | Kept, description corrected |
| Crit Explosion | crit | Crits explode into nearby foes | Kept |
| Overcharge | crit | Relic abilities fire twice as often; -20 max health | Now covers autos, vortex, storm, orbital shots |
| Stormcaller Crown | storm | Lightning strikes toughest nearby foe every 3s | Kept |
| Static Core | storm | Hits arc lightning through nearby foes | Kept |
| Gravity Vortex | storm | Every 14s foes are pulled together | Kept |
| Auto Nova | auto | Shockwave around player every 12s | Kept |
| Auto Volley | auto | Arrows rain on nearby foes every 8s | Kept |
| Auto Big Shot | auto | Huge bolt hits toughest foe every 15s | Kept |
| Orbiting Blade Storm | auto | Three spectral blades circle at one speed and shred foes | Kept |

Every effect above has a live consumer in `game/main.gd`; bag
display lists title, tag, and description for each owned relic.
Vengeful Spirits was removed permanently from the pool and every
collection. Universal mechanic instead (Micheal): player kills
anything, 2 normal bats spawn to roost; at the 1-minute-left
mark the swarm starts and they come for the player.
Shrine Mastery now fully heals on portal relic grant instead of
rerolling a draft that no longer exists.
