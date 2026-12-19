# Stun Gate Toolkit

Every stun applies through `StunGate.apply(body,
duration)`: one stun lands, then a 2s freedom ICD
after expiry where no source can refresh or re-stun.
Chained Atlas bash/leap cannot lock a body. Damage
still lands; only the stun is gated. Meta countdown
clock ticked beside `stun_left`, no wall time, no
autoload.

Install: one preload line per caller.
