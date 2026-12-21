# Rival Roster and Prestige Gate

Locked by Micheal, 2026-12-18; difficulty presentation,
grading, and the Mirror updated 2026-12-19.

## Roster by difficulty

The roster is the rival count. Source of truth:
`game/rival_roster.gd`.

| Difficulty | Rivals | Roster |
| --- | --- | --- |
| Normal | 3 | Atlas, Artemis, Zephyr |
| Hard | 5 | + Vulcan, Merlin |
| Hell | 7 | + Vesta, Lilith |
| Nightmare | 9 | + Wukong, Hyperion |

Normal rivals are the only ones you can run into on Normal.
Each higher difficulty adds its pair to the roster, so
Nightmare fields the whole pantheon. Rival bodies rebuild
when the difficulty tier changes; spawn ring, relic drafts,
supply cache, and portal drives all size to the roster.

Match names keep the existing name-to-class pairs: Iris is
Atlas, Mara Artemis, Vex Zephyr, Bram Vulcan, Koda Merlin,
Sable Vesta. Nyx (Lilith), Jin (Wukong), and Sol (Hyperion)
are new match names, flagged for Micheal. Orin the grunt
retires from matches and stays a farm neighbour.
`rival_state.gd` now carries all nine match names plus Orin,
split 1 friendly / 2 neutral / 6 enemy per seed, so every
rival has disposition, friendship, and farm state for their
stat card. Before first prestige there is no named nemesis:
the Mirror (your farm skin wearing your worst enemy's
mantle, picked from the scoreboard) is the nemesis. Apex
Champion is removed; Act Four success is the gambit affix
upgrade, then Extract or Face Nemesis.

Difficulty is a fat slider with Normal and Nightmare labels
at the ends only; the Hard and Hell stops exist unlabeled.
Graded down 2026-12-19: Normal x0.85, Hell = old Hard,
Nightmare = old Hell, Hard stays. No rival count, no roster
tooltip: who shows up is the surprise.

Inherent starting weapons keep player parity: rival Artemis
starts with the stone dagger, rival Hyperion with the iron
chakram and upgrades from there.

## Prestige first gate

Beat the Nightmare Nemesis. Beating Act Four unlocks the
next difficulty and the nemesis after it is free loot if
you win; the only divergence is prestige needs the
Nightmare nemesis kill itself (Micheal 2026-12-21). No
prestige tier at all before that kill is in the record,
however many wins are farmed. Higher tiers stack
difficulty wins and class breadth on top. Source of
truth: `game/prestige.gd`
(`first_gate_met`, `first_gate_text`).

## Scoreboard identity

Death and Act Four victory scoreboard rows carry character
icons and normalized names: the header names the player
archetype (You, Atlas); rival rows read the person only
(Iris), never the class name, never the Apex Champion
rename. Pre-prestige nemesis rows read Mirror. Zero
acts and zero rivals do not render.

## Rival stat cards

Tap a rival row (icon or name) on the scoreboard and their
farm stat card opens over the board; Back returns to the
board untouched. The card tracks disposition (neutrals and
the nemesis read plainly), friendship hearts and tier,
grudge, betrayals, gifts, quest stage, this run's damage
dealt/taken and kills, lifetime kills by the player, damage
both ways, healing done, and farm stock (herbs, battle
elixirs, meals, fish, shards banked, furnace, plot and pond
tiers; empty farm says so in one line, no zero clutter).
Lifetime stats record through the same point as the
scoreboard. Killing a rival at truce or better is betrayal:
permanent friendship cap drop. Source: `game/rival_card.gd`.

## Actor skins

All nine classes wear their Hero character creator preset
body, player and rivals alike (Atlas armillary shield,
Artemis bow, Zephyr wind ribbons, Vulcan goggles and bomb,
Merlin crescent staff, Vesta flame, Lilith wings, Wukong
monkey tail, Hyperion halo ring). Rivals build low tier,
the player medium, actor shadows off with blob grounding,
detail parts cull by size. Seam: `game/actor_skin.gd`.
