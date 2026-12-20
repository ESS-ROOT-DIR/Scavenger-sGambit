# Slow Toolkit

One writer for the shared slow slot
(`slow_left` / `slow_amount` / `slow_decay` /
`slow_kind`), added 2026-12-20 (overnight round
twenty-seven). Writers used to stamp only
`slow_left`, inheriting stale amount/decay from the
previous slow; `slow_kind "cold"` was never written,
so wolf-cloak cold resist was dead; a weaker slow
overwrote a live freeze; and rival/creature movement
multiplied live velocity per physics tick while the
motor accelerated back toward full speed, so slow
depth depended on acceleration and tick order.

`SlowToolkit.apply(body, seconds, amount, decay,
kind)` stamps the whole slot, refuses a weaker slow
that does not outlast a stronger live one, and
`clear(body)` empties the slot at expiry. Main ticks
the slot into the motor's `slow_mult` target-speed
fold (player parity), never into live velocity.
No autoload; install is one preload line.
