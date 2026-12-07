class_name Cat
## Biscuit, the garden cat girl (designed by Penny) who gardens with her and cheers her on.
## Drawn with shapes like the rest of the art. draw() puts her feet at `feet`;
## s = 1.0 is about 150 px tall. As she solves problems Biscuit levels up and earns
## things to wear and garden tools (the tools really work in the garden).

const HAIR := Color("#ff8cc6")
const HAIR_DARK := Color("#e0609f")
const SKIN := Color("#ffe1cf")
const DRESS := Color("#e8434b")
const PINK := Color("#ffc2dc")
const INK := Color("#3a2a2a")
const EDGE := Color("#8a3a5c")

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
## Biscuit is a cat girl, designed by Penny: long pink hair with cat ears, sleepy happy
## eyes, a red dress, one leg kicked up behind her and a fluffy tail.
static func draw(ci: CanvasItem, feet: Vector2, s: float, t: float, o := {}) -> void:
	if s < 0.05:
		return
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
	var bob := sin(t * 2.4) * 1.0

	# Shadow stays on the ground while she hops.
	Art.ellipse(ci, feet + Vector2(4, 2) * s, (34 - hop * 0.8) * s, 8 * s, Color(0, 0, 0, 0.14))

	# Long hair falls behind her.
	var back_hair := PackedVector2Array([P.call(-30, -112), P.call(-34, -80), P.call(-36, -54),
		P.call(-28, -46), P.call(-14, -52), P.call(0, -48), P.call(14, -52), P.call(28, -46),
		P.call(36, -54), P.call(34, -80), P.call(30, -112), P.call(0, -128)])
	_poly(ci, back_hair, HAIR, s)
	for x in [-24.0, -8.0, 8.0, 24.0]:
		Art.line(ci, P.call(x * 0.9, -96), P.call(x * 1.05, -56), Color(HAIR_DARK, 0.45), 2.5 * s)

	# Fluffy tail with a pom-pom tip.
	var tail := PackedVector2Array()
	var swish := sin(t * 2.0) * (1.6 if mood in ["happy", "cheer"] else 1.0)
	for i in 11:
		var u := i / 10.0
		tail.append(P.call(-10 - 24 * u - swish * 5 * u, -42 + 14 * u - 22 * u * u * u + swish * 3 * u))
	ci.draw_polyline(tail, EDGE, 9 * s, true)
	ci.draw_polyline(tail, HAIR, 6 * s, true)
	_blob(ci, tail[10], 9 * s, 9 * s, HAIR, s)
	Art.circle(ci, tail[10] + Vector2(-3, -3) * s, 3.5 * s, Color(1, 1, 1, 0.35))

	# Legs: one straight, one kicked up behind (it swings a little).
	var kick := sin(t * 2.6) * 4.0
	var stand_foot := Vector2(-8, -3)
	var hip_r := Vector2(7, -38)
	var knee := Vector2(14, -22 + kick * 0.3)
	var kick_foot := Vector2(29 + kick * 0.4, -30 - kick)
	if mood == "cheer" or mood == "happy":
		knee = Vector2(9, -20)
		kick_foot = Vector2(8, -4)
	Art.line(ci, P.call(-7, -38), P.call(stand_foot.x, stand_foot.y), EDGE, 9 * s)
	Art.line(ci, P.call(-7, -38), P.call(stand_foot.x, stand_foot.y), SKIN, 6 * s)
	for seg in [[hip_r, knee], [knee, kick_foot]]:
		Art.line(ci, P.call(seg[0].x, seg[0].y), P.call(seg[1].x, seg[1].y), EDGE, 9 * s)
	for seg in [[hip_r, knee], [knee, kick_foot]]:
		Art.line(ci, P.call(seg[0].x, seg[0].y), P.call(seg[1].x, seg[1].y), SKIN, 6 * s)
	var boots: bool = wear.get("feet", "") == "boots"
	_shoe(ci, P.call(stand_foot.x, stand_foot.y), s, boots, -1.0)
	_shoe(ci, P.call(kick_foot.x, kick_foot.y), s, boots, 1.0)

	# Red dress with a twirly scalloped hem.
	var dress := PackedVector2Array([P.call(-14, -70), P.call(14, -70), P.call(20, -58 + bob * 0.3),
		P.call(32, -36), P.call(-32, -36), P.call(-20, -58 + bob * 0.3)])
	_poly(ci, dress, DRESS, s)
	for i in 7:
		var x := -27.0 + i * 9.0
		_blob(ci, P.call(x, -35), 5.2 * s, 4.2 * s, DRESS, s * 0.5)
	ci.draw_colored_polygon(PackedVector2Array([P.call(-30, -40), P.call(30, -40), P.call(32, -36),
		P.call(-32, -36)]), DRESS)
	Art.line(ci, P.call(-30, -41), P.call(30, -41), Color(1, 1, 1, 0.55), 2.2 * s)
	Art.ellipse(ci, P.call(-8, -60), 4 * s, 7 * s, Color(1, 1, 1, 0.18), 0.3)
	# White collar.
	Art.ellipse(ci, P.call(-6, -69), 8 * s, 4 * s, Color.WHITE, 0.25)
	Art.ellipse(ci, P.call(6, -69), 8 * s, 4 * s, Color.WHITE, -0.25)

	# Things worn round the neck.
	match wear.get("neck", ""):
		"scarf": _scarf(ci, P, s, t)
		"medal": _medal(ci, P, s)

	# Arms: where her hands go depends on her mood and what she holds.
	var left := Vector2(-20, -44)
	var right := Vector2(20, -44)
	if held != "":
		right = Vector2(30, -46)
	match mood:
		"wave":
			left = Vector2(-42 + sin(t * 10.0) * 7, -92)
		"cheer":
			left = Vector2(-38, -100)
			right = Vector2(38, -100)
		"encourage":
			left = Vector2(-38, -82 + sin(t * 6.0) * 3)
		"think":
			left = Vector2(-6, -80)
	for arm in [[Vector2(-15, -64), left], [Vector2(15, -64), right]]:
		var a: Vector2 = P.call(arm[0].x, arm[0].y)
		var b: Vector2 = P.call(arm[1].x, arm[1].y)
		Art.line(ci, a, b, EDGE, 9 * s)
		Art.line(ci, a, b, SKIN, 6 * s)
	for sh in [-15.0, 15.0]:  # puffy sleeves
		_blob(ci, P.call(sh, -64), 7 * s, 6 * s, DRESS, s * 0.6)
	if held != "" and mood != "cheer":
		draw_tool(ci, held, P.call(right.x, right.y), s, t)
	for hd in [left, right]:
		_blob(ci, P.call(hd.x, hd.y), 4.6 * s, 4.6 * s, SKIN, s * 0.6)
	if mood == "encourage":  # a little thumbs-up
		_blob(ci, P.call(left.x + 1, left.y - 6), 2 * s, 3.5 * s, SKIN, s * 0.5)

	_head(ci, P, s, t, mood, talk, wear, o.get("look", 0.0))


static func _shoe(ci: CanvasItem, p: Vector2, s: float, boots: bool, side: float) -> void:
	if boots:
		var y := Color("#ffd23f")
		var b := PackedVector2Array([p + Vector2(-5, -14) * s, p + Vector2(5, -14) * s,
			p + Vector2(5, -2) * s, p + Vector2(5 + side * 5, -2) * s, p + Vector2(5 + side * 5, 3) * s,
			p + Vector2(-5 - (5 if side < 0 else 0), 3) * s, p + Vector2(-5 - (5 if side < 0 else 0), -2) * s])
		_poly(ci, b, y, s * 0.6)
		ci.draw_rect(Rect2(p + Vector2(-6, -15) * s, Vector2(12, 4) * s), Color("#f0a500"))
		return
	_blob(ci, p + Vector2(side * 2, 0), 6.5 * s, 4.5 * s, Color("#c2333d"), s * 0.6)
	Art.circle(ci, p + Vector2(side * 2 - 2, -2) * s, 1.6 * s, Color(1, 1, 1, 0.5))


static func _head(ci: CanvasItem, P: Callable, s: float, t: float, mood: String, talk: bool,
		wear: Dictionary, look: float) -> void:
	var tilt := 0.0
	if mood == "think" or mood == "encourage":
		tilt = 4.0
	var H := func(x: float, y: float) -> Vector2: return P.call(x + tilt * (y + 98) / -40.0, y)
	# Cat ears on top of her hair. They twitch now and then.
	var twitch := 3.0 if fmod(t, 5.3) < 0.15 else 0.0
	for side in [-1.0, 1.0]:
		var ear := PackedVector2Array([H.call(side * 30, -118), H.call(side * 8, -130),
			H.call(side * (30 + twitch), -152)])
		_poly(ci, ear, HAIR, s)
		var inner := PackedVector2Array([H.call(side * 25, -122), H.call(side * 13, -129),
			H.call(side * (26 + twitch), -144)])
		ci.draw_colored_polygon(inner, PINK)
	# Hair cap, then her face.
	_blob(ci, H.call(0, -104), 33 * s, 29 * s, HAIR, s)
	_blob(ci, H.call(0, -96), 26 * s, 25 * s, SKIN, s)
	# Middle-parted bangs, like Penny drew them.
	var bangs := PackedVector2Array([H.call(-31, -100), H.call(-30, -116), H.call(-16, -128),
		H.call(0, -126), H.call(16, -128), H.call(30, -116), H.call(31, -100), H.call(24, -106),
		H.call(14, -112), H.call(4, -114), H.call(0, -109), H.call(-4, -114), H.call(-14, -112),
		H.call(-24, -106)])
	ci.draw_colored_polygon(bangs, HAIR)
	Art.line(ci, H.call(0, -126), H.call(0, -111), HAIR_DARK, 2.2 * s)
	Art.ellipse(ci, H.call(-14, -120), 9 * s, 3.5 * s, Color(1, 1, 1, 0.3), -0.25)
	# Side locks framing her face.
	for side in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([H.call(side * 31, -104), H.call(side * 24, -102),
			H.call(side * 25, -78), H.call(side * 32, -72)]), HAIR)
	for side in [-1.0, 1.0]:
		Art.circle(ci, H.call(side * 15, -88), 5 * s, Color(PINK, 0.55))

	# Eyes: sleepy and happy, with a little lash.
	var blink := fmod(t + 0.7, 4.1) < 0.13
	var happy := mood in ["happy", "cheer"]
	for side in [-1.0, 1.0]:
		var e: Vector2 = H.call(side * 11, -98)
		if happy:
			ci.draw_arc(e + Vector2(0, 3) * s, 5.5 * s, PI + 0.35, TAU - 0.35, 12, INK, 3 * s, true)
		elif blink:
			Art.line(ci, e + Vector2(-5, 0) * s, e + Vector2(5, 0) * s, INK, 2.5 * s)
		else:
			var lk := Vector2(look * 2.0, 0) * s
			Art.ellipse(ci, e + lk + Vector2(0, 1) * s, 4.6 * s, 4.2 * s, INK)
			Art.circle(ci, e + lk + Vector2(1.5, -0.2) * s, 1.5 * s, Color.WHITE)
			# Heavy, sleepy lid.
			ci.draw_colored_polygon(Art.ellipse_pts(e + Vector2(0, -3.5) * s, 6 * s, 3.4 * s), SKIN)
			Art.line(ci, e + Vector2(-5.5, -1.5) * s, e + Vector2(5.5, -1.5) * s, INK, 2.2 * s)
			Art.line(ci, e + Vector2(side * 5.5, -1.5) * s, e + Vector2(side * 8, -3.5) * s, INK, 1.8 * s)
	if wear.get("face", "") == "glasses":
		_glasses(ci, func(x: float, y: float) -> Vector2: return H.call(x * 0.8, y + 4), s * 0.85)

	# Little nose and a cat smile.
	Art.circle(ci, H.call(0, -91), 1.3 * s, Color("#e8a08c"))
	if talk or mood == "cheer":
		var open := 0.45 + 0.55 * absf(sin(t * 15.0)) if talk else 0.9
		Art.ellipse(ci, H.call(0, -84), 4.5 * s, 3.8 * s * open + 0.8 * s, Color("#a83b4b"))
		Art.ellipse(ci, H.call(0, -82.5 + 1.5 * (1.0 - open)), 2.5 * s, 1.5 * s * open, Color("#ff8fa8"))
	else:
		var m: Vector2 = H.call(0, -87)
		ci.draw_arc(m + Vector2(-2.6, 0) * s, 2.6 * s, 0.2, PI - 0.2, 10, INK, 1.8 * s, true)
		ci.draw_arc(m + Vector2(2.6, 0) * s, 2.6 * s, 0.2, PI - 0.2, 10, INK, 1.8 * s, true)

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
	var red := Color("#4c9aff")  # sky blue, so it shows against her red dress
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
	if s < 0.08:  # too small to draw (tiny polygons fail to triangulate)
		return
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
