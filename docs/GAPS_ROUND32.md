# Gaps round thirty-two (2026-12-20)

Baseline pushed b08e42d, suite 561 exact.
LANDED-HEADLESS until pushed; phone verdict
closes each item.

## Portrait and pencil in that panel (Micheal 04:12)

"no portrait and no edit button for character
player in that panel."

Mechanism: round thirty-one put the creator face
and pencil in the top-left profile panel. The
homestead panel bottom-right, the panel he meant,
had only the farm rename pencil. Now the
homestead panel carries its own row above the
Farm button: current creator face portrait in a
straw ring, pencil edit icon beside it opening
the vessel creator, Your Scavenger label. Face
rebuilds on creator save, same as the profile
face. No big button.

Eyes: docs/shots/round32_home.png inspected at
1280x720, portrait and pencil inside the panel,
Farm button below, panel fully on screen.

## Play routing (Micheal 04:12)

"hitting play takes you to class selection
instead of match selection. hitting back from
class selection is the only way to get to cmatch
selection and shard shop."

Mechanism: matches entry read the persisted
death_return flag and jumped straight to class
selection when set. Dying set it, and nothing on
the hub Play path cleared it, so Play kept
landing on classes. Now entry is match selection
always: Acts, Endless, Shard Shop, difficulty
buttons. The stale flag clears on hub Play and
on matches entry. Acts and Endless open class
selection; Back from classes returns to match
selection. Death Restart also lands on match
selection now, one tap to Acts.

Eyes: docs/shots/round32_play.png match
selection with shard shop and difficulty;
docs/shots/round32_classes.png class selection
after Acts, Seed and Back bottom right.

## Proof

Pin tests/test_overnight_round32_1219.gd red
first 8 FAIL with positive controls green, then
13/13. Neighbors green: hub profile 20/20
(exact button list moved with the new pencil),
matches layout 24/24, round thirty-one 38/38,
farm status panel 21/21. Suite 561 exact,
controls 1 green + 6 red, boot clean. INDEX
rebuilt triplicated identical. Manifest every
tests file exactly once, round32 pin and shot
rows added, import and uid pairs generated.

## Phone verdicts owed

Portrait and pencil visible inside the
homestead panel on his phone aspect, pencil tap
opens creator, Play lands on match selection
with shard shop and difficulty, Acts opens
classes, Back returns to match selection.
