class_name MiniGameBase
extends Control
## Gemensam grund för minispelen (Kap / Prit / Kërcimi i Arushës).
## Regler kommer från "mini_game" i data/alphabet_levels.json:
##   type        "catch" | "slice" | "jump"
##   mode        "letter" (en målbokstav) | "fruit" (målbokstav + bonusfrukt = kombo) | "word" (ord i rätt ordning)
##   target      målbokstaven, t.ex. "A" eller "Dh" (mode letter/fruit)
##   word        brickor i ordning, t.ex. ["DH", "Ë", "M", "B"] (mode word)
##   goal        antal rätta bokstäver som behövs (mode letter/fruit)
##   speed       tempo, 0.6–1.4 (1.0 = normalt)
##   rounds      antal omgångar (1–5). Varje ny omgång: ny bokstav/nytt ord, snabbare och fler felbokstäver.
##   words       (ordläge) fler ord för omgång 2, 3 … – listor med brickor
##   fruits      frukter som dyker upp som bonus
##   bonus_fruit frukten som ger dubbelpoäng tillsammans med målbokstaven (mode fruit)

signal game_finished(stars: int, score: int)
signal game_exited

const TITLE_FONT_PATH: String = "res://fonts/Fredoka-Bold.ttf"
const EMOJI_FONT_PATH: String = "res://fonts/NotoColorEmoji.ttf"
const TOKEN_SIZE: float = 140.0
const TOKEN_COLORS: Array = ["e63946", "ff8c42", "f4b400", "2bb673", "00a8cc", "3a86ff", "9d4edd", "ff4f9a"]
const FRUIT_NAMES: Dictionary = {
	"🍎": "Mollë", "🍌": "Banane", "🍓": "Luleshtrydhe", "🍇": "Rrush",
	"🍉": "Shalqi", "🍐": "Dardhë", "🍊": "Portokall",
}
const OBSTACLE: String = "🍂"

var mode: String = "letter"
var target: String = ""
var word_tiles: Array[String] = []
var goal: int = 5
var speed: float = 1.0
var fruits: Array[String] = []
var bonus_fruit: String = ""
var progress: int = 0
var score: int = 0
var mistakes: int = 0
var finished: bool = false
## Om fel bokstäver ska räknas som fel (stjärnor). Av i hoppspelet, där man inte alltid kan undvika dem.
var penalize_wrong: bool = true
## Omgångar: 0-baserat index och totalt antal.
var round_index: int = 0
var rounds: int = 1

var _base_speed: float = 1.0
var _base_goal: int = 5
var _round_targets: Array[String] = []
var _round_words: Array = []
## Kort paus när en ny omgång börjar (spelen skapar inga nya föremål då).
var _round_pause: bool = false
var _round_label: Label
## Svårighetsnivåns justering av hur ofta rätt bokstav dyker upp (+ lättare, − svårare).
var assist: float = 0.0

var _letters: Array[Dictionary] = []
var _letter_pool: Array[String] = []
## Hela config-ordboken (för spel med egna inställningar, t.ex. utmaningens tid).
var _config: Dictionary = {}
var _font: Font
var _combo_until: float = 0.0
var _since_needed: int = 0
var _progress_slots: Array[Label] = []
var _title: Label
var _info: Label
var _slots_row: HBoxContainer


# ---------------------------------------------------------------- start

func start(config: Dictionary, station_letters: Array[Dictionary]) -> void:
	_letters = station_letters
	_config = config
	_font = _make_title_font()
	if theme == null and ResourceLoader.exists(EMOJI_FONT_PATH):
		var body: FontVariation = FontVariation.new()
		body.base_font = ThemeDB.fallback_font
		body.fallbacks = [load(EMOJI_FONT_PATH) as Font]
		var t: Theme = Theme.new()
		t.default_font = body
		t.default_font_size = 44
		theme = t
	mode = str(config.get("mode", "letter"))
	speed = clampf(float(config.get("speed", 1.0)), 0.5, 1.6)
	for f in config.get("fruits", ["🍎", "🍌", "🍓", "🍇"]):
		fruits.append(str(f))
	bonus_fruit = str(config.get("bonus_fruit", fruits[0] if not fruits.is_empty() else "🍎"))
	for entry in _letters:
		var up: String = str(entry["letter"]).to_upper()
		if not _letter_pool.has(up):
			_letter_pool.append(up)
	if mode == "word":
		for t in config.get("word", []):
			word_tiles.append(str(t).to_upper())
		if word_tiles.is_empty():
			word_tiles = ["A", "R", "I"]
		goal = word_tiles.size()
		for t in word_tiles:
			if not _letter_pool.has(t):
				_letter_pool.append(t)
	else:
		var default_target: String = str(_letters[0]["letter"]) if not _letters.is_empty() else "A"
		target = str(config.get("target", default_target)).to_upper()
		goal = int(config.get("goal", 5))
		if not _letter_pool.has(target):
			_letter_pool.append(target)
	assist = float(config.get("assist", 0.0))
	_base_speed = speed
	_base_goal = goal
	_plan_rounds(config)
	_build_header()
	_begin()


## Bestämmer bokstäver/ord för varje omgång.
func _plan_rounds(config: Dictionary) -> void:
	rounds = clampi(int(config.get("rounds", 1)), 1, 5)
	if mode == "word":
		_round_words = [word_tiles.duplicate()]
		var seen: Dictionary = {"-".join(PackedStringArray(word_tiles)): true}
		# stationens egna ord först (de ligger först i listan), blandade inom sig
		var extra: Array = (config.get("words", []) as Array).duplicate()
		for w in extra:
			var tiles: Array[String] = []
			for t in w:
				tiles.append(str(t).to_upper())
			var key: String = "-".join(PackedStringArray(tiles))
			if tiles.size() >= 2 and not seen.has(key):
				seen[key] = true
				_round_words.append(tiles)
				for t in tiles:
					if not _letter_pool.has(t):
						_letter_pool.append(t)
		rounds = mini(rounds, _round_words.size())
	else:
		_round_targets = [target]
		var others: Array[String] = []
		for t in _letter_pool:
			if t != target:
				others.append(t)
		others.shuffle()
		while _round_targets.size() < rounds and not others.is_empty():
			_round_targets.append(others.pop_front())
		while _round_targets.size() < rounds:
			_round_targets.append(target)


## Hur långt in i spelet man är: 0.0 i första omgången, 1.0 i sista.
func difficulty() -> float:
	return float(round_index) / float(maxi(1, rounds - 1)) if rounds > 1 else 0.0


## Sätter bokstav/ord/mål för omgång i (kan överskrivas, t.ex. Kujtesa).
func _setup_round(i: int) -> void:
	if mode == "word":
		word_tiles.assign(_round_words[i])
		goal = word_tiles.size()
	else:
		target = _round_targets[i]
		goal = _base_goal + i  # en till per omgång
	speed = minf(_base_speed * (1.0 + 0.16 * i), 1.6)


## Anropas när målet för omgången är nått.
func _on_goal_reached() -> void:
	if round_index < rounds - 1:
		_next_round()
	else:
		_finish()


func _next_round() -> void:
	round_index += 1
	progress = 0
	_since_needed = 0
	_setup_round(round_index)
	_make_slots()
	_title.text = _title_text()
	_info.text = _hint_text()
	_update_round_label()
	_on_new_round()
	_round_pause = true
	AudioManager.play_sfx("levelup")
	var old_banner: Node = get_node_or_null("RoundBanner")
	if old_banner != null:
		old_banner.name = "OldBanner"
		old_banner.queue_free()
	var banner: Label = Label.new()
	banner.name = "RoundBanner"
	banner.text = "Raundi %d / %d\n%s" % [round_index + 1, rounds, "Më shpejt! 🚀" if round_index < rounds - 1 else "I fundit! 🏁"]
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.add_theme_font_size_override("font_size", 104)
	banner.add_theme_color_override("font_color", Color("ffd166"))
	banner.add_theme_color_override("font_outline_color", Color("1d3557"))
	banner.add_theme_constant_override("outline_size", 24)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font != null:
		banner.add_theme_font_override("font", _font)
	banner.z_index = 60
	add_child(banner)
	banner.pivot_offset = size * 0.5
	banner.scale = Vector2(0.4, 0.4)
	var tw: Tween = banner.create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		_round_pause = false
		banner.queue_free())
	if is_instance_valid(_round_label):
		Fx.bounce(_round_label, 1.4)


## Spelens egen städning när en ny omgång börjar (t.ex. ta bort fallande bokstäver med gammal bokstav).
func _on_new_round() -> void:
	pass


func _title_text() -> String:
	if mode == "word":
		return "%s fjalën!" % _verb()
	return "%s shkronjën: %s" % [_verb(), _display(target)]


func _update_round_label() -> void:
	if is_instance_valid(_round_label):
		_round_label.text = "%d/%d" % [round_index + 1, rounds]
		_round_label.visible = rounds > 1


## Spelens egen start (överskrivs).
func _begin() -> void:
	pass


## "Kap", "Prit" eller "Mblidh".
func _verb() -> String:
	return "Kap"


func expected_text() -> String:
	if mode == "word":
		return word_tiles[mini(progress, word_tiles.size() - 1)]
	return target


# ---------------------------------------------------------------- rubrik

func _build_header() -> void:
	var header: VBoxContainer = VBoxContainer.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_top = 48.0
	header.offset_left = 24.0
	header.offset_right = -24.0
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 10)
	add_child(header)

	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(row)
	var exit_button: Button = Button.new()
	exit_button.text = "🗺"
	exit_button.custom_minimum_size = Vector2(120, 120)
	exit_button.focus_mode = Control.FOCUS_NONE
	exit_button.add_theme_font_size_override("font_size", 58)
	_style_round(exit_button, Color("ffbe0b"))
	exit_button.pressed.connect(func() -> void: game_exited.emit())
	row.add_child(exit_button)

	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 72)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.add_theme_color_override("font_outline_color", Color("1d3557"))
	_title.add_theme_constant_override("outline_size", 20)
	if _font != null:
		_title.add_theme_font_override("font", _font)
	_title.text = _title_text()
	row.add_child(_title)
	# omgångsräknare uppe till höger (där det annars är tomt)
	_round_label = Label.new()
	_round_label.custom_minimum_size = Vector2(120, 120)
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_round_label.add_theme_font_size_override("font_size", 46)
	_round_label.add_theme_color_override("font_color", Color.WHITE)
	_round_label.add_theme_stylebox_override("normal", _flat(Color(0.11, 0.21, 0.34, 0.55), 60, 0, Color.TRANSPARENT))
	_round_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font != null:
		_round_label.add_theme_font_override("font", _font)
	row.add_child(_round_label)
	_update_round_label()

	_slots_row = HBoxContainer.new()
	_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_row.add_theme_constant_override("separation", 12)
	header.add_child(_slots_row)
	_make_slots()

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 42)
	_info.add_theme_color_override("font_color", Color.WHITE)
	_info.add_theme_color_override("font_outline_color", Color("1d3557"))
	_info.add_theme_constant_override("outline_size", 12)
	if _font != null:
		_info.add_theme_font_override("font", _font)
	_info.text = _hint_text()
	header.add_child(_info)


func _make_slots() -> void:
	for c in _slots_row.get_children():
		c.queue_free()
	_progress_slots.clear()
	var slot_size: float = 96.0 if goal <= 7 else 80.0
	for i in goal:
		var slot: Label = Label.new()
		slot.custom_minimum_size = Vector2(slot_size, slot_size)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_theme_font_size_override("font_size", 46 if goal <= 7 else 38)
		slot.add_theme_color_override("font_color", Color.WHITE)
		if _font != null:
			slot.add_theme_font_override("font", _font)
		slot.add_theme_stylebox_override("normal", _flat(Color(1, 1, 1, 0.55), 48, 6, Color(1, 1, 1, 0.8)))
		slot.text = ""
		_slots_row.add_child(slot)
		_progress_slots.append(slot)


func _hint_text() -> String:
	if mode == "word":
		return "Radha: " + " - ".join(PackedStringArray(_display_tiles()))
	if mode == "fruit":
		return "%s + %s = Kombo x2!" % [_display(target), bonus_fruit]
	return "Pikë: 0"


func _display_tiles() -> Array[String]:
	var out: Array[String] = []
	for t in word_tiles:
		out.append(_display(t))
	return out


## "DH" visas som "Dh" i rubriken, enstaka bokstäver som de är.
func _display(t: String) -> String:
	if t.length() > 1:
		return t.substr(0, 1) + t.substr(1).to_lower()
	return t


# ---------------------------------------------------------------- föremål

## Väljer nästa fallande/flygande föremål: {"text": String, "kind": "letter"|"fruit"|"obstacle"}.
func _pick_item() -> Dictionary:
	_since_needed += 1
	var needed: String = expected_text()
	var roll: float = randf()
	var d: float = difficulty()
	# senare omgångar: rätt bokstav mer sällan, fler felbokstäver och hinder
	var needed_chance: float = clampf(lerpf(0.42, 0.27, d) + assist, 0.18, 0.6)
	var max_gap: int = 3 if d < 0.5 else 4
	if _since_needed >= max_gap or roll < needed_chance:
		_since_needed = 0
		return {"text": needed, "kind": "letter"}
	if round_index >= 1 and mode != "fruit" and roll > 1.0 - 0.07 * float(round_index):
		return {"text": OBSTACLE, "kind": "obstacle"}
	if mode == "fruit":
		if roll < 0.56:
			return {"text": bonus_fruit, "kind": "fruit"}
		if roll < 0.66:
			return {"text": OBSTACLE, "kind": "obstacle"}
	elif roll < 0.54 and not fruits.is_empty():
		return {"text": fruits[randi() % fruits.size()], "kind": "fruit"}
	var others: Array[String] = []
	for t in _letter_pool:
		if t != needed:
			others.append(t)
	if others.is_empty():
		return {"text": needed, "kind": "letter"}
	return {"text": others[randi() % others.size()], "kind": "letter"}


func _make_token(item: Dictionary) -> Control:
	var kind: String = str(item["kind"])
	var text: String = str(item["text"])
	var token: Label = Label.new()
	token.text = text if kind != "letter" else _display(text)
	token.size = Vector2(TOKEN_SIZE, TOKEN_SIZE)
	token.custom_minimum_size = Vector2(TOKEN_SIZE, TOKEN_SIZE)
	token.pivot_offset = Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
	token.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	token.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "letter":
		var color: Color = Color(str(TOKEN_COLORS[absi(text.hash()) % TOKEN_COLORS.size()]))
		token.add_theme_stylebox_override("normal", _flat(color, 70, 10, color.darkened(0.3)))
		token.add_theme_font_size_override("font_size", 68 if text.length() > 1 else 78)
		token.add_theme_color_override("font_color", Color.WHITE)
		token.add_theme_color_override("font_outline_color", color.darkened(0.45))
		token.add_theme_constant_override("outline_size", 10)
		if _font != null:
			token.add_theme_font_override("font", _font)
	else:
		token.add_theme_font_size_override("font_size", 104)
	token.set_meta("kind", kind)
	token.set_meta("text", text)
	return token


## Hanterar en träff. Returnerar true om det var rätt (bokstav i rätt ordning eller frukt).
func _handle_item(text: String, kind: String, at: Vector2) -> bool:
	if finished:
		return false
	var now: float = Time.get_ticks_msec() / 1000.0
	if kind == "obstacle":
		if penalize_wrong:
			mistakes += 1
		AudioManager.play_sfx("wrong")
		_float_text("Oj!", at, Color("ff6b6b"))
		return false
	if kind == "fruit":
		var points: int = 15
		if mode == "fruit" and text == bonus_fruit and now < _combo_until:
			points = 40
			_float_text("Kombo x2!", at, Color("ffd166"))
		else:
			_float_text("+%d %s" % [points, FRUIT_NAMES.get(text, "")], at, Color("ffd166"))
		score += points
		_combo_until = now + 3.0
		AudioManager.play_sfx("star")
		_burst(at, ["🎊", "✨", "⭐"])
		_update_info()
		return true
	if text == expected_text():
		var points: int = 20 if now < _combo_until and mode == "fruit" else 10
		score += points
		_combo_until = now + 3.0
		var slot: Label = _progress_slots[mini(progress, _progress_slots.size() - 1)]
		slot.text = _display(text)
		var color: Color = Color(str(TOKEN_COLORS[progress % TOKEN_COLORS.size()]))
		slot.add_theme_stylebox_override("normal", _flat(color, 48, 6, color.darkened(0.3)))
		_pop(slot)
		progress += 1
		AudioManager.play_sfx("correct")
		_speak(text)
		_burst(at, ["✨", "⭐", "🌟"])
		_float_text("+%d" % points, at, Color.WHITE)
		_update_info()
		if progress >= goal:
			_on_goal_reached()
		return true
	if penalize_wrong:
		mistakes += 1
	AudioManager.play_sfx("wrong")
	if mode == "word":
		_float_text("Jo! Tani: %s" % _display(expected_text()), at, Color("ff6b6b"))
	else:
		_float_text("Jo, kjo është %s" % _display(text), at, Color("ff6b6b"))
	return false


func _update_info() -> void:
	if _info == null:
		return
	if mode == "word":
		_info.text = "Tani: %s     Pikë: %d" % [_display(expected_text()), score] if progress < goal else "Pikë: %d" % score
	else:
		_info.text = "Pikë: %d" % score


func _speak(tile: String) -> void:
	for entry in _letters:
		if str(entry["letter"]).to_upper() == tile:
			AudioManager.play_voice(str(entry["audio_letter_path"]), str(entry["letter_name"]))
			return


# ---------------------------------------------------------------- slut

func _finish() -> void:
	if finished:
		return
	finished = true
	# felgränser växer med antalet omgångar (1 omgång: ≤2 fel = 3★, ≤5 = 2★)
	var stars: int = 3
	if mistakes > 2 + 3 * rounds:
		stars = 1
	elif mistakes > 1 + rounds:
		stars = 2
	AudioManager.play_sfx("win")
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color(0.05, 0.1, 0.2, 0.55)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(box)
	var big: Label = Label.new()
	big.text = "Bravo!\n" + "⭐".repeat(stars) + ("\n%d raunde!" % rounds if rounds > 1 else "\nMbaroi!")
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_font_size_override("font_size", 120)
	big.add_theme_color_override("font_color", Color("ffd166"))
	big.add_theme_color_override("font_outline_color", Color("1d3557"))
	big.add_theme_constant_override("outline_size", 26)
	if _font != null:
		big.add_theme_font_override("font", _font)
	box.add_child(big)
	big.pivot_offset = Vector2(300, 250)
	big.scale = Vector2(0.3, 0.3)
	var tw: Tween = create_tween()
	tw.tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void: game_finished.emit(stars, score))


## Slut utan vinst (t.ex. tiden tog slut i utmaningen): 0 stjärnor.
func _finish_fail(text: String) -> void:
	if finished:
		return
	finished = true
	AudioManager.play_sfx("wrong")
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color(0.05, 0.1, 0.2, 0.55)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var big: Label = Label.new()
	big.text = text
	big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big.add_theme_font_size_override("font_size", 96)
	big.add_theme_color_override("font_color", Color("ffd166"))
	big.add_theme_color_override("font_outline_color", Color("1d3557"))
	big.add_theme_constant_override("outline_size", 24)
	if _font != null:
		big.add_theme_font_override("font", _font)
	overlay.add_child(big)
	var tw: Tween = create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func() -> void: game_finished.emit(0, score))


# ---------------------------------------------------------------- effekter

func _pop(ctrl: Control) -> void:
	Fx.bounce(ctrl, 1.35)


func _shake(ctrl: Control) -> void:
	Fx.shake(ctrl, 16.0)


func _burst(at: Vector2, symbols: Array) -> void:
	for i in 8:
		var p: Label = Label.new()
		p.text = str(symbols[i % symbols.size()])
		p.add_theme_font_size_override("font_size", 46)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.position = at - Vector2(23, 23)
		add_child(p)
		var angle: float = TAU * float(i) / 8.0 + randf() * 0.4
		var dist: float = 120.0 + randf() * 90.0
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(p, "position", p.position + Vector2(cos(angle), sin(angle)) * dist, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "modulate:a", 0.0, 0.55).set_delay(0.15)
		tw.chain().tween_callback(p.queue_free)


func _float_text(text: String, at: Vector2, color: Color) -> void:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 52)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("1d3557"))
	l.add_theme_constant_override("outline_size", 14)
	if _font != null:
		l.add_theme_font_override("font", _font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.position = at - Vector2(l.get_combined_minimum_size().x * 0.5, 40)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 140.0, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _flat(color: Color, radius: int, border_bottom: int = 0, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if border_bottom > 0:
		sb.border_width_bottom = border_bottom
		sb.border_color = border_color
	return sb


func _style_round(btn: Button, color: Color) -> void:
	var sb: StyleBoxFlat = _flat(color, 36, 10, color.darkened(0.28))
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		btn.add_theme_stylebox_override(state, sb)


func _make_title_font() -> Font:
	if not ResourceLoader.exists(TITLE_FONT_PATH):
		return null
	var variation: FontVariation = FontVariation.new()
	variation.base_font = load(TITLE_FONT_PATH) as Font
	if ResourceLoader.exists(EMOJI_FONT_PATH):
		variation.fallbacks = [load(EMOJI_FONT_PATH) as Font]
	return variation


## Gemensam bakgrund: himmel → gräs.
func _make_background(top: Color, bottom: Color) -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, top)
	grad.set_color(1, bottom)
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 8
	tex.height = 256
	var bg: TextureRect = TextureRect.new()
	bg.texture = tex
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
