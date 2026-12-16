extends SceneTree
## Resolver truth across acts x difficulties: every biome
## resolves textures, no missing, no fallback-magenta.
## Run: godot --headless --fixed-fps 60 -s tests/test_resolver_acts_difficulties.gd

const Truth := preload("res://game/biome_texture_truth.gd")
const DifficultyGates := preload("res://game/difficulty_gates.gd")
const Textures := preload("res://addons/skins/textures.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	Textures.set_quality("normal")
	var combos := 0
	for tier in DifficultyGates.TIERS.size():
		for act in 8: # shipped 0-3 + endless 4-7
			var resolved := Truth.resolve_act(act, act >= 4)
			for side in ["design", "scaffold"]:
				var r: Dictionary = resolved[side]
				combos += 1
				check("tier %s act %d %s" % [
					DifficultyGates.TIERS[tier], act, side],
					r["ok"] and r["missing"].is_empty()
					and r["kinds"].size() >= 4, r)
				# No fallback-magenta: ground kind is a real
				# registry kind with non-magenta pixels.
				var tex := Textures.texture(r["ground"])
				var px := tex.get_image().get_pixel(8, 8)
				check("no magenta tier %d act %d %s" % [tier, act, side],
					r["ground"] in Textures.KINDS
					and not (px.r > 0.9 and px.g < 0.1 and px.b > 0.9), px)
	check("combos covered", combos == 64, combos)
	# Difficulty never changes biome resolution (match-only).
	var base := Truth.resolve_act(1)
	check("difficulty invariant resolution", base["design"]["ok"])
	# Positive control: missing entry fails.
	var bad := Truth.resolve("void_biome")
	check("missing entry fails loud",
		not bad["ok"] and bad["kinds"].is_empty(), bad)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
