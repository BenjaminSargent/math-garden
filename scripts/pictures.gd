class_name Pictures
## The coloring-book pictures she fills in with flowers.
## Each picture is drawn in a 1000 x 400 design space (wide, like the lawn) and is a
## list of regions. A region is a polygon plus a hint color; later regions sit on top.
## Pictures unlock in this order, each one when the one before it is finished.

const W := 1000.0
const H := 400.0
## How much of a picture must be covered with flowers to count as finished.
const DONE_AT := 0.7

const ORDER := ["heart", "fish", "butterfly", "rainbow", "cat", "house", "snail",
	"caterpillar", "whale", "flower"]
const NAMES := {
	"free": "Free Garden", "heart": "Heart", "fish": "Fish", "butterfly": "Butterfly",
	"rainbow": "Rainbow", "cat": "Cat", "house": "Cozy House", "snail": "Snail",
	"caterpillar": "Caterpillar", "whale": "Whale", "flower": "Giant Flower",
}

static var _cache: Dictionary = {}


## Regions of a picture: [{pts: PackedVector2Array, col: Color}], or [] for "free".
static func regions(id: String) -> Array:
	if not _cache.has(id):
		_cache[id] = _build(id)
	return _cache[id]


static func _build(id: String) -> Array:
	var pink := Color("#ff5d8f")
	var orange := Color("#ff8c42")
	var yellow := Color("#ffd23f")
	var green := Color("#59b84f")
	var lime := Color("#9be564")
	var blue := Color("#4c9aff")
	var purple := Color("#9b5de5")
	var red := Color("#e8434b")
	var brown := Color("#8a5a44")
	var dark := Color("#2b2d42")
	var white := Color("#ffffff")
	match id:
		"heart":
			return [_r(Art.heart_pts(Vector2(500, 165), 210), pink)]
		"fish":
			return [
				_r([Vector2(670, 210), Vector2(860, 80), Vector2(860, 340)], orange.darkened(0.15)),
				_r([Vector2(380, 100), Vector2(500, 50), Vector2(570, 105)], yellow),
				_e(Vector2(460, 215), 240, 135, 0, orange),
				_e(Vector2(320, 180), 24, 24, 0, dark),
			]
		"butterfly":
			return [
				_e(Vector2(375, 150), 125, 95, -0.5, purple),
				_e(Vector2(625, 150), 125, 95, 0.5, purple),
				_e(Vector2(400, 290), 90, 70, 0.4, Color("#ff9ec4")),
				_e(Vector2(600, 290), 90, 70, -0.4, Color("#ff9ec4")),
				_e(Vector2(500, 220), 24, 135, 0, brown),
			]
		"rainbow":
			var c := Vector2(500, 385)
			return [
				_arc(c, 300, 355, red),
				_arc(c, 245, 300, yellow),
				_arc(c, 190, 245, green),
				_arc(c, 135, 190, blue),
				_e(Vector2(130, 365), 55, 38, 0, white), _e(Vector2(190, 340), 50, 40, 0, white),
				_e(Vector2(870, 365), 55, 38, 0, white), _e(Vector2(810, 340), 50, 40, 0, white),
			]
		"cat":
			return [
				_r([Vector2(365, 160), Vector2(385, 20), Vector2(475, 100)], orange),
				_r([Vector2(635, 160), Vector2(615, 20), Vector2(525, 100)], orange),
				_e(Vector2(500, 230), 165, 160, 0, orange),
				_e(Vector2(435, 200), 30, 30, 0, lime),
				_e(Vector2(565, 200), 30, 30, 0, lime),
				_r([Vector2(475, 255), Vector2(525, 255), Vector2(500, 285)], Color("#ff9ec4")),
			]
		"house":
			return [
				_e(Vector2(130, 100), 72, 72, 0, yellow),
				_r(_rect(380, 200, 640, 392), blue),
				_r([Vector2(340, 212), Vector2(510, 55), Vector2(680, 212)], red),
				_r(_rect(478, 285, 542, 392), brown),
				_r(_rect(405, 235, 460, 280), yellow),
				_r(_rect(560, 235, 615, 280), yellow),
				_r(_rect(808, 270, 842, 392), brown),
				_e(Vector2(825, 190), 95, 90, 0, green),
			]
		"snail":
			return [
				_e(Vector2(520, 350), 340, 38, 0, Color("#c9e4a6")),
				_e(Vector2(830, 300), 50, 50, 0, Color("#c9e4a6")),
				_e(Vector2(470, 205), 145, 140, 0, orange),
				_e(Vector2(470, 205), 70, 68, 0, yellow),
			]
		"caterpillar":
			var out: Array = []
			for i in 5:
				out.append(_e(Vector2(200 + i * 120, 285 - (i % 2) * 40), 72, 72, 0,
					lime if i % 2 == 0 else green))
			out.append(_e(Vector2(835, 215), 92, 92, 0, red))
			out.append(_e(Vector2(860, 190), 18, 18, 0, dark))
			return out
		"whale":
			return [
				_r([Vector2(700, 250), Vector2(880, 140), Vector2(855, 250), Vector2(900, 350)], blue),
				_e(Vector2(440, 250), 300, 125, 0, blue),
				_e(Vector2(420, 315), 220, 50, 0, Color("#cfe8ff")),
				_e(Vector2(250, 225), 16, 16, 0, dark),
				_e(Vector2(330, 75), 32, 32, 0, Color("#3fd0c9")),
				_e(Vector2(290, 105), 24, 24, 0, Color("#3fd0c9")),
				_e(Vector2(370, 105), 24, 24, 0, Color("#3fd0c9")),
			]
		"flower":
			var out: Array = [
				_r(_rect(488, 240, 512, 395), green),
				_e(Vector2(430, 330), 65, 26, -0.4, green),
				_e(Vector2(570, 320), 65, 26, 0.4, green),
			]
			for i in 6:
				var a := TAU * i / 6 - PI / 2
				out.append(_e(Vector2(500, 155) + Vector2(cos(a), sin(a)) * 85, 62, 38, a, pink))
			out.append(_e(Vector2(500, 155), 55, 55, 0, yellow))
			return out
	return []


static func _r(pts: Variant, col: Color) -> Dictionary:
	return {"pts": PackedVector2Array(pts), "col": col}


static func _e(c: Vector2, rx: float, ry: float, rot: float, col: Color) -> Dictionary:
	return {"pts": Art.ellipse_pts(c, rx, ry, rot, 36), "col": col}


static func _rect(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


## Upper half of a ring (a rainbow band).
static func _arc(c: Vector2, r0: float, r1: float, col: Color) -> Dictionary:
	var pts := PackedVector2Array()
	var n := 32
	for i in n + 1:
		var a := PI + PI * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r1)
	for i in n + 1:
		var a := TAU - PI * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r0)
	return {"pts": pts, "col": col}


## Sample points spread over the picture, each tagged with its top region.
static func samples(id: String) -> Array:
	var key := id + ":samples"
	if _cache.has(key):
		return _cache[key]
	var regs := regions(id)
	var out: Array = []
	var step := 16.0
	var y := step / 2
	while y < H:
		var x := step / 2
		while x < W:
			var p := Vector2(x, y)
			for i in range(regs.size() - 1, -1, -1):
				if Geometry2D.is_point_in_polygon(p, regs[i].pts):
					out.append(p)
					break
			x += step
		y += step
	_cache[key] = out
	return out


## Maps the design space onto a screen rectangle, keeping its shape.
static func fit(r: Rect2) -> Transform2D:
	var k := minf(r.size.x / W, r.size.y / H)
	var off := r.position + (r.size - Vector2(W, H) * k) / 2.0
	return Transform2D(0.0, Vector2(k, k), 0.0, off)


## Draws the coloring-page outline and faint color hints.
static func draw_template(ci: CanvasItem, id: String, xf: Transform2D, done := false,
		t := 0.0, hint_alpha := 0.24) -> void:
	var regs := regions(id)
	for reg in regs:
		var pts: PackedVector2Array = xf * (reg.pts as PackedVector2Array)
		# Pale paper tinted with the hint color, like an uncolored coloring page.
		var col: Color = (reg.col as Color).lerp(Color.WHITE, 0.6)
		col.a = clampf(hint_alpha * 3.0, 0.0, 0.85)
		ci.draw_colored_polygon(pts, col)
	var k := xf.get_scale().x
	for reg in regs:
		var pts: PackedVector2Array = xf * (reg.pts as PackedVector2Array)
		if done:
			var closed := pts.duplicate()
			closed.append(pts[0])
			ci.draw_polyline(closed, Color("#fff4a3"), maxf(1.5, 5.0 * k), true)
			continue
		# A row of soft round dots, evenly spaced along the outline.
		var gap := maxf(4.0, 15.0 * k)
		var r := maxf(1.0, 2.6 * k)
		var carry := 0.0
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var seg := a.distance_to(b)
			var d := carry
			while d < seg:
				ci.draw_circle(a.lerp(b, d / seg), r, Color(0.36, 0.5, 0.25, 0.7), true, -1.0, true)
				d += gap
			carry = d - seg
