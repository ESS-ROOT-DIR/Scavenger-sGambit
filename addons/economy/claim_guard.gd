extends RefCounted
## Claim guard: never cheat the reward, never let the reward be
## cheated. Idempotency keys (one impression/receipt pays once),
## daily caps, cooldowns, and clock-rollback detection, as a pure
## state machine the game persists with to_dict()/from_dict().
## Wallet.claim_reward covers cap/cooldown/impression-once; this
## adds the rollback law and a standalone gate for any claim type.
##
##   var guard = ClaimGuard.new()
##   var verdict = guard.try_claim("menu_gems", impression_id,
##       day_key, now_unix, daily_cap, cooldown_sec)
##   if verdict["ok"]: pay_exact_reward()

var _seen := {} # idempotency key -> true
var _claims := {} # placement -> {day, count, last}
var _max_day := ""
var _last_seen_unix := 0
var _rollback_count := 0


func try_claim(placement_id: String, idempotency_key: String,
		day_key: String, now_unix: int, daily_cap: int,
		cooldown_sec: int, rollback_tolerance_sec: int = 300) -> Dictionary:
	if idempotency_key == "":
		return {"ok": false, "reason": "no idempotency key; "
			+ "a claim that cannot be deduplicated does not pay"}
	if _seen.has(idempotency_key):
		return {"ok": false, "reason": "already claimed"}
	if daily_cap <= 0:
		return {"ok": false, "reason": "placement disabled"}
	var rollback := check_clock(day_key, now_unix,
		rollback_tolerance_sec)
	if rollback["rolled_back"]:
		_rollback_count += 1
		return {"ok": false, "reason": "clock rollback detected; "
			+ "caps do not reset backwards",
			"rollback": rollback}
	var claim: Dictionary = _claims.get(placement_id,
		{"day": "", "count": 0, "last": 0})
	if str(claim["day"]) != day_key:
		claim = {"day": day_key, "count": 0,
			"last": int(claim["last"])}
	if int(claim["count"]) >= daily_cap:
		return {"ok": false, "reason": "daily cap reached"}
	if int(claim["last"]) > 0 \
			and now_unix - int(claim["last"]) < cooldown_sec:
		return {"ok": false, "reason": "cooldown",
			"retry_in_sec": cooldown_sec
				- (now_unix - int(claim["last"]))}
	claim["count"] = int(claim["count"]) + 1
	claim["last"] = now_unix
	_claims[placement_id] = claim
	_seen[idempotency_key] = true
	_note_clock(day_key, now_unix)
	return {"ok": true, "reason": "",
		"claims_left": daily_cap - int(claim["count"])}


func check_clock(day_key: String, now_unix: int,
		tolerance_sec: int = 300) -> Dictionary:
	var day_back := _max_day != "" and day_key < _max_day
	var time_back := _last_seen_unix > 0 \
		and now_unix < _last_seen_unix - tolerance_sec
	return {"rolled_back": day_back or time_back,
		"day_back": day_back, "time_back": time_back,
		"max_day": _max_day, "last_seen_unix": _last_seen_unix}


func note_seen(day_key: String, now_unix: int) -> void:
	## Record honest time passing (app open, save) so rollback has
	## a high-water mark even between claims.
	_note_clock(day_key, now_unix)


func _note_clock(day_key: String, now_unix: int) -> void:
	if day_key > _max_day:
		_max_day = day_key
	if now_unix > _last_seen_unix:
		_last_seen_unix = now_unix


func claims_left(placement_id: String, day_key: String,
		daily_cap: int) -> int:
	var claim: Dictionary = _claims.get(placement_id,
		{"day": "", "count": 0})
	if str(claim["day"]) != day_key:
		# A past day_key never resurrects yesterday's cap.
		return 0 if day_key < _max_day else daily_cap
	return maxi(0, daily_cap - int(claim["count"]))


func rollback_count() -> int:
	return _rollback_count


func to_dict() -> Dictionary:
	return {"version": 1, "seen": _seen.keys(),
		"claims": _claims.duplicate(true), "max_day": _max_day,
		"last_seen_unix": _last_seen_unix,
		"rollback_count": _rollback_count}


func from_dict(data: Dictionary) -> void:
	if int(data.get("version", 0)) != 1:
		return
	_seen.clear()
	for k in data.get("seen", []):
		_seen[str(k)] = true
	_claims = (data.get("claims", {}) as Dictionary).duplicate(true)
	_max_day = str(data.get("max_day", ""))
	_last_seen_unix = int(data.get("last_seen_unix", 0))
	_rollback_count = int(data.get("rollback_count", 0))
