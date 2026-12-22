extends SceneTree
## Round 116: pest markers display the pest only.
## Micheal liked the pest image and animation, but not
## the plot-number box beside it. This exercises the
## real farm marker builder without building the whole
## homestead; the shot tool covers it on real plots.
const Farm := preload("res://game/farm.gd")
var failures := 0
var passes := 0

func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)

func _init() -> void:
	var farm = Farm.new()
	var kinds := ["aphids", "blight", "moles", "unknown"]
	var icons := ["🐛", "🍂", "🦫", "🐛"]
	farm.meta.farm_plots = []
	farm.plot_pos = []
	farm.pest_nodes = []
	for i in kinds.size():
		farm.meta.farm_plots.append({
			"pest": {"kind": kinds[i], "severity": 2}})
		farm.plot_pos.append(Vector3(float(i) * 3.0, 0.5, 0.0))
		farm.pest_nodes.append(null)
		farm._refresh_pest_marker(i)
	for i in kinds.size():
		var marker: Label3D = farm.pest_nodes[i]
		check(marker != null and marker.text == icons[i],
			"%s marker displays pest only" % kinds[i])
	var digits := false
	for i in kinds.size():
		for ch in farm.pest_nodes[i].text:
			if ch >= "0" and ch <= "9":
				digits = true
	check(not digits, "pest markers carry no plot number")
	var first: Label3D = farm.pest_nodes[0]
	check(first.billboard == BaseMaterial3D.BILLBOARD_ENABLED
		and first.no_depth_test
		and first.position == farm.plot_pos[0] + Vector3(0, 2.2, 0),
		"pest marker stays anchored over its plot")
	farm.meta.farm_plots[0].erase("pest")
	farm._refresh_pest_marker(0)
	check(farm.pest_nodes[0] == null,
		"cleared pest marker disappears")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
