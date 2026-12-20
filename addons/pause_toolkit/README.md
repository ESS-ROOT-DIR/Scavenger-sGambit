# Pause Toolkit

Owns the pause contract: subpanel origin (Back/Close
returns where the panel was opened from), the real
SettingsUI build for in-match volume/frame parity, and
the pause entry list. Micheal's law: pause is only
Resume, Settings, Main Menu. The game owns panels and
scene changes; this owns the contract. Caller-applies,
no autoload, one preload line per caller.
Round fifteen: also owns the forced-choice panel
contract (FORCED_PANELS / can_user_replace: user
toggles never replace a relic draft, nemesis choice
or summary) and freeze(), which makes a spawned
subtree pausable under an ALWAYS host so projectiles
and arcs cannot fly or hit behind a panel.
