# Team Synergy (beta)

Micheal, 2026-12-18: AI Brain class synergies, then Team
Synergy. Every class inherently has a way to help a friend,
and a friend helps back. It is built into the class, not a
relic and not luck.

Policy lives in `game/team_synergy.gd` (pure). Bodies,
movement, and effects live in `game/main.gd`
(`_tick_team_synergy`, 4 Hz decision tick, lag law).

## Who is a friend

Disposition decides the team:

- A **friend** rival helps the player.
- Every other rival (neutral, enemy, nemesis) helps the
  other rivals, never the player.
- **Vesta exception, explicit:** she prefers to heal injured
  rivals within 20 m, not the player, even when she is the
  friend. Player Vesta heals the friend instead (below).

No synergy ever damages its ally. A Brain also spares the
ally it just helped for 12 s instead of immediately hunting
them.

## The proof pair

- **Atlas** heroic leaps onto the closest friend by death
  and distance: death risk weighs up to 60, each metre costs
  1, so a dying ally farther away beats a scratched ally at
  his feet. Landing gives the friend a 20 shield and slams
  foes around them (18 damage, 1 s stun, 7.5 m), sparing the
  friend. Cooldown 10 s, leap range 24 m.
- **Vesta** heals the most injured rival within 20 m for
  20% of their max HP, bubbles them for 50, and knocks foes
  off them. Cooldown 10 s. Healing lands on her stat card.

Player side, same inherent rule: player Atlas leap landing
shields a friend inside the slam and never slams them;
player Vesta hearth dash heals and bubbles the friend and
its knockback spares them.

## Every class

| Class | Brain synergy | Cooldown |
|---|---|---|
| Atlas | Shield leap onto hurt friend, slam their foes | 10 s |
| Artemis | Rope trap slows the pursuer chasing a hurt ally (90%, 2 s) | 20 s |
| Zephyr | Grapple to the foe on a hurt ally, stun 3 s | 12 s |
| Vulcan | Blast foes off a hurt ally (15, slow, knockback), ally safe | 10 s |
| Merlin | Blink to ally, frost nova their foes (20, slow) | 20 s |
| Vesta | Heal injured rival in 20 m, bubble 50, knockback foes | 10 s |
| Lilith | Shadow step behind the foe on a hurt ally, stab 18, stun 2 s | 30 s |
| Wukong | Roundhouse foes off a hurt ally (20, stun, knockback) | 10 s |
| Hyperion | Blink to ally, light stun their foes (20, stun 2 s) | 12 s |

Trigger: ally hurt (75% Atlas, 85% Vesta, 70% others) or a
foe within 6 m of the ally. Peel classes need a foe to peel
unless the ally is under 45%.

## Tuning flags for Micheal

Beta numbers are Rook's where Micheal did not name them:
peel stuns (Zephyr 3 s vs player grapple 5 s), peel
cooldowns, Atlas leap range 24 m, Vesta heal 20% / bubble
50 (her player hearth numbers). Phone feel decides.
