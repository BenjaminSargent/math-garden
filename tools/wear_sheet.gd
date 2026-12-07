extends SceneTree
## Draws Biscuit in every outfit, big, to check how her things sit:
## Godot --path . --script res://tools/wear_sheet.gd  (writes build/wear/*.png)

const OUTFITS := [
	{"head": "hat_blue", "hair": "bow_pink"}, {"head": "crown", "back": "wings_pink"},
	{"neck": "scarf_pink", "face": "hearts_pink"}, {"neck": "scarf_mint", "feet": "boots_purple"},
	{"hair": "clip_daisy", "face": "glasses_blue", "back": "wings_blue"},
	{"hair": "clip_sunflower", "feet": "boots_pink", "head": "hat_yellow", "neck": "scarf_yellow"},
	{"hair": "clip_rose", "face": "hearts_red", "feet": "boots_red", "back": "wings_gold"},
	{"head": "hat_purple", "neck": "scarf_purple", "hair": "bow_purple", "face": "glasses_gold", "back": "wings_purple"},
]

class Sheet extends Control:
	var anim := "idle"
	var frame := 0
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.97, 0.88))
		for n in OUTFITS.size():
			var col := n % 4
			var row := n / 4
			var feet := Vector2(130 + col * 250, 360 + row * 370)
			var fps: float = Cat.ANIM_FPS.get(anim, 9.0)
			Cat.draw(self, feet, 2.0, (frame + 0.5) / fps, {"mood": anim, "wear": OUTFITS[n]})

var sheet := Sheet.new()
var jobs := []

func _initialize() -> void:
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
	img.save_png(ProjectSettings.globalize_path("res://build/wear/%s_%d.png" % [j[0], j[1]]))
	_next()
