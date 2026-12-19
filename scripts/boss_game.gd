extends MiniGameBase
## Stationens utmaning – "Sfida e kurorës": hitta den efterfrågade bokstaven bland 12 bubblor innan tiden
## tar slut. Bokstaven byts efter varje träff och bubblorna blandas om. Fel tryck kostar 2 sekunder.
## Andra halvan: bubblorna börjar gunga. Vinst = 👑 krona på stationen.
## config: goal, time (sekunder), pool (bokstäver att blanda in)

const COLS: int = 3
const ROWS: int = 4
const PENALTY: float = 2.0

var time_total: float = 40.0
var time_left: float = 40.0
var _pool: Array[String] = []
var _bubbles: Array[Button] = []
var _home: Array[Vector2] = []
var _bar_fill: Panel
var _bar_bg: Panel
var _playing: bool = false


func _verb() -> String:
	return "Gjej"


func _begin() -> void:
	penalize_wrong = true
	_make_background(Color("3c096c"), Color("7b2cbf"))
	time_total = float(_config.get("time", 40.0))
	time_left = time_total
	for t in _config.get("pool", []):
		var u: String = str(t).to_upper()
		if not _pool.has(u):
			_pool.append(u)
	for t in _letter_pool:
		if not _pool.has(t):
			_pool.append(t)
	_title.text = "👑 Gjej: %s" % _display(target)
	_info.text = "Shpejt! Para se të mbarojë koha ⏰"
	# tidsstapel
	_bar_bg = Panel.new()
	_bar_bg.add_theme_stylebox_override("panel", _flat(Color(1, 1, 1, 0.25), 24))
	_bar_bg.position = Vector2(60, 380)
	_bar_bg.size = Vector2(size.x - 120, 44)
	_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_bg)
	_bar_fill = Panel.new()
	_bar_fill.add_theme_stylebox_override("panel", _flat(Color("ffd166"), 24))
	_bar_fill.position = Vector2(60, 380)
	_bar_fill.size = Vector2(size.x - 120, 44)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_fill)
	await get_tree().process_frame
	var gap: float = 26.0
	var top: float = 470.0
	var cell: float = minf((size.x - 80.0 - gap * (COLS - 1)) / COLS, (size.y - top - 80.0 - gap * (ROWS - 1)) / ROWS)
	var x0: float = (size.x - (cell * COLS + gap * (COLS - 1))) * 0.5
	for i in COLS * ROWS:
		var b: Button = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(cell, cell)
		b.pivot_offset = b.size * 0.5
		var home: Vector2 = Vector2(x0 + (i % COLS) * (cell + gap), top + (i / COLS) * (cell + gap))
		b.position = home
		_home.append(home)
		if _font != null:
			b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", int(cell * 0.38))
		b.pressed.connect(_on_bubble.bind(b))
		add_child(b)
		_bubbles.append(b)
	_shuffle_letters()
	_playing = true


func _process(delta: float) -> void:
	if not _playing or finished:
		return
	time_left -= delta
	_update_bar()
	if time_left <= 0.0:
		_playing = false
		_finish_fail("⏰ Koha mbaroi!\nProvo përsëri!")
		return
	# andra halvan: bubblorna gungar
	if progress * 2 >= goal:
		var t: float = Time.get_ticks_msec() / 1000.0
		for i in _bubbles.size():
			_bubbles[i].position = _home[i] + Vector2(sin(t * 1.7 + i) * 26.0, cos(t * 1.3 + i * 0.7) * 20.0)


func _update_bar() -> void:
	var f: float = clampf(time_left / time_total, 0.0, 1.0)
	_bar_fill.size.x = maxf(0.0, (size.x - 120.0) * f)
	var c: Color = Color("2bb673") if f > 0.5 else (Color("ffd166") if f > 0.25 else Color("e63946"))
	(_bar_fill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = c


## Ny uppsättning bokstäver: målet finns på exakt ett eller två ställen.
func _shuffle_letters() -> void:
	var others: Array[String] = []
	for t in _pool:
		if t != target:
			others.append(t)
	var count_target: int = 1 if randf() < 0.6 else 2
	var labels: Array[String] = []
	for i in count_target:
		labels.append(target)
	while labels.size() < _bubbles.size():
		labels.append(others[randi() % others.size()] if not others.is_empty() else target)
	labels.shuffle()
	for i in _bubbles.size():
		var b: Button = _bubbles[i]
		var text: String = labels[i]
		b.text = _display(text)
		b.set_meta("text", text)
		var color: Color = Color(str(TOKEN_COLORS[absi(text.hash()) % TOKEN_COLORS.size()]))
		var sb: StyleBoxFlat = _flat(color, int(b.size.x * 0.5), 12, color.darkened(0.35))
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		b.add_theme_color_override("font_outline_color", color.darkened(0.5))
		b.add_theme_constant_override("outline_size", 10)
		b.scale = Vector2(0.6, 0.6)
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.02 * i)


func _on_bubble(b: Button) -> void:
	if not _playing or finished:
		return
	var text: String = str(b.get_meta("text"))
	var at: Vector2 = b.position + b.size * 0.5
	if _handle_item(text, "letter", at):
		if finished:
			return
		# ny bokstav att leta efter
		var choices: Array[String] = []
		for t in _pool:
			if t != target:
				choices.append(t)
		if not choices.is_empty():
			target = choices[randi() % choices.size()]
		_title.text = "👑 Gjej: %s" % _display(target)
		Fx.bounce(_title, 1.15)
		_shuffle_letters()
	else:
		time_left = maxf(0.0, time_left - PENALTY)
		Fx.wiggle(b)
		_float_text("-%d s" % int(PENALTY), at + Vector2(0, -80), Color("ff6b6b"))
