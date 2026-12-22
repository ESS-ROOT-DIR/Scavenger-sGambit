extends SceneTree
## Round 128: Claude relic-anim patch on b0d8aa8.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func src(path: String) -> String:
	return FileAccess.get_file_as_string(path)
func _init() -> void:
	var autos := src("res://addons/player_autos_toolkit/player_autos_toolkit.gd")
	var rival := src("res://addons/rival_relic_procs/rival_relic_procs.gd")
	var react := src("res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
	var main := src("res://game/main.gd")
	check("player vortex tweens pull", "pull_tween.tween_property(foe, \"global_position\", pull, 0.35)" in autos)
	check("rival vortex tweens pull", "pull_tween.tween_property(foe, \"global_position\"," in rival)
	check("player chain arc hook", "_call(hooks, \"arc\"" in react)
	check("rival chain arc hook", "_arc(hooks, from_body.global_position" in rival)
	check("player crit ring", "_call(hooks, \"ring\", [body.global_position" in react)
	check("rival crit ring", "_ring(hooks, body.global_position" in rival)
	check("player mend burst", "_burst(hooks, player.global_position + Vector3(0, 1.2, 0), Color(0.4, 1.0, 0.55)" in autos)
	check("rival mend burst", "Color(0.4, 1.0, 0.55), 14, 3.0)" in rival)
	check("main arc hooks wired", main.count("\"arc\": Callable(self, \"_beam_cylinder\")") == 2)
	check("vengeful tres gone", not FileAccess.file_exists("res://data/relics/vengeful_spirits.tres"))
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
