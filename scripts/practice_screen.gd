extends Control
## One round of problems. Each solved problem earns a seed; finishing a round
## unlocks a new flower or decoration for the garden.

signal go_garden
signal play_again(mode: String)

const ProblemVisual := preload("res://scripts/problem_visual.gd")
const ANSWER_COLORS := [Color("#ff7a59"), Color("#4c9aff"), Color("#9b5de5"), Color("#00b894")]

var mode := "mix"
var problems: Array = []
var index := 0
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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func start(round_mode: String) -> void:
	mode = round_mode
	problems = Game.make_round(mode)
	index = 0
	first_try_count = 0
	seeds_earned = 0
	_show_current()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	Art.backdrop(self, size, t, 150)
	# A soft card behind the picture so it reads clearly.
	var card := Rect2(24, 196, size.x - 48, size.y - 196 - 170)
	draw_style_box(Game.style(Color(1, 1, 1, 0.82), 36), card)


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
		Game.play("tap")
		if index < problems.size():
			Game.say(problems[index].say))
	add_child(hear)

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

	_help = Game.button("Help me count", Color("#ffb627"), 26, Vector2(0, 56))
	Game.place(_help, Control.PRESET_BOTTOM_LEFT, Vector2(36, -232), Vector2(230, 56))
	_help.pressed.connect(func() -> void:
		Game.play("tap")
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

	_praise = Game.label("", 84, Color("#fff4a3"), Color("#d1495b"))
	Game.place(_praise, Control.PRESET_CENTER, Vector2(-450, -110), Vector2(900, 120))
	_praise.modulate.a = 0.0
	_praise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_praise)


func _draw_progress(ci: Control, tt: float) -> void:
	var n := problems.size()
	if n == 0:
		return
	var gap := 62.0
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
	_question.text = p.text + " = ?"
	_words.text = p.words
	_visual.show_problem(p)
	_seed_label.text = str(Game.data.seeds)
	_help.disabled = false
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


func _on_answer(b: Button, value: int) -> void:
	if busy:
		return
	var p: Dictionary = problems[index]
	if value == p.answer:
		busy = true
		Game.record(p, tries == 0)
		if tries == 0:
			first_try_count += 1
		Game.data.seeds = int(Game.data.seeds) + Game.SEEDS_PER_PROBLEM
		seeds_earned += Game.SEEDS_PER_PROBLEM
		_seed_label.text = str(Game.data.seeds)
		Game.boing(_seed_label.get_parent(), 0.3)
		Game.play("correct")
		_question.text = "%s = %d" % [p.text, p.answer]
		b.add_theme_stylebox_override("normal", Game.style(Color("#2ecc71"), 28, 6, Color("#fff4a3")))
		b.add_theme_stylebox_override("disabled", Game.style(Color("#2ecc71"), 28, 6, Color("#fff4a3")))
		for other in _answers.get_children():
			other.disabled = true
		_help.disabled = true
		Game.boing(b, 0.25)
		var word: String = Game.PRAISE[Game.rand().randi_range(0, Game.PRAISE.size() - 1)]
		_show_praise(word)
		Game.say("%s %s equals %d!" % [word, p.text.replace("×", "times").replace("−", "minus").replace("+", "plus"), p.answer])
		get_tree().create_timer(2.2).timeout.connect(_next)
	else:
		tries += 1
		Game.play("again")
		b.disabled = true
		Game.wobble(b)
		_show_praise("Let's count together!", Color("#ffffff"), Color("#4c9aff"), 52)
		if not _visual.counting:
			get_tree().create_timer(0.6).timeout.connect(func() -> void:
				if is_inside_tree() and not busy:
					_visual.start_count())


func _on_count_done() -> void:
	if not busy:
		Game.say("So, %s equals?" % problems[index].text.replace("×", "times").replace("−", "minus").replace("+", "plus"))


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
	var level_msg := ""  # difficulty adapts quietly in Game.record()
	Game.save_data()
	_seed_label.text = str(Game.data.seeds)
	_show_summary(unlock, level_msg)


func _show_summary(unlock: String, level_msg: String) -> void:
	for c in _answers.get_children():
		c.queue_free()
	_help.visible = false
	_visual.visible = false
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
	if first_try_count == problems.size():
		box.add_child(Game.label("Every one on the first try!", 30, Color("#2b4a6b"), Color.WHITE))
	if unlock != "":
		box.add_child(Game.label("New for your garden:", 30, Color("#2b4a6b"), Color.WHITE))
		var col: Color = Game.PETAL_COLORS[Game.rand().randi_range(0, 10)]
		var preview := Doodle.make(func(ci: Control, tt: float) -> void:
			var g := clampf(tt / 0.8, 0.0, 1.0)
			Art.item(ci, unlock, Vector2(ci.size.x / 2, ci.size.y - 10), 1.9, col, Color("#ffd23f"),
				g, tt, sin(tt * 2) * 0.05), Vector2(0, 190))
		box.add_child(preview)
		box.add_child(Game.label(Game.NICE_NAMES[unlock], 44, Color("#9b5de5"), Color.WHITE))
		Game.say("You grew %d seeds! And you unlocked the %s!" % [seeds_earned, Game.NICE_NAMES[unlock]])
	else:
		Game.say("You grew %d seeds!" % seeds_earned)
	if level_msg != "":
		box.add_child(Game.label(level_msg, 30, Color("#00a07a"), Color.WHITE))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var garden := Game.button("My Garden", Color("#59b84f"), 34, Vector2(250, 90))
	garden.pressed.connect(func() -> void:
		Game.play("tap")
		go_garden.emit())
	row.add_child(garden)
	var again := Game.button("Play Again", Color("#4c9aff"), 34, Vector2(250, 90))
	again.pressed.connect(func() -> void:
		Game.play("tap")
		play_again.emit(mode))
	row.add_child(again)

	# Center the card once it knows its size.
	await get_tree().process_frame
	card.position = (size - card.size) / 2.0
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.6, 0.6)
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
