class_name Cat
## Biscuit, the garden cat girl (designed by Penny) who gardens with her and cheers her on.
## Pixel art from PixelLab; her things to wear are drawn on top. draw() puts her feet at `feet`;
## s = 1.0 is about 150 px tall. As she solves problems Biscuit levels up and earns
## things to wear and garden tools (the tools really work in the garden).


## Problems solved to reach each level (level 1 is the start). After level 11 a new
## thing comes every 30 problems.
const LEVEL_AT := [0, 12, 30, 54, 84, 120, 162, 210, 264, 324, 390,
	420, 450, 480, 510, 540, 570, 600, 630, 660, 690, 720, 750, 780, 810, 840, 870, 900,
	930, 960, 990, 1020, 1050, 1080, 1110, 1140, 1170, 1200]
## One reward per level from level 2. kind "wear" goes in a slot; kind "tool" is for the garden.
## A thing to wear can be a colour version: "base" is the shape (where it sits on her),
## "art" its picture and "tint" the colour its colour-in part takes.
const REWARDS := [
	{"id": "hat", "name": "Sun Hat", "kind": "wear", "slot": "head",
		"says": "Hooray, a sun hat! Now I won't get too hot."},
	{"id": "seedbag", "name": "Seed Bag", "kind": "tool",
		"says": "With my seed bag, you can plant a whole bunch of flowers with one tap!"},
	{"id": "scarf", "name": "Polka Dot Scarf", "kind": "wear", "slot": "neck",
		"says": "Ooh, a polka dot scarf! How fancy!"},
	{"id": "plan", "name": "Garden Plan", "kind": "tool",
		"says": "My garden plan shows you where to plant next!"},
	{"id": "glasses", "name": "Star Sunglasses", "kind": "wear", "slot": "face",
		"says": "Star sunglasses! I feel like a superstar!"},
	{"id": "wheelbarrow", "name": "Wheelbarrow", "kind": "tool",
		"says": "My wheelbarrow can carry giant flowers!"},
	{"id": "crown", "name": "Flower Crown", "kind": "wear", "slot": "head",
		"says": "A flower crown! I feel like the queen of the garden!"},
	{"id": "brush", "name": "Flower Brush", "kind": "tool",
		"says": "With my flower brush, you can paint flowers with your finger!"},
	{"id": "boots", "name": "Rain Boots", "kind": "wear", "slot": "feet",
		"says": "Rain boots! Now I can splash in puddles!"},
	{"id": "medal", "name": "Gold Medal", "kind": "wear", "slot": "neck",
		"says": "A gold medal! You're a master gardener!"},
	# Level 12 on.
	{"id": "bow_pink", "name": "Pink Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#ff7eb6", "says": "A pink bow for my hair! Do I look cute?"},
	{"id": "wings_blue", "name": "Blue Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#7cc8ff", "says": "Butterfly wings! Flutter, flutter!"},
	{"id": "scarf_pink", "name": "Pink Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#ffa6cf", "says": "A pink scarf! Pink is my favorite color!"},
	{"id": "hearts_pink", "name": "Heart Sunglasses", "kind": "wear", "slot": "face", "base": "hearts",
		"art": "hearts", "tint": "#ff6fae", "says": "Heart sunglasses! I love them so much!"},
	{"id": "boots_purple", "name": "Purple Boots", "kind": "wear", "slot": "feet", "base": "boots",
		"art": "boots_dye", "tint": "#b48cff", "says": "Purple rain boots! Splish, splash!"},
	{"id": "clip_daisy", "name": "Daisy Clip", "kind": "wear", "slot": "hair", "base": "clip",
		"art": "daisy", "tint": "#ffffff", "center": "#ffd23f", "says": "A daisy for my hair! It smells nice."},
	{"id": "hat_blue", "name": "Blue Ribbon Hat", "kind": "wear", "slot": "head", "base": "hat",
		"art": "hat_dye", "tint": "#6cb8ff", "says": "A sun hat with a blue ribbon, like the sky!"},
	{"id": "wings_pink", "name": "Pink Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#ff9fd0", "says": "Pink wings! I'm a garden fairy!"},
	{"id": "bow_purple", "name": "Purple Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#b48cff", "says": "A purple bow! So pretty!"},
	{"id": "scarf_yellow", "name": "Sunny Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#ffe066", "says": "A sunny yellow scarf, bright like a sunflower!"},
	{"id": "glasses_blue", "name": "Blue Star Glasses", "kind": "wear", "slot": "face", "base": "glasses",
		"art": "glasses_dye", "tint": "#5aa8ff", "says": "Blue star sunglasses! Too cool!"},
	{"id": "boots_pink", "name": "Pink Boots", "kind": "wear", "slot": "feet", "base": "boots",
		"art": "boots_dye", "tint": "#ff8cc6", "says": "Pink rain boots! They match my hair!"},
	{"id": "clip_sunflower", "name": "Sunflower Clip", "kind": "wear", "slot": "hair", "base": "clip",
		"art": "sunflower", "tint": "#ffc93c", "center": "#8a5a2b", "says": "A little sunflower for my hair!"},
	{"id": "hat_purple", "name": "Purple Ribbon Hat", "kind": "wear", "slot": "head", "base": "hat",
		"art": "hat_dye", "tint": "#a77bff", "says": "A sun hat with a purple ribbon! Fancy!"},
	{"id": "wings_purple", "name": "Purple Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#c09bff", "says": "Purple wings! Watch me flutter!"},
	{"id": "bow_blue", "name": "Blue Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#6cb8ff", "says": "A blue bow! How lovely!"},
	{"id": "scarf_mint", "name": "Mint Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#8ee6bd", "says": "A minty green scarf! So cozy!"},
	{"id": "hearts_red", "name": "Red Heart Glasses", "kind": "wear", "slot": "face", "base": "hearts",
		"art": "hearts", "tint": "#ff5b6b", "says": "Red heart glasses! I love you this much!"},
	{"id": "boots_mint", "name": "Mint Boots", "kind": "wear", "slot": "feet", "base": "boots",
		"art": "boots_dye", "tint": "#6fdba8", "says": "Green rain boots, like a little frog! Ribbit!"},
	{"id": "clip_rose", "name": "Rose Clip", "kind": "wear", "slot": "hair", "base": "clip",
		"art": "rose", "tint": "#ff5b6b", "says": "A red rose for my hair! How elegant!"},
	{"id": "hat_yellow", "name": "Yellow Ribbon Hat", "kind": "wear", "slot": "head", "base": "hat",
		"art": "hat_dye", "tint": "#ffd84d", "says": "A sun hat with a sunny yellow ribbon!"},
	{"id": "wings_gold", "name": "Golden Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#ffd04d", "says": "Golden wings! They sparkle in the sun!"},
	{"id": "bow_yellow", "name": "Yellow Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#ffd84d", "says": "A yellow bow, like a little sunshine!"},
	{"id": "scarf_purple", "name": "Purple Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#c9a6ff", "says": "A purple scarf! So snuggly!"},
	{"id": "glasses_gold", "name": "Gold Star Glasses", "kind": "wear", "slot": "face", "base": "glasses",
		"art": "glasses_dye", "tint": "#ffc93c", "says": "Gold star sunglasses! I'm a movie star!"},
	{"id": "boots_red", "name": "Red Boots", "kind": "wear", "slot": "feet", "base": "boots",
		"art": "boots_dye", "tint": "#ff5b5b", "says": "Red rain boots, to match my dress!"},
	{"id": "bow_red", "name": "Red Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#ff4d5e", "says": "A red bow! My favorite outfit ever!"},
]
## The wardrobe's tabs: which slot each shows (tools are the things that aren't worn).
const TABS := [
	{"slot": "head", "name": "Hats", "icon": "hat"},
	{"slot": "hair", "name": "Bows", "icon": "bow_pink"},
	{"slot": "face", "name": "Glasses", "icon": "glasses"},
	{"slot": "neck", "name": "Scarves", "icon": "scarf"},
	{"slot": "feet", "name": "Boots", "icon": "boots"},
	{"slot": "back", "name": "Wings", "icon": "wings_blue"},
	{"slot": "tool", "name": "Tools", "icon": "seedbag"},
]


static func level_for(solved: int) -> int:
	var lv := 0
	for at in LEVEL_AT:
		if solved >= at:
			lv += 1
	return lv


## Problems needed for the next level, or -1 at the top level.
static func next_level_at(level: int) -> int:
	return LEVEL_AT[level] if level < LEVEL_AT.size() else -1


static func reward(id: String) -> Dictionary:
	for r in REWARDS:
		if r.id == id:
			return r
	return {}


## The level that unlocks a reward.
static func reward_level(id: String) -> int:
	for i in REWARDS.size():
		if REWARDS[i].id == id:
			return i + 2
	return 99


# ------------------------------------------------------------------ drawing

## Biscuit is pixel art made with PixelLab from Penny's design (tools/import_biscuit.gd
## brings the frames in). Each frame is SPRITE_SIZE square with her feet at SPRITE_FEET.
const SPRITE_SIZE := 152
const SPRITE_FEET := Vector2(75.5, 129)
## Game units per sprite pixel: makes her the same size as the drawn Biscuit was, so
## her hat, glasses and tools still line up (eyes 98 units above her feet).
const UNITS_PER_PIXEL := 1.46
const ANIM_FPS := {"idle": 7.0, "talk": 10.0, "wave": 10.0, "cheer": 11.0, "happy": 10.0,
	"encourage": 9.0, "think": 6.0}
## The top of her ears in every frame (from anchors.json), so things she wears bob with her.
const FRAME_TOP := {
	"cheer": [22, 26, 25, 20, 19, 19, 22, 20, 22],
	"encourage": [22, 21, 23, 26, 29, 29, 29, 29, 27],
	"happy": [22, 20, 21, 24, 26, 25, 23, 24, 26],
	"idle": [22, 22, 24, 25, 27, 27, 26, 25, 23],
	"talk": [22, 22, 21, 23, 26, 26, 25, 24, 23],
	"think": [22, 23, 25, 23, 21, 21, 21, 22, 24],
	"wave": [22, 24, 24, 22, 20, 20, 21, 21, 21],
}
## The top of her white collar in every frame (tools/biscuit_layers.gd measures it; where
## her hands cover it, it is her head's height plus 50).
const NECK := {
	"cheer": [72, 75, 74, 70, 67, 67, 71, 71, 72],
	"encourage": [72, 71, 73, 77, 78, 78, 78, 78, 77],
	"happy": [72, 71, 71, 74, 76, 75, 73, 73, 76],
	"idle": [72, 72, 73, 75, 76, 76, 75, 74, 73],
	"talk": [72, 71, 71, 73, 75, 75, 75, 73, 73],
	"think": [72, 73, 74, 72, 71, 71, 71, 72, 73],
	"wave": [72, 74, 74, 72, 70, 70, 71, 71, 71],
}
## Where her feet are, for the clips where she jumps.
const FRAME_BOTTOM := {
	"cheer": [129, 129, 129, 127, 121, 117, 122, 128, 129],
}

static var _tex := {}

## o: mood (idle, happy, cheer, wave, encourage, think), talk (bool), wear {slot: id},
## tool (what she holds: trowel, seedbag, brush, can, plan, ""). Each mood has its own
## animation; while the voice talks she plays her talking one.
static func draw(ci: CanvasItem, feet: Vector2, s: float, t: float, o := {}) -> void:
	if s < 0.05:
		return
	var mood: String = o.get("mood", "idle")
	var talk: bool = o.get("talk", false)
	var wear: Dictionary = o.get("wear", {})
	var held: String = o.get("tool", "")
	var anim := mood if FRAME_TOP.has(mood) else "idle"
	if anim == "idle" and talk:
		anim = "talk"
	var frames := _frames(anim)
	var i := int(t * ANIM_FPS.get(anim, 9.0)) % frames.size()
	var px := UNITS_PER_PIXEL * s

	# Shadow on the ground, then Penny's Biscuit herself.
	Art.ellipse(ci, feet + Vector2(4, 2) * s, 30 * s, 7 * s, Color(0, 0, 0, 0.14))
	var wings := _look(wear.get("back", ""))
	if not wings.is_empty():
		# Behind her back, fluttering.
		var wdy: float = NECK[anim][i] - NECK["idle"][0]
		var flap := 1.0 - 0.1 * absf(sin(t * 3.5))
		Art.sprite(ci, wings.art, feet + (Vector2(75.5, 76 + wdy) - SPRITE_FEET) * px, px,
			Art.pivot(wings.art, Vector2(0.5, 0.5)), wings.tint, Color.WHITE, 0.0, Vector2(flap, 1.0))
	ci.draw_texture_rect(frames[i], Rect2(feet - SPRITE_FEET * px, Vector2(SPRITE_SIZE, SPRITE_SIZE) * px), false)

	# Her things, fitted to her: the frames say where her head and collar are, and parts
	# of her are drawn back over each thing so she wears it (ears poke through her hat,
	# her chin and hands stay in front of a scarf, her hair hides the arms of her glasses).
	var origin := feet - SPRITE_FEET * px
	var tex: Texture2D = frames[i]
	var dy: float = FRAME_TOP[anim][i] - FRAME_TOP["idle"][0]
	var head_dy: float = dy * UNITS_PER_PIXEL
	var feet_dy: float = 0.0
	if FRAME_BOTTOM.has(anim):
		feet_dy = (FRAME_BOTTOM[anim][i] - SPRITE_FEET.y) * UNITS_PER_PIXEL
	var spot := func(x: float, y: float) -> Vector2: return origin + Vector2(x, y) * px

	var look := func(slot: String) -> Dictionary: return _look(wear.get(slot, ""))

	var neck: Dictionary = look.call("neck")
	if not neck.is_empty():
		var collar: Vector2 = spot.call(75.5, NECK[anim][i])
		match neck.base:
			"scarf": Art.sprite(ci, neck.art, collar + Vector2(0, -2) * s, 1.0 * s,
				Art.pivot(neck.art, Vector2(0.5, 0.12)), neck.tint, Color.WHITE, sin(t * 3.0) * 0.03)
			"medal": Art.sprite(ci, neck.art, collar + Vector2(0, -3) * s, 1.15 * s,
				Art.pivot(neck.art, Vector2(0.5, 0.0)))
		var skin: Texture2D = _skin_frames(anim)[i]
		ci.draw_texture_rect(skin, Rect2(origin, Vector2(SPRITE_SIZE, SPRITE_SIZE) * px), false)
	var boots: Dictionary = look.call("feet")
	if not boots.is_empty() and anim != "cheer":
		Art.sprite(ci, boots.art, feet + Vector2(0, 1 + feet_dy) * s, 1.28 * s, Art.pivot(boots.art), boots.tint)
	var face: Dictionary = look.call("face")
	if not face.is_empty():
		var k: float = 0.92 * s if face.base == "glasses" else px
		Art.sprite(ci, face.art, spot.call(75.5, 56 + dy), k, Art.pivot(face.art, Vector2(0.5, 0.5)), face.tint)
		# Her hair falls over the arms.
		_over(ci, tex, origin, px, Rect2(36, 48 + dy, 25, 18))
		_over(ci, tex, origin, px, Rect2(91, 48 + dy, 25, 18))
	var head: Dictionary = look.call("head")
	match head.get("base", ""):
		"hat":
			Art.sprite(ci, head.art, spot.call(75.5, 36 + dy), 1.05 * s, Art.pivot(head.art, Vector2(0.5, 0.86)),
				head.tint, Color.WHITE, sin(t * 2.0) * 0.02, Vector2(1.0, 0.9))
			# Her ears come up through the hat.
			for side in [1.0, -1.0]:
				_over_poly(ci, tex, origin, px, EAR, side, dy)
		"crown":
			# The back of the ring goes behind her head; its sides and front show.
			Art.sprite(ci, head.art, spot.call(75.5, 37 + dy), 1.62 * s, Art.pivot(head.art, Vector2(0.5, 0.5)),
				Color.WHITE, Color.WHITE, 0.0, Vector2(1.0, 0.5))
			_over(ci, tex, origin, px, Rect2(0, 0, SPRITE_SIZE, 37 + dy))
	# A bow or flower clip on the side of her head.
	var hair: Dictionary = look.call("hair")
	if not hair.is_empty():
		_hair_thing(ci, hair, spot.call(95, 44 + dy), px, 0.3)
	# A tool in her hand while her arms are down.
	if held != "" and anim in ["idle", "talk"]:
		draw_tool(ci, held, feet + Vector2(42, -50 + head_dy * 0.5) * s, s, t)


## How a thing to wear looks: {base, art, tint, center}, or {} for nothing.
static func _look(id: String) -> Dictionary:
	if id == "":
		return {}
	var r := reward(id)
	if r.is_empty() or r.kind != "wear":
		return {}
	return {"base": r.get("base", id), "art": r.get("art", id),
		"tint": Color(r.get("tint", "#ffffff")), "center": Color(r.get("center", "#ffffff"))}


## A bow or a flower clip centred on c (k = units per pixel of a bow).
static func _hair_thing(ci: CanvasItem, w: Dictionary, c: Vector2, k: float, rot: float) -> void:
	if w.base == "bow":
		Art.sprite(ci, "bow", c, k, Art.pivot("bow", Vector2(0.5, 0.5)), w.tint, Color.WHITE, rot)
		return
	# A flower clip is just the flower's head.
	var hd: Array = Art.info(w.art).head
	var src := Rect2(hd[0], hd[1], hd[2], hd[3])
	Art.sprite(ci, w.art, c, k * 15.0 / maxf(hd[2], hd[3]), src.get_center(), w.tint, w.center, rot,
		Vector2.ONE, src)


## Her left ear above a hat brim, in sprite pixels (mirrored for the right one).
const EAR := [Vector2(50, 19), Vector2(58, 19), Vector2(71, 30), Vector2(67, 34), Vector2(50, 36)]


## Draws polygon `poly` of her frame (mirrored across her middle when side < 0) back on top.
static func _over_poly(ci: CanvasItem, tex: Texture2D, origin: Vector2, px: float, poly: Array,
		side: float, dy: float) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p: Vector2 in poly:
		var q := Vector2(p.x if side > 0 else 2 * SPRITE_FEET.x - p.x, p.y + dy)
		pts.append(origin + q * px)
		uvs.append(q / SPRITE_SIZE)
	ci.draw_colored_polygon(pts, Color.WHITE, uvs, tex)


## Draws part `r` (in sprite pixels) of her frame back on top of something she wears.
static func _over(ci: CanvasItem, tex: Texture2D, origin: Vector2, px: float, r: Rect2) -> void:
	ci.draw_texture_rect_region(tex, Rect2(origin + r.position * px, r.size * px), r)


## Just her skin and its outline in each frame (tools/biscuit_layers.gd makes them).
static func _skin_frames(anim: String) -> Array:
	var key := "skin_" + anim
	if not _tex.has(key):
		var list := []
		for n in FRAME_TOP[anim].size():
			list.append(load("res://assets/biscuit/skin_%s_%d.png" % [anim, n]))
		_tex[key] = list
	return _tex[key]


static func _frames(anim: String) -> Array:
	if not _tex.has(anim):
		var list := []
		for n in FRAME_TOP[anim].size():
			list.append(load("res://assets/biscuit/%s_%d.png" % [anim, n]))
		_tex[anim] = list
	return _tex[anim]


# ------------------------------------------------------------------ tools

## Draws a tool held at `grip` (where her hand is).
static func draw_tool(ci: CanvasItem, id: String, grip: Vector2, s: float, t: float) -> void:
	Art.icon(ci, id, grip + Vector2(4, 12) * s, 40 * s, sin(t * 2.0) * 0.05)


static func wheelbarrow(ci: CanvasItem, base: Vector2, s: float, _t: float) -> void:
	Art.ellipse(ci, base + Vector2(0, 2) * s, 40 * s, 7 * s, Color(0, 0, 0, 0.12))
	Art.sprite(ci, "wheelbarrow", base + Vector2(0, 2) * s, 1.7 * s, Art.pivot("wheelbarrow"))


## A reward drawn on its own, centered at c (for the wardrobe and level-up card).
static func reward_icon(ci: CanvasItem, id: String, c: Vector2, s: float, t: float) -> void:
	if s < 0.05:
		return
	var w := _look(id)
	var base: String = w.get("base", id)
	var wob := sin(t * 2.0) * 0.04
	match base:
		"bow", "clip":
			_hair_thing(ci, w, c, 3.6 * s, wob)
		"wings":
			Art.icon(ci, w.art, c, 96.0 * s, wob, w.tint)
		_:
			var art: String = w.get("art", id)
			var size: float = 84.0 if base in ["hat", "wheelbarrow", "crown"] else 66.0
			Art.icon(ci, art, c, size * s, wob, w.get("tint", Color.WHITE))
