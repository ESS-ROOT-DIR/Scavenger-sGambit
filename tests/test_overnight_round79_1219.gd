extends SceneTree
## Round seventy-nine (Micheal 2026-12-21 12:43 EST):
## "vesta, white skin nice, but needs green and gold
## trim." White skin/dress kept, green secondary,
## gold trim. Supersedes green/brown and cream/orange.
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
	var d: Dictionary = Creator.preset_data("vesta")
	var outfit: Dictionary = d["outfit"]
	var skin := Color.html(str(d["skin"]["tone"]))
	var primary := Color.html(str(outfit["primary"]))
	var secondary := Color.html(str(outfit["secondary"]))
	var trim := Color.html(str(outfit["trim"]))
	# White skin kept: pale, warm, near white.
	check("vesta white skin kept",
		skin.r > 0.9 and skin.g > 0.8 and skin.b > 0.7, d["skin"])
	# Dress reads white first, not cream/orange.
	check("vesta dress white",
		primary.r > 0.92 and primary.g > 0.92
		and primary.b > 0.88, outfit)
	# Green carries the secondary/trim family.
	check("vesta green secondary",
		secondary.g > secondary.r * 1.5
		and secondary.g > secondary.b * 1.3
		and secondary.g > 0.3, outfit)
	# Gold trim: red and green high, blue low.
	check("vesta gold trim",
		trim.r > 0.8 and trim.g > 0.55 and trim.g < trim.r
		and trim.b < 0.45, outfit)
	# Silhouette kept: dress, skirt, circlet, flame.
	check("vesta silhouette kept",
		str(outfit["top"]) == "dress"
		and str(outfit["bottom"]) == "skirt"
		and str(outfit["hat"]) == "circlet"
		and str(d["accessory"].get("signature", "")) == "flame", d)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
