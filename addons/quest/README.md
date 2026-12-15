# Quest (interactables only)

Vendored from the Hero3D toolbox on 2026-12-15, interactable and
interaction only; quest log and dialogue were not vendored. Nothing
here is an autoload or a `class_name`: preload the scripts and
instantiate them.

- `interactable.gd`: a `Node3D` with a `prompt`, a `range`, and an
  `interacted(by)` signal. It joins the `interactables` group on
  ready; `one_shot` takes it out of the group after the first use,
  for chests. The game connects `interacted` to the effect.
- `interaction.gd`: the player side, a plain `Node`. Set `body`
  before it runs and give it a `prompt_label`; it finds the nearest
  interactable strictly inside its range, shows its prompt with the
  interact key (G by default, from shared bindings when given), and
  uses it on that key. `use()` does the same from code or touch and
  returns whether anything was used.

Farm wiring (main lane): one interactable each at mailbox, hut
door, furnace, pond, and every plot; touch Interact calls
`interaction.use()`, touch Use stays the selected-hotbar verb.
Pins: `tests/test_interaction.gd`.
