class_name Scenery
## The scenery behind every screen: a sky, puffy clouds, then picture layers (far
## mountains, hills, trees, a near strip of flowers) that drift slowly at different
## speeds so the far ones feel far away, then the lawn, tinted to suit. Some scenes have
## weather (petals, leaves, snow, sparkles) drifting across the whole screen.
## The first scene, "garden", is the original hills. The others come from Biscuit's
## Road Trip: assets/scenes/<id>/scene.json, with the same fields as there:
##   sky [top, bottom], weather, layers (clouds / ground / picture layers with speed,
##   bottom and height in road-game pixels), props (critters she can tap: file, action,
##   burst, say, scale).
## A new scene unlocks each time she finishes a picture (it switches to it then), and
## she can pick any scene she's unlocked from the garden's scenery button.

const ORDER := ["garden", "flower_meadow", "farm_fields", "rainbow_hills", "autumn_forest",
	"camping_lake", "snowy_woods", "candy_land", "jungle", "starry_night"]
## Names, and the lawn's colour in each (the garden keeps its own).
const INFO := {
	"garden": {"name": "Sunny Garden"},
	"flower_meadow": {"name": "Flower Meadow", "lawn": "#7cc95a"},
	"farm_fields": {"name": "Farm Fields", "lawn": "#86c85a"},
	"rainbow_hills": {"name": "Rainbow Hills", "lawn": "#8fd77a"},
	"autumn_forest": {"name": "Autumn Forest", "lawn": "#a3b955"},
	"camping_lake": {"name": "Camping Lake", "lawn": "#6fbf66"},
	"snowy_woods": {"name": "Snowy Woods", "lawn": "#e3eef4"},
	"candy_land": {"name": "Candy Land", "lawn": "#bfeec0"},
	"jungle": {"name": "Jungle", "lawn": "#55a648"},
	"starry_night": {"name": "Starry Night", "lawn": "#3c6b48"},
}
## The garden borrows the meadow's critters.
const PROPS_FROM := {"garden": "flower_meadow"}
## Layers were drawn for the road game, where they stand about this tall.
const ROAD_TALL := 330.0

static var _scenes := {}
static var _tex := {}


static func current() -> String:
	var id: String = _data().get("theme", "garden")
	return id if INFO.has(id) else "garden"


## The save (looked up at run time, so tools that list lines can load this script).
static func _data() -> Dictionary:
	return Engine.get_main_loop().root.get_node("Game").get("data")


static func scene_name(id: String) -> String:
	return INFO.get(id, INFO.garden).name


static func load_scene(id: String) -> Dictionary:
	if not _scenes.has(id):
		var d: Dictionary = {}
		var f := FileAccess.open("res://assets/scenes/%s/scene.json" % id, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				d = parsed
		_scenes[id] = d
	return _scenes[id]


## A scene's picture, or null. Picture layers come mirrored side by side so they tile.
static func texture(id: String, file: String, mirrored := false) -> Texture2D:
	var key := "%s/%s/%s" % [id, file, mirrored]
	if not _tex.has(key):
		var p := "res://assets/scenes/%s/%s" % [id, file]
		var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
		_tex[key] = _mirror(t) if (t and mirrored) else t
	return _tex[key]


static func _mirror(tex: Texture2D) -> Texture2D:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var flip := img.duplicate()
	flip.flip_x()
	var both := Image.create(img.get_width() * 2, img.get_height(), false, img.get_format())
	both.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	both.blit_rect(flip, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(img.get_width(), 0))
	return ImageTexture.create_from_image(both)


## The critters of a scene she can tap: [{tex, info}].
static func props(id: String) -> Array:
	var from: String = PROPS_FROM.get(id, id)
	var out: Array = []
	for p: Dictionary in load_scene(from).get("props", []):
		var t := texture(from, p.file)
		if t:
			out.append({"tex": t, "info": p})
	return out


static func weather(id: String) -> String:
	return "petals" if id == "garden" else String(load_scene(id).get("weather", ""))


## Draws scene `id` with the lawn starting at `horizon`.
static func draw(ci: CanvasItem, size: Vector2, t: float, horizon: float, id := "") -> void:
	if id == "":
		id = current()
	if id == "garden":
		Art.backdrop_garden(ci, size, t, horizon)
	else:
		_draw_layers(ci, size, t, horizon, id)
	draw_weather(ci, size, t, weather(id), id)


static func _draw_layers(ci: CanvasItem, size: Vector2, t: float, horizon: float, id: String) -> void:
	var sc := load_scene(id)
	var sky: Array = sc.get("sky", ["#9fd8f5", "#e4f6ff"])
	var top := Color(sky[0])
	var bottom := Color(sky[1])
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, horizon),
		Vector2(0, horizon)]), PackedColorArray([top, top, bottom, bottom]))
	# Short strips (the practice screen) shrink the layers so the hills still show.
	var k := clampf((horizon + 30.0) / ROAD_TALL, 0.25, 1.0)
	var lawn_col := Color(INFO[id].get("lawn", "#7cc95a"))
	for l: Dictionary in sc.get("layers", []):
		if l.has("clouds"):
			_draw_clouds(ci, size, t, horizon, Color(l.clouds), id)
		elif l.has("ground"):
			var gh: float = float(l.get("height", 120)) * k
			ci.draw_rect(Rect2(0, horizon - gh, size.x, gh + 2), Color(l.ground))
		else:
			var tex := texture(id, l.get("file", ""), true)
			if tex == null:
				continue
			var h: float = float(l.get("height", 120)) * k
			var tw := tex.get_width() * h / tex.get_height()
			# Nothing drives here: each layer drifts slowly, the near ones faster.
			var off := fposmod(t * (float(l.get("speed", 0.5)) * 10.0 + float(l.get("drift", 0.0))), tw)
			var y := horizon - float(l.get("bottom", 0)) * k - h
			var x := -off
			while x < size.x:
				ci.draw_texture_rect(tex, Rect2(x, y, tw + 1, h), false)
				x += tw
	Art.lawn(ci, Rect2(0, horizon + 2, size.x, size.y - horizon - 2), t, lawn_col)


## Puffy clouds made of circles: a soft shadow underneath, then the puffs.
static func _draw_clouds(ci: CanvasItem, size: Vector2, t: float, horizon: float, col: Color, id: String) -> void:
	var shade := col.darkened(0.08)
	var span := size.x + 400.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var w_k := clampf(horizon / 300.0, 0.55, 1.0)
	for i in 5:
		var cx0 := i * span / 5.0 + rng.randf_range(-60, 60)
		var y := rng.randf_range(0.12, 0.5) * horizon + 10
		var w := rng.randf_range(80, 130) * w_k
		var cx := fposmod(cx0 - t * 7.0, span) - 200.0
		var puffs := [Vector2(-0.38, 0.05), Vector2(-0.12, -0.18), Vector2(0.16, -0.12), Vector2(0.38, 0.06), Vector2(0.0, 0.08)]
		var radii := [0.24, 0.32, 0.28, 0.22, 0.3]
		for k in puffs.size():
			ci.draw_circle(Vector2(cx, y) + puffs[k] * w + Vector2(0, w * 0.06), radii[k] * w, shade)
		for k in puffs.size():
			ci.draw_circle(Vector2(cx, y) + puffs[k] * w, radii[k] * w, col)


const WEATHER_COLS := {"snow": ["ffffff", "f1f8ff"], "leaves": ["f08c00", "e8590c", "74b816", "fab005"],
	"petals": ["ffc9de", "fcc2d7", "ffffff"], "sparkles": ["fff3bf", "ffffff", "ffd8a8"],
	"bubbles": ["a5d8ff", "d0ebff"]}


## Weather: a few bits drifting across the whole screen. Worked out from the time alone,
## so every screen can draw it without keeping track of anything.
static func draw_weather(ci: CanvasItem, size: Vector2, t: float, kind: String, id: String) -> void:
	if kind == "" or not WEATHER_COLS.has(kind):
		return
	var up := kind in ["bubbles", "sparkles"]
	var n := 14 if kind == "petals" else 22
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + kind)
	var cols: Array = WEATHER_COLS[kind]
	for i in n:
		var x0 := rng.randf() * (size.x + 80)
		var y0 := rng.randf() * (size.y + 80)
		var v := rng.randf_range(22.0, 48.0)
		var drift := rng.randf_range(-14.0, 6.0)
		var ph := rng.randf() * TAU
		var col := Color(cols[i % cols.size()])
		var s := rng.randf_range(5.0, 9.0)
		var y := fposmod(y0 + (-v if up else v) * t, size.y + 80) - 40
		var x := fposmod(x0 + drift * t + sin(t * 0.9 + ph) * 18.0, size.x + 80) - 40
		var a := 0.85
		if up:
			col.a = a * clampf((y + 40) / 200.0, 0.0, 1.0)
		else:
			col.a = a
		ci.draw_set_transform(Vector2(x, y), t * 1.3 + ph)
		match kind:
			"snow":
				ci.draw_circle(Vector2.ZERO, s * 0.5, col)
			"leaves", "petals":
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-s, 0), Vector2(0, -s * 0.5),
					Vector2(s, 0), Vector2(0, s * 0.5)]), col)
			"sparkles":
				ci.draw_colored_polygon(Art.star_pts(Vector2.ZERO, s * 0.9, s * 0.35, 4, 0.0), col)
			"bubbles":
				ci.draw_arc(Vector2.ZERO, s * 0.8, 0, TAU, 20, col, 2.0, true)
		ci.draw_set_transform(Vector2.ZERO)


## Unlocks the next scene (after finishing a picture) and switches to it. Returns its id,
## or "" when they're all unlocked.
static func unlock_next() -> String:
	var have: Array = _data().themes
	for id in ORDER:
		if not have.has(id):
			have.append(id)
			_data().theme = id
			return id
	return ""
