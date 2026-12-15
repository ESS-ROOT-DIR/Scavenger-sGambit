extends RefCounted
const HERB_SEC := 3600
const BASE_CAP_SEC := 8 * 3600
static func tick(now: int, last: int, carry: int, cap_sec: int) -> Array:
	if last <= 0:
		return [0, 0]
	var elapsed := clampi(now - last, 0, cap_sec)
	var total := elapsed + carry
	return [total / HERB_SEC, total % HERB_SEC]
