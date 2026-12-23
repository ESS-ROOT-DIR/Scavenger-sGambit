extends SceneTree
## Round one hundred thirty-nine (Micheal
## 2026-12-22 18:14 EST): Quests icon, Rival
## prestige lock icon. Rivals button carries a
## lock until prestige (Nightmare Nemesis win);
## tapping it explains the gate, no cards leak.
## Quests stay open from day one, scroll icon.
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
func buttons(hub: Node) -> Array:
	var out: Array = []
	var stack: Array = [hub]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button:
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out
func find_btn(hub: Node, part: String) -> Button:
	for b in buttons(hub):
		if part in b.text:
			return b
	return null
func _init() -> void:
	var hub: Node = load(
		"res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._meta.nightmare_nemesis_wins = 0
	hub._refresh_hub_buttons()
	var rivals_b := find_btn(hub, "Rivals")
	var quests_b := find_btn(hub, "Quests")
	check("rivals painted lock pre prestige",
		rivals_b != null
		and rivals_b.get_node_or_null("LockIcon") != null
		and not ("🔒" in rivals_b.text),
		rivals_b.text if rivals_b else "none")
	check("quests painted lock pre prestige",
		quests_b != null
		and quests_b.get_node_or_null("LockIcon") != null
		and not ("📜" in quests_b.text),
		quests_b.text if quests_b else "none")
	hub._toggle_rivals()
	await process_frame
	var panel: Node = hub.get_node_or_null(
		"RivalsPanel")
	var locked_text := ""
	if panel:
		var stack: Array = [panel]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is Label:
				locked_text += n.text + " "
			for c in n.get_children():
				stack.append(c)
	check("locked rivals explains prestige gate",
		panel != null and panel.visible
		and "Prestige" in locked_text
		and "Nightmare Nemesis" in locked_text,
		locked_text)
	check("no rival cards pre prestige",
		not ("Iris" in locked_text), locked_text)
	# Prestige opens it.
	hub._meta.nightmare_nemesis_wins = 1
	hub._refresh_hub_buttons()
	check("locks unlock at prestige",
		rivals_b != null
		and rivals_b.get_node_or_null("LockIcon") == null
		and quests_b.get_node_or_null("LockIcon") == null,
		rivals_b.text if rivals_b else "none")
	panel.visible = false
	hub._toggle_rivals()
	await process_frame
	var open_text := ""
	if panel:
		var stack2: Array = [panel]
		while not stack2.is_empty():
			var n2: Node = stack2.pop_back()
			if n2 is Label:
				open_text += n2.text + " "
			for c2 in n2.get_children():
				stack2.append(c2)
	check("prestige rivals cards open",
		"Iris" in open_text, open_text.left(200))
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)
