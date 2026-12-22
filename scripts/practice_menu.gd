extends Control
## Pick what to practise: flower rows (×), bees (+), bunny snacks (−), picnic share (÷), a mix,
## or one times table. Each times table shows 0-3 stars for how well she knows it.

signal go_garden
signal start_round(mode: String)

var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	Art.backdrop(self, size, t, 230)


func _build() -> void:
	var home := Game.button("Garden", Color("#59b84f"), 28)
	Game.place(home, Control.PRESET_TOP_LEFT, Vector2(20, 16), Vector2(150, 64))
	home.pressed.connect(func() -> void:
		Game.play("tap")
		go_garden.emit())
	add_child(home)

	var title := Game.label("What shall we grow today?", 52, Color.WHITE, Color("#2b5c8a"))
	Game.place(title, Control.PRESET_TOP_WIDE, Vector2(0, 92), Vector2(0, 70))
	title.offset_right = -150
	add_child(title)

	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 10)
	Game.place(cards, Control.PRESET_CENTER_TOP, Vector2(-500, 190), Vector2(1000, 280))
	add_child(cards)
	cards.add_child(_card("Flower Rows", "×", Color("#ff7a59"), "mul", _icon_mul))
	cards.add_child(_card("Busy Bees", "+", Color("#f0a500"), "add", _icon_add))
	cards.add_child(_card("Bunny Snacks", "−", Color("#4c9aff"), "sub", _icon_sub))
	cards.add_child(_card("Picnic Share", "÷", Color("#26a69a"), "div", _icon_div))
	cards.add_child(_card("Garden Mix", "× + − ÷" if Game.div_in_mix() else "× + −", Color("#9b5de5"), "mix", _icon_mix))
	cards.add_child(_card("Story Time", "Aa", Color("#e05297"), "story", _icon_story))

	# The scene's critters on the lawn along the bottom: tap them for fun.
	var critters := Critters.make_spots([Vector2(120, 760), Vector2(380, 762), Vector2(650, 760),
		Vector2(910, 762)], 1.15)
	add_child(critters)

	# Biscuit waves from on top of the last card.
	var cat := CatView.make(0.85)
	Game.place(cat, Control.PRESET_TOP_RIGHT, Vector2(-176, 60), Vector2(150, 136))
	add_child(cat)
	cat.react("wave", 2.6)
	critters.tapped.connect(func(_i: Dictionary) -> void: cat.react("happy", 1.6))
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_inside_tree():
			Game.say(Game.CAT_MENU[Game.rand().randi_range(0, Game.CAT_MENU.size() - 1)]))

	var sub := Game.label("Or practice one times table:", 32, Color.WHITE, Color("#2e7d32"))
	Game.place(sub, Control.PRESET_TOP_WIDE, Vector2(0, 500), Vector2(0, 44))
	add_child(sub)

	var tables := HBoxContainer.new()
	tables.alignment = BoxContainer.ALIGNMENT_CENTER
	tables.add_theme_constant_override("separation", 8)
	Game.place(tables, Control.PRESET_CENTER_TOP, Vector2(-490, 556), Vector2(980, 120))
	add_child(tables)
	var order: Array = Game.TABLE_ORDER.duplicate()
	order.sort()
	for n in order:
		tables.add_child(_table_button(n))


func _card(title: String, sign: String, col: Color, mode: String, icon: Callable) -> Button:
	var locked := mode == "story" and not Game.stories_ready()
	if locked:
		col = Color("#9aa5ad")
	var b := Game.button("", col, 30, Vector2(158, 280))
	b.add_theme_stylebox_override("normal", Game.style(col, 34, 6, Color.WHITE))
	var art := Doodle.make(icon)
	Game.place(art, Control.PRESET_TOP_WIDE, Vector2(0, 14), Vector2(0, 150))
	art.pivot_offset = Vector2(79, 75)
	art.scale = Vector2(0.84, 0.84)  # six cards: the pictures shrink a little to fit
	b.add_child(art)
	var s := Game.label(sign, 44 if sign.length() < 6 else 36, Color.WHITE, col.darkened(0.45))
	Game.place(s, Control.PRESET_BOTTOM_WIDE, Vector2(0, -118), Vector2(0, 54))
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(s)
	var l := Game.label(title, 22, Color.WHITE, col.darkened(0.45))
	Game.place(l, Control.PRESET_BOTTOM_WIDE, Vector2(0, -64), Vector2(0, 48))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	if locked:
		var lock := Doodle.make(func(ci: Control, _tt: float) -> void: _lock(ci, Vector2(ci.size.x - 26, 26)))
		lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
		b.pressed.connect(func() -> void:
			Game.play("again")
			Game.wobble(b)
			Game.say(Game.CAT_STORY_LOCKED))
		return b
	b.pressed.connect(func() -> void:
		Game.play("tap")
		start_round.emit(mode))
	return b


## A times table's tile: 0-3 stars for how many of its facts she knows fluently. With 3
## stars it sparkles and starts its Challenge; once won it turns gold with a crown.
func _table_button(n: int) -> Button:
	var open: bool = Game.data.settings.tables.has(n) or Game.is_champion(n)
	var champ := Game.is_champion(n)
	var ready := open and Game.challenge_ready(n)
	var col := Color("#9aa5ad")
	if champ:
		col = Color("#f4b400")
	elif ready:
		col = Color("#e8436b")
	elif open:
		col = Color("#00b894")
	var b := Game.button("", col, 34, Vector2(80, 112))
	var l := Game.label("×%d" % n, 32, Color.WHITE, col.darkened(0.45))
	Game.place(l, Control.PRESET_TOP_WIDE, Vector2(0, 12 if not ready else 4), Vector2(0, 50))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	var stars := Game.table_stars(n) if open else 0
	var deco := Doodle.make(func(ci: Control, tt: float) -> void:
		if not open:
			_lock(ci, Vector2(ci.size.x / 2, 20))
			return
		if ready:
			# "Challenge!" with sparkles dancing around the tile.
			var w := ci.size.x
			for k in 5:
				var a := tt * 1.6 + k * TAU / 5
				var sp := Vector2(w / 2 + cos(a) * w * 0.55, -30 + sin(a) * 52)
				Art.sprite(ci, "gold_star", sp, 0.5 + 0.2 * sin(tt * 5 + k), Art.pivot("gold_star", Vector2(0.5, 0.5)))
			var f := get_theme_default_font()
			var fs := 17
			ci.draw_string_outline(f, Vector2(0, 26), "Challenge!", HORIZONTAL_ALIGNMENT_CENTER, w, fs, 6,
				Color("#8a1538"))
			ci.draw_string(f, Vector2(0, 26), "Challenge!", HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color("#fff4a3"))
			return
		for i in 3:
			var c := Vector2(ci.size.x / 2 + (i - 1) * 24, 18)
			Art.sprite(ci, "gold_star", c, 0.86, Art.pivot("gold_star", Vector2(0.5, 0.5)), Color.WHITE,
				Color.WHITE, 0.0, Vector2.ONE, Rect2(), 1.0 if i < stars else 0.35)
		if champ:
			_crown(ci, Vector2(ci.size.x - 10, -76), 1.0 + 0.06 * sin(tt * 3)))
	Game.place(deco, Control.PRESET_BOTTOM_WIDE, Vector2(0, -40), Vector2(0, 36))
	b.add_child(deco)
	if ready:
		b.pressed.connect(func() -> void:
			Game.play("unlock")
			start_round.emit("champ:%d" % n))
	elif open:
		b.pressed.connect(func() -> void:
			Game.play("tap")
			start_round.emit("table:%d" % n))
	else:
		b.pressed.connect(func() -> void:
			Game.play("again")
			Game.wobble(b)
			Game.say(Game.line_locked_table(n)))
	return b


## A little gold crown (champion tiles).
func _crown(ci: Control, c: Vector2, k: float) -> void:
	var pts := PackedVector2Array()
	for v: Vector2 in [Vector2(-16, 10), Vector2(-16, -8), Vector2(-8, 0), Vector2(0, -12),
			Vector2(8, 0), Vector2(16, -8), Vector2(16, 10)]:
		pts.append(c + v * k)
	ci.draw_colored_polygon(pts, Color("#ffd23f"))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color("#9a6a00"), 2.5 * k, true)
	for v: Vector2 in [Vector2(-16, -8), Vector2(0, -12), Vector2(16, -8)]:
		ci.draw_circle(c + v * k, 3.2 * k, Color("#ff4d6d"))


func _lock(ci: Control, c: Vector2) -> void:
	Art.icon(ci, "lock", c, 30)


# Card pictures.
func _icon_mul(ci: Control, tt: float) -> void:
	var c := ci.size / 2
	for r in 3:
		for k in 3:
			Art.flower(ci, "daisy", c + Vector2((k - 1) * 46, (r - 1) * 44 + 36), 0.48,
				Color("#fff4e0"), Color("#ffd23f"), 1.0, sin(tt * 2 + k + r) * 0.06)


func _icon_add(ci: Control, tt: float) -> void:
	var c := ci.size / 2
	for i in 5:
		var p := c + Vector2((i % 3 - 1) * 54, (i / 3) * 52 - 26) + Vector2(sin(tt * 2 + i) * 4, cos(tt * 3 + i) * 4)
		Art.bee(ci, p, 1.2, Color("#ffd23f") if i < 3 else Color("#ff8fc0"), tt + i)


func _icon_sub(ci: Control, tt: float) -> void:
	var c := ci.size / 2
	for i in 3:
		Art.carrot(ci, c + Vector2(-60 + i * 34, -20), 1.1, 1.0 if i == 2 else 0.0)
	Art.bunny(ci, c + Vector2(40, 64), 1.5, Color("#f4efe9"), fmod(tt * 0.8, 1.0))


func _icon_div(ci: Control, tt: float) -> void:
	var c := ci.size / 2 + Vector2(0, 20)
	# Two bunnies, each with a plate of three strawberries: shared fairly.
	for side in [-1, 1]:
		var pc := c + Vector2(side * 36, 0)
		Art.bunny(ci, pc + Vector2(0, 6), 0.8, Color("#f4efe9"), fmod(tt * 0.7 + (0.5 if side > 0 else 0.0), 1.0) * 0.3)
		Art.ellipse(ci, pc + Vector2(0, 14), 34, 14, Color("#f48fb1"))
		Art.ellipse(ci, pc + Vector2(0, 12), 30, 11, Color.WHITE)
		for k in 3:
			Art.sprite(ci, "picnic_berry", pc + Vector2((k - 1) * 15, 8 + sin(tt * 3 + k) * 1.5), 0.45,
				Art.pivot("picnic_berry", Vector2(0.5, 0.5)))
	Art.sprite(ci, "picnic_berry", c + Vector2(0, -58 + sin(tt * 2) * 4), 0.7,
		Art.pivot("picnic_berry", Vector2(0.5, 0.5)))


func _icon_mix(ci: Control, tt: float) -> void:
	var c := ci.size / 2
	Art.flower(ci, "tulip", c + Vector2(-50, 60), 1.0, Color("#ff5d8f"), Color("#ffd23f"), 1.0, sin(tt * 2) * 0.06)
	Art.bee(ci, c + Vector2(30, -30) + Vector2(sin(tt * 2) * 6, 0), 1.3, Color("#ffd23f"), tt)
	Art.carrot(ci, c + Vector2(50, 30), 1.2)


func _icon_story(ci: Control, tt: float) -> void:
	var c := ci.size / 2 + Vector2(0, 20)
	# An open storybook with a flower and a bee popping out.
	var page := Color("#fffaf0")
	var edge := Color("#8a5a44")
	for side in [-1, 1]:
		var pts := PackedVector2Array([c + Vector2(0, -34), c + Vector2(side * 66, -44),
			c + Vector2(side * 66, 30), c + Vector2(0, 40)])
		ci.draw_colored_polygon(pts, page)
		var outline := pts.duplicate()
		outline.append(pts[0])
		ci.draw_polyline(outline, edge, 3.0)
		for k in 3:
			var y := -22 + k * 16
			ci.draw_line(c + Vector2(side * 12, y), c + Vector2(side * 54, y - 6), Color(0.55, 0.4, 0.3, 0.5), 2.0)
	Art.flower(ci, "tulip", c + Vector2(-30, -40), 0.42, Color("#ff5d8f"), Color("#ffd23f"), 1.0, sin(tt * 2) * 0.08)
	Art.bee(ci, c + Vector2(34 + sin(tt * 2) * 6, -66 + cos(tt * 3) * 5), 1.0, Color("#ffd23f"), tt)
