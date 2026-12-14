extends Resource
## What a character may do. Any mix, for players and AI alike.
## Defense is per-character too: dash and serpentine are the AI's way of
## not standing still to be shot, and crouch is the low profile.

@export var can_move := true
@export var can_jump := true
@export var can_climb := true
@export var can_attack := true
@export var can_collect := true  ## dead knob: read nowhere; every body is made a collector regardless
@export var can_dash := true
@export var can_crouch := true
## Whether bodies can stack: stand on this body's head, and this body
## stand on theirs. True is plain capsule physics, and it happens:
## the hero rides an enemy's head, an enemy rides the hero's, and two
## foes box the hero in. False makes heads slippery: a body that
## lands on another slides off instead of resting there, so nobody
## gets ridden or boxed in. Per character, so a game can make the
## turret unstandable and the rabbit a stepping stone, or turn
## stacking off for everyone by setting it false in every file.
@export var can_stack := true
## Whether this body's Brain leads projectile targets by their
## velocity, aiming where they will be when the shot arrives.
## Enemies predict, so kiting and dashing are real counterplay; the
## player AI does not, so Auto never gets the advantage. An ability,
## not a team check, so a game can hand prediction to anyone.
@export var predicts_shots := false
## Chance (0-1) the AI dashes when its target attacks within 6 m.
## For the hero this stacks with the Auto dash bonus and skill bonus.
@export var dash_chance := 0.0
## Dead knob: read nowhere. The motor owns both dash cooldowns
## (1.0 s by hand, 5.0 s under a Brain); this value changes nothing.
@export var dash_cooldown := 0.0
## Weave side to side while hunting, so it is harder to hit. 0 is straight.
@export var serpentine := 0.0
## What a hit looks like on this character. The splatter is the blood burst
## and the mark it leaves on the ground; knockback_scale multiplies the
## push the hit deals (0 is immovable, more than 1 is light and gets thrown).
@export var blood_color := Color(0.6, 0.05, 0.05)
@export var splatter := true
@export var knockback_scale := 1.0
@export var hit_flash := true
@export var damage_numbers := true
## Accuracy vs toughness: the attacker's accuracy against the defender's
## toughness. High accuracy vs low toughness deals more damage and crits
## slightly more often; the reverse deals less damage and crits less.
@export var accuracy := 10.0
@export var toughness := 10.0
## Crit: a random roll that multiplies damage. NPCs crit twice as often
## as the player (0.20 vs 0.10); both start at 2x crit damage. The player
## can raise both rate and damage through skills; an NPC can raise only
## its crit damage, never its rate.
@export var crit_chance := 0.10
@export var crit_mult := 2.0
## Specialization flags, granted by the mutually exclusive path skills.
@export var crouch_crit := false      ## Deadly Eye: every hit dealt while crouching crits, not just the first
@export var ambush := false           ## Track and Ambush: crouched and unseen; the Brain caps ambush sight at min(sight x 0.25, 8 m)
@export var back_attack_bonus := 0.0  ## added to the weapon back-attack multiplier
@export var crossbow := false        ## Crossbow skill: unlocks crossbow crafting
@export var thorns := false           ## Thorns and Poise: reflect melee while shielded
@export var projectile_speed_scale := 1.0  ## Ballistics
## Armor is a flat reduction on every hit. It scales with health: the
## body gains `armor_gain` armor every time it levels up, so a higher
## level body is both harder to hurt and harder to kill.
@export var armor := 0.0
@export var armor_gain := 1.0
## Kite: a ranged body keeps its distance instead of closing in. When
## true, the Brain retreats when the target gets closer than the
## preferred range, and only closes in when it is out of range. The
## difficulty kite lever scales how far it keeps, not how fast it
## repositions; retreat speed does not change.
@export var kite := false
## How far this body can see. The Brain's sight is set from this, so a
## body with a longer sight targets things farther away instead of
## wandering past them. The arena is 40 m across; 25 m covers most of
## it without reaching across the whole map.
@export var sight_range := 25.0
@export var weapons: Array[Resource] = []
