extends Control
## The party for becoming a times-table champion: a drumroll, the table's number, a
## fanfare and fireworks, then Biscuit spins round into her new champion outfit.
## Emits done when she taps Hooray.

signal done

var table := 2
var t := 0.0
var _sparks: Array = []  # firework bits: {p, v, life, max, col}
var _confetti: Array = []  # {p, v, rot, spin, col, size}
var _next_burst := 1.7
var _cat: CatView
var _title: Label
var _sub: Label
var _name: Label
var _hooray: Button
var _outfit: Dictionary
var _rng := RandomNumberGenerator.new()

const COLORS := [Color("#ff5e7e"), Color("#ffd23f"), Color("#4cd4ff"), Color("#9b5de5"), Color("#2ee59d"),
	Color("#ff9f43"), Color("#ffffff")]


static func make(for_table: int) -> Control:
	var party: Control = load("res://scripts/champion_party.gd").new()
	party.table = for_table
	return party


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_outfit = Cat.champ(Cat.champ_id(table))

	_title = Game.label("×%d" % table, 200, Color("#ffd23f"), Color("#7a3e00"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.place(_title, Control.PRESET_CENTER_TOP, Vector2(-400, 40), Vector2(800, 240))
	_title.pivot_offset = Vector2(400, 120)
	_title.scale = Vector2.ZERO
	add_child(_title)

	_sub = Game.label("Times Table Champion!", 64, Color.WHITE, Color("#c2185b"))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.place(_sub, Control.PRESET_CENTER_TOP, Vector2(-500, 250), Vector2(1000, 90))
	_sub.modulate.a = 0.0
	add_child(_sub)

	_cat = CatView.make(1.9)
	Game.place(_cat, Control.PRESET_CENTER_BOTTOM, Vector2(-180, -432), Vector2(360, 300))
	_cat.pivot_offset = Vector2(180, 300)
	_cat.modulate.a = 0.0
	add_child(_cat)

	_name = Game.label(_outfit.name + "!", 52, Color("#fff4a3"), Color("#6a1b9a"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.place(_name, Control.PRESET_CENTER_BOTTOM, Vector2(-450, -138), Vector2(900, 64))
	_name.modulate.a = 0.0
	add_child(_name)

	_hooray = Game.button("Hooray!", Color("#ff7a59"), 40, Vector2(260, 86))
	Game.place(_hooray, Control.PRESET_CENTER_BOTTOM, Vector2(-130, -78), Vector2(260, 70))
	_hooray.visible = false
	_hooray.pressed.connect(func() -> void:
		Game.play("tap")
		done.emit())
	add_child(_hooray)

	_run()


func _run() -> void:
	# The drumroll while the number grows.
	Game.play("drumroll")
	var tw := create_tween()
	tw.tween_property(_title, "scale", Vector2(0.75, 0.75), 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_title, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.2)
	await _wait(1.65)
	Game.play("fanfare")
	Game.play("boom")
	for k in 3:
		_burst(Vector2(_rng.randf_range(150, size.x - 150), _rng.randf_range(90, 330)))
	_rain_confetti(120)
	create_tween().tween_property(_sub, "modulate:a", 1.0, 0.4)
	Game.say(Game.line_champion(table))
	# Biscuit comes out cheering.
	await _wait(1.0)
	var c := create_tween()
	c.tween_property(_cat, "modulate:a", 1.0, 0.4)
	_cat.react("cheer", 3.4)
	await _wait(3.2)
	# A spin, and she's wearing her new outfit.
	Game.play("pop")
	var spin := create_tween()
	spin.tween_property(_cat, "scale:x", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	await spin.finished
	Game.cat_put_on(Cat.champ_id(table))
	for k in 24:
		var a := TAU * k / 24.0
		_sparks.append({"p": _cat.position + Vector2(180, 160), "v": Vector2(cos(a), sin(a)) * _rng.randf_range(160, 320),
			"life": 1.1, "max": 1.1, "col": Color("#ffd23f") if k % 2 == 0 else Color.WHITE})
	var back := create_tween()
	back.tween_property(_cat, "scale:x", 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.play("unlock")
	_cat.react("happy", 2.5)
	_name.scale = Vector2(0.5, 0.5)
	_name.pivot_offset = Vector2(450, 35)
	var nt := create_tween().set_parallel()
	nt.tween_property(_sub, "modulate:a", 0.0, 0.3)  # her speech bubble goes there
	nt.tween_property(_name, "modulate:a", 1.0, 0.3)
	nt.tween_property(_name, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.say([Game.CAT_NEW_OUTFIT, _outfit.says])
	_cat.bubble(_outfit.says, 6.0)
	_rain_confetti(80)
	await _wait(2.0)
	_hooray.visible = true
	Game.boing(_hooray, 0.3)


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _burst(at: Vector2) -> void:
	var col: Color = COLORS[_rng.randi_range(0, COLORS.size() - 2)]
	var col2: Color = COLORS[_rng.randi_range(0, COLORS.size() - 1)]
	for k in 36:
		var a := TAU * k / 36.0 + _rng.randf_range(-0.05, 0.05)
		var sp := _rng.randf_range(140, 300)
		_sparks.append({"p": at, "v": Vector2(cos(a), sin(a)) * sp, "life": 1.4, "max": 1.4,
			"col": col if k % 3 != 0 else col2})


func _rain_confetti(n: int) -> void:
	for k in n:
		_confetti.append({"p": Vector2(_rng.randf_range(0, size.x), _rng.randf_range(-400, -10)),
			"v": Vector2(_rng.randf_range(-40, 40), _rng.randf_range(140, 260)),
			"rot": _rng.randf_range(0, TAU), "spin": _rng.randf_range(-6, 6),
			"col": COLORS[_rng.randi_range(0, COLORS.size() - 1)], "size": _rng.randf_range(8, 15)})


func _process(delta: float) -> void:
	t += delta
	if t > _next_burst and t < 11.0:
		_next_burst = t + _rng.randf_range(0.45, 0.9)
		_burst(Vector2(_rng.randf_range(120, size.x - 120), _rng.randf_range(70, 300)))
		Game.play("boom", _rng.randf_range(0.8, 1.3))
	for sp: Dictionary in _sparks:
		sp.v = sp.v * (1.0 - 1.6 * delta) + Vector2(0, 120) * delta
		sp.p += sp.v * delta
		sp.life -= delta
	_sparks = _sparks.filter(func(sp: Dictionary) -> bool: return sp.life > 0.0)
	for c: Dictionary in _confetti:
		c.p += c.v * delta + Vector2(sin(t * 3 + c.rot) * 30 * delta, 0)
		c.rot += c.spin * delta
	_confetti = _confetti.filter(func(c: Dictionary) -> bool: return c.p.y < size.y + 30)
	queue_redraw()


func _draw() -> void:
	# A night sky that glows warmer as the party starts.
	var glow := clampf((t - 1.4) / 0.6, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.2, 0.9).lerp(Color(0.25, 0.08, 0.35, 0.92), glow))
	# Light rays behind the number.
	var c := Vector2(size.x / 2, 160)
	for k in 14:
		var a := t * 0.25 + TAU * k / 14.0
		var w := 0.09
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - w), sin(a - w)) * 1400,
			c + Vector2(cos(a + w), sin(a + w)) * 1400]), Color(1, 0.85, 0.3, 0.07 * glow))
	for sp: Dictionary in _sparks:
		var f: float = sp.life / sp.max
		var col: Color = sp.col
		col.a = f
		draw_circle(sp.p, 2.0 + 3.5 * f, col)
	for cf: Dictionary in _confetti:
		draw_set_transform(cf.p, cf.rot, Vector2(1.0, absf(sin(t * 4 + cf.rot)) * 0.8 + 0.2))
		var sz: float = cf.size
		draw_rect(Rect2(-sz / 2, -sz / 4, sz, sz / 2), cf.col)
	draw_set_transform(Vector2.ZERO)
