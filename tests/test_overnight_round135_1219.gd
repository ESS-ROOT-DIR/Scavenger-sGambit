extends SceneTree
## Round one hundred thirty-five (Micheal
## 2026-12-22 18:03 EST): relic cap Normal two,
## beat Normal three, Hard four, Endless five.
## Active cap starts at two; Hell and Nightmare
## hold four; the fifth slot is Endless day 21.
## Owned cap stays five per class.
const Meta := preload("res://game/meta.gd")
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
	var meta = Meta.new()
	var caps := []
	for wins in [{}, {"0": 1}, {"1": 1},
			{"2": 1}, {"3": 1}]:
		meta.victories_by_difficulty = wins
		meta.endless_relic_slot = false
		caps.append(meta.relic_cap())
	meta.endless_relic_slot = true
	check("active cap two three four four four",
		caps == [2, 3, 4, 4, 4], caps)
	check("endless fifth slot",
		meta.relic_cap() == 5, meta.relic_cap())
	check("owned cap stays five",
		Meta.OWNED_RELIC_CAP == 5,
		Meta.OWNED_RELIC_CAP)
	# Highest victory wins, never sums or drops.
	meta.endless_relic_slot = false
	meta.victories_by_difficulty = {"0": 3, "1": 1}
	check("beat hard holds four with normal wins",
		meta.relic_cap() == 4, meta.relic_cap())
	meta.victories_by_difficulty = {"0": 3}
	check("beat normal only holds three",
		meta.relic_cap() == 3, meta.relic_cap())
	var docs := FileAccess.get_file_as_string(
		"res://docs/RELICS.md") \
		+ FileAccess.get_file_as_string(
			"res://docs/INDEX_HUMAN.md") \
		+ FileAccess.get_file_as_string(
			"res://README.md")
	check("docs carry new cap law",
		"2 until beat Normal, 3 after Normal" in docs
		and "4 after Hard" in docs
		and "fifth slot unlocks on Endless day 21" in docs
		and not "1 until beat Normal" in docs,
		"stale cap law in docs")
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)
