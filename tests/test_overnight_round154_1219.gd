extends SceneTree
## Round one hundred fifty-four (Micheal 2026-12-24):
## adoption slice one, paper only. Compliance re-audit
## against the current 109-addon Godot Spike catalog:
## manifest refreshed in docs, waiver reasons for the
## actual game-only addons, diverged debt ratcheted at
## the measured count, gate wired with positive controls.
## No code refinements adopted in this slice.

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

func sh(args: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute("python3", args, out, true)
	return {"code": code, "out": "".join(out)}

func _init() -> void:
	var manifest_text := FileAccess.get_file_as_string(
		"res://docs/COMPLIANCE_MANIFEST.json")
	check("compliance manifest in docs",
		manifest_text.length() > 0)
	var parsed: Variant = JSON.parse_string(manifest_text)
	var addons: Dictionary = {}
	if parsed is Dictionary:
		addons = (parsed as Dictionary).get("addons", {})
	check("manifest classifies 73 consumer addons",
		addons.size() == 73, addons.size())
	var counts := {}
	var waivers_ok := true
	for name in addons:
		var entry: Dictionary = addons[name]
		var status := str(entry.get("status", ""))
		counts[status] = int(counts.get(status, 0)) + 1
		if status == "game-only" \
				and str(entry.get("reason", "")).strip_edges() == "":
			waivers_ok = false
	check("game-only waivers 11 with reasons",
		int(counts.get("game-only", 0)) == 11 and waivers_ok,
		counts)
	check("diverged-debt 61 none auto-approved",
		int(counts.get("diverged-debt", 0)) == 61
		and int(counts.get("diverged-approved", 0)) == 0,
		counts)
	check("identical shop_assist only",
		int(counts.get("identical", 0)) == 1
		and str((addons.get("shop_assist", {}) as Dictionary)
			.get("status", "")) == "identical", counts)
	var ratchet := FileAccess.get_file_as_string(
		"res://tests/compliance_debt.txt")
	check("debt ratchet at measured 61",
		"\n61\n" in "\n" + ratchet, ratchet)
	var gate := ProjectSettings.globalize_path(
		"res://tests/compliance_gate.py")
	var r := sh([gate])
	check("gate self-check green at threshold",
		r["code"] == 0
		and "diverged-debt 61, threshold 61" in str(r["out"]),
		r["out"])
	r = sh([gate, "--self-test"])
	check("gate controls fail above pass at threshold",
		r["code"] == 0
		and "debt-over-threshold: want RED got RED" in str(r["out"])
		and "debt-at-threshold: want green got green"
			in str(r["out"])
		and "unwaivered-game-only: want RED got RED"
			in str(r["out"])
		and "duplicate-class: want RED got RED" in str(r["out"]),
		r["out"])
	var runner := FileAccess.get_file_as_string(
		"res://tests/run_suite.sh")
	check("runner wires compliance gate",
		"--compliance" in runner
		and "compliance_gate.py" in runner)
	print("round154: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
