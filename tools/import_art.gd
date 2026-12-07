extends SceneTree
## Brings PixelLab art into the game:
##   Godot --headless --path ~/math-garden --script tools/import_art.gd -- <folder of PNGs>
## Every <id>.png becomes assets/art/<id>.png. Recolorable sprites (white petals or white
## parts, yellow flower centres) are split into layers: <id>.png keeps the rest,
## <id>_tint.png and <id>_center.png hold the parts the game colours in, as greyscale.
## Writes scripts/sprite_info.gd with each sprite's content box (and flower head box).

const FLOWERS := ["daisy", "tulip", "sunflower", "rose", "bell", "star", "heart", "rainbow"]
const DECOR := ["bunny", "butterfly", "mushroom", "stone", "ladybug", "snail", "bush", "fence", "tree"]


func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	var info := {}
	for file in DirAccess.get_files_at(src):
		if not file.ends_with(".png"):
			continue
		var id := file.get_basename()
		var img := Image.load_from_file(src.path_join(file))
		img.convert(Image.FORMAT_RGBA8)
		if id == "backdrop":
			info[id] = _backdrop(img)
			img.save_png("res://assets/art/backdrop.png")
			continue
		var r := img.get_used_rect()
		var entry := {"r": [r.position.x, r.position.y, r.size.x, r.size.y]}
		var petals := id in FLOWERS and id != "rainbow"
		var tint_any := petals or id in DECOR
		var tint := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		var center := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		var head := Rect2i()
		var n_tint := 0
		var n_center := 0
		var tmax := 0.01
		var cmax := 0.01
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a < 0.5:
					continue
				var is_head := false
				if tint_any and c.s < 0.2 and c.v > 0.4 and not (id == "mushroom" and y > r.position.y + r.size.y * 0.55):
					tint.set_pixel(x, y, Color(c.v, c.v, c.v, c.a))
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					tmax = maxf(tmax, c.v)
					n_tint += 1
					is_head = true
				elif id in FLOWERS and c.h > 0.07 and c.h < 0.19 and c.s > 0.35 and c.v > 0.35:
					center.set_pixel(x, y, Color(c.v, c.v, c.v, c.a))
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					cmax = maxf(cmax, c.v)
					n_center += 1
					is_head = true
				elif id == "rainbow" and not (c.h > 0.2 and c.h < 0.45) and c.s > 0.3 and c.v > 0.6:
					is_head = true
				if is_head and id in FLOWERS:
					head = Rect2i(x, y, 1, 1) if head.size == Vector2i.ZERO else head.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
		if n_tint > 0:
			_normalise(tint, tmax)
			tint.save_png("res://assets/art/%s_tint.png" % id)
			entry["tint"] = true
		if n_center > 0:
			_normalise(center, cmax)
			center.save_png("res://assets/art/%s_center.png" % id)
			entry["center"] = true
		if id in FLOWERS:
			entry["head"] = [head.position.x, head.position.y, head.size.x, head.size.y]
		img.save_png("res://assets/art/%s.png" % id)
		info[id] = entry
	var keys := info.keys()
	keys.sort()
	var out := "class_name SpriteInfo\n## Made by tools/import_art.gd: where each sprite's picture sits in its PNG.\n" \
		+ "## r = content box [x, y, w, h]; tint / center = it has colour-in layers; head = flower head box.\n\nconst INFO := {\n"
	for k in keys:
		out += "\t\"%s\": %s,\n" % [k, JSON.stringify(info[k])]
	out += "}\n"
	var f := FileAccess.open("res://scripts/sprite_info.gd", FileAccess.WRITE)
	f.store_string(out)
	print("imported ", keys.size(), " sprites")
	quit()


## Brightest part becomes white, so the colour the game multiplies in comes out true.
func _normalise(img: Image, vmax: float) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				var v := clampf(c.r / vmax, 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v, c.a))


## Finds the row where the hills end and the flat meadow starts, notes the sky's colour
## bands, then makes the sky see-through so the game can put the sun and clouds behind
## the hills.
func _backdrop(img: Image) -> Dictionary:
	var w := img.get_width()
	var ground := img.get_height() - 1
	for y in range(img.get_height() - 1, 0, -1):
		var base := img.get_pixel(w / 2, y)
		var flat := true
		for x in range(0, w, 3):
			var c := img.get_pixel(x, y)
			if absf(c.r - base.r) + absf(c.g - base.g) + absf(c.b - base.b) > 0.12:
				flat = false
				break
		if not flat:
			ground = y + 1
			break
	var bands := []
	var last := ""
	for y in ground:
		var c := img.get_pixel(4, y)
		if not _is_sky(c):
			break
		if c.to_html(false) != last:
			last = c.to_html(false)
			bands.append([y, last])
	var sky_cols := {}
	for b in bands:
		sky_cols[b[1]] = true
	for y in ground:
		for x in w:
			if sky_cols.has(img.get_pixel(x, y).to_html(false)):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return {"w": w, "h": img.get_height(), "ground": ground, "sky": bands,
		"grass": img.get_pixel(w / 2, img.get_height() - 2).to_html(false)}


func _is_sky(c: Color) -> bool:
	return c.a > 0.5 and c.h > 0.5 and c.h < 0.66 and c.b > c.g and c.s > 0.05
