# Gaps round fifty-four (2026-12-20)

Micheal 10:42 EST: borders all perfect. "I just ran
across a relic that said you are hard to spot crouch
there's no crouching. ok, the dedication part, no
names, just "Dedicated to my son" and what ever else
should be there."

## No crouching, no crouch text

The relic was Glass Cannon: "Back attacks gain +0.5
multiplier and you are hard to spot crouched. Half
max health." Audit of every crouch reference:

- The player has no crouch: no input action in
  project.godot, no set_crouch caller in game/. Only
  the Brain drives set_crouch on AI bodies (low
  ceilings, ambush posture), and brain sight range
  quarters against a crouched target. That internal
  AI mechanic stays; it was never a player verb.
- Player-facing text promising a crouch, all fixed:
  - Glass Cannon relic: now "Back attacks gain +0.5
    multiplier. Half max health." The ambush effect
    value still feeds the +0.5 back bonus; the
    hard-to-spot half was dead player-side because
    the player never crouches, so the text stopped
    claiming it. Wiring sight-cap to the ambush flag
    standing would be a buff; that is Micheal's call,
    not taken here.
  - Deadly Eye skill (dormant pool): "+10% crit
    chance." The crouch_crit effect key stays for
    rival brains, which do crouch.
  - Track and Ambush skill (dormant pool): crouch
    sentence removed. Named: its "+2 multiplier"
    text versus ambush 2.0 feeding +1.0 back bonus
    is a pre-existing dormant mismatch, untouched.
  - Lilith L10 passive detail: "keeps full backstab
    and crit: 5.5x backstab before crit math."
  - docs/RELICS.md and PASSIVE_LEVELS_PROPOSAL.md
    rows updated to match.
- Remaining crouch mentions are internal only:
  effect keys, ability flags, Brain/motor code, and
  comments. No description anywhere in data/relics,
  data/skills, or auto-level passives says crouch.

## Credits dedication, no names

Credits overlay now reads:

    Credits

    Scavenger's Gambit

    Dedicated to my son.

    Design and direction
    Built with a partner in crime
    Engine: Godot

    For everyone who scavenges with us. Music is life.

No personal names anywhere in the overlay. Eyes on
docs/shots/round54_credits.png at 2400x1080:
dedication prominent under the title, readable over
the vine/gem border, Close fat.

## Proof

- Pin tests/test_overnight_round54_1219.gd 13/13,
  red first (5 FAIL: glass cannon, deadly eye,
  track ambush, phantom L10, credits names and
  missing dedication; controls green).
- Neighbors green: round49 title 33/33, lilith
  opener 11/11.
- Stale named, pre-existing and untouched by this
  round: test_mithril_relic_pool 4 FAIL and
  test_relic_overhaul 8 FAIL, both on superseded
  laws (gold halving, relics kept/always, five
  owned) and stat effects; neither reads crouch
  text or credits.
- Suite 561 PASS exact / floor 561 / boot clean,
  controls 1 green + 6 red.
- Manifest rows added (pin 13, shot), .uid and
  .import pairs present. INDEX triplicated.

Phone verdicts owed: Glass Cannon text in draft,
credits dedication read at phone size.
