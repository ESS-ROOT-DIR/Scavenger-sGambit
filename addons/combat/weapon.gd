extends Resource
## One file per weapon or tool. A bullet is just a fast projectile with no gravity.

@export var title := "Sword"
@export_enum("melee", "projectile") var mode := "melee"
@export_enum("slash", "pierce", "blunt", "chop", "mine") var kind := "slash"
@export var damage := 10.0
## Damage rolls between damage * (1 - variance) and damage * (1 + variance),
## so every weapon has a min and a max instead of one flat number.
@export var damage_variance := 0.2
## Damage multiplier when the attacker hits the target from behind.
## Health applies it only when the hit's team is "player" and the
## defender has a Brain, so a player-team NPC peer can back-attack
## and a Brain-free defender is immune. The dagger is the back-attack
## weapon (6x), the blaster barely benefits (1.5x).
@export var back_attack_mult := 2.0
## Ammo: an item id this weapon spends per shot, empty for none. The
## sling spends a stone per shot; the bow needs no arrows.
@export var ammo_item := ""
@export var ammo_per_shot := 1
## A secondary weapon lives in the secondary slot, not the primary
## weapons list. The sling is the secondary: it is crafted into the
## slot, and a body that already has it cannot craft another.
@export var secondary := false
## A natural weapon is the body's own (fists, claws, a bite), not a
## crafted tool. A body holding only natural weapons counts as unarmed.
@export var natural := false
@export var preferred := false
@export var cooldown := 0.4
@export var reach := 2.2           ## melee reach, or aim-assist distance
@export var arc_degrees := 100.0   ## melee swing width
@export var speed := 30.0          ## projectile only
@export var drop := 0.0            ## projectile gravity
@export var knockback := 3.0
## Strikes per swing against a teamed foe (Mithril Double
## Daggers hit twice, SG1-127). Resource nodes are teamless
## and always take one hit, so farming never doubles.
@export var hits := 1
## Flat armor ignored per hit (Wukong pen tiers,
## Artemis bow pen 1/2/3). Melee and projectile hits
## both carry it into Health.
@export var armor_pen := 0.0
## Splash on impact. Vulcan upgrade (2026-12-22):
## firecracker, bomb, and rocket all aim at terrain,
## explode on any terrain, AOE damage unscaled
## (weapon damage x splash_frac, no damage_scale),
## radius +1 over the old bomb/rocket values, and
## every hit leaves a fire DoT. Falloff to half at
## the rim, primary target and same team excluded.
@export var splash_radius := 0.0
@export var splash_frac := 0.5
@export var fire_dot_seconds := 0.0
