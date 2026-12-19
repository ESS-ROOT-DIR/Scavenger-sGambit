# CC Visuals Toolkit

Stunned, slowed, and rooted read on the body, player and
rivals alike, no word labels (Micheal 2026-12-19).

- Stun: gold stars orbit the head.
- Root (rope/vines ensnare): green vine coils climb legs.
- Slow: cold blue ring drags at the ankles.

One bounded node per body, parts built once, visibility
follows the same `stun_left` / `slow_left` / `slow_decay`
meta the movement code reads, so visuals never outlive
the effect. No autoload, no reach into game data.

Install: one preload line, tick `update(body, time)` for
the player and each rival.
