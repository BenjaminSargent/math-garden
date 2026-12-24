class_name Cat
## Biscuit, the garden cat girl (designed by Penny) who gardens with her and cheers her on.
## Pixel art from PixelLab; her things to wear are drawn on top. draw() puts her feet at `feet`;
## s = 1.0 is about 150 px tall. As she solves problems Biscuit levels up and earns
## things to wear and garden tools (the tools really work in the garden).


## Problems solved to reach each level (level 1 is the start). To add a
## thing, give it a new number in between or at the end: never move a number that's here, so
## nothing she has earned gets locked again.
const LEVEL_AT := [0, 12, 30, 54, 84, 100, 120, 140, 162, 186, 210, 236, 264, 294, 324, 357,
	390, 405, 420, 450, 465, 480, 510, 525, 540, 570, 585, 600, 630, 645, 660, 690,
	705, 720, 750, 765, 780, 810, 825, 840, 870, 885, 900, 930, 945, 960, 990, 1020,
	1050, 1080, 1110, 1140, 1170, 1200, 1230, 1260]
## One reward per level from level 2. kind "wear" goes in a slot; kind "tool" is for the garden.
## A thing to wear can be a colour version: "base" is the shape (where it sits on her),
## "art" its picture and "tint" the colour its colour-in part takes. Base "fit" means the
## picture was drawn right onto her (tools/make_wear_art.gd). "added": 2 marks the second batch.
const REWARDS := [
	{"id": "hat", "name": "Sun Hat", "kind": "wear", "slot": "head",
		"says": "Hooray, a sun hat! Now I won't get too hot."},
	{"id": "seedbag", "name": "Seed Bag", "kind": "tool",
		"says": "With my seed bag, you can plant a whole bunch of flowers with one tap!"},
	{"id": "scarf", "name": "Polka Dot Scarf", "kind": "wear", "slot": "neck",
		"says": "Ooh, a polka dot scarf! How fancy!"},
	{"id": "plan", "name": "Garden Plan", "kind": "tool",
		"says": "My garden plan shows you where to plant next!"},
	{"id": "santa", "name": "Santa Hat", "kind": "wear", "slot": "head", "base": "fit", "art": "worn_santa", "added": 2,
		"says": "Ho ho ho! I'm Santa Cat!"},
	{"id": "glasses", "name": "Star Sunglasses", "kind": "wear", "slot": "face",
		"says": "Star sunglasses! I feel like a superstar!"},
	{"id": "antlers", "name": "Reindeer Antlers", "kind": "wear", "slot": "head", "base": "fit", "art": "worn_antlers", "added": 2,
		"says": "Reindeer antlers! Jingle, jingle, jingle!"},
	{"id": "wheelbarrow", "name": "Wheelbarrow", "kind": "tool",
		"says": "My wheelbarrow can carry giant flowers!"},
	{"id": "clip_butterfly", "name": "Butterfly Clip", "kind": "wear", "slot": "hair", "base": "fit", "art": "worn_butterfly", "added": 2,
		"says": "A butterfly landed in my hair!"},
	{"id": "crown", "name": "Flower Crown", "kind": "wear", "slot": "head",
		"says": "A flower crown! I feel like the queen of the garden!"},
	{"id": "locket", "name": "Heart Locket", "kind": "wear", "slot": "neck", "base": "fit", "art": "worn_locket", "added": 2,
		"says": "A heart locket! I keep your picture inside!"},
	{"id": "brush", "name": "Flower Brush", "kind": "tool",
		"says": "With my flower brush, you can paint flowers with your finger!"},
	{"id": "slippers", "name": "Bunny Slippers", "kind": "wear", "slot": "feet", "base": "fit", "art": "worn_slipper", "added": 2,
		"says": "Bunny slippers! Hop, hop, hop! So soft!"},
	{"id": "boots", "name": "Rain Boots", "kind": "wear", "slot": "feet",
		"says": "Rain boots! Now I can splash in puddles!"},
	{"id": "glasses_round", "name": "Round Glasses", "kind": "wear", "slot": "face", "base": "fit", "art": "worn_round", "added": 2,
		"says": "Round glasses! Now I look super smart!"},
	{"id": "medal", "name": "Gold Medal", "kind": "wear", "slot": "neck",
		"says": "A gold medal! You're a master gardener!"},
	{"id": "wings_angel", "name": "Angel Wings", "kind": "wear", "slot": "back", "base": "fit", "art": "worn_angel", "added": 2,
		"says": "Fluffy angel wings! I'm light as a feather!"},
	{"id": "bow_pink", "name": "Pink Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#ff7eb6", "says": "A pink bow for my hair! Do I look cute?"},
	{"id": "wings_blue", "name": "Blue Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#7cc8ff", "says": "Butterfly wings! Flutter, flutter!"},
	{"id": "hat_wizard", "name": "Wizard Hat", "kind": "wear", "slot": "head", "base": "fit", "art": "worn_wizard", "added": 2,
		"says": "A wizard hat! Abracadabra, math is magic!"},
	{"id": "scarf_pink", "name": "Pink Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#ffa6cf", "says": "A pink scarf! Pink is my favorite color!"},
	{"id": "hearts_pink", "name": "Heart Sunglasses", "kind": "wear", "slot": "face", "base": "hearts",
		"art": "hearts", "tint": "#ff6fae", "says": "Heart sunglasses! I love them so much!"},
	{"id": "skates", "name": "Roller Skates", "kind": "wear", "slot": "feet", "base": "fit", "art": "worn_skate", "added": 2,
		"says": "Roller skates! Wheee, watch me zoom!"},
	{"id": "boots_purple", "name": "Purple Boots", "kind": "wear", "slot": "feet", "base": "boots",
		"art": "boots_dye", "tint": "#b48cff", "says": "Purple rain boots! Splish, splash!"},
	{"id": "clip_daisy", "name": "Daisy Clip", "kind": "wear", "slot": "hair", "base": "clip",
		"art": "daisy", "tint": "#ffffff", "center": "#ffd23f", "says": "A daisy for my hair! It smells nice."},
	{"id": "lei", "name": "Flower Necklace", "kind": "wear", "slot": "neck", "base": "fit", "art": "worn_lei", "added": 2,
		"says": "A necklace made of flowers! Aloha!"},
	{"id": "hat_blue", "name": "Blue Ribbon Hat", "kind": "wear", "slot": "head", "base": "hat",
		"art": "hat_dye", "tint": "#6cb8ff", "says": "A sun hat with a blue ribbon, like the sky!"},
	{"id": "wings_pink", "name": "Pink Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#ff9fd0", "says": "Pink wings! I'm a garden fairy!"},
	{"id": "clip_star", "name": "Star Clip", "kind": "wear", "slot": "hair", "base": "fit", "art": "worn_star", "added": 2,
		"says": "A shiny star for my hair! Twinkle, twinkle!"},
	{"id": "bow_purple", "name": "Purple Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#b48cff", "says": "A purple bow! So pretty!"},
	{"id": "scarf_yellow", "name": "Sunny Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#ffe066", "says": "A sunny yellow scarf, bright like a sunflower!"},
	{"id": "wings_dragon", "name": "Dragon Wings", "kind": "wear", "slot": "back", "base": "fit", "art": "worn_dragon", "added": 2,
		"says": "Dragon wings! Rawr! I'm a friendly dragon!"},
	{"id": "glasses_blue", "name": "Blue Star Glasses", "kind": "wear", "slot": "face", "base": "glasses",
		"art": "glasses_dye", "tint": "#5aa8ff", "says": "Blue star sunglasses! Too cool!"},
	{"id": "boots_pink", "name": "Pink Boots", "kind": "wear", "slot": "feet", "base": "boots",
		"art": "boots_dye", "tint": "#ff8cc6", "says": "Pink rain boots! They match my hair!"},
	{"id": "hat_strawberry", "name": "Strawberry Hat", "kind": "wear", "slot": "head", "base": "fit", "art": "worn_strawberry", "added": 2,
		"says": "A strawberry hat! I feel berry, berry cute!"},
	{"id": "clip_sunflower", "name": "Sunflower Clip", "kind": "wear", "slot": "hair", "base": "clip",
		"art": "sunflower", "tint": "#ffc93c", "center": "#8a5a2b", "says": "A little sunflower for my hair!"},
	{"id": "hat_purple", "name": "Purple Ribbon Hat", "kind": "wear", "slot": "head", "base": "hat",
		"art": "hat_dye", "tint": "#a77bff", "says": "A sun hat with a purple ribbon! Fancy!"},
	{"id": "bowtie", "name": "Polka Dot Bow Tie", "kind": "wear", "slot": "neck", "base": "fit", "art": "worn_bowtie", "added": 2,
		"says": "A polka dot bow tie! I'm so fancy!"},
	{"id": "wings_purple", "name": "Purple Butterfly Wings", "kind": "wear", "slot": "back", "base": "wings",
		"art": "wings", "tint": "#c09bff", "says": "Purple wings! Watch me flutter!"},
	{"id": "bow_blue", "name": "Blue Bow", "kind": "wear", "slot": "hair", "base": "bow", "art": "bow",
		"tint": "#6cb8ff", "says": "A blue bow! How lovely!"},
	{"id": "boots_snow", "name": "Snow Boots", "kind": "wear", "slot": "feet", "base": "fit", "art": "worn_snowboot", "added": 2,
		"says": "Fluffy snow boots! Let's build a snowman!"},
	{"id": "scarf_mint", "name": "Mint Scarf", "kind": "wear", "slot": "neck", "base": "scarf",
		"art": "scarf_dye", "tint": "#8ee6bd", "says": "A minty green scarf! So cozy!"},
	{"id": "hearts_red", "name": "Red Heart Glasses", "kind": "wear", "slot": "face", "base": "hearts",
		"art": "hearts", "tint": "#ff5b6b", "says": "Red heart glasses! I love you this much!"},
	{"id": "goggles", "name": "Swim Goggles", "kind": "wear", "slot": "face", "base": "fit", "art": "worn_goggles", "added": 2,
		"says": "Swim goggles! Splash! Let's go swimming!"},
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
	{"id": "unicorn", "name": "Unicorn Horn", "kind": "wear", "slot": "head", "base": "fit", "art": "worn_unicorn", "added": 2,
		"says": "A unicorn horn! I'm a magical uni-cat!"},
	{"id": "cape_hero", "name": "Superhero Cape", "kind": "wear", "slot": "back", "base": "fit", "art": "worn_cape_back_hero", "added": 2,
		"says": "A superhero cape! Super Biscuit to the rescue!"},
]
## Champion outfits: one for each times table she becomes champion of (the table's
## Challenge). An outfit is worn in the "outfit" slot; its pieces take the places of the
## everyday things in the slots they use. place says how a piece sits on her.
const CHAMP := [
	{"table": 2, "name": "Twin Star Bows", "pieces": [{"place": "pair", "art": "champ_2_bow"}],
		"says": "Twin bows, one on each side! Two is double the fun!"},
	{"table": 3, "name": "Triple Scoop Hat", "pieces": [{"place": "hat", "art": "champ_3_hat"}],
		"says": "Three scoops of ice cream on my head! Yum, yum, yum!"},
	{"table": 4, "name": "Lucky Clover Crown", "pieces": [{"place": "tiara", "art": "champ_4_crown"}],
		"says": "A crown of four-leaf clovers! It's my lucky day!"},
	{"table": 5, "name": "Starfish Princess", "pieces": [{"place": "tiara", "art": "champ_5_tiara"},
		{"place": "pendant", "art": "champ_5_shells"}],
		"says": "A starfish tiara and a seashell necklace! I'm a mermaid princess!"},
	{"table": 6, "name": "Honeybee", "pieces": [{"place": "wings", "art": "champ_6_wings"},
		{"place": "antennae", "art": "champ_6_antennae"}],
		"says": "Buzz, buzz! I'm a busy little honeybee!"},
	{"table": 7, "name": "Rainbow Cape", "pieces": [{"place": "cape", "art": "champ_7_cape"}],
		"says": "A rainbow cape with all seven colors! Whoosh!"},
	{"table": 8, "name": "Octopus Hat", "pieces": [{"place": "hat", "art": "champ_8_hat"}],
		"says": "An octopus hat with eight wiggly arms! Hee hee, it tickles!"},
	{"table": 9, "name": "Nine Lives Bell", "pieces": [{"place": "bell", "art": "champ_9_bell"}],
		"says": "A lucky golden bell, for a cat with nine lives! Ring a ding ding!"},
	{"table": 10, "name": "Perfect Ten Crown", "pieces": [{"place": "crown", "art": "champ_10_crown"}],
		"says": "A golden crown with ten jewels! That's a perfect ten!"},
	{"table": 11, "name": "Team Captain", "pieces": [{"place": "band", "art": "champ_11_band"},
		{"place": "scarf", "art": "champ_11_scarf"}],
		"says": "Team captain! Eleven players, and I'm the captain! Go team!"},
	{"table": 12, "name": "Midnight Star", "pieces": [{"place": "cape", "art": "champ_12_cape"},
		{"place": "tiara", "art": "champ_12_tiara"}],
		"says": "A starry cape and a clock tiara! I'm the queen of the twelve times table!"},
]
## Which everyday slot each kind of piece takes over.
const PLACE_SLOT := {"pair": "hair", "hat": "head", "tiara": "head", "crown": "head", "antennae": "head",
	"band": "head", "pendant": "neck", "bell": "neck", "scarf": "neck", "wings": "back", "cape": "back"}


static func champ_id(table: int) -> String:
	return "champ_%d" % table


static func champ(id: String) -> Dictionary:
	for c in CHAMP:
		if champ_id(c.table) == id:
			var r: Dictionary = c.duplicate()
			r.id = id
			r.kind = "wear"
			r.slot = "outfit"
			return r
	return {}


## The everyday slots an outfit's pieces take over.
static func outfit_slots(id: String) -> Array:
	var out: Array = []
	for p in champ(id).get("pieces", []):
		out.append(PLACE_SLOT[p.place])
	return out


## The wardrobe's tabs: which slot each shows (tools are the things that aren't worn).
const TABS := [
	{"slot": "outfit", "name": "Champion", "icon": "champ_10"},
	{"slot": "head", "name": "Hats", "icon": "hat"},
	{"slot": "hair", "name": "Bows", "icon": "bow_pink"},
	{"slot": "face", "name": "Glasses", "icon": "glasses"},
	{"slot": "neck", "name": "Scarves", "icon": "scarf"},
	{"slot": "feet", "name": "Boots", "icon": "boots"},
	{"slot": "back", "name": "Wings", "icon": "wings_blue"},
	{"slot": "tool", "name": "Tools", "icon": "seedbag"},
]


## When each reward is earned: LEVEL_AT, except for those this save has its own number for
## (things added later wait ahead of her: see Game._plan_new_things).
static var _own := {}
static var _levels: Array = []  # problems for each level, like LEVEL_AT
static var _order: Array = []  # rewards in the order they're earned


static func set_plan(own: Dictionary) -> void:
	if not _levels.is_empty() and is_same(own, _own):
		return
	_own = own
	var all: Array = []
	for i in REWARDS.size():
		all.append([int(own.get(REWARDS[i].id, LEVEL_AT[i + 1])), i])
	all.sort()
	_levels = [0]
	_order = []
	for e: Array in all:
		_levels.append(e[0])
		_order.append(REWARDS[e[1]])


static func levels() -> Array:
	if _levels.is_empty():
		set_plan({})
	return _levels


static func rewards_in_order() -> Array:
	levels()
	return _order


static func level_for(solved: int) -> int:
	var lv := 0
	for at: int in levels():
		if solved >= at:
			lv += 1
	return lv


## Problems needed for the next level, or -1 at the top level.
static func next_level_at(level: int) -> int:
	return levels()[level] if level < levels().size() else -1


static func reward(id: String) -> Dictionary:
	for r in REWARDS:
		if r.id == id:
			return r
	return champ(id) if id.begins_with("champ_") else {}


## The level that unlocks a reward.
static func reward_level(id: String) -> int:
	var order := rewards_in_order()
	for i in order.size():
		if order[i].id == id:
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
## The middle of each sole while she jumps [left x, y, right x, y] (tools/biscuit_layers.gd);
## otherwise her feet stay at FEET.
const FEET := [68.0, 129, 83.0, 129]
const CHEER_FEET := [[68, 129, 83, 129], [68, 129, 83, 129], [68, 129, 83, 129], [61, 127, 90, 126],
	[51.5, 121, 99.5, 120], [47, 118, 101.5, 118], [48.5, 122, 101.5, 122], [63.5, 128, 88.5, 127],
	[68, 129, 83, 129]]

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
	# A champion outfit's pieces, by the slot each takes over.
	var outfit := {}
	for p: Dictionary in champ(wear.get("outfit", "")).get("pieces", []):
		outfit[PLACE_SLOT[p.place]] = p
	var held: String = o.get("tool", "")
	var anim := mood if FRAME_TOP.has(mood) else "idle"
	if anim == "idle" and talk:
		anim = "talk"
	var frames := _frames(anim)
	var i := int(t * ANIM_FPS.get(anim, 9.0)) % frames.size()
	var px := UNITS_PER_PIXEL * s

	# Shadow on the ground, then Penny's Biscuit herself.
	Art.ellipse(ci, feet + Vector2(4, 2) * s, 30 * s, 7 * s, Color(0, 0, 0, 0.14))
	var wings := _look(wear.get("back", "")) if not outfit.has("back") else {}
	var cape := ""  # rainbow, night or hero
	if outfit.has("back") and outfit.back.place == "cape":
		cape = "rainbow" if outfit.back.art == "champ_7_cape" else "night"
	elif wings.get("art", "") == "worn_cape_back_hero":
		cape = "hero"
	if outfit.has("back"):
		if cape == "":
			_worn(ci, "worn_bee_wings", spot_back(feet, px, anim, i), px, Color.WHITE, 0.0,
				Vector2(1.0 - 0.12 * absf(sin(t * 6.0)), 1.0))
	if cape != "":
		# From her shoulders to just above her heels, swaying.
		_worn(ci, "worn_cape_back_" + cape, feet + (Vector2(75.5, NECK[anim][i]) - SPRITE_FEET) * px, px,
			Color.WHITE, sin(t * 1.8) * 0.025)
	elif wings.get("base", "") == "fit":
		_worn(ci, wings.art, spot_back(feet, px, anim, i), px, Color.WHITE, 0.0,
			Vector2(1.0 - 0.1 * absf(sin(t * 3.0)), 1.0))
	elif not wings.is_empty():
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
	var spot := func(x: float, y: float) -> Vector2: return origin + Vector2(x, y) * px

	var look := func(slot: String) -> Dictionary:
		return {} if outfit.has(slot) else _look(wear.get(slot, ""))

	# Round her neck and shoulders: shaped to her, then her chin, hair and hands in front.
	var collar: Vector2 = spot.call(75.5, NECK[anim][i])
	if cape != "":
		_worn(ci, "worn_cape_" + cape, collar, px)
	if outfit.has("neck"):
		_champ_neck(ci, outfit.neck, collar, px, t)
	var neck: Dictionary = look.call("neck")
	match neck.get("base", ""):
		"scarf": _worn(ci, "worn_scarf", collar, px, neck.tint if neck.art == "scarf_dye" else Color("#7cc6ff"))
		"medal": _worn(ci, "worn_medal", collar, px)
		"fit": _worn(ci, neck.art, collar, px)
	if cape != "":
		# The clasp that ties the cape on.
		var cl := collar + Vector2(0, 1.5) * px
		var gold: bool = cape != "night"
		ci.draw_circle(cl, 3.6 * s, Color("#6b4a12") if gold else Color("#3a4766"))
		ci.draw_circle(cl, 2.7 * s, Color("#ffd23f") if gold else Color("#dfe6f5"))
		ci.draw_circle(cl + Vector2(-0.8, -0.8) * s, 0.9 * s, Color.WHITE)
	if cape != "" or outfit.has("neck") or not neck.is_empty():
		ci.draw_texture_rect(_skin_frames(anim)[i], Rect2(origin, Vector2(SPRITE_SIZE, SPRITE_SIZE) * px), false)
	var boots: Dictionary = look.call("feet")
	if not boots.is_empty():
		# One on each foot, turned the way her legs go when she jumps.
		var f: Array = CHEER_FEET[i] if anim == "cheer" else FEET
		var boot_tint: Color = boots.tint if boots.art == "boots_dye" else Color("#ffd23f")
		for side: float in [-1.0, 1.0]:
			var at := Vector2(f[0], f[1]) if side < 0 else Vector2(f[2], f[3])
			var spread := clampf((absf(at.x - 75.5) - 8.0) / 18.0, 0.0, 1.0)
			_worn(ci, boots.art if boots.base == "fit" else "worn_boot", spot.call(at.x, at.y), px, boot_tint, -side * spread * 0.5, Vector2(side, 1.0))
	var face: Dictionary = look.call("face")
	if not face.is_empty():
		if face.base == "fit":
			_worn(ci, face.art, spot.call(75.5, 56 + dy), px)
		else:
			var k: float = 0.92 * s if face.base == "glasses" else px
			Art.sprite(ci, face.art, spot.call(75.5, 56 + dy), k, Art.pivot(face.art, Vector2(0.5, 0.5)), face.tint)
		# Her hair falls over the arms.
		var arm := 21.0 if face.base == "fit" else 25.0
		_over(ci, tex, origin, px, Rect2(36, 48 + dy, arm, 18))
		_over(ci, tex, origin, px, Rect2(116 - arm, 48 + dy, arm, 18))
	if outfit.has("head"):
		_champ_head(ci, outfit.head, spot, px, t, dy, tex, origin)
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
			Art.sprite(ci, head.art, spot.call(75.5, 37 + dy), 1.38 * s, Art.pivot(head.art, Vector2(0.5, 0.5)),
				Color.WHITE, Color.WHITE, 0.0, Vector2(1.0, 0.5))
			_over(ci, tex, origin, px, Rect2(0, 0, SPRITE_SIZE, 37 + dy))
		"fit":
			_worn(ci, head.art, spot.call(75.5, 38 + dy), px)
			# Bands tuck behind her ears; her ears come up through a hat.
			for side in [1.0, -1.0]:
				_over_poly(ci, tex, origin, px, EAR_OUTER if BANDS.has(head.art) else (EAR_BRIM if head.art == "worn_wizard" else EAR_HAT), side, dy)
	# A bow or flower clip on the side of her head.
	var hair: Dictionary = look.call("hair")
	if not hair.is_empty():
		_hair_thing(ci, hair, spot.call(95, 44 + dy), px, 0.3)
	if outfit.has("hair"):
		var bow: String = outfit.hair.art
		var bk: float = 20.0 / float(Art.info(bow).r[2]) * px
		for side in [1.0, -1.0]:
			Art.sprite(ci, bow, spot.call(75.5 + side * 21, 43 + dy), bk, Art.pivot(bow, Vector2(0.5, 0.5)),
				Color.WHITE, Color.WHITE, side * 0.32 + sin(t * 2.0 + side) * 0.03)
	if not outfit.is_empty():
		_champ_sparkle(ci, feet, s, t)
	# A tool in her hand while her arms are down.
	if held != "" and anim in ["idle", "talk"]:
		draw_tool(ci, held, feet + Vector2(42, -50 + head_dy * 0.5) * s, s, t)


# ------------------------------------------------------------------ champion outfits

## The middle of her back in this frame (where wings join).
static func spot_back(feet: Vector2, px: float, anim: String, i: int) -> Vector2:
	return feet + (Vector2(75.5, 80 + NECK[anim][i] - NECK["idle"][0]) - SPRITE_FEET) * px


## Something drawn to fit her body (tools/make_wear_art.gd): one of its pixels is one of hers.
static func _worn(ci: CanvasItem, id: String, at: Vector2, px: float, tint := Color.WHITE, rot := 0.0,
		squash := Vector2.ONE) -> void:
	var o: Array = Art.info(id).o
	Art.sprite(ci, id, at, px, Vector2(o[0], o[1]), tint, Color.WHITE, rot, squash)


## A necklace, scarf or bell at her collar (her chin, hair and hands are drawn back over it).
static func _champ_neck(ci: CanvasItem, p: Dictionary, collar: Vector2, px: float, t: float) -> void:
	match p.place:
		"scarf":
			_worn(ci, "worn_captain", collar, px)
		"pendant":
			_worn(ci, "worn_shell", collar, px)
		"bell":
			_worn(ci, "worn_bell_collar", collar, px)
			_worn(ci, "worn_bell", collar + Vector2(0, 3) * px, px, Color.WHITE, sin(t * 4.0) * 0.12)


## What she wears on her head for each champion outfit that has something there.
const CHAMP_HEAD := {"champ_3_hat": "worn_scoops", "champ_4_crown": "worn_clovers", "champ_5_tiara": "worn_starfish",
	"champ_6_antennae": "worn_feelers", "champ_8_hat": "worn_octopus", "champ_10_crown": "worn_crown10",
	"champ_12_tiara": "worn_clock"}

## Something on her head. Bands and crowns go round it: their ends pass behind her ears.
static func _champ_head(ci: CanvasItem, p: Dictionary, spot: Callable, px: float, t: float,
		dy: float, tex: Texture2D, origin: Vector2) -> void:
	if p.place == "band":
		_worn(ci, "worn_band", spot.call(75.5, 42 + dy), px)
	else:
		var sway := sin(t * 2.0) * 0.025 if p.place == "hat" else 0.0
		_worn(ci, CHAMP_HEAD[p.art], spot.call(75.5, 38 + dy), px, Color.WHITE, sway)
	if p.art != "champ_8_hat":  # the octopus hugs her ears
		for side in [1.0, -1.0]:
			_over_poly(ci, tex, origin, px, EAR_OUTER, side, dy)


## Little gold sparkles twinkling around her while she wears a champion outfit.
static func _champ_sparkle(ci: CanvasItem, feet: Vector2, s: float, t: float) -> void:
	for k in 5:
		var ph := t * 0.9 + k * 1.37
		var life := fmod(ph, 1.0)
		var a := k * 2.4 + floorf(ph) * 1.9
		var c := feet + Vector2(cos(a) * 62, -80 + sin(a) * 70) * s + Vector2(0, -life * 16) * s
		var r := (5.5 * sin(life * PI)) * s
		if r < 0.4:
			continue
		var col := Color(1.0, 0.92, 0.45, sin(life * PI))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.8), c + Vector2(r * 0.45, 0),
			c + Vector2(0, r * 1.8), c + Vector2(-r * 0.45, 0)]), col)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.8, 0), c + Vector2(0, r * 0.45),
			c + Vector2(r * 1.8, 0), c + Vector2(0, -r * 0.45)]), col)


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
	if w.base == "fit":
		_worn(ci, w.art, c, k, Color.WHITE, rot)
		return
	# A flower clip is just the flower's head.
	var hd: Array = Art.info(w.art).head
	var src := Rect2(hd[0], hd[1], hd[2], hd[3])
	Art.sprite(ci, w.art, c, k * 15.0 / maxf(hd[2], hd[3]), src.get_center(), w.tint, w.center, rot,
		Vector2.ONE, src)


## Everyday things for her head that are bands, not hats.
const BANDS := ["worn_antlers", "worn_unicorn"]

## Her left ear above a hat brim, in sprite pixels (mirrored for the right one).
const EAR := [Vector2(50, 19), Vector2(58, 19), Vector2(71, 30), Vector2(67, 34), Vector2(50, 36)]

## The whole ear down to its base, in front of a hat that sits between her ears, and just
## its top, standing up behind a wide brim.
const EAR_HAT := [Vector2(50, 19), Vector2(58, 19), Vector2(66, 27.5), Vector2(61, 38), Vector2(50, 38)]
const EAR_BRIM := [Vector2(50, 19), Vector2(58, 19), Vector2(66, 27.5), Vector2(63.5, 33.5), Vector2(50, 33)]

## Just the outer half, for a band that passes in front and tucks behind.
const EAR_OUTER := [Vector2(50, 19), Vector2(58, 19), Vector2(60.5, 23), Vector2(60.5, 38), Vector2(50, 38)]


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
	if id.begins_with("champ_"):
		# Its main piece, with a sparkle.
		var pieces: Array = champ(id).get("pieces", [])
		var art: String = pieces[0].art
		art = CHAMP_HEAD.get(art, {"champ_6_wings": "worn_bee_wings", "champ_9_bell": "worn_bell"}.get(art, art))
		Art.icon(ci, art, c, (92.0 if pieces[0].place in ["cape", "wings"] else 74.0) * s, sin(t * 2.0) * 0.05)
		_champ_sparkle(ci, c + Vector2(0, 80) * s, s * 0.7, t)
		return
	var w := _look(id)
	var base: String = w.get("base", id)
	var wob := sin(t * 2.0) * 0.04
	match base:
		"bow", "clip":
			_hair_thing(ci, w, c, 3.6 * s, wob)
		"wings":
			Art.icon(ci, w.art, c, 96.0 * s, wob, w.tint)
		"fit":
			var slot: String = reward(id).slot
			if slot == "feet":  # the pair
				for side: float in [-1.0, 1.0]:
					_worn(ci, w.art, c + Vector2(side * 17, 23) * s, 2.1 * s, Color.WHITE, wob, Vector2(side, 1.0))
			elif slot == "hair":
				_hair_thing(ci, w, c, 2.8 * s, wob)
			else:
				Art.icon(ci, w.art, c, (100.0 if slot == "back" else 76.0) * s, wob)
		_:
			var art: String = w.get("art", id)
			var size: float = 84.0 if base in ["hat", "wheelbarrow", "crown"] else 66.0
			Art.icon(ci, art, c, size * s, wob, w.get("tint", Color.WHITE))
