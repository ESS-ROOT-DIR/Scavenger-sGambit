extends SceneTree
const M:=preload("res://game/skill_matrix.gd")
func _init():
	var c={"tank no nimble":not M.allowed("shield","nimble"),"tank yes bulwark":M.allowed("shield","bulwark"),"tank no crit":not M.allowed("shield","deadly_eye"),"tank no ballistics":not M.allowed("shield","ballistics"),"tank no speed":not M.allowed("shield","swift"),"roundhouse L1":M.level_for("roundhouse")==1,"bulwark capped L10":M.level_for("bulwark")==10,"monk roundhouse":M.allowed("monk","roundhouse"),"archer ballistics":M.allowed("archer","ballistics")}
	var f=0
	for k in c: print(("PASS " if c[k] else "FAIL ")+k); f+=0 if c[k] else 1
	print("skill matrix pin: %d PASS %d FAIL"%[c.size()-f,f]); quit(1 if f else 0)
