# The Vessel and the Mantle

Micheal, 2026-12-18: "I'm some dude on a farm but suddenly
these gods in matches." Fill, smart and sexy:

**Nobody in a match is a god.** Atlas, Artemis, Lilith,
Hyperion are mantles: borrowed aspects the old powers lend
to mortal scavengers who take the gambit. You are the
Scavenger, the person you made in Your Scavenger on the hub.
On the farm you wear your own clothes. In a match your face,
body, and hair stay yours; the outfit and signature become
the mantle's. The god never shows up. You do, wearing them.

Rivals are the same deal. Nyx is a person with her own face,
seeded by her name so she is the same woman every run.
Lilith is just what she was wearing. That is why:

- Cards say only Nyx. No class names on cards.
- Matches carry no rival or class nametags, HP bars only.
  You read the mantle by its silhouette, the person by
  their face, and neither is labeled for you.
- The scoreboard names the person; the icon carries the look.

## Wiring

- `game/vessel.gd` pure data: identity sections (body, skin,
  face, hair) belong to the person; outfit and accessory
  belong to the mantle. `mantle_data` merges them,
  `rival_vessel` seeds a rival identity by name.
- `meta.vessel_data` persists the made person; New Game
  wipes it with everything else. Empty means the default
  scavenger, already yours to change.
- Hub "Your Scavenger" opens the character creator studio;
  Back or Confirm saves. The dead Collection button became
  this; cards still live on the scoreboard.
- Player farm body wears the vessel as made; `set_class`
  wears the mantle over it. Rival bodies wear their seeded
  person under the roster mantle.
- Starting looks (2026-12-18): Male and Female presets plus
  Farmer, Hunter/Huntress, Smith/Weaver, Elder looks each,
  colour and style together (`Vessel.LOOKS`/`look_data`).
  Applying a look replaces the person, keeps the name, and
  reopens the creator so sliders tell the truth. Slider
  rebuilds leave exactly one body: the phantom-copy bug
  (preview never freed in `_rebuild`) is fixed and pinned.
