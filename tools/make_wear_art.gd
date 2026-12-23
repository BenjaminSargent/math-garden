extends SceneTree
## Makes the art for Biscuit's colour versions and the things drawn here pixel by pixel:
##   Godot --headless --path . --script res://tools/make_wear_art.gd
## <id>_dye.png is a thing with its main colour taken out into <id>_dye_tint.png (as grey),
## so the game can colour it in any colour. The bow and heart sunglasses are drawn from
## the little maps below. Writes scripts/wear_info.gd (content boxes, like SpriteInfo).

## [sprite, hue from, hue to, least saturation, least brightness]
const DYES := [
	["hat", 0.88, 1.0, 0.3, 0.0],
	["scarf", 0.5, 0.72, 0.15, 0.0],
	["glasses", 0.88, 1.0, 0.3, 0.55],
	["boots", 0.09, 0.19, 0.3, 0.0],
]

## o outline, 1 2 3 the colour (light, shadow, middle), w white shine.
const BOW := [
	"oo...........oo",
	"o1oo.......oo1o",
	"o311oo...oo113o",
	"o23311ooo11332o",
	"o2233o111o3322o",
	"o2223o323o3222o",
	"o22333ooo33322o",
	"o223oo...oo322o",
	"o2oo.......oo2o",
	"oo...........oo",
]
## f frame (coloured), L lens, h shine on the lens.
const HEART := [
	".fff...fff.",
	"fLLLf.fLLLf",
	"fLhhLfLLLLf",
	"fLhLLLLLLLf",
	"fLLLLLLLLLf",
	".fLLLLLLLf.",
	"..fLLLLLf..",
	"...fLLLf...",
	"....fLf....",
	".....f.....",
]
const SHADE := {"1": 1.0, "3": 0.86, "2": 0.7, "f": 1.0}
const OUTLINE := Color("#4a2531")
const LENS := Color("#3b2238")
const SHINE := Color("#f4e8ff")

var info := {}


func _init() -> void:
	for d in DYES:
		_dye(d[0], d[1], d[2], d[3], d[4])
	_draw_map("bow", BOW, 0)
	var glasses: Array = []
	for row in HEART:
		glasses.append("..." + row + "......." + row + "...")
	# The bridge between the hearts, and the arms out to the sides.
	glasses[2] = "fff" + HEART[2] + "fffffff" + HEART[2] + "fff"
	_draw_map("hearts", glasses, 0)
	_wings()
	_worn()
	var keys := info.keys()
	keys.sort()
	var out := "class_name WearInfo\n## Made by tools/make_wear_art.gd: content boxes of Biscuit's colour-in things.\n\nconst INFO := {\n"
	for k in keys:
		out += "\t\"%s\": %s,\n" % [k, JSON.stringify(info[k])]
	out += "}\n"
	var f := FileAccess.open("res://scripts/wear_info.gd", FileAccess.WRITE)
	f.store_string(out)
	print("made ", keys)
	quit()


func _dye(id: String, h0: float, h1: float, smin: float, vmin: float) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/%s.png" % id))
	img.convert(Image.FORMAT_RGBA8)
	var tint := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var vmax := 0.01
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5 or c.h < h0 or c.h > h1 or c.s < smin or c.v < vmin:
				continue
			# Keep the shading, lifted a little so pale colours stay bright.
			var v := c.v * (1.0 - c.s * 0.25)
			tint.set_pixel(x, y, Color(v, v, v, c.a))
			img.set_pixel(x, y, Color(0, 0, 0, 0))
			vmax = maxf(vmax, v)
	for y in tint.get_height():
		for x in tint.get_width():
			var c := tint.get_pixel(x, y)
			if c.a > 0.0:
				var v := clampf(c.r / vmax, 0.0, 1.0)
				tint.set_pixel(x, y, Color(v, v, v, c.a))
	img.save_png(ProjectSettings.globalize_path("res://assets/art/%s_dye.png" % id))
	tint.save_png(ProjectSettings.globalize_path("res://assets/art/%s_dye_tint.png" % id))
	var r := tint.get_used_rect().merge(img.get_used_rect())
	info[id + "_dye"] = {"r": [r.position.x, r.position.y, r.size.x, r.size.y], "tint": true}


func _draw_map(id: String, rows: Array, pad: int) -> void:
	var w: int = rows[0].length() + pad * 2
	var h: int = rows.size() + pad * 2
	var base := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var tint := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			var p := Vector2i(x + pad, y + pad)
			if SHADE.has(ch):
				var v: float = SHADE[ch]
				tint.set_pixelv(p, Color(v, v, v))
			elif ch == "o":
				base.set_pixelv(p, OUTLINE)
			elif ch == "L":
				base.set_pixelv(p, LENS)
			elif ch == "h" or ch == "w":
				base.set_pixelv(p, SHINE)
	base.save_png(ProjectSettings.globalize_path("res://assets/art/%s.png" % id))
	tint.save_png(ProjectSettings.globalize_path("res://assets/art/%s_tint.png" % id))
	info[id] = {"r": [0, 0, w, h], "tint": true}


# ------------------------------------------------------------ things shaped to her body
# These are what she wears (the wardrobe's pictures stay as they were). One pixel here is one
# of her pixels, and (0, 0) is the middle of her collar (or of her forehead, or a foot).

const WHITE := Color("#fdf6ee")
var _b: Image
var _t: Image
var _o: Vector2


func _canvas(w: int, h: int, origin: Vector2) -> void:
	_b = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_t = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_o = origin


## Paints one part over what's there, with an outline round it. f(x, y) gives null outside
## the part, a number (how light, for the colour-in part) or a Color.
func _part(f: Callable, outline := OUTLINE) -> void:
	var r := Rect2i(Vector2i.ZERO, _b.get_size())
	var cells := {}
	for y in r.size.y:
		for x in r.size.x:
			var v: Variant = f.call(x + 0.5 - _o.x, y + 0.5 - _o.y)
			if v != null:
				cells[Vector2i(x, y)] = v
	for c: Vector2i in cells:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if r.has_point(q) and not cells.has(q):
				_b.set_pixelv(q, outline)
				_t.set_pixelv(q, Color(0, 0, 0, 0))
	for c: Vector2i in cells:
		if cells[c] is Color:
			_b.set_pixelv(c, cells[c])
			_t.set_pixelv(c, Color(0, 0, 0, 0))
		else:
			var g: float = cells[c]
			_b.set_pixelv(c, Color(0, 0, 0, 0))
			_t.set_pixelv(c, Color(g, g, g))


func _save(id: String, tinted: bool) -> void:
	_b.save_png(ProjectSettings.globalize_path("res://assets/art/%s.png" % id))
	info[id] = {"r": [0, 0, _b.get_width(), _b.get_height()], "o": [_o.x, _o.y]}
	if tinted:
		_t.save_png(ProjectSettings.globalize_path("res://assets/art/%s_tint.png" % id))
		info[id].tint = true


## The top of something wrapped round her neck: it dips in front and rises to the sides.
static func _wrap_top(x: float, half: float, dip: float) -> float:
	return -dip * pow(x / half, 2.0)


static func _shade(c: Color, g: float) -> Color:
	return Color(c.r * g, c.g * g, c.b * g)


func _worn() -> void:
	# A scarf: round her neck, knotted in front with two short ends. White dots.
	var dots := func(x: float, y: float, g: float) -> Variant:
		var ix := int(floor(x)) + 40
		var iy := int(floor(y)) + 40
		return WHITE if (iy % 3 == 0 and (ix + (iy / 3 % 2) * 2) % 5 == 0) else g
	var tail := func(x: float, y: float, side: float, long: float) -> Variant:
		var u := (y - 7.0) / long
		if u < 0.0 or u > 1.0:
			return null
		var mid := side * (1.5 + 6.0 * u)
		var half := 2.0 + 2.8 * u
		if absf(x - mid) > half or u > 1.0 - 0.22 * absf(x - mid - side * 1.5) / half:
			return null
		return dots.call(x, y, 0.72 if (x - mid) * side < -half * 0.35 else (1.0 if (x - mid) * side < half * 0.4 else 0.86))
	var band := func(x: float, y: float, half: float, dip: float, thick: float) -> Variant:
		var v := (y - _wrap_top(x, half, dip)) / (thick * (1.0 - 0.35 * pow(absf(x) / half, 3.0)))
		if absf(x) > half or v < 0.0 or v > 1.0:
			return null
		# Folds: light on top, a crease, light again, dark underneath.
		var g := 1.0 if v < 0.36 else (0.72 if v < 0.5 else (0.92 if v < 0.78 else 0.68))
		return g * (1.0 - 0.14 * absf(x) / half)
	_canvas(44, 34, Vector2(22, 6))
	_part(func(x: float, y: float) -> Variant: return tail.call(x, y, -1.0, 14.0))
	_part(func(x: float, y: float) -> Variant: return tail.call(x, y, 1.0, 12.0))
	_part(func(x: float, y: float) -> Variant:
		var g: Variant = band.call(x, y, 14.5, 5.5, 8.0)
		return null if g == null else dots.call(x, y, g))
	_part(func(x: float, y: float) -> Variant:
		if absf(x) > 3.0 or y < 2.0 or y > 8.0 or absf(x) + absf(y - 5.0) > 5.0:
			return null
		return 1.0 if y < 4.5 else (0.86 if y < 6.5 else 0.72))
	_save("worn_scarf", true)

	# The team captain's scarf: red and white stripes, both ends hanging down one side.
	var red := Color("#d92544")
	var stripe := func(along: float, g: float) -> Color:
		return _shade(red if posmod(int(floor(along / 3.0)), 2) == 0 else WHITE, g)
	_canvas(44, 40, Vector2(22, 6))
	for e: Array in [[9.0, 0.16, 18.0], [4.5, -0.1, 21.0]]:
		_part(func(x: float, y: float) -> Variant:
			var mid: float = e[0] + (y - 6.0) * e[1]
			if absf(x - mid) > 3.0 or y < 5.0 or y > e[2] + 3.0:
				return null
			if y > e[2]:
				return Color("#27305e") if int(floor(x - mid + 3.0)) % 2 == 0 else null  # fringe
			return stripe.call(y, 1.0 if x < mid + 1.0 else 0.82))
	_part(func(x: float, y: float) -> Variant:
		var g: Variant = band.call(x, y, 14.5, 5.5, 8.0)
		return null if g == null else stripe.call(x + 1.5 + y * 0.4, g))
	_save("worn_captain", false)

	# The gold medal on a blue ribbon that comes from round her neck.
	_canvas(36, 34, Vector2(18, 6))
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			var u := (y + 4.0) / 14.0
			var mid := side * lerpf(12.0, 1.2, clampf(u, 0.0, 1.0))
			if u < 0.0 or u > 1.0 or absf(x - mid) > 2.0:
				return null
			return Color("#8fc4ff") if absf(x - mid) < 0.7 else Color("#3f78d0"))
	_part(func(x: float, y: float) -> Variant:
		var d := Vector2(x, y - 15.0)
		var r := d.length()
		if r > 6.6:
			return null
		if r > 5.2:
			return Color("#ffe58a") if d.x + d.y < 0.0 else Color("#c98a1e")
		var a := fposmod(d.angle() + PI / 2, TAU / 5)
		var star := lerpf(4.6, 1.9, absf(minf(a, TAU / 5 - a)) / (TAU / 10))
		return Color("#fff6c4") if r < star else Color("#eeb02f"))
	_save("worn_medal", false)

	# The lucky bell's red collar.
	_canvas(36, 16, Vector2(18, 6))
	_part(func(x: float, y: float) -> Variant:
		var v := y - 1.0 - _wrap_top(x, 13.0, 3.5)
		if absf(x) > 13.0 or v < 0.0 or v > 3.0:
			return null
		return Color("#ff6b7d") if v < 1.0 else Color("#d3203c"))
	_save("worn_bell_collar", false)

	# The captain's sweatband: curves round her forehead, a football in the middle.
	_canvas(56, 18, Vector2(28, 6))
	_part(func(x: float, y: float) -> Variant:
		var v := (y - _wrap_top(x, 24.0, 4.0)) / 7.0
		if absf(x) > 24.0 or v < 0.0 or v > 1.0:
			return null
		var g := 1.0 - 0.25 * pow(absf(x) / 24.0, 2.0)
		return _shade(WHITE if v > 0.4 and v < 0.62 else (Color("#f0435a") if v < 0.4 else Color("#c81f3c")), g))
	_part(func(x: float, y: float) -> Variant:
		var d := Vector2(x, y - 3.5)
		if d.length() > 4.4:
			return null
		var patch := d.length() < 1.6 or (d.length() > 3.3 and fposmod(d.angle() + 0.3, TAU / 5) < 0.6)
		return Color("#2b2b38") if patch else WHITE)
	_save("worn_band", false)

	# One rain boot, from the front; (0, 0) is under its heel. The other is its mirror image.
	_canvas(18, 24, Vector2(9, 21))
	_part(func(x: float, y: float) -> Variant:
		# The leg part, then the foot, a little wider and turned out.
		var half := 5.0 if y < -15.0 else (4.4 if y < -8.0 else (5.4 if y < -6.0 else 6.4))
		var mid := 0.0 if y < -8.0 else 0.3
		if y < -17.0 or y > 0.0 or absf(x - mid) > half or (y > -1.0 and absf(x - mid) > half - 1.0):
			return null
		if y > -2.0:
			return Color("#5b3a45")  # sole
		if y < -14.0:
			return 1.0 if y < -15.0 else 0.66  # rolled top
		if x - mid < -half + 2.6 and x - mid > -half + 1.0 and ((y > -13.0 and y < -9.0) or (y > -6.0 and y < -4.0)):
			return Color("#fffaf2")  # shine
		return 0.68 if x - mid > half - 2.4 else (0.76 if y > -9.0 and y < -7.0 else 0.92))
	_save("worn_boot", true)

	# The shoulders of the two capes, open at the front under the clasp.
	var arcs := [Color("#e8282e"), Color("#ff8a1f"), Color("#ffd02e"), Color("#2fae4a"), Color("#2f74d8"), Color("#7a3bb8")]
	for kind in ["rainbow", "night"]:
		_canvas(52, 26, Vector2(26, 6))
		_part(func(x: float, y: float) -> Variant:
			var d := Vector2(x / 1.3, y + 3.0)
			var r := d.length()
			if r > 17.5 or y < -5.0 + 0.0 or r < 4.0 or absf(x) < 0.8 + maxf(0.0, y) * 0.4:
				return null
			var fold := 0.82 if fposmod(d.angle() * 7.0, 1.0) < 0.28 else 1.0
			if kind == "rainbow":
				return _shade(arcs[clampi(int((r - 4.0) / 2.3), 0, 5)], fold)
			if r > 15.8:
				return Color("#8ea6e8")
			if posmod(int(floor(x)) * 5 + int(floor(y)) * 3, 23) == 0:
				return Color("#ffd86b")
			return _shade(Color("#26356f"), fold))
		_save("worn_cape_" + kind, false)


## Fairy wings drawn from four tilted ovals: a big upper and a small lower wing each side,
## outlined, a darker edge, a vein down each and a few white spots. Sized to Biscuit.
func _wings() -> void:
	var w := 118
	var h := 74
	var cx := w / 2.0
	var lobes := [[30.0, 25.0, 27.0, 17.0, -0.55], [20.0, 50.0, 16.0, 12.0, 0.5]]
	var inside := func(x: float, y: float) -> float:
		var best := 9.0
		for side in [-1.0, 1.0]:
			for l: Array in lobes:
				var dx: float = x - (cx + side * l[0])
				var dy: float = y - l[1]
				var a: float = l[4] * side
				var u := dx * cos(a) + dy * sin(a)
				var v := -dx * sin(a) + dy * cos(a)
				best = minf(best, sqrt(pow(u / l[2], 2) + pow(v / l[3], 2)))
		return best
	var base := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var tint := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d: float = inside.call(x + 0.5, y + 0.5)
			if d > 1.0:
				continue
			var edge := false
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				if inside.call(x + 0.5 + o.x, y + 0.5 + o.y) > 1.0:
					edge = true
			if edge:
				base.set_pixel(x, y, OUTLINE)
				continue
			# Light in the middle of each wing, deeper towards the edge.
			var g := 1.0 if d < 0.55 else (0.88 if d < 0.8 else 0.74)
			tint.set_pixel(x, y, Color(g, g, g, 0.92))
	# A vein from her back out along each upper wing, and white spots near the tips.
	for side in [-1.0, 1.0]:
		for k in 22:
			var x := int(cx + side * (6 + k))
			var y := int(34 - k * 0.55)
			if tint.get_pixel(x, y).a > 0.0:
				tint.set_pixel(x, y, Color(0.66, 0.66, 0.66, 0.92))
		for sp in [Vector2(40, 16), Vector2(46, 22), Vector2(25, 52)]:
			var p := Vector2i(int(cx + side * sp.x), int(sp.y))
			if tint.get_pixelv(p).a > 0.0:
				tint.set_pixelv(p, Color(0, 0, 0, 0))
				base.set_pixelv(p, SHINE)
	base.save_png(ProjectSettings.globalize_path("res://assets/art/wings.png"))
	tint.save_png(ProjectSettings.globalize_path("res://assets/art/wings_tint.png"))
	info["wings"] = {"r": [0, 0, w, h], "tint": true}
