extends SceneTree
## Makes the extra layers Biscuit's things to wear need, from her frames:
## Godot --headless --path . --script res://tools/biscuit_layers.gd
##  - assets/biscuit/skin_<anim>_<n>.png: just her skin (face, hands, legs) and its outline,
##    drawn back over a scarf or medal so her chin and hands stay in front.
##  - prints NECK: the top of her white collar in each frame, where a scarf ties.

const ANIMS := ["cheer", "encourage", "happy", "idle", "talk", "think", "wave"]


func _init() -> void:
	var neck := {}
	for anim in ANIMS:
		var tops := []
		for n in 9:
			var path := "res://assets/biscuit/%s_%d.png" % [anim, n]
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			img.convert(Image.FORMAT_RGBA8)
			tops.append(_collar_top(img))
			_skin(img).save_png(ProjectSettings.globalize_path("res://assets/biscuit/skin_%s_%d.png" % [anim, n]))
		neck[anim] = tops
	print("NECK ", JSON.stringify(neck))
	quit()


static func is_skin(c: Color) -> bool:
	return c.a > 0.5 and c.h > 0.02 and c.h < 0.12 and c.s > 0.12 and c.s < 0.55 and c.v > 0.72


## Skin pixels plus the dark outline pixels touching them.
func _skin(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var keep := is_skin(c)
			if not keep and c.v < 0.5:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and is_skin(img.get_pixelv(q)):
						keep = true
						break
			if keep:
				out.set_pixel(x, y, c)
	return out


## The first row under her face with white collar pixels near the middle.
func _collar_top(img: Image) -> int:
	for y in range(61, 100):
		var run := 0
		for x in range(62, 90):
			var c := img.get_pixel(x, y)
			run = run + 1 if c.a > 0.5 and c.s < 0.2 and c.v > 0.82 else 0
			if run >= 3:
				return y
	return -1
