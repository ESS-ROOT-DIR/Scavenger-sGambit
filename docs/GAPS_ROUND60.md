# Gaps round sixty (2026-12-21)

LANDED-HEADLESS, not pushed. Parent pipes.
Nothing phone-verified yet.

## Micheal direction landed

- Rook Ops 2026-12-21 04:46, sequencing verbatim: "we
  already have a dev tool assets, we should look into that.
  let's set just the server side, so we can ensure we can
  ship to the mailbox from 'the outside'. then we can build
  the one that's meant to be in game."
- Mailbox grants outside, signed one-time. Directives for
  what gets sent separate, later. No in-game claim UI yet.
  No Test Unlocks.

## Dev tool assets inventory

- addons/dev_tools: documentation only since the 2026-12-18
  rip. Restore contract: separate addon, export-excluded,
  no reach into saves. Followed from the other direction:
  grant power lives outside the client, nothing dev ships.
- Hero dev_portal: in-client debug back door, not reused
  on purpose. One-line-in/out discipline kept.
- Hero economy/claim_guard: idempotency/caps/rollback law
  followed; module stays dormant, not revived.
- addons/economy/grant.gd: {kind, id, amount} shape reused,
  kinds narrowed to currency + unlock for outside shipping.
- game/mailbox.gd MAX_MAIL/drop law and save_clean reused.

## Server side (server/mailbox_grants/)

- grant_server.py, stdlib only: keygen (refuses overwrite,
  private chmod 600), create, ship (outbox file drop or
  HTTPS POST with bearer token from env), verify.
- RSA-2048 PKCS#1 v1.5 + SHA-256. Private key server-only,
  never in repo or chat; game ships public key only, so a
  ripped client verifies but never forges. HMAC rejected:
  its secret would ship in the client.
- Envelope: version, random 128-bit claim_id (one-time),
  account_id (bound), issued/expires (1..90 days), capped
  grants. Currency caps shards 5000 / gold 50000 / gems
  1000 / embers 500 shaping; unlock allowlist is the seven
  paid classes, six shard-shop feats, difficulty_hell,
  difficulty_nightmare. Caps mirrored both sides.
- server/* added to every export preset exclude filter.

## Game half: import seam only (game/mailbox_grants.gd)

- verify_envelope: version, claim id shape, replay ledger,
  account match, expiry, issued-in-future skew, caps, then
  RSA verify over canonical bytes reproduced byte-identical
  to the server.
- import_to_mail: lands kind="grant" mail carrying the
  payload (claimed=false) for the later claim UI; mailbox
  cap law mirrors Mailbox.enqueue; full-of-unread refuses
  without burning the claim id. Nothing pays out, no UI,
  no meta wiring: caller applies in the in-game round.
- PUBLIC_KEY_PEM empty: shipped game refuses every outside
  grant until the real keypair is generated server-side and
  the public half pasted in. No real private key exists yet.
- save_clean.mail preserves the sanitized grant payload
  across save/load; malformed payload drops, row survives.
  Without this the grant would vanish on first reload.

## Named gaps, later directives

- Account id source: no account system in game yet (privacy
  text says no account). Play Games player id is the
  obvious candidate; until chosen, grants can be proven in
  the harness but not addressed to a real player.
- Transport endpoint does not exist; outbox drop is the
  proof path, HTTPS POST is ready for a real host.
- Game does not fetch envelopes yet; fetch + claim UI +
  payout + seen-ledger persistence in meta is the in-game
  half, on Micheal's word.
- Cap numbers and allowlist are shaping; directives decide
  actual sends.

## Proof

- Pin tests/test_overnight_round60_1219.gd 21/21: ephemeral
  keypair in /tmp, server create at-cap, over-cap and
  off-allowlist refused server-side, ship + double-ship
  refused, game imports shipped envelope, replay / tamper /
  wrong account / expired / unarmed refused, full mailbox
  refuses without burning claim, oldest read drops,
  save-clean preserves payload and drops junk, export
  excludes server, canonical byte shape.
- Neighbors green: mailbox digest 7/7, no-dev-tools 4/4,
  pin manifest 9/9.
- Suite 561 PASS exact / floor 561 / boot clean, controls
  1 green + 6 red.
- INDEX triplicated, manifest row added exact 21.

Phone verdict owed: none yet by design; nothing player
visible changed. First phone check comes when the public
key is armed: forged envelope refused on device.
