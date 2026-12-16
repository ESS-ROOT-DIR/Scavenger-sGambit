extends SceneTree
## Gambit portal pins, standalone. Numbers pinned against
## gambit.gd itself, never restated.
## Run: godot --headless -s tests/test_gambit_portal.gd

const Gambit := preload("res://game/gambit.gd")
const Portal := preload("res://game/gambit_portal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _state(pile: int) -> Dictionary:
	var s := Gambit.new_state()
	Gambit.earn(s, pile, "act")
	return s

func _init() -> void:
	var ctx := {"act": 1, "acts_total": 4}
	var view := Portal.presentation(_state(80), ctx)
	check("presentation single-sourced from gambit",
		view["extract_gain"] == Gambit.extract_value(_state(80))
		and view["push_pile"] == Gambit.push_value(_state(80))
		and view["push_bonus"] == 20, view)
	var death_copy := _state(81)
	var death := Gambit.death(death_copy)
	check("death loss projection matches gambit.death",
		Portal.presentation(_state(81), ctx)["death_loss"]
			== death["lost"])
	check("breakeven pinned to gambit",
		view["breakeven_survival"]
			== Gambit.push_breakeven_survival())
	check("both options enabled mid-run",
		view["options"][0]["enabled"] and view["options"][1]["enabled"]
		and str(view["options"][1]["label"]).contains("Act 3"))
	# Positive control: extract banks all.
	var s := _state(80)
	var out := Portal.decide(s, "extract", ctx)
	check("extract actually banks all and ends run",
		out["applied"] and out["run_ends"] and out["banked_delta"] == 80
		and s["banked"] == 80 and s["unbanked"] == 0, out)
	# Positive control: push raises stakes.
	s = _state(80)
	out = Portal.decide(s, "push", ctx)
	check("push actually raises the pile at risk",
		out["applied"] and out["advance_act"] and not out["run_ends"]
		and out["unbanked_after"] == 100 and s["unbanked"] == 100
		and s["banked"] == 0, out)
	check("pushed pile death loss grows with interest",
		Portal.presentation(s, {"act": 2, "acts_total": 4})["death_loss"]
			== 50)
	# Final act: push disabled, decide refuses without mutating.
	var final_ctx := {"act": 3, "acts_total": 4}
	var final_view := Portal.presentation(_state(50), final_ctx)
	check("final portal disables push",
		final_view["final"] and not final_view["options"][1]["enabled"])
	s = _state(50)
	out = Portal.decide(s, "push", final_ctx)
	check("disabled push refused, state untouched",
		not out["applied"] and s["unbanked"] == 50 and s["pushes"] == 0)
	out = Portal.decide(s, "extract", final_ctx)
	check("final extract banks the win",
		out["applied"] and out["banked_delta"] == 50)
	# Empty pile and junk choices.
	s = _state(0)
	view = Portal.presentation(s, ctx)
	check("empty pile honest zero bonus",
		view["push_bonus"] == 0 and view["death_loss"] == 0)
	out = Portal.decide(s, "push", ctx)
	check("empty push still advances",
		out["applied"] and out["advance_act"]
		and out["unbanked_after"] == 0)
	s = _state(10)
	out = Portal.decide(s, "dance", ctx)
	check("unknown choice changes nothing",
		not out["applied"] and s["unbanked"] == 10)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
