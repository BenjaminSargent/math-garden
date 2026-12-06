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
	for id in Pictures.ORDER:
		var nm: String = Pictures.NAMES[id]
		add.call(G.line_picture_start(nm))
		add.call(G.line_picture_done(nm))
		add.call(G.line_picture_unlocked(nm))
	for t in [G.SAMPLE_LINE, G.COUNT_TOGETHER, G.SO_WHAT, G.OUT_OF_SEEDS]:
		add.call(t)
	# Biscuit the cat.
	for t in [G.CAT_HELLO, G.CAT_TAP_ME, G.CAT_MY_THINGS, G.CAT_LOCKED, G.CAT_LEVEL_UP, G.CAT_PLAN,
			G.CAT_PICTURE_DONE]:
		add.call(t)
	for list in [G.CAT_MENU, G.CAT_TRY, G.CAT_PLANT, G.CAT_STREAK.values()]:
		for t in list:
			add.call(t)
	for r in Cat.REWARDS:
		add.call(r.name)
		add.call(r.says)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var f := FileAccess.open("res://build/voice_lines.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(lines, "\t"))
	f.close()
	print("voice lines: ", lines.size())
	quit()
