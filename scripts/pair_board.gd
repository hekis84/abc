extends VBoxContainer
## Moment "Çifto": para ihop stor bokstav med liten (A – a, Dh – dh).

signal finished(mistakes: int)

var _entries: Array[Dictionary] = []
var _selected: Button
var _matched: int = 0
var mistakes: int = 0
var _left: Array[Button] = []
var _right: Array[Button] = []
var _lines: Control
var _feedback: Label


func setup(entries: Array[Dictionary]) -> void:
	_entries = entries
	add_theme_constant_override("separation", 20)
	add_child(UiKit.label("Çifto shkronjat e mëdha me të voglat!", 50, UiKit.TEXT))
	var area: Control = Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(area)
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_lines)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_theme_constant_override("separation", 280)
	area.add_child(cols)
	var left: VBoxContainer = VBoxContainer.new()
	var right: VBoxContainer = VBoxContainer.new()
	for col in [left, right]:
		(col as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		(col as VBoxContainer).add_theme_constant_override("separation", 26)
		cols.add_child(col)
	var lows: Array[Dictionary] = []
	lows.assign(entries)
	lows.shuffle()
	for e in entries:
		var b: Button = _tile(str(e["letter"]), e)
		b.set_meta("side", "upper")
		left.add_child(b)
		_left.append(b)
	for e in lows:
		var b: Button = _tile(str(e["letter"]).to_lower(), e)
		b.set_meta("side", "lower")
		right.add_child(b)
		_right.append(b)
	_feedback = UiKit.label("Prek një shkronjë të madhe, pastaj të voglën.", 38, UiKit.TEXT)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func _tile(text: String, entry: Dictionary) -> Button:
	var color: Color = entry.get("color", Color("ffd166"))
	var b: Button = UiKit.button(text, color.darkened(0.05), Color.WHITE, 72, Vector2(220, 180))
	b.add_theme_color_override("font_outline_color", color.darkened(0.5))
	b.add_theme_constant_override("outline_size", 12)
	b.set_meta("letter", str(entry["letter"]))
	b.pressed.connect(_on_tile.bind(b))
	return b


func _on_tile(b: Button) -> void:
	if b.disabled:
		return
	AudioManager.play_sfx("tap")
	if _selected == null or str(_selected.get_meta("side")) == str(b.get_meta("side")):
		if _selected != null:
			_selected.modulate = Color.WHITE
		_selected = b
		b.modulate = Color(1.15, 1.15, 0.7)
		UiKit.pop(b, 1.1)
		return
	var a: Button = _selected
	_selected = null
	a.modulate = Color.WHITE
	if str(a.get_meta("letter")) == str(b.get_meta("letter")):
		_match(a, b)
	else:
		mistakes += 1
		var upper: Button = a if str(a.get_meta("side")) == "upper" else b
		LevelManager.add_letter_error(str(upper.get_meta("letter")))
		AudioManager.play_sfx("wrong")
		UiKit.shake(a)
		UiKit.shake(b)
		_feedback.text = "Jo – provo përsëri!"


func _match(a: Button, b: Button) -> void:
	for t in [a, b]:
		var tile: Button = t
		tile.disabled = true
		tile.add_theme_stylebox_override("disabled", UiKit.flat(UiKit.GREEN, 34, 10, UiKit.GREEN.darkened(0.3), 16.0))
		tile.add_theme_color_override("font_disabled_color", Color.WHITE)
		UiKit.pop(tile, 1.15)
	var line: Line2D = Line2D.new()
	line.width = 14.0
	line.default_color = Color(0.17, 0.58, 0.28, 0.8)
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var origin: Vector2 = _lines.get_global_rect().position
	var upper: Button = a if str(a.get_meta("side")) == "upper" else b
	var lower: Button = b if upper == a else a
	line.add_point(upper.get_global_rect().get_center() + Vector2(upper.size.x * 0.5, 0) - origin)
	line.add_point(lower.get_global_rect().get_center() - Vector2(lower.size.x * 0.5, 0) - origin)
	_lines.add_child(line)
	AudioManager.play_sfx("correct")
	var entry: Dictionary = LevelManager.find_letter(str(a.get_meta("letter")))
	if not entry.is_empty():
		AudioManager.play_voice(str(entry["audio_letter_path"]), str(entry["letter_name"]))
	_matched += 1
	_feedback.text = "Saktë! %s – %s" % [str(upper.text), str(lower.text)]
	if _matched >= _entries.size():
		_feedback.text = "Bravo! Të gjitha çiftet! ⭐"
		var tw: Tween = create_tween()
		tw.tween_interval(1.3)
		tw.tween_callback(func() -> void: finished.emit(mistakes))
