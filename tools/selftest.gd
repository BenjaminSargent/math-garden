extends Node
## Self-test: checks the problem maker, then visits every screen and saves screenshots
## to build/shots/. Run (not headless, so screenshots work):
##   zsh tools/selftest.sh                                        all parts at once (fastest)
##   Godot --path ~/math-garden -- --selftest                     all parts, one after another
##   Godot --path ~/math-garden -- --selftest --part=paint        one part
## Each part starts from a fresh save, so none depends on another.

const PARTS := ["checks", "pictures", "scenery", "problems", "division", "columns", "round", "garden", "paint"]

var main: Control
var shots := "res://build/shots/"
var fails := 0


func _ready() -> void:
	Game.test_mode = true
	main = get_parent()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			only = a.trim_prefix("--part=")
	_expect(only == "" or only in PARTS, "no such part: " + only)
	for part: String in PARTS:
		if only != "" and part != only:
			continue
		_fresh()
		match part:
			"checks": _check_problems()
			"pictures": await _tour_pictures()
			"scenery": await _scenery_tour()
			"problems": await _tour_problems()
			"division": await _tour_division()
			"columns": await _tour_columns()
			"round": await _tour_round()
			"garden": await _tour_garden()
			"paint": await _paint_by_number()
	print("SELFTEST ", "PASSED" if fails == 0 else "FAILED (%d)" % fails)
	get_tree().quit(1 if fails else 0)


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		push_error("FAIL: " + msg)


func _check_problems() -> void:
	for settings in [{"tables": [2, 10], "max_factor": 5, "add_max": 20},
			{"tables": [2, 3, 4, 5, 6, 7, 8, 9, 10], "max_factor": 10, "add_max": 100},
			{"tables": [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], "max_factor": 12, "add_max": 100}]:
		for k in settings:
			Game.data.settings[k] = settings[k]
		for mode in ["mul", "add", "sub", "div", "mix", "table:3"]:
			for i in 300:
				var round := Game.make_round(mode)
				_expect(round.size() == Game.PROBLEMS_PER_ROUND, "round size")
				for p in round:
					var ans: int = p.answer
					match p.op:
						"mul": _expect(ans == p.rows * p.cols, "mul answer %s" % p.key)
						"add": _expect(ans == p.a + p.b and ans <= int(settings.add_max), "add %s" % p.key)
						"sub": _expect(ans == p.a - p.b and ans >= 1, "sub %s" % p.key)
						"div": _expect(ans == p.q and int(p.total) == p.t * p.q and Game.div_tables().has(int(p.t))
							and ans <= int(Game.data.settings.div_max), "div %s" % p.key)
					_expect(p.choices.size() == 4, "4 choices %s" % p.key)
					_expect(p.choices.has(ans), "answer in choices %s" % p.key)
					var uniq := {}
					for c in p.choices:
						uniq[c] = true
						_expect(c >= (1 if p.op == "div" else 0), "no negative choice %s" % p.key)
					_expect(uniq.size() == 4, "unique choices %s %s" % [p.key, p.choices])
					if mode == "table:3" and p.op == "mul":
						_expect(p.key.begins_with("mul:3:"), "table filter %s" % p.key)
	print("problem checks done")
	_check_adaptive()


func _check_adaptive() -> void:
	Game.data = Game.default_data()
	Game.apply_levels()
	_expect(Game.data.settings.tables == [2, 10] and int(Game.data.settings.max_factor) == 5, "start level")
	var p := Game.problem_from_key("mul:2:3")
	for i in 9:
		Game.record(p, true)
	_expect(int(Game.data.adapt.mul.level) == 0, "no step before 10 answers")
	Game.record(p, true)
	_expect(int(Game.data.adapt.mul.level) == 1 and Game.data.settings.tables.has(5), "steps up at 10/10")
	# 8 of 10 right (80%) holds steady; then more misses step down.
	for i in 10:
		Game.record(p, i % 5 != 0)
	_expect(int(Game.data.adapt.mul.level) == 1, "80% holds")
	for i in 4:
		Game.record(p, false)
	_expect(int(Game.data.adapt.mul.level) == 0 and not Game.data.settings.tables.has(5), "steps down under 80%")
	# Skills move on their own: adding up a notch leaves taking away alone.
	var a := Game.problem_from_key("add:3:4")
	for i in 10:
		Game.record(a, true)
	_expect(int(Game.data.settings.add_max) == 30 and int(Game.data.settings.sub_max) == 20, "add steps alone")
	# With auto off nothing moves.
	Game.data.settings.auto_level = false
	for i in 12:
		Game.record(a, true)
	_expect(int(Game.data.settings.add_max) == 30, "auto off holds")
	print("adaptive checks done")
	# Biscuit's levels and rewards.
	_expect(Cat.level_for(0) == 1 and Cat.level_for(12) == 2 and Cat.level_for(29) == 2, "cat levels")
	_expect(Cat.level_for(Cat.LEVEL_AT[-1]) == Cat.LEVEL_AT.size() and Cat.next_level_at(Cat.LEVEL_AT.size()) == -1, "top level")
	_expect(Cat.REWARDS.size() == Cat.LEVEL_AT.size() - 1, "one reward per level")
	var ids := {}
	var slots := {}
	for tab: Dictionary in Cat.TABS:
		slots[tab.slot] = 0
	for r: Dictionary in Cat.REWARDS:
		_expect(not ids.has(r.id), "reward ids differ: " + r.id)
		ids[r.id] = true
		var slot: String = r.get("slot", "tool")
		_expect(slots.has(slot), "reward has a tab: " + r.id)
		slots[slot] = int(slots.get(slot, 0)) + 1
		if r.kind == "wear":
			var art: String = r.get("art", r.id)
			_expect(not Art.info(art).is_empty() and Art.tex(art) != null, "reward art: " + r.id)
	for k: String in slots:
		_expect(int(slots[k]) <= 10, "tab fits: " + k)
	Game.data = Game.default_data()
	Game.data.solved = 30
	var got := Game.cat_new_rewards()
	_expect(got.size() == 2 and got[0].id == "hat" and got[1].id == "seedbag", "rewards at level 3")
	_expect(Game.cat_wear().get("head", "") == "hat", "new hat goes on")
	_expect(Game.cat_new_rewards().is_empty(), "rewards only celebrated once")
	Game.cat_toggle_wear("hat")
	_expect(not Game.cat_wear().has("head"), "hat comes off")
	Game.cat_toggle_wear("crown")
	_expect(not Game.cat_wear().has("head"), "can't wear a locked crown")
	_expect(Game.sizes().size() == 3, "no giant flowers yet")
	Game.data.solved = 170
	_expect(Game.sizes().size() == 4, "wheelbarrow adds giant flowers")
	# The second batch of things waits ahead of a save from before, wherever it is, and
	# everything it had stays. level is what the old version counted at that many problems.
	for old: Array in [[40, 3], [100, 5], [165, 7], [390, 11], [600, 18], [1194, 37], [1200, 38], [2500, 38]]:
		var had_n: int = old[1] - 1
		Game.data = Game.default_data()
		Game.data.solved = old[0]
		Game.data.cat.level = old[1]
		Game.data.cat.erase("given")
		Game.data.cat.erase("at")
		Game._list_given()
		Game._plan_new_things()
		var before: Array = Game.data.cat.given.duplicate()
		_expect(before.size() == had_n and before.all(func(id: String) -> bool: return Game.cat_has(id)),
			"nothing gets locked at %d" % old[0])
		_expect(Game.cat_new_rewards().is_empty(), "nothing new for free at %d" % old[0])
		var ahead: Array = Cat.REWARDS.filter(func(r: Dictionary) -> bool: return not Game.cat_has(r.id))
		_expect(ahead.size() == Cat.REWARDS.size() - had_n, "all the new things to unlock at %d" % old[0])
		var lv := Cat.levels()
		for k in lv.size() - 1:
			_expect(lv[k] < lv[k + 1], "levels go up at %d" % old[0])
		if old[0] >= 100:
			_expect(Cat.levels()[Cat.reward_level("santa") - 1] <= int(old[0]) + 7, "the Santa hat is a round away at %d" % old[0])
		# Saving and loading keeps the plan; then every one is given out, one level at a time.
		Game.data = JSON.parse_string(JSON.stringify(Game.data))
		Game._plan_new_things()
		var gifts := 0
		while Game.cat_level() < lv.size():
			Game.data.solved = lv[Game.cat_level()]
			var some := Game.cat_new_rewards()
			_expect(some.size() == 1, "one reward per level")
			gifts += some.size()
		_expect(gifts == ahead.size(), "every one is given at %d" % old[0])
	# A save that already played the version that opened them: what was celebrated or is
	# worn stays, the rest goes ahead.
	Game.data = Game.default_data()
	Game.data.solved = 600
	Game.cat_new_rewards()
	for i in 6:
		Game.cat_new_rewards()
	Game.data.cat.given.erase("skates")
	Game.data.cat.given.erase("hat_wizard")
	Game.data.cat.given.erase("lei")
	Game.data.cat.wear = {"feet": "skates"}
	Game.data.cat.erase("at")
	Game._plan_new_things()
	_expect(Game.cat_has("santa") and Game.cat_has("skates"), "given or worn things stay")
	_expect(not Game.cat_has("hat_wizard") and not Game.cat_has("lei"), "the rest waits ahead")
	_expect(not Game.cat_new_rewards().any(func(r: Dictionary) -> bool: return r.id in ["hat_wizard", "lei", "skates"]),
		"not given early")
	Game.data = Game.default_data()
	var first: Array = Cat.REWARDS.filter(func(r: Dictionary) -> bool: return not r.has("added"))
	Game.cat_level()
	for k in first.size():
		var was: int = [12, 30, 54, 84, 120, 162, 210, 264, 324, 390][k] if k < 10 else 420 + (k - 10) * 30
		_expect(Cat.levels()[Cat.reward_level(first[k].id) - 1] == was, "still earned at %d: %s" % [was, first[k].id])
	print("cat checks done")
	_check_champions()


## Fluency, the times-table Challenge and champion outfits.
func _check_champions() -> void:
	# A slow but right story answer leaves fast streaks alone; a miss or a slow plain one resets.
	Game.data = Game.default_data()
	var fact := Game.problem_from_key("mul:10:7")
	var tale := Game.problem_from_key("mul:10:7")
	tale.story = "x"
	Game.record(fact, true, [], 3.0)
	Game.record(tale, true, [], 15.0)
	Game.record(fact, true, [], 3.0)
	_expect(Game.fact_fluent(10, 7), "a slow story doesn't undo a fast fact")
	Game.data.stats["mul:10:7"].fast = 0
	Game._rebuild_fluency()
	# The limit is 8 seconds, and answers saved under the old 6-second limit get counted.
	var saved_log: Array = Game.data.log
	Game.data.log = [{"k": "mul:9:8", "ok": true, "s": 7.4}, {"k": "mul:9:8", "ok": true, "s": 7.9},
		{"k": "mul:9:9", "ok": true, "s": 8.4}, {"k": "mul:9:9", "ok": true, "s": 8.4}]
	Game._rebuild_fluency()
	_expect(Game.fact_fluent(9, 8) and not Game.fact_fluent(9, 9), "saved answers count up to 8 seconds")
	Game.data.stats.erase("mul:9:8")
	Game.data.stats.erase("mul:9:9")
	Game.data.log = saved_log
	# Eleven quick facts: the report names the last one, and the table's rounds ask it.
	for f in range(1, 12):
		Game.data.stats["mul:4:%d" % f] = {"right": 4, "wrong": 0, "streak": 4, "fast": 2}
	_expect(load("res://scripts/report_screen.gd").slow_facts(4) == [12], "report names the fact that's left")
	_expect(not Game.challenge_ready(4), "eleven of twelve isn't ready")
	var asked := 0
	for i in 60:
		if Game.make_round("table:4").any(func(q: Dictionary) -> bool: return q.key == "mul:4:12"):
			asked += 1
	_expect(asked >= 45, "a table's rounds ask what's left (%d of 60)" % asked)
	Game.data.stats["mul:4:12"] = {"right": 2, "wrong": 0, "streak": 2, "fast": 2}
	_expect(Game.challenge_ready(4), "all twelve quick opens the Challenge")
	_expect(Game.fact_fluent(10, 7), "progress lost to stories comes back from the log")
	_expect(Game.seeds_due(fact, true) == 1 and Game.seeds_due(Game.problem_from_key("mul:7:10"), true) == 1,
		"mastered: 1 seed, both ways round")
	Game.record(fact, false, [60], 12.0)
	_expect(Game.seeds_due(fact, true) == 1, "missing a mastered one on purpose doesn't pay")
	var hard := Game.problem_from_key("mul:7:8")
	_expect(Game.seeds_due(hard, true) == 7 and Game.seeds_due(hard, false) == 5, "new: bonus for a first try")
	Game.record(hard, true, [], 9.0)
	_expect(Game.seeds_due(hard, true) == 5, "right before but not mastered: usual seeds")
	Game.record(hard, false, [54], 9.0)
	_expect(Game.seeds_due(hard, true) == 5, "missing it later brings no new bonus")
	Game.record(fact, true, [], 12.0)
	_expect(not Game.fact_fluent(10, 7), "a slow plain answer starts the fact again")
	Game.data = Game.default_data()
	Game.data = Game.default_data()
	_expect(Game.table_stars(7) == 0 and not Game.challenge_ready(7), "no stars to start")
	for f in range(1, 13):
		for k in 2:
			Game.record(Game.problem_from_key("mul:7:%d" % f), true, [], 3.0)
	_expect(Game.table_fluent(7) == 12 and Game.table_stars(7) == 3, "all 12 fluent: 3 stars")
	_expect(Game.challenge_ready(7), "challenge opens at 3 stars")
	_expect(Game.fact_fluent(3, 7) and not Game.fact_fluent(3, 8), "3 x 7 and 7 x 3 are one fact")
	Game.record(Game.problem_from_key("mul:7:5"), true, [], 9.0)
	_expect(not Game.fact_fluent(7, 5) and Game.table_stars(7) == 2, "a slow answer isn't fluent")
	Game.record(Game.problem_from_key("mul:7:5"), false, [30], 2.0)
	Game.record(Game.problem_from_key("mul:7:5"), true, [], 2.0)
	_expect(not Game.fact_fluent(7, 5), "needs two in a row again")
	Game.record(Game.problem_from_key("mul:7:5"), true, [], 2.0)
	_expect(Game.challenge_ready(7), "fluent again")
	var round := Game.make_round("champ:7")
	var keys := {}
	for p in round:
		keys[p.key] = true
		_expect(p.key.begins_with("mul:7:") and int(p.answer) == 7 * int(p.key.split(":")[2]), "challenge fact %s" % p.key)
		_expect(p.choices.size() == 4 and p.choices.has(p.answer) and not p.has("story"), "challenge choices %s" % p.key)
	_expect(round.size() == 12 and keys.size() == 12, "challenge: all 12 facts once")
	for i in 50:
		for p in Game.make_round("table:7"):
			_expect(int(p.key.split(":")[2]) <= 12, "table practice to 12")
	_expect(not Game.cat_has("champ_7"), "outfit locked before winning")
	Game.make_champion(7)
	_expect(Game.is_champion(7) and not Game.challenge_ready(7) and Game.cat_has("champ_7"), "champion")
	Game.data.solved = 30
	Game.cat_new_rewards()
	_expect(Game.cat_wear().get("head", "") == "hat", "hat on")
	Game.cat_put_on("champ_7")
	_expect(Game.cat_wear().get("outfit", "") == "champ_7" and Game.cat_wear().get("head", "") == "hat",
		"a cape goes with a hat")
	Game.make_champion(10)
	Game.cat_toggle_wear("champ_10")
	_expect(Game.cat_wear().get("outfit", "") == "champ_10" and not Game.cat_wear().has("head"), "crown replaces hat")
	Game.cat_toggle_wear("hat")
	_expect(not Game.cat_wear().has("outfit") and Game.cat_wear().get("head", "") == "hat", "hat replaces crown")
	# Older saves: fast streaks come back from the answer log.
	var log: Array = Game.data.log.duplicate(true)
	Game.data = Game.default_data()
	Game.data.log = log
	Game._rebuild_fluency()
	_expect(Game.table_stars(7) == 3, "fluency rebuilt from the log")
	_expect(Cat.CHAMP.size() == Game.CHAMP_TABLES.size(), "an outfit for every table")
	for c: Dictionary in Cat.CHAMP:
		_expect(Game.CHAMP_TABLES.has(int(c.table)), "outfit table %d" % c.table)
		for piece: Dictionary in c.pieces:
			_expect(Cat.PLACE_SLOT.has(piece.place), "piece place " + str(piece.place))
			_expect(not Art.info(piece.art).is_empty() and Art.tex(piece.art) != null, "outfit art " + str(piece.art))
	print("champion checks done")
	_check_division()


## Division opens with 2, 5 and 10, then each table with 2 stars; three styles of question.
func _check_division() -> void:
	Game.data = Game.default_data()
	Game.apply_levels()
	_expect(Game.div_tables() == [2, 10, 5], "division starts with 2, 5 and 10: %s" % [Game.div_tables()])
	_expect(int(Game.data.settings.div_max) == 5 and not Game.div_in_mix(), "division starts small")
	for f in range(1, 9):
		for k in 2:
			Game.record(Game.problem_from_key("mul:3:%d" % f), true, [], 3.0)
	_expect(Game.table_stars(3) == 2 and Game.div_tables().has(3), "2 stars on x3 opens division by 3")
	var styles := {}
	for i in 200:
		var p := Game.problem_from_key("div:4:3")
		styles[p.style] = true
		_expect(p.answer == 3 and p.total == 12 and p.choices.has(3), "12 / 4 = 3")
		match p.style:
			"missing": _expect(p.ask == "4 × ? = 12" and p.solved == "4 × 3 = 12", "missing-number text")
			_: _expect(p.ask == "12 ÷ 4 = ?" and p.solved == "12 ÷ 4 = 3", "division text")
		_expect(Game.line_answer(p).contains("times"), "answer links back to times tables")
	_expect(styles.size() == 3, "share, baskets and missing number all come up")
	for i in 10:
		Game.record(Game.problem_from_key("div:2:3"), true)
	_expect(int(Game.data.adapt.div.level) == 1 and int(Game.data.settings.div_max) == 10, "division steps up")
	_expect(Game.div_in_mix() and Game.story_ops().has("div"), "division joins the mix and stories")
	var found := false
	for i in 40:
		for p in Game.make_round("mix"):
			if p.op == "div":
				found = true
	_expect(found, "mix has division")
	var sp := Game.problem_from_key("div:3:4")
	Game.make_story(sp)
	_expect(sp.story.contains("12") and sp.story.contains("3") and sp.style != "missing", "division story")
	print("division checks done")


func _shot(name: String) -> void:
	# macOS stops drawing a window that's completely covered, so waiting for the next drawn
	# frame could last forever: draw one here instead.
	await get_tree().process_frame
	if not DisplayServer.window_can_draw():
		print("(window covered)")
	RenderingServer.force_draw(false)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(shots + name + ".png"))
	print("saved ", name)


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _fresh() -> void:
	Game.data = Game.default_data()
	Game.test_mode = true
	Game.data.unlocked = Game.STARTER_ITEMS + Game.UNLOCK_ORDER
	Game.data.seeds = 12


func _tour_pictures() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var all: Array = Game.data.unlocked
	Game.set_page("free")
	for i in 34:
		var id: String = all[i % all.size()]
		Game.items().append({"id": id, "x": rng.randf_range(0.03, 0.97), "y": rng.randf_range(0.05, 0.98),
			"z": Game.SIZES[i % 3],
			"c": Game.PETAL_COLORS[rng.randi_range(0, 11)].to_html(false),
			"m": Game.CENTER_COLORS[rng.randi_range(0, 4)].to_html(false)})
	main.show_title()
	await _wait(1.0)
	await _shot("0_title")
	main.show_garden()
	await _wait(1.0)
	await _shot("1_garden_free")
	main.current._select_tool("decor")
	await _wait(0.4)
	await _shot("2_garden_things")

	# Coloring pictures: an empty one, a half-filled one, then fill it in completely.
	Game.data.seeds = 500
	for id in Pictures.ORDER:
		_expect(not Pictures.samples(id).is_empty(), "picture has area: " + id)
	_expect(Game.picture_unlocked("heart") and not Game.picture_unlocked("fish"), "only heart open")
	Game.set_page("heart")
	main.show_garden()
	var g: Control = main.current
	await _wait(0.6)
	await _shot("3_picture_empty")
	var xf := Pictures.fit(g.garden_rect())
	var pts: Array = Pictures.samples("heart").duplicate()
	pts.shuffle()
	var colors := [0, 1, 2, 10]
	var planted := 0
	for dp: Vector2 in pts:
		if g.coverage() >= 0.45:
			break
		var sp: Vector2 = xf * dp
		var covered := false
		for it in Game.items():
			if g._head_pos(it).distance_to(sp) < g._head_radius(it) * 0.9:
				covered = true
				break
		if covered:
			continue
		g.size_i = [2, 2, 1][planted % 3]
		g.petal_i = colors[planted % colors.size()]
		g.flower_kind = ["daisy", "rose", "sunflower", "tulip"][planted % 4]
		g.plant_at(sp)
		planted += 1
	await _wait(1.0)
	await _shot("4_picture_half")
	# Start over: asks first, then every seed comes back and the picture is empty.
	_expect(g._over_btn.visible, "unfinished picture can start over")
	var half: Array = Game.items().duplicate(true)
	var had := int(Game.data.seeds)
	g._ask_start_over()
	await _wait(0.3)
	await _shot("4b_start_over")
	_expect(Game.items().size() == half.size(), "asking changes nothing")
	g._start_over()
	_expect(Game.items().is_empty() and int(Game.data.seeds) == had + half.size(), "start over gives every seed back")
	await _wait(0.2)
	_expect(not g._over_btn.visible and g.coverage() < 0.01, "nothing left to start over")
	await _shot("4c_started_over")
	g._start_over()
	_expect(int(Game.data.seeds) == had + half.size(), "no seeds from an empty picture")
	var corner: Rect2 = g._over_btn.get_rect()
	for id in Pictures.ORDER + Pictures.PBN_ORDER + Pictures.PAINT_ORDER:
		var fx := Pictures.fit(g.garden_rect(id))
		_expect(not Pictures.samples(id).any(func(q: Vector2) -> bool: return corner.has_point(fx * q)),
			"Start Over covers part of " + id)
	Game.items().append_array(half)
	Game.data.seeds = had
	g._reset_fx()
	for dp: Vector2 in pts:
		if Game.data.pictures_done.has("heart"):
			break
		var sp: Vector2 = xf * dp
		var covered := false
		for it in Game.items():
			if g._head_pos(it).distance_to(sp) < g._head_radius(it) * 0.9:
				covered = true
				break
		if not covered:
			g.size_i = 1
			g.petal_i = colors[planted % colors.size()]
			g.plant_at(sp)
			planted += 1
	print("heart finished with %d flowers" % planted)
	_expect(Game.data.pictures_done.has("heart"), "heart finished")
	_expect(Game.picture_unlocked("fish"), "fish unlocked")
	_expect(not g.can_start_over(), "a finished picture can't start over")
	await _wait(2.2)
	await _shot("5_picture_done")
	g._close_overlay()
	g._open_picker()
	await _wait(0.5)
	await _shot("6_picker")
	g._switch_page("fish")
	await _wait(0.8)
	await _shot("7_fish_empty")

	main.show_menu()
	await _wait(0.6)
	await _shot("7b_menu")


func _tour_problems() -> void:
	await _tour_specs([["mul:3:4", "8_mul"], ["add:7:5", "9_add"], ["sub:12:5", "10_sub"], ["mul:10:5", "11_mul_big"]])


func _tour_division() -> void:
	await _tour_specs([["div:3:4:share", "11e_div_share"], ["div:4:3:group", "11f_div_group"],
		["div:12:8:share", "11g_div_big"], ["div:5:6:missing", "11h_div_missing"]])


func _tour_specs(specs: Array) -> void:
	for spec: Array in specs:
		main.show_practice("mix")
		var ps: Control = main.current
		var key: String = spec[0]
		if key.begins_with("div:"):
			var bits := key.split(":")
			key = ":".join(bits.slice(0, 3))
			var dp := Game.problem_from_key(key)
			dp.style = bits[3]
			Game._div_texts(dp)
			ps.problems[0] = dp
		else:
			ps.problems[0] = Game.problem_from_key(key)
		ps._show_current()
		await _wait(ps._visual.intro_length() + 0.3)
		await _shot(spec[1])
		ps._visual.start_count()
		await _wait(6.0 if not key.begins_with("div:") else 0.95 * int(ps.problems[0].get("q", 1)) + 0.6)
		await _shot(spec[1] + "_counted")


func _tour_columns() -> void:
	# Big adding and taking away: blocks, then lined up, then the steps.
	for spec in [["add:47:38", "add"], ["sub:52:27", "sub"]]:
		main.show_practice("add")
		var cs: Control = main.current
		cs.problems[0] = Game.problem_from_key(spec[0])
		cs._show_current()
		_expect(Game.is_column(cs.problems[0]), "column problem: " + spec[0])
		_expect(cs._help.text == "Line them up", "first hint lines them up")
		await _wait(1.2)
		await _shot("11b_col_%s_blocks" % spec[1])
		cs._help.emit_signal("pressed")
		_expect(cs._visual.col_stage == 1 and cs._help.text == "Show the steps", "lined up")
		await _wait(0.5)
		await _shot("11c_col_%s_lined" % spec[1])
		cs._help.emit_signal("pressed")
		await _wait(4.6)
		await _shot("11d_col_%s_step" % spec[1])
		await _wait(9.0)
		await _shot("11e_col_%s_done" % spec[1])
		var last: Dictionary = cs._visual._states[-1]
		var shown := int(str(last.w_tens) + str(last.w_ones))
		_expect(shown == cs.problems[0].answer, "steps reach the answer for " + spec[0])


func _tour_round() -> void:
	# Play a whole round: one wrong answer, then all correct. Biscuit reaches level 2.
	Game.data.unlocked = Game.STARTER_ITEMS.duplicate()
	Game.data.solved = 8
	Game.data.cat.level = 1
	main.show_practice("mix")
	var ps: Control = main.current
	await _wait(0.5)
	var seeds_before := int(Game.data.seeds)
	var seeds_due := Game.ROUND_BONUS_SEEDS
	for i in Game.PROBLEMS_PER_ROUND:
		var p: Dictionary = ps.problems[ps.index]
		seeds_due += Game.seeds_due(p, i > 0)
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
	_expect(int(Game.data.seeds) == seeds_before + seeds_due, "seeds earned")
	_expect(Game.seeds_for(Game.problem_from_key("mul:2:3")) == 1, "easy fact: 1 seed")
	_expect(Game.seeds_for(Game.problem_from_key("mul:7:8")) == 5, "hard fact: 5 seeds")
	_expect(Game.seeds_for(Game.problem_from_key("add:47:38")) == 5, "big add: 5 seeds")
	_expect(Game.seeds_for(Game.problem_from_key("sub:9:4")) == 1, "small sub: 1 seed")
	_expect(Game.data.missed.size() == 1, "missed problem remembered")
	_expect(Game.data.unlocked.has("sunflower"), "sunflower unlocked")
	_expect(Game.cat_level() == 2 and int(Game.data.cat.level) == 2, "Biscuit leveled up")
	await _wait(1.0)
	await _shot("12_round_done")

	_expect(Game.data.log.size() == Game.PROBLEMS_PER_ROUND, "every answer logged")
	_expect(Game.data.log[0].has("w") and not Game.data.log[0].ok, "wrong pick logged")
	_expect(Game.data.rounds_log.size() == 1 and int(Game.data.rounds_log[0].r) == 5, "round logged")

	# Three new things waiting at once still fit on the card.
	main.show_practice("mix")
	ps = main.current
	await _wait(0.4)
	ps._show_summary("tulip", [Cat.reward("clip_butterfly"), Cat.reward("locket"), Cat.reward("slippers")])
	await _wait(2.0)
	await _shot("12c_three_gifts")

	# Story problems: words first, the picture after "Show me".
	Game.data.settings.story = "on"
	main.show_practice("story")
	ps = main.current
	await _wait(0.6)
	_expect(ps.problems.all(func(q: Dictionary) -> bool: return q.has("story")), "story round is all stories")
	_expect(not ps._visual.visible, "story picture hidden at first")
	await _shot("12b_story")
	ps._help.emit_signal("pressed")
	await _wait(ps._visual.intro_length() + 0.4)
	_expect(ps._visual.visible, "Show me shows the picture")
	await _shot("12c_story_help")
	Game.data.settings.story = "auto"
	var RS = load("res://scripts/report_screen.gd")
	_expect(RS.slip("mul:7:8", 15) == "added instead of multiplying", "slip: added")
	_expect(RS.slip("mul:7:8", 49) == "one group too few", "slip: group")
	_expect(RS.slip("sub:13:5", 18) == "added instead of taking away", "slip: sub")
	main.show_settings()
	await _wait(0.5)
	await _shot("13_settings")
	await _report_tour()


func _tour_garden() -> void:
	# Biscuit's tools and things at the top level.
	Game.data.solved = 400
	Game.data.cat.wear = {"head": "crown", "face": "glasses", "neck": "medal", "feet": "boots"}
	Game.data.seeds = 500
	Game.set_page("fish")
	main.show_garden()
	var g: Control = main.current
	g.plant_mode = "bunch"
	g._select_tool("flower")
	await _wait(0.4)
	var r: Rect2 = g.garden_rect()
	var before := Game.items().size()
	g._plant_bunch(r.position + r.size * Vector2(0.45, 0.5))
	_expect(Game.items().size() == before + 5, "seed bag plants five")
	g.plant_mode = "brush"
	g._select_tool("flower")
	before = Game.items().size()
	for k in 12:
		g._paint_at(r.position + r.size * Vector2(0.3 + k * 0.03, 0.3))
	_expect(Game.items().size() == before + 12, "flower brush paints")
	g.size_i = 3
	g.plant_mode = "one"
	g._select_tool("flower")
	g.plant_at(r.position + r.size * Vector2(0.7, 0.6))
	_expect(is_equal_approx(float(Game.items()[-1].z), Game.GIANT_SIZE), "giant flower")
	g._use_plan()
	await _wait(1.0)
	await _shot("14_garden_tools")
	g._open_wardrobe()
	await _wait(0.8)
	await _shot("15_wardrobe")
	Game.data.cat.wear = {"head": "hat", "neck": "scarf"}
	Game.data.solved = 60
	g._open_wardrobe(false)
	await _wait(0.8)
	await _shot("16_wardrobe_hat")
	Game.data.solved = 1200
	Game.data.cat.wear = {"head": "hat_purple", "hair": "bow_pink", "face": "hearts_pink",
		"neck": "scarf_mint", "feet": "boots_purple", "back": "wings_blue"}
	g._wardrobe_tab = "hair"
	g._open_wardrobe(false)
	await _wait(0.8)
	await _shot("17_wardrobe_bows")
	g._wardrobe_tab = "back"
	g._open_wardrobe(false)
	await _wait(0.8)
	await _shot("17_wardrobe_wings")
	g._wardrobe_tab = "head"
	# The Champion tab, the menu's table tiles, a Challenge and the party.
	Game.make_champion(2)
	Game.make_champion(10)
	Game.make_champion(7)
	Game.data.cat.wear = {"outfit": "champ_7", "head": "hat"}
	# Every tab full, wearing the biggest things in it.
	var solved_was := int(Game.data.solved)
	var wear_was: Dictionary = Game.data.cat.wear.duplicate()
	Game.data.solved = 1260
	for look: Array in [["head", "hat_wizard"], ["hair", "clip_butterfly"], ["face", "goggles"], ["neck", "lei"],
			["feet", "skates"], ["back", "wings_dragon"], ["back", "cape_hero"]]:
		Game.data.cat.wear = {look[0]: look[1]}
		g._wardrobe_tab = look[0]
		g._open_wardrobe(false)
		await _wait(0.4)
		await _shot("18_things_" + look[1])
	# What she sees after updating with 600 solved.
	var cat_was: Dictionary = Game.data.cat
	Game.data.solved = 600
	Game.data.cat = {"met": true, "level": 18, "wear": {"head": "hat_blue"}}
	Game._list_given()
	Game._plan_new_things()
	g._wardrobe_tab = "head"
	g._open_wardrobe(false)
	await _wait(0.4)
	await _shot("18_things_locked")
	Game.data.cat = cat_was
	Game.data.solved = solved_was
	Game.data.cat.wear = wear_was
	g._wardrobe_tab = "outfit"
	g._open_wardrobe(false)
	await _wait(0.8)
	await _shot("17_wardrobe_champion")
	g._wardrobe_tab = "head"
	g._close_overlay()
	await _champion_tour()


## Every scene behind the menu, a critter tapped, the practice strip and the garden picker.
func _scenery_tour() -> void:
	var keep_theme: String = Game.data.theme
	var keep_themes: Array = Game.data.themes.duplicate()
	_expect(Scenery.current() == keep_theme or keep_theme == "", "scene id")
	for id: String in Scenery.ORDER:
		_expect(id == "garden" or not Scenery.load_scene(id).is_empty(), "scene loads: " + id)
		_expect(Scenery.props(id).size() >= 3, "scene has critters: " + id)
		Game.data.theme = id
		main.show_menu()
		await _wait(0.5)
		await _shot("29_scene_" + id)
	Game.data.theme = "snowy_woods"
	main.show_menu()
	await _wait(0.5)
	var cr: Critters = null
	for c in main.current.get_children():
		if c is Critters:
			cr = c
	_expect(cr != null and cr._items.size() == 4, "four critters on the menu")
	if cr:
		var it: Dictionary = cr._items[1]
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = cr._rect(it).get_center()
		_expect(cr._has_point(ev.position) and not cr._has_point(Vector2(500, 300)), "critters catch only their own taps")
		cr._gui_input(ev)
		_expect(float(it.hit_t) > 0.0, "tapped critter reacts")
		await _wait(0.35)
		await _shot("29b_critter_tapped")
	main.show_practice("mul")
	await _wait(1.0)
	await _shot("29c_practice_snowy")
	Game.data.themes = ["garden", "flower_meadow", "farm_fields", "snowy_woods"]
	main.show_garden()
	await _wait(0.6)
	main.current._open_scenery()
	await _wait(0.8)
	await _shot("29d_scenery_picker")
	main.current._close_overlay()
	# Finishing a picture unlocks the next scene and switches to it.
	Game.data.themes = ["garden", "flower_meadow"]
	_expect(Scenery.unlock_next() == "farm_fields" and Game.data.theme == "farm_fields", "next scene unlocks")
	Game.data.theme = keep_theme
	Game.data.themes = keep_themes


func _champion_tour() -> void:
	var keep_stats: Dictionary = Game.data.stats.duplicate(true)
	var keep_settings: Dictionary = Game.data.settings.duplicate(true)
	Game.data.settings.tables = [2, 10, 5, 3, 4, 6, 8, 7, 9, 11]
	for f in range(1, 13):
		Game.data.stats["mul:5:%d" % f] = {"right": 2, "wrong": 0, "streak": 2, "fast": 2}
		if f <= 9:
			Game.data.stats["mul:3:%d" % f] = {"right": 2, "wrong": 0, "streak": 2, "fast": 2}
	main.show_menu()
	await _wait(0.8)
	await _shot("7c_menu_champions")
	main.show_practice("champ:5")
	await _wait(1.0)
	await _shot("18_challenge_intro")
	await _wait(3.8)
	var ps: Control = main.current
	_expect(ps.problems.size() == 12, "challenge has 12 problems")
	await _shot("18b_challenge_problem")
	ps._champion(5)
	_expect(Game.is_champion(5), "won the 5 challenge")
	await _wait(2.3)
	await _shot("18c_party_fanfare")
	await _wait(5.5)
	_expect(Game.cat_wear().get("outfit", "") == "champ_5", "party puts the outfit on")
	await _shot("18d_party_outfit")
	await _wait(2.5)
	await _shot("18e_party_done")
	Game.data.stats = keep_stats
	Game.data.settings = keep_settings


## Paint by number: every part has room for a number, wrong flowers don't count,
## and filling every part with the right flowers finishes it.
func _paint_by_number() -> void:
	for id in Pictures.PBN_ORDER:
		for i in Pictures.regions(id).size():
			_expect(Pictures.label_points(id)[i].x >= 0, "%s part %d has room" % [id, i])
	_expect(Game.finish_picture("flower") == "strawberry" or Game.data.pictures_done.has("flower"),
		"coloring book leads to paint by number")
	_expect(Game.picture_unlocked("strawberry") and not Game.picture_unlocked("ladybug"), "strawberry open")
	Game.data.seeds = 2000
	for id in Pictures.PBN_ORDER:
		Game.set_page(id)
		main.show_garden()
		await _wait(0.5)
		await _shot("20_pbn_" + id)
	Game.set_page("strawberry")
	main.show_garden()
	var g: Control = main.current
	await _wait(0.4)
	g._pick_number(2)
	var xf := Pictures.fit(g.garden_rect())
	var pts: Array = Pictures.samples("strawberry")
	var own: Array = Pictures.sample_owners("strawberry")
	var regs: Array = Pictures.regions("strawberry")
	# A wrong flower on part 1 doesn't count.
	var p1 := xf * (Pictures.label_points("strawberry")[0] as Vector2)
	g.size_i = 1
	g.plant_at(p1)
	_expect(g.coverage() < 0.01, "wrong flower doesn't count")
	g._dig(Game.items().size() - 1)
	var planted := 0
	for pass_i in 3:
		for i in pts.size():
			if Game.data.pictures_done.has("strawberry"):
				break
			var sp: Vector2 = xf * (pts[i] as Vector2)
			if g._covered_samples()[i]:
				continue
			var n: int = regs[own[i]].n
			var k: Array = Pictures.KEYS["strawberry"][n - 1]
			g.flower_kind = k[0]
			g.petal_i = k[1]
			g.size_i = 0 if n == 3 else 1
			g.plant_at(sp)
			planted += 1
			if planted == 25:
				await _wait(0.6)
				await _shot("21_pbn_half")
	print("strawberry finished with %d flowers" % planted)
	_expect(Game.data.pictures_done.has("strawberry"), "strawberry finished")
	_expect(Game.picture_unlocked("ladybug"), "ladybug unlocked")
	await _wait(2.2)
	await _shot("22_pbn_done")
	g._close_overlay()
	g._open_picker()
	await _wait(0.5)
	await _shot("23_pbn_picker")
	g._close_overlay()
	# Famous paintings: locked until the paint-by-number book is done, then in order.
	_expect(not Game.picture_unlocked("mondrian"), "paintings locked at first")
	for id in Pictures.PAINT_ORDER:
		for i in Pictures.regions(id).size():
			_expect(Pictures.label_points(id)[i].x >= 0, "%s part %d has room" % [id, i])
	for id in Pictures.PBN_ORDER:
		if not Game.data.pictures_done.has(id):
			Game.data.pictures_done.append(id)
	_expect(Game.finish_picture("rocket") == "" and Game.picture_unlocked("mondrian"), "paintings unlock")
	for id in Pictures.PAINT_ORDER:
		Game.set_page(id)
		main.show_garden()
		await _wait(0.5)
		await _shot("27_paint_" + id)
	g = main.current
	g._open_picker()
	await _wait(0.5)
	await _shot("28_paint_picker")
	g._close_overlay()


## The grown-ups' report, after a played round.
func _report_tour() -> void:
	for f in range(1, 13):
		Game.data.stats["mul:4:%d" % f] = {"right": 4, "wrong": 0, "streak": 4, "fast": 2 if f not in [7, 11, 12] else 1}
	main.show_report()
	await _wait(0.6)
	await _shot("24_report")
	var sc: ScrollContainer = main.current.get_child(1)
	sc.scroll_vertical = 700
	await _wait(0.3)
	await _shot("25_report_more")
	sc.scroll_vertical = 1500
	await _wait(0.3)
	await _shot("26_report_end")
