extends Control
## The picture for one problem:
##   multiply: rows of flowers in planter boxes (an array), counted by rows: 4, 8, 12
##   add:      bees in ten-frames; the second group flies in, then we "count on"
##   subtract: carrots in ten-frames; the bunny nibbles some, then we count what's left
##   divide:   a pile of strawberries on a picnic blanket. Sharing: one plate per friend,
##             and "Help me share" hands them out a round at a time (one to each plate),
##             counting the rounds. Baskets: fill one basket at a time, counting baskets.
##   big adding / taking away (Game.is_column): tens-and-ones blocks. The hint first lines
##   the numbers up in columns ("Line them up"), then works it out ones first, then tens,
##   with the blocks moving along: ones join up, 10 ones bundle into a ten (carry), a ten
##   breaks into 10 ones (borrow), the bunny nibbles what's taken away.

signal count_done

var problem: Dictionary = {}
var petal := Color("#ff5d8f")
var t := 0.0
## Numbers shown in bubbles: index -> text. For mul the index is a row, else an item.
var bubbles: Dictionary = {}
var lit: Dictionary = {}  # row/item index -> true while highlighted
var counting := false
var _count_tw: Tween
## Column hint: 0 = blocks only, 1 = lined up in columns, 2 = working through the steps.
var col_stage := 0
var _phases: Array = []  # [{kind, dur, col, say}]
var _states: Array = []  # block/column state before each phase, plus the final one
var _steps_at := 0.0
## Division: how many rounds (sharing) or baskets have been handed out, 0..answer.
var deal := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_problem(p: Dictionary) -> void:
	problem = p
	t = 0.0
	bubbles.clear()
	lit.clear()
	counting = false
	col_stage = 0
	deal = 0.0
	_phases = []
	_states = []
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
			if is_column():
				help_next()
			else:
				start_count()


## True once the opening animation (popping in, bees arriving, bunny eating) is over.
func intro_done() -> bool:
	return t >= intro_length()


func intro_length() -> float:
	if problem.is_empty():
		return 0.0
	if is_column():
		return 0.9
	match problem.op:
		"mul":
			return 0.25 + problem.rows * 0.18 + 0.4
		"add":
			return 0.3 + problem.a * 0.05 + 0.5 + problem.b * 0.12 + 0.6
		"sub":
			return 0.3 + problem.a * 0.05 + 0.4 + problem.b * 0.45 + 0.3
		"div":
			return 0.2 + problem.total * 0.012 + 0.6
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
	if problem.op == "div":
		# One round (or one basket) at a time, counting as we go.
		for s in int(problem.q):
			_count_tw.tween_property(self, "deal", float(s + 1), 0.5).set_trans(Tween.TRANS_SINE)
			_count_tw.tween_callback(_div_step.bind(s))
			_count_tw.tween_interval(0.45)
		_count_tw.tween_callback(func() -> void:
			counting = false
			count_done.emit())
		return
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


func _div_step(s: int) -> void:
	bubbles[s] = str(s + 1)
	Game.play("tick", pow(2.0, minf(s, 14) / 12.0))
	Game.say(str(s + 1))


func _count_step(index: int, text: String, n: int, start_word: bool) -> void:
	bubbles[index] = text
	lit[index] = true
	Game.play("tick", pow(2.0, minf(n, 14) / 12.0))
	Game.say(Game.line_start_at(int(text)) if start_word else text)


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if problem.is_empty():
		return
	if is_column():
		_draw_column_problem()
		return
	match problem.op:
		"mul":
			_draw_mul()
		"add":
			_draw_add()
		"sub":
			_draw_sub()
		"div":
			_draw_div()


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


# ------------------------------------------------------------------ division

const BLANKET := Color("#ff8fa3")


## Where everything goes: the pile up top, plates or baskets on the blanket below.
func _div_layout() -> Dictionary:
	var n: int = problem.total
	var tt: int = problem.t
	var q: int = problem.q
	var share: bool = problem.get("style", "share") != "group"
	var pile_h := size.y * 0.32
	# The pile: as square a block as fits.
	var pc := clampi(ceili(sqrt(n * (size.x - 60) / pile_h)), 1, n)
	var pr := ceili(float(n) / pc)
	var cell := minf(44.0, minf((size.x - 60) / pc, (pile_h - 10) / pr))
	var pile_o := Vector2((size.x - pc * cell) / 2, 6 + (pile_h - pr * cell) / 2)
	var pile: Array = []
	for i in n:
		pile.append(pile_o + Vector2((i % pc + 0.5) * cell, (i / pc + 0.5) * cell))
	# The holders: a plate for each friend, or a basket for each group.
	var holders := tt if share else q
	var per := holders if holders <= 6 else ceili(holders / 2.0)
	var rows := ceili(float(holders) / per)
	# Clear of the hint button in the bottom corner.
	var area := Rect2(20, pile_h + 10, size.x - 40, size.y - pile_h - 72)
	var hw := minf(170.0, area.size.x / per)
	var hh := area.size.y / rows
	var spots: Array = []  # holder centres
	for h in holders:
		var row := h / per
		var in_row := mini(per, holders - row * per)
		var x0 := area.position.x + (area.size.x - in_row * hw) / 2
		spots.append(Vector2(x0 + (h % per + 0.5) * hw, area.position.y + (row + 0.58) * hh))
	# What each holder holds: q per plate, or tt per basket, in a little block.
	var inside := q if share else tt
	var ic := clampi(ceili(sqrt(inside * 1.6)), 1, inside)
	var ir := ceili(float(inside) / ic)
	var icell := minf(cell, minf(hw * 0.72 / ic, hh * 0.62 / ir))
	var goal: Array = []
	for i in n:
		var h := i % tt if share else i / tt
		var k := i / tt if share else i % tt
		var c: Vector2 = spots[h]
		# On a plate: in the middle. In a basket: heaped in its mouth.
		var basket_h := minf(hw * 0.8, hh * 0.75)
		var lift := icell * 0.25 if share else -(hh * 0.38 - basket_h * 0.42) + (ir - 1) * icell * 0.5
		goal.append(c + Vector2((k % ic - (ic - 1) / 2.0) * icell, (k / ic - (ir - 1) / 2.0) * icell - lift))
	return {"pile": pile, "cell": cell, "goal": goal, "icell": icell, "spots": spots, "hw": hw,
		"hh": hh, "share": share, "area": area}


func _draw_div() -> void:
	var lay := _div_layout()
	var n: int = problem.total
	var tt: int = problem.t
	var share: bool = lay.share
	var area: Rect2 = lay.area
	var hw: float = lay.hw
	var hh: float = lay.hh
	# A gingham picnic blanket under the plates.
	var sq := 26.0
	draw_style_box(Game.style(Color("#fff1f3"), 18), area.grow(6))
	for yy in ceili(area.size.y / sq):
		for xx in ceili(area.size.x / sq):
			var r := Rect2(area.position + Vector2(xx, yy) * sq, Vector2(sq, sq)).intersection(area)
			if (xx + yy) % 2 == 0 and r.has_area():
				draw_rect(r, Color(BLANKET, 0.28))
	var shown := clampf((t - 0.2 - n * 0.012) / 0.4, 0.0, 1.0)
	for h in (lay.spots as Array).size():
		var c: Vector2 = lay.spots[h]
		if share:
			# A friend behind every plate.
			var bs := minf(hw, hh) / 95.0
			Art.bunny(self, c + Vector2(0, -hh * 0.12), bs * shown, Color("#f4efe9"), 0.0)
			Art.ellipse(self, c + Vector2(0, 4), hw * 0.44 * shown, hh * 0.3 * shown, Color("#f48fb1"))
			Art.ellipse(self, c + Vector2(0, 1), hw * 0.4 * shown, hh * 0.26 * shown, Color.WHITE)
			Art.ellipse(self, c + Vector2(0, 2), hw * 0.3 * shown, hh * 0.18 * shown, Color("#fdf0f4"))
		else:
			# Baskets appear one at a time as they're filled.
			var g := clampf(deal - h + 0.6, 0.0, 1.0)
			if g > 0.0:
				var bk := minf(hw * 0.8, hh * 0.75) / 46.0
				Art.sprite(self, "picnic_basket", c + Vector2(0, hh * 0.38), bk * g,
					Art.pivot("picnic_basket", Vector2(0.5, 1.0)))
	var bk_berry: float = lay.cell / 40.0
	var ik: float = lay.icell / 40.0
	for i in n:
		var pop := clampf((t - 0.2 - i * 0.012) / 0.2, 0.0, 1.0)
		if pop <= 0.0:
			continue
		var step := i / tt
		var k := clampf(deal - step, 0.0, 1.0)
		# Within a round, plates fill left to right.
		if share:
			k = clampf((deal - step) * 1.4 - (i % tt) * 0.4 / tt, 0.0, 1.0)
		var a: Vector2 = lay.pile[i]
		var b: Vector2 = lay.goal[i]
		var pos := a.lerp(b, ease(k, -2.0)) + Vector2(0, -sin(k * PI) * 50)
		var sc := lerpf(bk_berry, ik, k) * pop
		Art.sprite(self, "picnic_berry", pos, sc, Art.pivot("picnic_berry", Vector2(0.5, 0.5)))
	for s in bubbles:
		if share and s != bubbles.size() - 1:
			continue  # the plates show the latest count
		if share:
			# Every plate shows how many it has now (or just the first when there are lots).
			for h in (tt if tt <= 6 else 1):
				var c: Vector2 = lay.spots[h]
				_bubble(c + Vector2(hw * 0.38, -hh * 0.36), bubbles[s], Color("#e0527c"))
		else:
			var c: Vector2 = lay.spots[s]
			_bubble(c + Vector2(hw * 0.42, hh * 0.1), bubbles[s], Color("#b5762f"))


# ------------------------------------------------------------------ columns

func is_column() -> bool:
	return Game.is_column(problem)


## The hint button's words for this problem.
func help_label() -> String:
	if is_column():
		return "Line them up"
	if problem.get("op", "") == "div":
		return "Fill baskets" if problem.get("style", "") == "group" else "Help me share"
	return "Help me count"


## The hint button's next step for a column problem. Returns the button's new label.
func help_next() -> String:
	if col_stage == 0:
		line_up()
	else:
		start_steps()
	return "Show the steps"


func line_up() -> void:
	if col_stage >= 1:
		return
	col_stage = 1
	if t < intro_length():
		t = intro_length()
	Game.play("pop")
	Game.say(Game.COL_LINE_UP)


## Works the problem out: ones first, then tens, saying each step.
func start_steps() -> void:
	if col_stage == 0:
		col_stage = 1
	_build_phases()
	col_stage = 2
	counting = true
	_steps_at = t
	if _count_tw:
		_count_tw.kill()
	_count_tw = create_tween()
	for ph: Dictionary in _phases:
		_count_tw.tween_callback(func() -> void:
			Game.play("tick", 1.1)
			Game.say(ph.say))
		_count_tw.tween_interval(ph.dur)
	_count_tw.tween_callback(func() -> void:
		counting = false
		count_done.emit())


func _digits(n: int) -> Array:
	return [n / 10, n % 10]


## Phases of the worked steps, and the blocks before each (see _apply).
func _build_phases() -> void:
	_phases = []
	var a: int = problem.a
	var b: int = problem.b
	var at: int = a / 10
	var ao: int = a % 10
	var bt: int = b / 10
	var bo: int = b % 10
	if problem.op == "add":
		var s := ao + bo
		_phases.append({"kind": "ones_merge", "dur": 3.2, "col": "ones",
			"say": Game.line_col_ones_add(ao, bo, s)})
		if s >= 10:
			_phases.append({"kind": "carry", "dur": 3.6, "col": "ones",
				"say": [Game.COL_MAKE_TEN, Game.line_col_write_carry(s - 10)]})
		else:
			_phases.append({"kind": "write_ones", "dur": 1.6, "col": "ones", "say": Game.line_col_write(s)})
		var carry := 1 if s >= 10 else 0
		_phases.append({"kind": "tens_merge", "dur": 3.6, "col": "tens",
			"say": Game.line_col_tens_add(carry == 1, at, bt, at + bt + carry)})
	else:
		var ones := ao
		var tens := at
		if ao < bo:
			_phases.append({"kind": "borrow", "dur": 4.6, "col": "ones", "say": Game.line_col_borrow(ao, bo)})
			ones += 10
			tens -= 1
		_phases.append({"kind": "ones_take", "dur": maxf(3.0, bo * 0.3 + 1.6), "col": "ones",
			"say": Game.line_col_ones_sub(ones, bo, ones - bo)})
		_phases.append({"kind": "tens_take", "dur": maxf(3.0, bt * 0.4 + 1.6), "col": "tens",
			"say": Game.line_col_tens_sub(tens, bt, tens - bt)})
	_phases.append({"kind": "done", "dur": 1.2, "col": "", "say": Game.SO_WHAT})
	_states = [_start_state()]
	for ph in _phases:
		_states.append(_apply(_states[-1], ph.kind))


const YELLOW := Color("#ffd23f")
const PINK := Color("#ff6fa8")


## Blocks as colors: ar/br = tens (each an array of 10 colors), ao/bo = ones.
## Plus what's written in the columns.
func _start_state() -> Dictionary:
	var a: int = problem.a
	var b: int = problem.b
	var s := {"ar": [], "ao": [], "br": [], "bo": [], "eat_o": 0, "eat_t": 0,
		"w_ones": "", "w_tens": "", "carry": false, "borrow": false}
	var ca := YELLOW if problem.op == "add" else Color("#ff8c42")
	for i in a / 10:
		var rod: Array = []
		rod.resize(10)
		rod.fill(ca)
		s.ar.append(rod)
	for i in a % 10:
		s.ao.append(ca)
	if problem.op == "add":
		for i in b / 10:
			var rod: Array = []
			rod.resize(10)
			rod.fill(PINK)
			s.br.append(rod)
		for i in b % 10:
			s.bo.append(PINK)
	return s


func _apply(prev: Dictionary, kind: String) -> Dictionary:
	var s: Dictionary = prev.duplicate(true)
	var b: int = problem.b
	match kind:
		"ones_merge":
			s.ao.append_array(s.bo)
			s.bo = []
		"carry":
			s.ar.append(s.ao.slice(0, 10))
			s.ao = s.ao.slice(10)
			s.carry = true
			s.w_ones = str(s.ao.size())
		"write_ones":
			s.w_ones = str(s.ao.size())
		"tens_merge":
			s.ar.append_array(s.br)
			s.br = []
			s.w_tens = str(s.ar.size())
		"borrow":
			var rod: Array = s.ar.pop_back()
			s.ao.append_array(rod)
			s.borrow = true
		"ones_take":
			for i in b % 10:
				s.ao.pop_back()
			s.w_ones = str(s.ao.size())
		"tens_take":
			for i in b / 10:
				s.ar.pop_back()
			s.w_tens = str(s.ar.size()) if s.ar.size() > 0 else ""
	return s


## Which phase is playing and how far through it (0..1); phase -1 = before the steps.
func _phase_now() -> Array:
	if col_stage < 2 or _phases.is_empty():
		return [-1, 0.0]
	var e := t - _steps_at
	for i in _phases.size():
		var d: float = _phases[i].dur
		if e < d:
			return [i, e / d]
		e -= d
	return [_phases.size(), 1.0]


func _draw_column_problem() -> void:
	var lined := col_stage >= 1
	var blocks_r := Rect2(Vector2(size.x * 0.44, 0), Vector2(size.x * 0.56, size.y)) if lined \
		else Rect2(Vector2.ZERO, size)
	var ph := _phase_now()
	var idx: int = ph[0]
	var k: float = ph[1]
	var st: Dictionary
	if _states.is_empty():
		st = _start_state()
	else:
		st = _states[clampi(idx, 0, _states.size() - 1)]
	var kind: String = _phases[idx].kind if idx >= 0 and idx < _phases.size() else ""
	_draw_blocks(blocks_r, st, kind, k)
	if lined:
		var hi: String = _phases[idx].col if idx >= 0 and idx < _phases.size() else ""
		# What's written shows once a phase is done.
		var shown := st
		if idx >= 0 and idx < _phases.size() and k > 0.6 and kind in ["carry", "write_ones", "tens_merge", "ones_take", "tens_take", "borrow"]:
			shown = _states[idx + 1]
		_draw_columns(Rect2(Vector2.ZERO, Vector2(size.x * 0.42, size.y)), shown, hi)


## The numbers lined up: tens over tens, ones over ones, with carries and borrows.
func _draw_columns(r: Rect2, st: Dictionary, hi: String) -> void:
	var font := get_theme_default_font()
	var fs := int(minf(76.0, r.size.y / 4.6))
	var cw := fs * 0.78
	var x_ones := r.position.x + r.size.x * 0.7
	var x_tens := x_ones - cw
	var x_hund := x_tens - cw
	var y0 := r.position.y + fs * 1.55  # baseline of the top number
	var row := fs * 1.1
	var ink := Color("#3b2a20")
	# Column labels and the highlight for the column we're working on.
	for spec in [["tens", x_tens], ["ones", x_ones]]:
		var on: bool = hi == spec[0]
		if on:
			draw_style_box(Game.style(Color(1, 0.9, 0.35, 0.55), 16, 0, Color.WHITE, 0),
				Rect2(spec[1] - cw * 0.5, y0 - fs * 1.5, cw, row * 3.5))
		var lw := font.get_string_size(spec[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2(spec[1] - lw / 2, y0 - fs * 1.3), spec[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color("#8a6a4a"))
	var a: int = problem.a
	var b: int = problem.b
	var da := _digits(a)
	var db := _digits(b)
	var dig := func(d: String, x: float, y: float, col: Color, size_f := 1.0) -> void:
		var f := int(fs * size_f)
		var w := font.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
		draw_string(font, Vector2(x - w / 2, y), d, HORIZONTAL_ALIGNMENT_LEFT, -1, f, col)
	# Top number (with a borrow: tens crossed out, one less above; a small 1 by the ones).
	var ca := Color("#c77700") if problem.op == "add" else Color("#d9631e")
	if da[0] > 0:
		dig.call(str(da[0]), x_tens, y0, ca)
		if st.borrow:
			draw_line(Vector2(x_tens - cw * 0.35, y0 - fs * 0.15), Vector2(x_tens + cw * 0.35, y0 - fs * 0.6),
				Color("#e8434b"), 5.0)
			dig.call(str(da[0] - 1), x_tens + cw * 0.12, y0 - fs * 0.95, Color("#e8434b"), 0.5)
	dig.call(str(da[1]), x_ones, y0, ca)
	if st.borrow:
		dig.call("1", x_ones - cw * 0.42, y0 - fs * 0.55, Color("#e8434b"), 0.5)
	# The carried 1, small above the tens.
	if st.carry:
		dig.call("1", x_tens, y0 - fs * 0.95, Color("#e8434b"), 0.5)
	# Second number and the sign.
	var cb := Color("#d6337a") if problem.op == "add" else ink
	if db[0] > 0:
		dig.call(str(db[0]), x_tens, y0 + row, cb)
	dig.call(str(db[1]), x_ones, y0 + row, cb)
	dig.call("+" if problem.op == "add" else "−", x_hund - cw * 0.2, y0 + row, ink)
	var ly := y0 + row + fs * 0.32
	draw_line(Vector2(x_hund - cw * 0.7, ly), Vector2(x_ones + cw * 0.55, ly), ink, 5.0)
	# The answer, as it's worked out.
	var ry := ly + fs * 1.05
	if st.w_ones != "":
		dig.call(st.w_ones, x_ones, ry, Color("#2e8b57"))
	if st.w_tens != "":
		var tens: String = st.w_tens
		if tens.length() == 2:
			dig.call(tens[0], x_hund, ry, Color("#2e8b57"))
			dig.call(tens[1], x_tens, ry, Color("#2e8b57"))
		else:
			dig.call(tens, x_tens, ry, Color("#2e8b57"))


## Tens-and-ones blocks: tens are upright rods of 10, ones sit in ten-frames beside them.
## Adding: the first number on top, the second below. Taking away: just the first number.
func _draw_blocks(r: Rect2, st: Dictionary, kind: String, k: float) -> void:
	var two: bool = problem.op == "add"
	var c := minf(18.0, minf((r.size.y - 56) / (21.0 if two else 11.0), r.size.x / 21.0))
	var rod_w := c + 5
	var group_h := c * 10
	var gx := r.position.x + (r.size.x - (10 * rod_w + 14 + 4 * c + 12)) / 2.0
	var ya := r.position.y + (r.size.y - (group_h * 2 + 30 if two else group_h) - 22) / 2.0
	var yb := ya + group_h + 30
	var ones_x := gx + 10 * rod_w + 14
	var rod_pos := func(i: int, j: int, y: float) -> Vector2:
		return Vector2(gx + i * rod_w + c / 2, y + (9 - j) * c + c / 2)
	var one_pos := func(i: int, y: float) -> Vector2:
		var f := i / 10
		var m := i % 10
		return Vector2(ones_x + f * (2 * c + 12) + (m / 5) * c + c / 2, y + (4 - m % 5) * c + c / 2 + group_h - c * 5)
	var pop := clampf(t / 0.6, 0.0, 1.0)
	var e := ease(clampf(k, 0.0, 1.0), -2.2)
	var pieces: Array = []  # [pos, color, eaten]
	# Rods at rest (and moving ones).
	for i in st.ar.size():
		var rod: Array = st.ar[i]
		var leaving: bool = kind == "borrow" and i == st.ar.size() - 1
		var eaten_t := 0.0
		if kind == "tens_take" and i >= st.ar.size() - int(problem.b) / 10:
			var order: int = st.ar.size() - 1 - i
			eaten_t = clampf((k * _cur_dur() - 0.8 - order * 0.4) / 0.35, 0.0, 1.0)
		for j in rod.size():
			var p: Vector2 = rod_pos.call(i, j, ya)
			if leaving:
				var tgt: Vector2 = one_pos.call(st.ao.size() + j, ya)
				p = p.lerp(tgt, clampf((k * 4.6 - 1.6 - j * 0.06) / 1.2, 0.0, 1.0))
			pieces.append([p, rod[j], eaten_t])
	for i in st.ao.size():
		var p: Vector2 = one_pos.call(i, ya)
		var eaten_o := 0.0
		if kind == "carry" and i < 10:
			p = p.lerp(rod_pos.call(st.ar.size(), i, ya), e)
		elif kind == "carry":
			p = p.lerp(one_pos.call(i - 10, ya), e)
		if kind == "ones_take" and i >= st.ao.size() - int(problem.b) % 10:
			var order: int = st.ao.size() - 1 - i
			eaten_o = clampf((k * _cur_dur() - 0.8 - order * 0.3) / 0.3, 0.0, 1.0)
		pieces.append([p, st.ao[i], eaten_o])
	if two:
		for i in st.br.size():
			var rod: Array = st.br[i]
			for j in rod.size():
				var p: Vector2 = rod_pos.call(i, j, yb)
				if kind == "tens_merge":
					p = p.lerp(rod_pos.call(st.ar.size() + i, j, ya), clampf((k * 1.4 - 0.2 - i * 0.08), 0.0, 1.0))
				pieces.append([p, rod[j], 0.0])
		for i in st.bo.size():
			var p: Vector2 = one_pos.call(i, yb)
			if kind == "ones_merge":
				p = p.lerp(one_pos.call(st.ao.size() + i, ya), clampf(k * 1.5 - 0.15 - i * 0.05, 0.0, 1.0))
			pieces.append([p, st.bo[i], 0.0])
	# Planter boxes behind the tens and frames behind the ones.
	var box_col := Color(0.55, 0.36, 0.2, 0.18)
	for y in ([ya, yb] if two else [ya]):
		draw_style_box(Game.style(box_col, 10, 0, Color.WHITE, 0),
			Rect2(gx - 6, y - 6, 10 * rod_w + 4, group_h + 12))
		for f in 2:
			draw_style_box(Game.style(box_col, 10, 0, Color.WHITE, 0),
				Rect2(ones_x + f * (2 * c + 12) - 4, y + group_h - c * 5 - 4, 2 * c + 8, c * 5 + 8))
	for pc in pieces:
		var col: Color = pc[1]
		var p: Vector2 = pc[0]
		if problem.op == "add":
			Art.flower_head(self, "daisy", p, c / 62.0 * pop, col, Color("#fff4e0"))
		else:
			Art.carrot(self, p, c / 40.0 * pop, pc[2])
	# Labels: how many tens and ones in each group.
	var font := get_theme_default_font()
	var lab := func(y: float, tens: int, ones: int) -> void:
		var txt := "%d tens, %d ones" % [tens, ones]
		draw_string(font, Vector2(gx, y + group_h + 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#6b4a2a"))
	if kind == "" and col_stage < 2:
		lab.call(ya, st.ar.size(), st.ao.size())
		if two:
			lab.call(yb, st.br.size(), st.bo.size())


func _cur_dur() -> float:
	var ph := _phase_now()
	var i: int = ph[0]
	return _phases[i].dur if i >= 0 and i < _phases.size() else 1.0
