extends SceneTree
## Pin manifest gate: every tests/*.gd is listed exactly
## once in tests/pin_manifest.tsv with a kind. Pins gate
## headless at an exact PASS count via run_suite.sh
## --all-pins; shots/probes are display/perf tools listed
## so nothing is silently ungated. A new test file without
## a manifest row fails here, in the scaffold, same landing.

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var text := FileAccess.get_file_as_string(
		"res://tests/pin_manifest.tsv")
	check("manifest exists", text.length() > 0)
	var rows := {}
	var kinds := {"suite": 0, "pin": 0, "shot": 0, "probe": 0}
	var bad_rows: Array[String] = []
	for line in text.split("\n"):
		if line.strip_edges() == "" or line.begins_with("#"):
			continue
		var cols := line.split("\t")
		if cols.size() < 5:
			bad_rows.append(line)
			continue
		var path: String = cols[0]
		var kind: String = cols[1]
		if rows.has(path) or not kinds.has(kind):
			bad_rows.append(line)
			continue
		rows[path] = cols
		kinds[kind] += 1
		if kind == "pin" or kind == "suite":
			if not cols[2].is_valid_int() \
					or int(cols[2]) < 30 \
					or not cols[3].is_valid_int() \
					or int(cols[3]) <= 0:
				bad_rows.append(line)
		elif cols[4].strip_edges() == "":
			# Shot/probe rows must say why they do not gate.
			bad_rows.append(line)
	check("manifest rows well formed unique kinds valid",
		bad_rows.is_empty(), bad_rows)
	var on_disk: Array[String] = []
	var dir := DirAccess.open("res://tests")
	for file in dir.get_files():
		if file.ends_with(".gd"):
			on_disk.append("tests/" + file)
	var missing: Array[String] = []
	for path in on_disk:
		if not rows.has(path):
			missing.append(path)
	var stale: Array[String] = []
	for path in rows:
		if path not in on_disk:
			stale.append(path)
	check("every tests gd listed in manifest",
		missing.is_empty(), missing)
	check("no stale manifest rows", stale.is_empty(), stale)
	check("exactly one suite row scaffold",
		kinds["suite"] == 1
		and rows.has("tests/test_scaffold.gd")
		and rows["tests/test_scaffold.gd"][1] == "suite")
	check("pins are the bulk gated kind",
		kinds["pin"] > 400, kinds)
	var runner := FileAccess.get_file_as_string(
		"res://tests/run_suite.sh")
	check("runner gates all pins from manifest",
		"--all-pins" in runner
		and "pin_manifest.tsv" in runner)
	check("runner cleans xdg dirs no tmp leak",
		'rm -rf "$xdg"' in runner)
	var ci := FileAccess.get_file_as_string(
		"res://.github/workflows/tests.yml")
	check("ci gates all pins same runner",
		"--all-pins" in ci and "|| true" not in ci)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
