# Quest

Talking, using things, and getting told to fetch them. Nothing
here is an autoload or a `class_name`: preload the scripts and
instantiate them, the way `demo/gym.gd` does.

- `interactable.gd`: a `Node3D` with a `prompt`, a `range`, and an
  `interacted(by)` signal. It joins the `interactables` group on
  ready; `one_shot` takes it out of the group after the first use,
  for chests. The game connects `interacted` to the effect.
- `interaction.gd`: the player side, a plain `Node` (the gym adds
  it beside the hero, not on it). Set `body` before it runs and
  give it a `prompt_label`; it finds the nearest interactable in
  range, shows its prompt with the interact key (G by default,
  from the shared bindings when given), and uses it on that key.
  `use()` does the same from code or touch and returns whether anything was used.
- `quest.gd`: a data `Resource`, one `.tres` per quest in
  `data/quests/`. Objectives are `{kind, target, amount}`; kinds
  are `collect` and `defeat`. `reward_items` is item id -> amount.
- `quest_log.gd` (a `Node`): set `bag` to the Inventory node that
  rewards pay into (optional; no bag means no item payout), then
  `start(quest)`, `advance(kind, target, amount)` for defeat
  objectives, `sync_collect(bag)` for collect objectives (progress
  is whatever the bag holds right now), `is_complete(quest)`,
  `active_quests()`, `progress_of(quest)`. Signals
  `quest_started(quest)` and `quest_completed(quest)`. A quest
  starts once: starting a finished or already active quest is a
  no-op. It builds its reward item catalog from `res://data/items/`
  on ready, the same folder the save manager resolves items from;
  a reward id with no item file there is skipped.
- `dialogue.gd` + `dialogue_box.gd`: lines are `{who, text}` in a
  `.tres` under `data/dialogue/`. `open(dialogue)` shows the first
  line, `advance()` steps and returns false when it closes itself
  at the end, `close()` hides it; signal `finished`. The box has
  no input of its own: the game must call `advance()`. The gym
  currently only opens the signpost dialogue and never advances
  it in play, so the second line is unreachable there until that
  wiring lands.

Junk cannot forge or void a quest: null or blank-id quests are
refused, a second quest with an active id never resets progress,
a junk objective amount reads 1, progress clamps 0..amount, junk
rewards never pay, an empty dialogue closes clean and emits
`finished`, and a body-less interaction idles.

Junk cannot crash or lose a dialogue line: open() before
_ready is honoured once the labels exist, and junk
who/text reads blank.

Round 124: quest junk values are inert (padded ids/
kinds/targets normalize, junk advance/progress
inert, huge amounts cap before int).

Round 163: quest_log junk values are inert
(Variant entry points and bag/items_dir/
catalog_override vars, StringName/padded kinds
and targets land, string advance, objective,
reward and bag counts land, bool is not a
number, array/single catalog overrides land,
wrong-arity bags inert).

Round 202: quest junk second pass is inert
(wrapped quest/kind/target/amount, objective
fields exact-first, wrapped sync/catalog/bag/
reward/items_dir land; bool is not a number,
numeric kinds/targets never stringify).
