extends SceneTree
var f := 0
func ok(c: bool, n: String) -> void:
	print(("PASS " if c else "FAIL ") + n)
	if not c: f += 1
func _init() -> void:
	var m := FileAccess.get_file_as_string("res://game/main.gd")
	for s in ['_earn_shards(1, "node")','_earn_shards(2, "creature")','_earn_shards(10, "act")','_earn_shards(25, "victory")','* 0.5 *','ceil(exact)']:
		ok(s in m, s)
	# Craft earn ripped out; rival kill pays 5 instead.
	ok('_earn_shards(5, "rival:"' in m and '_earn_shards(1, "craft")' not in m, '_earn_shards(5, "rival:") no craft')
	# 50% cut ceil: node1->1, creature2->1, act10->5, victory25->13; featured x1.5 act10->8
	ok(int(ceil(1*0.5))==1 and int(ceil(25*0.5))==13 and int(ceil(10*1.5*0.5))==8, "ceil math")
	print("failures: ", f)
	quit(f)
