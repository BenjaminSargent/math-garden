class_name Art
## All the garden art, drawn with shapes so it stays crisp on an iPad screen.
## Every function draws onto `ci` (any CanvasItem, called from its _draw).
## `s` is a scale: 1.0 is a flower about 90 px tall.

const STEM := Color("#3f9b45")
const LEAF := Color("#59b84f")
const OUTLINE := Color(0, 0, 0, 0.12)


static func ellipse_pts(c: Vector2, rx: float, ry: float, rot := 0.0, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	ci.draw_colored_polygon(ellipse_pts(c, rx, ry, rot), col)


static func circle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r, col, true, -1.0, true)


static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w: float) -> void:
	ci.draw_circle(c, r, col, false, w, true)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(a, b, col, w, true)
	circle(ci, a, w / 2.0, col)
	circle(ci, b, w / 2.0, col)


static func star_pts(c: Vector2, r_out: float, r_in: float, points := 5, rot := -PI / 2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := r_out if i % 2 == 0 else r_in
		var a := rot + PI * i / points
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func heart_pts(c: Vector2, size: float, rot := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(c + (Vector2(x, y) * size / 16.0).rotated(rot))
	return pts


# ------------------------------------------------------------------ flowers

## Draws a flower standing on `base` (where the stem meets the ground).
## grow 0..1 animates it sprouting; sway is a small side-to-side angle.
static func flower(ci: CanvasItem, kind: String, base: Vector2, s: float, petal: Color,
		center: Color, grow := 1.0, sway := 0.0, stem := 1.0) -> void:
	if grow <= 0.0 or s < 0.03:
		return
	var g := clampf(grow, 0.0, 1.0)
	var h := 62.0 * s * stem * minf(1.0, g * 1.6)
	var top := base + Vector2(0, -h).rotated(sway)
	# Ground shadow.
	ellipse(ci, base + Vector2(0, 2 * s), 16 * s, 5 * s, Color(0, 0, 0, 0.12))
	if kind == "bell":
		_bells(ci, base, s, petal, g, sway, stem)
		return
	# Stem and leaves.
	line(ci, base, top, STEM, 5 * s)
	var mid := base.lerp(top, 0.45)
	ellipse(ci, mid + Vector2(10, 0).rotated(sway) * s, 12 * s, 6 * s, LEAF.darkened(0.12), -0.5 + sway)
	ellipse(ci, mid + Vector2(9.5, -1).rotated(sway) * s, 10 * s, 4 * s, LEAF, -0.5 + sway)
	ellipse(ci, mid + Vector2(-10, -6).rotated(sway) * s, 11 * s, 5.5 * s, LEAF.darkened(0.12), 0.5 + sway)
	ellipse(ci, mid + Vector2(-9.5, -7).rotated(sway) * s, 9 * s, 3.6 * s, LEAF, 0.5 + sway)
	var hs := s * clampf((g - 0.3) / 0.7, 0.0, 1.0)  # the head opens last
	if hs <= 0.01:
		circle(ci, top, 5 * s, LEAF.darkened(0.1))
		return
	ellipse(ci, top + Vector2(2, 6) * hs, 21 * hs, 15 * hs, Color(0.2, 0.3, 0.1, 0.13))
	flower_head(ci, kind, top, hs, petal, center, sway)


static func flower_head(ci: CanvasItem, kind: String, c: Vector2, s: float, petal: Color,
		center: Color, rot := 0.0) -> void:
	if s < 0.03:
		return
	match kind:
		"daisy":
			for i in 10:
				var a := rot + TAU * i / 10
				ellipse(ci, c + Vector2(cos(a), sin(a)) * 16 * s, 15 * s, 6.5 * s, petal.darkened(0.08), a)
			for i in 10:
				var a := rot + TAU * (i + 0.5) / 10
				ellipse(ci, c + Vector2(cos(a), sin(a)) * 14 * s, 13 * s, 5.5 * s, petal, a)
			circle(ci, c, 10 * s, center)
			circle(ci, c + Vector2(-3, -3) * s, 3.5 * s, center.lightened(0.35))
		"tulip":
			var pts := PackedVector2Array([
				c + Vector2(-17, -16) * s, c + Vector2(-9, -6) * s, c + Vector2(0, -20) * s,
				c + Vector2(9, -6) * s, c + Vector2(17, -16) * s, c + Vector2(17, 2) * s,
				c + Vector2(10, 14) * s, c + Vector2(-10, 14) * s, c + Vector2(-17, 2) * s,
			])
			for i in pts.size():
				pts[i] = c + (pts[i] - c).rotated(rot)
			ci.draw_colored_polygon(pts, petal)
			ellipse(ci, c + Vector2(0, 2).rotated(rot) * s, 8 * s, 12 * s, petal.darkened(0.12), rot)
			ellipse(ci, c + Vector2(-8, -2).rotated(rot) * s, 3 * s, 7 * s, petal.lightened(0.3), rot)
		"sunflower":
			for i in 16:
				var a := rot + TAU * i / 16
				ellipse(ci, c + Vector2(cos(a), sin(a)) * 20 * s, 12 * s, 5.5 * s, petal.darkened(0.1), a)
			for i in 16:
				var a := rot + TAU * (i + 0.5) / 16
				ellipse(ci, c + Vector2(cos(a), sin(a)) * 18 * s, 11 * s, 5 * s, petal, a)
			circle(ci, c, 14 * s, center)
			for i in 12:  # seeds
				var a := TAU * i / 12.0 + i
				circle(ci, c + Vector2(cos(a), sin(a)) * (4 + (i % 3) * 3) * s, 1.8 * s,
					center.darkened(0.35))
		"rose":
			circle(ci, c, 19 * s, petal.darkened(0.15))
			for i in 5:
				var a := rot + TAU * i / 5
				circle(ci, c + Vector2(cos(a), sin(a)) * 9 * s, 11 * s, petal)
			circle(ci, c, 11 * s, petal.darkened(0.1))
			ci.draw_arc(c, 8 * s, rot, rot + PI * 1.4, 16, petal.darkened(0.35), 2.5 * s, true)
			ci.draw_arc(c, 4.5 * s, rot + PI, rot + PI * 2.4, 12, petal.darkened(0.35), 2.2 * s, true)
		"star":
			ci.draw_colored_polygon(star_pts(c, 24 * s, 11 * s, 5, -PI / 2 + rot), petal.darkened(0.12))
			ci.draw_colored_polygon(star_pts(c, 19 * s, 9 * s, 5, -PI / 2 + rot), petal)
			circle(ci, c, 7 * s, center)
			circle(ci, c + Vector2(-2, -2) * s, 2.5 * s, center.lightened(0.4))
		"heart":
			for i in 4:
				var a := rot + TAU * i / 4 + PI / 4
				ci.draw_colored_polygon(heart_pts(c + Vector2(cos(a), sin(a)) * 12 * s, 12 * s,
					a + PI / 2), petal if i % 2 == 0 else petal.darkened(0.1))
			circle(ci, c, 7 * s, center)
		"rainbow":
			for i in 8:
				var a := rot + TAU * i / 8
				var col := Color.from_hsv(fmod(petal.h + i / 8.0, 1.0), 0.6, 1.0)
				circle(ci, c + Vector2(cos(a), sin(a)) * 15 * s, 10 * s, col)
			circle(ci, c, 10 * s, center)
			circle(ci, c + Vector2(-3, -3) * s, 3.5 * s, Color(1, 1, 1, 0.6))
		_:
			circle(ci, c, 14 * s, petal)
			circle(ci, c, 6 * s, center)


static func _bells(ci: CanvasItem, base: Vector2, s: float, col: Color, g: float, sway: float,
		stem := 1.0) -> void:
	var h := 66.0 * s * stem * minf(1.0, g * 1.6)
	var top := base + Vector2(10 * s, -h).rotated(sway)
	var ctrl := base + Vector2(-8 * s, -h * 0.7).rotated(sway)
	var prev := base
	for i in range(1, 13):
		var t := i / 12.0
		var p := base.lerp(ctrl, t).lerp(ctrl.lerp(top, t), t)
		line(ci, prev, p, STEM, 4 * s)
		prev = p
	ellipse(ci, base + Vector2(-9, -12) * s, 4 * s, 16 * s, LEAF, -0.3)
	ellipse(ci, base + Vector2(9, -10) * s, 4 * s, 14 * s, LEAF, 0.4)
	var hs := s * clampf((g - 0.3) / 0.7, 0.0, 1.0)
	if hs <= 0.01:
		return
	for i in 3:
		var t := 0.55 + i * 0.2
		var p := base.lerp(ctrl, t).lerp(ctrl.lerp(top, t), t)
		var bc := p + Vector2(6, 9) * hs
		line(ci, p, bc + Vector2(0, -6) * hs, STEM, 2 * s)
		var pts := PackedVector2Array([
			bc + Vector2(-6, -7) * hs, bc + Vector2(6, -7) * hs, bc + Vector2(8, 4) * hs,
			bc + Vector2(11, 9) * hs, bc + Vector2(4, 7) * hs, bc + Vector2(0, 10) * hs,
			bc + Vector2(-4, 7) * hs, bc + Vector2(-11, 9) * hs, bc + Vector2(-8, 4) * hs,
		])
		ci.draw_colored_polygon(pts, col)
		ellipse(ci, bc + Vector2(-3, -2) * hs, 2 * hs, 4 * hs, col.lightened(0.35))


# ------------------------------------------------------------------ critters & things

static func bee(ci: CanvasItem, c: Vector2, s: float, body := Color("#ffd23f"), t := 0.0) -> void:
	if s < 0.03:
		return
	var flap := 0.75 + 0.25 * sin(t * 30.0)
	ellipse(ci, c + Vector2(-5, -11) * s, 7 * s, 10 * s * flap, Color(1, 1, 1, 0.8), -0.4)
	ellipse(ci, c + Vector2(5, -11) * s, 7 * s, 10 * s * flap, Color(1, 1, 1, 0.8), 0.4)
	ellipse(ci, c, 14 * s, 10 * s, body)
	# Stripes, clipped by hand to the body's shape.
	for x in [-4.0, 4.0]:
		var hh := 10.0 * sqrt(maxf(0.0, 1.0 - pow(x / 14.0, 2)))
		line(ci, c + Vector2(x, -hh + 1.5) * s, c + Vector2(x, hh - 1.5) * s, Color("#2b2d42"), 3.5 * s)
	circle(ci, c + Vector2(12, -1) * s, 6.5 * s, Color("#2b2d42"))
	circle(ci, c + Vector2(13.5, -3) * s, 2 * s, Color.WHITE)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -2) * s, c + Vector2(-19, 0) * s,
		c + Vector2(-13, 2) * s]), Color("#2b2d42"))


static func carrot(ci: CanvasItem, c: Vector2, s: float, eaten := 0.0) -> void:
	# eaten 0 = whole carrot, 1 = just a nibbled stub.
	if s < 0.03:
		return
	var ln := lerpf(30.0, 9.0, eaten)
	var leaf_col := LEAF if eaten < 0.99 else LEAF.lerp(Color(0.7, 0.7, 0.6), 0.5)
	for a in [-0.45, 0.0, 0.45]:
		ellipse(ci, c + Vector2(sin(a) * 9, -12) * s, 3.5 * s, 10 * s, leaf_col, a)
	var body := Color("#ff8c42") if eaten < 0.99 else Color("#ffb98a")
	var pts := PackedVector2Array([c + Vector2(-9, -4) * s, c + Vector2(9, -4) * s,
		c + Vector2(3, ln - 4) * s, c + Vector2(-3, ln - 4) * s])
	if eaten > 0.0:
		# Bite marks along the bottom edge.
		pts = PackedVector2Array([c + Vector2(-9, -4) * s, c + Vector2(9, -4) * s,
			c + Vector2(7, ln - 4) * s, c + Vector2(3, ln - 7) * s, c + Vector2(0, ln - 3) * s,
			c + Vector2(-3, ln - 7) * s, c + Vector2(-7, ln - 4) * s])
	ci.draw_colored_polygon(pts, body)
	line(ci, c + Vector2(-5, 3) * s, c + Vector2(-1, 3) * s, body.darkened(0.2), 1.6 * s)
	if eaten < 0.5:
		line(ci, c + Vector2(1, 11) * s, c + Vector2(4, 11) * s, body.darkened(0.2), 1.6 * s)


static func bunny(ci: CanvasItem, c: Vector2, s: float, col := Color("#f4efe9"), hop := 0.0) -> void:
	var p := c + Vector2(0, -absf(sin(hop * PI)) * 14 * s)
	ellipse(ci, c + Vector2(0, 2 * s), 22 * s, 6 * s, Color(0, 0, 0, 0.12))
	ellipse(ci, p + Vector2(-7, -36) * s, 5 * s, 15 * s, col, -0.2)
	ellipse(ci, p + Vector2(7, -36) * s, 5 * s, 15 * s, col, 0.2)
	ellipse(ci, p + Vector2(-7, -36) * s, 2.5 * s, 11 * s, Color("#ffb3c7"), -0.2)
	ellipse(ci, p + Vector2(7, -36) * s, 2.5 * s, 11 * s, Color("#ffb3c7"), 0.2)
	ellipse(ci, p + Vector2(0, -8) * s, 18 * s, 14 * s, col)
	circle(ci, p + Vector2(-17, -6) * s, 6 * s, Color.WHITE)
	circle(ci, p + Vector2(0, -22) * s, 13 * s, col)
	circle(ci, p + Vector2(-5, -24) * s, 2.4 * s, Color("#2b2d42"))
	circle(ci, p + Vector2(5, -24) * s, 2.4 * s, Color("#2b2d42"))
	circle(ci, p + Vector2(0, -19) * s, 2.2 * s, Color("#ff7aa2"))
	circle(ci, p + Vector2(-9, -18) * s, 3 * s, Color(1, 0.6, 0.7, 0.4))
	circle(ci, p + Vector2(9, -18) * s, 3 * s, Color(1, 0.6, 0.7, 0.4))


static func butterfly(ci: CanvasItem, c: Vector2, s: float, col: Color, t := 0.0) -> void:
	var p := c + Vector2(0, -40 * s + sin(t * 2.0) * 6 * s)
	var flap := 0.35 + 0.65 * absf(sin(t * 6.0))
	ellipse(ci, c, 8 * s, 3 * s, Color(0, 0, 0, 0.08))
	for side in [-1.0, 1.0]:
		ellipse(ci, p + Vector2(side * 10 * flap, -6) * s, 11 * s * flap, 12 * s, col, side * 0.3)
		ellipse(ci, p + Vector2(side * 8 * flap, 8) * s, 8 * s * flap, 8 * s, col.darkened(0.15), -side * 0.3)
		circle(ci, p + Vector2(side * 10 * flap, -7) * s, 3.5 * s * flap, Color(1, 1, 1, 0.7))
	ellipse(ci, p, 3 * s, 12 * s, Color("#2b2d42"))
	line(ci, p + Vector2(0, -10) * s, p + Vector2(-5, -18) * s, Color("#2b2d42"), 1.5 * s)
	line(ci, p + Vector2(0, -10) * s, p + Vector2(5, -18) * s, Color("#2b2d42"), 1.5 * s)


static func mushroom(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ellipse(ci, c + Vector2(0, 1) * s, 18 * s, 5 * s, Color(0, 0, 0, 0.12))
	var stalk := PackedVector2Array([c + Vector2(-8, 0) * s, c + Vector2(8, 0) * s,
		c + Vector2(6, -22) * s, c + Vector2(-6, -22) * s])
	ci.draw_colored_polygon(stalk, Color("#fff4e0"))
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		cap.append(c + Vector2(cos(a) * 24, -20 + sin(a) * 20) * s)
	ci.draw_colored_polygon(cap, col)
	for d in [Vector2(-10, -30), Vector2(6, -34), Vector2(14, -24), Vector2(-2, -24)]:
		circle(ci, c + d * s, 3.5 * s, Color(1, 1, 1, 0.9))


static func stone(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var base := col.lerp(Color("#b8b2a7"), 0.65)
	ellipse(ci, c + Vector2(0, -3) * s, 24 * s, 11 * s, base.darkened(0.2))
	ellipse(ci, c + Vector2(0, -6) * s, 23 * s, 10 * s, base)
	ellipse(ci, c + Vector2(-7, -9) * s, 7 * s, 3 * s, base.lightened(0.25))


static func ladybug(ci: CanvasItem, c: Vector2, s: float, col: Color, t := 0.0) -> void:
	var p := c + Vector2(sin(t * 0.8) * 4 * s, -8 * s)
	ellipse(ci, c, 12 * s, 4 * s, Color(0, 0, 0, 0.1))
	circle(ci, p + Vector2(0, -10) * s, 6 * s, Color("#2b2d42"))
	circle(ci, p, 12 * s, col)
	line(ci, p + Vector2(0, -11) * s, p + Vector2(0, 11) * s, Color("#2b2d42"), 1.8 * s)
	for d in [Vector2(-6, -3), Vector2(6, -3), Vector2(-5, 5), Vector2(5, 5)]:
		circle(ci, p + d * s, 2.5 * s, Color("#2b2d42"))
	circle(ci, p + Vector2(-4, -7) * s, 2 * s, Color(1, 1, 1, 0.6))


static func pond(ci: CanvasItem, c: Vector2, s: float, t := 0.0) -> void:
	ellipse(ci, c + Vector2(0, -12) * s, 52 * s, 20 * s, Color("#a59f92"))
	ellipse(ci, c + Vector2(0, -13) * s, 46 * s, 16 * s, Color("#4fb3e8"))
	ellipse(ci, c + Vector2(-12, -17) * s, 18 * s, 5 * s, Color(1, 1, 1, 0.35))
	var r := fmod(t * 0.6, 1.0)
	ci.draw_colored_polygon(ellipse_pts(c + Vector2(14, -12) * s, 4 * s + r * 14 * s,
		1.5 * s + r * 5 * s), Color(1, 1, 1, 0.3 * (1.0 - r)))
	ellipse(ci, c + Vector2(22, -10) * s, 9 * s, 4 * s, LEAF)
	circle(ci, c + Vector2(24, -13) * s, 3.5 * s, Color("#ff9ec4"))


static func bush(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ellipse(ci, c + Vector2(0, 1) * s, 30 * s, 7 * s, Color(0, 0, 0, 0.12))
	for d in [Vector2(-16, -16), Vector2(16, -16), Vector2(0, -28), Vector2(0, -14)]:
		circle(ci, c + d * s, 17 * s, Color("#3f9b45"))
	circle(ci, c + Vector2(-6, -30) * s, 8 * s, Color("#59b84f"))
	for d in [Vector2(-14, -18), Vector2(10, -26), Vector2(18, -12), Vector2(-2, -10), Vector2(2, -34)]:
		circle(ci, c + d * s, 4 * s, col)
		circle(ci, c + d * s + Vector2(-1, -1) * s, 1.3 * s, Color(1, 1, 1, 0.7))


static func fence(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var wood := col.lerp(Color.WHITE, 0.25)
	ellipse(ci, c + Vector2(0, 1) * s, 40 * s, 5 * s, Color(0, 0, 0, 0.1))
	ci.draw_rect(Rect2(c + Vector2(-40, -34) * s, Vector2(80, 7) * s), wood.darkened(0.15))
	ci.draw_rect(Rect2(c + Vector2(-40, -16) * s, Vector2(80, 7) * s), wood.darkened(0.15))
	for x in [-32.0, -11.0, 10.0, 31.0]:
		var pts := PackedVector2Array([c + Vector2(x - 7, 0) * s, c + Vector2(x + 7, 0) * s,
			c + Vector2(x + 7, -42) * s, c + Vector2(x, -50) * s, c + Vector2(x - 7, -42) * s])
		ci.draw_colored_polygon(pts, wood)


static func snail(ci: CanvasItem, c: Vector2, s: float, col: Color, t := 0.0) -> void:
	var p := c + Vector2(sin(t * 0.5) * 3 * s, 0)
	ellipse(ci, p + Vector2(0, 1) * s, 20 * s, 4 * s, Color(0, 0, 0, 0.1))
	ellipse(ci, p + Vector2(2, -4) * s, 20 * s, 5 * s, Color("#c9e4a6"))
	line(ci, p + Vector2(16, -6) * s, p + Vector2(20, -20) * s, Color("#c9e4a6"), 3 * s)
	circle(ci, p + Vector2(20, -21) * s, 2.5 * s, Color("#2b2d42"))
	circle(ci, p + Vector2(-2, -18) * s, 14 * s, col)
	ci.draw_arc(p + Vector2(-2, -18) * s, 8 * s, 0, PI * 1.6, 16, col.darkened(0.3), 3 * s, true)
	ci.draw_arc(p + Vector2(-2, -18) * s, 3.5 * s, PI, PI * 2.6, 10, col.darkened(0.3), 2.5 * s, true)


static func tree(ci: CanvasItem, c: Vector2, s: float, col: Color, sway := 0.0) -> void:
	ellipse(ci, c + Vector2(0, 2) * s, 36 * s, 9 * s, Color(0, 0, 0, 0.14))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 0) * s, c + Vector2(9, 0) * s,
		c + Vector2(6, -60) * s, c + Vector2(-6, -60) * s]), Color("#8a5a44"))
	var top := c + Vector2(sway * 30, -80) * s
	for d in [Vector2(-24, 6), Vector2(24, 6), Vector2(0, -16), Vector2(-14, -8), Vector2(14, -8)]:
		circle(ci, top + d * s, 26 * s, Color("#3f9b45"))
	circle(ci, top + Vector2(-10, -18) * s, 12 * s, Color("#59b84f"))
	for d in [Vector2(-22, 4), Vector2(12, -18), Vector2(24, 10), Vector2(-4, 14), Vector2(-8, -24)]:
		circle(ci, top + d * s, 6 * s, col)
		circle(ci, top + d * s + Vector2(-2, -2) * s, 2 * s, Color(1, 1, 1, 0.6))


static func seed_icon(ci: CanvasItem, c: Vector2, s: float) -> void:
	ellipse(ci, c, 11 * s, 15 * s, Color("#c98b4a"), 0.35)
	ellipse(ci, c + Vector2(-3, -4) * s, 3.5 * s, 6 * s, Color("#e8b77a"), 0.35)
	line(ci, c + Vector2(2, -13) * s, c + Vector2(8, -22) * s, STEM, 3 * s)
	ellipse(ci, c + Vector2(12, -22) * s, 7 * s, 3.5 * s, LEAF, -0.4)


## Draws any garden item by id (used by the garden and the unlock card).
static func item(ci: CanvasItem, id: String, base: Vector2, s: float, col: Color, center: Color,
		grow := 1.0, t := 0.0, sway := 0.0, stem := 1.0) -> void:
	if Game.FLOWERS.has(id):
		flower(ci, id, base, s, col, center, grow, sway, stem)
		return
	if grow <= 0.0:
		return
	var gs := s * _pop(grow)
	if gs < 0.03:
		return
	match id:
		"butterfly": butterfly(ci, base, gs, col, t)
		"mushroom": mushroom(ci, base, gs, col)
		"stone": stone(ci, base, gs, col)
		"ladybug": ladybug(ci, base, gs, col, t)
		"pond": pond(ci, base, gs, t)
		"bush": bush(ci, base, gs, col)
		"fence": fence(ci, base, gs, col)
		"snail": snail(ci, base, gs, col, t)
		"tree": tree(ci, base, gs, col, sway)
		"bunny": bunny(ci, base, gs, col)


static func _pop(g: float) -> float:
	# Springy overshoot as something appears.
	if g >= 1.0:
		return 1.0
	return 1.0 - cos(g * PI * 2.5) * exp(-g * 5.0)


## Sky, sun, clouds, hills with little round trees, and a soft mown lawn.
static func backdrop(ci: CanvasItem, size: Vector2, t: float, horizon: float) -> void:
	var top := Color("#86cff5")
	var low := Color("#e3f6ff")
	var bands := 16
	for i in bands:
		var y0 := (horizon + 10) * i / bands
		ci.draw_rect(Rect2(0, y0, size.x, (horizon + 10) / bands + 1), top.lerp(low, float(i) / bands))
	# Sun with a soft glow.
	var sun := Vector2(size.x - 110, 88)
	for k in 4:
		circle(ci, sun, 92 - k * 12 + sin(t * 1.5) * 3, Color(1, 0.95, 0.6, 0.08 + k * 0.02))
	for i in 10:
		var a := t * 0.15 + TAU * i / 10
		ellipse(ci, sun + Vector2(cos(a), sin(a)) * 64, 11, 5, Color("#ffe27a"), a)
	circle(ci, sun, 47, Color("#ffcf3a"))
	circle(ci, sun + Vector2(-2, -3), 43, Color("#ffde5c"))
	circle(ci, sun + Vector2(-14, -16), 10, Color(1, 1, 1, 0.35))
	circle(ci, sun + Vector2(-14, -4), 4.5, Color("#5a3d2b"))
	circle(ci, sun + Vector2(14, -4), 4.5, Color("#5a3d2b"))
	circle(ci, sun + Vector2(-24, 6), 6, Color(1, 0.55, 0.5, 0.45))
	circle(ci, sun + Vector2(24, 6), 6, Color(1, 0.55, 0.5, 0.45))
	ci.draw_arc(sun + Vector2(0, 5), 12, 0.35, PI - 0.35, 12, Color("#5a3d2b"), 4, true)
	# Clouds drift slowly across.
	for i in 3:
		var x := fmod(t * (8 + i * 3) + i * 420.0, size.x + 300) - 150
		cloud(ci, Vector2(x, 62 + i * 46), 0.75 + i * 0.2)
	# Far hills with a row of round trees, then the near hill.
	_hill(ci, size, horizon - 42, Color("#b6e3a0"), 0.0035, 34.0, 1.3)
	for i in 14:
		var x := fmod(i * 97.0 + 30.0, size.x + 40) - 20
		var y := horizon - 42 + sin(x * 0.0035 + 1.3) * 34.0 + 4
		_round_tree(ci, Vector2(x, y), 0.55 + 0.25 * fmod(i * 0.37, 1.0), i)
	_hill(ci, size, horizon - 14, Color("#9fd884"), 0.005, 20.0, 4.0)
	_hill(ci, size, horizon, Color("#8ccd6a"), 0.006, 14.0, 0.0)
	lawn(ci, Rect2(0, horizon + 6, size.x, size.y - horizon - 6), t)


## Soft mowing stripes, little grass marks and clover dotted over the lawn.
static func lawn(ci: CanvasItem, r: Rect2, t: float) -> void:
	var stripe := 64.0
	var n := int(r.size.y / stripe) + 1
	for i in n:
		if i % 2 == 1:
			ci.draw_rect(Rect2(r.position.x, r.position.y + i * stripe, r.size.x, stripe),
				Color(1, 1, 0.85, 0.07))
	var dark := Color("#6fb64f")
	var light := Color("#a6df85")
	var k := 0
	var y := r.position.y + 18.0
	while y < r.end.y:
		var x := r.position.x + fmod(k * 53.0, 90.0)
		while x < r.end.x:
			var h := fmod(x * 12.9898 + y * 78.233, 1.0)
			var p := Vector2(x + h * 40.0, y + fmod(h * 37.0, 18.0))
			if h < 0.62:
				# A soft little tuft of grass.
				var tuft := Color(dark, 0.55)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 0), p + Vector2(-5, -7),
					p + Vector2(-2, -2), p + Vector2(0, -10), p + Vector2(2, -2), p + Vector2(5, -7),
					p + Vector2(7, 0)]), tuft)
			elif h < 0.8:
				circle(ci, p, 3.2, light)
				circle(ci, p + Vector2(3.5, 2), 2.6, light)
			elif h < 0.86:
				# A tiny white clover flower.
				for j in 5:
					var a := TAU * j / 5.0
					circle(ci, p + Vector2(cos(a), sin(a)) * 3.2, 2.3, Color(1, 1, 1, 0.9))
				circle(ci, p, 1.8, Color("#ffe27a"))
			x += 86.0
		y += 42.0
		k += 1


static func _round_tree(ci: CanvasItem, base: Vector2, s: float, i: int) -> void:
	var greens := [Color("#6fbf5a"), Color("#5cae4e"), Color("#7fcb63")]
	var g: Color = greens[i % 3]
	ci.draw_rect(Rect2(base + Vector2(-3, -18) * s, Vector2(6, 18) * s), Color("#9a6b4f"))
	circle(ci, base + Vector2(0, -36) * s, 22 * s, g.darkened(0.12))
	circle(ci, base + Vector2(-2, -39) * s, 20 * s, g)
	circle(ci, base + Vector2(-8, -46) * s, 7 * s, g.lightened(0.18))


static func cloud(ci: CanvasItem, c: Vector2, s: float) -> void:
	var shade := Color("#dcecf7")
	for d in [Vector2(-34, 8), Vector2(-10, -6), Vector2(16, -12), Vector2(38, 6), Vector2(0, 10)]:
		circle(ci, c + d * s + Vector2(0, 5) * s, 24 * s, shade)
	for d in [Vector2(-34, 8), Vector2(-10, -6), Vector2(16, -12), Vector2(38, 6), Vector2(0, 10)]:
		circle(ci, c + d * s, 23 * s, Color.WHITE)
	ci.draw_rect(Rect2(c + Vector2(-34, 12) * s, Vector2(72, 18) * s), Color.WHITE)
	ci.draw_rect(Rect2(c + Vector2(-50, 24) * s, Vector2(104, 8) * s), shade)


static func _hill(ci: CanvasItem, size: Vector2, y: float, col: Color, freq: float, amp: float,
		phase: float) -> void:
	var pts := PackedVector2Array()
	var steps := 40
	for i in steps + 1:
		var x := size.x * i / steps
		pts.append(Vector2(x, y + sin(x * freq + phase) * amp))
	pts.append(Vector2(size.x, size.y))
	pts.append(Vector2(0, size.y))
	ci.draw_colored_polygon(pts, col)
