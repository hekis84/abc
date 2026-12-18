extends VBoxContainer
## Moment "Shkruaj": följ bokstaven med fingret. Klart när ~80 % av bokstaven är täckt.

signal finished(mistakes: int)

const TRACE_DATA_PATH: String = "res://data/trace_points.json"
const BRUSH_RADIUS: float = 48.0
const DONE_RATIO: float = 0.8

var _entries: Array[Dictionary] = []
var _index: int = 0
var _data: Dictionary = {}
var _targets: Array[Vector2] = []
var _covered: Array[bool] = []
var _covered_count: int = 0
var _drawing: bool = false
var _done: bool = false
var _color: Color = Color("3a86ff")

var _title: Label
var _board: Control
var _guide: TextureRect
var _strokes: Control
var _current_line: Line2D
var _meter: ProgressBar


func setup(entries: Array[Dictionary], color: Color) -> void:
	_entries = entries
	_color = color
	var f: FileAccess = FileAccess.open(TRACE_DATA_PATH, FileAccess.READ)
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
	add_theme_constant_override("separation", 18)
	_title = UiKit.label("", 60, UiKit.TEXT)
	add_child(_title)
	var center: CenterContainer = CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(center)
	_board = PanelContainer.new()
	_board.custom_minimum_size = Vector2(800, 660)
	_board.add_theme_stylebox_override("panel", UiKit.flat(Color("eef4fb"), 48, 12, color.darkened(0.1), 20.0))
	center.add_child(_board)
	var area: Control = Control.new()
	area.custom_minimum_size = Vector2(760, 620)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(_on_area_input)
	_board.add_child(area)
	_guide = TextureRect.new()
	_guide.size = Vector2(760, 620)
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_guide)
	_strokes = Control.new()
	_strokes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_strokes)
	_meter = ProgressBar.new()
	_meter.custom_minimum_size = Vector2(0, 40)
	_meter.show_percentage = false
	_meter.max_value = 1.0
	_meter.step = 0.01
	_meter.add_theme_stylebox_override("background", UiKit.flat(Color(1, 1, 1, 0.7), 20, 0, Color.TRANSPARENT, 0.0))
	_meter.add_theme_stylebox_override("fill", UiKit.flat(UiKit.GREEN, 20, 0, Color.TRANSPARENT, 0.0))
	add_child(_meter)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	add_child(row)
	var listen: Button = UiKit.button("🔊 Dëgjo", UiKit.YELLOW, UiKit.TEXT, 48, Vector2(400, 140))
	listen.pressed.connect(_speak)
	row.add_child(listen)
	var clear: Button = UiKit.button("🔄 Fshi", UiKit.BLUE, Color.WHITE, 48, Vector2(400, 140))
	clear.pressed.connect(_clear)
	row.add_child(clear)
	_show_letter()


func _show_letter() -> void:
	_done = false
	var entry: Dictionary = _entries[_index]
	var letter: String = str(entry["letter"])
	_title.text = "Shkruaj shkronjën: %s  (%d/%d)" % [letter, _index + 1, _entries.size()]
	var info: Dictionary = (_data.get("letters", {}) as Dictionary).get(letter, {})
	_guide.texture = load(str(info.get("image", ""))) as Texture2D if ResourceLoader.exists(str(info.get("image", ""))) else null
	_targets.clear()
	for p in info.get("points", []):
		_targets.append(Vector2(float(p[0]), float(p[1])))
	_clear()
	_speak()


func _clear() -> void:
	for c in _strokes.get_children():
		c.queue_free()
	_covered.clear()
	_covered.resize(_targets.size())
	_covered.fill(false)
	_covered_count = 0
	_meter.value = 0.0
	_current_line = null


func _speak() -> void:
	var entry: Dictionary = _entries[_index]
	AudioManager.play_voice(str(entry["audio_letter_path"]), str(entry["letter_name"]))


func _on_area_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drawing = (event as InputEventMouseButton).pressed
		if _drawing:
			_begin_stroke()
			add_stroke_point((event as InputEventMouseButton).position)
	elif event is InputEventMouseMotion and _drawing:
		add_stroke_point((event as InputEventMouseMotion).position)


func _begin_stroke() -> void:
	_current_line = Line2D.new()
	_current_line.width = BRUSH_RADIUS * 1.7
	_current_line.default_color = _color
	_current_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_current_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_current_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_current_line.antialiased = true
	_strokes.add_child(_current_line)


## Lägger till en punkt i det pågående draget (koordinater i ritytan 760×620).
func add_stroke_point(p: Vector2) -> void:
	if _done:
		return
	if _current_line == null:
		_begin_stroke()
	_current_line.add_point(p)
	for i in _targets.size():
		if not _covered[i] and _targets[i].distance_to(p) < BRUSH_RADIUS:
			_covered[i] = true
			_covered_count += 1
	var ratio: float = float(_covered_count) / float(maxi(_targets.size(), 1))
	_meter.value = ratio
	if ratio >= DONE_RATIO:
		_letter_done()


func coverage() -> float:
	return float(_covered_count) / float(maxi(_targets.size(), 1))


func _letter_done() -> void:
	_done = true
	_drawing = false
	AudioManager.play_sfx("correct")
	_speak()
	UiKit.pop(_board, 1.08)
	_title.text = "Bravo! ⭐"
	var tw: Tween = create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(_next)


func _next() -> void:
	_index += 1
	if _index >= _entries.size():
		finished.emit(0)
	else:
		_show_letter()
