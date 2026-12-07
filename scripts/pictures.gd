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
## The paint-by-number book: every part has a number, and the key says which flower
## and color goes there. A part only counts when the right flower in the right color
## fills it, and every part has to be filled.
const PBN_ORDER := ["strawberry", "ladybug", "balloon", "sailboat", "icecream",
	"mushroomhouse", "owl", "turtle", "castle", "rocket"]
## How much of each numbered part must hold the right flowers.
const PART_DONE_AT := 0.8
## The key for each paint-by-number picture: number n is KEYS[id][n - 1] =
## [flower kind, index into Game.PETAL_COLORS].
const KEYS := {
	"strawberry": [["rose", 2], ["tulip", 6], ["sunflower", 4]],
	"ladybug": [["rose", 2], ["bell", 9], ["tulip", 6]],
	"balloon": [["rose", 2], ["sunflower", 4], ["bell", 8], ["tulip", 11], ["daisy", 5]],
	"sailboat": [["daisy", 5], ["tulip", 11], ["bell", 8], ["sunflower", 4], ["heart", 2]],
	"icecream": [["tulip", 3], ["rose", 0], ["daisy", 5], ["star", 10], ["heart", 2]],
	"mushroomhouse": [["rose", 2], ["daisy", 5], ["tulip", 1], ["tulip", 11], ["star", 6]],
	"owl": [["rose", 11], ["daisy", 5], ["sunflower", 4], ["heart", 3], ["tulip", 6]],
	"turtle": [["star", 7], ["daisy", 6], ["tulip", 4], ["rose", 11]],
	"castle": [["star", 10], ["bell", 9], ["tulip", 11], ["heart", 0], ["sunflower", 4], ["daisy", 6]],
	"rocket": [["rose", 2], ["daisy", 5], ["bell", 8], ["star", 4], ["tulip", 3], ["sunflower", 4]],
}
const NAMES := {
	"free": "Free Garden", "heart": "Heart", "fish": "Fish", "butterfly": "Butterfly",
	"rainbow": "Rainbow", "cat": "Cat", "house": "Cozy House", "snail": "Snail",
	"caterpillar": "Caterpillar", "whale": "Whale", "flower": "Giant Flower",
	"strawberry": "Strawberry", "ladybug": "Ladybug", "balloon": "Hot Air Balloon",
	"sailboat": "Sailboat", "icecream": "Ice Cream", "mushroomhouse": "Mushroom House",
	"owl": "Owl", "turtle": "Turtle", "castle": "Castle", "rocket": "Rocket",
}


const COLOR_NAMES := ["pink", "light pink", "red", "orange", "yellow", "white", "light green",
	"teal", "blue", "purple", "lavender", "brown"]
const FLOWER_PLURALS := {
	"daisy": "daisies", "tulip": "tulips", "sunflower": "sunflowers", "rose": "roses",
	"bell": "bluebells", "star": "star flowers", "heart": "heart flowers", "rainbow": "rainbow flowers",
}


## "yellow sunflowers": what number n of a paint-by-number picture needs.
static func number_words(id: String, n: int) -> String:
	var k: Array = KEYS[id][n - 1]
	return "%s %s" % [COLOR_NAMES[k[1]], FLOWER_PLURALS.get(k[0], k[0])]


## What Biscuit says when a number in the key is tapped, or a flower is on the wrong number.
static func line_number(id: String, n: int) -> String:
	return "Number %d is %s!" % [n, number_words(id, n)]


static func line_wrong_number(id: String, n: int) -> String:
	return "Oops! That's number %d. It needs %s." % [n, number_words(id, n)]


static func is_pbn(id: String) -> bool:
	return KEYS.has(id)


## The picture book a picture is in.
static func book(id: String) -> Array:
	return PBN_ORDER if is_pbn(id) else ORDER


## [kind, Color] for number n (1-based) of a paint-by-number picture.
static func key(id: String, n: int) -> Array:
	var k: Array = KEYS[id][n - 1]
	return [k[0], Game.PETAL_COLORS[k[1]]]

static var _cache: Dictionary = {}


## Regions of a picture: [{pts: PackedVector2Array, col: Color}], or [] for "free".
static func regions(id: String) -> Array:
	if not _cache.has(id):
		_cache[id] = _build(id)
	return _cache[id]


static func _build(id: String) -> Array:
	if is_pbn(id):
		var regs: Array = []
		for reg: Dictionary in _build_pbn(id):
			# Join touching parts with the same number so they read as one shape.
			if not regs.is_empty() and regs[-1].n == reg.n:
				var merged := Geometry2D.merge_polygons(regs[-1].pts, reg.pts)
				if merged.size() == 1:
					regs[-1].pts = merged[0]
					continue
			regs.append(reg)
		for reg in regs:
			reg.col = key(id, reg.n)[1]
		return regs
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


## Paint-by-number parts. Each region gets a number "n" (its color comes from the key).
## Later regions sit on top of earlier ones.
static func _build_pbn(id: String) -> Array:
	match id:
		"strawberry":
			return [
				_n(_e(Vector2(500, 225), 195, 140, 0, Color.WHITE), 1),
				_n(_r([Vector2(330, 250), Vector2(670, 250), Vector2(500, 395)], Color.WHITE), 1),
				_n(_e(Vector2(425, 95), 80, 34, -0.35, Color.WHITE), 2),
				_n(_e(Vector2(575, 95), 80, 34, 0.35, Color.WHITE), 2),
				_n(_e(Vector2(500, 70), 34, 60, 0, Color.WHITE), 2),
				_n(_e(Vector2(415, 210), 32, 32, 0, Color.WHITE), 3),
				_n(_e(Vector2(580, 200), 32, 32, 0, Color.WHITE), 3),
				_n(_e(Vector2(470, 300), 32, 32, 0, Color.WHITE), 3),
				_n(_e(Vector2(570, 300), 30, 30, 0, Color.WHITE), 3),
			]
		"ladybug":
			return [
				_n(_e(Vector2(500, 255), 430, 135, 0, Color.WHITE), 3),
				_n(_e(Vector2(540, 230), 205, 140, 0, Color.WHITE), 1),
				_n(_e(Vector2(300, 230), 80, 75, 0, Color.WHITE), 2),
				_n(_e(Vector2(470, 175), 38, 38, 0, Color.WHITE), 2),
				_n(_e(Vector2(620, 180), 38, 38, 0, Color.WHITE), 2),
				_n(_e(Vector2(480, 290), 36, 36, 0, Color.WHITE), 2),
				_n(_e(Vector2(630, 285), 36, 36, 0, Color.WHITE), 2),
			]
		"balloon":
			return [
				_n(_e(Vector2(150, 290), 90, 48, 0, Color.WHITE), 5),
				_n(_e(Vector2(850, 110), 90, 48, 0, Color.WHITE), 5),
				_n(_e(Vector2(500, 160), 175, 155, 0, Color.WHITE), 1),
				_n(_e(Vector2(500, 160), 115, 155, 0, Color.WHITE), 2),
				_n(_e(Vector2(500, 160), 50, 155, 0, Color.WHITE), 3),
				_n(_r([Vector2(400, 290), Vector2(600, 290), Vector2(560, 330), Vector2(440, 330)], Color.WHITE), 4),
				_n(_r(_rect(445, 335, 555, 395), Color.WHITE), 4),
			]
		"sailboat":
			return [
				_n(_e(Vector2(150, 95), 70, 70, 0, Color.WHITE), 4),
				_n(_r(_rect(90, 330, 910, 397), Color.WHITE), 3),
				_n(_r([Vector2(270, 265), Vector2(730, 265), Vector2(650, 345), Vector2(350, 345)], Color.WHITE), 2),
				_n(_r([Vector2(515, 60), Vector2(515, 250), Vector2(700, 250)], Color.WHITE), 1),
				_n(_r([Vector2(490, 90), Vector2(490, 250), Vector2(330, 250)], Color.WHITE), 1),
				_n(_r([Vector2(505, 5), Vector2(600, 30), Vector2(505, 56)], Color.WHITE), 5),
			]
		"icecream":
			return [
				_n(_r([Vector2(390, 215), Vector2(610, 215), Vector2(500, 397)], Color.WHITE), 1),
				_n(_e(Vector2(435, 185), 100, 70, 0, Color.WHITE), 2),
				_n(_e(Vector2(565, 185), 100, 70, 0, Color.WHITE), 3),
				_n(_e(Vector2(500, 110), 95, 68, 0, Color.WHITE), 4),
				_n(_e(Vector2(500, 38), 32, 32, 0, Color.WHITE), 5),
			]
		"mushroomhouse":
			return [
				_n(_e(Vector2(500, 375), 420, 36, 0, Color.WHITE), 5),
				_n(_r(_rect(395, 185, 605, 372), Color.WHITE), 3),
				_n(_e(Vector2(500, 288), 40, 32, 0, Color.WHITE), 4),
				_n(_r(_rect(460, 288, 540, 372), Color.WHITE), 4),
				_n(_dome(Vector2(500, 195), 265, 185), 1),
				_n(_e(Vector2(405, 130), 40, 32, 0, Color.WHITE), 2),
				_n(_e(Vector2(530, 75), 42, 32, 0, Color.WHITE), 2),
				_n(_e(Vector2(625, 150), 38, 30, 0, Color.WHITE), 2),
			]
		"owl":
			return [
				_n(_e(Vector2(290, 372), 120, 30, 0, Color.WHITE), 5),
				_n(_e(Vector2(710, 372), 120, 30, 0, Color.WHITE), 5),
				_n(_r([Vector2(370, 110), Vector2(390, 10), Vector2(460, 80)], Color.WHITE), 1),
				_n(_r([Vector2(630, 110), Vector2(610, 10), Vector2(540, 80)], Color.WHITE), 1),
				_n(_e(Vector2(500, 215), 160, 165, 0, Color.WHITE), 1),
				_n(_e(Vector2(500, 285), 100, 92, 0, Color.WHITE), 2),
				_n(_e(Vector2(440, 150), 52, 50, 0, Color.WHITE), 3),
				_n(_e(Vector2(560, 150), 52, 50, 0, Color.WHITE), 3),
				_n(_r([Vector2(468, 195), Vector2(532, 195), Vector2(500, 245)], Color.WHITE), 4),
			]
		"turtle":
			return [
				_n(_r(_rect(100, 358, 900, 398), Color.WHITE), 4),
				_n(_e(Vector2(360, 335), 50, 40, 0, Color.WHITE), 3),
				_n(_e(Vector2(640, 335), 50, 40, 0, Color.WHITE), 3),
				_n(_e(Vector2(810, 255), 80, 66, 0, Color.WHITE), 3),
				_n(_r([Vector2(250, 300), Vector2(170, 330), Vector2(260, 335)], Color.WHITE), 3),
				_n(_dome(Vector2(500, 330), 280, 260), 2),
				_n(_e(Vector2(500, 150), 62, 50, 0, Color.WHITE), 1),
				_n(_e(Vector2(390, 245), 62, 50, 0, Color.WHITE), 1),
				_n(_e(Vector2(610, 245), 62, 50, 0, Color.WHITE), 1),
			]
		"castle":
			return [
				_n(_r(_rect(100, 370, 900, 398), Color.WHITE), 6),
				_n(_r(_rect(320, 195, 680, 372), Color.WHITE), 1),
				_n(_r(_rect(210, 140, 330, 372), Color.WHITE), 1),
				_n(_r(_rect(670, 140, 790, 372), Color.WHITE), 1),
				_n(_r(_rect(435, 112, 565, 200), Color.WHITE), 1),
				_n(_r([Vector2(195, 145), Vector2(270, 42), Vector2(345, 145)], Color.WHITE), 2),
				_n(_r([Vector2(655, 145), Vector2(730, 42), Vector2(805, 145)], Color.WHITE), 2),
				_n(_r([Vector2(420, 117), Vector2(500, 25), Vector2(580, 117)], Color.WHITE), 2),
				_n(_r([Vector2(272, 44), Vector2(272, 2), Vector2(332, 22)], Color.WHITE), 4),
				_n(_r([Vector2(732, 44), Vector2(732, 2), Vector2(792, 22)], Color.WHITE), 4),
				_n(_e(Vector2(500, 300), 42, 36, 0, Color.WHITE), 3),
				_n(_r(_rect(458, 300, 542, 372), Color.WHITE), 3),
				_n(_e(Vector2(270, 225), 28, 34, 0, Color.WHITE), 5),
				_n(_e(Vector2(730, 225), 28, 34, 0, Color.WHITE), 5),
				_n(_e(Vector2(395, 250), 30, 34, 0, Color.WHITE), 5),
				_n(_e(Vector2(605, 250), 30, 34, 0, Color.WHITE), 5),
			]
		"rocket":
			return [
				_n(_r(Art.star_pts(Vector2(190, 90), 55, 26), Color.WHITE), 4),
				_n(_r(Art.star_pts(Vector2(820, 120), 55, 26), Color.WHITE), 4),
				_n(_r(Art.star_pts(Vector2(230, 300), 50, 24), Color.WHITE), 4),
				_n(_r(Art.star_pts(Vector2(790, 310), 50, 24), Color.WHITE), 4),
				_n(_e(Vector2(500, 350), 62, 48, 0, Color.WHITE), 5),
				_n(_e(Vector2(500, 345), 32, 30, 0, Color.WHITE), 6),
				_n(_r([Vector2(425, 225), Vector2(425, 320), Vector2(335, 330)], Color.WHITE), 1),
				_n(_r([Vector2(575, 225), Vector2(575, 320), Vector2(665, 330)], Color.WHITE), 1),
				_n(_e(Vector2(500, 205), 90, 125, 0, Color.WHITE), 2),
				_n(_r([Vector2(418, 135), Vector2(500, 8), Vector2(582, 135)], Color.WHITE), 1),
				_n(_e(Vector2(500, 205), 46, 46, 0, Color.WHITE), 3),
			]
	return []


static func _n(reg: Dictionary, n: int) -> Dictionary:
	reg.n = n
	return reg


## The top half of an ellipse, flat side down at c.
static func _dome(c: Vector2, rx: float, ry: float) -> Dictionary:
	var pts := PackedVector2Array()
	for i in 33:
		var a := PI + PI * i / 32
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return {"pts": pts, "col": Color.WHITE}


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
	var owner: Array = []
	var step := 16.0
	var y := step / 2
	while y < H:
		var x := step / 2
		while x < W:
			var p := Vector2(x, y)
			for i in range(regs.size() - 1, -1, -1):
				if Geometry2D.is_point_in_polygon(p, regs[i].pts):
					out.append(p)
					owner.append(i)
					break
			x += step
		y += step
	_cache[key] = out
	_cache[id + ":owners"] = owner
	return out


## For each sample point, the index of the region it belongs to.
static func sample_owners(id: String) -> Array:
	samples(id)
	return _cache[id + ":owners"]


## Where to print each region's number: the sample deepest inside the region (farthest
## from any point that isn't part of it), or (-1, -1) for a region with no samples.
static func label_points(id: String) -> Array:
	var ck := id + ":labels"
	if _cache.has(ck):
		return _cache[ck]
	var pts := samples(id)
	var own := sample_owners(id)
	# Every grid point: which region it shows (-1 = outside the picture).
	var step := 16.0
	var grid: Array = []
	var gown: Array = []
	var at := {}
	for i in pts.size():
		at[pts[i]] = own[i]
	var y := step / 2
	while y < H:
		var x := step / 2
		while x < W:
			grid.append(Vector2(x, y))
			gown.append(at.get(Vector2(x, y), -1))
			x += step
		y += step
	var out: Array = []
	for r in regions(id).size():
		var best := Vector2(-1, -1)
		var bd := -1.0
		for i in pts.size():
			if own[i] != r:
				continue
			var p: Vector2 = pts[i]
			var d := INF
			for j in grid.size():
				if gown[j] != r:
					d = minf(d, p.distance_squared_to(grid[j]))
			# Edges of the design space count as outside too.
			d = minf(d, minf(pow(p.x + step / 2, 2), pow(W - p.x + step / 2, 2)))
			d = minf(d, minf(pow(p.y + step / 2, 2), pow(H - p.y + step / 2, 2)))
			if d > bd + 0.5:
				bd = d
				best = p
		out.append(best)
	_cache[ck] = out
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
		var col: Color = (reg.col as Color).lerp(Color.WHITE, 0.78 if is_pbn(id) else 0.6)
		col.a = clampf(hint_alpha * 3.0, 0.0, 0.85)
		if is_pbn(id) and not done:
			col = Color(1, 1, 1, 0.8).lerp(col, 0.5)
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


## Paint-by-number: a number badge in every part that isn't filled in yet.
## part_done[i] is true when region i holds enough of the right flowers.
static func draw_numbers(ci: CanvasItem, id: String, xf: Transform2D, part_done: Array,
		font: Font, t := 0.0) -> void:
	var regs := regions(id)
	var labels := label_points(id)
	var k := xf.get_scale().x
	var r := maxf(7.0, 17.0 * k)
	var fs := int(maxf(10.0, 24.0 * k))
	for i in regs.size():
		if (labels[i] as Vector2).x < 0:
			continue
		var c: Vector2 = xf * (labels[i] as Vector2)
		if i < part_done.size() and part_done[i]:
			continue
		var col: Color = regs[i].col
		ci.draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.18))
		ci.draw_circle(c, r, Color.WHITE)
		ci.draw_circle(c, r, col.darkened(0.25), false, maxf(1.5, 3.0 * k))
		var txt := str(regs[i].n)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string(font, c + Vector2(-w / 2, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color("#3b2a20"))
