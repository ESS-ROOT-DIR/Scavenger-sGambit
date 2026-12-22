extends RefCounted
## Companions toolkit (Micheal 2026-12-21 07:47-07:49
## EST): trio final. Choice at Act 1 start if the
## Companion Forge unlock is owned. Orby damages,
## cute pet stuns attackers, heal sprite mends.
## Every companion talks its own script, restrained,
## big reactions only. Only Orby beep-boops; pet
## chirps and growls; sprite chimes. All voices
## synthesized note patterns, no samples. Autos and
## companions hold while owner stealthed (main gate).

const TALK_COOLDOWN := 30.0
const ORBY_SHOT_PERIOD := 0.8 ## 20% faster, Micheal 07:58
const PET_STUN := 2.0
const PET_ICD := 10.0
## Wisp (Micheal 2026-12-21 10:45 EST): always
## mends, no 70% trigger, CD 10, heal 5% max HP,
## bubble stacks to 20% max HP,
## no overheal.
const SPRITE_HEAL_FRAC := 0.05
const SPRITE_BUBBLE_FRAC := 0.10
const SPRITE_SHIELD_CAP_FRAC := 0.20 ## stacks to 20% (2026-12-22)
const SPRITE_CD := 10.0
const WISP_ALPHA := 0.45 ## translucent smokey
## Pip ground follow (Micheal 2026-12-21 09:59
## EST): dragged through dirt and toppling. Root
## rides leg clearance over terrain at Pip's own
## xz, chase speed grows with distance, far snap
## beside owner, trot bob only while moving.
const PET_CLEARANCE := 0.29 ## leg bottom to root
const PET_WALK_SPEED := 4.5
const PET_CATCHUP_SPEED := 9.0
const PET_SNAP_DIST := 12.0
const KINDS := ["orby", "pet", "sprite"]

const CARDS := {
	"orby": {"title": "Orby",
		"role": "Damage",
		"blurb": "Wheatley eye. Shoots foes for you.\nBeep boops. Big reactions only.",
		"color": Color(0.35, 0.75, 1.0)},
	"pet": {"title": "Pip",
		"role": "Guard",
		"blurb": "Cute pet. Stuns whoever hits you\nfor 2s, every 10s. No damage.",
		"color": Color(1.0, 0.62, 0.35)},
	"sprite": {"title": "Wisp",
		"role": "Mend",
		"blurb": "Heal sprite. Always mending:\nheal 5% + shield stacks to 20% max HP, every 10s.",
		"color": Color(0.55, 1.0, 0.65)},
}

## Own scripts per personality. Big reactions only:
## near_death and danger. No routine chatter.
const SCRIPTS := {
	"orby": {
		"near_death": ["BEEP BEEP BEEP!!", "BOOP?! BEEP!!",
			"WEE-OO WEE-OO!!"],
		"danger": ["Beep?!", "Boop boop!", "Bweep!"],
		"shoot": ["Pew!", "Bweep-pew!", "Boop! Pew!"],
		"kill": ["BEEP! Got one!", "Boop boop BOOP!",
			"Whee! Beep!"],
		"act": ["Beep boop!", "Bweep bweep!"]},
	"pet": {
		"near_death": ["YIP YIP YIP!!", "GRRRR!! YIP!!"],
		"danger": ["Grrr...", "Chirp chirp!", "Yip!"],
		"act": ["Chirp!", "Mrrp!"]},
	"sprite": {
		"near_death": ["♪♪♪!!", "✦♪✦♪!!"],
		"danger": ["♪?", "✦♪"],
		"act": ["♪✦♪", "✦♪✦"]},
}

## Synthesized voices: [frequency, seconds] notes.
## Orby square-ish beeps, pet chirps/growl lows,
## sprite high chime arpeggios. No samples.
const CHIRPS := {
	"orby": {
		"near_death": [[1560.0, 0.09], [1560.0, 0.09],
			[2090.0, 0.14]],
		"danger": [[1180.0, 0.08], [880.0, 0.10]],
		"shoot": [[2090.0, 0.05], [1560.0, 0.06]],
		"kill": [[1320.0, 0.07], [1760.0, 0.07],
			[2349.0, 0.12]],
		"act": [[1320.0, 0.07], [1760.0, 0.09]]},
	"pet": {
		"near_death": [[1900.0, 0.06], [2300.0, 0.06],
			[1900.0, 0.08]],
		"danger": [[140.0, 0.16], [120.0, 0.16]],
		"act": [[2100.0, 0.05], [2600.0, 0.07]]},
	"sprite": {
		"near_death": [[2637.0, 0.08], [3136.0, 0.08],
			[3951.0, 0.12]],
		"danger": [[2349.0, 0.09], [2637.0, 0.11]],
		"act": [[3136.0, 0.07], [3951.0, 0.10]]},
}

static func valid_kind(kind: String) -> String:
	return kind if kind in KINDS else "orby"

## Rival companions (Micheal 2026-12-21 10:13
## EST): Nightmare rivals each get a random
## companion, the nemesis always gets a random
## companion at any difficulty. Seeded so a run
## is stable across acts. "" means none.
static func rival_companion_kind(difficulty: int,
		is_nemesis: bool, seed_value: int) -> String:
	if difficulty < 3 and not is_nemesis:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 2654435761 + 97
	return KINDS[rng.randi_range(0, KINDS.size() - 1)]

static func line(kind: String, event: String,
		seed_value: int) -> String:
	var rows: Array = SCRIPTS.get(valid_kind(kind),
		{}).get(event, [])
	if rows.is_empty():
		return ""
	return str(rows[absi(seed_value) % rows.size()])

static func chirp(kind: String, event: String) -> Array:
	return CHIRPS.get(valid_kind(kind), {}).get(event, [])

static func deals_damage(kind: String) -> bool:
	return valid_kind(kind) == "orby"

## Movement love (Micheal 2026-12-21 08:24 EST):
## Pip walks the ground beside you, Wheatley floats
## at the shoulder, Wisp circles your body. Offset
## from the owner, cam-relative right/back supplied.
static func follow_offset(kind: String, t: float,
		right: Vector3, back: Vector3,
		recoil: float = 0.0) -> Vector3:
	match valid_kind(kind):
		"pet":
			# xz target only; pet_step owns y from
			# terrain at Pip's own xz.
			return right * 1.0 + back * 0.5 \
				+ Vector3(0, PET_CLEARANCE, 0)
		"sprite":
			var a := t * 2.2
			return Vector3(cos(a) * 0.95,
				1.45 + sin(t * 3.4) * 0.18,
				sin(a) * 0.95)
		_:
			return right * 0.9 \
				+ back * (0.4 + recoil * 0.35) \
				+ Vector3(0, 2.1 + sin(t * 3.0) * 0.15
					+ recoil * 0.2, 0)

## One ground-follow step for Pip. current and
## target_xz world space (target y ignored),
## ground_y terrain height at the stepped xz.
## Returns {pos, yaw, speed_frac}: pos feet on
## ground plus trot bob scaled by speed, yaw faces
## travel (tail rides +z, forward -z), speed_frac
## 0 idle to 1 full catch-up for leg swing.
static func pet_step(current: Vector3,
		target_xz: Vector3, ground_y: float,
		delta: float, t: float) -> Dictionary:
	var flat := Vector2(target_xz.x - current.x,
		target_xz.z - current.z)
	var dist := flat.length()
	var pos := current
	var speed_frac := 0.0
	var yaw := atan2(-flat.x, -flat.y) \
		if dist > 0.05 else 0.0
	if dist > PET_SNAP_DIST:
		pos.x = target_xz.x
		pos.z = target_xz.z
	elif dist > 0.05:
		var speed := lerpf(PET_WALK_SPEED,
			PET_CATCHUP_SPEED,
			clampf((dist - 1.5) / 4.0, 0.0, 1.0))
		var step := minf(dist, speed * delta)
		var dir := flat / dist
		pos.x += dir.x * step
		pos.z += dir.y * step
		speed_frac = clampf(step / maxf(delta, 0.001)
			/ PET_CATCHUP_SPEED, 0.0, 1.0)
	pos.y = ground_y + PET_CLEARANCE \
		+ absf(sin(t * 9.0)) * 0.05 * speed_frac
	return {"pos": pos, "yaw": yaw,
		"speed_frac": speed_frac,
		"moving": dist > 0.05}

## Wheatley blink: 0 open, 1 closed, brief every
## ~3.4s with a double-blink sometimes.
static func blink_amount(t: float) -> float:
	var phase := fmod(t, 3.4)
	if phase < 0.14:
		return sin(phase / 0.14 * PI)
	if phase > 3.05 and phase < 3.19:
		return sin((phase - 3.05) / 0.14 * PI) * 0.7
	return 0.0

## Wheatley expression (Micheal 2026-12-22):
## expressive sounds, bubbles, look, facing,
## shoot. Pure table: lid = eyelid close amount
## on top of blink, pupil/iris scale, bubble pop
## scale. Danger wide-eyed, shoot narrowed aim,
## kill delighted, near_death panic squint.
const EXPRESSIONS := {
	"act": {"lid": 0.0, "pupil": 1.0,
		"iris": 1.0, "bubble": 1.0},
	"danger": {"lid": -0.25, "pupil": 0.65,
		"iris": 1.25, "bubble": 1.2},
	"near_death": {"lid": 0.45, "pupil": 0.5,
		"iris": 1.35, "bubble": 1.35},
	"shoot": {"lid": 0.35, "pupil": 1.3,
		"iris": 0.9, "bubble": 1.1},
	"kill": {"lid": -0.15, "pupil": 1.45,
		"iris": 1.15, "bubble": 1.25},
}

static func expression(kind: String,
		event: String) -> Dictionary:
	if valid_kind(kind) != "orby":
		return EXPRESSIONS["act"]
	return EXPRESSIONS.get(event, EXPRESSIONS["act"])
