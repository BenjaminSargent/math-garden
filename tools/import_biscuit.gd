extends SceneTree
## Turns PixelLab's Biscuit frames into game assets:
##   Godot --headless --path ~/math-garden --script tools/import_biscuit.gd -- <unzipped character folder>
## Recolors her grey tail pink, saves assets/biscuit/<anim>_<n>.png, and writes
## assets/biscuit/anchors.json with where her head and feet are in every frame.

const ANIMS := ["idle", "talk", "wave", "cheer", "happy", "encourage", "think"]


func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	var anchors := {}
	for a in ANIMS:
		var list := []
		var n := 0
		while FileAccess.file_exists("%s/Idle/animations/%s/south/frame_%03d.png" % [src, a, n]):
			var img := Image.load_from_file("%s/Idle/animations/%s/south/frame_%03d.png" % [src, a, n])
			img.convert(Image.FORMAT_RGBA8)
			_pink_tail(img)
			img.save_png("res://assets/biscuit/%s_%d.png" % [a, n])
			list.append(_measure(img))
			n += 1
		anchors[a] = list
		print(a, ": ", n, " frames")
	var f := FileAccess.open("res://assets/biscuit/anchors.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"size": 152, "frames": anchors}))
	quit()


## The tail and ears came out grey-mauve; Penny's Biscuit has pink ones. Those muted
## colours sit at the lower right of her (only the tail) and up top (only the ears).
func _pink_tail(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if not ((y >= 76 and x >= 82) or y < 40):
				continue
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var mauve := c.h > 0.85 or (c.h < 0.02 and c.s < 0.3)
			if mauve and c.s < 0.58 and c.v > 0.3 and c.v < 0.84:
				var p := Color.from_hsv(0.935, clampf(0.25 + c.s * 0.75, 0.0, 0.7), clampf(0.2 + c.v * 1.05, 0.0, 1.0), c.a)
				img.set_pixel(x, y, p)


## [head centre x, top of ears, bottom of feet] in pixels.
func _measure(img: Image) -> Array:
	var top := -1
	var bottom := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				if top < 0:
					top = y
				bottom = y
	var sum := 0.0
	var cnt := 0
	for y in range(top, top + 36):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				sum += x
				cnt += 1
	return [snappedf(sum / maxf(cnt, 1), 0.1), top, bottom]
