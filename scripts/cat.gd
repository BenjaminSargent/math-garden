class_name Cat
## Biscuit, the garden cat girl (designed by Penny) who gardens with her and cheers her on.
## Pixel art from PixelLab; her things to wear are drawn on top. draw() puts her feet at `feet`;
## s = 1.0 is about 150 px tall. As she solves problems Biscuit levels up and earns
## things to wear and garden tools (the tools really work in the garden).


## Problems solved to reach each level (level 1 is the start).
const LEVEL_AT := [0, 12, 30, 54, 84, 120, 162, 210, 264, 324, 390]
## One reward per level from level 2. kind "wear" goes in a slot; kind "tool" is for the garden.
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
	ci.draw_texture_rect(frames[i], Rect2(feet - SPRITE_FEET * px, Vector2(SPRITE_SIZE, SPRITE_SIZE) * px), false)

	# Her things go on over the picture, following her head as it bobs.
	var head_dy: float = (FRAME_TOP[anim][i] - FRAME_TOP["idle"][0]) * UNITS_PER_PIXEL
	var feet_dy: float = 0.0
	if FRAME_BOTTOM.has(anim):
		feet_dy = (FRAME_BOTTOM[anim][i] - SPRITE_FEET.y) * UNITS_PER_PIXEL
	var at := func(x: float, y: float) -> Vector2: return feet + Vector2(x, y + head_dy) * s

	if wear.get("feet", "") == "boots" and anim != "cheer":
		Art.sprite(ci, "boots", feet + Vector2(0, 1 + feet_dy) * s, 0.68 * s, Art.pivot("boots"))
	match wear.get("neck", ""):
		"scarf": Art.sprite(ci, "scarf", feet + Vector2(0, -82 + head_dy * 0.7) * s, 1.05 * s,
			Art.pivot("scarf", Vector2(0.5, 0.2)), Color.WHITE, Color.WHITE, sin(t * 3.0) * 0.03)
		"medal": Art.sprite(ci, "medal", feet + Vector2(0, -84 + head_dy * 0.7) * s, 0.72 * s,
			Art.pivot("medal", Vector2(0.5, 0.0)))
	if wear.get("face", "") == "glasses":
		Art.sprite(ci, "glasses", at.call(0, -97), 0.95 * s, Art.pivot("glasses", Vector2(0.5, 0.5)))
	match wear.get("head", ""):
		"hat": Art.sprite(ci, "hat", at.call(0, -131), 1.8 * s, Art.pivot("hat", Vector2(0.5, 0.85)),
			Color.WHITE, Color.WHITE, sin(t * 2.0) * 0.02)
		"crown": Art.sprite(ci, "crown", at.call(0, -142), 1.35 * s, Art.pivot("crown", Vector2(0.5, 0.5)))
	# A tool in her hand while her arms are down.
	if held != "" and anim in ["idle", "talk"]:
		draw_tool(ci, held, feet + Vector2(42, -50 + head_dy * 0.5) * s, s, t)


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
	Art.icon(ci, id, c, (84.0 if id in ["hat", "wheelbarrow", "crown"] else 66.0) * s, sin(t * 2.0) * 0.04)
