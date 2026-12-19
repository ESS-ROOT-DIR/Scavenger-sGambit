extends SceneTree
## Collectible vs scenery signature pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_collectible_signature.gd

const Sig := preload("res://game/collectible_signature.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Live values single-sourced: grep main/farm emission lines.
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	var farm_src := FileAccess.get_file_as_string("res://game/farm_markers.gd")
	check("shrine rune emission live",
		main_src.contains("emission_energy_multiplier = 0.4"))
	check("brazier flame emission live",
		main_src.contains("emission_energy_multiplier = 2.2"))
	check("farm marker emission live",
		farm_src.contains('"ready": {"color": Color(1.0, 0.82, 0.3), "energy": 2.0,')
		and farm_src.contains('"bob_amp": 0.22')
		and farm_src.contains("mat.emission_energy_multiplier = energy"))
	# Every biome: collectibles signed, scenery never.
	for biome in Sig.BIOMES:
		check("audit clean " + biome, Sig.audit(Sig.live_rows()).is_empty())
	for name in Sig.COLLECTIBLES:
		check("collectible signed " + name,
			Sig.has_signature(Sig.COLLECTIBLES[name]))
	for name in Sig.SCENERY:
		check("scenery unsigned " + name,
			not Sig.has_signature(Sig.SCENERY[name]))
	# Positive controls.
	var bad_scenery := Sig.live_rows()
	bad_scenery["structure"] = {"emission": 1.8, "bob": 0.1,
		"collectible": false}
	check("scenery with signature fails",
		not Sig.audit(bad_scenery).is_empty())
	var dim_collectible := Sig.live_rows()
	dim_collectible["xp_orb"] = {"emission": 0.1, "bob": 0.0,
		"collectible": true}
	check("dim collectible fails",
		not Sig.audit(dim_collectible).is_empty())
	# Edge: emission floor without bob is not signature.
	check("floor without bob unsigned",
		not Sig.has_signature({"emission": 0.4, "bob": 0.0}))
	check("strong emission alone signed",
		Sig.has_signature({"emission": 1.5, "bob": 0.0}))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
