# Draft
Seeded weighted picks without repeats. `Draft.roll(pool, count, rng, rarity_mult, filter)` for
upgrade cards, shop rolls, and offers; `Draft.roll_affixes(pool, prefixes, suffixes, rng)` for
stat modifiers (one per stat). Pool entries are Dictionaries with `item`, optional `weight`,
`rarity`. Pure static, same seed same result. No dependencies.
