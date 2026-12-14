extends RefCounted
## Utility Brain, miniature port of the Hero3D architecture:
## candidate actions scored every think tick, phase bias from
## RunConfig, dwell so decisions do not flicker, gearing gate so
## bare fists do not start fights, retaliation unless low health,
## retreat and heal when hurt. Pure scoring: state in, decision
## and scorecard out, so tests can prove the biases actually bite.

const DWELL_MARGIN := 15.0

static func decide(state: Dictionary, current_action: String) -> Dictionary:
	var scores := score(state)
	var best := ""
	var best_score := -1e9
	for action in scores:
		if float(scores[action]) > best_score:
			best_score = float(scores[action])
			best = action
	# Dwell: keep the current action unless beaten by the margin,
	# so a rival commits to a tree instead of jittering between two.
	if best not in ["craft", "heal", "flee"] and current_action in scores and best != current_action \
			and float(scores[current_action]) >= best_score - DWELL_MARGIN:
		best = current_action
	return {"action": best, "scores": scores}

static func score(state: Dictionary) -> Dictionary:
	var phase: String = state.get("phase", "day")
	var hp_frac: float = state.get("hp_frac", 1.0)
	var weapon_damage: float = state.get("weapon_damage", 3.0)
	var dist_player: float = state.get("dist_player", 999.0)
	var dist_node: float = state.get("dist_node", 999.0)
	var can_craft: bool = state.get("can_craft", false)
	var has_bandage: bool = state.get("has_bandage", false)
	var recently_hurt: bool = state.get("recently_hurt", false)
	var farm_bias := RunConfig.mult(phase, "farm")
	var craft_bias := RunConfig.mult(phase, "craft")
	var fight_bias := RunConfig.mult(phase, "fight")
	var scores := {}
	# Farm: phase-biased, nearer node wins, missing gear adds hunger.
	scores["farm"] = 50.0 * farm_bias - minf(dist_node, 60.0) * 0.4 \
		+ (35.0 if weapon_damage <= 3.0 else 0.0)
	# Craft: whenever affordable, stronger by day.
	scores["craft"] = (85.0 * craft_bias) if can_craft else -100.0
	# Fight: phase-biased, weapon-scaled, distance-penalized.
	var fight := 30.0 * fight_bias + weapon_damage * 4.0 - minf(dist_player, 60.0) * 0.5
	# Gearing gate: fists do not initiate past point blank.
	if weapon_damage <= 3.0 and dist_player > 3.0:
		fight -= 120.0
	# Retaliation: being hit flips the decision, unless nearly dead.
	if recently_hurt and hp_frac > 0.25:
		fight += 300.0
	scores["fight"] = fight
	# Heal and flee own the low-health region.
	scores["heal"] = 220.0 if (has_bandage and hp_frac < 0.55) else -100.0
	scores["flee"] = 260.0 * (1.0 - hp_frac) if hp_frac < 0.3 else -50.0
	return scores
