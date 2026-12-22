# Stateful Rival Farms and Hidden Friendship

Design locked 2026-12-15 with Micheal.

SUPERSEDED IN PART 2026-12-19: Apex Champion removed;
Act Four success is the gambit affix upgrade, then
Extract or Face Nemesis. Pre-prestige nemesis is the
Mirror (your farm skin, worst-enemy archetype); the
named weekly nemesis and 1/2/6/1 split below apply
after first prestige. Apex ally/help lines are design
history, not current truth.

## Core idea
Every rival is stateful AI with their own farm. Not inflated stats.
Farm stock, herbs, fish, meals, furnace, friendship, grudges, kills,
gifts, quests persist between matches. Player does not watch farms in
real time. Player knows they exist, sees stats, mailbox notes, standings.

## Hidden discovery
No tutorial popup. Friendship is Easter egg discovery.
Hints only: rival hesitates, label tint shifts, gift prompt near mailbox,
farm note, rival spares player once, rival drops food instead of attacking.
Players figure it out by not killing, feeding, helping, questing.

## Seeded disposition per save
New game seed assigns each rival a hidden disposition:
- Never friendly: always hostile, nemesis potential, farm defenses grow.
- Neutral possible: stops hunting player, trades, special shop access.
- Friendly possible: only a couple per save. Helps in match, Apex ally,
  quests, gifts, rare shop, farm visits.
Player does not know assignment until behavior reveals it.
New game rerolls who can become what.

## Friendship inputs
- Runs without killing that rival.
- Gifts: fish, cooked meals, potions, herbs, rare koi.
- Quests: deliver item, clear creatures near their farm, spare them low HP.
- Help: heal, revive, defend from beast/raiders.
Negative: kills, stealing farm stock, breaking furnace/plots, betrayal
after friendly. Betrayal is remembered.

## Rival farm state
Per rival: herbs, potions, fish_stock, meals, furnace built, plot tier,
pond tier, shards banked, friendship hearts, grudge, kills by player,
gifts received, quest stage, disposition seed.
Offline growth capped like player farm. Matches feed rival farms through
what they farm/craft/loot. No fake inflation.

## Benefits
Neutral: no hunt, trade prices, bait/herb shop.
Friendly: ally in act, special shop, rare seeds, koi bait, quest rewards,
Apex help, farm visit scene.
Never friendly: nemesis scaling, farm traps, bounty rewards.

## UI
Hub Collection: rival roster, hearts only after discovery, farm stats
only after meeting/trading. Mailbox notes hint quests.
Match HUD: tiny tint on rival label after first hint, no explicit meter
until friendship discovered.

## Implementation order
1. Meta rival_state dict seeded disposition, persist save version.
2. Kill/gift/spare tracking hooks.
3. Brain aggression reads friendship: friendly no hunt, neutral low.
4. Mailbox quest notes, gift interaction farm hub.
5. Rival farm offline growth and standings.
6. Special shops and Apex ally.
Pins: seeded disposition deterministic, friendly rival does not hunt,
betrayal remembered, gift increments hearts, never-friendly cap.

## Numbers audit 2026-12-15
Distribution exact 1 friendly, 2 neutral, 6 enemy, 1 nemesis among 10 (nine match names plus Orin the farm neighbour; exactly two neutrals is Micheal's ruling, 2026-12-18).
Caps never 100, neutral 600, friendly 1000 points, 10 hearts.
Thresholds 200 tint, 400 stops hunting, 600 trade, 800 ally, 1000 Apex.
Gifts diminishing, kill per run, betrayal permanent cap drop.
Champion separate body from Vex. Ally cannot kill Apex below 25%.
Rival farm offline capped harder than player, standings derivable.

## Farm decisions 2026-12-15
Pond deed shards plus forged upgrades, sane prices.
Rare ingredients from matches/pond night.
Death: no shard cost, materials collected that run not brought home,
everything else retained except buffs/loadout.
Time gates on player clock, not arbitrary timers. No quick game.

## Locked roster math 2026-12-15
Ten named rivals per seed: 1 friendly game-changing unlock, 2 neutral
cool specific things, 6 always enemies, 1 nemesis boss Act 4
god-powered class-specific unseen until end. Nemesis hate mail.
Prestige tiers easy/medium/hard/brutal/nightmare, keep one
relic/heirloom upgraded, leveling resets, farm stays.
Four Acts multiplayer main show rankings; single player endless.
Cartridges home PC collect/trade mini games.
Each rival own hate mail voice; becoming friends flips it to funny pun mail.

## Friend gifts locked 2026-12-15
PC, epic fishing rod, epic hoe + watering can, epic cook set, sprinkler, gift field, farm radio, Victrola. Radio and Victrola are the final gifts. Nemesis versions sabotage each system.
Gift field: plots nine to fifteen open for purchase and render.
