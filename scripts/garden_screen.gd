extends Control
## Her own garden. Seeds earned from math are planted here: pick a flower or a thing,
## pick its colors, tap to plant. Drag anything to move it, dig things up (the seed
## comes back), or water everything to make it dance.

signal go_practice
signal go_settings

const TOOLBAR_H := 176.0
const HORIZON := 210.0
const MAX_ITEMS := 200
const HIT := {
	"pond": Vector2(55, 40), "tree": Vector2(48, 130), "fence": Vector2(42, 55),
	"bush": Vector2(34, 50), "stone": Vector2(26, 20), "butterfly": Vector2(24, 60),
}
const ICON_SCALE := {"tree": 0.4, "pond": 0.62, "fence": 0.7, "bush": 0.85, "bunny": 0.85}
const DECOR_DEFAULT_COLORS := {
	"butterfly": 9, "mushroom": 2, "stone": 11, "ladybug": 2, "bush": 9, "snail": 3,
	"fence": 5, "tree": 2, "bunny": 5, "pond": 8,
}

var tool := "flower"
var flower_kind := "daisy"
var decor_kind := ""
var petal_i := 0
var center_i := 0
var decor_i := 2

var t := 0.0
var _fx: Array = []  # per item: {born, wiggle}
var _parts: Array = []  # particles: {p, v, life, max, col, kind}
var _press_pos := Vector2.ZERO
var _press_item := -1
var _dragging := false
var _pressing := false
var _last_water := 0.0

var _seed_label: Label
var _grow_btn: Button
var _toast: Label
var _tool_btns: Dictionary = {}
var _options: Control
var _gear_hold: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in Game.data.items.size():
		_fx.append({"born": -10.0, "wiggle": -10.0})
	_build()
	_select_tool("flower")
	if Game.data.items.is_empty() and int(Game.data.rounds) == 0:
		_toast_msg("Pick a flower and a color, then tap the grass to plant!", 5.0)
		Game.say("Welcome to your garden! Pick a flower and a color, then tap the grass to plant it.")


func garden_rect() -> Rect2:
	return Rect2(30, HORIZON + 24, size.x - 60, size.y - TOOLBAR_H - HORIZON - 34)


func _item_pos(it: Dictionary) -> Vector2:
	var r := garden_rect()
	return r.position + Vector2(float(it.x) * r.size.x, float(it.y) * r.size.y)


func _item_scale(it: Dictionary) -> float:
	return lerpf(0.72, 1.25, float(it.y))


# ------------------------------------------------------------------ UI

func _build() -> void:
	# Seed counter.
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", Game.style(Color(1, 1, 1, 0.9), 32))
	Game.place(pill, Control.PRESET_TOP_LEFT, Vector2(20, 16), Vector2(150, 70))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pill.add_child(row)
	row.add_child(Doodle.make(func(ci: Control, _tt: float) -> void:
		Art.seed_icon(ci, Vector2(20, 34), 1.25), Vector2(46, 54)))
	_seed_label = Game.label(str(Game.data.seeds), 40, Color("#8a5a44"), Color.WHITE)
	row.add_child(_seed_label)

	# The big "go do math" button.
	_grow_btn = Game.button("Grow Seeds!", Color("#ff7a59"), 38)
	Game.place(_grow_btn, Control.PRESET_TOP_RIGHT, Vector2(-350, 16), Vector2(256, 84))
	_grow_btn.pressed.connect(func() -> void:
		Game.play("tap")
		go_practice.emit())
	add_child(_grow_btn)

	# Grown-ups' settings: press and hold.
	var gear := Game.button("", Color("#8fa3b3"), 24)
	Game.place(gear, Control.PRESET_TOP_RIGHT, Vector2(-70, 22), Vector2(54, 54))
	gear.add_child(Doodle.make(_draw_gear))
	gear.get_child(0).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gear.button_down.connect(func() -> void:
		_gear_hold = create_tween()
		_gear_hold.tween_interval(1.2)
		_gear_hold.tween_callback(func() -> void:
			Game.play("tap")
			go_settings.emit()))
	gear.button_up.connect(func() -> void:
		if _gear_hold and _gear_hold.is_running():
			_gear_hold.kill()
			_toast_msg("Grown-ups: press and hold for settings", 2.0))
	add_child(gear)

	# Toolbar.
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Game.style(Color("#fff8ec"), 30, 5, Color("#e6c79c")))
	Game.place(bar, Control.PRESET_BOTTOM_WIDE, Vector2(12, -TOOLBAR_H), Vector2(-24, TOOLBAR_H - 10))
	bar.offset_right = -12
	add_child(bar)

	var tools := GridContainer.new()
	tools.columns = 2
	tools.add_theme_constant_override("h_separation", 8)
	tools.add_theme_constant_override("v_separation", 8)
	Game.place(tools, Control.PRESET_TOP_LEFT, Vector2(14, 10), Vector2(220, 150))
	bar.add_child(tools)
	for spec in [["flower", "Flowers", Color("#ff5d8f")], ["decor", "Things", Color("#9b5de5")],
			["shovel", "Dig", Color("#a8714a")], ["water", "Water", Color("#4c9aff")]]:
		var b := Game.button(spec[1], spec[2], 22, Vector2(104, 70))
		var id: String = spec[0]
		b.pressed.connect(func() -> void:
			Game.play("tap")
			_select_tool(id))
		tools.add_child(b)
		_tool_btns[id] = b

	_options = Control.new()
	Game.place(_options, Control.PRESET_FULL_RECT, Vector2(244, 6), Vector2(-250, -12))
	_options.offset_right = -10
	_options.offset_bottom = -6
	bar.add_child(_options)

	_toast = Game.label("", 30, Color.WHITE, Color("#2b5c8a"))
	Game.place(_toast, Control.PRESET_TOP_WIDE, Vector2(0, 116), Vector2(0, 50))
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)


func _draw_gear(ci: Control, _tt: float) -> void:
	var c := ci.size / 2
	for i in 8:
		var a := TAU * i / 8
		Art.line(ci, c + Vector2(cos(a), sin(a)) * 10, c + Vector2(cos(a), sin(a)) * 17, Color.WHITE, 7)
	Art.circle(ci, c, 12, Color.WHITE)
	Art.circle(ci, c, 5, Color("#8fa3b3"))


func _select_tool(id: String) -> void:
	tool = id
	for k in _tool_btns:
		var b: Button = _tool_btns[k]
		var col: Color = (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		var st := Game.style(col, 28, 6 if k == id else 3, Color("#ffd23f") if k == id else Color(1, 1, 1, 0.7))
		b.add_theme_stylebox_override("normal", st)
		b.modulate = Color.WHITE if k == id else Color(1, 1, 1, 0.8)
	_rebuild_options()


func _rebuild_options() -> void:
	for c in _options.get_children():
		c.queue_free()
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	_options.add_child(box)
	match tool:
		"flower", "decor":
			var kinds := HBoxContainer.new()
			kinds.add_theme_constant_override("separation", 6)
			box.add_child(kinds)
			var list: Array = []
			for id in Game.data.unlocked:
				if Game.FLOWERS.has(id) == (tool == "flower"):
					list.append(id)
			if tool == "decor" and list.is_empty():
				box.add_child(_hint_label("Finish a round of Grow Seeds to unlock butterflies and more!"))
				return
			if tool == "decor" and not list.has(decor_kind):
				decor_kind = list[0]
				decor_i = DECOR_DEFAULT_COLORS.get(decor_kind, 2)
			for id in list:
				kinds.add_child(_kind_button(id))
			var locked := 0
			for id in Game.UNLOCK_ORDER:
				if not Game.data.unlocked.has(id) and Game.FLOWERS.has(id) == (tool == "flower"):
					locked += 1
			if locked > 0 and kinds.get_child_count() < 9:
				var q := Game.button("?", Color("#c4c9cc"), 34, Vector2(68, 76))
				q.pressed.connect(func() -> void:
					Game.play("tap")
					_toast_msg("Finish rounds of Grow Seeds to unlock %d more!" % locked, 2.5))
				kinds.add_child(q)
			if tool == "decor" and decor_kind == "pond":
				return  # ponds are always blue
			var swatches := HBoxContainer.new()
			swatches.add_theme_constant_override("separation", 4)
			box.add_child(swatches)
			for i in Game.PETAL_COLORS.size():
				swatches.add_child(_swatch(Game.PETAL_COLORS[i], i, "petal" if tool == "flower" else "decor"))
			if tool == "flower":
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(14, 0)
				swatches.add_child(gap)
				for i in Game.CENTER_COLORS.size():
					swatches.add_child(_swatch(Game.CENTER_COLORS[i], i, "center"))
		"shovel":
			box.add_child(_hint_label("Tap something to dig it up.\nYou get your seed back!"))
		"water":
			box.add_child(_hint_label("Tap or drag across your garden\nto water it. Watch it dance!"))


func _hint_label(text: String) -> Label:
	var l := Game.label(text, 28, Color("#6b4226"), Color.WHITE)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _kind_button(id: String) -> Button:
	var selected := (id == flower_kind) if tool == "flower" else (id == decor_kind)
	var b := Button.new()
	b.custom_minimum_size = Vector2(68, 76)
	b.focus_mode = Control.FOCUS_NONE
	var st := Game.style(Color("#ffe9c7") if selected else Color.WHITE, 22,
		5 if selected else 2, Color("#ffb627") if selected else Color("#e6c79c"))
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, st)
	var icon := Doodle.make(func(ci: Control, tt: float) -> void:
		var c := ci.size / 2
		if Game.FLOWERS.has(id):
			Art.flower_head(ci, id, c, 1.1, Game.PETAL_COLORS[petal_i], Game.CENTER_COLORS[center_i],
				sin(tt * 2) * 0.06 if selected else 0.0)
		else:
			var col: Color = Game.PETAL_COLORS[decor_i] if id == decor_kind else Game.PETAL_COLORS[DECOR_DEFAULT_COLORS.get(id, 2)]
			Art.item(ci, id, c + Vector2(0, 26), ICON_SCALE.get(id, 0.9), col, Color.WHITE, 1.0, tt))
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	b.pressed.connect(func() -> void:
		Game.play("tap")
		if tool == "flower":
			flower_kind = id
		else:
			decor_kind = id
			decor_i = DECOR_DEFAULT_COLORS.get(id, 2)
		Game.say(Game.NICE_NAMES[id])
		_rebuild_options())
	return b


func _swatch(col: Color, i: int, which: String) -> Button:
	var cur := petal_i if which == "petal" else (center_i if which == "center" else decor_i)
	var selected := cur == i
	var b := Button.new()
	var d := 42.0 if selected else 36.0
	b.custom_minimum_size = Vector2(d, d)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	var st := Game.style(col, int(d / 2), 5 if selected else 2, Color("#2b2d42") if selected else Color(1, 1, 1))
	st.shadow_size = 2
	st.content_margin_left = 0
	st.content_margin_right = 0
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, st)
	b.pressed.connect(func() -> void:
		Game.play("tap", 0.9 + i * 0.03)
		match which:
			"petal": petal_i = i
			"center": center_i = i
			_: decor_i = i
		_rebuild_options())
	return b


func _toast_msg(text: String, secs := 2.0) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var tw := _toast.create_tween()
	tw.tween_interval(secs)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_press_pos = event.position
			_press_item = _hit(event.position)
			_dragging = false
			if tool == "water":
				_water(event.position)
		else:
			_pressing = false
			if _dragging:
				_dragging = false
				Game.play("pop", 0.8)
				Game.save_data()
			elif _press_pos.distance_to(event.position) < 14:
				_tap(event.position)
	elif event is InputEventMouseMotion and _pressing:
		if tool == "water":
			_water(event.position)
			return
		if _press_item >= 0 and (_dragging or _press_pos.distance_to(event.position) > 14):
			_dragging = true
			var r := garden_rect()
			var p := (event.position as Vector2).clamp(r.position, r.end)
			var it: Dictionary = Game.data.items[_press_item]
			it.x = (p.x - r.position.x) / r.size.x
			it.y = (p.y - r.position.y) / r.size.y
			_fx[_press_item].wiggle = t


func _hit(p: Vector2) -> int:
	var best := -1
	var best_y := -1.0
	for i in Game.data.items.size():
		var it: Dictionary = Game.data.items[i]
		var base := _item_pos(it)
		var s := _item_scale(it)
		var ext: Vector2 = HIT.get(it.id, Vector2(26, 80)) * s
		var rect := Rect2(base.x - ext.x, base.y - ext.y, ext.x * 2, ext.y + 10 * s)
		if rect.has_point(p) and base.y > best_y:
			best = i
			best_y = base.y
	return best


func _tap(p: Vector2) -> void:
	match tool:
		"flower", "decor":
			if not garden_rect().has_point(p):
				return
			if tool == "decor" and decor_kind == "":
				return
			if int(Game.data.seeds) <= 0:
				Game.play("again")
				_toast_msg("Out of seeds! Tap Grow Seeds to get more.", 2.5)
				Game.say("Out of seeds! Tap Grow Seeds to get more.")
				Game.boing(_grow_btn, 0.25)
				return
			if Game.data.items.size() >= MAX_ITEMS:
				_toast_msg("Your garden is full! Dig some up to make room.", 2.5)
				return
			_plant(p)
		"shovel":
			var i := _hit(p)
			if i >= 0:
				_dig(i)


func _plant(p: Vector2) -> void:
	var r := garden_rect()
	var it := {
		"x": (p.x - r.position.x) / r.size.x,
		"y": (p.y - r.position.y) / r.size.y,
	}
	if tool == "flower":
		it.id = flower_kind
		it.c = Game.PETAL_COLORS[petal_i].to_html(false)
		it.m = Game.CENTER_COLORS[center_i].to_html(false)
	else:
		it.id = decor_kind
		it.c = Game.PETAL_COLORS[decor_i].to_html(false)
		it.m = "ffffff"
	Game.data.items.append(it)
	_fx.append({"born": t, "wiggle": -10.0})
	Game.data.seeds = int(Game.data.seeds) - 1
	_seed_label.text = str(Game.data.seeds)
	Game.play("plant", Game.rand().randf_range(0.9, 1.15))
	for k in 6:
		_spark(p + Vector2(0, -10), Color("#fff4a3"), "star")
	Game.save_data()


func _dig(i: int) -> void:
	var it: Dictionary = Game.data.items[i]
	var p := _item_pos(it)
	for k in 10:
		_spark(p + Vector2(0, -20), Color("#a8714a"), "dirt")
	Game.data.items.remove_at(i)
	_fx.remove_at(i)
	Game.data.seeds = int(Game.data.seeds) + 1
	_seed_label.text = str(Game.data.seeds)
	Game.play("remove")
	Game.save_data()


func _water(p: Vector2) -> void:
	for k in 3:
		_parts.append({
			"p": p + Vector2(Game.rand().randf_range(-20, 20), -60),
			"v": Vector2(Game.rand().randf_range(-40, 40), Game.rand().randf_range(80, 160)),
			"life": 0.6, "max": 0.6, "col": Color("#6cc4ff"), "kind": "drop",
		})
	if t - _last_water > 0.22:
		_last_water = t
		Game.play("water", Game.rand().randf_range(0.9, 1.2))
	for i in Game.data.items.size():
		if _item_pos(Game.data.items[i]).distance_to(p) < 90 and t - _fx[i].wiggle > 0.6:
			_fx[i].wiggle = t
			_spark(_item_pos(Game.data.items[i]) + Vector2(0, -60 * _item_scale(Game.data.items[i])),
				Color("#fff4a3"), "star")


func _spark(p: Vector2, col: Color, kind: String) -> void:
	var a := Game.rand().randf_range(0, TAU)
	_parts.append({
		"p": p, "v": Vector2(cos(a), sin(a) - 0.6) * Game.rand().randf_range(60, 180),
		"life": 0.7, "max": 0.7, "col": col, "kind": kind,
	})


# ------------------------------------------------------------------ drawing

func _process(delta: float) -> void:
	t += delta
	for p in _parts:
		p.life -= delta
		p.p += p.v * delta
		p.v.y += 300 * delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return p.life > 0.0)
	queue_redraw()


func _draw() -> void:
	Art.backdrop(self, size, t, HORIZON)
	_draw_sign()
	# A few grass tufts so the lawn isn't flat.
	var r := garden_rect()
	for i in 26:
		var gp := Vector2(fmod(i * 173.0, r.size.x) + r.position.x, fmod(i * 97.0, r.size.y) + r.position.y)
		for k in 3:
			Art.line(self, gp + Vector2(k * 5 - 5, 0), gp + Vector2(k * 7 - 7, -10), Color("#6ab04c"), 3)
	# Items, back to front.
	var order: Array = range(Game.data.items.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return float(Game.data.items[a].y) < float(Game.data.items[b].y))
	for i in order:
		var it: Dictionary = Game.data.items[i]
		var fx: Dictionary = _fx[i]
		var base := _item_pos(it)
		var s := _item_scale(it)
		var grow := clampf((t - float(fx.born)) / 0.7, 0.0, 1.0)
		var wt := t - float(fx.wiggle)
		var sway := sin(t * 1.6 + i * 1.3) * 0.04
		if wt < 1.0:
			sway += sin(wt * 18.0) * 0.25 * (1.0 - wt)
		if _dragging and i == _press_item:
			Art.ellipse(self, base, 34 * s, 10 * s, Color(1, 1, 0.6, 0.6))
		Art.item(self, it.id, base, s, Color(it.c), Color(it.m), grow, t + i, sway)
	# A friendly bee buzzing around.
	var bp := Vector2(size.x * 0.5 + sin(t * 0.37) * size.x * 0.35, r.position.y + 40 + sin(t * 0.83) * 60)
	Art.bee(self, bp, 1.1, Color("#ffd23f"), t)
	for p in _parts:
		var k: float = p.life / p.max
		var col: Color = p.col
		col.a = k
		match p.kind:
			"star":
				draw_colored_polygon(Art.star_pts(p.p, 9 * k + 3, 4 * k + 1.5), col)
			"drop":
				Art.ellipse(self, p.p, 3.5, 6, col)
			_:
				Art.circle(self, p.p, 5 * k + 2, col)


func _draw_sign() -> void:
	var gname: String = Game.data.settings.get("garden_name", "My Garden")
	var font := get_theme_default_font()
	var fs := 34
	var tw := font.get_string_size(gname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var c := Vector2(size.x / 2 - 40, 58)
	var w := tw + 50
	draw_rect(Rect2(c.x - w / 2 + 20, c.y + 20, 10, HORIZON - c.y - 10), Color("#8a5a44"))
	draw_rect(Rect2(c.x + w / 2 - 30, c.y + 20, 10, HORIZON - c.y - 10), Color("#8a5a44"))
	draw_style_box(Game.style(Color("#c98b4a"), 14, 4, Color("#8a5a44")), Rect2(c.x - w / 2, c.y - 28, w, 58))
	draw_string_outline(font, Vector2(c.x - tw / 2, c.y + 12), gname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		6, Color("#6b4226"))
	draw_string(font, Vector2(c.x - tw / 2, c.y + 12), gname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		Color("#fff4e0"))
