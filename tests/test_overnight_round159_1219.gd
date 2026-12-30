extends SceneTree
## Round one hundred fifty-nine (Micheal
## 2026-12-24): adoption slice six, final
## queued slice. UiScale atomic leaf plus shim
## pair: rule moves to addons/ui_scale leaf,
## addons/ui/ui_scale.gd becomes compatibility
## shim extending it. Exactly one class_name
## UiScale in the consumer, owned by the leaf,
## so the consumer-vs-catalog duplicate dies.
## Settled law beside: factor portrait 1x /
## landscape 2x, layout_factor 720 short side
## clamped 0.55 to 1.6, every call site and
## touch geometry unchanged.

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
	_run.call_deferred()

func _class_owners() -> Array:
	var owners: Array = []
	var stack: Array = ["res://addons"]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for entry in dir.get_directories():
			stack.append(dir_path + "/" + entry)
		for entry in dir.get_files():
			if not entry.ends_with(".gd"):
				continue
			var path := dir_path + "/" + entry
			var text := FileAccess.get_file_as_string(path)
			for line in text.split("\n"):
				if line.begins_with("class_name UiScale"):
					owners.append(path)
	return owners

func _run() -> void:
	var leaf_path := "res://addons/ui_scale/ui_scale.gd"
	var shim_path := "res://addons/ui/ui_scale.gd"
	# --- atomic pair shape ---
	check("leaf addon exists",
		ResourceLoader.exists(leaf_path))
	var owners := _class_owners()
	check("exactly one class_name UiScale",
		owners.size() == 1, owners)
	check("class_name owned by leaf",
		owners.size() == 1
		and owners[0] == leaf_path, owners)
	var leaf: Variant = load(leaf_path) \
		if ResourceLoader.exists(leaf_path) else null
	var shim: Variant = load(shim_path)
	check("shim extends leaf",
		leaf != null and shim != null
		and shim.get_base_script() == leaf,
		[leaf, shim])
	# --- settled factor law ---
	check("factor portrait 1x",
		UiScale.factor(Vector2(720, 1280)) == 1.0)
	check("factor landscape 2x",
		UiScale.factor(Vector2(1280, 720)) == 2.0)
	check("factor square 1x",
		UiScale.factor(Vector2(800, 800)) == 1.0)
	# --- settled layout_factor law ---
	check("layout 720 short side 1x",
		is_equal_approx(
			UiScale.layout_factor(Vector2(1280, 720)),
			1.0))
	check("layout portrait short side",
		is_equal_approx(
			UiScale.layout_factor(Vector2(720, 1280)),
			1.0))
	check("layout clamps low 0.55",
		is_equal_approx(
			UiScale.layout_factor(Vector2(640, 360)),
			0.55))
	check("layout clamps high 1.6",
		is_equal_approx(
			UiScale.layout_factor(Vector2(2560, 1440)),
			1.6))
	check("layout mid value exact",
		is_equal_approx(
			UiScale.layout_factor(Vector2(1920, 1080)),
			1.5))
	# --- catalog params at shipped defaults ---
	var params_ok := false
	var guard_ok := false
	if leaf != null:
		params_ok = is_equal_approx(
			leaf.layout_factor(Vector2(1000, 500),
				500.0, 0.25, 3.0), 1.0)
		# Round164 catalog junk law: junk base
		# reads shipped 720, so 500/720.
		guard_ok = is_equal_approx(
			leaf.layout_factor(Vector2(1000, 500),
				0.0), 500.0 / 720.0)
	check("layout caller params honored", params_ok)
	check("layout junk base guarded", guard_ok)
	# --- shim reads identical to leaf ---
	var shim_ok := false
	if leaf != null and shim != null:
		shim_ok = shim.factor(Vector2(1280, 720)) \
				== leaf.factor(Vector2(1280, 720)) \
			and is_equal_approx(
				shim.layout_factor(Vector2(1920, 1080)),
				leaf.layout_factor(Vector2(1920, 1080)))
	check("shim factor/layout match leaf", shim_ok)
	# --- live geometry call sites unchanged ---
	var cluster: Variant = load(
		"res://game/safe_area_cluster.gd")
	check("safe area scale unchanged",
		cluster != null and is_equal_approx(
			cluster.scale_for(Vector2(1920, 1080)),
			1.5))
	var touch: Variant = load(
		"res://game/touch_layout.gd")
	check("touch layout scale unchanged",
		touch != null and is_equal_approx(
			touch.scale_for(Vector2(640, 360)),
			0.55))
	# --- manifest classifies the leaf ---
	var manifest_text := FileAccess.get_file_as_string(
		"res://docs/COMPLIANCE_MANIFEST.json")
	var manifest: Variant = JSON.parse_string(manifest_text)
	var entry: Dictionary = {}
	if manifest is Dictionary:
		entry = manifest.get("addons", {}).get(
			"ui_scale", {})
	check("manifest ui_scale identical",
		str(entry.get("status", "")) == "identical",
		entry)
	print("round159: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)
