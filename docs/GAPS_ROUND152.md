# Round 152: Relic Mastery

Baseline d796643. Micheal 2026-12-23: level 10 XP
becomes relic XP in Endless, max a relic with all
three affixes, Own it, any class or tradable, gems
to unlock, farm Shop is the workstation.

## Law landed

- Endless only. Overflow XP past player level 10
  banks during the day, settles at morning, leave,
  and death. No fight noise; settlement lines toast
  at morning and print on the summary, last settle
  also reads in the Shop.
- Split equally among current class owned relics
  eligible to level. Floor share, remainder banks
  in meta, no XP lost to rounding. A bank smaller
  than the eligible count banks whole.
- Affix gates: grey max level 2, one affix max 3,
  two affixes max 4, three affixes max 5. XP banks
  toward a gated level; a relic whose bank already
  covers the next climb stops taking split until an
  affix opens the gate.
- Affixes climb defense, offense, synergy, one of
  each. Draft rolls seed the first; Gambit now adds
  the next missing kind with a pick of three.
- XP costs shaped from the Endless economy: rival
  kill 25, animal 12, farm nodes on top, roughly
  400-800 overflow XP a level 10 day. Costs 100 /
  250 / 500 / 1000, full climb 1850 into one relic,
  shared across up to five eligible. Feel call his.
- Secret Endless nemesis: one roll each morning
  for one enemy slot, 1% day one graded to 20% cap
  from day 21, one at a time, stays through that
  day's respawns. Reveal and rewards preserved:
  +25 shards, +5 gems, plus the mastery seal.
- Seal plus ready relic (level 5, three affixes)
  plus 100 gems at the farm Shop Owns it. Refusals
  name the exact reason, ready-light law.
- Owned relic leaves the class five into the vault,
  origin class stamped, any class equips within the
  active cap 2/3/4/5, vault copies equip first.
  Synergy affix dormant on the wrong class, plain
  text in Shop, class detail, and draft rows.
  Duplicates allowed as trade stock, one copy of a
  relic id equipped at a time.
- Tradable at the Shop: trade to a rival, intact
  with level, affixes, origin, leaves the vault for
  good, +300 friendship, transfer logged. Nemesis
  refuses. Export/import data model carries the uid
  so a transfer never duplicates.
- Shop workstation rides the existing farm Shop
  panel: dirt path, toggle, Sell materials, ready
  light, and click-off untouched.

## Save behavior

- New fields: relic_mastery, vault_relics,
  mastery_seal_ready, mastery_xp_bank,
  last_mastery_settlement, traded_relics. Load
  cleans every entry; affixes rebuild from the
  table, unknown relics/classes drop.
- Migration: mastery entry seeds from kept level
  and the single earned affix on first read. Earned
  levels past a gate stand, never taken away.
- New Game wipes mastery, vault, seal, bank,
  settlement, and trade log with the relics.
- Profile slots: vault and mastery live in the
  profile meta save, isolated per slot like relics.

## Named limits

- Player-to-player server trade has no transport
  yet; rival trade at the Shop is live, export and
  import carry the whole relic for a future mailbox
  or server handoff without duplication.
- XP costs and +300 friendship trade pay are
  shaping numbers, Micheal's feel call.
- Phone verdict owed: Endless day past level 10
  settle readout, morning nemesis secrecy, seal to
  Shop Own flow, vault equip on another class with
  dormant synergy, trade away.
