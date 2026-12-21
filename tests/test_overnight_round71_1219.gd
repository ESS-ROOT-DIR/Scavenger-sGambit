extends SceneTree
## Round seventy-one (Micheal 2026-12-21 10:23 EST):
## "no! black AND red. moreso, red with black trim,
## for Lilith. think Dracula." Supersedes round 66
## black dress gold trims.
const Creator := preload(
	"res://addons/character_creator/character_creator.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var d: Dictionary = Creator.preset_data("lilith")
	var outfit: Dictionary = d["outfit"]
	var primary := Color.html(str(outfit["primary"]))
	var secondary := Color.html(str(outfit["secondary"]))
	var trim := Color.html(str(outfit["trim"]))
	var emissive := Color.html(str(outfit["emissive"]))
	# Dress reads red first: red channel dominant and
	# clearly visible, not a black dress with red hints.
	check("lilith dress red dominant",
		primary.r > 0.35 and primary.r > primary.g * 2.5
		and primary.r > primary.b * 2.5, outfit)
	# Secondary darker blood red, still red family.
	check("lilith secondary dark red",
		secondary.r > secondary.g * 2.0
		and secondary.r > secondary.b * 2.0
		and secondary.r < primary.r, outfit)
	# Trim is black, not gold.
	check("lilith trim black",
		trim.r < 0.12 and trim.g < 0.12 and trim.b < 0.12,
		outfit)
	# Emissive glow red, no gold anywhere in outfit.
	check("lilith emissive red no gold",
		emissive.r > emissive.g * 2.0
		and emissive.r > emissive.b * 2.0, outfit)
	# Dracula silhouette: cape on, bat wings kept,
	# pale skin and black hair kept.
	check("lilith cape wings pale black hair",
		bool(outfit.get("cape", false))
		and str(d["accessory"].get("signature", "")) == "wings"
		and str(d["hair"]["color"]) == "17120e"
		and str(d["skin"]["tone"]) == "f7dcc0", d)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
