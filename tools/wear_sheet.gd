extends SceneTree
## Draws Biscuit in every outfit, big, to check how her things sit:
## Godot --path . --script res://tools/wear_sheet.gd  (writes build/wear/*.png)
## Add `-- champ` for the 11 champion outfits instead (build/wear/champ_*.png).

const OUTFITS := [
	{"head": "hat_blue", "hair": "bow_pink"}, {"head": "crown", "back": "wings_pink"},
	{"neck": "scarf_pink", "face": "hearts_pink"}, {"neck": "scarf", "feet": "boots_purple"},
	{"hair": "clip_daisy", "face": "glasses", "neck": "medal", "feet": "boots", "back": "wings_blue"},
	{"hair": "clip_sunflower", "feet": "boots_pink", "head": "hat_yellow", "neck": "scarf_yellow"},
	{"hair": "clip_rose", "face": "hearts_red", "feet": "boots_red", "back": "wings_gold"},
	{"head": "hat_purple", "neck": "scarf_purple", "hair": "bow_purple", "face": "glasses_gold", "back": "wings_purple"},
]

class Sheet extends Control:
	var anim := "idle"
	var frame := 0
	var outfits: Array = []
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.97, 0.88))
		var per_row := 4 if outfits.size() <= 8 else 6
		var k := 2.0 if per_row == 4 else 1.6
		for n in outfits.size():
			var col := n % per_row
			var row := n / per_row
			var feet := Vector2(130 + col * (1000.0 / per_row * 0.96), 330 + row * 360) if per_row == 4 \
				else Vector2(90 + col * 165, 310 + row * 360)
			var fps: float = Cat.ANIM_FPS.get(anim, 9.0)
			Cat.draw(self, feet, k, (frame + 0.5) / fps, {"mood": anim, "wear": outfits[n]})

var sheet := Sheet.new()
var jobs := []

var prefix := ""

func _initialize() -> void:
	sheet.outfits = OUTFITS
	if "champ" in OS.get_cmdline_user_args():
		prefix = "champ_"
		sheet.outfits = []
		for c in Cat.CHAMP:
			sheet.outfits.append({"outfit": Cat.champ_id(c.table)})
	root.size = Vector2i(1000, 760)
	sheet.size = Vector2(1000, 760)
	root.add_child(sheet)
	for a in ["idle", "talk", "wave", "cheer", "happy", "encourage", "think"]:
		for f in [0, 4]:
			jobs.append([a, f])
	_next()

func _next() -> void:
	if jobs.is_empty():
		quit()
		return
	var j: Array = jobs.pop_front()
	sheet.anim = j[0]
	sheet.frame = j[1]
	sheet.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://build/wear/%s%s_%d.png" % [prefix, j[0], j[1]]))
	_next()
