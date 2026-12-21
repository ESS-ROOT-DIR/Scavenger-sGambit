#!/usr/bin/env python3
"""Outside mailbox grant server tool (round sixty, 2026-12-21;
round sixty-one adds negative currency adjustments and the
in-game claim half).

Micheal sequencing: "we already have a dev tool assets, we should
look into that. let's set just the server side, so we can ensure
we can ship to the mailbox from 'the outside'. then we can build
the one that's meant to be in game."

This is the outside half only. It creates signed, one-time,
capped, account-bound grant envelopes and ships them (outbox
file drop today, HTTPS POST when an endpoint exists). The game
half (game/mailbox_grants.gd) verifies and imports into the
mailbox; the in-game claim UI is a later round by design.

Security shape:
- RSA-2048 PKCS#1 v1.5 + SHA-256. The private key lives ONLY
  on the server (a JSON file outside this repo, chmod 600).
  The game ships the public key only, so a ripped client can
  verify grants but never forge one. HMAC was rejected for
  exactly that reason: its secret would ship in the client.
- Every envelope carries a random claim_id (one-time: the game
  records imported ids and refuses replays), an account_id
  (bound: import refuses any other account), issued/expires
  timestamps, and grants validated against the same caps the
  game enforces. Caps are mirrored in game/mailbox_grants.gd;
  tests/test_overnight_round60_1219.gd cross-checks both sides.
- Stdlib only. No pip installs on the server box.

Usage:
  grant_server.py keygen --private /srv/sg/grant_key.json \
      --public game/mailbox_grant_pubkey.pem   (refuses overwrite)
  grant_server.py create --private /srv/sg/grant_key.json \
      --account ACCOUNT_ID --grant currency:shards:500 (negative = adjustment) \
      --grant unlock:class_mage:1 --days 30 --out envelope.json
  grant_server.py ship --envelope envelope.json --outbox DIR
  grant_server.py ship --envelope envelope.json \
      --url https://example.invalid/grants   (token: SG_GRANT_TOKEN)
  grant_server.py verify --public pub.pem --envelope envelope.json
"""
import argparse
import base64
import hashlib
import json
import os
import secrets
import sys
import time
import urllib.request
import uuid

# Mirrored in game/mailbox_grants.gd. Change both or neither;
# the round60 pin creates at-cap and over-cap on this side and
# imports on the game side, so drift fails loudly.
CURRENCY_CAPS = {"shards": 20000, "gold": 50000, "gems": 1000,
                 "embers": 500}
UNLOCK_IDS = {
    "class_climber", "class_bomber", "class_mage", "class_healer",
    "class_phantom", "class_monk", "class_starfall",
    "iron_skin", "armory", "herbalist", "swift_boots",
    "companion", "shrine_mastery",
    "difficulty_hell", "difficulty_nightmare",
}
MAX_GRANTS = 8
MAX_DAYS = 90
ENVELOPE_VERSION = 1


def canonical(payload: dict) -> bytes:
    """The exact bytes that get signed. ASCII-only fields, ints
    only, sorted keys: game/mailbox_grants.gd reproduces this
    byte for byte."""
    return json.dumps(payload, sort_keys=True,
                      separators=(",", ":")).encode("ascii")


def validate_grants(grants: list) -> str:
    """'' when well formed and inside caps, else the reason."""
    if not grants or len(grants) > MAX_GRANTS:
        return "grant count %d outside 1..%d" % (len(grants), MAX_GRANTS)
    seen = set()
    for g in grants:
        kind, gid, amount = g.get("kind"), g.get("id"), g.get("amount")
        if not isinstance(amount, int) or isinstance(amount, bool) \
                or amount == 0:
            return "grant %s:%s amount must be a nonzero int" % (kind, gid)
        if (kind, gid) in seen:
            return "duplicate grant %s:%s" % (kind, gid)
        seen.add((kind, gid))
        if kind == "currency":
            if gid not in CURRENCY_CAPS:
                return "unknown currency '%s'" % gid
            # Negative currency is an adjustment (round 61):
            # claim removes, floored at zero game-side. Cap
            # binds magnitude either direction.
            if abs(amount) > CURRENCY_CAPS[gid]:
                return "%s amount %d over cap %d" % (
                    gid, amount, CURRENCY_CAPS[gid])
        elif kind == "unlock":
            # Unlocks never revoke from outside (round 61):
            # negative amount refused below by amount != 1.
            if gid not in UNLOCK_IDS:
                return "unlock '%s' not on the allowlist" % gid
            if amount != 1:
                return "unlock '%s' amount must be 1" % gid
        else:
            return "grant kind '%s' not shippable from outside" % kind
    return ""


# --- RSA (stdlib only) -------------------------------------------------

def _prime(bits: int) -> int:
    small = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)
    while True:
        n = secrets.randbits(bits) | 1 | (1 << (bits - 1))
        if any(n % p == 0 for p in small):
            continue
        # Miller-Rabin, 16 random bases: error < 4^-16.
        d, r = n - 1, 0
        while d % 2 == 0:
            d //= 2
            r += 1
        for _ in range(16):
            a = secrets.randbelow(n - 3) + 2
            x = pow(a, d, n)
            if x in (1, n - 1):
                continue
            for _ in range(r - 1):
                x = pow(x, 2, n)
                if x == n - 1:
                    break
            else:
                break
        else:
            return n


def keygen() -> dict:
    # Full 2048-bit modulus required: a 2047-bit n is valid
    # RSA but Godot's mbedtls public-key parser rejects it
    # (round sixty-one armed key failed on device seam).
    while True:
        p, q = _prime(1024), _prime(1024)
        if q != p and (p * q).bit_length() == 2048:
            break
    n, e = p * q, 65537
    d = pow(e, -1, (p - 1) * (q - 1))
    return {"n": n, "e": e, "d": d}


def _der_len(length: int) -> bytes:
    if length < 128:
        return bytes([length])
    body = length.to_bytes((length.bit_length() + 7) // 8, "big")
    return bytes([0x80 | len(body)]) + body


def _der(tag: int, body: bytes) -> bytes:
    return bytes([tag]) + _der_len(len(body)) + body


def _der_int(x: int) -> bytes:
    body = x.to_bytes(max(1, (x.bit_length() + 7) // 8), "big")
    if body[0] & 0x80:
        body = b"\x00" + body
    return _der(0x02, body)


def public_pem(key: dict) -> str:
    rsa = _der(0x30, _der_int(key["n"]) + _der_int(key["e"]))
    alg = _der(0x30, bytes.fromhex("06092a864886f70d010101") + b"\x05\x00")
    spki = _der(0x30, alg + _der(0x03, b"\x00" + rsa))
    b64 = base64.encodebytes(spki).decode().strip().splitlines()
    return ("-----BEGIN PUBLIC KEY-----\n" + "\n".join(b64)
            + "\n-----END PUBLIC KEY-----\n")


def parse_public_pem(pem: str) -> dict:
    body = "".join(line.strip() for line in pem.splitlines()
                   if line.strip() and not line.startswith("-----"))
    der = base64.b64decode(body)
    # Walk SPKI: SEQ { SEQ { OID, NULL }, BITSTRING { SEQ { n, e } } }
    def read(buf, pos):
        tag = buf[pos]
        pos += 1
        length = buf[pos]
        pos += 1
        if length & 0x80:
            count = length & 0x7F
            length = int.from_bytes(buf[pos:pos + count], "big")
            pos += count
        return tag, buf[pos:pos + length], pos + length
    _, spki, _ = read(der, 0)
    _, _alg, pos = read(spki, 0)
    _, bits, _ = read(spki, pos)
    _, rsa, _ = read(bits, 1)  # skip unused-bits byte
    _, n_raw, pos = read(rsa, 0)
    _, e_raw, _ = read(rsa, pos)
    return {"n": int.from_bytes(n_raw, "big"),
            "e": int.from_bytes(e_raw, "big")}


_DIGEST_INFO_SHA256 = bytes.fromhex(
    "3031300d060960864801650304020105000420")


def sign(key: dict, payload: dict) -> str:
    digest = hashlib.sha256(canonical(payload)).digest()
    info = _DIGEST_INFO_SHA256 + digest
    size = (key["n"].bit_length() + 7) // 8
    em = b"\x00\x01" + b"\xff" * (size - len(info) - 3) + b"\x00" + info
    sig = pow(int.from_bytes(em, "big"), key["d"], key["n"])
    return base64.b64encode(sig.to_bytes(size, "big")).decode()


def verify(pub: dict, payload: dict, sig_b64: str) -> bool:
    try:
        sig = base64.b64decode(sig_b64, validate=True)
    except Exception:
        return False
    size = (pub["n"].bit_length() + 7) // 8
    if len(sig) != size:
        return False
    em = pow(int.from_bytes(sig, "big"), pub["e"], pub["n"]).to_bytes(
        size, "big")
    digest = hashlib.sha256(canonical(payload)).digest()
    info = _DIGEST_INFO_SHA256 + digest
    expected = (b"\x00\x01" + b"\xff" * (size - len(info) - 3)
                + b"\x00" + info)
    return secrets.compare_digest(em, expected)


# --- Envelope ----------------------------------------------------------

def create_envelope(key: dict, account_id: str, grants: list,
                    days: int, now: int = None) -> dict:
    reason = validate_grants(grants)
    if reason:
        raise ValueError(reason)
    if not account_id or len(account_id) > 128 \
            or not account_id.isascii():
        raise ValueError("account_id must be 1..128 ASCII chars")
    if days <= 0 or days > MAX_DAYS:
        raise ValueError("days outside 1..%d" % MAX_DAYS)
    issued = int(time.time()) if now is None else now
    payload = {
        "v": ENVELOPE_VERSION,
        "claim_id": uuid.uuid4().hex,
        "account_id": account_id,
        "issued_at": issued,
        "expires_at": issued + days * 86400,
        "grants": grants,
    }
    envelope = dict(payload)
    envelope["sig"] = sign(key, payload)
    return envelope


def envelope_payload(envelope: dict) -> dict:
    return {k: envelope[k] for k in
            ("v", "claim_id", "account_id", "issued_at",
             "expires_at", "grants")}


# --- CLI ---------------------------------------------------------------

def _load_private(path: str) -> dict:
    with open(path) as f:
        raw = json.load(f)
    return {k: int(raw[k]) for k in ("n", "e", "d")}


def _parse_grant(text: str) -> dict:
    kind, gid, amount = text.split(":")
    return {"kind": kind, "id": gid, "amount": int(amount)}


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("keygen")
    p.add_argument("--private", required=True)
    p.add_argument("--public", required=True)

    p = sub.add_parser("create")
    p.add_argument("--private", required=True)
    p.add_argument("--account", required=True)
    p.add_argument("--grant", action="append", required=True,
                   help="kind:id:amount, repeatable")
    p.add_argument("--days", type=int, default=30)
    p.add_argument("--out", required=True)

    p = sub.add_parser("ship")
    p.add_argument("--envelope", required=True)
    p.add_argument("--outbox")
    p.add_argument("--url")

    p = sub.add_parser("verify")
    p.add_argument("--public", required=True)
    p.add_argument("--envelope", required=True)

    args = parser.parse_args(argv)

    if args.cmd == "keygen":
        for path in (args.private, args.public):
            if os.path.exists(path):
                print("refusing to overwrite %s" % path, file=sys.stderr)
                return 2
        key = keygen()
        fd = os.open(args.private, os.O_WRONLY | os.O_CREAT | os.O_EXCL,
                     0o600)
        with os.fdopen(fd, "w") as f:
            json.dump({k: str(v) for k, v in key.items()}, f)
        with open(args.public, "w") as f:
            f.write(public_pem(key))
        print("keypair written; private stays on this box, "
              "public ships in the game")
        return 0

    if args.cmd == "create":
        try:
            envelope = create_envelope(
                _load_private(args.private), args.account,
                [_parse_grant(g) for g in args.grant], args.days)
        except ValueError as err:
            print("refused: %s" % err, file=sys.stderr)
            return 2
        with open(args.out, "w") as f:
            json.dump(envelope, f, indent=1, sort_keys=True)
        print("envelope %s for %s -> %s" % (
            envelope["claim_id"], args.account, args.out))
        return 0

    if args.cmd == "ship":
        with open(args.envelope) as f:
            envelope = json.load(f)
        if bool(args.outbox) == bool(args.url):
            print("ship needs exactly one of --outbox / --url",
                  file=sys.stderr)
            return 2
        if args.outbox:
            os.makedirs(args.outbox, exist_ok=True)
            dest = os.path.join(
                args.outbox, envelope["claim_id"] + ".json")
            if os.path.exists(dest):
                print("already shipped: %s" % dest, file=sys.stderr)
                return 2
            with open(dest, "w") as f:
                json.dump(envelope, f, indent=1, sort_keys=True)
            print("shipped to outbox %s" % dest)
            return 0
        if not args.url.startswith("https://"):
            print("refusing non-HTTPS ship url", file=sys.stderr)
            return 2
        request = urllib.request.Request(
            args.url, method="POST",
            data=json.dumps(envelope).encode(),
            headers={"Content-Type": "application/json",
                     "Authorization": "Bearer "
                     + os.environ.get("SG_GRANT_TOKEN", "")})
        with urllib.request.urlopen(request, timeout=30) as resp:
            print("shipped, endpoint answered %d" % resp.status)
        return 0

    if args.cmd == "verify":
        with open(args.public) as f:
            pub = parse_public_pem(f.read())
        with open(args.envelope) as f:
            envelope = json.load(f)
        ok = verify(pub, envelope_payload(envelope),
                    envelope.get("sig", ""))
        print("signature %s" % ("OK" if ok else "BAD"))
        return 0 if ok else 1

    return 2


if __name__ == "__main__":
    sys.exit(main())
