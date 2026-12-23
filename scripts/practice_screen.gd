extends Control
## One round of problems. Each solved problem earns a seed; finishing a round
## unlocks a new flower or decoration for the garden.

signal go_garden
signal play_again(mode: String)

const ProblemVisual := preload("res://scripts/problem_visual.gd")
const ChampionParty := preload("res://scripts/champion_party.gd")
const ANSWER_COLORS := [Color("#ff7a59"), Color("#4c9aff"), Color("#9b5de5"), Color("#00b894")]

const HEAR_MAX := 5  # taps allowed in HEAR_WINDOW seconds
const HEAR_WINDOW := 10.0
const HEAR_REST := 5.0

var mode := "mix"
var problems: Array = []
var index := 0
## "Hear it" taps in the last 10 seconds; too many and Biscuit says stop, and the button
## rests for 5 seconds.
var _hear_taps: Array = []
var _hear_rest_until := 0.0
var tries := 0
var first_try_count := 0
var seeds_earned := 0
var busy := false

var t := 0.0
var _question: Label
var _words: Label
var _visual: Control
var _answers: HBoxContainer
var _praise: Label
var _seed_label: Label
var _progress: Doodle
var _help: Button
var _cat: CatView
var streak := 0  # right on the first try, in a row
var _story: Label
var _story_help := false  # the picture is showing for a story problem
var _wrong: Array = []  # wrong answers picked on this problem
var _shown_at := 0.0
var _round_start := 0.0
var _results: Array = []  # per problem: {p, ok}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func start(round_mode: String) -> void:
	mode = round_mode
	problems = Game.make_round(mode)
	index = 0
	first_try_count = 0
	seeds_earned = 0
	streak = 0
	_results = []
	_round_start = t
	if mode.begins_with("champ:"):
		# The Challenge: a big hello first, then the 12 facts.
		var table := int(mode.split(":")[1])
		_seed_label.text = str(Game.data.seeds)
		_help.visible = false
		_show_praise("×%d Challenge!" % table, Color("#fff4a3"), Color("#e8436b"), 84)
		_cat.react("wave", 2.5)
		Game.play("unlock")
		Game.say(Game.line_challenge_start(table))
		busy = true
		get_tree().create_timer(4.2).timeout.connect(func() -> void:
			if is_inside_tree() and index == 0:
				_show_current())
		return
	_show_current()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	Art.backdrop(self, size, t, 150)
	# A soft card behind the picture so it reads clearly.
	var card := Rect2(24, 196, size.x - 48, size.y - 196 - 170)
	var st := Game.style(Color(1, 0.98, 0.93, 0.92), 36, 5, Color("#ecd1a6"), 6, 6, Color("#e2c08e"))
	draw_style_box(st, card)


func _build() -> void:
	var home := Game.button("Garden", Color("#59b84f"), 28, Vector2(150, 64))
	Game.place(home, Control.PRESET_TOP_LEFT, Vector2(20, 16), Vector2(150, 64))
	home.pressed.connect(func() -> void:
		Game.play("tap")
		go_garden.emit())
	add_child(home)

	var hear := Game.button("Hear it", Color("#4c9aff"), 28, Vector2(150, 64))
	Game.place(hear, Control.PRESET_TOP_RIGHT, Vector2(-170, 16), Vector2(150, 64))
	hear.pressed.connect(func() -> void:
		var now := Time.get_ticks_msec() / 1000.0
		if now < _hear_rest_until:
			return
		_hear_taps.append(now)
		_hear_taps = _hear_taps.filter(func(at: float) -> bool: return now - at <= HEAR_WINDOW)
		if _hear_taps.size() > HEAR_MAX:
			_hear_taps.clear()
			_hear_rest_until = now + HEAR_REST
			Game.play("again")
			_cat.react("think", 2.0)
			_cat.speak(Game.CAT_CHEEKY, 2.5, true)
			return
		Game.play("tap")
		if index < problems.size():
			Game.say(problems[index].say, true))
	add_child(hear)

	var quiet := Game.quiet_button()
	Game.place(quiet, Control.PRESET_TOP_RIGHT, Vector2(-74, 90), Vector2(54, 54))
	add_child(quiet)

	_progress = Doodle.make(_draw_progress)
	Game.place(_progress, Control.PRESET_CENTER_TOP, Vector2(-200, 20), Vector2(400, 56))
	add_child(_progress)

	_seed_label = Game.label("0", 30, Color("#8a5a44"), Color.WHITE)
	var seed_box := Doodle.make(func(ci: Control, _tt: float) -> void:
		ci.draw_style_box(Game.style(Color(1, 1, 1, 0.9), 30), Rect2(Vector2.ZERO, ci.size))
		Art.seed_icon(ci, Vector2(28, 36), 1.1))
	Game.place(seed_box, Control.PRESET_TOP_RIGHT, Vector2(-290, 16), Vector2(110, 64))
	_seed_label.position = Vector2(46, 0)
	_seed_label.size = Vector2(56, 64)
	seed_box.add_child(_seed_label)
	add_child(seed_box)

	_question = Game.label("", 76, Color.WHITE, Color("#2b5c8a"))
	Game.place(_question, Control.PRESET_TOP_WIDE, Vector2(0, 74), Vector2(0, 80))
	add_child(_question)

	_words = Game.label("", 28, Color("#2b4a6b"), Color(1, 1, 1, 0.9))
	Game.place(_words, Control.PRESET_TOP_WIDE, Vector2(0, 160), Vector2(0, 36))
	add_child(_words)

	_visual = ProblemVisual.new()
	_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_visual.offset_left = 40
	_visual.offset_right = -40
	_visual.offset_top = 206
	_visual.offset_bottom = -180
	_visual.count_done.connect(_on_count_done)
	add_child(_visual)

	# A story problem's words, big in the middle of the card until she asks for the picture.
	_story = Game.label("", 40, Color("#3b2a20"), Color(1, 1, 1, 0))
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_story.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_story)

	_help = Game.button("Help me count", Color("#ffb627"), 26, Vector2(0, 56))
	Game.place(_help, Control.PRESET_BOTTOM_LEFT, Vector2(36, -232), Vector2(230, 56))
	_help.pressed.connect(func() -> void:
		Game.play("tap")
		if _is_story() and not _story_help:
			_show_story_picture()
		elif _visual.is_column():
			_help.text = _visual.help_next()
		else:
			_visual.start_count())
	add_child(_help)

	_answers = HBoxContainer.new()
	_answers.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_answers.offset_top = -150
	_answers.offset_bottom = -26
	_answers.offset_left = 40
	_answers.offset_right = -40
	_answers.alignment = BoxContainer.ALIGNMENT_CENTER
	_answers.add_theme_constant_override("separation", 28)
	add_child(_answers)

	# Biscuit sits on the top edge of the picture card and cheers her on.
	_cat = CatView.make(0.82)
	Game.place(_cat, Control.PRESET_TOP_LEFT, Vector2(34, 70), Vector2(150, 132))
	add_child(_cat)

	_praise = Game.label("", 84, Color("#fff4a3"), Color("#d1495b"))
	Game.place(_praise, Control.PRESET_CENTER, Vector2(-450, -110), Vector2(900, 120))
	_praise.modulate.a = 0.0
	_praise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_praise)


func _draw_progress(ci: Control, tt: float) -> void:
	var n := problems.size()
	if n == 0:
		return
	var gap := minf(62.0, 400.0 / maxf(1.0, n - 1))
	var x0 := ci.size.x / 2 - gap * (n - 1) / 2
	for i in n:
		var c := Vector2(x0 + i * gap, 30)
		if i < index:
			Art.flower_head(ci, "daisy", c, 0.9, Game.PETAL_COLORS[(i * 3) % 12], Color("#ffd23f"),
				sin(tt + i) * 0.1)
		elif i == index:
			Art.circle(ci, c, 18 + sin(tt * 4) * 2, Color(1, 1, 1, 0.95))
			Art.ring(ci, c, 18 + sin(tt * 4) * 2, Color("#ffb627"), 4)
		else:
			Art.circle(ci, c, 14, Color(1, 1, 1, 0.55))


func _show_current() -> void:
	var p: Dictionary = problems[index]
	tries = 0
	busy = false
	_wrong = []
	_shown_at = t
	_story_help = false
	_visual.show_problem(p)
	if p.has("story"):
		_question.text = "Story Problem"
		_question.add_theme_font_size_override("font_size", 60)
		_words.text = ""
		_visual.visible = false
		_help.text = "Show me"
		_place_story(false)
		_story.text = p.story
		_story.visible = true
	else:
		_question.text = p.get("ask", p.text + " = ?")
		_question.add_theme_font_size_override("font_size", 76)
		_words.text = p.words
		_visual.visible = true
		_visual.offset_top = 206
		_help.text = _visual.help_label()
		_story.visible = false
	_seed_label.text = str(Game.data.seeds)
	_help.disabled = false
	_help.visible = not mode.begins_with("champ:")
	for c in _answers.get_children():
		c.queue_free()
	for i in p.choices.size():
		var v: int = p.choices[i]
		var b := Game.button(str(v), ANSWER_COLORS[i], 64, Vector2(190, 120))
		b.pressed.connect(_on_answer.bind(b, v))
		_answers.add_child(b)
		b.scale = Vector2.ZERO
		b.pivot_offset = Vector2(95, 60)
		var tw := b.create_tween()
		tw.tween_interval(0.15 + i * 0.07)
		tw.tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.boing(_question, 0.12)
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if is_inside_tree() and problems[index] == p:
			Game.say(p.say))


## "+3" floats up from the seed counter: harder problems grow more seeds.
func _seed_pop(n: int) -> void:
	var l := Game.label("+%d" % n, 30 + n * 4, Color("#fff4a3"), Color("#8a5a44"))
	var box: Control = _seed_label.get_parent()
	l.position = box.position + Vector2(10, box.size.y - 6)
	l.size = Vector2(90, 50)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 40, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.6)
	tw.tween_callback(l.queue_free)


func _is_story() -> bool:
	return index < problems.size() and problems[index].has("story")


## Story text: big in the card on its own, or small along the top with the picture.
func _place_story(small: bool) -> void:
	if small:
		Game.place(_story, Control.PRESET_TOP_WIDE, Vector2(70, 204), Vector2(-140, 92))
		_story.add_theme_font_size_override("font_size", 26)
	else:
		Game.place(_story, Control.PRESET_TOP_WIDE, Vector2(90, 220), Vector2(-180, 300))
		_story.add_theme_font_size_override("font_size", 40)


## "Show me": the story moves up and the picture for it appears underneath.
func _show_story_picture() -> void:
	if _story_help:
		return
	_story_help = true
	_place_story(true)
	_visual.offset_top = 290
	_visual.show_problem(problems[index])
	_visual.visible = true
	_help.text = _visual.help_label()
	_cat.react("think", 1.5)
	Game.say(Game.CAT_SHOW_ME)


func _on_answer(b: Button, value: int) -> void:
	if busy:
		return
	var p: Dictionary = problems[index]
	if value == p.answer:
		busy = true
		var gain := Game.seeds_due(p, tries == 0)
		Game.record(p, tries == 0, _wrong, t - _shown_at)
		_results.append({"p": p, "ok": tries == 0})
		if tries == 0:
			first_try_count += 1
		Game.data.seeds = int(Game.data.seeds) + gain
		seeds_earned += gain
		_seed_label.text = str(Game.data.seeds)
		_seed_pop(gain)
		Game.boing(_seed_label.get_parent(), 0.3)
		Game.play("correct")
		_question.text = p.get("solved", "%s = %d" % [p.text, p.answer])
		_question.add_theme_font_size_override("font_size", 76)
		b.add_theme_stylebox_override("normal", Game.style(Color("#2ecc71"), 28, 6, Color("#fff4a3")))
		b.add_theme_stylebox_override("disabled", Game.style(Color("#2ecc71"), 28, 6, Color("#fff4a3")))
		for other in _answers.get_children():
			other.disabled = true
		_help.disabled = true
		Game.boing(b, 0.25)
		var word: String = Game.PRAISE[Game.rand().randi_range(0, Game.PRAISE.size() - 1)]
		streak = streak + 1 if tries == 0 else 0
		if Game.CAT_STREAK.has(streak):
			word = Game.CAT_STREAK[streak]
			_cat.react("cheer", 2.2)
		else:
			_cat.react("happy", 1.6)
		_show_praise(word, Color("#fff4a3"), Color("#d1495b"), 84 if word.length() < 14 else 56)
		Game.say([word, Game.line_answer(p)])
		get_tree().create_timer(2.2).timeout.connect(_next)
	else:
		tries += 1
		_wrong.append(value)
		Game.play("again")
		b.disabled = true
		Game.wobble(b)
		streak = 0
		var together: String = Game.SHARE_TOGETHER if p.op == "div" else Game.COUNT_TOGETHER
		_show_praise(together, Color("#ffffff"), Color("#4c9aff"), 52 if together.length() < 24 else 44)
		_cat.react("encourage", 2.6)
		Game.say([Game.CAT_TRY[Game.rand().randi_range(0, Game.CAT_TRY.size() - 1)], together])
		if _is_story() and not _story_help:
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				if is_inside_tree() and not busy:
					_show_story_picture()
					_auto_help())
		elif not _visual.counting:
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				if is_inside_tree() and not busy:
					_auto_help())


## After a wrong answer: count it together, or for a column problem line it up and
## show the steps.
func _auto_help() -> void:
	if _visual.is_column():
		_help.text = "Show the steps"
		_visual.start_steps()
	else:
		_visual.start_count()


func _on_count_done() -> void:
	if not busy:
		Game.say(Game.SO_WHAT)


func _show_praise(text: String, col := Color("#fff4a3"), outline := Color("#d1495b"), fs := 84) -> void:
	_praise.text = text
	_praise.add_theme_color_override("font_color", col)
	_praise.add_theme_color_override("font_outline_color", outline)
	_praise.add_theme_font_size_override("font_size", fs)
	_praise.pivot_offset = _praise.size / 2
	_praise.scale = Vector2(0.4, 0.4)
	_praise.modulate.a = 1.0
	var tw := _praise.create_tween()
	tw.tween_property(_praise, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.0)
	tw.tween_property(_praise, "modulate:a", 0.0, 0.4)


func _next() -> void:
	if not is_inside_tree():
		return
	index += 1
	if index >= problems.size():
		index = problems.size()
		_finish_round()
	else:
		_show_current()


func _finish_round() -> void:
	Game.data.rounds = int(Game.data.rounds) + 1
	Game.data.seeds = int(Game.data.seeds) + Game.ROUND_BONUS_SEEDS
	seeds_earned += Game.ROUND_BONUS_SEEDS
	var unlock := Game.next_unlock()
	if unlock != "":
		Game.data.unlocked.append(unlock)
	# Difficulty adapts quietly in Game.record(); Biscuit's levels are celebrated.
	var rewards := Game.cat_new_rewards()
	Game.log_round(mode, first_try_count, problems.size(), t - _round_start)
	Game.save_data()
	_seed_label.text = str(Game.data.seeds)
	if mode.begins_with("champ:") and first_try_count == problems.size():
		_champion(int(mode.split(":")[1]))
		return
	_show_summary(unlock, rewards)


## She won a Challenge: she's a champion, and Biscuit gets her outfit at the party.
func _champion(table: int) -> void:
	Game.make_champion(table)
	Game.save_data()
	for c in _answers.get_children():
		c.queue_free()
	_visual.visible = false
	_question.text = ""
	_words.text = ""
	_cat.visible = false
	var party := ChampionParty.make(table)
	add_child(party)
	party.done.connect(func() -> void: go_garden.emit())


func _show_summary(unlock: String, rewards: Array) -> void:
	for c in _answers.get_children():
		c.queue_free()
	_help.visible = false
	_visual.visible = false
	_story.visible = false
	_question.text = ""
	_words.text = ""
	Game.play("unlock")

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.3, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 40, 6, Color("#ffd23f")))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.custom_minimum_size = Vector2(640, 0)
	add_child(card)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	box.add_child(Game.label("You grew %d seeds!" % seeds_earned, 48, Color("#ff7a59"), Color.WHITE))
	# How the round went: a gold star for each one right on the first try, a sprout for
	# each one she got with another go, then the ones to remember.
	var total := problems.size()
	box.add_child(Game.label("Every one right on the first try!" if first_try_count == total
		else "%d out of %d right on the first try" % [first_try_count, total], 30, Color("#2b4a6b"), Color.WHITE))
	var marks := Doodle.make(func(ci: Control, tt: float) -> void:
		var gap := minf(64.0, 560.0 / maxf(1.0, _results.size() - 1))
		var x0 := ci.size.x / 2 - gap * (_results.size() - 1) / 2
		for i in _results.size():
			var c := Vector2(x0 + i * gap, ci.size.y / 2)
			var pop := clampf((tt - 0.2 - i * 0.12) / 0.3, 0.0, 1.0)
			if pop <= 0.0:
				continue
			if _results[i].ok:
				Art.icon(ci, "gold_star", c, 48 * pop, sin(tt * 2 + i) * 0.08)
			else:
				Art.icon(ci, "sprout", c, 46 * pop), Vector2(420, 60))
	marks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(marks)
	var missed: Array = []
	for r in _results:
		if not r.ok:
			missed.append("%s = %d" % [r.p.text, r.p.answer])
	if not missed.is_empty():
		var rem := Game.label("Ones to remember:  " + "    ".join(missed), 26, Color("#9b5de5"), Color.WHITE)
		rem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rem.custom_minimum_size = Vector2(600, 0)
		box.add_child(rem)
	var lines: Array = [Game.line_seeds(seeds_earned), Game.line_first_try(first_try_count, total)]
	if mode.begins_with("champ:"):
		lines = [Game.line_challenge_close(first_try_count)]
	var news := HBoxContainer.new()
	news.alignment = BoxContainer.ALIGNMENT_CENTER
	news.add_theme_constant_override("separation", 30)
	box.add_child(news)
	var small := unlock != "" and not rewards.is_empty()
	if unlock != "":
		var col: Color = Game.PETAL_COLORS[Game.rand().randi_range(0, 10)]
		var item_s := 1.4 if small else 1.9
		news.add_child(_news_column("New for your garden:", Game.NICE_NAMES[unlock],
			func(ci: Control, tt: float) -> void:
				var g := clampf(tt / 0.8, 0.0, 1.0)
				Art.item(ci, unlock, Vector2(ci.size.x / 2, ci.size.y - 10), item_s, col, Color("#ffd23f"),
					g, tt, sin(tt * 2) * 0.05), 150.0 if small else 190.0))
		lines.append(Game.line_unlocked_item(Game.NICE_NAMES[unlock]))
	if not rewards.is_empty():
		var names: Array = []
		for r in rewards:
			names.append(r.name)
		news.add_child(_news_column("Biscuit leveled up!", " & ".join(names),
			func(ci: Control, tt: float) -> void:
				var n := rewards.size()
				for i in n:
					var x := ci.size.x * (i + 0.5) / n
					var pop := clampf((tt - 0.3 - i * 0.3) / 0.4, 0.0, 1.0)
					if pop > 0.0:
						Cat.reward_icon(ci, rewards[i].id, Vector2(x, ci.size.y * 0.5), 1.15 * pop, tt), 150.0))
		lines.append(Game.CAT_LEVEL_UP)
		for r in rewards:
			lines.append(r.says)
	Game.say(lines)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var garden := Game.button("My Garden", Color("#59b84f"), 34, Vector2(250, 90))
	garden.pressed.connect(func() -> void:
		Game.play("tap")
		go_garden.emit())
	row.add_child(garden)
	var again := Game.button("Try Again" if mode.begins_with("champ:") else "Play Again", Color("#4c9aff"), 34,
		Vector2(250, 90))
	again.pressed.connect(func() -> void:
		Game.play("tap")
		play_again.emit(mode))
	row.add_child(again)

	# Biscuit cheers next to the card (the little one up top steps aside).
	_cat.visible = false
	var cat := CatView.make(1.25)
	Game.place(cat, Control.PRESET_BOTTOM_LEFT, Vector2(0, -230), Vector2(200, 220))
	cat.react("cheer", 4.0)
	add_child(cat)

	# Center the card once it knows its size.
	await get_tree().process_frame
	card.position = (size - card.size) / 2.0
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.6, 0.6)
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _news_column(heading: String, name_text: String, painter: Callable, h: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.add_child(Game.label(heading, 28, Color("#2b4a6b"), Color.WHITE))
	col.add_child(Doodle.make(painter, Vector2(260, h)))
	var l := Game.label(name_text, 36 if name_text.length() < 16 else 26, Color("#9b5de5"), Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(260, 0)
	col.add_child(l)
	return col
