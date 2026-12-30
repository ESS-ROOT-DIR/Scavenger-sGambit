extends SceneTree
## Round forty-six (Micheal 2026-12-20 08:44 EST):
## "Neutral Rival, half as likely to engage Player,
## full on defense if player is attacking Neutral."
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var path := "res://addons/neutral_engage/neutral_engage.gd"
	check("neutral engage toolkit exists",
		ResourceLoader.exists(path))
	if not ResourceLoader.exists(path):
		print("failures: ", failures)
		quit(1)
		return
	var NE = load(path)
	check("engage chance half", NE.DEFAULT_ENGAGE_CHANCE == 0.5,
		NE.DEFAULT_ENGAGE_CHANCE)
	# Unprovoked neutral: roll decides, half the range.
	check("neutral roll low engages",
		NE.hunts_player("neutral", 0.25, -1.0, 100.0))
	check("neutral roll high spares",
		not NE.hunts_player("neutral", 0.75, -1.0, 100.0))
	check("neutral roll at half spares",
		not NE.hunts_player("neutral", 0.5, -1.0, 100.0))
	# Full defense: player attack provokes regardless
	# of the engage roll, for the linger window.
	check("provoked neutral defends full",
		NE.hunts_player("neutral", 0.99, 110.0, 100.0))
	check("provoke linger expires",
		not NE.hunts_player("neutral", 0.99, 110.0, 111.0))
	check("provoke stamps linger window",
		NE.provoked_until(100.0) == 100.0 + NE.DEFAULT_DEFENSE_LINGER)
	# Other dispositions unchanged.
	check("enemy always engages",
		NE.hunts_player("enemy", 0.99, -1.0, 100.0))
	# Round165: catalog genericized nemesis out of
	# always-hunt; shipped law kept by caller adapter
	# in main, pinned in round165 pin.
	check("catalog nemesis reads unknown",
		not NE.hunts_player("nemesis", 0.99, -1.0, 100.0))
	check("friendly never engages",
		not NE.hunts_player("friendly", 0.0, 999.0, 100.0))
	check("friend never engages",
		not NE.hunts_player("friend", 0.0, 999.0, 100.0))
	# Half as likely measured: seeded sweep of the
	# roll range lands near half, enemy lands all.
	var rng := RandomNumberGenerator.new()
	rng.seed = 46046
	var neutral_hits := 0
	var enemy_hits := 0
	for i in 2000:
		var roll := rng.randf()
		if NE.hunts_player("neutral", roll, -1.0, 0.0):
			neutral_hits += 1
		if NE.hunts_player("enemy", roll, -1.0, 0.0):
			enemy_hits += 1
	check("neutral engages about half of enemy",
		absf(float(neutral_hits) / float(enemy_hits)
			- 0.5) < 0.04,
		[neutral_hits, enemy_hits])
	print("failures: ", failures)
	quit(1 if failures else 0)
