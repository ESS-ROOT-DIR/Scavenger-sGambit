# Mailbox grants: outside half and claim half

Round sixty (Micheal, Rook Ops 2026-12-21): "we already have
a dev tool assets, we should look into that. let's set just
the server side, so we can ensure we can ship to the mailbox
from 'the outside'. then we can build the one that's meant
to be in game."

This folder is the server side. It never ships in the game
(export presets exclude `server/*`). Round sixty-one built
the game half: `game/mailbox_grants.gd` verifies and
imports, the mailbox list opens a grey popup per mail,
and the claim button inside pays out. Positive grants
pay, negative adjustments remove with honest text before
the tap, balances floor at zero, claim ids burn into a
persisted seen ledger. Shard cap is 20000 either
direction. The test keypair lives outside the repo; the
private key is never committed. Test envelopes under
`data/mail_grants/` are export-excluded. Real account id
source, transport endpoint, and server ledger are later
directives.

## Dev tool assets inventory (what was reused)

- `addons/dev_tools/README.md`: documentation only, dev tools
  ripped from shipped code 2026-12-18. Restore contract says
  separate addon, export-excluded, no reach into saves. This
  server follows that shape from the other direction: the
  grant power lives outside the client entirely, so no dev
  entry point ever ships.
- Hero toolbox `dev_portal` (Hero3D addons): debug-only panel,
  give/unlock hooks. Not reused: it is an in-client back door,
  the opposite of this design. Its one-line-in/out discipline
  is the part worth keeping.
- Hero toolbox `economy/claim_guard.gd`: idempotency keys,
  caps, cooldowns, clock-rollback law. The one-time claim id
  and cap discipline here follow it; the module itself is
  dormant/export-excluded in Scavenger and was not revived.
- `addons/economy/grant.gd`: grant dict shape
  `{kind, id, amount}` reused. Its six kinds are wider than
  what outside may ship; this server allowlists currency and
  unlock only.
- `game/mailbox.gd`: mail array, MAX_MAIL 20, oldest-read
  drop law reused by the import seam.
- `addons/save_clean/save_clean.gd`: extended so a grant
  mail row keeps its sanitized payload across save/load.

## Security shape

- RSA-2048 PKCS#1 v1.5 + SHA-256, stdlib only.
- Private key: server box only, JSON file, chmod 600, never
  in this repo, never in chat. `keygen` refuses overwrite.
- Public key: pasted into `game/mailbox_grants.gd`
  `PUBLIC_KEY_PEM` to arm the system. Empty today, so the
  shipped game refuses every outside grant until the real
  keypair exists server-side. That is deliberate: no private
  key was generated in the repo or on the VM this round.
- One-time: random 128-bit claim id; game records imported
  ids and refuses replays. A full mailbox does not burn the
  id, so shipping can retry.
- Account-bound: envelope carries `account_id`; import
  refuses any other account. There is no account system in
  game yet (privacy text says no account), so the id source
  (Play Games player id is the obvious candidate) is a
  later directive. Until then grants cannot be addressed to
  a real player, only proven in the harness.
- Capped: currency caps and unlock allowlist mirrored in
  `grant_server.py` and `game/mailbox_grants.gd`. Change
  both or neither; the round60 pin cross-checks.
- Expiry: 1..90 days, enforced at import. Issued-in-future
  beyond 5 minutes clock skew refused.

## Runbook

Generate the real keypair on the server box (not the VM,
not the phone):

    grant_server.py keygen --private /srv/sg/grant_key.json \
        --public mailbox_grant_pubkey.pem

Paste the public PEM into `PUBLIC_KEY_PEM` in
`game/mailbox_grants.gd`, push, phone-verify import refuses
a forged envelope before sending anything real.

Create and ship a grant:

    grant_server.py create --private /srv/sg/grant_key.json \
        --account ACCOUNT_ID \
        --grant currency:shards:500 \
        --grant unlock:class_mage:1 \
        --days 30 --out envelope.json
    grant_server.py ship --envelope envelope.json --outbox DIR
    # or, once an endpoint exists:
    SG_GRANT_TOKEN=... grant_server.py ship \
        --envelope envelope.json --url https://HOST/grants

Transport today is outbox file drop (the proof harness) or
HTTPS POST to an endpoint that does not exist yet. The game
does not fetch anything yet; fetching + claim UI is the
in-game half, later, on Micheal's word.

Key rotation: generate a new pair, ship the new public key
in a game update, keep the old private only until envelopes
signed with it expire (max 90 days), then destroy it. If a
private key leaks, every unexpired envelope is forgeable
until a game update with a new public key lands; caps and
account binding bound the damage per grant.
