# Gaps round twenty-four (2026-12-20 overnight)

Status: LANDED-HEADLESS in the VM tree. Not pushed by
this round; parent integrates and pipes. Nothing closes
on tree alone; Micheal's phone retest closes each item.

Baseline untouched first: suite 561 PASS exact / floor
561 / 0 FAIL, controls 1 green + 6 red, boot clean.
Pin `tests/test_overnight_round24_1219.gd` written red
first (10 transition fails, then 7 adjacent fails),
green 28/28 after fixes. Eyes:
`docs/shots/round24_gaps.png` (1280x720, loading cover,
countdown 2, no HUD/minimap/hotbar/touch leakage),
with `.import` pair.

## Fixed

- Transition player freeze (the named slice). The
  player subtree now freezes behind the loading cover
  exactly like rivals and creatures
  (`TransitionToolkit.freeze_bodies` brain-guarded so
  the brainless player rides it; `thaw_body` restores
  pausable/physics/collision at reveal; farm/reset
  restore paths also reset process mode). Bleed/poison
  cannot tick or kill under cover, meat HoT / HP regen
  / shield regen cannot advance, motor gravity, dash
  cooldown and jump buffer stop. Durations preserve
  and resume at reveal, rival parity.
- Old-act transients die at the boundary instead of
  landing in the new act: dash buffer, jump buffer,
  leap, grappling, climbing, dashing, Luigi float,
  pose, rocket window and monk landing clear at
  transition begin; a transition serial guards the
  Atlas bash, Zephyr grapple-stun, skyhook, pose and
  big-bomb fuse timers; the player wall-grapple has
  its own cancel token. Big-bomb mesh/label and rival
  bomb mesh are tagged transition transients and freed
  at cleanup.
- Main pre-return leaks gated while in transition:
  dash buffer, LOD tick, boundary clamp, body
  separation and the rocket fire-trail block no longer
  run behind the cover. Reveal restores `set_process`
  on rivals and creatures. Countdown stays real
  wall-clock 5s, chunked build and reveal gate
  (countdown done AND queue empty) unchanged.
- Aim snap spares the friendly teammate: `_player_aim`
  now reads the one foe policy (`_foe_candidates`)
  instead of its own every-rival list. Charmed beast
  is spared by player, turret, player-team summons and
  friendly rivals, still hunted by enemy rivals, and
  its own foe list is player-side hostile rivals.
  Sticky snap drops a target that turned friendly.
- Vulcan rocket-dash +30% speed is real: the window
  lives on the player body (`rocket_speed_left`) and
  physics reads it in dash and wish velocity. The old
  `_process` velocity multiply was overwritten every
  physics tick and never moved the body. Fire trail
  unchanged. Feel (dash + run + air) is Micheal's to
  judge on phone.
- Hearth heal reads `heal_mult` at all four sites:
  player self, friend, rival self, rival ally. DETAIL
  promised beam/bandage/hearth drink from the same
  well; hearth was flat 20% always.
- Rival Hyperion blink cannot cross structures:
  `blink_out` routes through `BlinkToolkit.dest` with
  live structure anchors, player parity. Rival Merlin
  blink still phases, correct.
- Save-clean: `starter_first_seen_unix` future clamps
  to load-now (the $0.99 starter window cannot stay
  open forever). Unknown crop/seed/seed-tier/cartridge
  ids clean on load; legit crop ids (berry, spice,
  ironwood/heartwood seed), herb fold, and both
  cartridge namespaces (playable + collectible)
  survive. `SaveClean.int_map` gained an allowed list.

## Named for Micheal / next rounds, not guessed

- Status at the boundary: freeze-and-resume shipped
  (rival parity). Clear-all-stacks for player AND
  rivals is the alternative; his call if he wants it.
  Rival stacks also survive respawn today.
- Artemis L10 trap reset: cooldown reset vs re-arm
  in place. Recommend cooldown (vanish precedent).
- Hyperion L8 return-pass damage: magnitude unwritten.
- Zephyr L4 razor wind: trigger/magnitude unwritten,
  vehicle (landing slam) unlocks at L5.
- Vesta charm has no level gate (DETAIL says L4
  Shepherd); rival Vesta has no charm. Gating changes
  early-Vesta feel; his call.
- Android Back vs open panels (hub/farm/matches/title),
  daily mail/prestige/digest on day turn, toast layer
  over panels/results, aggregate ready-lights (farm
  Rewards, Gem Store, Shard Shop, mailbox), farm PC
  terminal windowing, third consumable slot fill rule,
  `fish_affixes` fate (write-only, no canonical ids).
- Unchanged earlier calls stand: skyhook rival-side,
  starfall barrage gating, Vesta Princess ascent
  rival, rival kit shared clock, sanctuary
  kill-Grace/heal_mult, scatter cone, eat-anytime,
  Epic Cook Set, arena timeout, weekly upgrade
  offer-week, fishing fragment, safe-area, rain
  window, pierce, tier-4 fish, bundle/store guard,
  act_biomes, pest remedy, prestige Friday, synergy
  ad triple, icon weight, string ratchet, Iron Skin
  900, Merlin vegetation.

## Phone verdicts owed

- Portal with bleed/poison on: no tick, no death
  behind cover; stacks resume at reveal. HoT/regen
  do not heal behind cover. Dash/jump buffer at the
  portal does not fire. Atlas bash / Zephyr grapple
  at the portal does not land after reveal. Countdown
  5s, reveal, music and control feel right.
- Aim never snaps to the friendly teammate; charmed
  beast is not shot by player/turret/summons.
- Rocket dash speed feel; hearth heal size at L2/L4;
  rival Hyperion blink stops at structures.
