extends SceneTree
## Brings the champion outfits' and the picnic's PixelLab art (assets_src/champ/*.png,
## assets_src/picnic/*.png) into the game:
##   Godot --headless --path ~/math-garden --script res://tools/import_champ.gd
## Some pieces are trimmed first (CROP: keep only that box; NO_RED: drop the red collar
## around the lucky bell, which the game draws as a ribbon). Writes assets/art/<id>.png
## and scripts/champ_info.gd with each one's content box.

const SRCS := ["res://assets_src/champ/", "res://assets_src/picnic/"]
const CROP := {
	"champ_3_hat": Rect2i(0, 0, 64, 40),  # the three scoops and cherry, not the cone
	"champ_9_bell": Rect2i(11, 13, 11, 17),  # just the bell
	"champ_5_shells": Rect2i(0, 14, 32, 17),  # the front of the pearls and the shell
}
const NO_RED := ["champ_9_bell"]
## The captain's sweatband comes out white: make it red, all but the soccer ball.
const RED_BAND := {"champ_11_band": Rect2i(24, 20, 17, 23)}


func _init() -> void:
	var info := {}
	var names: Array = []
	var dir_of := {}
	for src: String in SRCS:
		for f in DirAccess.get_files_at(src):
			if f.ends_with(".png"):
				names.append(f.get_basename())
				dir_of[f.get_basename()] = src
	names.sort()
	for id: String in names:
		var img := Image.load_from_file(ProjectSettings.globalize_path(dir_of[id] + id + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		if CROP.has(id):
			img = img.get_region(CROP[id])
		if id in NO_RED:
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.5 and c.s > 0.35 and (c.h < 0.05 or c.h > 0.92):
						img.set_pixel(x, y, Color(0, 0, 0, 0))
		if RED_BAND.has(id):
			# Its middle came out see-through: fill each row between its outline in red.
			for y in img.get_height():
				var x0 := -1
				var x1 := -1
				for x in img.get_width():
					if img.get_pixel(x, y).a > 0.5:
						x1 = x
						if x0 < 0:
							x0 = x
				for x in range(x0 + 1, x1):
					if x0 >= 0 and img.get_pixel(x, y).a < 0.5:
						img.set_pixel(x, y, Color(0.9, 0.2, 0.26) if y % 6 != 3 else Color(1, 1, 1))
			var ball: Rect2i = RED_BAND[id]
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.5 and c.s < 0.15 and c.v > 0.6 and not ball.has_point(Vector2i(x, y)):
						img.set_pixel(x, y, Color(0.88, 0.17, 0.24).lerp(Color(1.0, 0.45, 0.45), (c.v - 0.6) * 1.2))
		var r := img.get_used_rect()
		img.save_png(ProjectSettings.globalize_path("res://assets/art/%s.png" % id))
		info[id] = [r.position.x, r.position.y, r.size.x, r.size.y]
		print(id, " ", img.get_size(), " used ", r)
	var out := "class_name ChampInfo\n## Made by tools/import_champ.gd: content boxes of the champion outfits' art.\n\nconst INFO := {\n"
	for id: String in names:
		out += "\t\"%s\": {\"r\":%s},\n" % [id, JSON.stringify(info[id])]
	out += "}\n"
	var fa := FileAccess.open("res://scripts/champ_info.gd", FileAccess.WRITE)
	fa.store_string(out)
	fa.close()
	quit()
