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
