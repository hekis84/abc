extends MiniGameBase
## Minispel – "Peshkimi": fiskar med bokstäver simmar förbi. Tryck på fisken med rätt bokstav
## så kastar Arusha ut kroken och drar upp den. Fel fisk simmar iväg igen (ett fel).
## Senare omgångar: fler och snabbare fiskar, gamla stövlar 👢 att undvika.

const WATER_TOP: float = 660.0
const BOAT_Y: float = 590.0
const FISH_W: float = 230.0
const FISH_H: float = 130.0
const FISH_COLORS: Array = ["ff8c42", "ff70a6", "4cc9f0", "9d4edd", "2bb673", "ffbe0b", "e63946"]

var _fish: Array[Control] = []
var _spawn_timer: float = 0.3
var _hooking: bool = false
var _boat: Label
var _line: Line2D
var _bubble_timer: float = 0.0
var _playing: bool = false


func _verb() -> String:
	return "Kap"


func _begin() -> void:
	_make_background(Color("bde0fe"), Color("a2d2ff"))
	# vattnet
	var water: Control = Control.new()
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	water.draw.connect(func() -> void:
		var w: float = water.size.x
		var h: float = water.size.y
		var steps: int = 24
		for i in steps:
			var t: float = float(i) / steps
			var c: Color = Color("48cae4").lerp(Color("023e8a"), t)
			water.draw_rect(Rect2(0, WATER_TOP + (h - WATER_TOP) * t, w, (h - WATER_TOP) / steps + 1.0), c)
		# vågkant
		var pts: PackedVector2Array = PackedVector2Array()
		for x in range(0, int(w) + 40, 40):
			pts.append(Vector2(x, WATER_TOP + sin(x * 0.03) * 10.0))
		water.draw_polyline(pts, Color(1, 1, 1, 0.8), 8.0, true)
		# sand och sjögräs
		water.draw_rect(Rect2(0, h - 90, w, 90), Color("e9c46a"))
		for i in 9:
			var x0: float = 50.0 + i * (w - 100.0) / 8.0
			var tall: float = 120.0 + float((i * 37) % 80)
			var weed: PackedVector2Array = PackedVector2Array([Vector2(x0 - 14, h - 80), Vector2(x0 + 6, h - 80 - tall * 0.5), Vector2(x0 - 4, h - 80 - tall), Vector2(x0 + 16, h - 80 - tall * 0.45), Vector2(x0 + 14, h - 80)])
			water.draw_colored_polygon(weed, Color("2d6a4f") if i % 2 == 0 else Color("40916c")))
	add_child(water)
	move_child(water, 1)
	# Arusha i båten
	_boat = Label.new()
	_boat.text = "🐻"
	_boat.add_theme_font_size_override("font_size", 120)
	_boat.position = Vector2(size.x * 0.5 - 70, BOAT_Y - 150)
	_boat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boat)
	var boat: Label = Label.new()
	boat.text = "⛵"
	boat.add_theme_font_size_override("font_size", 150)
	boat.position = Vector2(size.x * 0.5 - 95, BOAT_Y - 110)
	boat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boat)
	var bob: Tween = create_tween().set_loops()
	bob.tween_property(boat, "position:y", BOAT_Y - 100, 1.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(boat, "position:y", BOAT_Y - 115, 1.2).set_trans(Tween.TRANS_SINE)
	_line = Line2D.new()
	_line.width = 5.0
	_line.default_color = Color(0.15, 0.15, 0.2, 0.9)
	_line.visible = false
	add_child(_line)
	_info.text = "Prek peshkun me shkronjën e duhur! 🎣"
	_playing = true


func _process(delta: float) -> void:
	if not _playing or finished:
		return
	_spawn_timer -= delta
	var max_fish: int = 5 + round_index * 2
	if _spawn_timer <= 0.0 and not _round_pause and _fish.size() < max_fish:
		_spawn_fish()
		_spawn_timer = randf_range(0.7, 1.2) / speed * lerpf(1.0, 0.75, difficulty())
	for f in _fish.duplicate():
		if f.get_meta("hooked", false):
			continue
		var dir: float = float(f.get_meta("dir"))
		f.position.x += dir * float(f.get_meta("speed")) * delta
		f.position.y = float(f.get_meta("base_y")) + sin(Time.get_ticks_msec() / 400.0 + float(f.get_meta("phase"))) * 14.0
		if (dir > 0.0 and f.position.x > size.x + 40.0) or (dir < 0.0 and f.position.x < -FISH_W - 40.0):
			_fish.erase(f)
			f.queue_free()
	_bubble_timer -= delta
	if _bubble_timer <= 0.0:
		_bubble_timer = 0.35
		_bubble()


func _spawn_fish() -> void:
	var item: Dictionary = _pick_item()
	var dir: float = 1.0 if randf() < 0.5 else -1.0
	var lanes: int = 5
	var lane: int = randi() % lanes
	var lane_h: float = (size.y - WATER_TOP - 300.0) / lanes
	var y: float = WATER_TOP + 60.0 + lane * lane_h + randf_range(0, lane_h * 0.4)
	var f: Control = _make_fish(item, dir)
	f.position = Vector2(-FISH_W - 20.0 if dir > 0.0 else size.x + 20.0, y)
	f.set_meta("dir", dir)
	f.set_meta("speed", randf_range(150.0, 260.0) * speed)
	f.set_meta("base_y", y)
	f.set_meta("phase", randf() * TAU)
	add_child(f)
	move_child(f, _line.get_index())
	_fish.append(f)


func _make_fish(item: Dictionary, dir: float) -> Control:
	var kind: String = str(item["kind"])
	var text: String = str(item["text"])
	var f: Control = Control.new()
	f.size = Vector2(FISH_W, FISH_H)
	f.pivot_offset = f.size * 0.5
	f.set_meta("kind", kind)
	f.set_meta("text", text)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	if kind == "obstacle":
		var boot: Label = Label.new()
		boot.text = "👢"
		boot.add_theme_font_size_override("font_size", 110)
		boot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		boot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		boot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(boot)
	else:
		var color: Color = Color(str(FISH_COLORS[absi(text.hash()) % FISH_COLORS.size()]))
		f.draw.connect(func() -> void:
			var cx: float = FISH_W * 0.5
			var cy: float = FISH_H * 0.5
			# stjärt bakom
			var tail_x: float = 18.0 if dir > 0.0 else FISH_W - 18.0
			var body_back: float = 60.0 if dir > 0.0 else FISH_W - 60.0
			f.draw_colored_polygon(PackedVector2Array([Vector2(body_back, cy), Vector2(tail_x, cy - 46), Vector2(tail_x, cy + 46)]), color.darkened(0.2))
			# kropp
			var pts: PackedVector2Array = PackedVector2Array()
			for i in 32:
				var a: float = TAU * i / 32.0
				pts.append(Vector2(cx + (10.0 if dir > 0.0 else -10.0) + cos(a) * 88.0, cy + sin(a) * 56.0))
			f.draw_colored_polygon(pts, color)
			f.draw_polyline(pts + PackedVector2Array([pts[0]]), color.darkened(0.3), 5.0, true)
			# öga
			var eye: Vector2 = Vector2(cx + (66.0 if dir > 0.0 else -66.0), cy - 16.0)
			f.draw_circle(eye, 12.0, Color.WHITE)
			f.draw_circle(eye + Vector2(3.0 * dir, 0), 6.0, Color("1d3557")))
		var l: Label = Label.new()
		l.text = _display(text)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_left = 8.0 if dir > 0.0 else -8.0
		l.offset_right = l.offset_left
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 64 if text.length() > 1 else 72)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", color.darkened(0.5))
		l.add_theme_constant_override("outline_size", 12)
		if _font != null:
			l.add_theme_font_override("font", _font)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(l)
	f.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			tap_fish(f))
	return f


## Kastar kroken mot en fisk (även anropbar från tester).
func tap_fish(f: Control) -> void:
	if _hooking or finished or not is_instance_valid(f) or f.get_meta("hooked", false):
		return
	_hooking = true
	f.set_meta("hooked", true)
	AudioManager.play_sfx("whoosh")
	var rod: Vector2 = _boat.position + Vector2(110, 40)
	var hook_at: Vector2 = f.position + f.size * 0.5
	_line.visible = true
	_line.points = PackedVector2Array([rod, rod])
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void:
		_line.points = PackedVector2Array([rod, rod.lerp(hook_at, v)]), 0.0, 1.0, 0.22)
	tw.tween_callback(_reel.bind(f, rod))


func _reel(f: Control, rod: Vector2) -> void:
	if not is_instance_valid(f):
		_hooking = false
		_line.visible = false
		return
	var at: Vector2 = f.position + f.size * 0.5
	var kind: String = str(f.get_meta("kind"))
	var text: String = str(f.get_meta("text"))
	# rätt bokstav – eller en frukt (bonuspoäng) – dras upp
	var right: bool = (kind == "letter" and text == expected_text()) or kind == "fruit"
	if right:
		# drar upp fisken till båten
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(f):
				f.position = at.lerp(rod, v) - f.size * 0.5
				f.rotation = -0.6 * v
				_line.points = PackedVector2Array([rod, f.position + f.size * 0.5]), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			_line.visible = false
			_hooking = false
			_fish.erase(f)
			if is_instance_valid(f):
				f.queue_free()
			_handle_item(text, kind, rod + Vector2(0, 120))
			if kind == "letter":
				LevelManager.bump_stat("fish"))
	else:
		# fel fisk (eller stövel): kroken släpper, fisken skyndar iväg
		_handle_item(text, kind, at)
		Fx.wiggle(f)
		_line.visible = false
		_hooking = false
		f.set_meta("hooked", false)
		f.set_meta("speed", float(f.get_meta("speed")) * 1.8)


func _on_new_round() -> void:
	for f in _fish:
		var tw: Tween = f.create_tween()
		tw.tween_property(f, "modulate:a", 0.0, 0.3)
		tw.tween_callback(f.queue_free)
	_fish.clear()
	_spawn_timer = 1.4


func _bubble() -> void:
	var b: Panel = Panel.new()
	var d: float = randf_range(14.0, 30.0)
	b.size = Vector2(d, d)
	var sb: StyleBoxFlat = _flat(Color(1, 1, 1, 0.12), int(d), 0, Color.TRANSPARENT)
	sb.border_color = Color(1, 1, 1, 0.7)
	sb.set_border_width_all(3)
	b.add_theme_stylebox_override("panel", sb)
	b.position = Vector2(randf_range(40, size.x - 40), size.y - 110)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	move_child(b, 2)
	var tw: Tween = b.create_tween().set_parallel(true)
	tw.tween_property(b, "position:y", WATER_TOP + 20.0, randf_range(2.5, 4.0))
	tw.tween_property(b, "position:x", b.position.x + randf_range(-40, 40), 3.0)
	tw.chain().tween_callback(b.queue_free)
