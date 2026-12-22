class_name Art
## All the garden art: pixel-art sprites made with PixelLab (tools/import_art.gd brings
## them in), plus a few soft shapes for shadows and sparkles.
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


# ------------------------------------------------------------------ sprites

## Game units per sprite pixel at s = 1, so each thing keeps the size the game was built
## around (a flower about 90 tall, a tree about 140).
## Lawn bits are drawn at about Biscuit's pixel size.
const LAWN_K := {"tuft": 2.0, "clover": 1.14, "daisy_patch": 1.29, "pebbles": 2.08}
const UNITS := {
	"daisy": 1.45, "tulip": 1.4, "sunflower": 1.45, "rose": 1.4, "bell": 1.4, "star": 1.4,
	"heart": 1.4, "rainbow": 1.45, "sprout": 1.6,
	"bee": 0.88, "carrot": 1.04, "carrot_stub": 1.44, "bunny": 1.19, "butterfly": 0.99,
	"mushroom": 1.27, "stone": 1.2, "ladybug": 1.0, "snail": 1.05, "pond": 1.75,
	"bush": 1.1, "fence": 1.3, "tree": 1.43, "seed": 1.62,
}

static var _tex := {}


## A sprite's content box and layers (Biscuit's colour-in things live in WearInfo).
static func info(id: String) -> Dictionary:
	if SpriteInfo.INFO.has(id):
		return SpriteInfo.INFO[id]
	return WearInfo.INFO[id] if WearInfo.INFO.has(id) else ChampInfo.INFO[id]


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/art/%s.png" % name)
	return _tex[name]


## The point of sprite `id`'s picture at `anchor` (0..1 across its content box): (0.5, 1)
## is the bottom middle, (0.5, 0.5) the centre.
static func pivot(id: String, anchor := Vector2(0.5, 1.0)) -> Vector2:
	var r: Array = info(id).r
	return Vector2(r[0], r[1]) + Vector2(r[2], r[3]) * anchor


## Draws sprite `id` with its pixel `piv` at `at`, `k` units per pixel. Its white parts
## take `tint` and a flower's centre takes `center`. `src` draws just part of the picture.
static func sprite(ci: CanvasItem, id: String, at: Vector2, k: float, piv: Vector2,
		tint := Color.WHITE, center := Color.WHITE, rot := 0.0, squash := Vector2.ONE,
		src := Rect2(), alpha := 1.0) -> void:
	if k < 0.004:
		return
	var inf := info(id)
	var r := src
	if not r.has_area():
		r = Rect2(inf.r[0], inf.r[1], inf.r[2], inf.r[3])
	ci.draw_set_transform(at, rot, Vector2(k, k) * squash)
	var dst := Rect2(r.position - piv, r.size)
	ci.draw_texture_rect_region(tex(id), dst, r, Color(1, 1, 1, alpha))
	if inf.has("tint"):
		ci.draw_texture_rect_region(tex(id + "_tint"), dst, r, Color(tint, alpha))
	if inf.has("center"):
		ci.draw_texture_rect_region(tex(id + "_center"), dst, r, Color(center, alpha))
	ci.draw_set_transform(Vector2.ZERO)


## A sprite `size` units across its longer side, centred on `c`.
static func icon(ci: CanvasItem, id: String, c: Vector2, size: float, rot := 0.0, tint := Color.WHITE) -> void:
	var r: Array = info(id).r
	sprite(ci, id, c, size / maxf(r[2], r[3]), pivot(id, Vector2(0.5, 0.5)), tint, Color.WHITE, rot)


# ------------------------------------------------------------------ flowers

## Draws a flower standing on `base` (where the stem meets the ground).
## grow 0..1 animates it sprouting; sway is a small side-to-side angle. A short `stem`
## (coloring pictures pack flowers tight) shows just the flower's head.
static func flower(ci: CanvasItem, kind: String, base: Vector2, s: float, petal: Color,
		center: Color, grow := 1.0, sway := 0.0, stem := 1.0) -> void:
	if grow <= 0.0 or s < 0.03:
		return
	var g := clampf(grow, 0.0, 1.0)
	ellipse(ci, base + Vector2(0, 2 * s), 16 * s, 5 * s, Color(0, 0, 0, 0.12))
	if g < 0.3:  # a little sprout pushes up first
		sprite(ci, "sprout", base + Vector2(0, 2 * s), s * UNITS.sprout * _pop(g / 0.3), pivot("sprout"))
		return
	var open := _pop((g - 0.3) / 0.7)
	if stem < 1.0:
		var top := base + Vector2(0, -62.0 * s * stem).rotated(sway)
		flower_head(ci, kind, top, s * open, petal, center, sway)
		return
	sprite(ci, kind, base, s * UNITS[kind] * open, pivot(kind), petal, center, sway)


## Just a flower's head, centred on `c`.
static func flower_head(ci: CanvasItem, kind: String, c: Vector2, s: float, petal: Color,
		center: Color, rot := 0.0) -> void:
	if s < 0.03:
		return
	var inf: Dictionary = SpriteInfo.INFO[kind]
	var h: Array = inf.head
	var src := Rect2(h[0], h[1], h[2], h[3])
	sprite(ci, kind, c, s * UNITS[kind], src.get_center(), petal, center, rot, Vector2.ONE, src)


# ------------------------------------------------------------------ critters & things

static func bee(ci: CanvasItem, c: Vector2, s: float, _body := Color("#ffd23f"), t := 0.0) -> void:
	if s < 0.03:
		return
	var buzz := Vector2(1.0, 1.0 + 0.04 * sin(t * 30.0))
	sprite(ci, "bee", c, s * UNITS.bee, pivot("bee", Vector2(0.5, 0.5)), Color.WHITE, Color.WHITE,
		sin(t * 3.0) * 0.08, buzz)


## eaten 0 = whole carrot, 1 = just a nibbled stub.
static func carrot(ci: CanvasItem, c: Vector2, s: float, eaten := 0.0) -> void:
	if s < 0.03:
		return
	if eaten >= 0.99:
		sprite(ci, "carrot_stub", c, s * UNITS.carrot_stub, pivot("carrot_stub", Vector2(0.5, 0.5)))
		return
	var r: Array = SpriteInfo.INFO.carrot.r
	var src := Rect2(r[0], r[1], r[2], r[3] * (1.0 - eaten * 0.55))
	sprite(ci, "carrot", c, s * UNITS.carrot, pivot("carrot", Vector2(0.5, 0.5)), Color.WHITE,
		Color.WHITE, 0.0, Vector2.ONE, src)


static func bunny(ci: CanvasItem, c: Vector2, s: float, col := Color("#f4efe9"), hop := 0.0) -> void:
	var p := c + Vector2(0, -absf(sin(hop * PI)) * 14 * s)
	ellipse(ci, c + Vector2(0, 2 * s), 20 * s, 5 * s, Color(0, 0, 0, 0.12))
	sprite(ci, "bunny", p, s * UNITS.bunny, pivot("bunny"), col)


static func butterfly(ci: CanvasItem, c: Vector2, s: float, col: Color, t := 0.0) -> void:
	var p := c + Vector2(0, -34 * s + sin(t * 2.0) * 6 * s)
	ellipse(ci, c, 8 * s, 3 * s, Color(0, 0, 0, 0.08))
	var flap := 0.45 + 0.55 * absf(sin(t * 6.0))
	sprite(ci, "butterfly", p, s * UNITS.butterfly, pivot("butterfly", Vector2(0.5, 0.5)), col,
		Color.WHITE, 0.0, Vector2(flap, 1.0))


static func mushroom(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ellipse(ci, c + Vector2(0, 1) * s, 18 * s, 5 * s, Color(0, 0, 0, 0.12))
	sprite(ci, "mushroom", c, s * UNITS.mushroom, pivot("mushroom"), col)


static func stone(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	sprite(ci, "stone", c + Vector2(0, 2) * s, s * UNITS.stone, pivot("stone"), col.lerp(Color("#d8d2c7"), 0.55))


static func ladybug(ci: CanvasItem, c: Vector2, s: float, col: Color, t := 0.0) -> void:
	ellipse(ci, c, 12 * s, 4 * s, Color(0, 0, 0, 0.1))
	sprite(ci, "ladybug", c + Vector2(sin(t * 0.8) * 4 * s, 0), s * UNITS.ladybug, pivot("ladybug"), col)


static func pond(ci: CanvasItem, c: Vector2, s: float, t := 0.0) -> void:
	sprite(ci, "pond", c + Vector2(0, 4) * s, s * UNITS.pond, pivot("pond"))
	var r := fmod(t * 0.6, 1.0)
	ci.draw_colored_polygon(ellipse_pts(c + Vector2(-14, -20) * s, 4 * s + r * 12 * s,
		1.5 * s + r * 4 * s), Color(1, 1, 1, 0.35 * (1.0 - r)))


static func bush(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ellipse(ci, c + Vector2(0, 1) * s, 30 * s, 7 * s, Color(0, 0, 0, 0.12))
	sprite(ci, "bush", c + Vector2(0, 2) * s, s * UNITS.bush, pivot("bush"), col)


static func fence(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ellipse(ci, c + Vector2(0, 1) * s, 40 * s, 5 * s, Color(0, 0, 0, 0.1))
	sprite(ci, "fence", c + Vector2(0, 2) * s, s * UNITS.fence, pivot("fence"), col.lerp(Color.WHITE, 0.3))


static func snail(ci: CanvasItem, c: Vector2, s: float, col: Color, t := 0.0) -> void:
	ellipse(ci, c + Vector2(0, 1) * s, 20 * s, 4 * s, Color(0, 0, 0, 0.1))
	sprite(ci, "snail", c + Vector2(sin(t * 0.5) * 3 * s, 2 * s), s * UNITS.snail, pivot("snail"), col)


static func tree(ci: CanvasItem, c: Vector2, s: float, col: Color, sway := 0.0) -> void:
	ellipse(ci, c + Vector2(0, 2) * s, 36 * s, 9 * s, Color(0, 0, 0, 0.14))
	sprite(ci, "tree", c + Vector2(0, 2) * s, s * UNITS.tree, pivot("tree"), col, Color.WHITE, sway * 0.35)


static func seed_icon(ci: CanvasItem, c: Vector2, s: float) -> void:
	sprite(ci, "seed", c, s * UNITS.seed, pivot("seed", Vector2(0.5, 0.5)), Color.WHITE, Color.WHITE, 0.35)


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


# ------------------------------------------------------------------ scenery

## Pixels of backdrop art per screen unit: the hills sit in a band about 100 tall.
const BACKDROP_K := 1.0

## Sky, the smiling sun, drifting clouds, rolling hills and the lawn. The hills' flat
## meadow starts at `horizon`.
## The scenery behind a screen (see Scenery): the scene she's picked.
static func backdrop(ci: CanvasItem, size: Vector2, t: float, horizon: float) -> void:
	Scenery.draw(ci, size, t, horizon)


## The original scene: soft sky bands, the sun, clouds and green hills.
static func backdrop_garden(ci: CanvasItem, size: Vector2, t: float, horizon: float) -> void:
	var bd: Dictionary = SpriteInfo.INFO.backdrop
	var k := BACKDROP_K
	var top: float = horizon + 6.0 - bd.ground * k
	# Sky in soft bands, like the hills art.
	var bands: Array = bd.sky
	ci.draw_rect(Rect2(0, 0, size.x, maxf(0.0, top) + 1), Color(bands[0][1]))
	for i in bands.size():
		var y0: float = top + bands[i][0] * k
		var y1: float = top + (bands[i + 1][0] if i + 1 < bands.size() else bd.ground) * k
		ci.draw_rect(Rect2(0, y0, size.x, y1 - y0 + 1), Color(bands[i][1]))
	# The sun and clouds sit behind the hills.
	sprite(ci, "sun", Vector2(size.x - 110, top + 58 + sin(t * 1.5) * 3), 1.6,
		pivot("sun", Vector2(0.5, 0.5)), Color.WHITE, Color.WHITE, sin(t * 0.6) * 0.06)
	for i in 3:
		var x := fmod(t * (8 + i * 3) + i * 420.0, size.x + 300) - 150
		sprite(ci, "cloud", Vector2(x, top + 30 + i * 22), 1.3 + i * 0.3, pivot("cloud", Vector2(0.5, 0.5)))
	# Hills: the art, then a mirrored copy, so the join never shows.
	var w: float = bd.w * k
	var hh: float = bd.h * k
	var x0 := 0.0
	var flip := false
	while x0 < size.x:
		if flip:
			ci.draw_set_transform(Vector2(x0 + w, top), 0.0, Vector2(-1, 1))
			ci.draw_texture_rect(tex("backdrop"), Rect2(0, 0, w, hh), false)
			ci.draw_set_transform(Vector2.ZERO)
		else:
			ci.draw_texture_rect(tex("backdrop"), Rect2(x0, top, w, hh), false)
		x0 += w
		flip = not flip
	lawn(ci, Rect2(0, top + hh, size.x, size.y - top - hh), t)


## The meadow: soft mowing stripes with tufts of grass, clover and little daisies.
static func lawn(ci: CanvasItem, r: Rect2, _t: float, tint := Color(0, 0, 0, 0)) -> void:
	var grass := Color(SpriteInfo.INFO.backdrop.grass) if tint.a == 0.0 else tint
	ci.draw_rect(r, grass)
	var stripe := 64.0
	var n := int(r.size.y / stripe) + 1
	for i in n:
		if i % 2 == 1:
			ci.draw_rect(Rect2(r.position.x, r.position.y + i * stripe, r.size.x, stripe),
				Color(1, 1, 0.85, 0.06))
	var deco := ["tuft", "tuft", "clover", "tuft", "daisy_patch", "pebbles", "tuft", "clover"]
	var k := 0
	var y := r.position.y + 30.0
	while y < r.end.y + 20:
		var x := r.position.x + fmod(k * 61.0, 120.0)
		while x < r.end.x + 20:
			var h := fmod(x * 12.9898 + y * 78.233, 1.0)
			if h < 0.7:
				var id: String = deco[int(h * 97.0) % deco.size()]
				sprite(ci, id, Vector2(x + h * 50.0, y + fmod(h * 37.0, 20.0)), (0.55 + h * 0.2) * LAWN_K[id], pivot(id),
					Color.WHITE, Color.WHITE, 0.0, Vector2.ONE, Rect2(), 0.9)
			x += 150.0
		y += 70.0
		k += 1
