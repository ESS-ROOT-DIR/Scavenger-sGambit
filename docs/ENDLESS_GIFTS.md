# Endless Heart Gifts and the Weekly Friend

Design locked with Micheal, 2026-12-18. Implemented in
`game/endless_gifts.gd`, wired in meta, main, and hub
Rivals cards. Mailbox stays mail list only.

## The loop

Endless is locked until first prestige (beat the
Nightmare Nemesis; beating Act Four alone unlocks the
next difficulty, the nemesis is free loot). That makes
Endless the post-mastery farm, and
its rare drops are heart gifts: items that exist only to be
mailed to a rival to raise their hearts.

- Gilded Heartseed: +1 heart, common gift drop.
- Moonpetal Brooch: +2 hearts.
- Eclipse Keepsake: +3 hearts, rare.

Rival kills in Endless drop a gift 20% of the time,
creatures 5%. Nothing drops outside Endless, ever. Gift
stock survives the weekly reroll on purpose: saving is the
play.

## Balancing your own scales

Same cap for everyone (Micheal 2026-12-20): 1000
friendship, ten hearts, every disposition. Mailing
someone already at 1000 is refused, no gift wasted.

- An enemy who reaches 1 heart (100) becomes neutral,
  stops hunting you, and stops blocking the relic center.
- The nemesis is taken care of separately: gifts refused,
  friendship never moves, never the weekly friend, always
  blocks the center. You cannot gift your way out of a
  nemesis.
- Betrayal drops one step: friendly to neutral, neutral to
  enemy.

## The weekly friend

Once a week on hub Rivals cards, pick one rival as the
weekly friend. They take the friendly disposition (swapped
with whoever held it, so the split holds). Same 1000 cap.
The pick is locked for the week.

If their hearts are maxed that week, they give their
legendary gift, once that week: the next unowned epic
friend gift (Gift Field first, then Epic Fishing Rod, Epic Hoe
and Watering Can, Epic Frying Pan Cook Set, Legendary
Sprinkler, Farm Radio, Victrola; the Home PC already
lives in the house and is not a gift), or 250
gold when every epic is owned. Radio and Victrola are
the final gifts; playback wiring lands with their
assets, ownership persists now.

So the decision every week is real: spend gifts now to
neutralize enemies and unblock centers, or save them to
max the friend and take the legendary. Maxing from zero is
10 hearts of saved Endless drops, roughly a week of
farming rivals, not one lucky drop.

## Daily favors

The weekly friend's card carries a daily favor (round
one hundred eleven, Claude spec relayed by Micheal
2026-12-22). Once per real day, midnight UTC like rival
visits, the ask rotates: 10 herbs, 8 berries, 3 fish
(cookable fish, lowest first, koi never spent). Bring
the goods for +1 heart and +5 gems; the seventh favor
of the week pays a +25 gem bonus, 60 gems across a
full week. Seven favors carry the friend to 7 hearts
before Endless, and Endless gifts cover the last 3 for
the legendary. The favor needs the weekly pick first,
refuses at max hearts with goods kept, and a short bag
reads Need on the button. Amounts are shaping for
Micheal's feel call; missing a day means no weekly
bonus that week unless the bonus moves earlier.

## Where it lives

- Drops: main.gd rival/creature player kills, Endless only.
- Gift and pick: hub Rivals cards, actions above stats.
- Tracking: rival cards show hearts out of ten and tag the weekly friend.
- Persistence: gift_stock and weekly_friend in meta save;
  New Game clears both; weekly reroll clears the pick,
  never the stock.
