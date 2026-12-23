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
	_champs()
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
		var v := y - 1.0 - _wrap_top(x, 10.0, 6.0)
		if absf(x) > 10.0 or v < 0.0 or v > 3.0:
			return null
		return Color("#ff6b7d") if v < 1.0 else Color("#d3203c"))
	_save("worn_bell_collar", false)
	_canvas(18, 18, Vector2(9, 1))
	_part(func(x: float, y: float) -> Variant:
		if Vector2(x, y - 12.0).length() < 2.0:
			return Color("#a8661a")  # clapper
		var half := 2.4 if y < 3.0 else (4.2 if y < 8.0 else 5.6)
		if y < 1.0 or y > 11.0 or absf(x) > half:
			return null
		if y > 8.0 and y < 9.0:
			return Color("#c98a1e")
		return Color("#fff3b0") if x < -half + 2.4 and x > -half + 1.0 else (Color("#e0a02a") if x > half - 2.0 else Color("#ffcf3f")))
	_save("worn_bell", false)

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
	for kind in ["rainbow", "night"]:
		_canvas(52, 26, Vector2(26, 6))
		_part(func(x: float, y: float) -> Variant:
			var r := Vector2(x / 1.3, y + 3.0).length()
			# The top edge follows her shoulders down.
			if r > 17.5 or r < 4.0 or y < -4.0 + maxf(0.0, absf(x) - 8.0) * 0.6 or absf(x) < 0.8 + maxf(0.0, y) * 0.4:
				return null
			var fold := 0.82 if fposmod(Vector2(x, y + 3.0).angle() * 7.0, 1.0) < 0.28 else 1.0
			if kind == "rainbow":
				return _shade(RAINBOW[clampi(int((r - 4.0) / 1.95), 0, 6)], fold)
			return _night(x, y, fold) if r < 15.8 else Color("#8ea6e8"))
		_save("worn_cape_" + kind, false)
		# The cape itself, hanging down her back: narrow at her shoulders, wide at the hem.
		_canvas(96, 58, Vector2(48, 2))
		_part(func(x: float, y: float) -> Variant:
			var half := lerpf(15.0, 42.0, pow(clampf(y / 50.0, 0.0, 1.0), 0.75))
			var u := x / half
			if y < 0.0 or absf(u) > 1.0 or y > 49.0 + 2.0 * cos(u * PI * 5.0) - 3.0 * u * u:
				return null
			var fold := 0.92 + 0.13 * cos(u * PI * 5.0)
			if kind == "rainbow":
				return _shade(RAINBOW[clampi(int(y / 7.2), 0, 6)], minf(1.0, fold))
			return Color("#8ea6e8") if y > 46.5 + 2.0 * cos(u * PI * 5.0) - 3.0 * u * u else _night(x, y, fold))
		_save("worn_cape_back_" + kind, false)


const RAINBOW := [Color("#e8282e"), Color("#ff8a1f"), Color("#ffd02e"), Color("#2fae4a"), Color("#2f8fe0"),
	Color("#4a4fc4"), Color("#9145c4")]


static func _night(x: float, y: float, g: float) -> Color:
	if posmod(int(floor(x)) * 5 + int(floor(y)) * 3, 23) == 0:
		return Color("#ffd86b")
	return _shade(Color("#2a3a78"), g)


## Whether p is inside a star with `n` points.
static func _in_star(p: Vector2, r: float, inner: float, n := 5) -> bool:
	var a := fposmod(p.angle() + PI / 2, TAU / n)
	return p.length() < lerpf(r, inner, minf(a, TAU / n - a) / (PI / n))


## A ball lit from the upper left.
static func _ball(p: Vector2, r: float, c: Color) -> Variant:
	if p.length() > r:
		return null
	if (p - Vector2(-0.35, -0.35) * r).length() < r * 0.35:
		return c.lerp(Color.WHITE, 0.75)
	return _shade(c, 0.8) if p.x + p.y > r * 0.6 else c


## A band across the top of her head: it curves round and its ends go behind her ears.
func _head_band(c: Color, thick: float) -> void:
	_part(func(x: float, y: float) -> Variant:
		var v := (y - _wrap_top(x, 18.0, 4.0)) / thick
		if absf(x) > 18.0 or v < 0.0 or v > 1.0:
			return null
		return c.lerp(Color.WHITE, 0.45) if v < 0.34 else (_shade(c, 0.78) if v > 0.7 else c))


## The champion outfits' pieces. (0, 0) is the middle of her hair, just above her fringe.
func _champs() -> void:
	# x3: three scoops, a cherry on top.
	_canvas(34, 48, Vector2(17, 42))
	_part(func(x: float, y: float) -> Variant: return _ball(Vector2(x, y + 36.0), 2.6, Color("#e02840")))
	for sc: Array in [[-27.0, 7.5, 7.0, Color("#ff9cc2")], [-17.0, 9.5, 7.5, Color("#fff0c8")], [-6.0, 12.0, 8.0, Color("#8fe0c4")]]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x / sc[1], (y - sc[0]) / sc[2])
			# A wavy skirt of melted ice cream round the bottom of each scoop.
			var skirt := absf(p.x) < 1.08 and p.y > 0.35 and p.y < 0.85 + 0.2 * cos(x * 1.05)
			if p.length() > 1.0 and not skirt or p.y > 0.85 + 0.2 * cos(x * 1.05):
				return null
			var ix := int(floor(x)) + 40
			var iy := int(floor(y)) + 60
			if (ix * 3 + iy * 7) % 29 == 0:
				return [Color("#ff5a8a"), Color("#5aa8ff"), Color("#ffd23f")][(ix + iy) % 3]
			if (p - Vector2(-0.4, -0.45)).length() < 0.25:
				return Color.WHITE
			return _shade(sc[3], 0.82 if p.x + p.y > 0.75 else 1.0))
	_save("worn_scoops", false)

	# x4: four-leaf clovers along a gold band.
	_canvas(44, 26, Vector2(22, 18))
	for cl: Array in [[-11.5, -5.5, 1.0], [11.5, -5.5, 1.0], [0.0, -8.0, 1.45]]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x - cl[0], y - cl[1]) / float(cl[2])
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				if (p - q * 2.3).length() < 2.35:
					if absf(p.x) < 0.45 or absf(p.y) < 0.45:
						return Color("#1d5c2c")
					return Color("#a5ea7c") if p.x + p.y < -4.4 or absf(absf(p.x) - absf(p.y)) < 0.4 else Color("#54c94f")
			return null, Color("#1d5c2c"))
	_head_band(Color("#f2b632"), 3.0)
	_save("worn_clovers", false)

	# x5: starfish and pearls on her head, a shell on a string of pearls round her neck.
	_canvas(44, 28, Vector2(22, 20))
	_part(func(x: float, y: float) -> Variant:
		var d := y - _wrap_top(x, 18.0, 4.0) - 1.0
		if absf(x) > 18.0 or absf(d) > 1.4:
			return null
		return Color("#cdbfae") if int(floor(x + 40.0)) % 3 == 0 else Color("#fffaf0"))
	for st: Array in [[-11.0, -4.0, 5.2, "#ffb04a"], [11.0, -4.0, 5.2, "#ffb04a"], [0.0, -6.5, 8.0, "#ff7a3c"]]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x - st[0], y - st[1])
			if not _in_star(p, st[2], st[2] * 0.5):
				return null
			var c := Color(st[3])
			return c.lerp(Color.WHITE, 0.6) if int(floor(x) + floor(y) * 2.0) % 5 == 0 else c)
	_save("worn_starfish", false)
	_canvas(30, 30, Vector2(15, 8))
	_part(func(x: float, y: float) -> Variant:
		var d := y - 8.0 - _wrap_top(x, 10.0, 13.0)
		if absf(x) > 10.0 or absf(d) > 1.3 + absf(x) * 0.12:
			return null
		return Color("#cdbfae") if (int(floor(y)) + 40) % 3 == 0 else Color("#fffaf0"))
	_part(func(x: float, y: float) -> Variant:
		# A scallop: ribs fanning up from its little foot.
		var p := Vector2(x, 19.0 - y)
		if absf(x) < 2.0 and p.y > -1.0 and p.y < 1.5:
			return Color("#ff9dbd")
		var a := atan2(x, p.y)
		if p.y < 0.5 or absf(a) > 1.05 or p.length() > 9.0 + 0.7 * cos(a * 12.0):
			return null
		return Color("#ee6f98") if cos(a * 12.0) < -0.55 else (Color("#ffe3ec") if p.length() > 7.0 else Color("#ffb9d0")))
	_save("worn_shell", false)

	# x6: a bee's headband with two bobbing feelers, and see-through wings.
	_canvas(44, 34, Vector2(22, 28))
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			var u := (-y - 2.0) / 16.0
			if u < 0.0 or u > 1.0 or absf(x - side * (5.0 + 7.0 * u * u)) > 0.9:
				return null
			return Color("#4a4048"))
		_part(func(x: float, y: float) -> Variant: return _ball(Vector2(x - side * 12.5, y + 20.0), 4.0, Color("#ffcf2e")))
	_part(func(x: float, y: float) -> Variant:
		var v := y - _wrap_top(x, 18.0, 4.0)
		if absf(x) > 18.0 or v < 0.0 or v > 3.0:
			return null
		return Color("#ffcf2e") if posmod(int(floor((x + 40.5) / 3.0)), 2) == 0 else Color("#4a4048"))
	_save("worn_feelers", false)
	_canvas(124, 72, Vector2(62, 36))
	var wing_line := Color("#5b87b5")
	for side: float in [-1.0, 1.0]:
		for l: Array in [[26.0, 14.0, 24.0, 9.5, -0.35], [32.0, -12.0, 28.0, 13.5, 0.5]]:
			_part(func(x: float, y: float) -> Variant:
				var p := (Vector2(x * side, y) - Vector2(l[0], l[1])).rotated(l[4])
				var u := p.x / float(l[2])
				var v := p.y / float(l[3])
				if u * u + v * v > 1.0:
					return null
				if absf(v) < 0.06 or absf(absf(v) - 0.42 * (u + 1.0) * 0.6) < 0.06:
					return Color("#8fb8de")  # veins
				return Color("#f4fbff") if v < -0.45 else Color("#cfe8fb"), wing_line)
	_save("worn_bee_wings", false)

	# x8: an octopus sitting on her head, all eight arms hanging down over her hair.
	_canvas(56, 46, Vector2(28, 34))
	var purple := Color("#a678e2")
	for k: int in [3, 2, 1, 0]:
		for side: float in [-1.0, 1.0]:
			_part(func(x: float, y: float) -> Variant:
				var px: float = x * side
				var from := 1.8 + k * 2.6
				var to: float = [3.5, 9.5, 15.5, 21.0][k]
				var low: float = [9.0, 8.0, 5.0, 0.0][k]
				var u := clampf((y + 10.0) / (low + 10.0), 0.0, 1.0)
				var mid := lerpf(from, to, u * u * (3.0 - 2.0 * u))
				# The tip curls outwards.
				if (Vector2(px, y) - Vector2(to + 1.4, low - 1.0)).length() < 1.9:
					return _shade(purple, 0.95)
				if y < -10.0 or y > low or absf(px - mid) > 2.2 - 0.5 * u:
					return null
				return Color("#e3c8ff") if px > mid + 0.6 and int(floor(y)) % 3 == 0 else _shade(purple, 0.9))
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(x / 12.5, (y + 18.0) / 12.0)
		if p.length() > 1.0:
			return null
		for side: float in [-1.0, 1.0]:
			var e := Vector2(x - side * 5.0, y + 14.0)
			if (e - Vector2(-0.8, -1.0)).length() < 0.9:
				return Color.WHITE
			if Vector2(e.x, e.y * 0.8).length() < 2.3:
				return Color("#33204d")
			if (e - Vector2(side * 3.0, 3.0)).length() < 1.5:
				return Color("#ff9ccb")
		if absf(y + 11.5 + absf(x) * -0.3 + 0.4) < 0.6 and absf(x) < 2.2:
			return Color("#33204d")
		if (p - Vector2(-0.4, -0.5)).length() < 0.2:
			return Color("#ecdcff")
		return _shade(purple, 0.85) if p.x + p.y > 0.85 else (purple.lerp(Color.WHITE, 0.2) if p.y < -0.35 else purple))
	_save("worn_octopus", false)

	# x10: a gold crown all the way round, ten jewels: five on the points, five on the band.
	_canvas(46, 32, Vector2(23, 23))
	var gold := Color("#ffc534")
	var gems := [Color("#ff4d6d"), Color("#3fa9ff"), Color("#38d27a"), Color("#b46bff"), Color("#ff8fd0")]
	_part(func(x: float, y: float) -> Variant:
		var top := _wrap_top(x, 18.0, 4.0)
		var near := clampf(roundf(x / 6.0), -2.0, 2.0) * 6.0
		var rise := 2.0 + (12.0 if near == 0.0 else 9.0) * maxf(0.0, 1.0 - absf(x - near) / 3.0)
		if absf(x) > 18.0 or y > top + 5.0 or y < top - rise:
			return null
		if y > top + 4.0 or (y > top - 1.0 and y < top):
			return Color("#c5811a")
		return Color("#fff0a8") if fposmod(x + 20.0, 6.0) < 1.6 and y < top else (_shade(gold, 0.86) if x > 9.0 else gold))
	for k in 5:
		var gx := (k - 2) * 6.0
		var gy := _wrap_top(gx, 18.0, 4.0)
		_part(func(x: float, y: float) -> Variant:
			return _ball(Vector2(x - gx, y - gy + (15.0 if k == 2 else 12.0)), 2.1, gems[k]))
		for y in range(int(gy + 23.5), int(gy + 23.5) + 3):
			for x in range(int(gx * 1.05 + 21.5), int(gx * 1.05 + 21.5) + 3):
				_b.set_pixel(x, y + 1, gems[(k + 2) % 5] if x > int(gx * 1.05 + 21.5) or y > int(gy + 23.5) else Color.WHITE)
	_save("worn_crown10", false)

	# x12: a silver tiara with a clock in the middle.
	_canvas(46, 32, Vector2(23, 23))
	var silver := Color("#c3cde6")
	_part(func(x: float, y: float) -> Variant:
		var top := _wrap_top(x, 18.0, 4.0)
		var rise := 3.0 + 7.0 * exp(-pow(x / 9.0, 2.0)) + 1.5 * cos(x * 0.9)
		if absf(x) > 18.0 or y > top + 3.0 or y < top - rise:
			return null
		if y > top + 2.0:
			return _shade(silver, 0.7)
		return Color("#5f86ff") if absf(absf(x) - 12.0) < 1.2 and absf(y - top + 1.0) < 1.2 else (
			Color.WHITE if y < top - rise + 1.5 else silver))
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(x, y + 8.0)
		var r := p.length()
		if r > 7.6:
			return null
		if r > 6.0:
			return Color("#ffd75a") if p.x + p.y < 0.0 else Color("#d29a28")
		if (absf(p.x) < 0.6 and p.y < 0.6 and p.y > -4.5) or (absf(p.y) < 0.6 and p.x > -0.6 and p.x < 3.2):
			return Color("#2a3a78")  # hands
		if (absf(p.x) < 0.6 or absf(p.y) < 0.6) and r > 4.8:
			return Color("#8a93b8")
		return Color("#fffdf4"))
	_save("worn_clock", false)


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
