# contact_gate

Per-target hit interval for continuous contact damage (orbital
blades, fire or sanctuary zones). Frame rate is not a stat:
without a gate, per-frame contact hits scale DPS with the
frame-cap setting, and delta-sized damage floors to a minimum
per frame.

- Caller owns the gate dictionary; keys are caller-chosen
  (target id, or target+kind so overlapping zones share a tick).
- `ContactGateToolkit.advance(gate, delta)` ticks open gates
  down; expired and junk entries erase, bad deltas move nothing.
- `ContactGateToolkit.try_hit(gate, key, interval)` admits one
  hit per interval per key and re-arms the gate.
- Zero/negative/NaN intervals never block; an inf interval
  blocks that key for good and advance never expires it.
- Suggested intervals: `CONTACT_INTERVAL` 0.25s for contact
  weapons, `ZONE_INTERVAL` 0.5s for zone DPS ticks.

Install: copy the folder, one preload line per caller.
Tested by `tests/test_contact_gate.gd`.

Junk is inert, never a script error: huge finite
intervals and poisoned gate values cap at 3600s;
only an INF interval blocks a key for good.

Round 139: contact gate junk values are inert
(Variant entry points, bool/string is not
seconds, a junk gate fails closed).

Round 178: contact gate junk second pass is
inert (string/container interval, delta, and
gate values land, wrapped gates land, bool is
not a number, junk gates fail closed).
