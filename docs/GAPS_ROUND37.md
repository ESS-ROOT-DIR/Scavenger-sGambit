# Gaps round thirty-seven (2026-12-20)

Baseline aa68ff0, suite 561 exact. Pin red 10 FAIL controls green, green 18/18.

## Shadow bats
Vampiric Swarm summon is now shadow_bat kind: red skin, black collar trim, no HP bar (eyes docs/shots/round37_shadow_bat.png, wild bat beside it keeps bar). Brain sight/engage 999 map-wide, foe list adds prey creatures, actively hunts instead of hovering owner. Damage lifesteals owner 20% shaping, player and rival owners. Enemies can kill it, owner damage zero in Health.

## Shield and HP stacking rework
Before: shield cap 100% max HP, overheal +50%, Hyperion bubble uncapped, total bubble over 200% HP. HP flat bonus full, percent uncapped multiplying everything (pin case 100 base +200 flat +100% = 400).
After shaping: total bubble shield plus overheal every source caps 50% max HP. HP percent capped +25%, flat bonus past 60 counts half, player and rival same formula (pin case 400 to 250). Bulwark 50 on Atlas 140 and Merlin 20 on 70 sit under cap untouched.

## Atlas leap-bash
Before leap horizontal 9 m/s, air 0.89s, landing 8.03m, bash radius 7.5m, just short.
After LEAP_DISTANCE_MULT 1.5 to 1.35 (landing about 7.2m), SHIELD_BASH_RADIUS 7.5 to 8.0. Leap away, bash same target, no running. Shaping.

## Iron node yield, recipes untouched
Before Act2 tier1 iron node: 8 hits, 48 HP, 4 yields at 1 iron = 4 iron (tier2 node 16). Sword 4 iron one node, armor 3 iron under one node.
After drop only: iron 4 hits, 24 HP, 2 yields at 1 = 2 iron per node (tier2 richer node 4). Sword 4 iron needs 2 full nodes, armor 3 iron roughly 2 more nodes (1.5). Total sword plus armor 7 iron, 3.5 nodes. Survivalist starting 2 iron named exception, heirloom extra iron named. Rival parity same node economy.

## Phone verdicts owed
Shadow bat hunt/lifesteal feel and red-black read, shield cap feel, Atlas leap-bash synergy, iron farming pace Act2.

## Relics always, stats rival-only
Second earned relic invisible mechanism: display read run list only, earned collection pending/swapped invisible. Display union earned plus run. Correction 05:38 supersedes Act1 clean entirely: all earned relics stay on character always every act including Act1 new match, max five active, swap choice over five. Restore grants immediately. Rivals named: no persistent earned collection, rival draft between acts unchanged, Act1 rival start clean stands as separate symmetry question.
Stats audit: class kills/damage/damage taken rival-only already, creature death records no class kill, rival kill records. Mini quest collect quotas named exception, quest items not card stats.
