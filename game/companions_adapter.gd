extends RefCounted
## Companions adapter (round177 alignment
## slice17): catalog companions is an instance
## kit with shipped defaults; this named
## adapter holds the one live kit outside the
## synced files and keeps the shipped static
## API and numbers exact. ORBY_SHOT_PERIOD
## lives here, the catalog carries no such
## var. Combat law stays caller-side: Orby
## damage 9 pierce, never neutral or friendly
## unprovoked, Pip stun, Wisp mend through
## veil, identity metadata in autos.

const Kit := preload(
	"res://addons/companions/companions.gd")

const TALK_COOLDOWN := 30.0
const ORBY_SHOT_PERIOD := 0.8
const PET_STUN := 2.0
const PET_ICD := 10.0
const SPRITE_HEAL_FRAC := 0.05
const SPRITE_BUBBLE_FRAC := 0.10
const SPRITE_SHIELD_CAP_FRAC := 0.20
const SPRITE_CD := 10.0
const WISP_ALPHA := 0.45
const PET_CLEARANCE := 0.29
const PET_WALK_SPEED := 4.5
const PET_CATCHUP_SPEED := 9.0
const PET_SNAP_DIST := 12.0

static var _kit: RefCounted
static var KINDS: Array = _instance().kinds
static var CARDS: Dictionary = _instance().cards

static func _instance() -> RefCounted:
	if _kit == null:
		_kit = Kit.new()
	return _kit

static func valid_kind(kind: String) -> String:
	return _instance().valid_kind(kind)

static func rival_companion_kind(difficulty: int,
		is_nemesis: bool, seed_value: int) -> String:
	return _instance().rival_companion_kind(
		difficulty, is_nemesis, seed_value)

static func line(kind: String, event: String,
		seed_value: int) -> String:
	return _instance().line(kind, event, seed_value)

static func chirp(kind: String,
		event: String) -> Array:
	return _instance().chirp(kind, event)

static func deals_damage(kind: String) -> bool:
	return _instance().deals_damage(kind)

static func follow_offset(kind: String, t: float,
		right: Vector3, back: Vector3,
		recoil: float = 0.0) -> Vector3:
	return _instance().follow_offset(
		kind, t, right, back, recoil)

static func pet_step(current: Vector3,
		target_xz: Vector3, ground_y: float,
		delta: float, t: float) -> Dictionary:
	return _instance().pet_step(
		current, target_xz, ground_y, delta, t)

static func blink_amount(t: float) -> float:
	return _instance().blink_amount(t)

static func expression(kind: String,
		event: String) -> Dictionary:
	return _instance().expression(kind, event)
