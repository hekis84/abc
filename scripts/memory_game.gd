extends MiniGameBase
## Minispel – "Kujtesa": vänd två kort i taget och hitta paren bokstav ↔ bild.
## Spelas från Lojëra. Tre omgångar: 4, 6 och 8 par. Fel räknas bara när ett kort man redan sett väljs fel –
## att vända nya kort är aldrig fel.

const FLIP_TIME: float = 0.13

var _cards: Array[Button] = []
var _open: Array[Button] = []
var _seen: Dictionary = {}
var _busy: bool = false
var _pairs: Array[Dictionary] = []


func _verb() -> String:
	return "Gjej"


func _begin() -> void:
	penalize_wrong = true
	_make_background(Color("ffd6a5"), Color("fff1e6"))
	var backdrop: Control = (load("res://scripts/station_backdrop.gd") as GDScript).new() as Control
	backdrop.set("tint", Color("ff9f1c"))
	add_child(backdrop)
	move_child(backdrop, 1)
	_title.text = "Kujtesa"
	_info.text = "Gjej çiftet: shkronja + fotografia"
	_choose_pairs(pairs_for_round(0))
	goal = _pairs.size()
	_make_slots()
	await get_tree().process_frame
	_deal()


## Antal par per omgång: 4 → 6 → 8 (med en omgång: config-målet).
func pairs_for_round(i: int) -> int:
	if rounds <= 1:
		return _base_goal
	return [4, 6, 8, 8, 8][i]


## Väljer par: helst bokstäver som inte varit med i förra omgången.
func _choose_pairs(count: int) -> void:
	var previous: Dictionary = {}
	for e in _pairs:
		previous[str(e["letter"])] = true
	var fresh: Array[Dictionary] = []
	var used: Array[Dictionary] = []
	for e in _letters:
		if previous.has(str(e["letter"])):
			used.append(e)
		else:
			fresh.append(e)
	if round_index > 0:
		fresh.shuffle()
		used.shuffle()
	_pairs.clear()
	for e in fresh + used:
		if _pairs.size() >= count:
			break
		_pairs.append(e)


func _setup_round(i: int) -> void:
	speed = _base_speed
	_choose_pairs(pairs_for_round(i))
	goal = _pairs.size()


func _title_text() -> String:
	return "Kujtesa"


func _hint_text() -> String:
	return "Gjej çiftet: shkronja + fotografia"


func _on_new_round() -> void:
	_open.clear()
	_seen.clear()
	_busy = true
	for c in _cards:
		var tw: Tween = c.create_tween().set_parallel(true)
		tw.tween_property(c, "scale", Vector2.ZERO, 0.25)
		tw.tween_property(c, "rotation", 0.6, 0.25)
		tw.chain().tween_callback(c.queue_free)
	_cards.clear()
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		_deal()
		_busy = false)


func _deal() -> void:
	var deck: Array = []
	for i in _pairs.size():
		deck.append({"pair": i, "face": "letter"})
		deck.append({"pair": i, "face": "picture"})
	deck.shuffle()
	var cols: int = 4 if deck.size() > 6 else 3
	var rows: int = ceili(float(deck.size()) / float(cols))
	var top: float = 430.0
	var bottom_margin: float = 90.0
	var gap: float = 22.0
	var avail_w: float = size.x - 80.0
	var avail_h: float = size.y - top - bottom_margin
	var cw: float = minf((avail_w - gap * (cols - 1)) / cols, 260.0)
	var ch: float = minf((avail_h - gap * (rows - 1)) / rows, cw * 1.3)
	var x0: float = (size.x - (cw * cols + gap * (cols - 1))) * 0.5
	var y0: float = top + (avail_h - (ch * rows + gap * (rows - 1))) * 0.5
	for i in deck.size():
		var card: Button = _make_card(deck[i], Vector2(cw, ch))
		var target_pos: Vector2 = Vector2(x0 + (i % cols) * (cw + gap), y0 + (i / cols) * (ch + gap))
		card.position = Vector2(size.x * 0.5 - cw * 0.5, size.y + 60.0)
		add_child(card)
		_cards.append(card)
		# delas ut ett i taget
		var tw: Tween = card.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(card, "position", target_pos, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _make_card(info: Dictionary, card_size: Vector2) -> Button:
	var card: Button = Button.new()
	card.size = card_size
	card.custom_minimum_size = card_size
	card.pivot_offset = card_size * 0.5
	card.focus_mode = Control.FOCUS_NONE
	card.set_meta("pair", int(info["pair"]))
	card.set_meta("face", str(info["face"]))
	card.set_meta("open", false)
	card.set_meta("done", false)
	# alla baksidor lika – olika färger skulle avslöja paren
	card.set_meta("back_color", Color("3a86ff"))
	_paint_card(card, false)
	var back: Label = Label.new()
	back.name = "Back"
	back.text = "?"
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back.add_theme_font_size_override("font_size", int(card_size.y * 0.42))
	back.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	if _font != null:
		back.add_theme_font_override("font", _font)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(back)
	var front: Control = _make_front(info, card_size)
	front.name = "Front"
	front.visible = false
	card.add_child(front)
	card.pressed.connect(_on_card.bind(card))
	return card


func _make_front(info: Dictionary, card_size: Vector2) -> Control:
	var entry: Dictionary = _pairs[int(info["pair"])]
	var color: Color = entry.get("color", Color("e63946"))
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10.0
	box.offset_right = -10.0
	box.offset_top = 10.0
	box.offset_bottom = -12.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if str(info["face"]) == "letter":
		var l: Label = _label(str(entry["letter"]), int(card_size.y * 0.42), Color.WHITE)
		l.add_theme_color_override("font_outline_color", UiKit.readable(color).darkened(0.35))
		l.add_theme_constant_override("outline_size", 14)
		box.add_child(l)
		box.add_child(_label(str(entry.get("letter_name", "")), int(card_size.y * 0.11), Color.WHITE))
	else:
		var path: String = str(entry.get("image_path", ""))
		if ResourceLoader.exists(path):
			var pic: TextureRect = TextureRect.new()
			pic.texture = load(path) as Texture2D
			pic.custom_minimum_size = Vector2(0, card_size.y * 0.62)
			pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(pic)
		else:
			box.add_child(_label(str(entry.get("emoji", "❓")), int(card_size.y * 0.4), Color.WHITE))
		var word: Label = _label(str(entry.get("word_al", "")), int(minf(card_size.y * 0.14, card_size.x * 0.17)), Color("1d3557"))
		word.autowrap_mode = TextServer.AUTOWRAP_OFF
		word.clip_text = true
		box.add_child(word)
	return box


func _label(text: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if _font != null:
		l.add_theme_font_override("font", _font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _paint_card(card: Button, face_up: bool) -> void:
	var sb: StyleBoxFlat
	if face_up:
		var entry: Dictionary = _pairs[int(card.get_meta("pair"))]
		var color: Color = UiKit.readable(entry.get("color", Color("e63946")))
		var is_letter: bool = str(card.get_meta("face")) == "letter"
		# bokstavskortet i bokstavens färg, bildkortet vitt; hittade par får en ljus ton
		var bg: Color = color if is_letter else Color.WHITE
		if bool(card.get_meta("done")):
			bg = bg.lerp(Color("fff3b0"), 0.35)
		sb = _flat(bg, 30, 10, color.darkened(0.25))
		sb.border_width_left = 6
		sb.border_width_right = 6
		sb.border_width_top = 6
	else:
		var c: Color = card.get_meta("back_color")
		sb = _flat(c, 30, 10, c.darkened(0.3))
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		card.add_theme_stylebox_override(st, sb)


func _flip(card: Button, face_up: bool) -> void:
	card.set_meta("open", face_up)
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "scale:x", 0.0, FLIP_TIME).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		card.get_node("Back").visible = not face_up
		card.get_node("Front").visible = face_up
		_paint_card(card, face_up))
	tw.tween_property(card, "scale:x", 1.0, FLIP_TIME).set_ease(Tween.EASE_OUT)


func _on_card(card: Button) -> void:
	if finished or _busy or bool(card.get_meta("open")) or bool(card.get_meta("done")):
		return
	AudioManager.play_sfx("tap")
	_flip(card, true)
	_open.append(card)
	if str(card.get_meta("face")) == "letter":
		var entry: Dictionary = _pairs[int(card.get_meta("pair"))]
		AudioManager.play_voice(str(entry.get("audio_letter_path", "")), str(entry.get("letter_name", "")))
	if _open.size() < 2:
		return
	_busy = true
	var a: Button = _open[0]
	var b: Button = _open[1]
	_open.clear()
	if int(a.get_meta("pair")) == int(b.get_meta("pair")):
		_match(a, b)
	else:
		# ett fel räknas bara om man borde ha vetat: ett av korten var redan sett
		if _seen.has(a.get_instance_id()) or _seen.has(b.get_instance_id()):
			mistakes += 1
		_seen[a.get_instance_id()] = true
		_seen[b.get_instance_id()] = true
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			AudioManager.play_sfx("wrong")
			Fx.wiggle(a)
			Fx.wiggle(b))
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if is_instance_valid(a) and is_instance_valid(b):
				_flip(a, false)
				_flip(b, false)
			_busy = false)


func _match(a: Button, b: Button) -> void:
	var entry: Dictionary = _pairs[int(a.get_meta("pair"))]
	a.set_meta("done", true)
	b.set_meta("done", true)
	get_tree().create_timer(FLIP_TIME * 2.0 + 0.05).timeout.connect(func() -> void:
		_paint_card(a, true)
		_paint_card(b, true)
		Fx.bounce(a, 1.15)
		Fx.bounce(b, 1.15)
		var mid: Vector2 = (a.position + a.size * 0.5 + b.position + b.size * 0.5) * 0.5
		var text: String = str(entry["letter"]).to_upper()
		var slot: Label = _progress_slots[mini(progress, _progress_slots.size() - 1)]
		slot.text = _display(text)
		var color: Color = Color(str(TOKEN_COLORS[progress % TOKEN_COLORS.size()]))
		slot.add_theme_stylebox_override("normal", _flat(color, 48, 6, color.darkened(0.3)))
		_pop(slot)
		progress += 1
		score += 10
		AudioManager.play_sfx("correct")
		AudioManager.play_voice(str(entry.get("audio_word_path", "")), str(entry.get("word_al", "")))
		_burst(mid, ["✨", "⭐", "🌟"])
		_float_text("%s – %s" % [str(entry["letter"]), str(entry.get("word_al", ""))], mid, Color.WHITE)
		_info.text = "Çifte: %d / %d" % [progress, goal]
		_busy = false
		if progress >= goal:
			if round_index >= rounds - 1 and mistakes == 0:
				LevelManager.bump_stat("memory_perfect")
			_on_goal_reached())
