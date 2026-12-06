extends Control
## The picture for one problem:
##   multiply: rows of flowers in planter boxes (an array), counted by rows: 4, 8, 12
##   add:      bees in ten-frames; the second group flies in, then we "count on"
##   subtract: carrots in ten-frames; the bunny nibbles some, then we count what's left

signal count_done

var problem: Dictionary = {}
var petal := Color("#ff5d8f")
var t := 0.0
## Numbers shown in bubbles: index -> text. For mul the index is a row, else an item.
var bubbles: Dictionary = {}
var lit: Dictionary = {}  # row/item index -> true while highlighted
var counting := false
var _count_tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_problem(p: Dictionary) -> void:
	problem = p
	t = 0.0
	bubbles.clear()
	lit.clear()
	counting = false
	if _count_tw:
		_count_tw.kill()
	# Strong colors only, so the flowers stand out on the pale card.
	petal = Game.PETAL_COLORS[[0, 2, 3, 7, 8, 9, 10].pick_random()]
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not counting and intro_done():
			start_count()


## True once the opening animation (popping in, bees arriving, bunny eating) is over.
func intro_done() -> bool:
	return t >= intro_length()


func intro_length() -> float:
	if problem.is_empty():
		return 0.0
	match problem.op:
		"mul":
			return 0.25 + problem.rows * 0.18 + 0.4
		"add":
			return 0.3 + problem.a * 0.05 + 0.5 + problem.b * 0.12 + 0.6
		"sub":
			return 0.3 + problem.a * 0.05 + 0.4 + problem.b * 0.45 + 0.3
	return 0.0


## The "help me count" animation.
func start_count() -> void:
	if problem.is_empty():
		return
	counting = true
	bubbles.clear()
	lit.clear()
	if _count_tw:
		_count_tw.kill()
	_count_tw = create_tween()
	if t < intro_length():
		t = intro_length()
	var steps: Array = []  # [index, label]
	match problem.op:
		"mul":
			for r in problem.rows:
				steps.append([r, str((r + 1) * problem.cols)])
		"add":
			steps.append([problem.a - 1, str(problem.a)])
			for i in problem.b:
				steps.append([problem.a + i, str(problem.a + i + 1)])
		"sub":
			for i in problem.answer:
				steps.append([i, str(i + 1)])
	var gap := 0.85 if problem.op == "mul" else 0.6
	if problem.op != "mul" and steps.size() > 12:
		gap = 0.45
	for i in steps.size():
		var st: Array = steps[i]
		_count_tw.tween_callback(_count_step.bind(st[0], st[1], i, i == 0 and problem.op == "add"))
		_count_tw.tween_interval(gap if i > 0 or problem.op != "add" else gap + 0.4)
	_count_tw.tween_callback(func() -> void:
		counting = false
		count_done.emit())


func _count_step(index: int, text: String, n: int, start_word: bool) -> void:
	bubbles[index] = text
	lit[index] = true
	Game.play("tick", pow(2.0, minf(n, 14) / 12.0))
	Game.say(Game.line_start_at(int(text)) if start_word else text)


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if problem.is_empty():
		return
	match problem.op:
		"mul":
			_draw_mul()
		"add":
			_draw_add()
		"sub":
			_draw_sub()


func _bubble(c: Vector2, text: String, col := Color("#ff7a59")) -> void:
	var font := get_theme_default_font()
	var fs := 30
	var w := maxf(46.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22)
	draw_style_box(Game.style(col, 23, 3, Color.WHITE), Rect2(c - Vector2(w / 2, 23), Vector2(w, 46)))
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string_outline(font, c + Vector2(-ts.x / 2, ts.y / 2 - 6), text, HORIZONTAL_ALIGNMENT_LEFT,
		-1, fs, 6, col.darkened(0.4))
	draw_string(font, c + Vector2(-ts.x / 2, ts.y / 2 - 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		Color.WHITE)


func _draw_mul() -> void:
	var rows: int = problem.rows
	var cols: int = problem.cols
	var label_w := 90.0
	var cell := minf(minf((size.x - label_w - 40) / cols, (size.y - 10) / rows), 84.0)
	var grid := Vector2(cols * cell, rows * cell)
	var origin := Vector2((size.x - grid.x - label_w) / 2.0, (size.y - grid.y) / 2.0)
	var s := cell / 108.0
	for r in rows:
		var row_t := t - 0.25 - r * 0.18
		if row_t <= 0.0:
			continue
		var y := origin.y + r * cell
		var box := Rect2(origin.x - 8, y + cell * 0.72, grid.x + 16, cell * 0.26)
		if lit.has(r):
			draw_style_box(Game.style(Color(1, 0.93, 0.4, 0.55), int(cell * 0.3)),
				Rect2(origin.x - 12, y + 2, grid.x + 24, cell))
		draw_style_box(Game.style(Color("#a8714a"), int(cell * 0.12)), box)
		draw_rect(Rect2(box.position + Vector2(4, 3), Vector2(box.size.x - 8, box.size.y * 0.3)),
			Color("#6b4226"))
		for c in cols:
			var g := clampf((row_t - c * 0.03) / 0.35, 0.0, 1.0)
			var base := Vector2(origin.x + (c + 0.5) * cell, y + cell * 0.8)
			var sway := sin(t * 2.0 + c * 0.7 + r) * 0.05
			Art.flower(self, "daisy" if (r % 2 == 0) else "tulip", base, s, petal,
				Color("#ffd23f"), g, sway)
		if bubbles.has(r):
			_bubble(Vector2(origin.x + grid.x + label_w / 2 + 10, y + cell * 0.55), bubbles[r])


## Positions of `count` items laid out in ten-frames (5 across, 2 down per frame).
func _frame_layout(count: int, max_cell := 66.0) -> Dictionary:
	var frames := maxi(1, ceili(count / 10.0))
	var lines := 1 if frames <= 2 else 2
	var per_line := ceili(float(frames) / lines)
	var gap := 26.0
	var cell := minf(max_cell, (size.x - 40 - gap * (per_line - 1)) / (per_line * 5))
	cell = minf(cell, (size.y - 20 - gap * (lines - 1)) / (lines * 2))
	var fw := cell * 5
	var fh := cell * 2
	var total := Vector2(per_line * fw + (per_line - 1) * gap, lines * fh + (lines - 1) * gap)
	var origin := (size - total) / 2.0
	var rects: Array = []
	for f in frames:
		var fl := f / per_line
		var fc := f % per_line
		rects.append(Rect2(origin + Vector2(fc * (fw + gap), fl * (fh + gap)), Vector2(fw, fh)))
	var pts: Array = []
	for i in count:
		var r: Rect2 = rects[i / 10]
		var k := i % 10
		pts.append(r.position + Vector2((k % 5 + 0.5) * cell, (k / 5 + 0.5) * cell))
	return {"rects": rects, "pts": pts, "cell": cell}


func _draw_frames(rects: Array, cell: float, frame_col: Color, hole_col: Color) -> void:
	for r: Rect2 in rects:
		draw_style_box(Game.style(frame_col, int(cell * 0.3)), r.grow(8))
		for k in 10:
			var c := r.position + Vector2((k % 5 + 0.5) * cell, (k / 5 + 0.5) * cell)
			Art.circle(self, c, cell * 0.4, hole_col)


func _draw_add() -> void:
	var a: int = problem.a
	var b: int = problem.b
	var lay := _frame_layout(a + b)
	var cell: float = lay.cell
	_draw_frames(lay.rects, cell, Color("#f6c453"), Color("#fbe3a1"))
	var s := cell / 44.0
	for i in a + b:
		var p: Vector2 = lay.pts[i]
		var bt: float
		var pos := p
		if i < a:
			bt = t - 0.3 - i * 0.05
			if bt <= 0.0:
				continue
		else:
			# The second group flies in from the right, one by one.
			bt = t - (0.3 + a * 0.05 + 0.5) - (i - a) * 0.12
			if bt <= 0.0:
				continue
			var k := clampf(bt / 0.55, 0.0, 1.0)
			var start := Vector2(size.x + 60, p.y - 80)
			pos = start.lerp(p, ease(k, -2.0)) + Vector2(0, sin(k * PI) * -40)
		if lit.has(i):
			Art.circle(self, p, cell * 0.47, Color(1, 1, 1, 0.9))
		var hover := Vector2(0, sin(t * 3.0 + i) * 2.5)
		var col := Color("#ffd23f") if i < a else Color("#ff8fc0")
		Art.bee(self, pos + hover, s * minf(1.0, bt / 0.15), col, t + i)
	for idx in bubbles:
		# Top row of a frame: bubble above it. Bottom row: below it.
		var dy := -cell * 0.72 if idx % 10 < 5 else cell * 0.72
		_bubble(lay.pts[idx] + Vector2(0, dy), bubbles[idx],
			Color("#e0a800") if idx < a else Color("#ff5d8f"))


func _draw_sub() -> void:
	var a: int = problem.a
	var b: int = problem.b
	var lay := _frame_layout(a, 62.0)
	var cell: float = lay.cell
	_draw_frames(lay.rects, cell, Color("#a8714a"), Color("#6b4226"))
	var s := cell / 50.0
	var eat_start := 0.3 + a * 0.05 + 0.4
	var bunny_pos := Vector2(size.x - 70, size.y - 30)
	var hop := 0.0
	for i in a:
		var p: Vector2 = lay.pts[i] + Vector2(0, -cell * 0.08)
		var ct := t - 0.3 - i * 0.05
		if ct <= 0.0:
			continue
		var eaten := 0.0
		if i >= a - b:
			# Eaten from the last carrot backwards, one every 0.45 s.
			var order := (a - 1) - i
			var et := t - eat_start - order * 0.45
			eaten = clampf(et / 0.3, 0.0, 1.0)
			if et > -0.45 and et < 0.3:
				bunny_pos = p + Vector2(cell * 0.45, cell * 0.45)
				hop = clampf((et + 0.45) / 0.45, 0.0, 1.0)
		if lit.has(i):
			Art.circle(self, lay.pts[i], cell * 0.46, Color(1, 0.93, 0.4, 0.9))
		Art.carrot(self, p, s * minf(1.0, ct / 0.15), eaten)
	var done_t := eat_start + b * 0.45
	if t > done_t:
		# Bunny sits happily beside the last frame.
		var last: Rect2 = lay.rects[-1]
		bunny_pos = Vector2(minf(last.end.x + 50, size.x - 40), last.end.y + 4)
	Art.bunny(self, bunny_pos, s * 1.4, Color("#f4efe9"), hop)
	for idx in bubbles:
		var dy := -cell * 0.72 if idx % 10 < 5 else cell * 0.72
		_bubble(lay.pts[idx] + Vector2(0, dy), bubbles[idx], Color("#ff8c42"))
