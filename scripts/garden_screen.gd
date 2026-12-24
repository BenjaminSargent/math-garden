extends Control
## Her garden. Each page is either a coloring-book picture (a dotted outline on the lawn
## that she "colors in" with flowers) or the Free Garden. Seeds earned from math are
## planted here: pick a flower or a thing, its size and colors, and tap to plant.
## Drag anything to move it, dig things up (the seed comes back), or water to make it dance.
## Filling in a picture finishes it and unlocks the next one.

signal go_practice
signal go_settings

const TOOLBAR_H := 176.0
const HORIZON := 170.0
const MAX_ITEMS := 300
const HIT := {
	"pond": Vector2(55, 40), "tree": Vector2(48, 130), "fence": Vector2(42, 55),
	"bush": Vector2(34, 50), "stone": Vector2(26, 20), "butterfly": Vector2(24, 60),
}
const ICON_SCALE := {"tree": 0.4, "pond": 0.62, "fence": 0.7, "bush": 0.85, "bunny": 0.85}
const DECOR_DEFAULT_COLORS := {
	"butterfly": 9, "mushroom": 2, "stone": 11, "ladybug": 2, "bush": 9, "snail": 3,
	"fence": 5, "tree": 2, "bunny": 5, "pond": 8,
}
## How far above its base (in item scale units) a flower's head sits.
const FLOWER_HEAD := 62.0
const DECOR_HEAD := 24.0
## Picture pages use short stems so the flower heads do the coloring.
const PICTURE_STEM := 0.4
## Room above a paint-by-number picture for its key.
const KEY_H := 54.0

var tool := "flower"
var flower_kind := "daisy"
var decor_kind := ""
var petal_i := 0
var center_i := 0
var decor_i := 2
var size_i := 1
## How a tap plants flowers: one, a bunch (seed bag) or painted with the flower brush.
var plant_mode := "one"

var t := 0.0
var _fx: Array = []  # per item: {born, wiggle}
var _parts: Array = []  # particles: {p, v, life, max, col, kind}
var _press_pos := Vector2.ZERO
var _press_item := -1
var _grab := Vector2.ZERO
var _dragging := false
var _pressing := false
var _last_water := 0.0
var _coverage := 0.0
## Paint by number: how much of each region holds the right flowers (0..1).
var _part_frac: Array = []
var _skip_release := false
var _last_wrong := -100.0
var _coverage_dirty := true

var _seed_label: Label
var _grow_btn: Button
var _toast: Label
var _tool_btns: Dictionary = {}
var _options: Control
var _gear_hold: Tween
var _overlay: Control
var _update_btn: Button
var _cat: CatView
var _critters: Critters
var _wardrobe_tab := "head"
var _plan_btn: Button
var _over_btn: Button
var _plan_until := -10.0
var _plan_pts: Array = []
var _painting := false
var _last_paint := Vector2.ZERO
var _plants_since_chat := 0
var _last_chat := -100.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func() -> void: _coverage_dirty = true)
	_reset_fx()
	_build()
	_select_tool("flower")
	_greet()
	_start_update_checks()


func _reset_fx() -> void:
	_fx.clear()
	for i in Game.items().size():
		_fx.append({"born": -10.0, "wiggle": -10.0})
	_coverage_dirty = true


func _greet() -> void:
	var page: String = Game.data.page
	if not bool(Game.data.cat.met):
		Game.data.cat.met = true
		Game.cat_new_rewards()  # anything she has already earned goes straight on
		Game.save_data()
		_cat.react("wave", 4.0)
		_cat.bubble(Game.CAT_HELLO, 4.5)
		Game.say([Game.CAT_HELLO, Game.CAT_TAP_ME])
		get_tree().create_timer(4.6).timeout.connect(func() -> void:
			if is_inside_tree():
				_cat.bubble(Game.CAT_TAP_ME, 3.0))
		return
	if page == "free":
		if Game.items().is_empty():
			_toast_msg("Pick a flower and a color, then tap the grass to plant!", 4.0)
	elif Game.items().is_empty() and Pictures.is_pbn(page):
		_toast_msg("Paint by number! Plant the right flower on each number.", 5.0)
		Game.say(Game.line_pbn_start(Pictures.NAMES[page]))
	elif Game.items().is_empty():
		var nm: String = Pictures.NAMES[page]
		_toast_msg("Color in the %s with flowers! Tap inside the dotted lines." % nm, 4.5)
		Game.say(Game.line_picture_start(nm))


func is_picture() -> bool:
	return Game.data.page != "free"


func stem() -> float:
	return PICTURE_STEM if is_picture() else 1.0


## The lawn area for a page (the current one by default).
func garden_rect(page := "") -> Rect2:
	if page == "":
		page = Game.data.page
	var top := HORIZON + 24 + (KEY_H if Pictures.is_pbn(page) else 0.0)
	return Rect2(30, top, size.x - 60, size.y - TOOLBAR_H - top - 10)


func is_pbn() -> bool:
	return Pictures.is_pbn(Game.data.page)


func _item_pos(it: Dictionary) -> Vector2:
	var r := garden_rect()
	return r.position + Vector2(float(it.x) * r.size.x, float(it.y) * r.size.y)


func _depth_scale(y_frac: float) -> float:
	return lerpf(0.72, 1.25, y_frac)


func _item_scale(it: Dictionary) -> float:
	return _depth_scale(float(it.y)) * float(it.get("z", 1.0))


## Where an item's color shows: the flower head, or the middle of a thing.
func _head_pos(it: Dictionary) -> Vector2:
	var lift := FLOWER_HEAD * stem() if Game.FLOWERS.has(it.id) else DECOR_HEAD
	return _item_pos(it) + Vector2(0, -lift * _item_scale(it))


## Roughly the visible size of a flower head (used to measure coloring).
func _head_radius(it: Dictionary) -> float:
	return (24.0 if Game.FLOWERS.has(it.id) else 20.0) * _item_scale(it)


# ------------------------------------------------------------------ UI

func _build() -> void:
	# Now and then one of the scene's critters ambles along the horizon: tap it!
	_critters = Critters.make_wander(HORIZON + 8, 0.95)
	add_child(_critters)
	_critters.tapped.connect(func(_i: Dictionary) -> void: _cat.react("happy", 1.6))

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

	# The picture book.
	var pics := Game.button("Pictures", Color("#9b5de5"), 28)
	Game.place(pics, Control.PRESET_TOP_LEFT, Vector2(182, 16), Vector2(170, 70))
	pics.pressed.connect(func() -> void:
		Game.play("tap")
		_open_picker())
	add_child(pics)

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

	var quiet := Game.quiet_button()
	Game.place(quiet, Control.PRESET_TOP_RIGHT, Vector2(-70, 108), Vector2(54, 54))
	add_child(quiet)

	# Scenery: pick any scene she's unlocked (a new one comes with each finished picture).
	var scen := Game.button("", Color("#59b84f"), 24)
	var scen_icon := Doodle.make(func(ci: Control, _tt: float) -> void:
		var c := ci.size / 2
		Art.circle(ci, c + Vector2(9, -9), 6, Color("#ffd23f"))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 12), c + Vector2(-5, -6),
			c + Vector2(3, 4), c + Vector2(9, -2), c + Vector2(17, 12)]), Color.WHITE))
	scen_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scen_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scen.add_child(scen_icon)
	Game.place(scen, Control.PRESET_TOP_RIGHT, Vector2(-132, 108), Vector2(54, 54))
	scen.pressed.connect(func() -> void:
		Game.play("tap")
		_open_scenery())
	add_child(scen)

	# Toolbar.
	var bar := Panel.new()
	var bar_st := Game.style(Color("#fff7e6"), 30, 5, Color("#ecd1a6"), 6, 6, Color("#e2c08e"))
	bar.add_theme_stylebox_override("panel", bar_st)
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
	Game.place(_toast, Control.PRESET_TOP_WIDE, Vector2(0, 142), Vector2(0, 46))
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)

	# Biscuit, on the lawn by the toolbar. Tap her to see her things.
	_cat = CatView.make(0.92, true)
	Game.place(_cat, Control.PRESET_BOTTOM_LEFT, Vector2(6, -TOOLBAR_H - 146), Vector2(140, 142))
	_cat.tapped.connect(func() -> void:
		Game.play("pop")
		_open_wardrobe())
	add_child(_cat)

	# Her garden plan (a tool she earns) sparkles where flowers are still needed.
	_plan_btn = Game.button("Plan", Color("#00b894"), 24)
	Game.place(_plan_btn, Control.PRESET_BOTTOM_LEFT, Vector2(150, -TOOLBAR_H - 66), Vector2(100, 54))
	_plan_btn.pressed.connect(_use_plan)
	add_child(_plan_btn)
	_refresh_plan_btn()

	# Start an unfinished picture over (asks first).
	_over_btn = Game.button("Start Over", Color("#a8714a"), 22)
	Game.place(_over_btn, Control.PRESET_TOP_RIGHT, Vector2(-148, 172), Vector2(132, 46))
	_over_btn.pressed.connect(func() -> void:
		Game.play("tap")
		_ask_start_over())
	add_child(_over_btn)
	_over_btn.visible = can_start_over()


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
		var col: Color = b.get_theme_stylebox("normal").get_meta("bg_color")
		var st := Game.style(col, 28, 6 if k == id else 3, Color("#ffd23f") if k == id else Color(1, 1, 1, 0.7))
		b.add_theme_stylebox_override("normal", st)
		b.modulate = Color.WHITE if k == id else Color(1, 1, 1, 0.8)
	_rebuild_options()
	_update_cat_tool()


## What Biscuit holds follows the tool she's using.
func _update_cat_tool() -> void:
	if _cat == null:
		return
	if t < _plan_until:
		_cat.tool = "plan"
		return
	match tool:
		"flower":
			_cat.tool = {"one": "trowel", "bunch": "seedbag", "brush": "brush"}[plant_mode]
		"shovel": _cat.tool = "trowel"
		"water": _cat.tool = "can"
		_: _cat.tool = ""


func _rebuild_options() -> void:
	for c in _options.get_children():
		c.queue_free()
	var outer := HBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 10)
	_options.add_child(outer)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	outer.add_child(box)
	match tool:
		"flower", "decor":
			var kinds := HBoxContainer.new()
			kinds.add_theme_constant_override("separation", 5)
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
				var q := Game.button("?", Color("#c4c9cc"), 34, Vector2(60, 76))
				q.pressed.connect(func() -> void:
					Game.play("tap")
					_toast_msg("Finish rounds of Grow Seeds to unlock %d more!" % locked, 2.5))
				kinds.add_child(q)
			var modes := _modes() if tool == "flower" else ["one"]
			var tight := modes.size() > 1
			if not (tool == "decor" and decor_kind == "pond"):  # ponds are always blue
				var swatches := HBoxContainer.new()
				swatches.add_theme_constant_override("separation", 3 if tight else 4)
				box.add_child(swatches)
				for i in Game.PETAL_COLORS.size():
					swatches.add_child(_swatch(Game.PETAL_COLORS[i], i, "petal" if tool == "flower" else "decor", tight))
				if tool == "flower":
					var gap := Control.new()
					gap.custom_minimum_size = Vector2(12, 0)
					swatches.add_child(gap)
					for i in Game.CENTER_COLORS.size():
						swatches.add_child(_swatch(Game.CENTER_COLORS[i], i, "center", tight))
			outer.add_child(_size_column())
			if tight:
				outer.add_child(_modes_column(modes))
		"shovel":
			if _page_locked():
				box.add_child(_hint_label("This picture is finished!\nDrag things to move them."))
			else:
				box.add_child(_hint_label("Tap something to dig it up.\nYou get your seed back!"))
		"water":
			box.add_child(_hint_label("Tap or drag across your garden\nto water it. Watch it dance!"))


## Small / medium / big (and giant, with the wheelbarrow) buttons, each showing a flower that size.
func _size_column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var sizes := Game.sizes()
	if size_i >= sizes.size():
		size_i = 1
	for i in sizes.size():
		var selected := i == size_i
		var b := Button.new()
		b.custom_minimum_size = Vector2(58, 46 if sizes.size() <= 3 else 34)
		b.focus_mode = Control.FOCUS_NONE
		var st := Game.style(Color("#ffe9c7") if selected else Color.WHITE, 16,
			4 if selected else 2, Color("#ffb627") if selected else Color("#e6c79c"), 2)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, st)
		var z: float = sizes[i]
		var icon := Doodle.make(func(ci: Control, tt: float) -> void:
			var col_p: Color = Game.PETAL_COLORS[petal_i] if tool == "flower" else Game.PETAL_COLORS[decor_i]
			if z > 1.5:
				Cat.wheelbarrow(ci, ci.size / 2 + Vector2(0, 14), 0.5, tt)
				return
			Art.flower_head(ci, "daisy", ci.size / 2, minf(0.42 * z + 0.12, ci.size.y / 70.0), col_p,
				Game.CENTER_COLORS[center_i]))
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(icon)
		b.pressed.connect(func() -> void:
			Game.play("tap", 1.3 - i * 0.2)
			size_i = i
			Game.say(Game.SIZE_WORDS[i])
			_rebuild_options())
		col.add_child(b)
	return col


## Planting styles she has tools for.
func _modes() -> Array:
	var out := ["one"]
	if Game.cat_has("seedbag"):
		out.append("bunch")
	if Game.cat_has("brush"):
		out.append("brush")
	if not out.has(plant_mode):
		plant_mode = "one"
	return out


## One flower / a bunch (seed bag) / paint (flower brush).
func _modes_column(modes: Array) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var names := {"one": "", "bunch": "Seed Bag", "brush": "Flower Brush"}
	for m: String in modes:
		var selected := m == plant_mode
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 46)
		b.focus_mode = Control.FOCUS_NONE
		var st := Game.style(Color("#d9f5ec") if selected else Color.WHITE, 16,
			4 if selected else 2, Color("#00b894") if selected else Color("#e6c79c"), 2)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, st)
		var icon := Doodle.make(func(ci: Control, tt: float) -> void:
			var spec: Array = {"one": ["trowel", Vector2(0, -14), 0.62],
				"bunch": ["seedbag", Vector2(0, -18), 0.68], "brush": ["brush", Vector2(-4, 8), 0.62]}[m]
			Cat.draw_tool(ci, spec[0], ci.size / 2 + spec[1], spec[2], tt))
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(icon)
		b.pressed.connect(func() -> void:
			Game.play("tap")
			plant_mode = m
			if names[m] != "":
				Game.say(names[m])
			_rebuild_options()
			_update_cat_tool())
		col.add_child(b)
	return col


func _hint_label(text: String) -> Label:
	var l := Game.label(text, 28, Color("#6b4226"), Color.WHITE)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _kind_button(id: String) -> Button:
	var selected := (id == flower_kind) if tool == "flower" else (id == decor_kind)
	var b := Button.new()
	b.custom_minimum_size = Vector2(60, 76)
	b.focus_mode = Control.FOCUS_NONE
	var st := Game.style(Color("#ffe9c7") if selected else Color.WHITE, 22,
		5 if selected else 2, Color("#ffb627") if selected else Color("#e6c79c"))
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, st)
	var icon := Doodle.make(func(ci: Control, tt: float) -> void:
		var c := ci.size / 2
		if Game.FLOWERS.has(id):
			Art.flower_head(ci, id, c, 1.0, Game.PETAL_COLORS[petal_i], Game.CENTER_COLORS[center_i],
				sin(tt * 2) * 0.06 if selected else 0.0)
		else:
			var col: Color = Game.PETAL_COLORS[decor_i] if id == decor_kind else Game.PETAL_COLORS[DECOR_DEFAULT_COLORS.get(id, 2)]
			Art.item(ci, id, c + Vector2(0, 26), ICON_SCALE.get(id, 0.85), col, Color.WHITE, 1.0, tt))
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


func _swatch(col: Color, i: int, which: String, tight := false) -> Button:
	var cur := petal_i if which == "petal" else (center_i if which == "center" else decor_i)
	var selected := cur == i
	var b := Button.new()
	var d := (37.0 if selected else 31.0) if tight else (40.0 if selected else 34.0)
	b.custom_minimum_size = Vector2(d, d)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	var st := Game.style(col, int(d / 2), 5 if selected else 2, Color("#2b2d42") if selected else Color(1, 1, 1), 2)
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


# ------------------------------------------------------------------ updates

## On the web, look for a newer published version now and every few minutes.
## If there is one, show a button that reloads the page into it.
func _start_update_checks() -> void:
	_update_btn = Game.button("New version! Tap to update", Color("#00b894"), 22)
	Game.place(_update_btn, Control.PRESET_TOP_RIGHT, Vector2(-350, 106), Vector2(330, 52))
	_update_btn.visible = false
	_update_btn.pressed.connect(func() -> void:
		Game.save_data()
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.location.reload()"))
	add_child(_update_btn)
	if not OS.has_feature("web"):
		return
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			return
		var info: Variant = JSON.parse_string(body.get_string_from_utf8())
		if info is Dictionary and str(info.get("version", "")) not in ["", Game.version()]:
			_update_btn.visible = true)
	var check := func() -> void:
		if req.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			var url: String = str(JavaScriptBridge.eval(
				"new URL('version.json', window.location.href).href", true))
			req.request("%s?t=%d" % [url, Time.get_unix_time_from_system()])
	check.call()
	var timer := Timer.new()
	timer.wait_time = 300.0
	timer.autostart = true
	timer.timeout.connect(check)
	add_child(timer)


# ------------------------------------------------------------------ picture book

func _open_picker(book := "") -> void:
	if book == "":
		if Pictures.PAINT_ORDER.has(Game.data.page) or Game.picture_unlocked(Pictures.PAINT_ORDER[0]):
			book = "paint"
		elif Pictures.is_pbn(Game.data.page) or Game.data.pictures_done.has(Pictures.ORDER[-1]):
			book = "pbn"
		else:
			book = "color"
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.3, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_overlay())
	_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 36, 6, Color("#c77dff")))
	_overlay.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 16)
	box.add_child(tabs)
	for b in [["color", "Coloring Book", Color("#9b5de5")], ["pbn", "Paint by Number", Color("#ff7a59")],
			["paint", "Famous Paintings", Color("#d4a017")]]:
		var on: bool = b[0] == book
		var tb := Game.button(b[1], b[2] if on else Color("#c4c9cc"), 26, Vector2(270, 64))
		tb.modulate = Color.WHITE if on else Color(1, 1, 1, 0.85)
		var which: String = b[0]
		tb.pressed.connect(func() -> void:
			if which != book:
				Game.play("tap")
				_open_picker(which))
		tabs.add_child(tb)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	box.add_child(grid)
	var ids: Array = {"color": ["free"] + Pictures.ORDER, "pbn": Pictures.PBN_ORDER,
		"paint": Pictures.PAINT_ORDER}[book]
	for id in ids:
		grid.add_child(_picture_card(id))
	var close := Game.button("Close", Color("#8fa3b3"), 28, Vector2(180, 60))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		Game.play("tap")
		_close_overlay())
	box.add_child(close)
	await get_tree().process_frame
	if is_instance_valid(card):
		card.position = (size - card.size) / 2.0


func _close_overlay() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _picture_card(id: String) -> Button:
	var open := Game.picture_unlocked(id)
	var done: bool = Game.data.pictures_done.has(id)
	var current: bool = id == Game.data.page
	var b := Button.new()
	b.custom_minimum_size = Vector2(210, 128)
	b.focus_mode = Control.FOCUS_NONE
	var bg := Color.WHITE if open else Color("#e3e6e8")
	var st := Game.style(bg, 20, 6 if current else 3, Color("#ffb627") if current else Color("#d9c8ef"))
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, st)
	var thumb := Doodle.make(func(ci: Control, _tt: float) -> void:
		var area := Rect2(10, 8, ci.size.x - 20, ci.size.y - 44)
		ci.draw_style_box(Game.style(Color("#8fd16a") if open else Color("#c9d0d4"), 10), area)
		if not open:
			var c := area.get_center()
			ci.draw_arc(c + Vector2(0, -6), 11, PI, TAU, 12, Color.WHITE, 5, true)
			ci.draw_rect(Rect2(c + Vector2(-15, -6), Vector2(30, 22)), Color.WHITE)
			return
		var xf := Pictures.fit(area.grow(-4))
		if id != "free":
			Pictures.draw_template(ci, id, xf, done, 0.0, 0.45)
		_draw_thumb_items(ci, id, area.grow(-4), xf)
		if done:
			Art.icon(ci, "gold_star", Vector2(ci.size.x - 22, 20), 34))
	thumb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(thumb)
	var l := Game.label(Pictures.NAMES[id] if open else "Locked", 22,
		Color("#6b4226") if open else Color("#8a949a"), Color.WHITE)
	Game.place(l, Control.PRESET_BOTTOM_WIDE, Vector2(0, -38), Vector2(0, 34))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(func() -> void:
		if not open:
			Game.play("again")
			Game.wobble(b)
			_toast_msg("Finish the picture before it to unlock this one!", 2.5)
			return
		Game.play("pop")
		_switch_page(id))
	return b


## Little colored dots for what's planted on a page, drawn into a thumbnail.
func _draw_thumb_items(ci: CanvasItem, id: String, area: Rect2, xf: Transform2D) -> void:
	var list: Array = Game.data.pages.get(id, [])
	var cur := garden_rect()
	var gr := garden_rect(id)
	var to_design := Pictures.fit(gr).affine_inverse()
	for it: Dictionary in list:
		var head := gr.position + (_head_pos(it) - cur.position) / cur.size * gr.size
		var p: Vector2
		if id == "free":
			p = area.position + (head - gr.position) / gr.size * area.size
		else:
			p = xf * (to_design * head)
		var r := _head_radius(it) * (area.size.x / gr.size.x) * 0.8
		Art.circle(ci, p, maxf(1.5, r), Color(it.c))


func _switch_page(id: String) -> void:
	_close_overlay()
	Game.set_page(id)
	_reset_fx()
	for i in _fx.size():
		_fx[i].born = t + i * 0.01  # everything springs up again
	_plan_until = -10.0
	_refresh_plan_btn()
	_greet()
	if id == "free":
		_toast_msg(Game.data.settings.get("garden_name", "My Garden"), 2.0)


# ------------------------------------------------------------------ Biscuit's things

## Biscuit's wardrobe: her level, what she can wear (tap to put on or take off)
## and her garden tools (tap to hear what they do). Locked ones show their level.
## Every scene, unlocked ones to tap; the rest come one per finished picture.
func _open_scenery() -> void:
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.3, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_overlay())
	_overlay.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 36, 6, Color("#59b84f")))
	_overlay.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	box.add_child(Game.label("Scenery", 46, Color("#3f8f3a"), Color.WHITE))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for id: String in Scenery.ORDER:
		grid.add_child(_scenery_card(id))
	var hint := Game.label("Finish a picture to unlock new scenery!", 22, Color("#2b4a6b"), Color.WHITE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var close := Game.button("Close", Color("#8fa3b3"), 28, Vector2(180, 60))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		Game.play("tap")
		_close_overlay())
	box.add_child(close)
	await get_tree().process_frame
	if is_instance_valid(card):
		card.position = (size - card.size) / 2.0


func _scenery_card(id: String) -> Button:
	var open: bool = Game.data.themes.has(id)
	var current := id == Scenery.current()
	var b := Button.new()
	b.custom_minimum_size = Vector2(168, 150)
	b.focus_mode = Control.FOCUS_NONE
	var edge := Color("#ffb627") if current else Color("#e6c79c")
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, Game.style(Color.WHITE, 18, 6 if current else 3, edge))
	var pic := Doodle.make(func(ci: Control, tt: float) -> void:
		if open:
			Scenery.draw(ci, ci.size, tt, ci.size.y * 0.62, id)
		else:
			ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color("#d5dbe0"))
			Art.icon(ci, "lock", ci.size / 2, 40))
	pic.clip_contents = true
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.place(pic, Control.PRESET_TOP_WIDE, Vector2(8, 8), Vector2(0, 100))
	pic.offset_right = -8
	b.add_child(pic)
	var l := Game.label(Scenery.scene_name(id) if open else "?", 19, Color("#2b4a6b"), Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.place(l, Control.PRESET_BOTTOM_WIDE, Vector2(0, -42), Vector2(0, 36))
	b.add_child(l)
	b.pressed.connect(func() -> void:
		if not open:
			Game.play("again")
			Game.wobble(b)
			Game.say(Game.CAT_SCENERY_LOCKED)
			return
		Game.play("pop")
		Game.data.theme = id
		Game.save_data()
		_cat.react("cheer", 2.0)
		Game.say(Scenery.scene_name(id))
		_open_scenery())
	return b


func _open_wardrobe(greet := true) -> void:
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.3, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_overlay())
	_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 36, 6, Color("#ff8cc6")))
	_overlay.add_child(card)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	card.add_child(cols)

	# Left: Biscuit herself, her level and how far to the next one.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)
	var big := CatView.make(1.55)
	big.custom_minimum_size = Vector2(250, 290)
	big.bubble_side = 1.0
	left.add_child(big)
	var lv := Game.cat_level()
	left.add_child(Game.label("Biscuit · Level %d" % lv, 30, Color("#e0609f"), Color.WHITE))
	var solved := int(Game.data.solved)
	var nxt := Cat.next_level_at(lv)
	var from: int = Cat.levels()[lv - 1]
	var frac := 1.0 if nxt < 0 else clampf(float(solved - from) / float(nxt - from), 0.0, 1.0)
	left.add_child(Doodle.make(func(ci: Control, _tt: float) -> void:
		var r := Rect2(Vector2(10, 4), Vector2(ci.size.x - 20, 26))
		ci.draw_style_box(Game.style(Color("#f1e4d0"), 13), r)
		if frac > 0.03:
			var f := Game.style(Color("#ff8cc6"), 10, 0, Color.WHITE, 0)
			ci.draw_style_box(f, Rect2(r.position + Vector2(4, 4), Vector2((r.size.x - 8) * frac, 18)))
		Art.icon(ci, "gold_star", r.end + Vector2(-2, -13), 34), Vector2(250, 34)))
	var more := "Top level! Master gardener!" if nxt < 0 \
		else "Solve %d more for level %d!" % [nxt - solved, lv + 1]
	var more_l := Game.label(more, 20, Color("#6b4226"), Color.WHITE)
	more_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	more_l.custom_minimum_size = Vector2(250, 0)
	left.add_child(more_l)

	# Right: everything she can earn.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)
	right.add_child(Game.label("Biscuit's Things", 40, Color("#e0609f"), Color.WHITE))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	right.add_child(tabs)
	for tab: Dictionary in Cat.TABS:
		tabs.add_child(_wardrobe_tab_button(tab))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	right.add_child(grid)
	if _wardrobe_tab == "outfit":
		for c: Dictionary in Cat.CHAMP:
			grid.add_child(_reward_tile(Cat.champ(Cat.champ_id(c.table)), big))
	for r: Dictionary in Cat.rewards_in_order():
		if r.get("slot", "tool") == _wardrobe_tab:
			grid.add_child(_reward_tile(r, big))
	var close := Game.button("Close", Color("#8fa3b3"), 28, Vector2(180, 60))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		Game.play("tap")
		_close_overlay())
	right.add_child(close)

	if greet:
		big.react("wave", 2.5)
		Game.say(Game.CAT_MY_THINGS)
	else:
		big.react("happy", 1.2)
	await get_tree().process_frame
	if is_instance_valid(card):
		card.position = (size - card.size) / 2.0


## One tab of the wardrobe (Hats, Bows, Glasses...).
func _wardrobe_tab_button(tab: Dictionary) -> Button:
	var on: bool = tab.slot == _wardrobe_tab
	var b := Button.new()
	b.custom_minimum_size = Vector2(80, 84)
	b.focus_mode = Control.FOCUS_NONE
	var gold: bool = tab.slot == "outfit"
	var st := Game.style(Color("#fff1c2") if gold else (Color("#ffe3f1") if on else Color.WHITE), 18,
		4 if on else 3, Color("#f4b400") if gold else (Color("#ff8cc6") if on else Color("#e6c79c")))
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, st)
	var icon_id: String = tab.icon
	var icon := Doodle.make(func(ci: Control, tt: float) -> void:
		Cat.reward_icon(ci, icon_id, Vector2(ci.size.x / 2, 28), 0.52, tt if on else 0.0))
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	var l := Game.label(tab.name, 15,
		Color("#c2407f") if on else Color("#6b4226"), Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.place(l, Control.PRESET_BOTTOM_WIDE, Vector2(0, -30), Vector2(0, 26))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(func() -> void:
		if on:
			return
		Game.play("tap")
		_wardrobe_tab = tab.slot
		Game.say(tab.name)
		_open_wardrobe(false))
	return b


func _reward_tile(r: Dictionary, big: CatView) -> Button:
	var id: String = r.id
	var have := Game.cat_has(id)
	var worn: bool = r.kind == "wear" and Game.cat_wear().get(r.slot, "") == id
	var b := Button.new()
	b.custom_minimum_size = Vector2(126, 150 if not r.has("table") else 128)
	b.focus_mode = Control.FOCUS_NONE
	var bg := Color("#fff4dc") if worn else (Color.WHITE if have else Color("#e3e6e8"))
	var st := Game.style(bg, 20, 5 if worn else 3, Color("#ffb627") if worn else Color("#e6c79c"))
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, st)
	var icon := Doodle.make(func(ci: Control, tt: float) -> void:
		var c := Vector2(ci.size.x / 2, 54)
		if not have:
			Art.icon(ci, "lock", c, 46)
			return
		var sc: float = {"hat": 0.78, "crown": 0.95, "wheelbarrow": 0.95, "scarf": 1.1}.get(r.get("base", id), 1.0)
		Cat.reward_icon(ci, id, c, sc, tt)
		if worn:
			Art.circle(ci, Vector2(ci.size.x - 18, 16), 11, Color("#00b894"))
			Art.line(ci, Vector2(ci.size.x - 23, 16), Vector2(ci.size.x - 19, 20), Color.WHITE, 3)
			Art.line(ci, Vector2(ci.size.x - 19, 20), Vector2(ci.size.x - 12, 11), Color.WHITE, 3))
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	var locked_name: String = "×%d Champion" % int(r.table) if r.has("table") else "Level %d" % Cat.reward_level(id)
	var l := Game.label(r.name if have else locked_name, 16,
		Color("#6b4226") if have else Color("#8a949a"), Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Game.place(l, Control.PRESET_BOTTOM_WIDE, Vector2(2, -52), Vector2(-4, 48))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(func() -> void:
		if not have:
			Game.play("again")
			Game.wobble(b)
			Game.say(Game.CAT_LOCKED)
			return
		Game.play("pop")
		if r.kind == "wear":
			Game.cat_toggle_wear(id)
			Game.say(r.name)
			_open_wardrobe(false)
		else:
			big.tool = {"seedbag": "seedbag", "brush": "brush", "plan": "plan"}.get(id, "")
			big.react("happy", 1.5)
			big.speak(r.says, 4.5))
	return b


# ------------------------------------------------------------------ coverage

## How close the picture is to finished (1.0 = finished). For a coloring picture it's
## how much is covered with flower heads; for paint by number, how much of every part
## holds the right flowers in the right color.
func coverage() -> float:
	if not is_picture():
		return 0.0
	if not _coverage_dirty or _painting:
		return _coverage
	_coverage_dirty = false
	var page: String = Game.data.page
	var pts: Array = Pictures.samples(page)
	if pts.is_empty():
		_coverage = 0.0
		return 0.0
	var hit := _covered_samples()
	if not Pictures.is_pbn(page):
		_coverage = clampf(float(hit.count(true)) / pts.size() / Pictures.DONE_AT, 0.0, 1.0)
		return _coverage
	var own := Pictures.sample_owners(page)
	var n := Pictures.regions(page).size()
	var tot: Array = []
	var good: Array = []
	tot.resize(n)
	tot.fill(0)
	good.resize(n)
	good.fill(0)
	for i in pts.size():
		tot[own[i]] += 1
		if hit[i]:
			good[own[i]] += 1
	_part_frac.resize(n)
	var sum := 0.0
	var parts := 0
	for r in n:
		_part_frac[r] = float(good[r]) / tot[r] if tot[r] > 0 else 1.0
		if tot[r] > 0:
			sum += minf(1.0, _part_frac[r] / Pictures.PART_DONE_AT)
			parts += 1
	_coverage = sum / maxi(1, parts)
	if _coverage > 0.999:
		_coverage = 1.0
	return _coverage


## For each sample point of the picture: is it covered (by the right flower, in paint
## by number)?
func _covered_samples() -> Array:
	var page: String = Game.data.page
	var pbn := Pictures.is_pbn(page)
	var regs := Pictures.regions(page)
	var own := Pictures.sample_owners(page) if pbn else []
	var xf := Pictures.fit(garden_rect())
	var heads: Array = []
	for it: Dictionary in Game.items():
		var need := -1
		if pbn:
			need = _flower_number(it)
			if need < 0:
				continue
		heads.append([_head_pos(it), _head_radius(it), need])
	var out: Array = []
	var pts: Array = Pictures.samples(page)
	for i in pts.size():
		var sp: Vector2 = xf * (pts[i] as Vector2)
		var ok := false
		for h in heads:
			if (not pbn or h[2] == regs[own[i]].n) and sp.distance_squared_to(h[0]) <= h[1] * h[1]:
				ok = true
				break
		out.append(ok)
	return out


## Paint by number: which number this flower is right for, or -1.
## A flower she hasn't unlocked yet can be stood in for by any flower of that color.
func _flower_number(it: Dictionary) -> int:
	if not Game.FLOWERS.has(it.id):
		return -1
	var keys: Array = Pictures.KEYS[Game.data.page]
	for n in keys.size():
		var kind: String = keys[n][0]
		if Game.PETAL_COLORS[keys[n][1]].to_html(false) != String(it.c):
			continue
		if it.id == kind or not Game.data.unlocked.has(kind):
			return n + 1
	return -1


## Paint by number: the number of the part under a screen point, or 0.
func _number_at(p: Vector2) -> int:
	var dp := Pictures.fit(garden_rect()).affine_inverse() * p
	var regs := Pictures.regions(Game.data.page)
	for i in range(regs.size() - 1, -1, -1):
		if Geometry2D.is_point_in_polygon(dp, regs[i].pts):
			return regs[i].n
	return 0


func _check_finished() -> void:
	_coverage_dirty = true
	if not is_picture() or Game.data.pictures_done.has(Game.data.page):
		return
	if coverage() >= 1.0:
		var page: String = Game.data.page
		var next := Game.finish_picture(page)
		_celebrate(page, next)


func _celebrate(page: String, next: String) -> void:
	Game.play("unlock")
	var r := garden_rect()
	for k in 90:
		var col := Color.from_hsv(Game.rand().randf(), 0.6, 1.0)
		_parts.append({
			"p": Vector2(Game.rand().randf_range(r.position.x, r.end.x), r.position.y - 40),
			"v": Vector2(Game.rand().randf_range(-80, 80), Game.rand().randf_range(-260, -60)),
			"life": 2.2, "max": 2.2, "col": col, "kind": "star",
		})
	var nm: String = Pictures.NAMES[page]
	var lines := [Game.line_picture_done(nm)]
	if Pictures.FACTS.has(page):
		lines.append(Pictures.FACTS[page])
	if next != "":
		lines.append(Game.line_picture_unlocked(Pictures.NAMES[next]))
	if Game.new_theme != "":
		lines.append(Game.line_new_scenery(Scenery.scene_name(Game.new_theme)))
	lines.append(Game.CAT_PICTURE_DONE)
	Game.say(lines)
	_cat.react("cheer", 4.0)
	_cat.bubble(Game.CAT_PICTURE_DONE, 4.0)
	_plan_until = -10.0
	_refresh_plan_btn()
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 40, 6, Color("#ffd23f")))
	_overlay.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	box.add_child(Game.label(("You painted %s!" if Pictures.FACTS.has(page) else "You made a %s!") % nm,
		50 if nm.length() < 14 else 40, Color("#ff7a59"), Color.WHITE))
	if Pictures.FACTS.has(page):
		var fact := Game.label(Pictures.FACTS[page], 24, Color("#2b4a6b"), Color.WHITE)
		fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fact.custom_minimum_size = Vector2(560, 0)
		box.add_child(fact)
	if next != "":
		box.add_child(Game.label("New picture unlocked:", 28, Color("#2b4a6b"), Color.WHITE))
		var preview := Doodle.make(func(ci: Control, _tt: float) -> void:
			var area := Rect2(Vector2(20, 0), ci.size - Vector2(40, 0))
			ci.draw_style_box(Game.style(Color("#8fd16a"), 16), area)
			Pictures.draw_template(ci, next, Pictures.fit(area.grow(-8)), false, 0.0, 0.5), Vector2(420, 150))
		box.add_child(preview)
		box.add_child(Game.label(Pictures.NAMES[next], 40, Color("#9b5de5"), Color.WHITE))
	if Game.new_theme != "":
		box.add_child(Game.label("New scenery: %s!" % Scenery.scene_name(Game.new_theme), 30,
			Color("#3f8f3a"), Color.WHITE))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var keep := Game.button("Keep decorating", Color("#59b84f"), 28, Vector2(240, 76))
	keep.pressed.connect(func() -> void:
		Game.play("tap")
		_close_overlay())
	row.add_child(keep)
	if next != "":
		var go := Game.button("Start the %s" % Pictures.NAMES[next], Color("#9b5de5"), 28, Vector2(240, 76))
		go.pressed.connect(func() -> void:
			Game.play("tap")
			_switch_page(next))
		row.add_child(go)
	await get_tree().process_frame
	if is_instance_valid(card):
		card.position = (size - card.size) / 2.0
		card.pivot_offset = card.size / 2.0
		card.scale = Vector2(0.6, 0.6)
		card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and is_pbn():
			for chip in _key_chips():
				if (chip[0] as Rect2).grow(4).has_point(event.position):
					_skip_release = true
					_pick_number(chip[1])
					return
		if not event.pressed and _skip_release:
			_skip_release = false
			_pressing = false
			return
		if event.pressed and _brushing():
			_painting = true
			_paint_at(event.position)
			return
		if not event.pressed and _painting:
			_painting = false
			_coverage_dirty = true
			Game.save_data()
			_check_finished()
			return
		if event.pressed:
			_pressing = true
			_press_pos = event.position
			_press_item = _hit(event.position)
			if _press_item >= 0:
				_grab = _item_pos(Game.items()[_press_item]) - event.position
			_dragging = false
			if tool == "water":
				_water(event.position)
		else:
			_pressing = false
			if _dragging:
				_dragging = false
				Game.play("pop", 0.8)
				Game.save_data()
				_check_finished()
			elif _press_pos.distance_to(event.position) < 14:
				_tap(event.position)
	elif event is InputEventMouseMotion and _painting:
		var r := garden_rect()
		var ds := _depth_scale(clampf((event.position.y - r.position.y) / r.size.y, 0.0, 1.0))
		var gap: float = 24.0 * Game.sizes()[size_i] * ds * 1.5
		if (event.position as Vector2).distance_to(_last_paint) >= gap:
			_paint_at(event.position)
	elif event is InputEventMouseMotion and _pressing:
		if tool == "water":
			_water(event.position)
			return
		if _press_item >= 0 and (_dragging or _press_pos.distance_to(event.position) > 14):
			_dragging = true
			var r := garden_rect()
			var p := ((event.position as Vector2) + _grab).clamp(r.position, r.end + Vector2(0, 40))
			var it: Dictionary = Game.items()[_press_item]
			it.x = (p.x - r.position.x) / r.size.x
			it.y = (p.y - r.position.y) / r.size.y
			_fx[_press_item].wiggle = t
			_coverage_dirty = true


func _hit(p: Vector2) -> int:
	var best := -1
	var best_y := -1.0
	var list := Game.items()
	for i in list.size():
		var it: Dictionary = list[i]
		var base := _item_pos(it)
		var s := _item_scale(it)
		var ext: Vector2 = HIT.get(it.id, Vector2(26, 86)) * s
		var rect := Rect2(base.x - ext.x, base.y - ext.y, ext.x * 2, ext.y + 10 * s)
		if rect.has_point(p) and base.y > best_y:
			best = i
			best_y = base.y
	return best


func _tap(p: Vector2) -> void:
	match tool:
		"flower", "decor":
			if not garden_rect().grow(20).has_point(p):
				return
			if tool == "decor" and decor_kind == "":
				return
			if int(Game.data.seeds) <= 0:
				Game.play("again")
				_toast_msg("Out of seeds! Tap Grow Seeds to get more.", 2.5)
				Game.say(Game.OUT_OF_SEEDS)
				Game.boing(_grow_btn, 0.25)
				return
			if Game.items().size() >= MAX_ITEMS:
				_toast_msg("This page is full! Dig some up to make room.", 2.5)
				return
			if tool == "flower" and plant_mode == "bunch":
				_plant_bunch(p)
			else:
				plant_at(p)
		"shovel":
			var i := _hit(p)
			if i >= 0:
				if _page_locked():
					Game.play("again")
					_toast_msg(Game.DIG_DONE, 2.5)
					Game.say(Game.DIG_DONE)
					return
				_dig(i)


## Plants the selected flower or thing so its head lands where she tapped.
func plant_at(p: Vector2, finish := true) -> void:
	var r := garden_rect()
	var z: float = Game.sizes()[size_i]
	var lift := FLOWER_HEAD * stem() if tool == "flower" else DECOR_HEAD
	var base := p
	for k in 2:  # the scale depends on depth, so settle it in two steps
		var s := _depth_scale((base.y - r.position.y) / r.size.y) * z
		base = p + Vector2(0, lift * s)
	base.y = minf(base.y, r.end.y + 40)
	var it := {
		"x": (base.x - r.position.x) / r.size.x,
		"y": (base.y - r.position.y) / r.size.y,
		"z": z,
	}
	if tool == "flower":
		it.id = flower_kind
		it.c = Game.PETAL_COLORS[petal_i].to_html(false)
		it.m = Game.CENTER_COLORS[center_i].to_html(false)
	else:
		it.id = decor_kind
		it.c = Game.PETAL_COLORS[decor_i].to_html(false)
		it.m = "ffffff"
	Game.items().append(it)
	_fx.append({"born": t, "wiggle": -10.0})
	Game.data.seeds = int(Game.data.seeds) - 1
	_seed_label.text = str(Game.data.seeds)
	Game.play("plant", Game.rand().randf_range(0.9, 1.15) / sqrt(z))
	for k in 6:
		_spark(p, Color("#fff4a3"), "star")
	_coverage_dirty = true
	if is_pbn() and tool == "flower":
		_check_number(it, p)
	else:
		_cat_chatter()
	if finish:
		Game.save_data()
		_check_finished()


## Now and then Biscuit says something nice about what she planted.
func _cat_chatter() -> void:
	_plants_since_chat += 1
	if _plants_since_chat < 7 or t - _last_chat < 25.0 or Game.is_speaking():
		return
	_plants_since_chat = 0
	_last_chat = t
	_cat.react("happy", 1.5)
	_cat.speak(Game.CAT_PLANT[Game.rand().randi_range(0, Game.CAT_PLANT.size() - 1)], 2.5)


func _brushing() -> bool:
	return tool == "flower" and plant_mode == "brush" and _overlay == null


## Flower brush: plants a flower where her finger is, if there are seeds.
func _paint_at(p: Vector2) -> void:
	_last_paint = p
	if not garden_rect().grow(20).has_point(p) or Game.items().size() >= MAX_ITEMS:
		return
	if int(Game.data.seeds) <= 0:
		_painting = false
		Game.play("again")
		_toast_msg(Game.OUT_OF_SEEDS, 2.5)
		Game.say(Game.OUT_OF_SEEDS)
		Game.boing(_grow_btn, 0.25)
		return
	plant_at(p, false)


## Seed bag: a little bunch of five flowers around where she tapped.
func _plant_bunch(p: Vector2) -> void:
	var r := garden_rect()
	var d: float = 24.0 * Game.sizes()[size_i] * _depth_scale(clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)) * 1.5
	var spots := [p]
	var a0 := Game.rand().randf_range(0, TAU)
	for i in 4:
		var a := a0 + TAU * i / 4.0
		spots.append(p + Vector2(cos(a), sin(a) * 0.8) * d)
	for q: Vector2 in spots:
		if int(Game.data.seeds) <= 0 or Game.items().size() >= MAX_ITEMS:
			break
		if r.grow(20).has_point(q):
			plant_at(q, false)
	Game.save_data()
	_check_finished()


# ------------------------------------------------------------------ paint by number

## The key above the picture: [Rect2, number] for each chip.
func _key_chips() -> Array:
	var keys: Array = Pictures.KEYS.get(Game.data.page, [])
	var w := 108.0
	var gap := 10.0
	var total := keys.size() * w + (keys.size() - 1) * gap
	var x := (size.x - total) / 2.0
	var out: Array = []
	for i in keys.size():
		out.append([Rect2(x + i * (w + gap), HORIZON + 22, w, 50), i + 1])
	return out


func _draw_key() -> void:
	var font := get_theme_default_font()
	var regs := Pictures.regions(Game.data.page)
	for chip in _key_chips():
		var r: Rect2 = chip[0]
		var n: int = chip[1]
		var k: Array = Pictures.KEYS[Game.data.page][n - 1]
		var col: Color = Game.PETAL_COLORS[k[1]]
		var picked: bool = tool == "flower" and petal_i == k[1] and flower_kind == k[0]
		draw_style_box(Game.style(Color("#fffaf0"), 20, 5 if picked else 3,
			Color("#ffb627") if picked else Color("#e6c79c"), 3), r)
		# Number badge.
		var bc := r.position + Vector2(25, r.size.y / 2)
		draw_circle(bc, 16, col.lerp(Color.WHITE, 0.55))
		draw_circle(bc, 16, col.darkened(0.25), false, 3.0)
		var txt := str(n)
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(font, bc + Vector2(-tw / 2, 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#3b2a20"))
		# The flower it needs.
		Art.flower_head(self, k[0], r.position + Vector2(r.size.x - 35, r.size.y / 2), 0.62, col,
			Game.CENTER_COLORS[center_i], sin(t * 2.0) * 0.06 if picked else 0.0)
		# A star once every part with this number is done.
		var all_done := not _part_frac.is_empty()
		for i in regs.size():
			if regs[i].n == n and i < _part_frac.size() and _part_frac[i] < Pictures.PART_DONE_AT:
				all_done = false
		if all_done or Game.data.pictures_done.has(Game.data.page):
			Art.icon(self, "gold_star", r.position + Vector2(r.size.x - 6, 6), 24)


## Tapping a number in the key picks its flower and color.
func _pick_number(n: int) -> void:
	var k: Array = Pictures.KEYS[Game.data.page][n - 1]
	Game.play("tap", 0.9 + n * 0.04)
	if Game.data.unlocked.has(k[0]):
		flower_kind = k[0]
	petal_i = k[1]
	_select_tool("flower")
	_cat.speak(Pictures.line_number(Game.data.page, n), 2.5, true)


## Says so (now and then) when a flower doesn't match the number it's planted on.
func _check_number(it: Dictionary, p: Vector2) -> void:
	var n := _number_at(p)
	if n <= 0 or _flower_number(it) == n:
		_cat_chatter()
		return
	if t - _last_wrong < 6.0:
		return
	_last_wrong = t
	_cat.react("think", 1.5)
	_cat.speak(Pictures.line_wrong_number(Game.data.page, n), 3.0, true)


# ------------------------------------------------------------------ the garden plan

func _refresh_plan_btn() -> void:
	if _plan_btn:
		_plan_btn.visible = Game.cat_has("plan") and is_picture() \
			and not Game.data.pictures_done.has(Game.data.page)


func _use_plan() -> void:
	Game.play("tap")
	_coverage_dirty = true
	_plan_pts = _uncovered_points()
	_plan_until = t + 7.0
	_update_cat_tool()
	_cat.react("think", 1.5)
	_cat.speak(Game.CAT_PLAN, 3.0, true)


## Screen points of the picture that no flower covers yet.
func _uncovered_points() -> Array:
	var out: Array = []
	if not is_picture():
		return out
	var xf := Pictures.fit(garden_rect())
	var hit := _covered_samples()
	var pts: Array = Pictures.samples(Game.data.page)
	for i in pts.size():
		if not hit[i]:
			out.append(xf * (pts[i] as Vector2))
	return out


## A finished picture keeps its flowers: digging them up would hand back seeds she
## already used, for free seeds on the next picture. She can still move them.
func _page_locked() -> bool:
	return is_picture() and Game.data.pictures_done.has(Game.data.page)


## A picture she has begun but not finished can be cleared, for all its seeds back.
func can_start_over() -> bool:
	return is_picture() and not _page_locked() and not Game.items().is_empty()


func _ask_start_over() -> void:
	if not can_start_over():
		return
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.3, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(mid)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 36, 6, Color("#a8714a")))
	mid.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)
	box.add_child(Game.label("Start this picture over?", 42, Color("#8a5a44"), Color.WHITE))
	var n := Game.items().size()
	box.add_child(Game.label("You'll get %s back!" % ("your seed" if n == 1 else "all %d seeds" % n), 30,
		Color("#2b4a6b"), Color.WHITE))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var keep := Game.button("Keep it", Color("#00b894"), 30, Vector2(200, 72))
	keep.pressed.connect(func() -> void:
		Game.play("tap")
		_close_overlay())
	row.add_child(keep)
	var over := Game.button("Start over", Color("#ff7a59"), 30, Vector2(200, 72))
	over.pressed.connect(_start_over)
	row.add_child(over)
	var foot := Control.new()
	foot.custom_minimum_size = Vector2(0, 2)
	box.add_child(foot)
	Game.say(Game.START_OVER)


## Clears the picture and gives back a seed for everything on it (what planting it cost).
func _start_over() -> void:
	_close_overlay()
	if not can_start_over():
		return
	for i in Game.items().size():
		if i % 3 == 0:
			for k in 4:
				_spark(_item_pos(Game.items()[i]) + Vector2(0, -20), Color("#fff4a3"), "star")
	Game.data.seeds = int(Game.data.seeds) + Game.items().size()
	Game.items().clear()
	_reset_fx()
	_seed_label.text = str(Game.data.seeds)
	Game.boing(_seed_label.get_parent(), 0.3)
	Game.play("remove")
	Game.save_data()
	_cat.react("happy", 1.6)
	_cat.speak(Game.STARTED_OVER, 3.0, true)


func _dig(i: int) -> void:
	var it: Dictionary = Game.items()[i]
	var p := _item_pos(it)
	for k in 10:
		_spark(p + Vector2(0, -20), Color("#a8714a"), "dirt")
	Game.items().remove_at(i)
	_fx.remove_at(i)
	Game.data.seeds = int(Game.data.seeds) + 1
	_seed_label.text = str(Game.data.seeds)
	Game.play("remove")
	Game.save_data()
	_coverage_dirty = true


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
	var list := Game.items()
	for i in list.size():
		if _head_pos(list[i]).distance_to(p) < 90 and t - _fx[i].wiggle > 0.6:
			_fx[i].wiggle = t
			_spark(_head_pos(list[i]), Color("#fff4a3"), "star")


func _spark(p: Vector2, col: Color, kind: String) -> void:
	var a := Game.rand().randf_range(0, TAU)
	_parts.append({
		"p": p, "v": Vector2(cos(a), sin(a) - 0.6) * Game.rand().randf_range(60, 180),
		"life": 0.7, "max": 0.7, "col": col, "kind": kind,
	})


# ------------------------------------------------------------------ drawing

func _process(delta: float) -> void:
	t += delta
	if _plan_until > 0.0 and t > _plan_until:
		_plan_until = -10.0
		_update_cat_tool()
	for p in _parts:
		p.life -= delta
		p.p += p.v * delta
		p.v.y += 300 * delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return p.life > 0.0)
	_over_btn.visible = can_start_over()
	queue_redraw()


func _draw() -> void:
	Art.backdrop(self, size, t, HORIZON)
	var r := garden_rect()
	if is_picture():
		var done_pic: bool = Game.data.pictures_done.has(Game.data.page)
		Pictures.draw_template(self, Game.data.page, Pictures.fit(r), done_pic, t)
		if is_pbn():
			coverage()
			var part_done: Array = []
			for f in _part_frac:
				part_done.append(done_pic or f >= Pictures.PART_DONE_AT)
			Pictures.draw_numbers(self, Game.data.page, Pictures.fit(r), part_done, get_theme_default_font(), t)
			_draw_key()
	# Items, back to front.
	var list := Game.items()
	var order: Array = range(list.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return float(list[a].y) < float(list[b].y))
	for i in order:
		var it: Dictionary = list[i]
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
		Art.item(self, it.id, base, s, Color(it.c), Color(it.m), grow, t + i, sway, stem())
	if t < _plan_until:
		var fade := clampf((_plan_until - t) / 1.0, 0.0, 1.0) * clampf((t - _plan_until + 7.0) / 0.4, 0.0, 1.0)
		for i in _plan_pts.size():
			var pulse := 0.5 + 0.5 * sin(t * 5.0 + i * 0.37)
			var sp: Vector2 = _plan_pts[i]
			Art.sprite(self, "sparkle", sp, 0.69 + 0.36 * pulse, Art.pivot("sparkle", Vector2(0.5, 0.5)),
				Color.WHITE, Color.WHITE, 0.0, Vector2.ONE, Rect2(), fade)
	# A friendly bee buzzing around.
	var bp := Vector2(size.x * 0.5 + sin(t * 0.37) * size.x * 0.35, r.position.y + 20 + sin(t * 0.83) * 40)
	Art.bee(self, bp, 1.1, Color("#ffd23f"), t)
	_draw_sign()
	_draw_version()
	for p in _parts:
		var k: float = p.life / p.max
		var col: Color = p.col
		col.a = minf(1.0, k * 1.5)
		match p.kind:
			"star":
				Art.sprite(self, "sparkle", p.p, 0.33 + 0.57 * k, Art.pivot("sparkle", Vector2(0.5, 0.5)),
					Color.WHITE, Color.WHITE, 0.0, Vector2.ONE, Rect2(), col.a)
			"drop":
				Art.sprite(self, "drop", p.p, 0.63, Art.pivot("drop", Vector2(0.5, 0.5)),
					Color.WHITE, Color.WHITE, 0.0, Vector2.ONE, Rect2(), col.a)
			_:
				Art.circle(self, p.p, 5 * k + 2, col)


func _draw_sign() -> void:
	var page: String = Game.data.page
	var title: String = Game.data.settings.get("garden_name", "My Garden") if page == "free" \
		else Pictures.NAMES[page]
	var font := get_theme_default_font()
	var fs := 32
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var c := Vector2(size.x / 2 - 10, 46)
	var w := maxf(tw + 50, 200.0)
	# A pixel-art wooden sign: posts, a board with a lip, wood grain and nails.
	c = c.round()
	w = roundf(w / 2.0) * 2.0
	for px in [c.x - w / 2 + 20, c.x + w / 2 - 32]:
		draw_style_box(Game.style(Color("#8a5a44"), 5, 0, Color.WHITE, 4), Rect2(px, c.y + 20, 12, HORIZON - c.y - 6))
		draw_rect(Rect2(px + 4, c.y + 24, 2, HORIZON - c.y - 14), Color(1, 1, 1, 0.14))
	var board := Rect2(c.x - w / 2, c.y - 28, w, 56)
	draw_style_box(Game.style(Color("#d39a5c"), 16, 0, Color.WHITE, 6, 7, Color("#9c6338")), board)
	for k in 2:  # wood grain
		var gy := board.position.y + 16 + k * 18
		draw_rect(Rect2(board.position.x + 18 + k * 30, gy, board.size.x - 58 - k * 16, 2), Color(0.55, 0.32, 0.15, 0.25))
	for nx in [board.position.x + 10, board.end.x - 14]:
		draw_rect(Rect2(nx, board.position.y + 10, 4, 4), Color("#6b4226"))
		draw_rect(Rect2(nx, board.position.y + 10, 2, 2), Color(1, 1, 1, 0.45))
	draw_string_outline(font, Vector2(c.x - tw / 2, c.y + 11), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		6, Color("#6b4226"))
	draw_string(font, Vector2(c.x - tw / 2, c.y + 11), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		Color("#fff4e0"))
	if not is_picture():
		return
	# Progress bar: full when the picture counts as finished.
	var done: bool = Game.data.pictures_done.has(page)
	var frac := 1.0 if done else clampf(coverage(), 0.0, 1.0)
	var bar := Rect2(c.x - 130, c.y + 38, 260, 26)
	draw_style_box(Game.style(Color(1, 1, 1, 0.9), 13), bar)
	if frac > 0.02:
		var fill := Rect2(bar.position + Vector2(4, 4), Vector2((bar.size.x - 8) * frac, bar.size.y - 8))
		var fs_box := Game.style(Color("#ffb627") if done else Color("#ff7aa2"), 9, 0, Color.WHITE, 0)
		draw_style_box(fs_box, fill)
	var star_c := bar.end + Vector2(18, -13)
	if done:
		Art.icon(self, "gold_star", star_c, 38)
	else:
		Art.sprite(self, "gold_star", star_c, 38.0 / 26.0, Art.pivot("gold_star", Vector2(0.5, 0.5)),
			Color.WHITE, Color.WHITE, 0.0, Vector2.ONE, Rect2(), 0.4)


func _draw_version() -> void:
	var font := get_theme_default_font()
	var text := "v" + Game.version()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, Vector2(size.x - w - 18, 96), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color(0.2, 0.3, 0.4, 0.7))
