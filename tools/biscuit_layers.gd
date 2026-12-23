extends SceneTree
## Makes the extra layers Biscuit's things to wear need, from her frames:
## Godot --headless --path . --script res://tools/biscuit_layers.gd
##  - assets/biscuit/skin_<anim>_<n>.png: her skin (face, hands, legs) and hair with their
##    outline, drawn back over a scarf or medal so her chin, hands and curls stay in front.
##    Her neck is left out: a scarf goes over that.
##  - prints FEET: where her shoes are in the cheer (she jumps), for her boots.
##  - prints NECK: the top of her white collar in each frame, where a scarf ties.

const ANIMS := ["cheer", "encourage", "happy", "idle", "talk", "think", "wave"]

const SIDES := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


func _init() -> void:
	var neck := {}
	for anim in ANIMS:
		var tops := []
		var feet := []
		for n in 9:
			var path := "res://assets/biscuit/%s_%d.png" % [anim, n]
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			img.convert(Image.FORMAT_RGBA8)
			tops.append(_collar_top(img))
			if anim in ["cheer", "idle", "encourage"]:
				feet.append(_feet(img))
			_skin(img).save_png(ProjectSettings.globalize_path("res://assets/biscuit/skin_%s_%d.png" % [anim, n]))
		neck[anim] = tops
		if not feet.is_empty():
			print("FEET ", anim, " ", JSON.stringify(feet))
	print("NECK ", JSON.stringify(neck))
	quit()


static func is_skin(c: Color) -> bool:
	return c.a > 0.5 and c.h > 0.02 and c.h < 0.12 and c.s > 0.12 and c.s < 0.55 and c.v > 0.72


static func is_hair(c: Color) -> bool:
	return c.a > 0.5 and c.h > 0.86 and c.h < 0.985 and c.s > 0.2 and c.s < 0.64 and c.v > 0.72


## The big patches of skin and hair (small ones are her neck and bits of her dress), plus
## the dark outline pixels touching them.
func _skin(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var keep := {}
	for test: Callable in [is_skin, is_hair]:
		var seen := {}
		for y in h:
			for x in w:
				var p := Vector2i(x, y)
				if seen.has(p) or not test.call(img.get_pixelv(p)):
					continue
				var patch := [p]
				seen[p] = true
				var k := 0
				while k < patch.size():
					for d in SIDES:
						var q: Vector2i = patch[k] + d
						if Rect2i(0, 0, w, h).has_point(q) and not seen.has(q) and test.call(img.get_pixelv(q)):
							seen[q] = true
							patch.append(q)
					k += 1
				if patch.size() >= 45:
					for q in patch:
						keep[q] = true
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for p: Vector2i in keep:
		out.set_pixelv(p, img.get_pixelv(p))
		for d in SIDES:
			var q: Vector2i = p + d
			if Rect2i(0, 0, w, h).has_point(q) and img.get_pixelv(q).a > 0.5 and img.get_pixelv(q).v < 0.5:
				out.set_pixelv(q, img.get_pixelv(q))
	return out


## The middle of each shoe's sole, [left x, left y, right x, right y].
func _feet(img: Image) -> Array:
	var out := []
	var low := img.get_used_rect().end.y
	for side in 2:
		var sum := 0.0
		var n := 0
		var bottom := 0
		for y in range(low - 14, low):
			for x in range(35 if side == 0 else 76, 76 if side == 0 else 112):
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and (c.h > 0.95 or c.h < 0.02) and c.s > 0.7 and c.v > 0.5:
					sum += x + 0.5
					n += 1
					bottom = maxi(bottom, y + 2)
		out += [snappedf(sum / maxi(1, n), 0.5), bottom]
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
