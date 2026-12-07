extends Control
## Grown-ups' page: what to practise, read-aloud, garden name, progress, reset.

signal done
signal report

var _reset_armed := false
var _level_controls: Array = []  # greyed out while difficulty is automatic


func _set_levels_locked(locked: bool) -> void:
	for b: Button in _level_controls:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE if locked else Control.MOUSE_FILTER_STOP
		b.modulate = Color(1, 1, 1, 0.55) if locked else Color.WHITE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#f3efe6")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll := ScrollContainer.new()
	Game.place(scroll, Control.PRESET_FULL_RECT, Vector2(40, 20), Vector2(-80, -40))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)

	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _text("Grown-up Settings", 44, Color("#2b4a6b"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(title)
	var ver := _text("Version %s" % Game.version(), 22, Color("#4a5a6a"))
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ver.custom_minimum_size = Vector2(150, 0)
	top.add_child(ver)
	var rep := Game.button("Progress report", Color("#4c9aff"), 26, Vector2(230, 64))
	rep.pressed.connect(func() -> void:
		Game.save_data()
		Game.play("tap")
		report.emit())
	top.add_child(rep)
	var back := Game.button("Done", Color("#59b84f"), 30, Vector2(160, 64))
	back.pressed.connect(func() -> void:
		Game.save_data()
		Game.play("tap")
		done.emit())
	top.add_child(back)

	box.add_child(_heading("Garden name"))
	var name_edit := LineEdit.new()
	name_edit.text = Game.data.settings.get("garden_name", "My Garden")
	name_edit.max_length = 22
	name_edit.custom_minimum_size = Vector2(420, 56)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_edit.add_theme_font_size_override("font_size", 28)
	name_edit.add_theme_color_override("font_color", Color("#2b2d42"))
	var field := Game.style(Color.WHITE, 12, 3, Color("#c9b79c"), 0)
	name_edit.add_theme_stylebox_override("normal", field)
	name_edit.add_theme_stylebox_override("focus", Game.style(Color.WHITE, 12, 3, Color("#4c9aff")))
	name_edit.text_changed.connect(func(s: String) -> void:
		Game.data.settings.garden_name = s if s.strip_edges() != "" else "My Garden")
	box.add_child(name_edit)

	box.add_child(_heading("Difficulty"))
	var auto := _toggle("Adjust difficulty automatically", bool(Game.data.settings.auto_level),
		func(on: bool) -> void:
			Game.data.settings.auto_level = on
			if on:
				Game.levels_from_settings()
			_set_levels_locked(on), Vector2(460, 56))
	auto.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(auto)
	box.add_child(_note("When this is on, each skill (×, +, −) steps up a notch when she gets 95% or more right on the first try, and down a notch below 80%, looking at her last 10-20 answers. The settings below then follow along on their own. Turn it off to choose them yourself."))

	box.add_child(_heading("Times tables to practise"))
	var tables := HBoxContainer.new()
	tables.add_theme_constant_override("separation", 8)
	box.add_child(tables)
	for n in range(1, 13):
		var tb := _toggle("×%d" % n, Game.data.settings.tables.has(n), func(on: bool) -> void:
			if on and not Game.data.settings.tables.has(n):
				Game.data.settings.tables.append(n)
			elif not on:
				Game.data.settings.tables.erase(n), Vector2(66, 56))
		tables.add_child(tb)
		_level_controls.append(tb)

	box.add_child(_heading("Biggest number in a row (×1 to ×?)"))
	box.add_child(_choice([5, 10, 12], int(Game.data.settings.max_factor), func(v: int) -> void:
		Game.data.settings.max_factor = v, true))

	box.add_child(_heading("Adding, up to"))
	box.add_child(_choice(Game.RANGE_LADDER, int(Game.data.settings.add_max), func(v: int) -> void:
		Game.data.settings.add_max = v, true))

	box.add_child(_heading("Taking away, up to"))
	box.add_child(_choice(Game.RANGE_LADDER, int(Game.data.settings.get("sub_max", 20)), func(v: int) -> void:
		Game.data.settings.sub_max = v, true))
	_set_levels_locked(bool(Game.data.settings.auto_level))

	box.add_child(_heading("Story problems"))
	var story_row := HBoxContainer.new()
	story_row.add_theme_constant_override("separation", 10)
	box.add_child(story_row)
	var sgroup := ButtonGroup.new()
	for spec in [["auto", "When she's ready"], ["on", "Always"], ["off", "Off"]]:
		var val: String = spec[0]
		var sb := _toggle(spec[1], Game.data.settings.get("story", "auto") == val, func(on: bool) -> void:
			if on:
				Game.data.settings.story = val, Vector2(230 if val == "auto" else 130, 56))
		sb.button_group = sgroup
		story_row.add_child(sb)
	box.add_child(_note("Story problems tell a fact as a little garden story (\"Biscuit plants 4 rows of tulips...\"). The picture stays hidden until she taps Show me, or gets one wrong. When she's ready means once she reaches × up to 10 with ×2, ×5, ×10, or + and − up to 20: one story per round at first, then two or three as she gets them right. Story Time on the menu is a whole round of them."))

	box.add_child(_heading("Options"))
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 12)
	box.add_child(opts)
	for spec in [["voice", "Read aloud"], ["sound", "Sounds"]]:
		var key: String = spec[0]
		opts.add_child(_toggle(spec[1], bool(Game.data.settings[key]), func(on: bool) -> void:
			Game.data.settings[key] = on, Vector2(250, 56)))

	box.add_child(_heading("Voice"))
	box.add_child(_voice_row())

	box.add_child(_heading("How she's doing"))
	box.add_child(_note(_progress_text()))

	box.add_child(_heading("Start over"))
	var reset := Game.button("Reset garden and progress", Color("#d1495b"), 26, Vector2(0, 60))
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func() -> void:
		if not _reset_armed:
			_reset_armed = true
			reset.text = "Tap again to erase everything"
			return
		Game.reset_garden()
		reset.text = "Garden reset"
		reset.disabled = true)
	box.add_child(reset)


func _voice_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var test := Game.button("Try it", Color("#ffb627"), 26, Vector2(130, 56))
	test.pressed.connect(func() -> void:
		Game.play("tap")
		Game.say(Game.SAMPLE_LINE, true))
	row.add_child(test)
	var note := _text("The voice is built into the game, so it sounds the same on every device.", 22,
		Color("#4a5a6a"))
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(note)
	return row


func _progress_text() -> String:
	var lines: Array = []
	lines.append("Rounds finished: %d    Problems solved: %d" % [int(Game.data.rounds), int(Game.data.solved)])
	var right := 0
	var wrong := 0
	var tricky: Array = []
	for k in Game.data.stats:
		var st: Dictionary = Game.data.stats[k]
		right += int(st.right)
		wrong += int(st.wrong)
		if int(st.wrong) > 0:
			tricky.append([int(st.wrong) - int(st.streak), k])
	if right + wrong > 0:
		lines.append("Right on the first try: %d%%" % roundi(100.0 * right / (right + wrong)))
	lines.append("Biscuit the cat: level %d of %d" % [Game.cat_level(), Cat.LEVEL_AT.size()])
	var lv: Dictionary = Game.data.adapt
	lines.append("Current level:  × rung %d of %d,  + up to %d,  − up to %d" % [int(lv.mul.level) + 1,
		Game.MUL_LADDER.size(), int(Game.data.settings.add_max), int(Game.data.settings.get("sub_max", 20))])
	var stars: Array = []
	for n in Game.data.settings.tables:
		stars.append("×%d: %d/3 stars" % [n, Game.table_stars(n)])
	if not stars.is_empty():
		lines.append("Stars:  " + "   ".join(stars))
	tricky.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var names: Array = []
	for i in mini(8, tricky.size()):
		var p := Game.problem_from_key(tricky[i][1])
		names.append(p.text)
	if not names.is_empty():
		lines.append("Tricky ones (they come back more often):  " + ",  ".join(names))
	return "\n".join(lines)


func _text(s: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _heading(s: String) -> Label:
	var l := _text(s, 30, Color("#6b4226"))
	l.custom_minimum_size = Vector2(0, 44)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


func _note(s: String) -> Label:
	var l := _text(s, 22, Color("#4a5a6a"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(800, 0)
	return l


func _toggle(text: String, on: bool, cb: Callable, min_size: Vector2) -> Button:
	var b := Game.button(text, Color("#00b894"), 24, min_size)
	b.toggle_mode = true
	b.button_pressed = on
	var off := Game.style(Color("#b8c2c8"), 20, 3, Color.WHITE)
	var yes := Game.style(Color("#00b894"), 20, 4, Color("#ffd23f"))
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", off)
	b.add_theme_stylebox_override("pressed", yes)
	b.add_theme_stylebox_override("hover_pressed", yes)
	b.toggled.connect(func(v: bool) -> void:
		Game.play("tap")
		cb.call(v))
	return b


func _choice(values: Array, current: int, cb: Callable, is_level := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for v in values:
		var b := _toggle(str(v), v == current, func(on: bool) -> void:
			if on:
				cb.call(v), Vector2(100, 56))
		b.button_group = group
		row.add_child(b)
		if is_level:
			_level_controls.append(b)
	return row
