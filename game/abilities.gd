extends Resource
## Body abilities seam the vendored crafting module reads:
## weapons list plus skill flags by name. Everyone starts with
## fists; crafted weapons append here.

var weapons: Array = []
var equipped: Resource
var crossbow := false
var fan_of_knives := false

func best_weapon() -> Resource:
	if equipped != null and equipped in weapons:
		return equipped
	var best: Resource = null
	for weapon in weapons:
		if best == null or float(weapon.damage) > float(best.damage):
			best = weapon
	return best

func weapon_of_kind(kind: String) -> Resource:
	for weapon in weapons:
		if str(weapon.kind) == kind:
			return weapon
	return null

func has_weapon_title(title: String) -> bool:
	for weapon in weapons:
		if str(weapon.title) == title:
			return true
	return false

func equip(weapon: Resource) -> void:
	if weapon in weapons:
		equipped = weapon

func cycle_weapon() -> Resource:
	if weapons.is_empty():
		return null
	var index := weapons.find(best_weapon())
	equipped = weapons[(index + 1) % weapons.size()]
	return equipped
