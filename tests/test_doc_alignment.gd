extends SceneTree
## Doc alignment pin. README, INDEX.md, and the historical docs
## must describe the shipped game, not the Dec 14 slice: nine
## classes, 4:30 acts, roster by difficulty, no dev tools, no
## gem packs, SCHEMA marked historical.
## Run: godot --headless --fixed-fps 60 -s tests/test_doc_alignment.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var readme := FileAccess.get_file_as_string("res://README.md")
	check("readme nine classes 4:30 roster",
		"Hyperion" in readme and "4:30" in readme
		and "Normal" in readme and "Nightmare" in readme)
	check("readme no slice classes or dev unlock",
		"Vanguard" not in readme and "Arcanist" not in readme
		and "Ghost Phantom" not in readme
		and "No dev tools ship" in readme)
	var index_md := FileAccess.get_file_as_string("res://INDEX.md")
	check("index md current floor language toolkits",
		"exact measured PASS" in index_md
		and "rival_relic_procs" in index_md
		and "282" not in index_md and "6258fbd" not in index_md)
	var schema := FileAccess.get_file_as_string("res://docs/SCHEMA.md")
	check("schema marked historical newer docs win",
		"Historical contract" in schema and "they win" in schema)
	var arcade := FileAccess.get_file_as_string("res://docs/ARCADE_PC.md")
	var bubble := FileAccess.get_file_as_string(
		"res://docs/BUBBLE_TRAPPERS.md")
	check("cartridge docs shipped not local only",
		"not pushed" not in arcade and "no push" not in bubble
		and "shipped" in arcade.to_lower())
	var economy := FileAccess.get_file_as_string(
		"res://docs/RUN_ECONOMY.md")
	check("run economy no gem packs for sale",
		"No gem packs are sold" in economy
		and "top pack" not in economy)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
