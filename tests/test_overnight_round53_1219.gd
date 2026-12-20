extends SceneTree
## Round fifty-three (Micheal 10:21): vine gem border
## on choose difficulty/match page, soul shard shop,
## archetype pick. One page at a time, before/after
## eyes, button lengths flex, heights same per type,
## default/last choice popped, layout inside border.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _inside(frame: Rect2, c: Control) -> bool:
	return c != null and frame.encloses(c.get_global_rect())

func _popped(b: Button) -> bool:
	if b == null:
		return false
	var st: StyleBoxFlat = b.get_theme_stylebox("normal")
	return st != null and st.border_color.r > 0.9 \
		and st.bg_color.b > st.bg_color.r \
		and st.shadow_size > 0

func _by_text(root_node: Node, text: String) -> Button:
	for n in root_node.find_children("*", "Button", true, false):
		if (n as Button).text == text:
			return n
	return null

func _run() -> void:
	for view in [Vector2i(1280, 720), Vector2i(2400, 1080)]:
		root.size = view
		var tag := "%dx%d" % [view.x, view.y]
		var frame := Rect2(Vector2(28, 28),
			Vector2(view) - Vector2(56, 56))
		var m = load("res://game/matches.tscn").instantiate()
		root.add_child(m)
		for i in 15:
			await process_frame
		# Page one: choose difficulty / match page.
		var border: Control = m.find_child(
			"MatchesBorder", true, false)
		check(tag + " menu vine gem border present",
			border != null
			and border.mouse_filter
				== Control.MOUSE_FILTER_IGNORE)
		var acts := _by_text(m, "Acts")
		var endless := _by_text(m, "Endless")
		var shop: Button = m.find_child(
			"ShardShopButton", true, false)
		check(tag + " menu buttons inside border",
			_inside(frame, acts) and _inside(frame, endless)
			and _inside(frame, shop),
			[acts.get_global_rect() if acts else "no acts",
				shop.get_global_rect() if shop else "no shop"])
		check(tag + " acts longer popped default",
			acts != null and endless != null
			and acts.size.x > endless.size.x
			and acts.size.y == endless.size.y
			and _popped(acts),
			[acts.size if acts else Vector2.ZERO,
				endless.size if endless else Vector2.ZERO])
		var diffs: Control = m.find_child(
			"DifficultyButtons", true, false)
		var diff_btns: Array = []
		if diffs:
			for c in diffs.get_children():
				if c is Button:
					diff_btns.append(c)
		var diff_h := diff_btns.size() == 4
		for b in diff_btns:
			diff_h = diff_h and b.size.y == diff_btns[0].size.y
		check(tag + " difficulty four same height inside",
			diff_h and _inside(frame, diffs),
			[diff_btns.size(),
				diffs.get_global_rect() if diffs else "none"])
		var selected: Button = null
		for b in diff_btns:
			if _popped(b):
				selected = b
		check(tag + " selected difficulty popped",
			selected != null)
		var back := _by_text(m, "Back")
		check(tag + " menu back inside border",
			_inside(frame, back),
			back.get_global_rect() if back else "none")
		# Page two: soul shard shop.
		m._show_shard_shop()
		for i in 10:
			await process_frame
		border = m.find_child("MatchesBorder", true, false)
		check(tag + " shop border still present",
			border != null)
		var head: Button = null
		var rows: Array = []
		for n in m.find_children("*", "Button", true, false):
			var b := n as Button
			if b.text.begins_with("Soul Shards:"):
				head = b
			elif b.text.begins_with("Unlock "):
				rows.append(b)
		check(tag + " shop head inside border popped",
			_inside(frame, head) and _popped(head),
			head.get_global_rect() if head else "none")
		var row_h := rows.size() >= 7
		for b in rows:
			row_h = row_h and b.size.y == rows[0].size.y
		check(tag + " shop class rows same height",
			row_h, rows.size())
		var scrolls: Array = m.find_children(
			"*", "ScrollContainer", true, false)
		check(tag + " shop scroll inside border",
			scrolls.size() == 1
			and _inside(frame, scrolls[0]),
			scrolls[0].get_global_rect()
				if scrolls.size() else "none")
		back = _by_text(m, "Back")
		check(tag + " shop back inside border shorter",
			_inside(frame, back) and back != null
			and back.size.x < 400,
			back.get_global_rect() if back else "none")
		# Page three: archetype pick.
		m._show_classes(false)
		for i in 10:
			await process_frame
		border = m.find_child("MatchesBorder", true, false)
		check(tag + " classes border still present",
			border != null)
		var grid: GridContainer = null
		for n in m.find_children(
				"*", "GridContainer", true, false):
			grid = n
		var cells: Array = []
		if grid:
			for c in grid.get_children():
				if c is Button:
					cells.append(c)
		var cell_h := cells.size() == 9
		for b in cells:
			cell_h = cell_h and b.size.y == cells[0].size.y \
				and b.size.x == cells[0].size.x
		check(tag + " archetype nine same size inside",
			cell_h and _inside(frame, grid),
			[cells.size(),
				grid.get_global_rect() if grid else "none"])
		var last_popped := false
		for b in cells:
			if _popped(b):
				last_popped = true
		check(tag + " last archetype popped", last_popped)
		var seed := _by_text(m, "Paste seed")
		back = _by_text(m, "Back")
		check(tag + " seed stack inside border",
			_inside(frame, seed) and _inside(frame, back)
			and seed != null and back != null
			and seed.size.y == back.size.y,
			[seed.get_global_rect() if seed else "none",
				back.get_global_rect() if back else "none"])
		m.queue_free()
		await process_frame
	print("round53: %s, failures: %d"
		% ["ok" if failures == 0 else "red", failures])
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run.call_deferred()
