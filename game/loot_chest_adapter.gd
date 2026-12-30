extends RefCounted
## Loot chest adapter (round175): the catalog toolkit
## is generic, this game owns spawn expectation, loot
## contents, and the depleting unlock timer. Contents
## ride the catalog Callable form, never its table
## form: table chance rolls would shift the seeded
## stream and change shipped payouts. Chest kit law
## stays in main: no rerolls, never remove or replace
## a relic, at cap or duplicate pays jewels.
const Kit := preload(
	"res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")

const CHANNEL_SECONDS := 5.0
const CHANNEL_RADIUS := 2.4
const DECAY_PER_SECOND := 0.5
const RELIC_CHANCE := 0.30
const ADORN_CHANCE := 0.20
const FLOOR_TERM := 0.25
const SCATTER_ROLLS := 110

static func expected_count(gold_chance: float) -> float:
	return Kit.expected_count(SCATTER_ROLLS,
		gold_chance, FLOOR_TERM)

static func roll_count(gold_chance: float,
		spot_count: int,
		rng: RandomNumberGenerator) -> int:
	return Kit.roll_count(expected_count(gold_chance),
		spot_count, rng)

static func roll_loot(act: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var a := clampi(act, 0, 3)
	return Kit.roll_loot(func(r: RandomNumberGenerator) -> Dictionary:
		return {
			"gold": r.randi_range(250, 400) + a * 75,
			"shards": r.randi_range(8, 16) + a * 4,
			"jewels": r.randi_range(2, 4) \
				+ (1 if a >= 2 else 0),
			"mithril": r.randi_range(1, 2),
			"bandage": r.randi_range(1, 2),
			"cooked_meat": 1,
			"relic_event": r.randf() < RELIC_CHANCE,
			"adorn_event": r.randf() < ADORN_CHANCE,
		}, rng)

## Catalog paint fills its bar; shipped unlock timer
## depletes, lid rattles and lifts. Catalog first for
## visibility and impostor guards, then shipped paint
## on valid parts only.
static func paint_channel(parts: Dictionary,
		progress: float, opened: bool) -> void:
	Kit.paint_channel(parts, progress, opened)
	var p := 0.0 if is_nan(progress) \
		else clampf(progress, 0.0, 1.0)
	var bar: Variant = parts.get("bar")
	if bar is MeshInstance3D and is_instance_valid(bar):
		bar.scale.x = clampf(1.0 - p, 0.01, 1.0)
	var lid: Variant = parts.get("lid")
	if lid is Node3D and is_instance_valid(lid):
		var rattle := sin(p * 40.0) * 0.03 * p
		lid.rotation.x = -1.9 if opened \
			else -0.35 * p + rattle
		lid.position.y = 0.55 \
			+ (0.0 if opened else 0.08 * p)
