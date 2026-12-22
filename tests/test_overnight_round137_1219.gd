extends SceneTree
## Round one hundred thirty-seven (Micheal
## 2026-12-22 18:06 EST): shards down a bit,
## experienced skew. His one-shot Normal on a
## new account banked 275 shards; an experienced
## farmer hits the node ceiling every act, so
## the tune trims that ceiling and the large-pay
## share, while minimum-one small pays protect
## a new player's first shards.
const Gambit := preload("res://game/gambit.gd")
var failures := 0
var passes := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	check("node ceiling trimmed per act",
		int(Gambit.SOURCE_CAPS["node"]) == 28,
		Gambit.SOURCE_CAPS)
	var st: Dictionary = Gambit.new_state()
	var node_paid := 0
	for i in 40:
		node_paid += Gambit.earn(st, 1, "node", 0)
	check("forty nodes pay ceiling only",
		node_paid == 28, node_paid)
	check("large pays share down a bit",
		Gambit.halved(5) == 2
		and Gambit.halved(10) == 4
		and Gambit.halved(25) == 10,
		[Gambit.halved(5), Gambit.halved(10),
			Gambit.halved(25)])
	check("small pays minimum one protected",
		Gambit.halved(0) == 0
		and Gambit.halved(1) == 1
		and Gambit.halved(2) == 1)
	var rs: Dictionary = Gambit.new_state()
	check("rival decay down a bit",
		Gambit.earn_rival_kill(rs, "iris", 0) == 2
		and Gambit.earn_rival_kill(rs, "iris", 0) == 1
		and Gambit.earn_rival_kill(rs, "iris", 0) == 1
		and Gambit.earn_rival_kill(rs, "iris", 0) == 0)
	# Act and victory pays through the live seam
	# shape: caller halves, gambit shares.
	check("act pay three to two",
		Gambit.halved(int(ceil(10 * 0.5))) == 2)
	check("victory pay seven to six",
		Gambit.halved(int(ceil(25 * 0.5))) == 6)
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)
