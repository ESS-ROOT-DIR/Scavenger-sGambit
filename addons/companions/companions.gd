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
const SPRITE_THRESHOLD := 0.70
const SPRITE_HEAL := 5.0
const SPRITE_BUBBLE := 10.0
const SPRITE_CD := 20.0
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
		"blurb": "Heal sprite. Under 70% health:\nheal 5 + bubble 10, every 20s.",
		"color": Color(0.55, 1.0, 0.65)},
}

## Own scripts per personality. Big reactions only:
## near_death and danger. No routine chatter.
const SCRIPTS := {
	"orby": {
		"near_death": ["BEEP BEEP BEEP!!", "BOOP?! BEEP!!",
			"WEE-OO WEE-OO!!"],
		"danger": ["Beep?!", "Boop boop!", "Bweep!"],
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
