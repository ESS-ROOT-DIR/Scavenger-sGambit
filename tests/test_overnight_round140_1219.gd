extends SceneTree
## Round one hundred forty (Micheal
## 2026-12-22 18:52 EST): Quests AND Rivals
## both locked until prestige, painted gold
## padlock icon (assets/icons/lock.png, same
## medallion as difficulty buttons), no emoji.
## Gate panels explain, no rows/cards leak.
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
func lock_icon(b: Button) -> TextureRect:
	if b == null:
		return null
	return b.get_node_or_null("LockIcon") as TextureRect
func panel_text(panel: Node) -> String:
	var out := ""
	if panel == null:
		return out
	var stack: Array = [panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label:
			out += n.text + " "
		for c in n.get_children():
			stack.append(c)
	return out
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
	var rl := lock_icon(rivals_b)
	check("rivals painted lock pre prestige",
		rl != null and rl.texture != null
		and rl.texture.resource_path \
			== "res://assets/icons/lock.png"
		and not ("🔒" in rivals_b.text),
		rivals_b.text if rivals_b else "none")
	var ql := lock_icon(quests_b)
	check("quests painted lock pre prestige",
		ql != null and ql.texture != null
		and ql.texture.resource_path \
			== "res://assets/icons/lock.png"
		and not ("📜" in quests_b.text)
		and not ("🔒" in quests_b.text),
		quests_b.text if quests_b else "none")
	hub._toggle_quests()
	await process_frame
	var qpanel: Node = hub.get_node_or_null(
		"QuestsPanel")
	var qtext := panel_text(qpanel)
	check("locked quests explains prestige gate",
		qpanel != null and qpanel.visible
		and "Prestige" in qtext
		and "Nightmare Nemesis" in qtext, qtext)
	check("no quest rows pre prestige",
		not ("Collect" in qtext)
		and not ("Final Gift" in qtext), qtext)
	hub._toggle_rivals()
	await process_frame
	var rpanel: Node = hub.get_node_or_null(
		"RivalsPanel")
	var rtext := panel_text(rpanel)
	check("locked rivals explains, no cards",
		rpanel != null and rpanel.visible
		and "Prestige" in rtext
		and not ("Iris" in rtext), rtext)
	# Prestige opens both, locks come off.
	hub._meta.nightmare_nemesis_wins = 1
	hub._refresh_hub_buttons()
	check("both locks off at prestige",
		lock_icon(rivals_b) == null
		and lock_icon(quests_b) == null)
	qpanel.visible = false
	hub._toggle_quests()
	await process_frame
	var qopen := panel_text(qpanel)
	check("prestige quest rows open",
		"Collect" in qopen, qopen.left(200))
	rpanel.visible = false
	hub._toggle_rivals()
	await process_frame
	var ropen := panel_text(rpanel)
	check("prestige rivals cards open",
		"Iris" in ropen, ropen.left(200))
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)
