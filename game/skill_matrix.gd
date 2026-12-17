extends RefCounted
## Micheal levels + class spirit. Tank no nimble/crit/ballistics/speed, yes Bulwark.
const LEVELS := {"roundhouse":1,"vitality":2,"sharpness":3,"offhand":4,"swift":5,"vitality2":6,"track_ambush":7,"deadly_eye":8,"sharpness2":9,"crossbow":10,"nimble":11,"second_wind":12,"thorns_poise":13,"killer_blow":14,"fan_of_knives":15,"swift2":16,"ballistics":17,"deadly_eye2":18,"second_wind2":19,"bulwark":20}
const DENY := {
 "shield":["nimble","deadly_eye","deadly_eye2","killer_blow","ballistics","swift","swift2","crossbow","fan_of_knives","roundhouse"],
 "archer":["bulwark","thorns_poise","roundhouse","fan_of_knives"],
 "climber":["bulwark","ballistics","crossbow","roundhouse"],
 "bomber":["nimble","fan_of_knives","roundhouse","deadly_eye2"],
 "mage":["bulwark","crossbow","ballistics","roundhouse","thorns_poise"],
 "healer":["killer_blow","fan_of_knives","ballistics","roundhouse"],
 "phantom":["bulwark","crossbow","ballistics","roundhouse","thorns_poise"],
 "monk":["crossbow","ballistics","deadly_eye","deadly_eye2","fan_of_knives"],
 "starfall":["bulwark","crossbow","roundhouse","thorns_poise"],
}
static func allowed(class_id:String, skill_id:String) -> bool:
	return skill_id in LEVELS and skill_id not in DENY.get(class_id, [])
const CAP := 10
static func level_for(skill_id:String, class_id:String = "") -> int:
	if class_id == "":
		return mini(CAP, int(LEVELS.get(skill_id, 20)))
	var allowed_ids := skills_for(class_id)
	var idx := allowed_ids.find(skill_id)
	if idx < 0:
		return CAP + 1
	return mini(CAP, 1 + (idx * CAP) / allowed_ids.size())
static func skills_for(class_id:String) -> Array:
	var out=[]
	for id in LEVELS: if allowed(class_id,id): out.append(id)
	out.sort_custom(func(a,b): return level_for(a)<level_for(b))
	return out
