# Cleanse

One seam for shedding crowd control. `Cleanse.clear_cc(body)`
removes stun, root/slow slot, stacking slows, monk slows,
chakram slow, and sword-bleed slow; bleed/poison damage
keeps ticking. `clear_cc(body, true)` also clears DoTs.
Atlas heroic leap uses the first; Vesta ascension and
Merlin blink use the second. `clear_dots(body)` sheds
DoTs only, CC stays: Lilith dash vanish. Player and
rival parity.
Install: one preload line.
