extends Control
## Grown-ups' progress report: how much she has practised, how each skill is going, a
## times-table map, the facts she finds tricky (with the wrong answers she picked and what
## they suggest), and her recent rounds. Everything comes from the save on this device
## (Game.data.stats, log and rounds_log). "Share" sends a text copy (share sheet or clipboard).

signal done

const DAY := 86400
const GREEN := Color("#59b84f")
const LIGHT_GREEN := Color("#a8d98a")
const YELLOW := Color("#ffd166")
const ORANGE := Color("#ff9f5a")
const RED := Color("#ef6f6c")
const NONE := Color("#e6e2da")
const INK := Color("#2b2d42")
const SOFT := Color("#4a5a6a")
const MODE_NAMES := {"mul": "Flower Rows (×)", "add": "Busy Bees (+)", "sub": "Bunny Snacks (−)",
	"div": "Picnic Share (÷)", "mix": "Garden Mix", "story": "Story Time"}
const WEEKDAYS := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var _status: Label
var _now := 0
var _bias := 0  # seconds to add to UTC for local time


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_now = int(Time.get_unix_time_from_system())
	_bias = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var bg := ColorRect.new()
	bg.color = Color("#f3efe6")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll := ScrollContainer.new()
	Game.place(scroll, Control.PRESET_FULL_RECT, Vector2(36, 16), Vector2(-72, -32))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	var title := _text("Progress Report", 44, Color("#2b4a6b"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var share := Game.button("Share", Color("#4c9aff"), 28, Vector2(150, 64))
	share.pressed.connect(_share)
	top.add_child(share)
	var back := Game.button("Done", Color("#59b84f"), 28, Vector2(150, 64))
	back.pressed.connect(func() -> void:
		Game.play("tap")
		done.emit())
	top.add_child(back)
	_status = _text("", 20, SOFT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_status)

	box.add_child(_tiles())
	box.add_child(_heading("Practice over the last 14 days"))
	box.add_child(_note("Problems answered each day. The color shows how many were right on the first try: green 90%+, yellow 75-89%, orange under 75%."))
	box.add_child(Doodle.make(_draw_days, Vector2(940, 190)))

	box.add_child(_heading("Skills"))
	box.add_child(_skills_table())

	box.add_child(_heading("Times tables map"))
	box.add_child(_note("Each square is one fact (row × column), counting both orders. Green: she knows it. Light green: getting there. Yellow: still learning. Orange or red: she has been getting it wrong lately. Gray: not practiced yet.\nA star means she also knows it quickly: right in under %d seconds, twice in a row. Stars on all 12 facts of a table open its Champion Challenge." % int(Game.FLUENT_SECS)))
	var map := HBoxContainer.new()
	map.add_theme_constant_override("separation", 30)
	box.add_child(map)
	var n := _table_size()
	map.add_child(Doodle.make(_draw_table_map, Vector2(36 + n * 34, 36 + n * 34)))
	map.add_child(_table_summary())

	box.add_child(_heading("Adding and taking away"))
	box.add_child(_note(_band_text()))

	box.add_child(_heading("Needs practice"))
	box.add_child(_note("The facts she has found hardest lately, the wrong answers she picked, and what they may mean. The game brings these back more often on its own."))
	box.add_child(_note(_tricky_text()))
	var slips := _slip_summary()
	if slips != "":
		box.add_child(_note(slips))

	box.add_child(_heading("Recent rounds"))
	box.add_child(_note(_rounds_text()))

	box.add_child(_heading("About this report"))
	box.add_child(_note("It is kept on this device only, inside the game's save. Detailed answers (times, wrong picks, days) are recorded from 7 Dec 2026 on; the all-time totals and times-table map include everything before that too. Reset in Settings erases it."))


# ------------------------------------------------------------------ data

func _day(d: int) -> int:
	return floori(float(d + _bias) / DAY)


func _when(d: int) -> String:
	var dt := Time.get_datetime_dict_from_unix_time(d + _bias)
	var h := int(dt.hour)
	var ampm := "am" if h < 12 else "pm"
	h = h % 12
	if h == 0:
		h = 12
	return "%s %d %s, %d:%02d%s" % [WEEKDAYS[int(dt.weekday)], int(dt.day), MONTHS[int(dt.month) - 1],
		h, int(dt.minute), ampm]


func _log() -> Array:
	return Game.data.get("log", [])


func _rounds() -> Array:
	return Game.data.get("rounds_log", [])


func _since(days: int) -> Array:
	var from := _day(_now) - days + 1
	return _log().filter(func(e: Dictionary) -> bool: return _day(int(e.d)) >= from)


static func _pct(right: int, total: int) -> String:
	return "–" if total == 0 else "%d%%" % roundi(100.0 * right / total)


static func _of(right: int, total: int) -> String:
	return "none yet" if total == 0 else "%s of %d" % [_pct(right, total), total]


static func _op(key: Variant) -> String:
	return String(key).split(":")[0]


## Combined all-time stats for a × b (both orders).
func _mul_stats(a: int, b: int) -> Dictionary:
	var out := {"right": 0, "wrong": 0, "streak": 0, "seen": false}
	for key in ["mul:%d:%d" % [a, b], "mul:%d:%d" % [b, a]]:
		if Game.data.stats.has(key):
			var st: Dictionary = Game.data.stats[key]
			out.seen = true
			out.right += int(st.right)
			out.wrong += int(st.wrong)
			out.streak = maxi(out.streak, int(st.streak))
		if a == b:
			break
	return out


func _fact_color(st: Dictionary) -> Color:
	if not st.seen:
		return NONE
	if st.streak == 0 and st.wrong > 0:
		return RED if st.wrong >= st.right else ORANGE
	if st.streak >= 3 or (st.wrong == 0 and st.right >= 2):
		return GREEN
	if st.streak >= 2:
		return LIGHT_GREEN
	return YELLOW


func _table_size() -> int:
	return Game.CHAMP_TOP


## What a wrong pick suggests, or "".
static func slip(key: String, w: int) -> String:
	var p := key.split(":")
	var a := int(p[1])
	var b := int(p[2])
	match p[0]:
		"div":
			if w == a and a != b:
				return "picked the number shared by"
			if w == a * b - a:
				return "took away instead of sharing"
			if absi(w - b) == 1:
				return "one off"
		"mul":
			var ans := a * b
			if w == a + b:
				return "added instead of multiplying"
			if w == ans + a or w == ans + b:
				return "one group too many"
			if w == ans - a or w == ans - b:
				return "one group too few"
			if absi(w - ans) == 1:
				return "off by one"
		"add":
			var ans := a + b
			if w == absi(a - b):
				return "took away instead of adding"
			if absi(w - ans) == 10:
				return "tens slip"
			if absi(w - ans) <= 2:
				return "off by %d" % absi(w - ans)
		"sub":
			var ans := a - b
			if w == a + b:
				return "added instead of taking away"
			if absi(w - ans) == 10:
				return "tens slip"
			if absi(w - ans) <= 2:
				return "off by %d" % absi(w - ans)
	return ""


static func fact_text(key: String) -> String:
	var p := key.split(":")
	var a := int(p[1])
	var b := int(p[2])
	match p[0]:
		"mul": return "%d × %d = %d" % [a, b, a * b]
		"div": return "%d ÷ %d = %d" % [a * b, a, b]
		"add": return "%d + %d = %d" % [a, b, a + b]
		_: return "%d − %d = %d" % [a, b, a - b]


# ------------------------------------------------------------------ sections

func _tiles() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var week := _since(7)
	var days := {}
	var right := 0
	for e: Dictionary in week:
		days[_day(int(e.d))] = true
		if e.ok:
			right += 1
	var mins := 0.0
	var from := _day(_now) - 6
	for r: Dictionary in _rounds():
		if _day(int(r.d)) >= from:
			mins += float(r.s) / 60.0
	var all_right := 0
	var all_total := 0
	for k in Game.data.stats:
		all_right += int(Game.data.stats[k].right)
		all_total += int(Game.data.stats[k].right) + int(Game.data.stats[k].wrong)
	for spec in [
			["%d of 7" % days.size(), "days practiced\nthis week"],
			[str(week.size()), "problems\nthis week"],
			[_pct(right, week.size()), "right first try\nthis week"],
			["%d min" % roundi(mins), "practice time\nthis week"],
			[_pct(all_right, all_total), "right first try\nall time (%d)" % int(Game.data.solved)]]:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Game.style(Color.WHITE, 20, 3, Color("#e6c79c"), 4))
		card.custom_minimum_size = Vector2(176, 120)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		var big := _text(spec[0], 40, Color("#2b4a6b"))
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(big)
		var small := _text(spec[1], 18, SOFT)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(small)
		row.add_child(card)
	return row


func _draw_days(ci: Control, _t: float) -> void:
	var font := get_theme_default_font()
	var today := _day(_now)
	var counts := {}
	var rights := {}
	for e: Dictionary in _since(14):
		var d := _day(int(e.d))
		counts[d] = int(counts.get(d, 0)) + 1
		if e.ok:
			rights[d] = int(rights.get(d, 0)) + 1
	var top := 1
	for d in counts:
		top = maxi(top, counts[d])
	var w := ci.size.x / 14.0
	var base := ci.size.y - 30
	ci.draw_line(Vector2(0, base), Vector2(ci.size.x, base), Color(0, 0, 0, 0.15), 2)
	for i in 14:
		var d := today - 13 + i
		var n: int = counts.get(d, 0)
		var x := i * w
		if n > 0:
			var acc := float(rights.get(d, 0)) / n
			var col := GREEN if acc >= 0.9 else (YELLOW if acc >= 0.75 else ORANGE)
			var h := (base - 26) * n / top
			ci.draw_style_box(Game.style(col, 8, 0, Color.WHITE, 0), Rect2(x + 8, base - h, w - 16, h))
			var s := str(n)
			var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			ci.draw_string(font, Vector2(x + w / 2 - sw / 2, base - h - 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
		var dt := Time.get_datetime_dict_from_unix_time(d * DAY)
		var lab := "Today" if d == today else "%s %d" % [WEEKDAYS[int(dt.weekday)].substr(0, 2), int(dt.day)]
		var lw := font.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		ci.draw_string(font, Vector2(x + w / 2 - lw / 2, base + 22), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, SOFT)


func _skills_table() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	for h in ["Skill", "Level now", "Last 7 days", "All time", "Answers"]:
		grid.add_child(_text(h, 22, Color("#6b4226")))
	var week := _since(7)
	var s: Dictionary = Game.data.settings
	var mul_tables: Array = s.tables.duplicate()
	mul_tables.sort()
	var levels := {
		"mul": "×%s up to ×%d" % [",".join(mul_tables.map(func(x: int) -> String: return str(x))), int(s.max_factor)],
		"add": "up to %d" % int(s.add_max),
		"sub": "up to %d" % int(s.get("sub_max", 20)),
		"div": "÷%s, answers to %d" % [",".join(Game.div_tables().map(func(x: int) -> String: return str(x))), int(s.get("div_max", 5))],
		"story": "%d per round" % Game.stories_per_round() if Game.stories_ready() else "not yet",
	}
	for skill in ["mul", "add", "sub", "div", "story"]:
		var wr := 0
		var wn := 0
		for e: Dictionary in week:
			var is_story := e.has("st")
			if (skill == "story" and is_story) or (skill != "story" and not is_story and _op(e.k) == skill):
				wn += 1
				if e.ok:
					wr += 1
		var ar := 0
		var an := 0
		if skill == "story":
			for e: Dictionary in _log():
				if e.has("st"):
					an += 1
					if e.ok:
						ar += 1
		else:
			for k in Game.data.stats:
				if _op(k) == skill:
					ar += int(Game.data.stats[k].right)
					an += int(Game.data.stats[k].right) + int(Game.data.stats[k].wrong)
		var name: String = {"mul": "Times tables", "add": "Adding", "sub": "Taking away", "div": "Sharing (÷)", "story": "Story problems"}[skill]
		for cell in [name, levels[skill], "%s  (%d)" % [_pct(wr, wn), wn], _pct(ar, an), str(an)]:
			grid.add_child(_text(cell, 22, INK))
	return grid


func _draw_table_map(ci: Control, _t: float) -> void:
	var font := get_theme_default_font()
	var n := _table_size()
	var c := 34.0
	for i in n:
		var s := str(i + 1)
		var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		ci.draw_string(font, Vector2(36 + i * c + c / 2 - sw / 2, 24), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SOFT)
		ci.draw_string(font, Vector2(30 - sw, 36 + i * c + c / 2 + 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SOFT)
	for a in range(1, n + 1):
		for b in range(1, n + 1):
			var col := _fact_color(_mul_stats(a, b))
			ci.draw_rect(Rect2(36 + (b - 1) * c + 2, 36 + (a - 1) * c + 2, c - 4, c - 4), col)
			if Game.fact_fluent(a, b):
				Art.icon(ci, "gold_star", Vector2(36 + (b - 0.5) * c, 36 + (a - 0.5) * c), 20)


## The facts of a table she hasn't got quickly twice in a row yet: what's left before its Challenge.
static func slow_facts(table: int) -> Array:
	return range(1, Game.CHAMP_TOP + 1).filter(func(f: int) -> bool: return not Game.fact_fluent(table, f))


func _table_summary() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(_text("By table", 24, Color("#6b4226")))
	var n := _table_size()
	for a in range(1, n + 1):
		var known := 0
		var shaky := 0
		var seen := 0
		for b in range(1, n + 1):
			var st := _mul_stats(a, b)
			if not st.seen:
				continue
			seen += 1
			var col := _fact_color(st)
			if col == GREEN or col == LIGHT_GREEN:
				known += 1
			elif col == RED or col == ORANGE:
				shaky += 1
		if seen == 0:
			continue
		var line := "×%d:  knows %d of %d" % [a, known, n]
		if Game.CHAMP_TABLES.has(a):
			var left := slow_facts(a)
			if Game.is_champion(a):
				line += ",  champion!"
			elif left.is_empty():
				line += ",  Challenge is open!"
			else:
				line += ",  quick on %d" % (n - left.size())
				if left.size() <= 4:
					line += "  (left: %s)" % ", ".join(left.map(func(f: int) -> String: return "×%d" % f))
		if shaky > 0:
			line += ",  %d tricky" % shaky
		v.add_child(_text(line, 20, INK))
	return v


## Adding and taking away: how she does by size, and with or without crossing ten.
func _band_text() -> String:
	var lines: Array = []
	for op in ["add", "sub"]:
		var bands := [[10, 0, 0], [20, 0, 0], [50, 0, 0], [100, 0, 0]]
		var cross := [0, 0]
		var plain := [0, 0]
		for k in Game.data.stats:
			if _op(k) != op:
				continue
			var p: PackedStringArray = String(k).split(":")
			var a := int(p[1])
			var b := int(p[2])
			var st: Dictionary = Game.data.stats[k]
			var r := int(st.right)
			var tot := r + int(st.wrong)
			var big := a + b if op == "add" else a
			for band in bands:
				if big <= band[0]:
					band[1] += r
					band[2] += tot
					break
			# Crossing ten: the ones don't fit (adding) or aren't enough (taking away).
			var crosses := (a % 10 + b % 10 >= 10) if op == "add" else (a % 10 < b % 10)
			var tgt := cross if crosses else plain
			tgt[0] += r
			tgt[1] += tot
		var parts: Array = []
		var lo := 0
		for band in bands:
			if band[2] > 0:
				parts.append("%d-%d: %s of %d" % [lo + 1, band[0], _pct(band[1], band[2]), band[2]])
			lo = band[0]
		var name := "Adding" if op == "add" else "Taking away"
		if parts.is_empty():
			lines.append("%s: not practiced yet." % name)
			continue
		lines.append("%s (right first try, by biggest number):  %s" % [name, ",   ".join(parts)])
		lines.append("      Crossing ten (like %s): %s.   Not crossing: %s." % [
			"8 + 5" if op == "add" else "13 − 5", _of(cross[0], cross[1]), _of(plain[0], plain[1])])
	return "\n".join(lines)


## The hardest facts lately, with what she picked.
func _tricky() -> Array:
	var per := {}
	var recent := _log().slice(-600)
	for e: Dictionary in recent:
		var k: String = e.k
		if not per.has(k):
			per[k] = {"n": 0, "ok": 0, "picks": []}
		per[k].n += 1
		if e.ok:
			per[k].ok += 1
		for w in e.get("w", []):
			per[k].picks.append(int(w))
	var out: Array = []
	for k in Game.data.stats:
		var st: Dictionary = Game.data.stats[k]
		var miss := int(st.wrong)
		if miss == 0:
			continue
		var r: Dictionary = per.get(k, {"n": 0, "ok": 0, "picks": []})
		var score := float(r.n - r.ok) * 2.0 + miss - int(st.streak) * 1.5
		if score <= 0:
			continue
		out.append({"k": k, "score": score, "st": st, "r": r})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return out.slice(0, 10)


func _tricky_text() -> String:
	var rows := _tricky()
	if rows.is_empty():
		return "Nothing stands out yet. Nice!"
	var lines: Array = []
	for t: Dictionary in rows:
		var st: Dictionary = t.st
		var tot := int(st.right) + int(st.wrong)
		var line := "%s   right first try %d of %d times" % [fact_text(t.k), int(st.right), tot]
		if int(st.streak) > 0:
			line += " (last %d right)" % int(st.streak)
		var picks: Array = t.r.picks
		if not picks.is_empty():
			var seen := {}
			var shown: Array = []
			for w in picks:
				if seen.has(w):
					continue
				seen[w] = true
				var why := slip(t.k, w)
				shown.append(str(w) + (" (%s)" % why if why != "" else ""))
			line += ".   She picked: " + ", ".join(shown.slice(0, 4))
		lines.append("•  " + line)
	return "\n".join(lines)


func _slip_summary() -> String:
	var counts := {}
	var total := 0
	for e: Dictionary in _log():
		for w in e.get("w", []):
			total += 1
			var why := slip(e.k, int(w))
			if why != "":
				counts[why] = int(counts.get(why, 0)) + 1
	if total == 0:
		return ""
	var keys := counts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return counts[a] > counts[b])
	var parts: Array = []
	for k in keys.slice(0, 4):
		parts.append("%s (%d)" % [k, counts[k]])
	if parts.is_empty():
		return "Wrong picks so far: %d, with no common pattern." % total
	return "Most common kinds of slip, out of %d wrong picks:  %s." % [total, ",  ".join(parts)]


func _rounds_text() -> String:
	var rs := _rounds()
	if rs.is_empty():
		return "No rounds recorded yet."
	var lines: Array = []
	for i in range(rs.size() - 1, maxi(-1, rs.size() - 13), -1):
		var r: Dictionary = rs[i]
		var m: String = r.m
		var name: String = MODE_NAMES.get(m, "Times %s" % m.split(":")[-1] if m.begins_with("table") else m)
		lines.append("%s     %s     %d of %d right first try     %s" % [_when(int(r.d)), name,
			int(r.r), int(r.n), _duration(int(r.s))])
	return "\n".join(lines)


static func _duration(s: int) -> String:
	if s < 60:
		return "%d sec" % s
	return "%d min %d sec" % [s / 60, s % 60]


# ------------------------------------------------------------------ share

## A plain-text copy of the report.
func report_text() -> String:
	var lines: Array = ["Math Garden progress report, %s" % _when(_now), ""]
	var week := _since(7)
	var right := week.filter(func(e: Dictionary) -> bool: return e.ok).size()
	lines.append("This week: %d problems, %s right on the first try." % [week.size(), _pct(right, week.size())])
	lines.append("All time: %d problems solved, %d rounds." % [int(Game.data.solved), int(Game.data.rounds)])
	lines.append("")
	lines.append("Needs practice:")
	lines.append(_tricky_text())
	var slips := _slip_summary()
	if slips != "":
		lines.append(slips)
	lines.append("")
	lines.append(_band_text())
	lines.append("")
	lines.append("Recent rounds:")
	lines.append(_rounds_text())
	return "\n".join(lines)


func _share() -> void:
	Game.play("tap")
	var text := report_text()
	if OS.has_feature("web"):
		var js := """(function (t) {
			if (navigator.share) {
				navigator.share({title: 'Math Garden report', text: t}).catch(function () {
					if (navigator.clipboard) navigator.clipboard.writeText(t);
				});
				return 'share';
			}
			if (navigator.clipboard) { navigator.clipboard.writeText(t); return 'copied'; }
			return 'none';
		})(%s)""" % JSON.stringify(text)
		var how: Variant = JavaScriptBridge.eval(js, true)
		_status.text = "Opening the share menu…" if how == "share" else (
			"Report copied. Paste it into a message or email." if how == "copied"
			else "This browser can't share or copy.")
	else:
		DisplayServer.clipboard_set(text)
		_status.text = "Report copied. Paste it into a message or email."


# ------------------------------------------------------------------ ui bits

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
	var l := _text(s, 20, SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(900, 0)
	return l
