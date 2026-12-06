class_name Cat
## Biscuit, the garden cat who gardens with her and cheers her on.
## Drawn with shapes like the rest of the art. draw() puts her feet at `feet`;
## s = 1.0 is about 150 px tall. As she solves problems Biscuit levels up and earns
## things to wear and garden tools (the tools really work in the garden).

const FUR := Color("#f5a54a")
const FUR_DARK := Color("#d9822b")
const CREAM := Color("#fff1dc")
const PINK := Color("#ff9eb5")
const INK := Color("#3a2a2a")
const EDGE := Color("#9a5420")

## Problems solved to reach each level (level 1 is the start).
const LEVEL_AT := [0, 12, 30, 54, 84, 120, 162, 210, 264, 324, 390]
## One reward per level from level 2. kind "wear" goes in a slot; kind "tool" is for the garden.
const REWARDS := [
	{"id": "hat", "name": "Sun Hat", "kind": "wear", "slot": "head",
		"says": "Hooray, a sun hat! Now I won't get too hot."},
	{"id": "seedbag", "name": "Seed Bag", "kind": "tool",
		"says": "With my seed bag, you can plant a whole bunch of flowers with one tap!"},
	{"id": "scarf", "name": "Polka Dot Scarf", "kind": "wear", "slot": "neck",
		"says": "Ooh, a polka dot scarf! How fancy!"},
	{"id": "plan", "name": "Garden Plan", "kind": "tool",
		"says": "My garden plan shows you where to plant next!"},
	{"id": "glasses", "name": "Star Sunglasses", "kind": "wear", "slot": "face",
		"says": "Star sunglasses! I feel like a superstar!"},
	{"id": "wheelbarrow", "name": "Wheelbarrow", "kind": "tool",
		"says": "My wheelbarrow can carry giant flowers!"},
	{"id": "crown", "name": "Flower Crown", "kind": "wear", "slot": "head",
		"says": "A flower crown! I feel like the queen of the garden!"},
	{"id": "brush", "name": "Flower Brush", "kind": "tool",
		"says": "With my flower brush, you can paint flowers with your finger!"},
	{"id": "boots", "name": "Rain Boots", "kind": "wear", "slot": "feet",
		"says": "Rain boots! Now I can splash in puddles!"},
	{"id": "medal", "name": "Gold Medal", "kind": "wear", "slot": "neck",
		"says": "A gold medal! You're a master gardener!"},
]


static func level_for(solved: int) -> int:
	var lv := 0
	for at in LEVEL_AT:
		if solved >= at:
			lv += 1
	return lv


## Problems needed for the next level, or -1 at the top level.
static func next_level_at(level: int) -> int:
	return LEVEL_AT[level] if level < LEVEL_AT.size() else -1


static func reward(id: String) -> Dictionary:
	for r in REWARDS:
		if r.id == id:
			return r
	return {}


## The level that unlocks a reward.
static func reward_level(id: String) -> int:
	for i in REWARDS.size():
		if REWARDS[i].id == id:
			return i + 2
	return 99


# ------------------------------------------------------------------ drawing

## o: mood (idle, happy, cheer, wave, encourage, think), talk (bool), wear {slot: id},
## tool (what she holds: trowel, seedbag, brush, can, plan, ""), look (-1..1 eyes sideways).
static func draw(ci: CanvasItem, feet: Vector2, s: float, t: float, o := {}) -> void:
	var mood: String = o.get("mood", "idle")
	var talk: bool = o.get("talk", false)
	var wear: Dictionary = o.get("wear", {})
	var held: String = o.get("tool", "")
	var hop := 0.0
	if mood == "happy":
		hop = absf(sin(t * 8.0)) * 9.0
	elif mood == "cheer":
		hop = absf(sin(t * 6.0)) * 16.0
	var o2 := feet + Vector2(0, -hop * s)
	var P := func(x: float, y: float) -> Vector2: return o2 + Vector2(x, y) * s
	var breathe := sin(t * 2.4) * 1.0

	# Shadow stays on the ground while she hops.
	Art.ellipse(ci, feet + Vector2(0, 2) * s, (40 - hop * 0.8) * s, 9 * s, Color(0, 0, 0, 0.14))

	# Tail, swishing behind her.
	var tail := PackedVector2Array()
	var swish := sin(t * 2.0) * (1.6 if mood in ["happy", "cheer"] else 1.0)
	for i in 13:
		var u := i / 12.0
		tail.append(P.call(24 + 30 * u + swish * 10 * u * u, -12 - 62 * u + swish * 4 * u)
			+ Vector2(sin(u * 3.0) * 8, 0) * s * u)
	ci.draw_polyline(tail, EDGE, 15 * s, true)
	ci.draw_polyline(tail, FUR, 11 * s, true)
	Art.circle(ci, tail[12], 7.5 * s, EDGE)
	Art.circle(ci, tail[12], 5.5 * s, FUR_DARK)
	for k in [4, 8]:
		Art.circle(ci, tail[k], 5.0 * s, FUR_DARK)

	# Body and tummy.
	_blob(ci, P.call(0, -40 - breathe * 0.5), 34 * s, (39 + breathe) * s, FUR, s)
	Art.ellipse(ci, P.call(0, -30), 31 * s, 26 * s, Color(FUR_DARK, 0.22))
	Art.ellipse(ci, P.call(0, -34), 20 * s, 25 * s, CREAM)
	Art.ellipse(ci, P.call(-6, -44), 8 * s, 10 * s, Color(1, 1, 1, 0.35))
	for side in [-1.0, 1.0]:
		Art.line(ci, P.call(side * 31, -52), P.call(side * 23, -50), FUR_DARK, 4 * s)
		Art.line(ci, P.call(side * 32, -40), P.call(side * 24, -39), FUR_DARK, 4 * s)

	# Feet, or rain boots.
	if wear.get("feet", "") == "boots":
		for side in [-1.0, 1.0]:
			_boot(ci, P.call(side * 16, 0), s, side)
	else:
		for side in [-1.0, 1.0]:
			_blob(ci, P.call(side * 16, -5), 13 * s, 8 * s, CREAM, s)
			for k in [-4.0, 0.0, 4.0]:
				Art.line(ci, P.call(side * 16 + k, -9), P.call(side * 16 + k, -5), Color(EDGE, 0.5), 1.5 * s)

	# Things worn round the neck.
	match wear.get("neck", ""):
		"scarf": _scarf(ci, P, s, t)
		"medal": _medal(ci, P, s)

	# Arms: where her paws go depends on her mood and what she holds.
	var left := Vector2(-15, -30)
	var right := Vector2(15, -30)
	if held != "":
		right = Vector2(33, -40)
	match mood:
		"wave":
			left = Vector2(-50 + sin(t * 10.0) * 7, -94)
		"cheer":
			left = Vector2(-46, -104)
			right = Vector2(46, -104)
		"encourage":
			left = Vector2(-44, -82 + sin(t * 6.0) * 3)
		"think":
			left = Vector2(-8, -76)
	for arm in [[Vector2(-26, -60), left], [Vector2(26, -60), right]]:
		var a: Vector2 = P.call(arm[0].x, arm[0].y)
		var b: Vector2 = P.call(arm[1].x, arm[1].y)
		Art.line(ci, a, b, EDGE, 15 * s)
		Art.line(ci, a, b, FUR, 11 * s)
	if held != "" and mood != "cheer":
		draw_tool(ci, held, P.call(right.x, right.y), s, t)
	for pw in [left, right]:
		_blob(ci, P.call(pw.x, pw.y), 7.5 * s, 7 * s, CREAM, s)
	if mood == "encourage":  # a little thumbs-up
		_blob(ci, P.call(left.x + 1, left.y - 8), 3 * s, 5 * s, CREAM, s)

	_head(ci, P, s, t, mood, talk, wear, o.get("look", 0.0))


static func _head(ci: CanvasItem, P: Callable, s: float, t: float, mood: String, talk: bool,
		wear: Dictionary, look: float) -> void:
	var tilt := 0.0
	if mood == "think" or mood == "encourage":
		tilt = 4.0
	var H := func(x: float, y: float) -> Vector2: return P.call(x + tilt * (y + 98) / -40.0, y)
	# Ears (behind the head). They twitch now and then.
	var twitch := 3.0 if fmod(t, 5.3) < 0.15 else 0.0
	for side in [-1.0, 1.0]:
		var ear := PackedVector2Array([H.call(side * 36, -110), H.call(side * 8, -126),
			H.call(side * (33 + twitch), -150)])
		_poly(ci, ear, FUR, s)
		var inner := PackedVector2Array([H.call(side * 30, -115), H.call(side * 14, -124),
			H.call(side * (29 + twitch), -141)])
		ci.draw_colored_polygon(inner, PINK)
	_blob(ci, H.call(0, -98), 42 * s, 35 * s, FUR, s)
	Art.ellipse(ci, H.call(0, -88), 38 * s, 22 * s, Color(FUR_DARK, 0.18))
	Art.ellipse(ci, H.call(-14, -116), 15 * s, 8 * s, Color(1, 1, 1, 0.2), -0.3)
	for x in [-8.0, 0.0, 8.0]:
		Art.line(ci, H.call(x, -130), H.call(x * 0.8, -119), FUR_DARK, 4 * s)
	for side in [-1.0, 1.0]:
		Art.line(ci, H.call(side * 41, -100), H.call(side * 33, -98), FUR_DARK, 3.5 * s)
	Art.ellipse(ci, H.call(0, -86), 18 * s, 12 * s, CREAM)
	for side in [-1.0, 1.0]:
		Art.circle(ci, H.call(side * 26, -88), 6 * s, Color(PINK, 0.6))

	# Eyes.
	var blink := fmod(t + 0.7, 3.7) < 0.13
	var happy := mood in ["happy", "cheer"]
	for side in [-1.0, 1.0]:
		var e: Vector2 = H.call(side * 14, -102)
		if happy:
			ci.draw_arc(e + Vector2(0, 4) * s, 7 * s, PI + 0.35, TAU - 0.35, 12, INK, 3.5 * s, true)
		elif blink:
			Art.line(ci, e + Vector2(-6, 0) * s, e + Vector2(6, 0) * s, INK, 3 * s)
		else:
			var lk := Vector2(look * 2.5, 0) * s
			Art.ellipse(ci, e + lk, 6.5 * s, 8.5 * s, INK)
			Art.circle(ci, e + lk + Vector2(2, -3) * s, 2.6 * s, Color.WHITE)
			Art.circle(ci, e + lk + Vector2(-2, 3) * s, 1.2 * s, Color(1, 1, 1, 0.8))
	if wear.get("face", "") == "glasses":
		_glasses(ci, H, s)

	# Nose, mouth and whiskers.
	ci.draw_colored_polygon(PackedVector2Array([H.call(-4.5, -93), H.call(4.5, -93), H.call(0, -88.5)]),
		Color("#ff7aa2"))
	if talk or mood == "cheer":
		var open := 0.45 + 0.55 * absf(sin(t * 15.0)) if talk else 0.9
		Art.ellipse(ci, H.call(0, -82), 6.5 * s, 5.5 * s * open + 1.0 * s, Color("#a83b4b"))
		Art.ellipse(ci, H.call(0, -80 + 2 * (1.0 - open)), 3.5 * s, 2.2 * s * open, Color("#ff8fa8"))
	else:
		var m: Vector2 = H.call(0, -88)
		ci.draw_arc(m + Vector2(-4, 0) * s, 4 * s, 0.25, PI - 0.25, 10, INK, 2.2 * s, true)
		ci.draw_arc(m + Vector2(4, 0) * s, 4 * s, 0.25, PI - 0.25, 10, INK, 2.2 * s, true)
	for side in [-1.0, 1.0]:
		for k in [-1.0, 1.0]:
			Art.line(ci, H.call(side * 19, -88 + k * 2), H.call(side * 42, -91 + k * 6), Color(INK, 0.45),
				1.6 * s)

	match wear.get("head", ""):
		"hat": _hat(ci, H, s, t)
		"crown": _crown(ci, H, s, t)


## A filled ellipse with a soft cartoon outline.
static func _blob(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, s: float, rot := 0.0) -> void:
	Art.ellipse(ci, c, rx + 2.2 * s, ry + 2.2 * s, EDGE, rot)
	Art.ellipse(ci, c, rx, ry, col, rot)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, s: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, EDGE, 4.4 * s, true)
	ci.draw_colored_polygon(pts, col)


# ------------------------------------------------------------------ things to wear

static func _hat(ci: CanvasItem, H: Callable, s: float, t: float) -> void:
	var straw := Color("#f2cf6b")
	var edge := Color("#c99b3a")
	Art.ellipse(ci, H.call(0, -124), 56 * s, 13 * s, edge)
	Art.ellipse(ci, H.call(0, -124), 53 * s, 10.5 * s, straw)
	var crown := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		crown.append(H.call(cos(a) * 27, -126 + sin(a) * 24))
	_poly(ci, crown, straw, s * 0.6)
	var band := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		band.append(H.call(cos(a) * 27, -126 + sin(a) * 2))
	for i in 17:
		var a := TAU - PI * i / 16.0
		band.append(H.call(cos(a) * 27, -134 + sin(a) * 2))
	ci.draw_colored_polygon(band, Color("#ff5d8f"))
	Art.flower_head(ci, "daisy", H.call(18, -131), 0.32 * s, Color.WHITE, Color("#ffd23f"), sin(t * 2) * 0.1)


static func _crown(ci: CanvasItem, H: Callable, s: float, t: float) -> void:
	var cols := [Color("#ff5d8f"), Color("#ffd23f"), Color("#c77dff"), Color("#ff8c42"),
		Color("#4c9aff"), Color("#ff9ec4"), Color("#9be564")]
	for i in 7:
		var a := PI + 0.35 + (PI - 0.7) * i / 6.0
		var p: Vector2 = H.call(cos(a) * 36, -112 + sin(a) * 22)
		Art.circle(ci, p + Vector2(0, 5) * s, 5 * s, Art.LEAF)
	for i in 7:
		var a := PI + 0.35 + (PI - 0.7) * i / 6.0
		var p: Vector2 = H.call(cos(a) * 36, -112 + sin(a) * 22)
		Art.flower_head(ci, "daisy", p, 0.3 * s, cols[i], Color("#fff4a3"), sin(t * 2 + i) * 0.08)


static func _glasses(ci: CanvasItem, H: Callable, s: float) -> void:
	Art.line(ci, H.call(-6, -103), H.call(6, -103), Color("#ff5d8f"), 3 * s)
	for side in [-1.0, 1.0]:
		var c: Vector2 = H.call(side * 15, -102)
		ci.draw_colored_polygon(Art.star_pts(c, 15 * s, 7.5 * s), Color("#ff5d8f"))
		ci.draw_colored_polygon(Art.star_pts(c, 11 * s, 5.5 * s), Color("#3b2f5c"))
		Art.circle(ci, c + Vector2(-3, -3) * s, 2 * s, Color(1, 1, 1, 0.7))


static func _scarf(ci: CanvasItem, P: Callable, s: float, t: float) -> void:
	var red := Color("#e8434b")
	var flap := sin(t * 3.0) * 2.0
	var tail := PackedVector2Array([P.call(6, -60), P.call(18, -60), P.call(24 + flap, -32),
		P.call(12 + flap, -30)])
	_poly(ci, tail, red, s * 0.6)
	_blob(ci, P.call(0, -62), 31 * s, 9 * s, red, s * 0.6)
	for d in [Vector2(-20, -63), Vector2(-7, -60), Vector2(7, -64), Vector2(20, -61),
			Vector2(16, -46), Vector2(19 + flap, -36)]:
		Art.circle(ci, P.call(d.x, d.y), 2.6 * s, Color.WHITE)


static func _medal(ci: CanvasItem, P: Callable, s: float) -> void:
	var blue := Color("#4c9aff")
	Art.line(ci, P.call(-14, -68), P.call(0, -50), blue, 7 * s)
	Art.line(ci, P.call(14, -68), P.call(0, -50), blue.darkened(0.15), 7 * s)
	Art.circle(ci, P.call(0, -44), 12 * s, Color("#e0a800"))
	Art.circle(ci, P.call(0, -44), 9.5 * s, Color("#ffd23f"))
	ci.draw_colored_polygon(Art.star_pts(P.call(0, -44), 6.5 * s, 2.8 * s), Color("#fff4a3"))


static func _boot(ci: CanvasItem, base: Vector2, s: float, side: float) -> void:
	var yellow := Color("#ffd23f")
	var pts := PackedVector2Array([base + Vector2(-10, -24) * s, base + Vector2(10, -24) * s,
		base + Vector2(10, -6) * s, base + Vector2(10 + side * 6, -6) * s,
		base + Vector2(10 + side * 6, 0) * s, base + Vector2(-10, 0) * s])
	if side < 0:
		pts = PackedVector2Array([base + Vector2(-10, -24) * s, base + Vector2(10, -24) * s,
			base + Vector2(10, 0) * s, base + Vector2(-16, 0) * s, base + Vector2(-16, -6) * s,
			base + Vector2(-10, -6) * s])
	_poly(ci, pts, yellow, s * 0.7)
	ci.draw_rect(Rect2(base + Vector2(-11, -26) * s, Vector2(22, 5) * s), Color("#f0a500"))
	ci.draw_rect(Rect2(base + Vector2(-11 + minf(0, side * 6), -3) * s, Vector2(22 + 6, 3) * s), Color("#c47f00"))


# ------------------------------------------------------------------ tools

## Draws a tool held at `grip` (where her paw is).
static func draw_tool(ci: CanvasItem, id: String, grip: Vector2, s: float, t: float) -> void:
	var wood := Color("#a8714a")
	var metal := Color("#b8c2c8")
	match id:
		"trowel":
			Art.line(ci, grip + Vector2(0, -12) * s, grip + Vector2(0, 8) * s, wood, 6 * s)
			var blade := PackedVector2Array([grip + Vector2(-8, 8) * s, grip + Vector2(8, 8) * s,
				grip + Vector2(5, 26) * s, grip + Vector2(0, 34) * s, grip + Vector2(-5, 26) * s])
			_poly(ci, blade, metal, s * 0.5)
		"seedbag":
			Art.line(ci, grip, grip + Vector2(0, 10) * s, Color("#8a5a44"), 2.5 * s)
			_blob(ci, grip + Vector2(0, 26) * s, 15 * s, 16 * s, Color("#d9b37a"), s * 0.6)
			Art.ellipse(ci, grip + Vector2(0, 11) * s, 7 * s, 3.5 * s, Color("#b08850"))
			for d in [Vector2(-5, 24), Vector2(4, 30), Vector2(3, 20), Vector2(-3, 33)]:
				Art.ellipse(ci, grip + d * s, 2.2 * s, 3 * s, Color("#8a5a44"), 0.4)
		"brush":
			Art.line(ci, grip + Vector2(-6, 14) * s, grip + Vector2(8, -22) * s, wood, 5.5 * s)
			Art.line(ci, grip + Vector2(8, -22) * s, grip + Vector2(10, -28) * s, metal, 6.5 * s)
			var tip := grip + Vector2(12, -36) * s
			for i in 5:
				var a := TAU * i / 5 + t
				Art.circle(ci, tip + Vector2(cos(a), sin(a)) * 5 * s, 4 * s, Color.from_hsv(i / 5.0, 0.55, 1.0))
			Art.circle(ci, tip, 3.5 * s, Color("#ffd23f"))
		"can":
			var blue := Color("#4c9aff")
			ci.draw_arc(grip + Vector2(14, 6) * s, 12 * s, PI, TAU, 12, blue.darkened(0.25), 4 * s, true)
			Art.line(ci, grip + Vector2(26, 20) * s, grip + Vector2(44, 2) * s, blue.darkened(0.15), 5 * s)
			Art.ellipse(ci, grip + Vector2(46, 0) * s, 4 * s, 5 * s, blue.darkened(0.25), 0.8)
			var body := PackedVector2Array([grip + Vector2(2, 6) * s, grip + Vector2(28, 6) * s,
				grip + Vector2(30, 32) * s, grip + Vector2(0, 32) * s])
			_poly(ci, body, blue, s * 0.6)
			Art.circle(ci, grip + Vector2(15, 19) * s, 4 * s, Color(1, 1, 1, 0.5))
		"plan":
			var board := Rect2(grip + Vector2(-4, -20) * s, Vector2(30, 38) * s)
			ci.draw_rect(board.grow(1.5 * s), EDGE)
			ci.draw_rect(board, Color("#c98b4a"))
			ci.draw_rect(Rect2(board.position + Vector2(3, 5) * s, Vector2(24, 30) * s), Color.WHITE)
			ci.draw_rect(Rect2(board.position + Vector2(10, -2) * s, Vector2(10, 5) * s), metal)
			for k in 3:
				var y := 12.0 + k * 8
				Art.line(ci, board.position + Vector2(6, y) * s, board.position + Vector2(9, y + 2) * s, Art.LEAF, 2 * s)
				Art.line(ci, board.position + Vector2(9, y + 2) * s, board.position + Vector2(13, y - 3) * s, Art.LEAF, 2 * s)
				Art.line(ci, board.position + Vector2(15, y) * s, board.position + Vector2(24, y) * s, Color("#c4c9cc"), 2 * s)


static func wheelbarrow(ci: CanvasItem, base: Vector2, s: float, t: float) -> void:
	var red := Color("#e8434b")
	Art.ellipse(ci, base + Vector2(0, 2) * s, 40 * s, 7 * s, Color(0, 0, 0, 0.12))
	Art.line(ci, base + Vector2(-10, -14) * s, base + Vector2(-44, -30) * s, Color("#a8714a"), 5 * s)
	Art.line(ci, base + Vector2(-16, -10) * s, base + Vector2(-18, 0) * s, Color("#6b4226"), 4 * s)
	for i in 5:
		var a := float(i)
		Art.flower_head(ci, ["daisy", "tulip", "sunflower", "rose", "star"][i],
			base + Vector2(-18 + a * 10, -40 - absf(a - 2) * -3) * s, 0.42 * s,
			Color.from_hsv(a / 5.0, 0.6, 1.0), Color("#ffd23f"), sin(t * 2 + a) * 0.1)
	var tub := PackedVector2Array([base + Vector2(-26, -34) * s, base + Vector2(30, -34) * s,
		base + Vector2(20, -10) * s, base + Vector2(-16, -10) * s])
	_poly(ci, tub, red, s * 0.6)
	Art.circle(ci, base + Vector2(16, -9) * s, 10 * s, Color("#2b2d42"))
	Art.circle(ci, base + Vector2(16, -9) * s, 4 * s, Color("#b8c2c8"))


## A reward drawn on its own, centered at c (for the wardrobe and level-up card).
static func reward_icon(ci: CanvasItem, id: String, c: Vector2, s: float, t: float) -> void:
	var H := func(x: float, y: float) -> Vector2: return c + Vector2(x, y + 112) * s
	match id:
		"hat": _hat(ci, H, s, t)
		"crown": _crown(ci, func(x: float, y: float) -> Vector2: return c + Vector2(x, y + 100) * s, s, t)
		"glasses": _glasses(ci, func(x: float, y: float) -> Vector2: return c + Vector2(x, y + 102) * s, s)
		"scarf": _scarf(ci, func(x: float, y: float) -> Vector2: return c + Vector2(x, y + 50) * s, s, t)
		"medal": _medal(ci, func(x: float, y: float) -> Vector2: return c + Vector2(x, y + 54) * s, s)
		"boots":
			_boot(ci, c + Vector2(-14, 14) * s, s, -1.0)
			_boot(ci, c + Vector2(14, 14) * s, s, 1.0)
		"wheelbarrow": wheelbarrow(ci, c + Vector2(4, 22) * s, s, t)
		"seedbag": draw_tool(ci, "seedbag", c + Vector2(0, -24) * s, s * 1.3, t)
		"brush": draw_tool(ci, "brush", c + Vector2(-6, 14) * s, s * 1.2, t)
		"plan": draw_tool(ci, "plan", c + Vector2(-12, 0) * s, s * 1.2, t)
		"trowel": draw_tool(ci, "trowel", c + Vector2(0, -14) * s, s * 1.2, t)
		"can": draw_tool(ci, "can", c + Vector2(-24, -16) * s, s, t)
