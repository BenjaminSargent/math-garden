extends Node
## Autoload "Game": save data, the problem maker, sounds, speech and UI helpers.

const SAVE_PATH := "user://math_garden_save.json"
const PROBLEMS_PER_ROUND := 6
const START_SEEDS := 15
## Seeds for a problem depend on how hard it is: 1 for the easiest up to 5 (see seeds_for),
## plus NEW_BONUS the first time she ever gets it right (never for one she got
## before, so missing on purpose does not pay). Ones she has mastered are only worth MASTERED_SEEDS (see seeds_due).
const NEW_BONUS := 2
const MASTERED_SEEDS := 1
const SEEDS_MIN := 1
const SEEDS_MAX := 5
const ROUND_BONUS_SEEDS := 4
## Flower sizes she can pick: small, medium, big.
const SIZES := [0.6, 0.9, 1.25]
const GIANT_SIZE := 1.75
## Times tables unlock in this order as she masters the ones she has.
const TABLE_ORDER := [2, 10, 5, 3, 4, 6, 8, 7, 9, 11, 12]

## Adaptive difficulty. Each skill keeps her recent first-try results; once there are
## at least ADAPT_MIN of them, 95%+ right steps that skill up a notch and under 80%
## steps it down. The record is then cleared so it never jumps twice in a row.
const ADAPT_WINDOW := 20
## How many answers the grown-ups' report keeps (oldest drop off).
const LOG_MAX := 3000
const ADAPT_MIN := 10
const ADAPT_UP := 0.95
const ADAPT_DOWN := 0.80
## Multiplication rungs: [tables, biggest number in a row].
const MUL_LADDER := [
	[[2, 10], 5], [[2, 10, 5], 5], [[2, 10, 5], 10], [[2, 10, 5, 3], 10],
	[[2, 10, 5, 3, 4], 10], [[2, 10, 5, 3, 4, 6], 10], [[2, 10, 5, 3, 4, 6, 8], 10],
	[[2, 10, 5, 3, 4, 6, 8, 7], 10], [[2, 10, 5, 3, 4, 6, 8, 7, 9], 10],
	[[2, 10, 5, 3, 4, 6, 8, 7, 9], 12], [[2, 10, 5, 3, 4, 6, 8, 7, 9, 11], 12],
	[[2, 10, 5, 3, 4, 6, 8, 7, 9, 11, 12], 12],
]
## Division (Picnic Share): the biggest answer at each level. Sharing by 2, 5 and 10 is
## open from the start; another table's division opens once it has DIV_STARS stars, so
## division always builds on times tables she already knows.
const DIV_LADDER := [5, 10, 12]
const DIV_START := [2, 5, 10]
const DIV_STARS := 2
## Times-table champions. A fact is fluent once she gets it right on the first try,
## within FLUENT_SECS, FLUENT_RUN times in a row (3 x 7 and 7 x 3 count as one fact).
## A table whose facts x1 to x12 are all fluent gets 3 stars and a Challenge: all 12
## facts, shuffled, every one right on the first try, wins Biscuit a champion outfit.
const FLUENT_SECS := 8.0
const FLUENT_RUN := 2
const CHAMP_TOP := 12
const CHAMP_TABLES := [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
## Adding and taking away: the biggest number used.
const RANGE_LADDER := [10, 15, 20, 30, 50, 100]

## Everything she can plant, in the order new ones unlock (one per finished round).
const STARTER_ITEMS := ["daisy", "tulip"]
const UNLOCK_ORDER := [
	"sunflower", "butterfly", "mushroom", "rose", "stone", "ladybug", "bell", "pond",
	"bush", "star", "snail", "fence", "heart", "tree", "bunny", "rainbow",
]
const FLOWERS := ["daisy", "tulip", "sunflower", "rose", "bell", "star", "heart", "rainbow"]
const NICE_NAMES := {
	"daisy": "Daisy", "tulip": "Tulip", "sunflower": "Sunflower", "rose": "Rose",
	"bell": "Bluebells", "star": "Star Flower", "heart": "Heart Flower",
	"rainbow": "Rainbow Flower", "butterfly": "Butterfly", "mushroom": "Mushroom",
	"stone": "Stepping Stone", "ladybug": "Ladybug", "pond": "Pond", "bush": "Berry Bush",
	"snail": "Snail", "fence": "Fence", "tree": "Apple Tree", "bunny": "Bunny",
}

const PETAL_COLORS := [
	Color("#ff5d8f"), Color("#ff9ec4"), Color("#e8434b"), Color("#ff8c42"),
	Color("#ffd23f"), Color("#fff4e0"), Color("#9be564"), Color("#3fd0c9"),
	Color("#4c9aff"), Color("#7b6cff"), Color("#c77dff"), Color("#8a5a44"),
]
const CENTER_COLORS := [
	Color("#ffd23f"), Color("#ff8c42"), Color("#6b4226"), Color("#ffffff"), Color("#2b2d42"),
]

const PRAISE := [
	"Great job!", "You did it!", "Wonderful!", "Blooming brilliant!", "Super!",
	"Way to go!", "Amazing!", "You're a star!", "Fantastic!",
]

var data: Dictionary = {}
## Set by the self-test so nothing is saved or spoken.
var test_mode := false
var theme: Theme
var _players: Array[AudioStreamPlayer] = []
var _sounds: Dictionary = {}
var _voice_id := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	load_data()
	_build_theme()
	_build_sounds()
	_voice_player = AudioStreamPlayer.new()
	_voice_player.finished.connect(_on_voice_finished)
	add_child(_voice_player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	AudioServer.set_bus_mute(0, bool(data.settings.quiet))


## The speaker button: one tap mutes everything (for a classroom), another turns it back on.
func quiet_button() -> Button:
	var b := button("", Color("#4c9aff"), 24)
	var icon := Doodle.make(func(ci: Control, _tt: float) -> void:
		var c := ci.size / 2 + Vector2(-5, 0)
		var w := Color.WHITE
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -6), c + Vector2(-5, -6),
			c + Vector2(4, -14), c + Vector2(4, 14), c + Vector2(-5, 6), c + Vector2(-12, 6)]), w)
		if data.settings.quiet:
			ci.draw_line(c + Vector2(9, -7), c + Vector2(21, 7), w, 4.0, true)
			ci.draw_line(c + Vector2(9, 7), c + Vector2(21, -7), w, 4.0, true)
		else:
			ci.draw_arc(c + Vector2(4, 0), 8, -0.9, 0.9, 10, w, 3.5, true)
			ci.draw_arc(c + Vector2(4, 0), 15, -0.9, 0.9, 14, w, 3.5, true))
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	b.pressed.connect(func() -> void:
		data.settings.quiet = not data.settings.quiet
		AudioServer.set_bus_mute(0, bool(data.settings.quiet))
		save_data()
		play("tap"))
	return b


# ---------------------------------------------------------------- save data

func default_data() -> Dictionary:
	return {
		"seeds": START_SEEDS,
		"pages": {"free": []},  # picture id -> planted items
		"page": "heart",  # the picture she's working on
		"pictures_done": [],
		"theme": "garden",  # the scenery (Scenery.ORDER)
		"themes": ["garden", "flower_meadow"],  # scenery she's unlocked
		"champ": {},  # times-table champions: table ("7") -> when she won it
		"fluency_v": 3,  # fast streaks are kept (older saves rebuild them from the log)
		"unlocked": STARTER_ITEMS.duplicate(),
		"rounds": 0,
		"solved": 0,
		"stats": {},
		"adapt": {
			"mul": {"level": 0, "recent": []},
			"add": {"level": 2, "recent": []},
			"sub": {"level": 2, "recent": []},
			"div": {"level": 0, "recent": []},
			"story": {"level": 0, "recent": []},  # story problems: first-try results only
		},
		# For the grown-ups' report: every answer and every round, newest last.
		# log: {d: unix time, k: problem key, ok: right first try, w: wrong picks, s: seconds,
		# st: story problem}. rounds_log: {d, m: mode, r: right first try, n: problems, s: seconds}.
		"log": [],
		"rounds_log": [],
		"missed": [],
		# Biscuit the cat: met = she's said hello; level = last level celebrated;
		# wear = what she has on, by slot (head, neck, face, feet).
		"cat": {"met": false, "level": 1, "wear": {}, "given": [], "at": {}},  # given: rewards already celebrated; at: Cat.set_plan
		"settings": {
			"tables": [2, 10],
			"max_factor": 5,
			"add_max": 20,
			"sub_max": 20,
			"div_max": 5,  # biggest answer in Picnic Share
			"auto_level": true,  # adaptive difficulty
			"story": "auto",  # story problems: "auto" (once she's ready), "on" or "off"
			"voice": true,
			"sound": true,
			"quiet": false,  # the speaker button: mutes everything at once
			"garden_name": "My Garden",
		},
	}


func load_data() -> void:
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed:
			if k == "settings" and parsed[k] is Dictionary:
				for sk in parsed[k]:
					data.settings[sk] = parsed[k][sk]
			else:
				data[k] = parsed[k]
	# Older saves kept one garden in "items": it becomes the Free Garden page.
	if parsed is Dictionary and parsed.has("items") and not parsed.has("pages"):
		data.pages = {"free": parsed["items"]}
		data.page = "free" if not parsed["items"].is_empty() else "heart"
	data.erase("items")
	# JSON numbers load as floats; counts and tables are used as ints.
	for k in ["seeds", "rounds", "solved"]:
		data[k] = int(data[k])
	for skill in ["mul", "add", "sub", "div", "story"]:
		if not data.adapt.has(skill):
			data.adapt[skill] = default_data().adapt[skill]
		data.adapt[skill].level = int(data.adapt[skill].level)
	if not (data.cat is Dictionary):
		data.cat = default_data().cat
	for ck in ["met", "level", "wear"]:
		if not data.cat.has(ck):
			data.cat[ck] = default_data().cat[ck]
	data.cat.level = int(data.cat.level)
	_list_given()
	_plan_new_things()
	if not (data.themes is Array) or data.themes.is_empty():
		data.themes = default_data().themes
	if not (data.champ is Dictionary):
		data.champ = {}
	if parsed is Dictionary and int(parsed.get("fluency_v", 0)) < 3:  # 3: the limit went from 6 to 8 seconds
		_rebuild_fluency()
		data.fluency_v = 3
	if parsed is Dictionary and not parsed.has("adapt"):
		levels_from_settings()  # an older save: start from what it had
	apply_levels()
	var tables: Array = []
	for t in data.settings.tables:
		tables.append(int(t))
	data.settings.tables = tables


func save_data() -> void:
	if test_mode:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func reset_garden() -> void:
	var keep: Dictionary = data.settings.duplicate(true)
	data = default_data()
	data.settings = keep
	save_data()


# ---------------------------------------------------------------- Biscuit

func cat_level() -> int:
	Cat.set_plan(data.cat.at)
	return Cat.level_for(int(data.solved))


func cat_has(id: String) -> bool:
	if id.begins_with("champ_"):
		return is_champion(int(id.split("_")[1]))
	return cat_level() >= Cat.reward_level(id)


func cat_wear() -> Dictionary:
	return data.cat.wear


## Puts something on (taking off whatever was in that slot), or takes it off.
func cat_toggle_wear(id: String) -> void:
	var r := Cat.reward(id)
	if r.is_empty() or r.kind != "wear" or not cat_has(id):
		return
	if data.cat.wear.get(r.slot, "") == id:
		data.cat.wear.erase(r.slot)
	else:
		_wear(id)
	save_data()


## Puts on something she has (it stays on) and saves.
func cat_put_on(id: String) -> void:
	if Cat.reward(id).is_empty():
		return
	_wear(id)
	save_data()


## Puts something on. A champion outfit takes off what's in the slots its pieces use;
## an everyday thing takes off an outfit that uses its slot.
func _wear(id: String) -> void:
	var r := Cat.reward(id)
	if r.slot == "outfit":
		for slot in Cat.outfit_slots(id):
			data.cat.wear.erase(slot)
	elif Cat.outfit_slots(data.cat.wear.get("outfit", "")).has(r.slot):
		data.cat.wear.erase("outfit")
	data.cat.wear[r.slot] = id


## An older save has no list of celebrated rewards: its level counted the first batch only.
func _list_given() -> void:
	if data.cat.get("given") is Array:
		return
	data.cat.given = []
	for r: Dictionary in Cat.REWARDS:
		if not r.has("added") and data.cat.given.size() + 2 <= int(data.cat.level):
			data.cat.given.append(r.id)


## A save from before the second batch of things: those she hasn't been given (or put on)
## wait ahead of her, so there's more to unlock however far along she is. They go in the gaps
## between the old rewards (which come at multiples of 30 or so), then on past the last one.
func _plan_new_things() -> void:
	if data.cat.get("at") is Dictionary:
		return
	data.cat.at = {}
	var solved := int(data.solved)
	if solved < 100:
		return  # near the start: the usual order
	var grid := (solved + 12) / 30 * 30 + 15
	if grid < solved + 12:
		grid += 30
	var at := solved + 6  # the first one (the Santa hat, for Christmas) is a round away
	while Cat.LEVEL_AT.has(at):
		at += 1
	for r: Dictionary in Cat.REWARDS:
		if not r.has("added") or data.cat.given.has(r.id):
			continue
		if data.cat.wear.get(r.slot, "") == r.id:
			data.cat.given.append(r.id)
			continue
		data.cat.at[r.id] = at
		at = grid
		grid += 30 if data.cat.at.size() < 3 or grid >= 1200 else 60


## Rewards earned since the last celebration (newly worn things go straight on). If many are
## waiting (new things were added below her level) they come a few at a time, round by round.
func cat_new_rewards() -> Array:
	var out: Array = []
	Cat.set_plan(data.cat.at)
	for r: Dictionary in Cat.rewards_in_order():
		if out.size() < REWARDS_AT_ONCE and cat_has(r.id) and not data.cat.given.has(r.id):
			out.append(r)
			data.cat.given.append(r.id)
			if r.kind == "wear":
				_wear(r.id)
	data.cat.level = maxi(cat_level(), int(data.cat.level))
	return out


const REWARDS_AT_ONCE := 3


## Flower sizes she can pick right now (the wheelbarrow adds giant ones).
func sizes() -> Array:
	return SIZES + ([GIANT_SIZE] if cat_has("wheelbarrow") else [])


func is_speaking() -> bool:
	return _voice_player != null and (_voice_player.playing or not _voice_queue.is_empty())


## The published version, e.g. "1.7" (set by tools/publish_web.sh).
func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "dev"))


func setting(key: String) -> Variant:
	return data.settings[key]


## The items planted on the current page (a live reference: change it in place).
func items() -> Array:
	if not data.pages.has(data.page):
		data.pages[data.page] = []
	return data.pages[data.page]


func set_page(id: String) -> void:
	data.page = id
	items()
	save_data()


func picture_unlocked(id: String) -> bool:
	if id == "free":
		return true
	var list := Pictures.book(id)
	var i := list.find(id)
	if i == 0 and list == Pictures.PAINT_ORDER:
		return data.pictures_done.has(Pictures.PBN_ORDER[-1])  # the next level
	return i == 0 or (i > 0 and data.pictures_done.has(list[i - 1]))


## Marks a picture finished. Returns the picture this unlocks, or "".
## The scenery unlocked by the last picture she finished ("" if none), for the party.
var new_theme := ""


func finish_picture(id: String) -> String:
	if data.pictures_done.has(id):
		return ""
	data.pictures_done.append(id)
	new_theme = Scenery.unlock_next()
	save_data()
	var list := Pictures.book(id)
	var i := list.find(id)
	if i >= 0 and i + 1 < list.size():
		return list[i + 1]
	if list == Pictures.ORDER:
		return Pictures.PBN_ORDER[0]  # on to the paint-by-number book
	if list == Pictures.PBN_ORDER:
		return Pictures.PAINT_ORDER[0]  # and then famous paintings
	return ""


func next_unlock() -> String:
	for id in UNLOCK_ORDER:
		if not data.unlocked.has(id):
			return id
	return ""


# ---------------------------------------------------------------- problems

## mode: "mul", "add", "sub", "mix", "table:N" for one times table, or "champ:N" for
## a table's Challenge (all of its facts, shuffled).
func make_round(mode: String) -> Array:
	if mode.begins_with("champ:"):
		var t := int(mode.split(":")[1])
		var round: Array = []
		for f in range(1, CHAMP_TOP + 1):
			round.append(problem_from_key("mul:%d:%d" % [t, f]))
		round.shuffle()
		return round
	var ops: Array = []
	match mode:
		"mix":
			ops = ["mul", "mul", "mul", "add", "add", "sub"]
			if div_in_mix():
				ops[2] = "div"
			ops.shuffle()
		"story":
			var ready := story_ops()
			if ready.is_empty():
				ready = ["mul", "add", "sub"]
			for i in PROBLEMS_PER_ROUND:
				ops.append(ready[i % ready.size()])
			ops.shuffle()
		_:
			for i in PROBLEMS_PER_ROUND:
				ops.append(mode)
	# Which problems are told as a story.
	var story_at: Array = []
	if mode == "story":
		story_at = range(ops.size())
	else:
		var want := stories_per_round()
		var ready := story_ops()
		var spots: Array = []
		for i in ops.size():
			if ready.has(String(ops[i]).split(":")[0].replace("table", "mul")):
				spots.append(i)
		spots.shuffle()
		story_at = spots.slice(0, want)
	var out: Array = []
	var seen := {}
	for i in ops.size():
		var op: String = ops[i]
		var p: Dictionary = {}
		for attempt in 16:  # avoid repeats inside one round; stories need numbers of 2+
			p = make_problem(op)
			if seen.has(p.key):
				continue
			if story_at.has(i) and not _storyable(p):
				continue
			break
		if story_at.has(i) and _storyable(p):
			make_story(p)
		seen[p.key] = true
		out.append(p)
	return out


# ---------------------------------------------------------------- story problems

## Story problems: the same facts told as a little garden story. The picture stays hidden
## until she asks for it ("Show me"), so she has to work out what the story is asking.
const STORIES := {
	"mul": [
		"Biscuit plants %d rows of tulips. Each row has %d tulips. How many tulips does she plant?",
		"There are %d flower pots. Each pot has %d daisies. How many daisies are there in all?",
		"Biscuit makes %d bunches of roses. Each bunch has %d roses. How many roses is that?",
		"The garden has %d rows of sunflowers, with %d sunflowers in each row. How many sunflowers are there?",
	],
	"add": [
		"%d bees are buzzing by the roses. Then %d more bees fly in. How many bees are there now?",
		"Biscuit counts %d bees in the morning and %d bees in the afternoon. How many bees did she count in all?",
		"There are %d bees in the hive and %d bees out in the garden. How many bees are there altogether?",
	],
	"div": [
		"Biscuit has %d strawberries to share with %d friends. Everyone gets the same. How many strawberries does each friend get?",
		"Biscuit picks %d strawberries and puts %d in each basket. How many baskets does she fill?",
		"There are %d cookies at the picnic and %d bunnies. They share them fairly. How many cookies does each bunny get?",
	],
	"sub": [
		"Biscuit grows %d carrots. The bunny eats %d of them. How many carrots are left?",
		"There are %d carrots in the basket. Biscuit gives %d to the bunny. How many carrots are still in the basket?",
		"The bunny finds %d carrots and munches %d for lunch. How many carrots does the bunny have left?",
	],
}
## The skill level each kind of problem must reach before stories start (auto mode).
const STORY_FROM := {"mul": 2, "add": 2, "sub": 2, "div": 1}


## Kinds of problem (mul, add, sub) that can be told as stories right now.
func story_ops() -> Array:
	var mode: String = data.settings.get("story", "auto")
	if mode == "off":
		return []
	var out: Array = []
	for op in ["mul", "add", "sub", "div"]:
		if mode == "on" or int(data.adapt[op].level) >= STORY_FROM[op]:
			out.append(op)
	return out


func stories_ready() -> bool:
	return not story_ops().is_empty()


## How many problems in a normal round are stories: more as she gets good at them.
func stories_per_round() -> int:
	if not stories_ready():
		return 0
	var recent: Array = data.adapt.story.recent
	var acc := float(recent.count(true)) / maxi(1, recent.size())
	if recent.size() >= 10 and acc >= 0.9:
		return 3
	if recent.size() >= 5 and acc >= 0.8:
		return 2
	return 1


static func _storyable(p: Dictionary) -> bool:
	match p.op:
		"mul": return int(p.rows) >= 2 and int(p.cols) >= 2
		"add": return int(p.a) >= 2 and int(p.b) >= 2
		"sub": return int(p.a) >= 3 and int(p.b) >= 2
		"div": return int(p.t) >= 2 and int(p.q) >= 2
	return false


static func story_line(op: String, variant: int, a: int, b: int) -> String:
	return STORIES[op][variant % STORIES[op].size()] % [a, b]


## Turns a problem into a story problem (same numbers and answer).
func make_story(p: Dictionary) -> void:
	var v := _rng.randi_range(0, STORIES[p.op].size() - 1)
	var a: int = p.rows if p.op == "mul" else (p.total if p.op == "div" else p.a)
	var b: int = p.cols if p.op == "mul" else (p.t if p.op == "div" else p.b)
	if p.op == "div":
		# "Show me" draws the story: baskets for the basket story, plates for sharing.
		p.style = "group" if v == 1 else "share"
		_div_texts(p)
	p.story = story_line(p.op, v, a, b)
	p.say = p.story


func make_problem(op: String) -> Dictionary:
	# Sometimes bring back one she missed before.
	var kind := op.split(":")[0]
	if not data.missed.is_empty() and _rng.randf() < 0.3:
		for m in data.missed:
			if m.begins_with(kind) or (kind == "table" and m.begins_with("mul")):
				if kind == "table" and int(m.split(":")[1]) != int(op.split(":")[1]):
					continue
				return problem_from_key(m)
	match kind:
		"add":
			return _make_add()
		"sub":
			return _make_sub()
		"table":
			return _make_mul([int(op.split(":")[1])], CHAMP_TOP)
		"div":
			return _make_div()
		_:
			return _make_mul(data.settings.tables)


func _make_mul(tables: Array, top := 0) -> Dictionary:
	if tables.is_empty():
		tables = [2]
	var top_f: int = top if top > 0 else int(data.settings.max_factor)
	# Weighted pick: facts she hasn't got down yet come up more.
	var facts: Array = []
	var weights: Array = []
	for t in tables:
		for f in range(1, top_f + 1):
			var key := "mul:%d:%d" % [t, f]
			facts.append(key)
			var st: Dictionary = data.stats.get(key, {})
			var streak: int = int(st.get("streak", 0))
			var w := maxf(0.25, 2.0 - streak * 0.5)
			if f == 1:
				w *= 0.4  # x1 facts are less interesting
			# Practicing one table: the facts still to get quick (for its Challenge) come first.
			if top > 0 and tables.size() == 1:
				w = 0.15 if fact_fluent(t, f) else maxf(w, 1.0)
			weights.append(w)
	var total := 0.0
	for w in weights:
		total += w
	var r := _rng.randf() * total
	for i in facts.size():
		r -= weights[i]
		if r <= 0.0:
			return problem_from_key(facts[i])
	return problem_from_key(facts[-1])


## Tables she can divide by: 2, 5 and 10, then each table with DIV_STARS stars.
func div_tables() -> Array:
	var out: Array = []
	for t in TABLE_ORDER:
		if DIV_START.has(t) or table_stars(t) >= DIV_STARS or is_champion(t):
			out.append(t)
	return out


## Division joins Garden Mix once she's moved up a level in Picnic Share.
func div_in_mix() -> bool:
	return int(data.adapt.div.level) >= 1


func _make_div() -> Dictionary:
	var top := int(data.settings.get("div_max", DIV_LADDER[0]))
	var facts: Array = []
	var weights: Array = []
	for t in div_tables():
		for q in range(1, top + 1):
			var key := "div:%d:%d" % [t, q]
			facts.append(key)
			var st: Dictionary = data.stats.get(key, {})
			var w := maxf(0.25, 2.0 - int(st.get("streak", 0)) * 0.5)
			if q == 1:
				w *= 0.4
			weights.append(w)
	var total := 0.0
	for w in weights:
		total += w
	var r := _rng.randf() * total
	for i in facts.size():
		r -= weights[i]
		if r <= 0.0:
			return problem_from_key(facts[i])
	return problem_from_key(facts[-1])


func _make_add() -> Dictionary:
	var top: int = int(data.settings.add_max)
	var a := _rng.randi_range(1, top - 1)
	var b := _rng.randi_range(1, top - a)
	if top <= 20 and _rng.randf() < 0.35:
		# A "make ten" helper fact: one number is 8 or 9.
		a = _rng.randi_range(7, 9)
		b = _rng.randi_range(2, mini(9, top - a))
	if _rng.randf() < 0.5:
		var tmp := a
		a = b
		b = tmp
	return problem_from_key("add:%d:%d" % [a, b])


func _make_sub() -> Dictionary:
	var top: int = int(data.settings.get("sub_max", data.settings.add_max))
	var a := _rng.randi_range(3, mini(top, 99))
	var b := _rng.randi_range(1, a - 1)
	return problem_from_key("sub:%d:%d" % [a, b])


func problem_from_key(key: String) -> Dictionary:
	var parts := key.split(":")
	var kind := parts[0]
	var a := int(parts[1])
	var b := int(parts[2])
	var p := {"key": key, "op": kind}
	match kind:
		"mul":
			# a is the table, b the factor. Draw it as `rows` rows of `cols`.
			# Keep at most 5 rows when we can so the picture stays roomy.
			var rows := b
			var cols := a
			if rows > cols and rows > 5:
				rows = a
				cols = b
			elif cols <= 5 and rows != cols and _rng.randf() < 0.5:
				# Small enough either way: flip it sometimes (3 × 4 and 4 × 3 are friends).
				rows = a
				cols = b
			p.rows = rows
			p.cols = cols
			p.answer = a * b
			p.text = "%d × %d" % [rows, cols]
			p.words = "%d %s of %d flowers" % [rows, "row" if rows == 1 else "rows", cols]
			p.say = line_mul(rows, cols)
		"add":
			p.a = a
			p.b = b
			p.answer = a + b
			p.text = "%d + %d" % [a, b]
			p.words = "%d bees and %d more bees fly in" % [a, b]
			p.say = line_add(a, b)
		"sub":
			p.a = a
			p.b = b
			p.answer = a - b
			p.text = "%d − %d" % [a, b]
			p.words = "%d carrots. Bunny eats %d!" % [a, b]
			p.say = line_sub(a, b)
		"div":
			# a is what we share by (or put in each basket), b the answer.
			p.t = a
			p.q = b
			p.total = a * b
			p.answer = b
			# Share between plates, put into baskets, or the times table backwards.
			var r := _rng.randf()
			var missing := 0.3 if int(data.adapt.div.level) == 0 else 0.15
			p.style = "missing" if r < missing else ("group" if r < missing + 0.35 else "share")
			_div_texts(p)
	p.choices = _choices(p)
	return p


## The words, question and spoken line for a division problem in its style.
static func _div_texts(p: Dictionary) -> void:
	var t: int = p.t
	var q: int = p.q
	var n: int = p.total
	match p.style:
		"missing":
			p.text = "%d × ?" % t
			p.ask = "%d × ? = %d" % [t, n]
			p.solved = "%d × %d = %d" % [t, q, n]
			p.words = "%d plates, %d strawberries in all" % [t, n]
			p.say = line_div_missing(t, n)
		"group":
			p.text = "%d ÷ %d" % [n, t]
			p.ask = p.text + " = ?"
			p.solved = "%d ÷ %d = %d" % [n, t, q]
			p.words = "%d strawberries, %d in each basket" % [n, t]
			p.say = line_div_group(n, t)
		_:
			p.text = "%d ÷ %d" % [n, t]
			p.ask = p.text + " = ?"
			p.solved = "%d ÷ %d = %d" % [n, t, q]
			p.words = "%d strawberries shared by %d friends" % [n, t]
			p.say = line_div_share(n, t)


func _choices(p: Dictionary) -> Array:
	var ans: int = p.answer
	var cands: Array = []
	match p.op:
		"mul":
			cands = [ans + p.cols, ans - p.cols, ans + p.rows, ans - p.rows,
				ans + 1, ans - 1, p.rows + p.cols, ans + 2]
		"div":
			cands = [ans + 1, ans - 1, ans + 2, p.t, ans - 2, ans + 3, p.total - p.t]
		_:
			cands = [ans + 1, ans - 1, ans + 2, ans - 2, ans + 10, ans - 10, ans + 3]
	cands.shuffle()
	var out := [ans]
	for c in cands:
		if out.size() >= 4:
			break
		if c >= (1 if p.op == "div" else 0) and not out.has(c):
			out.append(c)
	var n := 1
	while out.size() < 4:
		if not out.has(ans + n):
			out.append(ans + n)
		n += 1
	out.shuffle()
	return out


## Big adding and taking away (past 20) get the column hint: line the numbers up, then
## work it out ones first, then tens, with tens-and-ones blocks.
static func is_column(p: Dictionary) -> bool:
	match p.get("op", ""):
		"add": return int(p.a) + int(p.b) > 20 and maxi(int(p.a), int(p.b)) >= 10
		"sub": return int(p.a) > 20
	return false


## Seeds a problem is worth: 1 (easy, like 2 × 3 or 4 + 3) up to 5 (like 7 × 8, 47 + 38
## or a story problem with big numbers). Stories are worth one more.
static func seeds_for(p: Dictionary) -> int:
	var n := 1
	match p.op:
		"mul":
			var ans: int = p.answer
			n = 1 + int(ans > 12) + int(ans > 25) + int(ans > 40) + int(ans > 55)
			if int(p.rows) in [1, 10] or int(p.cols) in [1, 10]:
				n = mini(n, 2)  # ×1 and ×10 are quick
			elif int(p.rows) in [2, 5] or int(p.cols) in [2, 5]:
				n = mini(n, 3)  # so are ×2 and ×5
		"div":
			var tot: int = p.total
			n = 1 + int(tot > 12) + int(tot > 25) + int(tot > 40) + int(tot > 60)
			if int(p.t) in [1, 2, 5, 10]:
				n = mini(n, 3)
		"add":
			var a: int = p.a
			var b: int = p.b
			var crosses := a % 10 + b % 10 >= 10
			if a + b <= 10:
				n = 1
			elif a + b <= 20:
				n = 2 + int(crosses and a < 10 and b < 10)
			else:
				n = 3 + int(crosses) + int(a >= 10 and b >= 10)
		"sub":
			var a: int = p.a
			var b: int = p.b
			var borrows := a % 10 < b % 10
			if a <= 10:
				n = 1
			elif a <= 20:
				n = 2 + int(borrows)
			else:
				n = 3 + int(borrows) + int(b >= 10)
	if p.has("story"):
		n += 1
	return clampi(n, SEEDS_MIN, SEEDS_MAX)


## The saved stats for a problem, both ways round for times tables (3 x 7 and 7 x 3).
func _stats_for(p: Dictionary) -> Array:
	var keys: Array = [p.key]
	if p.op == "mul":
		keys.append("mul:%d:%d" % [p.cols, p.rows])
	var out: Array = []
	for k: String in keys:
		if data.stats.has(k):
			out.append(data.stats[k])
	return out


## Whether she has ever had this problem down (quick and right FLUENT_RUN times running).
## It sticks, so missing one on purpose doesn't make it worth more again.
func mastered(p: Dictionary) -> bool:
	return _stats_for(p).any(func(st: Dictionary) -> bool:
		return bool(st.get("known", false)) or int(st.get("fast", 0)) >= FLUENT_RUN)


## Seeds she gets for answering p now. Ask before record(), which changes the answer.
func seeds_due(p: Dictionary, first_try: bool) -> int:
	if mastered(p):
		return MASTERED_SEEDS
	var n := seeds_for(p)
	if not first_try:
		return n
	# Big adding and taking away hardly ever repeats, so "new" only counts for basic facts.
	var fact: bool = p.op in ["mul", "div"] or maxi(int(p.get("a", 0)), int(p.answer)) <= 20
	var is_new := fact and not _stats_for(p).any(func(st: Dictionary) -> bool: return int(st.right) > 0)
	return n + NEW_BONUS if is_new else n


## Call once per problem with whether she got it on the first try.
## wrong: the wrong answers she picked first; secs: how long it took.
func record(p: Dictionary, first_try: bool, wrong: Array = [], secs := 0.0) -> void:
	var entry := {"d": int(Time.get_unix_time_from_system()), "k": p.key, "ok": first_try,
		"s": snappedf(secs, 0.1)}
	if not wrong.is_empty():
		entry.w = wrong.duplicate()
	if p.has("story"):
		entry.st = true
	data.log.append(entry)
	while data.log.size() > LOG_MAX:
		data.log.pop_front()
	var key: String = p.key
	var st: Dictionary = data.stats.get(key, {"right": 0, "wrong": 0, "streak": 0})
	if first_try and secs > 0.0 and secs <= FLUENT_SECS:
		st.fast = int(st.get("fast", 0)) + 1
	elif not (first_try and p.has("story")):
		st.fast = 0  # a story takes longer to read, so a slow right answer there doesn't count against her
	if int(st.fast if st.has("fast") else 0) >= FLUENT_RUN:
		st.known = true
	if first_try:
		st.right = int(st.right) + 1
		st.streak = int(st.streak) + 1
		data.missed.erase(key)
	else:
		st.wrong = int(st.wrong) + 1
		st.streak = 0
		if not data.missed.has(key):
			data.missed.append(key)
		while data.missed.size() > 20:
			data.missed.pop_front()
	data.stats[key] = st
	data.solved = int(data.solved) + 1
	if p.has("story"):
		# Stories are harder: they set how many stories come up, not the skill level.
		var recent: Array = data.adapt.story.recent
		recent.append(first_try)
		while recent.size() > ADAPT_WINDOW:
			recent.pop_front()
	else:
		_adapt(p.op, first_try)


## Call when a round ends, for the grown-ups' report.
func log_round(mode: String, right: int, n: int, secs: float) -> void:
	data.rounds_log.append({"d": int(Time.get_unix_time_from_system()), "m": mode, "r": right,
		"n": n, "s": roundi(secs)})
	while data.rounds_log.size() > 400:
		data.rounds_log.pop_front()


func _adapt(skill: String, first_try: bool) -> void:
	if not data.adapt.has(skill):
		return
	var a: Dictionary = data.adapt[skill]
	var recent: Array = a.recent
	recent.append(first_try)
	while recent.size() > ADAPT_WINDOW:
		recent.pop_front()
	if not data.settings.auto_level or recent.size() < ADAPT_MIN:
		return
	var right := recent.count(true)
	var acc := float(right) / recent.size()
	var top := (MUL_LADDER.size() if skill == "mul" else (DIV_LADDER.size() if skill == "div" else RANGE_LADDER.size())) - 1
	var level := int(a.level)
	if acc >= ADAPT_UP and level < top:
		a.level = level + 1
	elif acc < ADAPT_DOWN and level > 0:
		a.level = level - 1
	else:
		return
	recent.clear()
	apply_levels()


## Writes the adaptive levels into the practice settings (when auto is on).
func apply_levels() -> void:
	if not data.settings.auto_level:
		return
	var rung: Array = MUL_LADDER[clampi(int(data.adapt.mul.level), 0, MUL_LADDER.size() - 1)]
	data.settings.tables = (rung[0] as Array).duplicate()
	data.settings.max_factor = rung[1]
	data.settings.add_max = RANGE_LADDER[clampi(int(data.adapt.add.level), 0, RANGE_LADDER.size() - 1)]
	data.settings.sub_max = RANGE_LADDER[clampi(int(data.adapt.sub.level), 0, RANGE_LADDER.size() - 1)]
	data.settings.div_max = DIV_LADDER[clampi(int(data.adapt.div.level), 0, DIV_LADDER.size() - 1)]


## When a grown-up turns auto back on, carry on from whatever they had set.
func levels_from_settings() -> void:
	var mul := 0
	for i in MUL_LADDER.size():
		var ok := int(MUL_LADDER[i][1]) <= int(data.settings.max_factor)
		for t in MUL_LADDER[i][0]:
			if not data.settings.tables.has(t):
				ok = false
		if ok:
			mul = i
	data.adapt.mul.level = mul
	for skill in ["add", "sub"]:
		var top: int = int(data.settings.get(skill + "_max", 20))
		var lv := 0
		for i in RANGE_LADDER.size():
			if RANGE_LADDER[i] <= top:
				lv = i
		data.adapt[skill].level = lv
		data.adapt[skill].recent = []
	data.adapt.mul.recent = []
	var dv := 0
	for i in DIV_LADDER.size():
		if DIV_LADDER[i] <= int(data.settings.get("div_max", DIV_LADDER[0])):
			dv = i
	data.adapt.div.level = dv
	data.adapt.div.recent = []


## Whether she knows t x f (or f x t) fluently: right, quickly, FLUENT_RUN times in a row.
func fact_fluent(t: int, f: int) -> bool:
	for key in ["mul:%d:%d" % [t, f], "mul:%d:%d" % [f, t]]:
		var st: Dictionary = data.stats.get(key, {})
		if int(st.get("fast", 0)) >= FLUENT_RUN:
			return true
	return false


## How many of a table's facts (x1 to x12) she knows fluently.
func table_fluent(t: int) -> int:
	var n := 0
	for f in range(1, CHAMP_TOP + 1):
		if fact_fluent(t, f):
			n += 1
	return n


## 0-3 stars for a times table: a star for every 4 of its 12 facts she knows fluently.
## 3 stars opens its Challenge.
func table_stars(t: int) -> int:
	return floori(table_fluent(t) / 4.0)


func is_champion(t: int) -> bool:
	return data.champ.has(str(t))


func challenge_ready(t: int) -> bool:
	return CHAMP_TABLES.has(t) and table_stars(t) >= 3 and not is_champion(t)


func make_champion(t: int) -> void:
	data.champ[str(t)] = int(Time.get_unix_time_from_system())


## Older saves had no fast streaks, or lost them to slow story answers: replay her answer
## log to work them out. Never takes progress away.
func _rebuild_fluency() -> void:
	var fast := {}
	for e: Dictionary in data.log:
		var key: String = e.get("k", "")
		if not key.begins_with("mul:"):
			continue
		var ok := bool(e.get("ok", false))
		var secs := float(e.get("s", 0.0))
		if ok and secs > 0.0 and secs <= FLUENT_SECS:
			fast[key] = int(fast.get(key, 0)) + 1
		elif not (ok and e.get("st", false)):
			fast[key] = 0
	for key: String in fast:
		var st: Dictionary = data.stats.get(key, {"right": 0, "wrong": 0, "streak": 0})
		st.fast = maxi(int(st.get("fast", 0)), int(fast[key]))
		data.stats[key] = st


# ---------------------------------------------------------------- speech
# Every spoken line is a recording in assets/voice/, made ahead of time by
# tools/make_voice.py, so it sounds the same on every device. A line's file name
# comes from its text (voice_key). Lines with no recording of their own (for example
# 47 + 38) are stitched together from pieces: numbers and the words between them.

const VOICE_DIR := "res://assets/voice/"
const LINE_GAP := 0.18  # pause between separate lines, seconds

var _voice_player: AudioStreamPlayer
var _voice_queue: Array = []  # [{stream, gap}]
var _voice_cache: Dictionary = {}


## File key for a line of speech (must match tools/voice_lines.gd).
static func voice_key(text: String) -> String:
	var t := text.strip_edges().to_lower()
	while "  " in t:
		t = t.replace("  ", " ")
	return t.md5_text().substr(0, 16)


## Splits a line into numbers and the word runs between them.
static func voice_chunks(text: String) -> Array:
	var out: Array = []
	var re := RegEx.create_from_string("\\d+")
	var pos := 0
	for m in re.search_all(text):
		_add_chunk(out, text.substr(pos, m.get_start() - pos))
		out.append(m.get_string())
		pos = m.get_end()
	_add_chunk(out, text.substr(pos))
	return out


static func _add_chunk(out: Array, piece: String) -> void:
	var p := piece.strip_edges()
	# Skip bits that are only punctuation.
	if RegEx.create_from_string("[a-zA-Z]").search(p) != null:
		out.append(p)


func _voice_clip(text: String) -> AudioStream:
	var key := voice_key(text)
	if _voice_cache.has(key):
		return _voice_cache[key]
	var path := VOICE_DIR + key + ".ogg"
	var clip: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_voice_cache[key] = clip
	return clip


## Speaks one line, or a list of lines one after another. Interrupts what was playing.
## force: speak even when "Read aloud" is off (for buttons she taps to hear something).
func say(lines: Variant, force := false) -> void:
	if (not data.settings.voice and not force) or test_mode:
		return
	_voice_queue.clear()
	_voice_player.stop()
	var list: Array = lines if lines is Array else [lines]
	for line: String in list:
		var whole := _voice_clip(line)
		if whole:
			_voice_queue.append({"stream": whole, "gap": LINE_GAP})
			continue
		for piece in voice_chunks(line):
			var c := _voice_clip(piece)
			if c:
				_voice_queue.append({"stream": c, "gap": 0.02})
	_voice_next()


func _voice_next() -> void:
	if _voice_queue.is_empty() or _voice_player.playing:
		return
	var item: Dictionary = _voice_queue.pop_front()
	_voice_player.stream = item.stream
	_voice_player.play()
	_voice_player.set_meta("gap", item.gap)


func _on_voice_finished() -> void:
	var gap: float = _voice_player.get_meta("gap", 0.0)
	if gap > 0.03:
		await get_tree().create_timer(gap).timeout
	_voice_next()


# ---- The game's lines. Kept here so tools/voice_lines.gd can list them all.

const SAMPLE_LINE := "Hi! Let's grow a garden. 3 rows of 4 is 12!"
const COUNT_TOGETHER := "Let's count together!"
const SO_WHAT := "So, what's the answer?"
const CAT_SCENERY_LOCKED := "Finish a picture to unlock new scenery!"
const SHARE_TOGETHER := "Let's share them out together!"
const OUT_OF_SEEDS := "Out of seeds! Tap Grow Seeds to get more."
const START_OVER := "Start this picture over? You'll get all your seeds back!"
const STARTED_OVER := "All your seeds are back! Let's plant it again!"
const DIG_DONE := "This picture is finished! You can still move things around."
const SIZE_WORDS := ["Small", "Medium", "Big", "Giant"]

# Biscuit's lines.
const CAT_HELLO := "Hi, I'm Biscuit! Let's grow a beautiful garden together!"
const CAT_TAP_ME := "Tap me any time to see my things!"
const CAT_MY_THINGS := "Here are all my things! Tap one to try it."
const CAT_LOCKED := "Keep growing seeds to unlock this one!"
const CAT_LEVEL_UP := "Level up!"
const CAT_PLAN := "Plant flowers where the sparkles are!"
const CAT_PICTURE_DONE := "We did it! High five!"
const CAT_STORY_LOCKED := "Keep growing seeds to unlock story problems!"
const CAT_SHOW_ME := "Here's a picture to help!"
const CAT_CHEEKY := "Stop being cheeky!"
const COL_LINE_UP := "Let's line them up! Tens under tens, and ones under ones."
const COL_MAKE_TEN := "That's 10 or more, so 10 ones make a new ten!"
const CAT_MENU := ["What shall we grow today?", "Let's grow some seeds!", "Pick a game, and I'll help you!"]
const CAT_TRY := ["Good try!", "That's okay!", "Oops! No worries."]
const CAT_STREAK := {3: "You're on a roll!", 6: "Six in a row! You're a superstar!"}
const CAT_PLANT := ["Ooh, pretty!", "Lovely!", "What a beauty!", "I love those colors!",
	"Your garden looks wonderful!", "Purrfect!"]


static func line_mul(rows: int, cols: int) -> String:
	return "%d rows of %d. What is %d times %d?" % [rows, cols, rows, cols]


static func line_add(a: int, b: int) -> String:
	return "%d bees, and %d more bees fly in. What is %d plus %d?" % [a, b, a, b]


static func line_sub(a: int, b: int) -> String:
	return "%d carrots. Bunny eats %d. What is %d minus %d?" % [a, b, a, b]


static func line_div_share(n: int, t: int) -> String:
	return "%d strawberries, shared by %d friends. What is %d divided by %d?" % [n, t, n, t]


static func line_div_group(n: int, t: int) -> String:
	return "%d strawberries, %d in each basket. How many baskets? What is %d divided by %d?" % [n, t, n, t]


static func line_div_missing(t: int, n: int) -> String:
	return "%d plates, and %d strawberries in all. %d times what makes %d?" % [t, n, t, n]


static func line_new_scenery(name: String) -> String:
	return "New scenery! Welcome to %s!" % name


static func line_answer(p: Dictionary) -> String:
	match p.op:
		"div":
			if p.get("style", "") == "missing":
				return "%d times %d equals %d! So %d divided by %d is %d." % [p.t, p.q, p.total, p.total, p.t, p.q]
			return "%d divided by %d equals %d! Because %d times %d is %d." % [p.total, p.t, p.q, p.t, p.q, p.total]
		"mul": return "%d times %d equals %d!" % [p.rows, p.cols, p.answer]
		"add": return "%d plus %d equals %d!" % [p.a, p.b, p.answer]
		_: return "%d minus %d equals %d!" % [p.a, p.b, p.answer]


static func line_first_try(right: int, n: int) -> String:
	if right == n:
		return "You got all %d right on the first try!" % n
	return "You got %d out of %d right on the first try!" % [right, n]


# Column steps (said in pieces: numbers plus the words between them).
static func line_col_ones_add(a: int, b: int, s: int) -> String:
	return "Ones first. %d plus %d is %d." % [a, b, s]


static func line_col_write_carry(d: int) -> String:
	return "Write the %d, and carry the 1 to the tens." % d


static func line_col_write(d: int) -> String:
	return "Write the %d." % d


static func line_col_tens_add(carry: bool, a: int, b: int, s: int) -> String:
	if carry:
		return "Now the tens. 1 plus %d plus %d is %d." % [a, b, s]
	return "Now the tens. %d plus %d is %d." % [a, b, s]


static func line_col_borrow(a: int, b: int) -> String:
	return "Ones first. %d take away %d? %d is smaller, so we borrow a ten!" % [a, b, a]


static func line_col_ones_sub(a: int, b: int, r: int) -> String:
	return "Ones: %d take away %d is %d." % [a, b, r]


static func line_col_tens_sub(a: int, b: int, r: int) -> String:
	return "Now the tens. %d take away %d is %d." % [a, b, r]


static func line_start_at(n: int) -> String:
	return "Start at %d" % n


static func line_challenge_start(t: int) -> String:
	return "It's the %d times table challenge! Get all 12 right on the first try!" % t


static func line_challenge_close(right: int) -> String:
	return "So close! You got %d out of 12. Keep practicing, and try again!" % right


static func line_champion(t: int) -> String:
	return "You're a %d times table champion!" % t


const CAT_NEW_OUTFIT := "Look at my new outfit!"


static func line_seeds(n: int) -> String:
	return "You grew %d seeds!" % n


static func line_unlocked_item(name: String) -> String:
	return "And you unlocked the %s!" % name


static func line_locked_table(n: int) -> String:
	return "Keep growing to unlock times %d!" % n


static func line_picture_start(name: String) -> String:
	return "Let's make a %s! Color it in with flowers. Tap inside the dotted lines." % name


## "the Heart", but "The Starry Night" and "Mondrian's Colors" as they are.
static func the(name: String) -> String:
	if name.begins_with("The ") or "'s " in name:
		return name
	return "the " + name


static func line_picture_done(name: String) -> String:
	return "You finished %s! It looks beautiful!" % the(name)


static func line_pbn_start(name: String) -> String:
	return "Let's paint %s by numbers! Tap a number in the key to pick its flower." % the(name)


static func line_picture_unlocked(name: String) -> String:
	return "You unlocked %s picture!" % the(name)


# ---------------------------------------------------------------- sound

func play(name: String, pitch := 1.0) -> void:
	if not data.settings.sound or not _sounds.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sounds[name]
			p.pitch_scale = pitch
			p.play()
			return


func _build_sounds() -> void:
	_sounds.pop = _synth([[520.0, 0.07, 980.0]], 0.5)
	_sounds.tap = _synth([[700.0, 0.05]], 0.35)
	_sounds.plant = _synth([[392.0, 0.06], [784.0, 0.12]], 0.5)
	_sounds.correct = _synth([[523.3, 0.09], [659.3, 0.09], [784.0, 0.09], [1046.5, 0.28]], 0.5)
	_sounds.again = _synth([[392.0, 0.12], [330.0, 0.2]], 0.35)
	_sounds.tick = _synth([[880.0, 0.12]], 0.45)
	_sounds.unlock = _synth([[523.3, 0.1], [659.3, 0.1], [784.0, 0.1], [659.3, 0.1],
		[784.0, 0.1], [1046.5, 0.4]], 0.5)
	_sounds.remove = _synth([[600.0, 0.1, 250.0]], 0.4)
	_sounds.water = _noise(0.25)
	_sounds.drumroll = _drumroll(1.6)
	_sounds.boom = _boom(0.6)
	_sounds.fanfare = _synth([[523.3, 0.13], [523.3, 0.13], [523.3, 0.13], [698.5, 0.5], [880.0, 0.16],
		[784.0, 0.16], [1046.5, 0.8]], 0.55)


## A snare roll that speeds up and gets louder, then a crash.
func _drumroll(dur: float) -> AudioStreamWAV:
	var rate := 22050
	var bytes := PackedByteArray()
	var total := int((dur + 0.6) * rate)
	var next_hit := 0.0
	var hit_at := -1.0
	for i in total:
		var t := float(i) / rate
		var v := 0.0
		if t < dur:
			if t >= next_hit:
				hit_at = t
				next_hit = t + lerpf(0.085, 0.028, t / dur)
			var since := t - hit_at
			v = _rng.randf_range(-1.0, 1.0) * exp(-since * 60.0) * lerpf(0.25, 0.75, t / dur)
		else:
			v = _rng.randf_range(-1.0, 1.0) * exp(-(t - dur) * 5.0) * 0.6
		var n := int(clampf(v, -1.0, 1.0) * 26000.0)
		bytes.append(n & 0xff)
		bytes.append((n >> 8) & 0xff)
	return _wav(bytes, rate)


## A firework: a soft low thump with a crackle.
func _boom(dur: float) -> AudioStreamWAV:
	var rate := 22050
	var bytes := PackedByteArray()
	var count := int(dur * rate)
	var last := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / rate
		last = lerpf(last, _rng.randf_range(-1.0, 1.0), 0.08)
		phase += TAU * lerpf(110.0, 40.0, t / dur) / rate
		var crackle := _rng.randf_range(-1.0, 1.0) * 0.3 if _rng.randf() < 0.02 else 0.0
		var v := (last * 2.2 + sin(phase) * 0.5) * exp(-t * 7.0) + crackle * exp(-t * 3.0)
		var n := int(clampf(v, -1.0, 1.0) * 26000.0)
		bytes.append(n & 0xff)
		bytes.append((n >> 8) & 0xff)
	return _wav(bytes, rate)


## notes: [[freq, seconds, optional end_freq], ...] played one after another.
func _synth(notes: Array, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var bytes := PackedByteArray()
	for n in notes:
		var f0: float = n[0]
		var dur: float = n[1]
		var f1: float = n[2] if n.size() > 2 else f0
		var count := int(dur * rate)
		var phase := 0.0
		for i in count:
			var t := float(i) / rate
			var k := float(i) / count
			var f := lerpf(f0, f1, k)
			phase += TAU * f / rate
			var env := minf(1.0, t * 200.0) * exp(-k * 3.0)
			var s := (sin(phase) + 0.25 * sin(phase * 2.0) + 0.1 * sin(phase * 3.0)) * env * vol
			var v := int(clampf(s, -1.0, 1.0) * 32000.0)
			bytes.append(v & 0xff)
			bytes.append((v >> 8) & 0xff)
	return _wav(bytes, rate)


func _noise(dur: float) -> AudioStreamWAV:
	var rate := 22050
	var bytes := PackedByteArray()
	var count := int(dur * rate)
	var last := 0.0
	for i in count:
		var k := float(i) / count
		last = lerpf(last, _rng.randf_range(-1.0, 1.0), 0.25)  # soft, splashy
		var v := int(last * 9000.0 * sin(PI * k))
		bytes.append(v & 0xff)
		bytes.append((v >> 8) & 0xff)
	return _wav(bytes, rate)


func _wav(bytes: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	return w


# ---------------------------------------------------------------- UI helpers

func _build_theme() -> void:
	theme = Theme.new()
	# Fredoka: a round, friendly font (SIL Open Font License, see assets/fonts/OFL.txt).
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Fredoka.ttf")
	var ts := TextServerManager.get_primary_interface()
	fv.variation_opentype = {ts.name_to_tag("wght"): 600}
	theme.default_font = fv
	theme.default_font_size = 30


func rand() -> RandomNumberGenerator:
	return _rng


## Screen units per pixel in the UI frames: the same chunky pixel size as the sprites.
const UI_PIXEL := 2
var _frames := {}


## A pixel-art box: stepped rounded corners, a dark outline, an optional border band,
## a highlight along the top, an optional darker "lip" along the bottom and a soft
## shadow underneath. Sizes are in screen units, like StyleBoxFlat's.
func style(col: Color, radius := 28, border := 0, border_col := Color.WHITE, shadow := 6,
		lip := 0, lip_col := Color(0, 0, 0, 0)) -> StyleBoxTexture:
	var key := "%s|%d|%d|%s|%d|%d|%s" % [col.to_html(), radius, border, border_col.to_html(), shadow, lip, lip_col.to_html()]
	if not _frames.has(key):
		_frames[key] = _pixel_frame(col, radius, border, border_col, shadow, lip, lip_col)
	var tex: ImageTexture = _frames[key][0]
	var m: Array = _frames[key][1]
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = m[0]
	s.texture_margin_right = m[0]
	s.texture_margin_top = m[0]
	s.texture_margin_bottom = m[1]
	s.expand_margin_bottom = m[2]
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.set_meta("bg_color", col)
	return s


func _pixel_frame(col: Color, radius: int, border: int, border_col: Color, shadow: int,
		lip: int, lip_col: Color) -> Array:
	var P := UI_PIXEL
	var r := clampi(roundi(radius / (P * 1.6)), 1, 12)
	var bw := maxi(1, roundi(border / float(P))) if border > 0 else 0
	var lw := maxi(1, roundi(lip / float(P))) if lip > 0 else 0
	var sh := maxi(1, roundi(shadow / (P * 2.0))) if shadow > 0 else 0
	var m := maxi(r, bw + 2)
	var w := 2 * m + 1
	var hb := 2 * m + 1 + lw
	var img := Image.create(w, hb + sh, false, Image.FORMAT_RGBA8)
	var edge_src := border_col if border > 0 else col
	var outline := Color(edge_src.darkened(0.42), maxf(edge_src.a, col.a))
	var lipc := lip_col if lip_col.a > 0.0 else col.darkened(0.28)
	var shade := Color(0.35, 0.22, 0.1, 0.22)
	for y in hb + sh:
		for x in w:
			var d := _frame_depth(x, y, w, hb, r)
			if d < 0.0:
				if sh > 0 and _frame_depth(x, y - sh, w, hb, r) >= 0.0:
					img.set_pixel(x, y, shade)
				continue
			var c := col
			if d < 1.0:
				c = outline
			elif d < 1.0 + bw:
				c = border_col
			elif lw > 0 and _frame_depth(x, y + lw, w, hb, r) < 1.0 + bw:
				c = lipc
			elif d < 2.0 + bw and y < hb / 2:
				c = Color(col.lightened(0.35), col.a)
			img.set_pixel(x, y, c)
	img.resize(w * P, (hb + sh) * P, Image.INTERPOLATE_NEAREST)
	return [ImageTexture.create_from_image(img), [m * P, (m + lw + sh) * P, sh * P]]


## How far pixel (x, y) is inside a w x h box with corner radius r (negative: outside).
func _frame_depth(x: int, y: int, w: int, h: int, r: int) -> float:
	if y < 0 or y >= h:
		return -1.0
	var px := x + 0.5
	var py := y + 0.5
	var qx := clampf(px, r, w - r)
	var qy := clampf(py, r, h - r)
	var corner := Vector2(px - qx, py - qy).length()
	if corner > 0.0:
		return r - corner
	return minf(minf(px, w - px), minf(py, h - py))


## A big, friendly, rounded button.
func button(text: String, col: Color, font_size := 34, min_size := Vector2(0, 0)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.7))
	b.add_theme_color_override("font_outline_color", col.darkened(0.42))
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_stylebox_override("normal", chunky(col))
	b.add_theme_stylebox_override("hover", chunky(col.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", chunky(col.darkened(0.06), true))
	b.add_theme_stylebox_override("disabled", chunky(col.lerp(Color(0.78, 0.78, 0.76), 0.7)))
	return b


## A chunky pixel button with a darker "lip" underneath; pressed, the face sinks down.
func chunky(col: Color, pressed := false, radius := 30) -> StyleBoxTexture:
	var s := style(col, radius, 0, Color.WHITE, 2 if pressed else 4, 2 if pressed else 8)
	s.content_margin_top = 10 if pressed else 6
	s.content_margin_bottom = 4 if pressed else 8
	return s


func label(text: String, size := 34, col := Color.WHITE, outline := Color(0.18, 0.3, 0.45)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", maxi(4, size / 5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Squash-and-stretch "boing" on any control or node2d.
func boing(node: CanvasItem, amount := 0.2) -> void:
	if node is Control:
		node.pivot_offset = node.size / 2.0
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(1.0 + amount, 1.0 - amount * 0.6), 0.08)
	tw.tween_property(node, "scale", Vector2(1.0 - amount * 0.4, 1.0 + amount * 0.3), 0.08)
	tw.tween_property(node, "scale", Vector2.ONE, 0.12)


func wobble(node: Control) -> void:
	var x := node.position.x
	var tw := node.create_tween()
	for i in 3:
		tw.tween_property(node, "position:x", x + 10, 0.05)
		tw.tween_property(node, "position:x", x - 10, 0.05)
	tw.tween_property(node, "position:x", x, 0.05)


## Anchors `c` with a layout preset, then puts it at `offset` (relative to that anchor)
## with the given size. Use size.x = 0 with a *_WIDE preset to stretch across.
func place(c: Control, preset: Control.LayoutPreset, offset: Vector2, sz: Vector2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = offset.x
	c.offset_top = offset.y
	c.offset_right = offset.x + sz.x
	c.offset_bottom = offset.y + sz.y
