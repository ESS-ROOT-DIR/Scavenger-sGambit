# Premium Decorations

Sexy farm props for every premium catalog decoration: stone lantern (real flickering light), flower arch, leaping koi statue, crystal garden (purple light), golden scarecrow, vine gem gate. Layered painted color, gold trim, sparkles, hanging gems.

Install: one preload line. `PremiumDecorations.build(id)` returns a Node3D at ground origin, front +Z; `animate(root, t)` breathes lights/sparkles/gems/blossoms. `HEIGHTS` and `FOOTPRINT` feed touch picking and the selection ring. Farm owns placement, touch, and persistence; catalog owns prices and placement data. No autoload, no reach into scenes.
