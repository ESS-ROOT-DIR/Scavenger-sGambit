extends SceneTree
## Consumables: elixir heal affixes fold, bandage refuses
## at full HP without spending, legacy meal does not
## clobber tiered food buff.
const Main := preload("res://game/main.gd")
const Meta := preload("res://game/meta.gd")
const FarmRecipes := preload("res://game/farm_recipes.gd")
const Inventory := preload("res://addons/inventory/inventory.gd")
const Health := preload("res://addons/combat/health.gd")
const SkillTree := preload("res://addons/skills/skill_tree.gd")
class FakeBag:
	var counts := {"bandage": 2}
	func remove(id: String, n: int) -> bool:
		if int(counts.get(id, 0)) < n: return false
		counts[id] = int(counts[id]) - n
		return true
	func count(id: String) -> int:
		return int(counts.get(id, 0))
class FakeHealth:
	var health := 100.0
	var max_health := 100.0
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	await process_frame
	# Off-tree main: _ready builds the world, pin only
	# needs the consumable seams.
	var main = Main.new()
	var meta = Meta.new()
	main._meta = meta
	main._panel = PanelContainer.new()
	main._bag = Inventory.new()
	main._bag.add(load("res://data/items/bandage.tres"), 2)
	main._player_health = Health.new()
	main._player_health.max_health = 100.0
	main._player_health.health = 100.0
	main._skill_tree = SkillTree.new()
	main._max_health = 100.0
	# Elixir heal affix folds into heal bonus.
	meta.active_elixir_until = int(
		Time.get_unix_time_from_system()) + 3600
	meta.active_elixir_affixes = [
		FarmRecipes.affix_by_id("of_the_bear")]
	main._apply_elixir_buff()
	check(main.has_method("_consumable_heal_bonus")
		and float(main.call("_consumable_heal_bonus")) > 0.03,
		"elixir heal affix folds")
	# Bandage at full HP: refused, not spent, no GCD.
	main._consumable_ready_at = 0
	main._use_bandage()
	check(main._bag.count("bandage") == 2,
		"bandage full hp not spent")
	check(main._consumable_ready_at == 0,
		"bandage full hp no gcd")
	# Positive control: hurt bandage works.
	main._player_health.health = 50.0
	main._use_bandage()
	check(main._bag.count("bandage") == 1,
		"bandage hurt spends")
	check(main._player_health.health > 50.0,
		"bandage hurt heals")
	# Legacy meal does not clobber tiered food buff.
	meta.active_food = "basic"
	meta.active_food_until = int(
		Time.get_unix_time_from_system()) + 3600
	meta.active_food_affixes = [
		FarmRecipes.affix_by_id("of_ruin")]
	meta.meal_affix = "of_embers +16%"
	main._elixir_damage_bonus = 0.0
	main._recipe_damage_bonus = 0.0
	main._apply_food_buff()
	var food_damage: float = main._meal_damage_bonus
	main._apply_meal()
	check(main._consumable_damage_bonus() >= food_damage + 0.15,
		"legacy meal stacks over food buff")
	print("failures: ", failures)
	quit(1 if failures else 0)
