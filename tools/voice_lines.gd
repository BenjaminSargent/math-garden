extends SceneTree
## Lists every line the game can say, for tools/make_voice.py to record.
## Writes build/voice_lines.json: {key: text}. Lines with a recording of their own are
## the common ones; bigger numbers are covered by recording the pieces they split into.
##   Godot --headless --path ~/math-garden --script res://tools/voice_lines.gd

func _initialize() -> void:
	var G = load("res://scripts/game.gd")
	var lines := {}
	var add := func(t: String) -> void: lines[G.voice_key(t)] = t
	var add_pieces := func(t: String) -> void:
		for piece in G.voice_chunks(t):
			lines[G.voice_key(piece)] = piece

	for r in range(1, 13):
		for c in range(1, 13):
			add.call(G.line_mul(r, c))
			add.call(G.line_answer({"op": "mul", "rows": r, "cols": c, "answer": r * c}))
	# Division: the questions in pieces, the answers (with their times-table link) whole.
	for t in range(1, 13):
		for q in range(1, 13):
			add_pieces.call(G.line_div_share(t * q, t))
			add_pieces.call(G.line_div_group(t * q, t))
			add_pieces.call(G.line_div_missing(t, t * q))
			for style in ["share", "missing"]:
				add.call(G.line_answer({"op": "div", "t": t, "q": q, "total": t * q, "answer": q, "style": style}))
	add.call(G.SHARE_TOGETHER)
	# Scenery: the critters' lines, scene names and the new-scenery line.
	add.call(G.CAT_SCENERY_LOCKED)
	for id in Scenery.ORDER:
		add.call(Scenery.scene_name(id))
		add.call(G.line_new_scenery(Scenery.scene_name(id)))
		var sc := Scenery.load_scene(id)
		for pr in sc.get("props", []):
			add.call(pr.say)
	for a in range(1, 101):
		for b in range(1, 101):
			var small := a + b <= 20
			var p := {"op": "add", "a": a, "b": b, "answer": a + b}
			if a + b <= 100:
				(add if small else add_pieces).call(G.line_add(a, b))
				(add if small else add_pieces).call(G.line_answer(p))
			if b < a:
				var q := {"op": "sub", "a": a, "b": b, "answer": a - b}
				(add if a <= 20 else add_pieces).call(G.line_sub(a, b))
				(add if a <= 20 else add_pieces).call(G.line_answer(q))
	for n in range(0, 145):
		add.call(str(n))
	for n in range(1, 101):
		add.call(G.line_start_at(n))
	for n in range(0, 61):
		add.call(G.line_seeds(n))
	for w in G.PRAISE:
		add.call(w)
	for w in G.SIZE_WORDS:
		add.call(w)
	for id in G.NICE_NAMES:
		add.call(G.NICE_NAMES[id])
		add.call(G.line_unlocked_item(G.NICE_NAMES[id]))
	for n in range(1, 13):
		add.call(G.line_locked_table(n))
	for n in G.CHAMP_TABLES:
		add.call(G.line_challenge_start(n))
		add.call(G.line_champion(n))
	for n in range(0, 12):
		add.call(G.line_challenge_close(n))
	add.call(G.CAT_NEW_OUTFIT)
	for c in Cat.CHAMP:
		add.call(c.name)
		add.call(c.says)
	for id in Pictures.ORDER + Pictures.PBN_ORDER + Pictures.PAINT_ORDER:
		var nm: String = Pictures.NAMES[id]
		if Pictures.is_pbn(id):
			add.call(G.line_pbn_start(nm))
		else:
			add.call(G.line_picture_start(nm))
		add.call(G.line_picture_done(nm))
		add.call(G.line_picture_unlocked(nm))
	# Paint by number: "Number 2 is yellow sunflowers!" is said in pieces.
	for id in Pictures.PAINT_ORDER:
		add.call(Pictures.FACTS[id])
	for id in Pictures.PBN_ORDER + Pictures.PAINT_ORDER:
		for n in range(1, Pictures.KEYS[id].size() + 1):
			add_pieces.call(Pictures.line_number(id, n))
			add_pieces.call(Pictures.line_wrong_number(id, n))
	# Story problems are said in pieces too (the words between the numbers).
	for op in G.STORIES:
		for i in G.STORIES[op].size():
			add_pieces.call(G.story_line(op, i, 2, 3))
	# Column steps for big adding and taking away.
	add.call(G.COL_LINE_UP)
	add.call(G.COL_MAKE_TEN)
	for x in range(0, 10):
		for y in range(0, 10):
			add_pieces.call(G.line_col_ones_add(x, y, x + y))
			add_pieces.call(G.line_col_tens_add(false, x, y, x + y))
			add_pieces.call(G.line_col_tens_add(true, x, y, x + y + 1))
			add_pieces.call(G.line_col_borrow(x, y))
			add_pieces.call(G.line_col_ones_sub(x + 10, y, x + 10 - y))
			add_pieces.call(G.line_col_tens_sub(x, y, x - y))
		add_pieces.call(G.line_col_write(x))
		add_pieces.call(G.line_col_write_carry(x))
	for r in range(0, G.PROBLEMS_PER_ROUND + 1):
		add.call(G.line_first_try(r, G.PROBLEMS_PER_ROUND))
	for t in [G.SAMPLE_LINE, G.COUNT_TOGETHER, G.SO_WHAT, G.OUT_OF_SEEDS, G.DIG_DONE,
			G.START_OVER, G.STARTED_OVER]:
		add.call(t)
	# Biscuit the cat.
	for t in [G.CAT_HELLO, G.CAT_TAP_ME, G.CAT_MY_THINGS, G.CAT_LOCKED, G.CAT_LEVEL_UP, G.CAT_PLAN,
			G.CAT_PICTURE_DONE, G.CAT_STORY_LOCKED, G.CAT_SHOW_ME, G.CAT_CHEEKY]:
		add.call(t)
	for list in [G.CAT_MENU, G.CAT_TRY, G.CAT_PLANT, G.CAT_STREAK.values()]:
		for t in list:
			add.call(t)
	for r in Cat.REWARDS:
		add.call(r.name)
		add.call(r.says)
	for tab in Cat.TABS:
		add.call(tab.name)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var f := FileAccess.open("res://build/voice_lines.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(lines, "\t"))
	f.close()
	print("voice lines: ", lines.size())
	quit()
