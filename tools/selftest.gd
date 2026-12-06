extends Node
## Self-test: checks the problem maker, then visits every screen and saves screenshots
## to build/shots/. Run (not headless, so screenshots work):
##   Godot --path ~/math-garden -- --selftest

var main: Control
var shots := "res://build/shots/"
var fails := 0


func _ready() -> void:
	Game.test_mode = true
	main = get_parent()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	_check_problems()
	await _tour()
	print("SELFTEST ", "PASSED" if fails == 0 else "FAILED (%d)" % fails)
	get_tree().quit(1 if fails else 0)


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		push_error("FAIL: " + msg)


func _check_problems() -> void:
	for settings in [{"tables": [2, 10], "max_factor": 5, "add_max": 20},
			{"tables": [2, 3, 4, 5, 6, 7, 8, 9, 10], "max_factor": 10, "add_max": 100}]:
		for k in settings:
			Game.data.settings[k] = settings[k]
		for mode in ["mul", "add", "sub", "mix", "table:3"]:
			for i in 300:
				var round := Game.make_round(mode)
				_expect(round.size() == Game.PROBLEMS_PER_ROUND, "round size")
				for p in round:
					var ans: int = p.answer
					match p.op:
						"mul": _expect(ans == p.rows * p.cols, "mul answer %s" % p.key)
						"add": _expect(ans == p.a + p.b and ans <= int(settings.add_max), "add %s" % p.key)
						"sub": _expect(ans == p.a - p.b and ans >= 1, "sub %s" % p.key)
					_expect(p.choices.size() == 4, "4 choices %s" % p.key)
					_expect(p.choices.has(ans), "answer in choices %s" % p.key)
					var uniq := {}
					for c in p.choices:
						uniq[c] = true
						_expect(c >= 0, "no negative choice %s" % p.key)
					_expect(uniq.size() == 4, "unique choices %s %s" % [p.key, p.choices])
					if mode == "table:3" and p.op == "mul":
						_expect(p.key.begins_with("mul:3:"), "table filter %s" % p.key)
	print("problem checks done")


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(shots + name + ".png"))
	print("saved ", name)


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _tour() -> void:
	Game.data = Game.default_data()
	Game.test_mode = true
	Game.data.unlocked = Game.STARTER_ITEMS + Game.UNLOCK_ORDER
	Game.data.seeds = 12
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var all: Array = Game.data.unlocked
	for i in 34:
		var id: String = all[i % all.size()]
		Game.data.items.append({"id": id, "x": rng.randf_range(0.03, 0.97), "y": rng.randf_range(0.05, 0.98),
			"c": Game.PETAL_COLORS[rng.randi_range(0, 11)].to_html(false),
			"m": Game.CENTER_COLORS[rng.randi_range(0, 4)].to_html(false)})
	main.show_garden()
	await _wait(1.0)
	await _shot("1_garden")
	main.current._select_tool("decor")
	await _wait(0.4)
	await _shot("2_garden_things")

	main.show_menu()
	await _wait(0.6)
	await _shot("3_menu")

	for spec in [["mul:3:4", "4_mul"], ["add:7:5", "5_add"], ["sub:12:5", "6_sub"], ["mul:10:5", "7_mul_big"]]:
		main.show_practice("mix")
		var ps: Control = main.current
		ps.problems[0] = Game.problem_from_key(spec[0])
		ps._show_current()
		await _wait(ps._visual.intro_length() + 0.3)
		await _shot(spec[1])
		ps._visual.start_count()
		await _wait(6.0)
		await _shot(spec[1] + "_counted")

	# Play a whole round: one wrong answer, then all correct.
	Game.data.unlocked = Game.STARTER_ITEMS.duplicate()
	main.show_practice("mix")
	var ps: Control = main.current
	await _wait(0.5)
	var seeds_before := int(Game.data.seeds)
	for i in Game.PROBLEMS_PER_ROUND:
		var p: Dictionary = ps.problems[ps.index]
		if i == 0:
			for b in ps._answers.get_children():
				if int(b.text) != p.answer:
					b.emit_signal("pressed")
					break
			await _wait(0.3)
		for b in ps._answers.get_children():
			if int(b.text) == p.answer:
				b.emit_signal("pressed")
				break
		await _wait(2.6)
	await _wait(1.0)
	_expect(int(Game.data.rounds) == 1, "round counted")
	_expect(int(Game.data.seeds) == seeds_before + Game.PROBLEMS_PER_ROUND + Game.ROUND_BONUS_SEEDS,
		"seeds earned")
	_expect(Game.data.missed.size() == 1, "missed problem remembered")
	_expect(Game.data.unlocked.has("sunflower"), "sunflower unlocked")
	await _wait(1.0)
	await _shot("8_round_done")

	main.show_settings()
	await _wait(0.5)
	await _shot("9_settings")
