class_name Critters
extends Control
## The scene's critters she can tap (from Scenery.props): tap one and it hops, spins,
## wiggles, grows or flies off, with a burst of hearts, stars, notes or the like, and
## Biscuit says something about it. Just for fun: no seeds.
## Two ways to show them:
##   make_spots(feet, k): standing at fixed spots (the menu and title lawn).
##   make_wander(foot_y, k): now and then one ambles along the horizon (the garden).
## Only the critters catch taps; everywhere else taps pass through to the screen below.

signal tapped(info: Dictionary)

const SAY_GAP := 4.0

var k := 1.2
var _feet: Array = []
var _wander_y := -1.0
var _items: Array = []  # {tex, info, x, y, hit_t}
var _parts: Array = []
var _next_walk := 0.0
var _said_t := -99.0
var _theme := ""
var t := 0.0


static func make_spots(feet: Array, scale_k := 1.2) -> Critters:
	var c := Critters.new()
	c._feet = feet
	c.k = scale_k
	return c


static func make_wander(foot_y: float, scale_k := 1.0) -> Critters:
	var c := Critters.new()
	c._wander_y = foot_y
	c.k = scale_k
	c._next_walk = randf_range(3.0, 7.0)
	return c


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_place()


## Stands this scene's critters on their spots (again, when the scene changes).
func _place() -> void:
	_theme = Scenery.current()
	_items.clear()
	if _wander_y >= 0.0:
		return
	var props := Scenery.props(_theme)
	props.shuffle()
	for i in mini(_feet.size(), props.size()):
		var f: Vector2 = _feet[i]
		_items.append({"tex": props[i].tex, "info": props[i].info, "x": f.x, "y": f.y, "hit_t": -99.0})


func _process(delta: float) -> void:
	t += delta
	if Scenery.current() != _theme:
		_place()
	if _wander_y >= 0.0:
		for it in _items:
			if t - float(it.hit_t) > 1.2 or it.info.get("action", "") != "fly":
				it.x -= 34.0 * delta
		_items = _items.filter(func(it: Dictionary) -> bool: return it.x > -120)
		if _items.is_empty() and t >= _next_walk:
			var props := Scenery.props(_theme)
			if not props.is_empty():
				var pick: Dictionary = props[randi() % props.size()]
				_items.append({"tex": pick.tex, "info": pick.info, "x": size.x + 80.0, "y": _wander_y,
					"hit_t": -99.0})
			_next_walk = t + randf_range(16.0, 30.0)
	for q in _parts:
		q.age += delta
		var g := 420.0
		match q.kind:
			"snow", "petals", "leaves":
				g = 60.0
				q.v *= 1.0 - 1.5 * delta
			"bubbles", "notes", "sparkles":
				g = -80.0
				q.v *= 1.0 - 1.8 * delta
		q.v.y += g * delta
		q.p += q.v * delta
		q.r += q.spin * delta
	_parts = _parts.filter(func(q: Dictionary) -> bool: return q.age < q.life)
	queue_redraw()


func _rect(it: Dictionary) -> Rect2:
	var sz: Vector2 = (it.tex as Texture2D).get_size() * k * float(it.info.get("scale", 1.0))
	return Rect2(Vector2(it.x - sz.x / 2, it.y - sz.y), sz)


func _has_point(p: Vector2) -> bool:
	for it in _items:
		if _rect(it).grow(16).has_point(p):
			return true
	return false


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	for i in range(_items.size() - 1, -1, -1):
		var it: Dictionary = _items[i]
		if not _rect(it).grow(16).has_point(e.position):
			continue
		accept_event()
		if t - float(it.hit_t) < 0.6:
			return
		it.hit_t = t
		var r := _rect(it)
		_burst(it.info.get("burst", "stars"), r.get_center() - Vector2(0, r.size.y * 0.15))
		Game.play("pop")
		var line: String = it.info.get("say", "")
		if line != "" and t - _said_t > SAY_GAP:
			Game.say(line)
			_said_t = t
		tapped.emit(it.info)
		return


func _draw() -> void:
	for it in _items:
		var r := _rect(it)
		var foot := Vector2(it.x, r.end.y)
		var dt: float = t - float(it.hit_t)
		var rot := sin(t * 2.2 + float(it.x) * 0.01) * 0.03
		var sc := Vector2.ONE
		var off := Vector2.ZERO
		var alpha := 1.0
		if _wander_y >= 0.0:
			off.y = -absf(sin(t * 5.0)) * 4.0  # a little hop as it walks
		if dt < 3.0:
			match it.info.get("action", "hop"):
				"hop":
					off.y = -absf(sin(dt * 8.0)) * 60.0 * exp(-dt * 2.2)
					var st := sin(dt * 16.0) * 0.16 * exp(-dt * 2.5)
					sc = Vector2(1.0 - st * 0.6, 1.0 + st)
				"spin":
					var kk := clampf(dt / 0.8, 0.0, 1.0)
					rot += TAU * (1.0 - pow(1.0 - kk, 3.0))
					off.y = -sin(kk * PI) * 44.0
					sc = Vector2.ONE * (1.0 + 0.25 * sin(kk * PI))
				"wiggle":
					rot += sin(dt * 24.0) * 0.32 * exp(-dt * 2.6)
				"grow":
					sc = Vector2.ONE * (1.0 + 0.5 * sin(dt * 12.0) * exp(-dt * 3.2))
				"fly":
					if dt < 1.5:
						off = Vector2(dt * 80.0, -dt * dt * 220.0)
						alpha = 1.0 - dt / 1.5
					elif dt < 2.4:
						var sp := 1.0 - exp(-7.0 * (dt - 1.5)) * cos(16.0 * (dt - 1.5))
						sc = Vector2.ONE * sp
		var pivot := foot
		if it.info.get("action", "") == "spin":
			pivot = r.get_center()
		draw_set_transform(pivot + off, rot, sc)
		draw_texture_rect(it.tex, Rect2(r.position - pivot, r.size), false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	_draw_parts()


func _burst(kind: String, at: Vector2) -> void:
	var cols := {"hearts": ["ff6b9a", "ff8fab", "e64980"], "stars": ["ffd43b", "fcc419", "ffe066"],
		"snow": ["ffffff", "f1f8ff"], "notes": ["7950f2", "339af0", "f06595"],
		"bubbles": ["a5d8ff", "d0ebff"], "leaves": ["f08c00", "e8590c", "74b816", "fab005"],
		"sparkles": ["fff3bf", "ffffff", "ffd8a8"], "letters": ["ffffff"], "petals": ["ffc9de", "fcc2d7", "ffffff"]}
	var c: Array = cols.get(kind, cols.stars)
	for i in 16:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		_parts.append({"kind": kind, "p": at, "v": Vector2(cos(a), sin(a)) * randf_range(140.0, 340.0),
			"r": randf() * TAU, "spin": randf_range(-4.0, 4.0), "life": randf_range(1.0, 1.7), "age": 0.0,
			"c": Color(c[randi() % c.size()]), "size": randf_range(0.8, 1.3)})


func _draw_parts() -> void:
	for q in _parts:
		var c: Color = q.c
		c.a *= clampf((q.life - q.age) / 0.4, 0.0, 1.0)
		var s: float = 9.0 * q.size
		draw_set_transform(q.p, q.r)
		match q.kind:
			"hearts":
				draw_circle(Vector2(-s * 0.5, 0), s * 0.55, c)
				draw_circle(Vector2(s * 0.5, 0), s * 0.55, c)
				draw_colored_polygon(PackedVector2Array([Vector2(-s * 1.02, s * 0.15), Vector2(s * 1.02, s * 0.15),
					Vector2(0, s * 1.3)]), c)
			"stars", "sparkles":
				draw_colored_polygon(Art.star_pts(Vector2.ZERO, s * 1.1, s * 0.45), c)
			"snow":
				draw_circle(Vector2.ZERO, s * 0.5, c)
			"bubbles":
				draw_arc(Vector2.ZERO, s * 0.8, 0, TAU, 20, c, 2.5, true)
				draw_circle(Vector2(-s * 0.3, -s * 0.3), s * 0.18, Color(1, 1, 1, c.a))
			"notes":
				draw_circle(Vector2(0, s * 0.6), s * 0.45, c)
				draw_line(Vector2(s * 0.4, s * 0.6), Vector2(s * 0.4, -s * 0.9), c, 3.0)
				draw_line(Vector2(s * 0.4, -s * 0.9), Vector2(s * 1.0, -s * 0.5), c, 3.0)
			"leaves", "petals":
				draw_colored_polygon(PackedVector2Array([Vector2(-s, 0), Vector2(0, -s * 0.5), Vector2(s, 0),
					Vector2(0, s * 0.5)]), c)
			"letters":
				var r := Rect2(-s, -s * 0.65, s * 2, s * 1.3)
				draw_rect(r, c)
				draw_rect(r, Color(0.6, 0.6, 0.65, c.a), false, 1.5)
			_:
				draw_circle(Vector2.ZERO, s * 0.5, c)
		draw_set_transform(Vector2.ZERO)
