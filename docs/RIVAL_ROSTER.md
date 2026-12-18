# Rival Roster and Prestige Gate

Locked by Micheal, 2026-12-18.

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
retires from matches and stays a farm neighbour; the farm
roster in `rival_state.gd` is unchanged.

Inherent starting weapons keep player parity: rival Artemis
starts with the stone dagger, rival Hyperion with the iron
chakram and upgrades from there.

## Prestige first gate

Beat Act Four on Nightmare. That is the first gate to
prestige: no prestige tier at all before a Nightmare victory
is in the record, however many Normal wins are farmed.
Higher tiers stack difficulty wins and class breadth on top
of the Nightmare win. Source of truth: `game/prestige.gd`
(`first_gate_met`, `first_gate_text`).

## Scoreboard identity

Death and Act Four victory scoreboard rows carry character
icons and normalized names: the header names the player
archetype and class (You, Atlas), rival rows read name and
class (Iris, Atlas), never the Apex Champion rename. Zero
acts and zero rivals do not render.
