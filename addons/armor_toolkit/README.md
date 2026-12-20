# Armor Toolkit

Armor progression walk, extracted from main 2026-12-19
(overnight round twelve): `fresh_state` (fresh run
starts unworn, Wukong born leather), `next_armor`,
`costs_for`, `can_afford`, `try_craft` (spends the
recipe out of a duck-typed bag, refuses spending
nothing), `worn_value`, `effective_armor` (worn
replaces base only when higher, passive rides both
sides), `blast_frac`. Player auto-craft and rival
armor crafting share this walk; data tables stay in
`game/class_weapons.gd`. Callers own gates (Armory
for the player, rivals ungated) and hotbar/meta
writes. No autoload; install is one preload line.
