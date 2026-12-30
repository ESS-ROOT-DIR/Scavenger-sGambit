extends SceneTree
## Round one hundred five: privacy contact. Micheal
## 2026-12-22 named littlextra.llc@gmail.com for the
## privacy draft. One contact, same address in the
## hosted draft, Play docs, and the title overlay.
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
const CONTACT := "littlextra.llc@gmail.com"
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _has(path: String, needle: String) -> bool:
	return FileAccess.get_file_as_string(path) \
		.find(needle) >= 0

func _init() -> void:
	# Round164: catalog gate carries no game contact;
	# the title surface owns the shipped address.
	var constants: Dictionary = load(
		"res://game/title.gd").get_script_constant_map()
	check("title surface owns privacy contact",
		str(constants.get("PRIVACY_CONTACT", "")) \
			== CONTACT,
		constants.get("PRIVACY_CONTACT", "missing"))
	check("privacy draft names contact",
		_has("res://docs/PRIVACY_POLICY.md",
			"## Contact\n\n" + CONTACT))
	check("privacy draft has no contact placeholder",
		not _has("res://docs/PRIVACY_POLICY.md",
			"[contact email]"))
	check("play store doc names contact",
		_has("res://docs/PLAY_STORE.md", CONTACT))
	check("play listing names contact",
		_has("res://docs/PLAY_LISTING.md", CONTACT)
		and not _has("res://docs/PLAY_LISTING.md",
			"fill in date and contact email"))
	var title = load("res://game/title.gd")
	var compliance: Dictionary = title.COMPLIANCE
	check("title privacy overlay names contact",
		str(compliance.get("Privacy", "")).find(
			"Contact: " + CONTACT) >= 0)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
