# Round one hundred forty-eight: lag growth and frozen Nemesis relics

Micheal 2026-12-23: lag grows the longer a run
goes, and in the Nemesis stage rival relics sat
frozen doing nothing even though bystander rivals
should not even be loading. Baseline bea395c.
Five domain audits ran first: lifecycle, Nemesis
bystanders, combat hot paths, world and physics,
UI and resources. Fixes landed through one gate.
Nothing here is phone-verified yet.

## What was actually growing

The audits proved growth, not a vague heavy act:

- Ordinary dead creatures and roost bats stayed in
  the hot creature array, target group, blob shadow
  list, and per-frame scans for the whole act.
  Interleaved kills grew creatures 15 to 35, all
  dead and retained, main children 49 to 157.
  Kill-all probe: nodes 3,762 to 4,726, processing
  callbacks 43 to 107, physics callbacks 228 to
  261. Act 4 simulation for 40 seconds grew nodes
  5,842 to 7,119 and meshes 4,227 to 5,144 while
  world children stayed flat. Growth was actors.
- Nemesis bystanders were hidden, not parked.
  Nightmare probe: 7 bystanders, 1,045 nodes, 854
  meshes still in tree. Their orbital blades were
  siblings parented to main, so hiding the rival
  did not hide the blades: 21 blade roots and 126
  meshes visible and frozen. That is the exact
  frozen relic read Micheal reported. The stuck
  watchdog and stun expiry also resurrected
  bystander brains after about 5 seconds; probe
  rivals moved 6.6 to 8.2 metres invisibly.
- Rival companion registry survived act cleanup
  after its nodes were freed. Same-scene retry at
  lower difficulty could keep 9 stale entries.
- SummaryTimeline accumulated one node per ended
  run in the same scene.
- Creature trim jitter minted unique materials
  into static caches forever: 25 creatures per act
  across 8 acts grew materials 24 to 77 and glow
  materials 7 to 34 after bodies were freed.
- Health ticked physics on roughly 174 to 203
  nodes per act, including resource nodes, with no
  timed state. StatusEffects kept processing with
  zero stacks. Player effect totals refolded at
  frame rate. Foe lists rebuilt dozens of times
  per frame. Height sampling for shadows, floor
  failsafe, orbs, and bats used the analytic noise
  field per actor per frame.
- Resource trees built unique primitive meshes per
  node: 48 unique meshes across 12 trees in the
  red pin. Player Orby built a cylinder mesh and
  material per shot. Beeps built a throwaway audio
  player per note: 1 to 13 players after 12 notes.

## Fixes landed

Lifecycle and actors:

- Dead ordinary creatures leave the hot creature
  array and target group at death. Brain, motor,
  health, attacker, and status callbacks stop.
  Only the death-fall animation finishes, then it
  hides and stops. Non-spawn-plan corpses free
  after the fall. Spawn-plan corpses park out of
  the hot set so Endless morning can restock the
  same animal slots; roost bats and summons never
  revive into population growth.
- LOD, floor failsafe, boundary clamp, separation,
  talk bubbles, neutral reputation, Auto-Cracker,
  stuck watchdog, stun expiry, charmed targeting,
  rabbit attraction, synergy, traps, and blob
  shadows skip dead or bystander bodies.
- Act cleanup clears the rival companion registry,
  frees companion nodes and rival orbital blades,
  clears blade meta, frees parked spawn-plan
  corpses, and invalidates foe snapshots.
- SummaryTimeline is one reused node.

Nemesis bystanders:

- Bystanders park out of tree while keeping their
  slot in the rival array for index alignment.
  Process mode is disabled, callbacks stop, brain
  target clears, status and slows clear, collision
  layer and mask zero, shapes disable, target and
  collector groups drop, sibling relic blades and
  companion nodes free, blob shadows hide.
- Rival companion sync excludes bystanders and
  prunes invalid entries before typed assignment.
- Foe and ally candidates exclude bystanders in
  player, rival, turret, summon, and charmed
  branches. Rival relic tick already skipped them;
  now their blades are gone before the arena tick.
- Next act placement unparks the body, restores
  process mode, groups, collision, and respawn.

Combat hot paths:

- Health physics-processes only while overheal,
  decaying bubble, inherent refill, or back-reflect
  cooldown needs a tick. Bubble pool scans iterate
  keys instead of allocating value arrays.
- StatusEffects processes only with live stacks.
  Expiry compacts entries in place, health node is
  cached, credit source resolves once per tick,
  slow publish writes only on change. Damage emit
  cadence is unchanged, so scoreboard, stealth,
  lifesteal, death, and kill credit keep their
  per-tick contract.
- AutoLevels totals cache by class and level.
  Player effect totals cache as one dictionary,
  keyed by class, level, unlocked skills, run
  relics, relic affixes, armor affix, kept relic,
  and legendary gear. Addition order per stat is
  preserved. Relics-by-id caches until the relic
  list changes.
- Foe and ally lists snapshot per frame and
  physics frame, keyed also by act, run state,
  player stealth, creature count, and each rival
  disposition, alive, stealth, bystander, ally,
  and provoked state. Death, cleanup, summon, and
  roost-bat spawn invalidate. Membership and order
  are the uncached builder's exact output.
- Rival relic tick uses roster index instead of
  find, caches effective owned relics by owned
  hash, archetype, and level, mutates timers in
  place, skips orbital work when no blades are
  wanted or present, reads the foe list once for
  all blades, and marks blades transition
  transient at creation.
- Player Orby tracer shares one mesh and material.
  Fire zones and sanctuary now ride the foe and
  ally snapshots instead of rebuilding lists per
  zone per frame. Burst cadence is unchanged.

World, physics, resources:

- Heightmap gains a baked 121 by 121 bilinear
  grid for per-frame reads. Blob shadows, floor
  failsafe, XP orbs, gem drops, and bat flight
  use height_at_fast. Analytic height_at remains
  gameplay truth for spawns, nav, and placement.
  Invisible blob shadows skip height work.
- Nav walkable cache keys off stored input
  snapshot instead of hashing obstacles and inputs
  every call. Line-blocked caches by endpoint
  cells and cache version, bounded at 512 entries.
- Brain ceiling check caches negative results for
  the same 0.15 second window as positive results.
  Craft recipe order caches by priority and recipe
  list identity.
- Creature trim jitter quantizes to 9 steps, so
  material and glow caches stop growing per body.
- Resource node meshes share by exact dimensions:
  tree trunk, canopy, cap, branch, rock, iron
  fleck, herb sprig, herb cap, plus tree detail
  and rock detail meshes. Twelve trees now share
  at most 8 unique direct meshes in the pin, down
  from 48.
- Beep audio uses a four-player SFX pool.
- Main class-weapon reads use the existing preload
  instead of load per call.

## Proof

Red first pin, tests/test_overnight_round148_1219.gd:
3 PASS and 13 FAIL before fixes, with the frozen
bystander visuals, parked-bystander, dead-creature,
companion registry, effect cache, foe snapshot,
height, resource mesh, tracer, and beep checks red.

After fixes:

- Round 148 pin: 16 PASS exact, 0 FAIL, script
  errors 0, parse errors 0, engine errors 0.
- Neighbors: round 147 pin 19 PASS exact, round
  146 pin 18 PASS exact, round 145 pin 14 PASS
  exact, round 144 pin 7 PASS exact.
- Full suite: 561 PASS exact, floor 561, 0 FAIL,
  boot clean, truth-gate controls 1 green and
  6 red called right.
- INDEX rebuilt and triplicated after this doc.

Positive controls ride the pin: live Nemesis bodies
stay visible in tree, active Health decay still
ticks, active bleed still damages, effect values
match cached totals and change on level-up, foe
snapshot membership is non-empty and stable, baked
height stays within 0.25 metres of analytic height
at sampled points.

## Named limits and risks

- Phone verdict owed. Headless counts prove the
  sources are cut; only Micheal's phone proves the
  lag curve. Needed: long Nightmare run, Nemesis
  arena with no frozen relics or invisible actors,
  act transitions and same-scene retry, Endless
  morning animal restock, HUD and minimap truth.
- Baked height is bilinear over a 1 metre grid.
  Blob shadows and floor failsafe can sit a few
  centimetres off analytic ground on sharp pad
  feathers. Gameplay placement still uses exact
  height. Phone eyes on pad edges decide if the
  shadow read is acceptable.
- Beep pool steals the oldest voice past four
  simultaneous beeps. Before, voices were
  unbounded throwaway players. If companion voices
  ever stack past four in a fight, the oldest note
  cuts. That is the named trade.
- Dead spawn-plan animals remain as parked corpse
  objects out of the hot set until Endless morning
  or act cleanup. They do not tick, target, or
  render after the fall. This preserves Endless
  restock without reviving roost bats.
- Bystander rival objects remain allocated out of
  tree for roster index alignment. They do not
  process, render, collide, target, or own blades
  or companions in the arena. Next act placement
  revives them.
- Not landed in this round: projectile and melee
  arc pooling, structure piece mesh sharing, edge
  smoke particle reduction, icon texture memory,
  full HUD dirty-check pipeline, farm HUD mirror
  churn, SoundBank sharing. Audits measured these
  as bounded churn or baseline cost, not the
  run-length growth Micheal reported. They stay
  named here instead of being silently claimed.
  Fire zone burst cadence also stays as shipped;
  changing it is a visual call for Micheal.
