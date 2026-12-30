extends RefCounted
## Armor adapter (round176 alignment slice16):
## the catalog armor_toolkit is table-passing
## instance form; this named adapter owns the
## shipped tables and seams outside the synced
## files so every call site keeps the shipped
## API and numbers exact. Flat worn values
## cloth 2, leather 4, iron 6, mithril 8;
## worn replaces base only when higher, passive
## rides both sides; Wukong born leather;
## tier 3/4 affix roll, plain below; blast
## fraction times the caller's blast resist.
## Shield +5 armor and minimum one damage live
## in combat health, untouched here.

const Kit := preload(
	"res://addons/armor_toolkit/armor_toolkit.gd")
const CW := preload("res://game/class_weapons.gd")
const GearAffixes := preload(
	"res://game/gear_affixes.gd")

static var _kit: RefCounted

static func _instance() -> RefCounted:
	if _kit == null:
		_kit = Kit.new()
		_kit.lines = CW.ARMOR_LINES
		_kit.recipes = CW.ARMOR_RECIPES
		_kit.tier_order = CW.ARMOR
		var values := {}
		for i in CW.ARMOR.size():
			values[CW.ARMOR[i]] = \
				CW.ARMOR_VALUES[i + 1]
		_kit.values = values
		_kit.base_armor = CW.BASE_ARMOR
		_kit.born = {"monk": "leather_armor"}
		_kit.affix_min_tier = 3
		_kit.plain_affix = GearAffixes.affix_of(
			"grey", "")
		_kit.affix_roller = func(
				rng: RandomNumberGenerator) -> Dictionary:
			return GearAffixes.roll(rng)
		_kit.blast_callable = func(class_id: String,
				armor_id: String) -> float:
			return CW.blast_taken_frac(
				class_id, armor_id)
	return _kit

static func line_for(class_id: String) -> Array:
	return _instance().line_for(class_id)

static func fresh_state(class_id: String) -> Dictionary:
	return _instance().fresh_state(class_id)

static func next_armor(class_id: String,
		step: int) -> String:
	return _instance().next_armor(class_id, step)

static func costs_for(armor_id: String) -> Dictionary:
	return _instance().costs_for(armor_id)

static func can_afford(bag: Variant,
		armor_id: String) -> bool:
	return _instance().can_afford(bag, armor_id)

static func try_craft(bag: Variant,
		class_id: String, step: Variant) -> Dictionary:
	return _instance().try_craft(bag, class_id, step)

static func worn_value(armor_id: Variant) -> float:
	return _instance().worn_value(armor_id)

static func effective_armor(class_id: String,
		passive_armor: Variant,
		armor_id: String) -> float:
	# Unknown classes shipped base 1.0 through
	# CW.base_armor; the catalog table alone
	# would read 0, so the adapter restores it.
	if not CW.BASE_ARMOR.has(class_id):
		var passive := 0.0
		if passive_armor is float \
				or passive_armor is int:
			passive = maxf(float(passive_armor), 0.0) \
				if is_finite(float(passive_armor)) \
				else 0.0
		var worn := worn_value(armor_id)
		if worn > 0.0:
			worn += passive
		return maxf(1.0 + passive, worn)
	return _instance().effective_armor(
		class_id, passive_armor, armor_id)

static func blast_frac(class_id: String,
		armor_id: String,
		blast_resist: float = 0.0) -> float:
	return _instance().blast_frac(class_id, armor_id) \
		* clampf(1.0 - blast_resist, 0.0, 1.0)

static func tier_of(armor_id: String) -> int:
	return _instance().tier_of(armor_id)

static func roll_affix(armor_id: String,
		rng: RandomNumberGenerator) -> Dictionary:
	return _instance().roll_affix(armor_id, rng)

static func title_of(armor_id: String) -> String:
	return Kit.title_of(armor_id)

static func cost_text(costs: Dictionary) -> String:
	return Kit.cost_text(costs)
