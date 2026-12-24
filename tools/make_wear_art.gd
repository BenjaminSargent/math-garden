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
	_more()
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

	# The shoulders of the capes (rainbow, midnight and superhero), open at the front under the clasp.
	for kind in ["rainbow", "night", "hero"]:
		_canvas(52, 26, Vector2(26, 6))
		_part(func(x: float, y: float) -> Variant:
			var r := Vector2(x / 1.3, y + 3.0).length()
			# The top edge follows her shoulders down.
			if r > 17.5 or r < 4.0 or y < -4.0 + maxf(0.0, absf(x) - 8.0) * 0.6 or absf(x) < 0.8 + maxf(0.0, y) * 0.4:
				return null
			var fold := 0.82 if fposmod(Vector2(x, y + 3.0).angle() * 7.0, 1.0) < 0.28 else 1.0
			if kind == "rainbow":
				return _shade(RAINBOW[clampi(int((r - 4.0) / 1.95), 0, 6)], fold)
			if kind == "hero":
				return _shade(HERO, fold) if r < 15.8 else Color("#ffd23f")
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
			if kind == "hero":
				return Color("#ffd23f") if y > 45.5 + 2.0 * cos(u * PI * 5.0) - 3.0 * u * u else _shade(HERO, minf(1.0, fold))
			return Color("#8ea6e8") if y > 46.5 + 2.0 * cos(u * PI * 5.0) - 3.0 * u * u else _night(x, y, fold))
		_save("worn_cape_back_" + kind, false)


const HERO := Color("#1fa7a0")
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


## Everyday things drawn to fit her, added after the first 37. Hats: (0, 0) is the middle of
## her hair just above her fringe. Neck: the middle of her collar. Feet: under a heel.
func _more() -> void:
	var white := Color("#fffaf2")
	# --- hats
	# Santa hat: the point flops over to one side, a pompom on the end.
	_canvas(56, 54, Vector2(26, 44))
	_part(func(x: float, y: float) -> Variant:
		var u := (-3.0 - y) / 27.0
		if u < 0.0 or u > 1.0:
			return null
		var mid := 15.0 * pow(u, 2.2)
		var half := lerpf(14.5, 3.0, pow(u, 0.85))
		if absf(x - mid) > half:
			return null
		var v := (x - mid) / half
		return Color("#a3152c") if v > 0.5 or absf(v + 0.1 - u * 0.5) < 0.07 else (Color("#f0485a") if v < -0.45 else Color("#d8233c")))
	_part(func(x: float, y: float) -> Variant: return _ball(Vector2(x - 18.0, y + 29.0), 4.8, white))
	_part(func(x: float, y: float) -> Variant:
		var v := (y - _wrap_top(x, 19.0, 4.0) + 5.0 + 0.6 * cos(x * 1.3)) / 6.5
		if absf(x) > 19.0 or v < 0.0 or v > 1.0:
			return null
		return Color("#d5d0e4") if v > 0.72 else white)
	_save("worn_santa", false)

	# Reindeer antlers on a green band with holly in the middle.
	_canvas(60, 46, Vector2(30, 38))
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x * side, y)
			for l: Array in [[Vector2(5, -3), Vector2(9, -16), 2.0], [Vector2(9, -16), Vector2(18, -31), 1.8],
					[Vector2(8, -13), Vector2(2.5, -23), 1.5], [Vector2(12.5, -22), Vector2(22, -24), 1.5]]:
				var q := Geometry2D.get_closest_point_to_segment(p, l[0], l[1])
				if p.distance_to(q) < l[2]:
					return Color("#d29a62") if (p - q).x < 0.2 else Color("#a86f3f")
			return null)
	_head_band(Color("#2f9e4f"), 3.4)
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x * side - 5.0, y + 1.5).rotated(0.3)
			var half := 2.7 * (1.0 - pow(absf(p.x) / 5.2, 2.0)) + 0.5 * cos(p.x * 2.6)
			if absf(p.x) > 5.0 or absf(p.y) > half:
				return null
			return Color("#8fe08a") if absf(p.y) < 0.6 else Color("#3cb35a"))
	for b: Vector2 in [Vector2(-1.8, -1.0), Vector2(1.8, -1.0), Vector2(0, -3.6)]:
		_part(func(x: float, y: float) -> Variant: return _ball(Vector2(x, y) - b, 1.9, Color("#e8283e")))
	_save("worn_antlers", false)

	# Wizard hat: a wide brim, a bent point, gold stars and a buckle band.
	_canvas(64, 60, Vector2(32, 49))
	var wiz := Color("#5b4bc4")
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(x / 28.0, (y + 0.5 + 0.006 * x * x) / 4.6)
		if p.length() > 1.0:
			return null
		return _shade(wiz, 0.72) if p.y > 0.25 else (wiz.lerp(Color.WHITE, 0.22) if p.y < -0.45 else wiz))
	_part(func(x: float, y: float) -> Variant:
		var u := (-2.0 - y) / 38.0
		if u < 0.0 or u > 1.0:
			return null
		var mid := 3.0 * sin(u * 4.0) - 11.0 * pow(u, 4.0)
		var half := lerpf(13.5, 1.6, pow(u, 0.75))
		if absf(x - mid) > half:
			return null
		if u < 0.14:
			return Color("#ffe58a") if absf(x) < 3.2 and not (absf(x) < 1.4 and u > 0.04 and u < 0.1) else Color("#ffb52e")
		for st: Array in [[-3.5, -17.0, 3.6], [4.5, -23.0, 3.0], [0.0, -30.5, 2.4]]:
			if _in_star(Vector2(x - st[0], y - st[1]), st[2], st[2] * 0.45):
				return Color("#ffd84d")
		var v := (x - mid) / half
		return _shade(wiz, 0.76) if v > 0.45 else (wiz.lerp(Color.WHITE, 0.22) if v < -0.55 else wiz))
	_save("worn_wizard", false)

	# Strawberry hat: a plump berry pulled down over her hair, leaves and a stalk on top.
	_canvas(52, 48, Vector2(26, 39))
	_part(func(x: float, y: float) -> Variant:
		var top := (y + 6.0) / 21.0
		if y > _wrap_top(x, 18.0, 4.0) + 2.0 or absf(x) > 18.0 or pow(absf(x) / 18.0, 2.4) + pow(absf(minf(top, 0.0)), 2.2) > 1.0:
			return null
		var red := Color("#f0384f")
		if y > _wrap_top(x, 18.0, 4.0) - 0.6:
			return Color("#b51d38")
		var row := int(floor((y + 40.0) / 5.0))
		if absf(fposmod(x + (row % 2) * 4.0, 8.0) - 4.0) < 0.9 and fposmod(y + 40.0, 5.0) < 2.0:
			return Color("#ffe27a")
		return _shade(red, 0.82) if x > 9.0 else (red.lerp(Color.WHITE, 0.3) if x < -8.0 and y < -12.0 else red))
	_part(func(x: float, y: float) -> Variant:
		return Color("#2f8f3f") if absf(x - (-y - 26.0) * 0.25) < 1.5 and y < -25.0 and y > -34.0 else null)
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(x, (y + 25.0) * 1.7)
		if not _in_star(p, 14.0, 5.5, 7):
			return null
		return Color("#7fdc6a") if absf(fposmod(p.angle() + PI / 2 + TAU / 14, TAU / 7) - TAU / 14) < 0.09 else Color("#46b54c"))
	_save("worn_strawberry", false)

	# Unicorn: a swirly gold horn on a rainbow band, a flower each side.
	_canvas(46, 44, Vector2(23, 36))
	_part(func(x: float, y: float) -> Variant:
		var u := (-1.0 - y) / 29.0
		if u < 0.0 or u > 1.0 or absf(x) > lerpf(5.2, 0.8, u):
			return null
		var swirl := fposmod(y * 1.0 + x * 0.55, 5.0)
		return Color("#e39a1f") if swirl < 1.2 else (Color("#fff3b8") if x < -lerpf(1.6, 0.2, u) else Color("#ffd24a")))
	_part(func(x: float, y: float) -> Variant:
		var v := y - _wrap_top(x, 18.0, 4.0)
		if absf(x) > 18.0 or v < 0.0 or v > 4.0:
			return null
		return [Color("#ff8fc0"), Color("#ffe07a"), Color("#86dcf5"), Color("#c3a0f5")][clampi(int(v), 0, 3)])
	for fl: Array in [[-8.5, -1.5, "#ff8fc0"], [8.5, -1.5, "#a98bf5"]]:
		_part(func(x: float, y: float) -> Variant: return _petals(Vector2(x - fl[0], y - fl[1]), 5.2, Color(fl[2])))
	_save("worn_unicorn", false)

	# --- hair clips; (0, 0) is the middle
	_canvas(24, 20, Vector2(12, 10))
	for side: float in [-1.0, 1.0]:
		for l: Array in [[4.6, 3.6, 3.6, 3.2], [5.6, -3.0, 5.0, 4.4]]:
			_part(func(x: float, y: float) -> Variant:
				var p := Vector2((x * side - l[0]) / l[2], (y - l[1]) / l[3])
				if p.length() > 1.0:
					return null
				return Color("#fff3a8") if p.length() < 0.38 else (Color("#37b6e8") if p.length() > 0.8 else Color("#7fdcff")))
	_part(func(x: float, y: float) -> Variant: return Color("#5b3a6e") if absf(x) < 1.1 and absf(y) < 6.0 else null)
	_save("worn_butterfly", false)
	_canvas(22, 22, Vector2(11, 11))
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(x, y - 0.5)
		if not _in_star(p, 9.6, 4.6):
			return null
		return Color("#fff7cf") if _in_star(p + Vector2(0.6, 0.8), 4.4, 2.2) else (Color("#f0a92a") if p.x + p.y > 3.4 else Color("#ffd23f")))
	_save("worn_star", false)

	# --- glasses; (0, 0) is between her eyes
	var rim := Color("#4b3a8f")
	_canvas(50, 22, Vector2(25, 11))
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			return Color("#7a66d6") if x * side > 16.0 and x * side < 23.0 and absf(y + 1.5) < 0.6 else null, rim)
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x * side - 9.2, y)
			if p.length() > 6.9:
				return null
			if p.length() > 5.8:
				return Color("#a591ff") if p.x * side + p.y < 0.0 else Color("#7a66d6")
			var glint := absf(p.x * side + p.y + 4.0) < 0.8 and p.length() < 5.0
			return Color(1, 1, 1, 0.85) if glint else Color(0.86, 0.93, 1.0, 0.16), rim)
	_part(func(x: float, y: float) -> Variant: return Color("#a591ff") if absf(x) < 1.6 and absf(y + 1.5) < 0.6 else null, rim)
	_save("worn_round", false)
	_canvas(54, 22, Vector2(27, 11))
	_part(func(x: float, y: float) -> Variant:
		return Color("#ff9d2e") if absf(x) > 15.0 and absf(x) < 25.0 and absf(y) < 1.8 else null)
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2((x * side - 9.2) / 8.4, y / 6.8)
			var d := pow(absf(p.x), 2.8) + pow(absf(p.y), 2.8)
			if d > 1.0:
				return null
			if d > 0.5:
				return Color("#ffb648") if y < 0.0 else Color("#f0851f")
			return Color(1, 1, 1, 0.8) if absf(x + y - side * 9.2 + 5.0) < 0.8 else Color(0.45, 0.85, 1.0, 0.24))
	_part(func(x: float, y: float) -> Variant: return Color("#ffb648") if absf(x) < 1.6 and absf(y) < 1.4 else null)
	_save("worn_goggles", false)

	# --- round her neck
	# A gold heart locket on a fine chain.
	_canvas(30, 32, Vector2(15, 8))
	_part(func(x: float, y: float) -> Variant:
		var d := y - 8.0 - _wrap_top(x, 10.0, 13.0)
		if absf(x) > 10.0 or absf(d) > 0.9 + absf(x) * 0.12:
			return null
		return Color("#d9962a") if (int(floor(y)) + int(floor(x)) + 60) % 2 == 0 else Color("#ffe58a"))
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(absf(x), y - 13.5)
		if not ((p - Vector2(3.0, -1.0)).length() < 3.5 or (p.y > -1.0 and p.x + p.y * 0.95 < 6.6 and p.y < 7.0)):
			return null
		if (Vector2(x, y) - Vector2(-3.2, 11.6)).length() < 1.2:
			return Color.WHITE
		return Color("#d9304f") if x + y > 17.0 else Color("#ff5c7c"), Color("#8a5a12"))
	_save("worn_locket", false)

	# A flower lei: blossoms all the way round, bigger in front.
	_canvas(48, 32, Vector2(24, 10))
	var lei := ["#ffd23f", "#ff7eb6", "#ffffff", "#b48cff", "#ff9d5c"]
	_part(func(x: float, y: float) -> Variant:
		var r := Vector2(x / 16.0, (y + 6.0) / 17.0).length()
		return Color("#4fb85a") if y > -4.0 and absf(r - 1.0) < 0.07 else null)
	for k: int in [0, 4, 1, 3, 2]:
		var a := lerpf(-1.1, 1.1, k / 4.0)
		var c := Vector2(sin(a) * 16.0, -6.0 + cos(a) * 17.0)
		_part(func(x: float, y: float) -> Variant:
			return _petals(Vector2(x, y) - c, lerpf(4.8, 6.0, cos(a)), Color(lei[k % 5])))
	_save("worn_lei", false)

	# A big blue bow tie with white dots.
	_canvas(38, 24, Vector2(19, 8))
	for side: float in [-1.0, 1.0]:
		_part(func(x: float, y: float) -> Variant:
			var px := x * side
			var yy := y - 4.5
			if px < 1.0 or px > 14.0 or absf(yy) > 2.2 + px * 0.42 - maxf(0.0, px - 11.5) * 0.9:
				return null
			if int(floor(px)) % 4 == 2 and int(floor(yy + 20.0 + floor(px / 4.0) * 2.0)) % 4 == 0:
				return Color.WHITE
			return Color("#2d6fd0") if absf(yy) < 0.7 and px < 8.0 or yy > px * 0.34 else Color("#4f9cff"))
	_part(func(x: float, y: float) -> Variant:
		if absf(x) > 2.6 or absf(y - 4.5) > 3.0:
			return null
		return Color("#8fc4ff") if x < -0.6 and y < 5.0 else Color("#3f86e6"))
	_save("worn_bowtie", false)

	# --- feet: one, from the front (the other is its mirror image)
	# A bunny slipper with floppy ears.
	_canvas(24, 28, Vector2(12, 24))
	for e: Array in [[-3.4, -0.18], [3.4, 0.22]]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x - e[0], y + 11.5).rotated(-e[1])
			var d := Vector2(p.x / 2.3, p.y / 6.0).length()
			return null if d > 1.0 else (Color("#ff9cc2") if d < 0.5 else white))
	_part(func(x: float, y: float) -> Variant:
		var p := Vector2(x / 7.2, (y + 4.6) / 5.0)
		if p.length() > 1.0 or y > 0.0:
			return null
		if absf(absf(x) - 2.9) < 1.0 and absf(y + 5.4) < 1.1:
			return Color("#3b2238")
		if absf(x) < 1.1 and absf(y + 3.4) < 0.9:
			return Color("#ff6fa5")
		if absf(absf(x) - 4.7) < 1.0 and absf(y + 3.2) < 0.7:
			return Color("#ffc2da")
		return Color("#ddd6ea") if p.y > 0.55 else white)
	_save("worn_slipper", false)

	# A roller skate: white boot, pink laces and stripe, two yellow wheels.
	_canvas(20, 28, Vector2(10, 24))
	for w: float in [-3.6, 3.6]:
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x - w, y + 1.6)
			return null if p.length() > 2.5 else (Color("#fff6c4") if p.length() < 0.9 else Color("#ffc02e")))
	_part(func(x: float, y: float) -> Variant:
		var half := 4.8 if y < -10.0 else (5.4 if y < -8.0 else 6.2)
		if y < -18.0 or y > -3.5 or absf(x) > half:
			return null
		if y > -5.0:
			return Color("#ff5f9e")
		if y < -16.0:
			return Color("#ff8cbd")
		if absf(x) < 2.4 and int(floor(y + 40.0)) % 3 == 0:
			return Color("#ff5f9e")
		return Color("#d9d5ea") if x > half - 2.2 else white)
	_save("worn_skate", false)

	# A snow boot: ice blue with a fluffy top.
	_canvas(22, 28, Vector2(11, 24))
	_part(func(x: float, y: float) -> Variant:
		var half := 4.8 if y < -8.0 else (5.6 if y < -6.0 else 6.6)
		if y < -15.0 or y > 0.0 or absf(x) > half:
			return null
		if y > -2.2:
			return Color("#e9e4f2")
		if y > -12.0 and y < -4.0 and absf(absf(x) - absf(fposmod(y, 4.0) - 2.0) * 1.2) < 0.7:
			return Color.WHITE  # criss-cross laces
		return Color("#3f86c9") if x > half - 2.2 else Color("#62b3ee"))
	_part(func(x: float, y: float) -> Variant:
		if absf(x) > 6.2 + 0.7 * cos(y * 2.0) or y < -18.5 + 0.7 * cos(x * 1.6) or y > -13.0 + 0.7 * cos(x * 1.6):
			return null
		return Color("#d5d0e4") if y > -14.6 or x > 4.0 else white)
	_save("worn_snowboot", false)

	# --- behind her; (0, 0) is the middle of her back
	# Angel wings: three rows of feathers fanning out.
	_canvas(136, 84, Vector2(68, 48))
	for side: float in [-1.0, 1.0]:
		for layer: Array in [[1.0, 9, Color("#ffffff"), Color("#cfd6f2")], [0.74, 7, Color("#fffaf0"), Color("#d9d4ee")],
				[0.48, 5, Color("#ffffff"), Color("#e2dcf0")]]:
			var n: int = layer[1]
			for k in n:
				# Each feather is a long oval from her shoulder outwards; the top ones are longest.
				var u := float(k) / (n - 1)
				var ang := lerpf(0.75, -0.72, u)
				var long: float = lerpf(34.0, 62.0, pow(u, 0.7)) * float(layer[0])
				_part(func(x: float, y: float) -> Variant:
					var p := Vector2(x * side - 4.0, y).rotated(-ang)
					var q := Vector2((p.x - long * 0.5) / (long * 0.5), p.y / (4.6 + 1.6 * u))
					if q.length() > 1.0:
						return null
					return layer[3] if q.y > 0.45 else layer[2], Color("#8d8fc0"))
	_save("worn_angel", false)

	# Dragon wings: green skin stretched between bony fingers, with a hooked edge.
	_canvas(140, 92, Vector2(70, 54))
	for side: float in [-1.0, 1.0]:
		var tips := [-0.86, -0.42, 0.02, 0.46]
		_part(func(x: float, y: float) -> Variant:
			var p := Vector2(x * side - 5.0, y)
			var a := p.angle()
			if a < tips[0] or a > 0.82 or p.x < 0.0:
				return null
			var seg := clampi(int((a - tips[0]) / 0.44), 0, 3)
			var v := clampf((a - tips[0]) / 0.44 - seg, 0.0, 1.0)
			var from: float = [63.0, 60.0, 50.0, 38.0, 24.0][seg]
			var to: float = [63.0, 60.0, 50.0, 38.0, 24.0][seg + 1]
			var reach := lerpf(from, to, v) - 13.0 * sin(v * PI) * (0.8 if seg == 3 else 1.0)
			if p.length() > reach:
				return null
			return Color("#8be07a") if p.length() < reach * 0.55 and v > 0.25 else (Color("#45b567") if v < 0.62 else Color("#5fcb74")))
		for k in 4:
			var reach: float = [63.0, 60.0, 50.0, 38.0][k]
			_part(func(x: float, y: float) -> Variant:
				var p := Vector2(x * side - 5.0, y).rotated(-tips[k])
				if p.x < 0.0 or p.x > reach or absf(p.y) > lerpf(2.1, 0.7, p.x / reach):
					return null
				return Color("#fff0c4") if p.x > reach - 4.0 else (Color("#3f9a58") if p.y > 0.3 else Color("#2b8049")), Color("#1f4d36"))
	_save("worn_dragon", false)


## A little five-petalled flower with a yellow middle.
static func _petals(p: Vector2, r: float, c: Color) -> Variant:
	if p.length() < r * 0.3:
		return Color("#ff9d2e") if c.g > 0.75 and c.b < 0.5 else Color("#ffd23f")
	if p.length() > r * (0.86 + 0.14 * cos((p.angle() + PI / 2) * 5.0)):
		return null
	return _shade(c, 0.82) if p.length() < r * 0.52 or p.x + p.y > r * 0.75 else c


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
