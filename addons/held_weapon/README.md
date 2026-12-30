# Held weapon

The ONE owner of the held-weapon visual for one body. Two
systems attaching visuals to the same arm means two weapons
riding one hand and separating on elbow bend; one instance
per body ends that. Zero dependencies; visual only.

## Install (one line)

Copy this folder into `addons/`, then:

```gdscript
var held := HeldWeapon.new()
```

## Use

```gdscript
held.show(rig_joint_root, "Sword")  # swaps, clears old
held.set_fade(0.65)                 # stealth; re-applied on swap
held.set_quality("high")            # forces rebuild on next show
held.clear()
```

`joint_root` is the node carrying `ArmL`/`ArmR`. The visual
parents to the `Hand` joint under `Elbow` when the rig has
one (follows elbow bend), else the arm joint. Bows ride the
left hand by default, everything else the right. Fists and
empty titles show nothing; showing the same title twice is
a no-op.

The catalog is registerable data. The built-in catalog is a
small generic example (Sword/Bow/Staff/Dagger box parts);
register your own titles over it:

```gdscript
held.register("Laser Axe", {"style": "chop",
    "detailed_id": "laser_axe", "hand": "R",
    "boxes": [[Vector3(0.08, 0.9, 0.12),
               Vector3(0, -0.45, 0), Color(0.9, 0.3, 0.3)]]})
held.set_detailed_builder(func(id, quality): return build_mesh(id, quality))
held.set_material_maker(func(color): return make_material(color))
```

Tier/variant titles alias onto a family title instead
of falling through to punch:

```gdscript
held.register_family("Bow", ["Hunting Bow", "Ironwood Bow"])
held.register_alias("Stone Dagger", "Dagger",
    {"detailed_id": "stone_dagger"})  # overrides merge over family
```

Chains resolve, cycles and junk entries are inert, and
an explicit `register()` wins over an alias.

Detailed meshes and materials are injected Callables, never
preload dependencies: without a builder, box parts render;
without a material maker, a plain albedo material does.

API: `register`, `register_alias`, `register_family`,
`resolve_title`, `has_title`, `catalog_titles`,
`alias_titles`, `style_for`,
`detailed_id`, `hand_side`, `set_detailed_builder`,
`set_material_maker`, `set_quality`, `set_fade`, `fade`,
`show`, `clear`.

## Tests

`tests/test_toolkit_core.gd` covers this addon with the
other core toolkits.

Round 122: held_weapon junk values are inert (padded/
cased titles resolve, junk spec fields read defaults,
junk box parts read the default part, NaN fade inert).

Round 151: held_weapon junk values are inert
(Variant entry points and caller vars,
padded/StringName spec/override/box keys land
first-wins, single boxes land, bool is not a
fade, arity-checked seams inert).

Round 161: held_weapon single array box part and
dict colours land; three array parts stay three.

Round 190: held junk second pass is inert
(exact spec/box keys win padded/cased twins;
wrapped/keyed/pair title, spec, fields, fade,
quality, grip, root, boxes, box entries,
family, alias, and builder/material seams
land; container numerics land, bool is not a
number, wrong-arity seams stay inert).

Round 200: held junk second pass is inert
(data/state/record/payload wrappers, flag-dict
family titles, keyed/pair-entry boxes, wrapped
catalog/alias caller vars and dict vectors with
a missing component land; bool is not a number,
numeric titles never stringify).
