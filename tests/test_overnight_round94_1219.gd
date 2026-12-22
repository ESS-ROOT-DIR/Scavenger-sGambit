extends SceneTree
## Round94 asset compliance manifest, waivers, UiScale
## duplication, debt ratchet. Catalog first: every assets/
## file listed once, excluded/unverified carry a waiver,
## debt counts at or under tests/debt_budget.txt.
var _pass := 0
var _fail := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name, " ", detail)

func _walk(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if n != "." and n != "..":
			var p := dir + "/" + n
			if d.current_is_dir():
				_walk(p, out)
			else:
				out.append(p)
		n = d.get_next()

func _init() -> void:
	var rows := {}
	var waivers := 0
	var orphans := 0
	var unverified := 0
	var text := FileAccess.get_file_as_string(
		"res://docs/ASSET_MANIFEST.tsv")
	for line in text.split("\n"):
		if line == "" or line.begins_with("#") \
				or line.begins_with("path\t"):
			continue
		var c := line.split("\t")
		if c.size() != 6:
			continue
		rows[c[0]] = c
		if c[5] != "":
			waivers += 1
		if c[5].begins_with("orphan import"):
			orphans += 1
		if c[4] == "unverified":
			unverified += 1
	var files: Array = []
	_walk("res://assets", files)
	var missing: Array = []
	for f in files:
		var rel := str(f).trim_prefix("res://")
		if not rows.has(rel):
			missing.append(rel)
	check("manifest covers every asset", missing.is_empty()
		and rows.size() == files.size(),
		[rows.size(), files.size(), missing.slice(0, 3)])
	var unwaived := 0
	for p in rows:
		var c: Array = rows[p]
		if (c[3] != "shipped" and c[3] != "sidecar") \
				or c[4] == "unverified":
			if c[5] == "":
				unwaived += 1
	check("excluded and unverified waived", unwaived == 0
		and waivers > 0, [unwaived, waivers])
	var budget := {}
	for line in FileAccess.get_file_as_string(
			"res://tests/debt_budget.txt").split("\n"):
		if "=" in line and not line.begins_with("#"):
			var kv := line.split("=")
			budget[kv[0]] = int(kv[1])
	check("orphan import debt ratchet",
		orphans <= int(budget.get("orphan_imports", -1)), orphans)
	check("unverified provenance debt ratchet",
		unverified <= int(budget.get(
			"unverified_provenance", -1)), unverified)
	check("unmanifested debt zero",
		missing.size() <= int(budget.get(
			"unmanifested_assets", -1)), missing.size())
	# UiScale one home, exact old formula values.
	check("layout factor 720p", is_equal_approx(
		UiScale.layout_factor(Vector2(1280, 720)), 1.0))
	check("layout factor floor", is_equal_approx(
		UiScale.layout_factor(Vector2(320, 240)), 0.55))
	check("layout factor cap", is_equal_approx(
		UiScale.layout_factor(Vector2(3840, 2160)), 1.6))
	var TouchLayout := load("res://game/touch_layout.gd")
	var SafeArea := load("res://game/safe_area_cluster.gd")
	check("adopters agree with UiScale",
		is_equal_approx(TouchLayout.scale_for(Vector2(2400, 1080)),
			UiScale.layout_factor(Vector2(2400, 1080)))
		and is_equal_approx(
			SafeArea.scale_for(Vector2(1080, 2400)),
			UiScale.layout_factor(Vector2(1080, 2400))))
	print("test_overnight_round94_1219: %d PASS, %d FAIL"
		% [_pass, _fail])
	quit(1 if _fail > 0 else 0)
