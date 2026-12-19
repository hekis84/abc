extends Control
## Huvudscen för "ABC Shqip – Udhëtimi i Shkronjave".
## Flöde per station: Karta → 1. Zbulo → 2. Shkruaj → 3. Gjej → 4. Çifto → 5. Ndërto → 6. Lojë → Resultat.
## Kartknapparna öppnar Albumi, Arusha, Ngjyros, Përsërit och Diplomë.

enum Screen { START, MAP, DISCOVER, TRACE, QUIZ, PAIRS, BUILD, GAME, RESULT }

const COLOR_PRIMARY: Color = Color("3a86ff")
const COLOR_SECONDARY: Color = Color("ffbe0b")
const COLOR_ACCENT: Color = Color("e63946")
const COLOR_GOOD: Color = Color("8ee4af")
const COLOR_GOOD_TEXT: Color = Color("2b9348")
const COLOR_BAD: Color = Color("ff9aa2")
const COLOR_TEXT: Color = Color("1d2b3a")
const COLOR_MUTED_TEXT: Color = Color("5c6b7a")
const COLOR_CARD: Color = Color("ffffff")
const COLOR_TILE: Color = Color("ffd6a5")
const COLOR_LOCKED: Color = Color("c9d1dc")
const STEP_NAMES: Array = ["Zbulo", "Shkruaj", "Gjej", "Çifto", "Ndërto", "Lojë"]
const TraceBoard = preload("res://scripts/trace_board.gd")
const PairBoard = preload("res://scripts/pair_board.gd")
const SCREENS: Dictionary = {
	"album": "res://scripts/screens/album_screen.gd",
	"wardrobe": "res://scripts/screens/wardrobe_screen.gd",
	"diploma": "res://scripts/screens/diploma_screen.gd",
	"coloring": "res://scripts/screens/coloring_screen.gd",
	"arcade": "res://scripts/screens/arcade_screen.gd",
	"parents": "res://scripts/screens/parents_screen.gd",
}
const MINI_GAME_SCENES: Dictionary = {
	"catch": "res://scenes/CatchGame.tscn",
	"slice": "res://scenes/SliceGame.tscn",
	"memory": "res://scenes/MemoryGame.tscn",
	"fish": "res://scenes/FishGame.tscn",
	"boss": "res://scenes/BossGame.tscn",
	"jump": "res://scenes/ArushaGame.tscn",
}
const CHIP_COLORS: Array = ["e63946", "ff8c42", "ffbe0b", "2bb673", "00b4d8", "3a86ff", "9d4edd"]
const MAX_TILES: int = 6
const EMOJI_FONT_PATH: String = "res://fonts/NotoColorEmoji.ttf"
const TITLE_FONT_PATH: String = "res://fonts/Fredoka-Bold.ttf"
const LOADING_TIME: float = 2.6
## Startbilden (images/start_bg.png) är 1080×1920. Rubrik, banner och tipsrad är inritade i bilden;
## laddningsbaren och knappen placeras ovanpå med dessa bildkoordinater.
const START_IMAGE_SIZE: Vector2 = Vector2(1080, 1920)
const START_TRACK_RECT: Rect2 = Rect2(123, 1655, 834, 60)
const START_BUTTON_RECT: Rect2 = Rect2(92, 1508, 896, 252)

@onready var hud: PanelContainer = %HUD
@onready var map_button: Button = %MapButton
@onready var station_label: Label = %StationLabel
@onready var stars_label: Label = %StarsLabel
@onready var mute_button: Button = %MuteButton
@onready var journey_progress: ProgressBar = %JourneyProgress
@onready var progress_label: Label = %ProgressLabel
@onready var step_label: RichTextLabel = %StepLabel

@onready var discover_panel: VBoxContainer = %DiscoverPanel
@onready var discover_counter: Label = %DiscoverCounter
@onready var letter_button: Button = %LetterButton
@onready var image_holder: PanelContainer = %ImageHolder
@onready var image_rect: TextureRect = %ImageRect
@onready var image_fallback: Label = %ImageFallback
@onready var word_label: RichTextLabel = %WordLabel
@onready var translation_label: Label = %TranslationLabel
@onready var hint_label: Label = %HintLabel
@onready var listen_button: Button = %ListenButton
@onready var next_button: Button = %NextButton

@onready var quiz_panel: VBoxContainer = %QuizPanel
@onready var quiz_counter: Label = %QuizCounter
@onready var question_label: Label = %QuestionLabel
@onready var quiz_listen_button: Button = %QuizListenButton
@onready var options_grid: GridContainer = %OptionsGrid
@onready var quiz_feedback: Label = %QuizFeedback

@onready var build_panel: VBoxContainer = %BuildPanel
@onready var build_counter: Label = %BuildCounter
@onready var build_prompt: Label = %BuildPrompt
@onready var build_image_holder: PanelContainer = %BuildImageHolder
@onready var build_image_rect: TextureRect = %BuildImageRect
@onready var build_image_fallback: Label = %BuildImageFallback
@onready var slots_row: HBoxContainer = %SlotsRow
@onready var tiles_row: HBoxContainer = %TilesRow
@onready var build_feedback: Label = %BuildFeedback
@onready var build_listen_button: Button = %BuildListenButton

@onready var map_panel: Control = %MapPanel
@onready var map_title: Label = %MapTitle
@onready var map_subtitle: Label = %MapSubtitle
@onready var map_progress_label: Label = %MapProgressLabel
@onready var map_mute_button: Button = %MapMuteButton
@onready var station_list: VBoxContainer = %StationList

@onready var result_overlay: Control = %ResultOverlay
@onready var result_card: PanelContainer = %ResultCard
@onready var result_title: Label = %ResultTitle
@onready var star_1: Label = %Star1
@onready var star_2: Label = %Star2
@onready var star_3: Label = %Star3
@onready var score_label: Label = %ScoreLabel
@onready var result_message: Label = %ResultMessage
@onready var next_station_button: Button = %NextStationButton
@onready var to_map_button: Button = %ToMapButton
@onready var toast_label: Label = %Toast

@onready var start_panel: Control = %StartPanel
@onready var game_layer: Control = %GameLayer
@onready var loading_bar: ProgressBar = %LoadingBar
@onready var play_button: Button = %PlayButton

var current_screen: Screen = Screen.START
var station_index: int = -1
var station_letters: Array[Dictionary] = []
var mistakes: int = 0
var score: int = 0

var discover_index: int = 0

var quiz_queue: Array[Dictionary] = []
var quiz_index: int = 0
var quiz_locked: bool = false
var quiz_first_try: bool = true

var build_words: Array[Dictionary] = []
var build_index: int = 0
var build_target: Array[String] = []
var build_progress: int = 0
var build_word_mistakes: int = 0
var build_locked: bool = false
var slot_labels: Array[Label] = []

var _session_id: int = 0
var _toast_tween: Tween
var _progress_tween: Tween
var _title_font: Font
var _bar_marker: Label
var _start_scale: float = 1.0
var _loading_time: float = 0.0
var _loading_done: bool = false


func _ready() -> void:
	_apply_theme()
	_style_static_ui()
	_style_map_header()
	_connect_signals()
	AudioManager.set_muted(LevelManager.muted)
	_update_mute_buttons()
	_update_hud(false)
	_refresh_map()
	map_panel.visible = true
	_show_start()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _open_screen != null and is_instance_valid(_open_screen):
			_open_screen.call("close")
			return
		if current_screen == Screen.MAP or current_screen == Screen.START:
			get_tree().quit()
		else:
			_go_to_map()


# ======================================================================
# Utseende
# ======================================================================

func _apply_theme() -> void:
	var t: Theme = Theme.new()
	t.default_font_size = 44
	var body_font: Font = _get_title_font()
	if body_font != null:
		t.default_font = body_font
	t.set_color("font_color", "Label", COLOR_TEXT)
	t.set_color("default_color", "RichTextLabel", COLOR_TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", 44)
	t.set_font_size("bold_font_size", "RichTextLabel", 44)
	t.set_stylebox("panel", "PanelContainer", _flat(COLOR_CARD, 40, 0, Color.TRANSPARENT, 0.0))
	t.set_stylebox("background", "ProgressBar", _flat(Color(1, 1, 1, 0.35), 22, 0, Color.TRANSPARENT, 0.0))
	t.set_stylebox("fill", "ProgressBar", _flat(COLOR_SECONDARY, 22, 0, Color.TRANSPARENT, 0.0))
	var grabber: StyleBoxFlat = _flat(Color(0.23, 0.53, 1.0, 0.7), 10, 0, Color.TRANSPARENT, 0.0)
	grabber.content_margin_left = 14.0
	grabber.content_margin_right = 14.0
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("scroll", "VScrollBar", _flat(Color(1, 1, 1, 0.25), 10, 0, Color.TRANSPARENT, 0.0))
	theme = t


func _style_static_ui() -> void:
	var hud_box: StyleBoxFlat = _flat(Color(1, 1, 1, 0.93), 44, 0, Color.TRANSPARENT, 0.0)
	hud_box.shadow_color = Color(0.05, 0.15, 0.3, 0.18)
	hud_box.shadow_size = 18
	hud_box.shadow_offset = Vector2(0, 8)
	hud.add_theme_stylebox_override("panel", hud_box)
	for label in [station_label, progress_label]:
		var l: Label = label
		l.add_theme_color_override("font_color", COLOR_TEXT)
	stars_label.add_theme_color_override("font_color", Color("8a5a00"))
	stars_label.add_theme_stylebox_override("normal", _flat(Color("fff1c2"), 30, 0, Color.TRANSPARENT, 10.0))
	var card: StyleBoxFlat = _flat(Color(1, 1, 1, 0.95), 56, 0, Color.TRANSPARENT, 28.0)
	card.shadow_color = Color(0.05, 0.15, 0.3, 0.2)
	card.shadow_size = 26
	card.shadow_offset = Vector2(0, 12)
	%Content.add_theme_stylebox_override("panel", card)
	_build_step_bar()
	station_label.add_theme_font_size_override("font_size", 46)
	stars_label.add_theme_font_size_override("font_size", 50)
	progress_label.add_theme_font_size_override("font_size", 40)
	_style_button(map_button, COLOR_PRIMARY, Color.WHITE, 58)
	_style_button(mute_button, COLOR_SECONDARY, COLOR_TEXT, 58)
	journey_progress.add_theme_stylebox_override("background", _flat(Color("e7edf3"), 22, 0, Color.TRANSPARENT, 0.0))
	_style_button(map_mute_button, COLOR_SECONDARY, COLOR_TEXT, 60)

	discover_counter.add_theme_color_override("font_color", COLOR_MUTED_TEXT)
	discover_counter.add_theme_font_size_override("font_size", 38)
	_style_button(letter_button, COLOR_CARD, COLOR_PRIMARY, 250)
	letter_button.add_theme_color_override("font_hover_color", COLOR_PRIMARY)
	letter_button.add_theme_color_override("font_pressed_color", COLOR_ACCENT)
	letter_button.resized.connect(func() -> void: letter_button.pivot_offset = letter_button.size * 0.5)
	image_fallback.add_theme_font_size_override("font_size", 190)
	word_label.add_theme_font_size_override("normal_font_size", 104)
	translation_label.add_theme_font_size_override("font_size", 54)
	hint_label.add_theme_font_size_override("font_size", 40)
	hint_label.add_theme_color_override("font_color", COLOR_MUTED_TEXT)
	_style_button(listen_button, COLOR_SECONDARY, COLOR_TEXT, 52)
	_style_button(next_button, COLOR_PRIMARY, Color.WHITE, 52)

	quiz_counter.add_theme_color_override("font_color", COLOR_MUTED_TEXT)
	quiz_counter.add_theme_font_size_override("font_size", 38)
	question_label.add_theme_font_size_override("font_size", 60)
	quiz_feedback.add_theme_font_size_override("font_size", 46)
	_style_button(quiz_listen_button, COLOR_SECONDARY, COLOR_TEXT, 60)

	build_counter.add_theme_color_override("font_color", COLOR_MUTED_TEXT)
	build_counter.add_theme_font_size_override("font_size", 38)
	build_prompt.add_theme_font_size_override("font_size", 54)
	build_image_fallback.add_theme_font_size_override("font_size", 160)
	build_feedback.add_theme_font_size_override("font_size", 46)
	_style_button(build_listen_button, COLOR_SECONDARY, COLOR_TEXT, 50)


	result_card.add_theme_stylebox_override("panel", _flat(COLOR_CARD, 56, 12, Color("e0e6ee"), 0.0))
	result_title.add_theme_font_size_override("font_size", 74)
	result_title.add_theme_color_override("font_color", COLOR_ACCENT)
	for star in [star_1, star_2, star_3]:
		var s: Label = star
		s.add_theme_font_size_override("font_size", 150)
	score_label.add_theme_font_size_override("font_size", 58)
	result_message.add_theme_font_size_override("font_size", 42)
	result_message.add_theme_color_override("font_color", COLOR_MUTED_TEXT)
	_style_button(next_station_button, COLOR_PRIMARY, Color.WHITE, 54)
	_style_button(to_map_button, COLOR_SECONDARY, COLOR_TEXT, 54)

	toast_label.add_theme_stylebox_override("normal", _flat(Color(0.1, 0.15, 0.25, 0.92), 30, 0, Color.TRANSPARENT, 24.0))
	toast_label.add_theme_color_override("font_color", Color.WHITE)
	toast_label.add_theme_font_size_override("font_size", 38)


## Fredoka med emoji-reserv, så att emojier i rubriktext inte blir rutor.
func _get_title_font() -> Font:
	if _title_font != null:
		return _title_font
	if not ResourceLoader.exists(TITLE_FONT_PATH):
		return null
	var variation: FontVariation = FontVariation.new()
	variation.base_font = load(TITLE_FONT_PATH) as Font
	if ResourceLoader.exists(EMOJI_FONT_PATH):
		variation.fallbacks = [load(EMOJI_FONT_PATH) as Font]
	_title_font = variation
	return _title_font


func _flat(color: Color, radius: int = 32, border_bottom: int = 0, border_color: Color = Color.TRANSPARENT, margin: float = 16.0) -> StyleBoxFlat:
	return UiKit.flat(color, radius, border_bottom, border_color, margin)


func _style_button(btn: Button, bg: Color, fg: Color, font_size: int) -> void:
	UiKit.style_button(btn, bg, fg, font_size, 36, 20.0)


func _add_press_feel(btn: Button) -> void:
	if btn.has_meta("press_feel"):
		return
	btn.set_meta("press_feel", true)
	btn.button_down.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		btn.create_tween().tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06))
	btn.button_up.connect(func() -> void:
		btn.create_tween().tween_property(btn, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Konfettiexplosion (färgade bitar som faller) på en skärmposition.
func _confetti(at: Vector2, amount: int = 46, rain: bool = false) -> void:
	Fx.confetti(self, at, amount, rain, get_viewport_rect().size.x)


## Övergång in i en station: helskärm i stationens färg med ikon och namn som tonar bort.
func _station_intro(station: Dictionary) -> void:
	var color: Color = station.get("color", COLOR_PRIMARY)
	var cover: ColorRect = ColorRect.new()
	cover.color = color
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(box)
	var icon: Label = Label.new()
	icon.text = str(station.get("emoji", "⭐"))
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 230)
	box.add_child(icon)
	var title: Label = Label.new()
	title.text = "Stacioni %d\n%s" % [station_index + 1, str(station.get("name_al", ""))]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", color.darkened(0.45))
	title.add_theme_constant_override("outline_size", 24)
	box.add_child(title)
	icon.resized.connect(func() -> void: icon.pivot_offset = icon.size * 0.5)
	icon.scale = Vector2(0.4, 0.4)
	var tw: Tween = cover.create_tween()
	tw.tween_property(icon, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(cover, "modulate:a", 0.0, 0.4)
	tw.tween_callback(cover.queue_free)


## Ger knappen samma färg i alla lägen (används för rätt/fel-feedback).
func _paint_button(btn: Button, bg: Color) -> void:
	var box: StyleBoxFlat = _flat(bg, 36, 10, bg.darkened(0.28), 20.0)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		btn.add_theme_stylebox_override(state, box)


func _make_card_button(lines: Array, sizes: Array, bg: Color, min_size: Vector2) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = min_size
	_style_button(btn, bg, COLOR_TEXT, 40)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	for i in lines.size():
		var lbl: Label = Label.new()
		lbl.text = str(lines[i])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", int(sizes[i]) if i < sizes.size() else 40)
		lbl.add_theme_color_override("font_color", COLOR_TEXT)
		box.add_child(lbl)
	btn.add_child(box)
	return btn


# ======================================================================
# Signaler, HUD och navigering
# ======================================================================

func _connect_signals() -> void:
	map_button.pressed.connect(_on_map_button_pressed)
	mute_button.pressed.connect(_toggle_mute)
	map_mute_button.pressed.connect(_toggle_mute)
	letter_button.pressed.connect(_on_letter_pressed)
	listen_button.pressed.connect(_on_listen_pressed)
	next_button.pressed.connect(_on_discover_next)
	quiz_listen_button.pressed.connect(_on_quiz_listen_pressed)
	build_listen_button.pressed.connect(_on_build_listen_pressed)
	next_station_button.pressed.connect(_on_next_station_pressed)
	LevelManager.medal_unlocked.connect(_on_medal_unlocked)
	to_map_button.pressed.connect(_on_result_map_pressed)
	LevelManager.progress_changed.connect(_on_progress_changed)


func _on_progress_changed() -> void:
	_update_hud(true)


func _update_hud(animate: bool) -> void:
	var station: Dictionary = LevelManager.get_station(station_index)
	if station.is_empty():
		station_label.text = LevelManager.game_title
	else:
		station_label.text = "Stacioni %d · %s" % [station_index + 1, str(station["name_al"])]
	var learned: int = LevelManager.get_learned_count()
	journey_progress.max_value = float(LevelManager.total_letters)
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	if animate:
		_progress_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_progress_tween.tween_property(journey_progress, "value", float(learned), 0.5)
	else:
		journey_progress.value = float(learned)
	progress_label.text = "%d / %d" % [learned, LevelManager.total_letters]
	stars_label.text = "⭐ %d" % LevelManager.collected_stars


var _step_bar: HBoxContainer
var _step_name: Label


func _build_step_bar() -> void:
	step_label.visible = false
	var holder: CenterContainer = CenterContainer.new()
	step_label.get_parent().add_child(holder)
	step_label.get_parent().move_child(holder, step_label.get_index())
	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _flat(Color(1, 1, 1, 0.9), 40, 0, Color.TRANSPARENT, 12.0))
	holder.add_child(pill)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	pill.add_child(row)
	_step_bar = HBoxContainer.new()
	_step_bar.add_theme_constant_override("separation", 8)
	row.add_child(_step_bar)
	_step_name = Label.new()
	_step_name.add_theme_font_size_override("font_size", 40)
	_step_name.add_theme_color_override("font_color", COLOR_ACCENT)
	_step_name.custom_minimum_size = Vector2(200, 0)
	row.add_child(_step_name)


func _update_step(step: int) -> void:
	if _step_bar != null:
		_clear_children(_step_bar)
		for i in STEP_NAMES.size():
			var dot: Label = Label.new()
			var current: bool = i == step
			var d: float = 58.0 if current else 46.0
			dot.custom_minimum_size = Vector2(d, d)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			dot.add_theme_font_size_override("font_size", 30 if current else 24)
			var bg: Color = COLOR_GOOD_TEXT if i < step else (COLOR_ACCENT if current else Color("dde3ea"))
			dot.add_theme_color_override("font_color", Color.WHITE if i <= step else Color("8a97a8"))
			dot.add_theme_stylebox_override("normal", _flat(bg, int(d * 0.5), 0, Color.TRANSPARENT, 0.0))
			dot.text = "✔" if i < step else str(i + 1)
			_step_bar.add_child(dot)
			if current:
				dot.pivot_offset = Vector2(d, d) * 0.5
				dot.scale = Vector2(0.5, 0.5)
				dot.create_tween().tween_property(dot, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_step_name.text = str(STEP_NAMES[step]) if step >= 0 and step < STEP_NAMES.size() else ""


func _switch_panel(target: Control) -> void:
	_free_board()
	var panels: Array[Control] = [discover_panel, quiz_panel, build_panel]
	for panel in panels:
		if panel != target:
			panel.visible = false
	target.visible = true
	target.modulate.a = 0.0
	# Glid in från höger men landa på kortets inre marginal (inte x = 0).
	var base_x: float = 0.0
	var holder: Control = target.get_parent() as Control
	if holder is PanelContainer:
		base_x = holder.get_theme_stylebox("panel").get_margin(SIDE_LEFT)
	target.position.x = base_x + 90.0
	if _panel_tween != null and _panel_tween.is_valid():
		_panel_tween.kill()
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "modulate:a", 1.0, 0.3)
	tw.tween_property(target, "position:x", base_x, 0.3)
	_panel_tween = tw
	tw.chain().tween_callback(func() -> void:
		if holder is Container:
			(holder as Container).queue_sort())


func _on_map_button_pressed() -> void:
	AudioManager.play_sfx("tap")
	_go_to_map()


func _go_to_map(play_sound: bool = true) -> void:
	_session_id += 1
	current_screen = Screen.MAP
	_review_mode = false
	_free_board()
	AudioManager.stop_voice()
	_clear_children(game_layer)
	result_overlay.visible = false
	_free_result_rays()
	_refresh_map(_pending_unlock_from)
	_pending_unlock_from = -1
	map_panel.visible = true
	map_panel.modulate.a = 0.0
	create_tween().tween_property(map_panel, "modulate:a", 1.0, 0.25)
	if play_sound:
		AudioManager.play_sfx("whoosh")


func _toggle_mute() -> void:
	var now_muted: bool = not AudioManager.muted
	AudioManager.set_muted(now_muted)
	LevelManager.set_muted(now_muted)
	_update_mute_buttons()
	if not now_muted:
		AudioManager.play_sfx("tap")


func _update_mute_buttons() -> void:
	var icon: String = "🔇" if AudioManager.muted else "🔊"
	mute_button.text = icon
	map_mute_button.text = icon


func _show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.visible = true
	toast_label.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_label, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(toast_label.hide)


# ======================================================================
# Start- och laddskärm
# ======================================================================

func _show_start() -> void:
	current_screen = Screen.START
	start_panel.visible = true
	_loading_time = 0.0
	_loading_done = false
	_title_font = _get_title_font()

	loading_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var fill: StyleBoxFlat = _flat(Color("ffa62b"), 31, 0, Color.TRANSPARENT, 0.0)
	fill.border_width_top = 10
	fill.border_width_bottom = 8
	fill.border_color = Color("ffd166")
	fill.border_blend = true
	loading_bar.add_theme_stylebox_override("fill", fill)
	loading_bar.value = 0.0
	loading_bar.visible = true

	if _bar_marker == null:
		_bar_marker = Label.new()
		_bar_marker.text = "🚂"
		_bar_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		start_panel.add_child(_bar_marker)
	_bar_marker.visible = true

	_style_button(play_button, COLOR_GOOD_TEXT, Color.WHITE, 96)
	if _title_font != null:
		play_button.add_theme_font_override("font", _title_font)
	play_button.visible = false
	if not play_button.pressed.is_connected(_on_play_pressed):
		play_button.pressed.connect(_on_play_pressed)
	if not start_panel.resized.is_connected(_layout_start):
		start_panel.resized.connect(_layout_start)
	_layout_start()


## Räknar om en rektangel i startbildens koordinater till skärmen (bilden fyller skärmen, "covered").
func _start_rect(rect: Rect2) -> Rect2:
	var panel_size: Vector2 = start_panel.size
	if panel_size.x <= 0.0 or panel_size.y <= 0.0:
		panel_size = get_viewport_rect().size
	_start_scale = maxf(panel_size.x / START_IMAGE_SIZE.x, panel_size.y / START_IMAGE_SIZE.y)
	var offset: Vector2 = (panel_size - START_IMAGE_SIZE * _start_scale) * 0.5
	return Rect2(offset + rect.position * _start_scale, rect.size * _start_scale)


func _layout_start() -> void:
	var track: Rect2 = _start_rect(START_TRACK_RECT)
	loading_bar.position = track.position
	loading_bar.size = track.size
	var btn: Rect2 = _start_rect(START_BUTTON_RECT)
	play_button.position = btn.position
	play_button.size = btn.size
	play_button.pivot_offset = btn.size * 0.5
	play_button.add_theme_font_size_override("font_size", int(100.0 * _start_scale))
	if _bar_marker != null:
		_bar_marker.add_theme_font_size_override("font_size", int(118.0 * _start_scale))
		_bar_marker.pivot_offset = Vector2(70, 70) * _start_scale
		_bar_marker.scale = Vector2(-1, 1)


func _process(delta: float) -> void:
	if current_screen != Screen.START or _loading_done:
		return
	_loading_time += delta
	var ratio: float = clampf(_loading_time / LOADING_TIME, 0.0, 1.0)
	loading_bar.value = ratio * 100.0
	if _bar_marker != null:
		var bar_width: float = loading_bar.size.x
		var marker_x: float = loading_bar.position.x + bar_width * ratio - 90.0 * _start_scale
		var marker_y: float = loading_bar.position.y - 62.0 * _start_scale + absf(sin(_loading_time * 10.0)) * -6.0 * _start_scale
		_bar_marker.position = Vector2(maxf(marker_x, loading_bar.position.x - 40.0 * _start_scale), marker_y)
	if ratio >= 1.0:
		_on_loading_finished()


func _on_loading_finished() -> void:
	_loading_done = true
	set_process(false)
	AudioManager.play_sfx("win")
	loading_bar.visible = false
	if _bar_marker != null:
		_bar_marker.visible = false
	play_button.visible = true
	play_button.scale = Vector2.ZERO
	var tw: Tween = play_button.create_tween()
	tw.tween_property(play_button, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse: Tween = play_button.create_tween().set_loops()
	pulse.tween_interval(0.5)
	pulse.tween_property(play_button, "scale", Vector2(1.07, 1.07), 0.45).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play_button, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	play_button.set_meta("pulse", pulse)


func _on_play_pressed() -> void:
	if current_screen != Screen.START:
		return
	if play_button.has_meta("pulse"):
		var pulse: Variant = play_button.get_meta("pulse")
		if pulse is Tween:
			(pulse as Tween).kill()
	AudioManager.play_sfx("whoosh")
	start_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_button.disabled = true
	var tw: Tween = create_tween()
	tw.tween_property(start_panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(start_panel.hide)
	_go_to_map(false)


# ======================================================================
# Kartvy
# ======================================================================

const MAP_STEP: float = 470.0
const MAP_TOP: float = 290.0
const STOP_RADIUS: float = 105.0
const MapPath = preload("res://scripts/map_path.gd")


var _pending_unlock_from: int = -1
var _panel_tween: Tween
var _stop_nodes: Dictionary = {}
var _arusha_marker: TextureRect


func _refresh_map(celebrate_from: int = -1) -> void:
	map_title.text = LevelManager.game_title
	map_subtitle.text = LevelManager.game_subtitle
	_update_map_light_text()
	_clear_children(station_list)
	var count: int = LevelManager.stations.size()
	if count == 0:
		_refresh_dock()
		return
	var current: int = _current_station_index()
	var celebrate: bool = celebrate_from >= 0 and celebrate_from + 1 < count
	var shown_current: int = celebrate_from if celebrate else current
	var width: float = maxf(station_list.size.x, get_viewport_rect().size.x)
	var path: Control = MapPath.new()
	path.custom_minimum_size = Vector2(width, MAP_TOP + MAP_STEP * float(count - 1) + 560.0)
	path.mouse_filter = Control.MOUSE_FILTER_PASS
	var points: PackedVector2Array = PackedVector2Array()
	for i in count:
		points.append(_stop_position(i, width))
	path.set("points", points)
	path.set("reached_index", shown_current)
	station_list.add_child(path)
	_decorate_ground(path, points)
	_stop_nodes.clear()
	for i in count:
		var force_locked: bool = celebrate and i == celebrate_from + 1
		_add_station_stop(path, i, points[i], i == shown_current and not celebrate, force_locked)
	_add_arusha_marker(path, points[shown_current])
	_scroll_map_to.call_deferred(points[shown_current].y)
	_refresh_dock()
	if celebrate:
		_play_unlock.call_deferred(path, celebrate_from, celebrate_from + 1)


## Stationen som är på tur: första upplåsta utan stjärnor, annars den sista.
const GROUND_DECOR: Array = [
	["🌳", 120, 3], ["🌲", 110, 2], ["🌼", 54, 5], ["🌸", 50, 4], ["🌷", 58, 4],
	["🌻", 62, 3], ["🍄", 48, 2], ["🌿", 56, 3],
]


## Träd, blommor och svamp på marken – samma placering varje gång (fast frö), undviker stigen och stoppen.
func _decorate_ground(path: Control, points: PackedVector2Array) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261218
	var w: float = path.custom_minimum_size.x
	var h: float = path.custom_minimum_size.y
	var weights: Array[int] = []
	for i in GROUND_DECOR.size():
		for n in int(GROUND_DECOR[i][2]):
			weights.append(i)
	var y: float = 150.0
	while y < h - 40.0:
		for attempt in 3:
			var x: float = rng.randf_range(10.0, w - 110.0)
			var spec: Array = GROUND_DECOR[weights[rng.randi() % weights.size()]]
			var size_px: float = float(spec[1])
			var c: Vector2 = Vector2(x + size_px * 0.5, y + size_px * 0.5)
			if float(path.call("distance_to_path", c)) < 70.0 + size_px * 0.5:
				continue
			var near_stop: bool = false
			for p in points:
				if Vector2(p.x, p.y + 90.0).distance_to(c) < 220.0 + size_px * 0.4:
					near_stop = true
					break
			if near_stop:
				continue
			var deco: Label = Label.new()
			deco.text = str(spec[0])
			deco.add_theme_font_size_override("font_size", int(size_px))
			deco.position = Vector2(x, y)
			deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
			deco.pivot_offset = Vector2(size_px * 0.5, size_px)
			path.add_child(deco)
			if size_px < 70.0 and rng.randf() < 0.5:
				var sway: Tween = deco.create_tween().set_loops()
				var amount: float = rng.randf_range(6.0, 12.0)
				var dur: float = rng.randf_range(0.9, 1.6)
				deco.rotation_degrees = -amount
				sway.tween_property(deco, "rotation_degrees", amount, dur).set_trans(Tween.TRANS_SINE)
				sway.tween_property(deco, "rotation_degrees", -amount, dur).set_trans(Tween.TRANS_SINE)
		y += rng.randf_range(70.0, 110.0)


func _current_station_index() -> int:
	for i in LevelManager.stations.size():
		if LevelManager.is_station_unlocked(i) and LevelManager.get_station_stars(i) == 0:
			return i
	return LevelManager.stations.size() - 1


func _stop_position(index: int, width: float) -> Vector2:
	var x: float = width * 0.5 + width * 0.27 * sin(float(index) * 1.35 + 0.6)
	return Vector2(x, MAP_TOP + MAP_STEP * float(index))


func _scroll_map_to(y: float) -> void:
	var sc: ScrollContainer = _map_scroll()
	await get_tree().process_frame
	var target: int = int(maxf(0.0, y - sc.size.y * 0.42))
	var tw: Tween = sc.create_tween()
	tw.tween_property(sc, "scroll_vertical", target, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _add_station_stop(parent: Control, index: int, center: Vector2, is_current: bool, force_locked: bool = false) -> void:
	var station: Dictionary = LevelManager.get_station(index)
	var unlocked: bool = LevelManager.is_station_unlocked(index) and not force_locked
	_stop_nodes[index] = {}
	var stars: int = LevelManager.get_station_stars(index)
	var base: Color = station["color"]
	var bg: Color = base if unlocked else base.lerp(Color("c3cad3"), 0.7)
	var font: Font = _get_title_font()

	if is_current:
		var glow: Panel = Panel.new()
		var gsize: float = STOP_RADIUS * 2.0 + 70.0
		glow.size = Vector2(gsize, gsize)
		glow.position = center - glow.size * 0.5
		glow.pivot_offset = glow.size * 0.5
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.add_theme_stylebox_override("panel", _flat(Color(1, 0.95, 0.55, 0.65), int(gsize * 0.5), 0, Color.TRANSPARENT, 0.0))
		parent.add_child(glow)
		var gt: Tween = glow.create_tween().set_loops()
		gt.tween_property(glow, "scale", Vector2(1.18, 1.18), 0.8).set_trans(Tween.TRANS_SINE)
		gt.parallel().tween_property(glow, "modulate:a", 0.35, 0.8).set_trans(Tween.TRANS_SINE)
		gt.tween_property(glow, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
		gt.parallel().tween_property(glow, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)

	# själva stoppet: rund knapp med ikon
	var btn: Button = Button.new()
	btn.size = Vector2(STOP_RADIUS, STOP_RADIUS) * 2.0
	btn.position = center - btn.size * 0.5
	btn.pivot_offset = btn.size * 0.5
	btn.focus_mode = Control.FOCUS_NONE
	var circle: StyleBoxFlat = _flat(bg, int(STOP_RADIUS), 14, bg.darkened(0.3), 0.0)
	circle.border_width_left = 10
	circle.border_width_right = 10
	circle.border_width_top = 10
	circle.border_color = Color.WHITE if unlocked else Color("eef1f5")
	circle.shadow_color = Color(0.05, 0.2, 0.1, 0.3)
	circle.shadow_size = 14
	circle.shadow_offset = Vector2(0, 8)
	var pressed_box: StyleBoxFlat = circle.duplicate() as StyleBoxFlat
	pressed_box.bg_color = bg.darkened(0.12)
	pressed_box.shadow_offset = Vector2(0, 2)
	for state in ["normal", "hover", "disabled", "focus"]:
		btn.add_theme_stylebox_override(state, circle)
	btn.add_theme_stylebox_override("pressed", pressed_box)
	btn.add_theme_stylebox_override("hover_pressed", pressed_box)
	var icon: Label = Label.new()
	icon.text = str(station["emoji"])
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 112)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		icon.modulate = Color(1, 1, 1, 0.45)
	btn.add_child(icon)
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	btn.disabled = not unlocked
	if unlocked:
		btn.button_down.connect(_on_station_button_down)
		btn.pressed.connect(_on_station_card_pressed.bind(index))
	parent.add_child(btn)
	_stop_nodes[index]["button"] = btn
	if is_current:
		_pulse_stop(btn)

	# stationsnummer uppe till vänster
	var number: Label = _badge_label(str(index + 1), 40, Color.WHITE, bg.darkened(0.35) if unlocked else Color("9aa3ad"), 34)
	number.position = center + Vector2(-STOP_RADIUS - 6.0, -STOP_RADIUS - 6.0)
	parent.add_child(number)

	# hänglås eller stjärnor
	if not unlocked:
		var lock: Label = _badge_label("🔒", 44, Color.WHITE, Color.WHITE, 42)
		lock.position = center + Vector2(STOP_RADIUS - 70.0, STOP_RADIUS - 70.0)
		parent.add_child(lock)
		_stop_nodes[index]["lock"] = lock
	elif stars > 0:
		var star_pill: Label = Label.new()
		star_pill.text = _stars_text(stars)
		star_pill.add_theme_font_size_override("font_size", 40)
		star_pill.add_theme_stylebox_override("normal", _flat(Color.WHITE, 30, 6, Color("e0a100"), 8.0))
		star_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(star_pill)
		var ps: Vector2 = star_pill.get_combined_minimum_size()
		star_pill.position = Vector2(center.x - ps.x * 0.5, center.y - STOP_RADIUS - ps.y + 12.0)
		if LevelManager.has_crown(index):
			var crown: Label = Label.new()
			crown.name = "Crown"
			crown.text = "👑"
			crown.add_theme_font_size_override("font_size", 64)
			crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
			crown.rotation_degrees = 18.0
			parent.add_child(crown)
			crown.position = Vector2(center.x + STOP_RADIUS * 0.45, center.y - STOP_RADIUS - 50.0)

	# "LUAJ!"-bubbla över stationen som är på tur
	if is_current and unlocked and stars == 0:
		var bubble: Label = Label.new()
		bubble.text = "▶ LUAJ!"
		bubble.add_theme_font_size_override("font_size", 50)
		bubble.add_theme_color_override("font_color", Color.WHITE)
		var bb: StyleBoxFlat = _flat(COLOR_GOOD_TEXT, 36, 8, COLOR_GOOD_TEXT.darkened(0.3), 12.0)
		bb.content_margin_left = 30.0
		bb.content_margin_right = 30.0
		bubble.add_theme_stylebox_override("normal", bb)
		if font != null:
			bubble.add_theme_font_override("font", font)
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(bubble)
		var bsz: Vector2 = bubble.get_combined_minimum_size()
		bubble.position = Vector2(center.x - bsz.x * 0.5, center.y - STOP_RADIUS - bsz.y - 34.0)
		var bt: Tween = bubble.create_tween().set_loops()
		bt.tween_property(bubble, "position:y", bubble.position.y - 14.0, 0.5).set_trans(Tween.TRANS_SINE)
		bt.tween_property(bubble, "position:y", bubble.position.y, 0.5).set_trans(Tween.TRANS_SINE)

	# namn och bokstäver under stoppet
	var info: VBoxContainer = VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 6)
	var title: Label = Label.new()
	title.text = str(station["name_al"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color.WHITE if unlocked else Color("eef1f5"))
	title.add_theme_color_override("font_outline_color", bg.darkened(0.5))
	title.add_theme_constant_override("outline_size", 18)
	if font != null:
		title.add_theme_font_override("font", font)
	info.add_child(title)
	var chips: HBoxContainer = HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_theme_constant_override("separation", 8)
	var letters: PackedStringArray = str(station["preview"]).split(" ", false)
	for k in letters.size():
		var chip: Label = Label.new()
		chip.text = letters[k]
		chip.custom_minimum_size = Vector2(60, 0)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var letter_color: Color = Color(str(CHIP_COLORS[(index + k) % CHIP_COLORS.size()]))
		if not unlocked:
			letter_color = Color("9aa3ad")
		chip.add_theme_color_override("font_color", letter_color)
		chip.add_theme_font_size_override("font_size", 36)
		chip.add_theme_stylebox_override("normal", _flat(Color(1, 1, 1, 0.95 if unlocked else 0.7), 16, 5, Color(0, 0, 0, 0.12), 6.0))
		if font != null:
			chip.add_theme_font_override("font", font)
		chips.add_child(chip)
	info.add_child(chips)
	parent.add_child(info)
	var isz: Vector2 = info.get_combined_minimum_size()
	info.size = isz
	info.position = Vector2(center.x - isz.x * 0.5, center.y + STOP_RADIUS + 14.0)


## Firande när en ny station låses upp: stigen ritas fram, Arusha hoppar dit, låset spricker.
func _play_unlock(path: Control, from: int, to: int) -> void:
	var session: int = _session_id
	await get_tree().create_timer(0.8).timeout
	if session != _session_id or current_screen != Screen.MAP or not is_instance_valid(path):
		return
	var target: Vector2 = path.call("point_at", float(to))
	_scroll_map_to(target.y)
	AudioManager.play_sfx("whoosh")

	# 1) stigen ritas fram och Arusha hoppar längs den
	var bear: TextureRect = _arusha_marker
	if bear != null and bear.has_meta("bob"):
		(bear.get_meta("bob") as Tween).kill()
	var travel: float = 1.6
	var width: float = path.custom_minimum_size.x
	var p_from: Vector2 = path.call("point_at", float(from))
	var p_to: Vector2 = path.call("point_at", float(to))
	# Startar exakt där Arusha står (bredvid stoppet) och landar bredvid nästa stopp – inget ryck.
	var off_from: Vector2 = (bear.position - p_from) if bear != null else Vector2.ZERO
	var off_to: Vector2 = _arusha_spot(p_to, width) - p_to
	var tw: Tween = path.create_tween()
	tw.tween_method(func(v: float) -> void:
		path.set("progress", v)
		if bear != null and is_instance_valid(bear):
			var f: float = clampf(v - float(from), 0.0, 1.0)
			var hop: float = absf(sin(f * PI * 3.0)) * 70.0
			bear.position = path.call("point_at", v) + off_from.lerp(off_to, f) - Vector2(0, hop)
	, float(from), float(to), travel).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var hops: Tween = create_tween()
	for k in 3:
		hops.tween_callback(AudioManager.play_sfx.bind("pop"))
		hops.tween_interval(travel / 3.0)
	await tw.finished
	if session != _session_id or current_screen != Screen.MAP:
		return

	# 2) hänglåset skakar och spricker
	var nodes: Dictionary = _stop_nodes.get(to, {})
	var lock: Control = nodes.get("lock", null)
	if lock != null and is_instance_valid(lock):
		lock.pivot_offset = lock.size * 0.5
		var shake: Tween = lock.create_tween()
		for k in 6:
			shake.tween_property(lock, "rotation_degrees", 18.0 if k % 2 == 0 else -18.0, 0.06)
		shake.tween_property(lock, "rotation_degrees", 0.0, 0.05)
		shake.tween_property(lock, "scale", Vector2(1.6, 1.6), 0.12)
		await shake.finished
		var lock_center: Vector2 = lock.position + lock.size * 0.5
		_map_burst(path, lock_center, ["💥", "✨", "⭐"], 10, 150.0)
		AudioManager.play_sfx("correct")
		lock.queue_free()
		await get_tree().create_timer(0.25).timeout
	if session != _session_id or current_screen != Screen.MAP:
		return

	# 3) kartan i nytt läge: stationen får färg och poppar upp med konfetti
	_refresh_map()
	var fresh: Dictionary = _stop_nodes.get(to, {})
	var btn: Control = fresh.get("button", null)
	if btn != null:
		Fx.kill(btn, "pulse")
		btn.scale = Vector2(0.4, 0.4)
		var pop: Tween = btn.create_tween()
		pop.tween_property(btn, "scale", Vector2(1.2, 1.2), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(btn, "scale", Vector2.ONE, 0.2)
		pop.tween_callback(_pulse_stop.bind(btn))
		var new_path: Control = station_list.get_child(0) if station_list.get_child_count() > 0 else null
		if new_path != null:
			_map_burst(new_path, btn.position + btn.size * 0.5, ["🎉", "🎊", "⭐", "✨"], 16, 230.0)
	AudioManager.play_sfx("win")


## Den aktuella stationen andas långsamt (tweenen sparas så att upplåsnings-poppen kan ta över).
func _pulse_stop(btn: Control) -> void:
	Fx.kill(btn, "pulse")
	btn.scale = Vector2.ONE
	var pulse: Tween = btn.create_tween().set_loops()
	btn.set_meta("pulse", pulse)
	pulse.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(btn, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)


func _map_burst(parent: Control, at: Vector2, symbols: Array, count: int, distance: float) -> void:
	for i in count:
		var p: Label = Label.new()
		p.text = str(symbols[i % symbols.size()])
		p.add_theme_font_size_override("font_size", 54)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.position = at - Vector2(27, 27)
		parent.add_child(p)
		var angle: float = TAU * float(i) / float(count) + randf() * 0.3
		var dist: float = distance * (0.6 + randf() * 0.6)
		var tw: Tween = p.create_tween().set_parallel(true)
		tw.tween_property(p, "position", p.position + Vector2(cos(angle), sin(angle)) * dist, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", randf_range(-1.5, 1.5), 0.7)
		tw.tween_property(p, "modulate:a", 0.0, 0.5).set_delay(0.35)
		tw.chain().tween_callback(p.queue_free)


## Var Arusha står vid ett stopp: bredvid stationen, på den sida som har mest plats.
func _arusha_spot(center: Vector2, width: float) -> Vector2:
	var on_right: bool = center.x < width * 0.5
	return Vector2(center.x + (STOP_RADIUS + 10.0 if on_right else -STOP_RADIUS - 160.0), center.y - 40.0)


func _add_arusha_marker(parent: Control, center: Vector2) -> void:
	var bear: TextureRect = TextureRect.new()
	bear.texture = _load_texture("res://images/games/bear.png")
	bear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bear.size = Vector2(150, 150)
	bear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bear.position = _arusha_spot(center, parent.custom_minimum_size.x)
	parent.add_child(bear)
	ArushaAvatar.dress(bear, LevelManager.equipped)
	_arusha_marker = bear
	var tw: Tween = bear.create_tween().set_loops()
	bear.set_meta("bob", tw)
	tw.tween_property(bear, "position:y", bear.position.y - 22.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bear, "position:y", bear.position.y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _badge_label(text: String, size_px: int, fg: Color, bg: Color, radius: int) -> Label:
	return UiKit.badge(text, size_px, fg, bg, radius)


func _style_map_header() -> void:
	_map_scroll().scroll_deadzone = 18
	UiKit.make_touch_scroll(_map_scroll())
	var font: Font = _get_title_font()
	if font != null:
		map_title.add_theme_font_override("font", font)
		map_subtitle.add_theme_font_override("font", font)
	map_title.add_theme_font_size_override("font_size", 104)
	map_title.add_theme_color_override("font_color", COLOR_ACCENT)
	map_title.add_theme_color_override("font_outline_color", Color.WHITE)
	map_title.add_theme_constant_override("outline_size", 28)
	map_title.add_theme_color_override("font_shadow_color", Color(0.05, 0.2, 0.45, 0.35))
	map_title.add_theme_constant_override("shadow_offset_y", 8)
	map_subtitle.add_theme_font_size_override("font_size", 46)
	map_subtitle.add_theme_color_override("font_color", Color("8a4b14"))
	var banner: StyleBoxFlat = _flat(Color("fff3d6"), 40, 8, Color("e0a100"), 14.0)
	banner.content_margin_left = 40.0
	banner.content_margin_right = 40.0
	map_subtitle.add_theme_stylebox_override("normal", banner)
	map_subtitle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_subtitle.autowrap_mode = TextServer.AUTOWRAP_OFF
	map_progress_label.add_theme_font_size_override("font_size", 42)
	map_progress_label.add_theme_color_override("font_color", Color.WHITE)
	var pill: StyleBoxFlat = _flat(Color(0.12, 0.42, 0.2, 0.82), 34, 0, Color.TRANSPARENT, 12.0)
	pill.content_margin_left = 34.0
	pill.content_margin_right = 34.0
	map_progress_label.add_theme_stylebox_override("normal", pill)
	map_progress_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_progress_label.autowrap_mode = TextServer.AUTOWRAP_OFF


var _map_scroll_at_press: int = 0


func _map_scroll() -> ScrollContainer:
	return station_list.get_parent() as ScrollContainer


func _on_station_button_down() -> void:
	_map_scroll_at_press = _map_scroll().scroll_vertical


## Startar bara stationen om fingret inte har scrollat listan.
func _on_station_card_pressed(index: int) -> void:
	if absi(_map_scroll().scroll_vertical - _map_scroll_at_press) > 12:
		return
	_start_station(index)


func _stars_text(stars: int) -> String:
	return "⭐".repeat(stars) + "⚪".repeat(3 - stars)


# ======================================================================
# Station
# ======================================================================

func _start_station(index: int) -> void:
	if not LevelManager.is_station_unlocked(index):
		AudioManager.play_sfx("wrong")
		return
	_session_id += 1
	_pending_unlock_from = -1
	station_index = index
	station_letters = LevelManager.get_letters(index)
	build_words = _pick_build_words(LevelManager.get_build_words(index))
	mistakes = 0
	score = 0
	AudioManager.play_sfx("whoosh")
	map_panel.visible = false
	result_overlay.visible = false
	_free_result_rays()
	var st: Dictionary = LevelManager.get_station(index)
	%Backdrop.set("tint", st.get("color", COLOR_PRIMARY))
	var accent: Color = st.get("color", COLOR_PRIMARY)
	journey_progress.add_theme_stylebox_override("fill", _flat(accent, 22, 0, Color.TRANSPARENT, 0.0))
	_style_button(map_button, accent.darkened(0.1), Color.WHITE, 58)
	_update_hud(false)
	_start_discover()
	_station_intro(st)


# ---------- Moment 1: Upptäck & Lyssna ----------

func _start_discover() -> void:
	current_screen = Screen.DISCOVER
	discover_index = 0
	_update_step(0)
	_show_discover_letter()


func _show_discover_letter() -> void:
	_switch_panel(discover_panel)
	var entry: Dictionary = station_letters[discover_index]
	var letter: String = str(entry["letter"])
	discover_counter.text = "Shkronja %d nga %d" % [discover_index + 1, station_letters.size()]
	letter_button.text = "%s %s" % [letter, letter.to_lower()]
	var accent: Color = LevelManager.get_station(station_index).get("color", COLOR_PRIMARY)
	# Samma 3D-stil som övriga knappar (trycks ner), men i stationens färg.
	UiKit.style_button(letter_button, accent, Color.WHITE, -1, 36, 20.0)
	letter_button.add_theme_color_override("font_outline_color", accent.darkened(0.45))
	letter_button.add_theme_constant_override("outline_size", 26)
	word_label.text = _highlight_word(str(entry["word_al"]), letter)
	translation_label.visible = false
	hint_label.text = "🗣 %s" % str(entry["phonetic_hint"])
	_set_image(entry, image_holder, image_rect, image_fallback)
	next_button.text = "Tjetra ▶" if discover_index < station_letters.size() - 1 else "Te pyetjet ▶"
	LevelManager.mark_letter_learned(letter)
	_bounce(letter_button, 1.12)
	AudioManager.play_voice(str(entry["audio_letter_path"]), str(entry["letter_name"]))


func _on_letter_pressed() -> void:
	if current_screen != Screen.DISCOVER:
		return
	var entry: Dictionary = station_letters[discover_index]
	AudioManager.play_sfx("pop")
	_bounce(letter_button, 1.25)
	_wiggle(letter_button)
	AudioManager.play_voice(str(entry["audio_letter_path"]), str(entry["letter_name"]))


func _on_listen_pressed() -> void:
	if current_screen != Screen.DISCOVER:
		return
	var entry: Dictionary = station_letters[discover_index]
	_bounce(listen_button, 1.08)
	AudioManager.play_voice_sequence([
		{"path": str(entry["audio_letter_path"]), "text": str(entry["letter_name"])},
		{"path": str(entry["audio_word_path"]), "text": str(entry["word_al"])},
	])


func _on_discover_next() -> void:
	if current_screen != Screen.DISCOVER:
		return
	AudioManager.play_sfx("tap")
	score += 10
	discover_index += 1
	if discover_index < station_letters.size():
		_show_discover_letter()
	else:
		_start_trace()


# ---------- Moment 2: Hitta rätt ord ----------

func _start_quiz() -> void:
	current_screen = Screen.QUIZ
	quiz_queue.assign(station_letters)
	quiz_queue.shuffle()
	quiz_index = 0
	_update_step(2)
	_show_quiz_question()


func _show_quiz_question() -> void:
	_switch_panel(quiz_panel)
	quiz_locked = false
	quiz_first_try = true
	var target: Dictionary = quiz_queue[quiz_index]
	quiz_counter.text = "Pyetja %d nga %d" % [quiz_index + 1, quiz_queue.size()]
	question_label.text = "Cila fjalë fillon me shkronjën  %s ?" % str(target["letter"])
	quiz_feedback.text = "Prek figurën e duhur!"
	quiz_feedback.add_theme_color_override("font_color", COLOR_TEXT)
	_clear_children(options_grid)
	var options_station: int = int(target.get("station", station_index))
	var options: Array[Dictionary] = LevelManager.get_quiz_options(options_station, target, 4)
	for i in options.size():
		var option: Dictionary = options[i]
		var btn: Button = _make_option_button(option)
		options_grid.add_child(btn)
		btn.pressed.connect(_on_option_pressed.bind(btn, option, target))
		btn.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(btn, "modulate:a", 1.0, 0.2)
	AudioManager.play_voice(str(target["audio_letter_path"]), str(target["letter_name"]))


func _make_option_button(option: Dictionary) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0, 360)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_button(btn, Color("eef4fb"), COLOR_TEXT, 40)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	var texture: Texture2D = _load_texture(str(option["image_path"]))
	if texture != null:
		var pic: TextureRect = TextureRect.new()
		pic.texture = texture
		pic.custom_minimum_size = Vector2(0, 190)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
	else:
		var emoji: Label = Label.new()
		emoji.text = str(option["emoji"])
		emoji.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emoji.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emoji.add_theme_font_size_override("font_size", 130)
		box.add_child(emoji)
	var word: Label = Label.new()
	word.text = str(option["word_al"])
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.add_theme_font_size_override("font_size", 56)
	word.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(word)
	btn.add_child(box)
	return btn


func _on_option_pressed(btn: Button, option: Dictionary, target: Dictionary) -> void:
	if quiz_locked or current_screen != Screen.QUIZ:
		return
	if str(option["letter"]) == str(target["letter"]):
		quiz_locked = true
		_paint_button(btn, COLOR_GOOD)
		_bounce(btn, 1.08)
		_confetti(btn.global_position + btn.size * 0.5, 40)
		AudioManager.play_sfx("correct")
		if _review_mode and quiz_first_try:
			LevelManager.reduce_letter_error(str(target["letter"]))
		if quiz_first_try:
			score += 100
			LevelManager.add_collected_stars(1)
			_fly_star(btn.global_position + btn.size * 0.5)
		else:
			score += 50
		quiz_feedback.text = "Saktë! %s fillon me %s 🎉" % [str(option["word_al"]), str(target["letter"])]
		quiz_feedback.add_theme_color_override("font_color", COLOR_GOOD_TEXT)
		AudioManager.play_voice(str(option["audio_word_path"]), str(option["word_al"]))
		var session: int = _session_id
		await get_tree().create_timer(1.3).timeout
		if session != _session_id or current_screen != Screen.QUIZ:
			return
		quiz_index += 1
		if quiz_index < quiz_queue.size():
			_show_quiz_question()
		elif _review_mode:
			_finish_review()
		else:
			_start_pairs()
	else:
		quiz_first_try = false
		mistakes += 1
		LevelManager.add_letter_error(str(target["letter"]))
		_paint_button(btn, COLOR_BAD)
		btn.disabled = true
		_shake(btn)
		AudioManager.play_sfx("wrong")
		quiz_feedback.text = "Jo – %s fillon me %s. Provo përsëri!" % [str(option["word_al"]), str(option["letter"])]
		quiz_feedback.add_theme_color_override("font_color", COLOR_ACCENT)


func _on_quiz_listen_pressed() -> void:
	if current_screen != Screen.QUIZ or quiz_index >= quiz_queue.size():
		return
	var target: Dictionary = quiz_queue[quiz_index]
	_bounce(quiz_listen_button, 1.1)
	AudioManager.play_voice(str(target["audio_letter_path"]), str(target["letter_name"]))


# ---------- Moment 3: Bygg ordet ----------

func _start_build() -> void:
	if build_words.is_empty():
		_start_mini_game()
		return
	current_screen = Screen.BUILD
	build_index = 0
	_update_step(4)
	_show_build_word()


func _show_build_word() -> void:
	_switch_panel(build_panel)
	build_locked = false
	build_word_mistakes = 0
	build_progress = 0
	var word: Dictionary = build_words[build_index]
	build_target.assign(word["tiles"])
	build_counter.text = "Fjala %d nga %d" % [build_index + 1, build_words.size()]
	build_prompt.text = "Ndërto fjalën për figurën!"
	build_feedback.text = "Prek shkronjat sipas radhës."
	build_feedback.add_theme_color_override("font_color", COLOR_TEXT)
	_set_image(word, build_image_holder, build_image_rect, build_image_fallback)

	_clear_children(slots_row)
	slot_labels.clear()
	for i in build_target.size():
		var slot: Label = Label.new()
		slot.custom_minimum_size = Vector2(130, 150)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_theme_font_size_override("font_size", 72)
		slot.add_theme_stylebox_override("normal", _flat(Color(1, 1, 1, 0.75), 26, 8, COLOR_LOCKED, 8.0))
		slot.text = ""
		slots_row.add_child(slot)
		slot_labels.append(slot)

	_clear_children(tiles_row)
	var pool: Array[String] = []
	pool.assign(build_target)
	var distractor_count: int = clampi(MAX_TILES - build_target.size(), 0, 2)
	pool.append_array(LevelManager.get_distractor_tiles(station_index, build_target, distractor_count))
	pool.shuffle()
	# Brickbredd efter tillgängligt utrymme så att sex brickor med digrafer (DH, GJ, ZH …) alltid får plats.
	var sep: float = float(tiles_row.get_theme_constant("separation"))
	var avail: float = tiles_row.size.x if tiles_row.size.x > 100.0 else get_viewport_rect().size.x - 160.0
	var tile_w: float = clampf((avail - sep * float(pool.size() - 1)) / float(pool.size()), 104.0, 140.0)
	var has_digraph: bool = false
	for t in pool:
		if t.length() > 1:
			has_digraph = true
	for i in pool.size():
		var tile: Button = Button.new()
		tile.text = pool[i]
		tile.custom_minimum_size = Vector2(tile_w, 160)
		var fs: int = 68 if not has_digraph else (56 if tile_w >= 130.0 else 50)
		UiKit.style_button(tile, COLOR_TILE, COLOR_TEXT, fs, 36, 8.0)
		tiles_row.add_child(tile)
		tile.pressed.connect(_on_tile_pressed.bind(tile))
		tile.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_interval(0.06 * i)
		tw.tween_property(tile, "modulate:a", 1.0, 0.2)


func _on_tile_pressed(tile: Button) -> void:
	if build_locked or tile.disabled or current_screen != Screen.BUILD:
		return
	var expected: String = build_target[build_progress]
	if tile.text == expected:
		AudioManager.play_sfx("pop")
		tile.disabled = true
		create_tween().tween_property(tile, "modulate:a", 0.25, 0.2)
		var slot: Label = slot_labels[build_progress]
		slot.text = expected
		slot.add_theme_stylebox_override("normal", _flat(COLOR_GOOD, 26, 8, COLOR_GOOD.darkened(0.3), 8.0))
		_bounce(slot, 1.3)
		build_progress += 1
		if build_progress >= build_target.size():
			_on_build_word_complete()
	else:
		mistakes += 1
		build_word_mistakes += 1
		AudioManager.play_sfx("wrong")
		_shake(tile)
		_flash(tile, COLOR_BAD)
		if build_word_mistakes >= 3:
			build_feedback.text = "Ndihmë: shkronja tjetër është  %s" % expected
		else:
			build_feedback.text = "Jo tamam – cila shkronjë vjen tani?"
		build_feedback.add_theme_color_override("font_color", COLOR_ACCENT)


func _on_build_word_complete() -> void:
	build_locked = true
	var word: Dictionary = build_words[build_index]
	score += maxi(40, 100 - 20 * build_word_mistakes)
	_confetti(slots_row.global_position + slots_row.size * 0.5, 60)
	AudioManager.play_sfx("correct")
	if build_word_mistakes == 0:
		LevelManager.add_collected_stars(1)
		_fly_star(slots_row.global_position + slots_row.size * 0.5)
	build_feedback.text = "🎉 Bravo! %s" % str(word["word_al"])
	build_feedback.add_theme_color_override("font_color", COLOR_GOOD_TEXT)
	for i in slot_labels.size():
		var slot: Label = slot_labels[i]
		var tw: Tween = create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_callback(_bounce.bind(slot, 1.25))
	AudioManager.play_voice(str(word["audio_word_path"]), str(word["word_al"]))
	var session: int = _session_id
	await get_tree().create_timer(1.7).timeout
	if session != _session_id or current_screen != Screen.BUILD:
		return
	build_index += 1
	LevelManager.bump_stat("words")
	if build_index < build_words.size():
		_show_build_word()
	else:
		_start_mini_game()


func _on_build_listen_pressed() -> void:
	if current_screen != Screen.BUILD or build_index >= build_words.size():
		return
	var word: Dictionary = build_words[build_index]
	_bounce(build_listen_button, 1.06)
	AudioManager.play_voice(str(word["audio_word_path"]), str(word["word_al"]))


# ---------- Moment: Shkruaj (skriv bokstaven) och Çifto (stor/liten) ----------

var _current_board: Control
var _review_mode: bool = false


func _show_board(board: Control) -> void:
	_free_board()
	for panel in [discover_panel, quiz_panel, build_panel]:
		(panel as Control).visible = false
	_current_board = board
	%Content.add_child(board)
	board.modulate.a = 0.0
	board.create_tween().tween_property(board, "modulate:a", 1.0, 0.3)


func _free_board() -> void:
	if _current_board != null and is_instance_valid(_current_board):
		_current_board.queue_free()
	_current_board = null


func _start_trace() -> void:
	current_screen = Screen.TRACE
	_update_step(1)
	var picks: Array[Dictionary] = []
	picks.assign(station_letters)
	picks.shuffle()
	picks.resize(mini(2, picks.size()))
	var board: VBoxContainer = TraceBoard.new()
	_show_board(board)
	var station: Dictionary = LevelManager.get_station(station_index)
	board.call("setup", picks, station.get("color", COLOR_PRIMARY))
	var session: int = _session_id
	board.connect("finished", func(m: int) -> void:
		# Ritmissar sänker poängen men inte stjärnorna – skrivandet är övning.
		if session == _session_id and current_screen == Screen.TRACE:
			score += maxi(20, 50 - 10 * m)
			_start_quiz())


func _start_pairs() -> void:
	current_screen = Screen.PAIRS
	_update_step(3)
	var board: VBoxContainer = PairBoard.new()
	_show_board(board)
	board.call("setup", station_letters)
	var session: int = _session_id
	board.connect("finished", func(m: int) -> void:
		if session == _session_id and current_screen == Screen.PAIRS:
			mistakes += m
			score += maxi(20, 80 - 20 * m)
			_start_build())


# ---------- Përsërit (repetition av svåra bokstäver) ----------

func _start_review() -> void:
	var weak: Array[String] = LevelManager.weak_letters(6)
	if weak.is_empty():
		_show_toast("Bravo! Nuk ka shkronja për të përsëritur.")
		return
	_session_id += 1
	_review_mode = true
	AudioManager.play_sfx("whoosh")
	map_panel.visible = false
	result_overlay.visible = false
	station_index = -1
	mistakes = 0
	score = 0
	quiz_queue.clear()
	for l in weak:
		var entry: Dictionary = LevelManager.find_letter(l)
		if not entry.is_empty():
			quiz_queue.append(entry)
	if quiz_queue.is_empty():
		_review_mode = false
		map_panel.visible = true
		_show_toast("Bravo! Nuk ka shkronja për të përsëritur.")
		return
	_update_hud(false)
	station_label.text = "🔁 Përsëritje"
	_show_review_step()
	current_screen = Screen.QUIZ
	quiz_index = 0
	_show_quiz_question()


## Under repetitionen visar stegraden bara "🔁 Përsëritje" i stället för stationens sex steg.
func _show_review_step() -> void:
	if _step_bar != null:
		_clear_children(_step_bar)
	if _step_name != null:
		_step_name.text = "🔁 Përsërit shkronjat e vështira"


func _finish_review() -> void:
	_review_mode = false
	LevelManager.bump_stat("reviews")
	LevelManager.add_collected_stars(1)
	_go_to_map()
	_show_toast("🔁 Bravo! Përsëritja mbaroi. +1 ⭐")


# ---------- Knappraden på kartan och helskärmsvyer ----------

var _dock: HBoxContainer
var _open_screen: Control


func _refresh_dock() -> void:
	if _dock == null:
		_dock = HBoxContainer.new()
		_dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_dock.offset_top = -210.0
		_dock.offset_bottom = -30.0
		_dock.alignment = BoxContainer.ALIGNMENT_CENTER
		_dock.add_theme_constant_override("separation", 14)
		_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_panel.add_child(_dock)
	_clear_children(_dock)
	_dock_button("📒", "Albumi", Color("ff70a6"), "album")
	_dock_button("🐻", "Arusha", Color("f4a261"), "wardrobe")
	_dock_button("🎨", "Ngjyros", Color("ff8fab"), "coloring")
	_dock_button("🎮", "Lojëra", Color("2bb673"), "arcade")
	var weak: int = LevelManager.weak_letters(6).size()
	if weak > 0:
		_dock_button("🔁", "Përsërit", Color("9d4edd"), "review", weak)
	if LevelManager.is_journey_complete():
		_dock_button("🎓", "Diplomë", Color("e63946"), "diploma")
	# sex knappar får plats: bredden delas på antalet
	var n: int = _dock.get_child_count()
	var w: float = minf(180.0, (get_viewport_rect().size.x - 40.0 - 14.0 * float(n - 1)) / float(n))
	for b in _dock.get_children():
		(b as Control).custom_minimum_size = Vector2(w, 180)
		var dot: Node = b.get_node_or_null("Badge")
		if dot != null:
			(dot as Control).position = Vector2(w - 48.0, -14)
	_refresh_corner_buttons()


# ---------- Kugghjul (föräldrar) och dagens gåva ----------

var _parents_button: Button
var _gift_button: Button


func _refresh_corner_buttons() -> void:
	if _parents_button == null:
		var row: Control = map_mute_button.get_parent()
		var spacer: Control = row.get_node_or_null("MapHeaderSpacer")
		_parents_button = UiKit.button("⚙️", Color(1, 1, 1, 0.55), COLOR_TEXT, 54, Vector2(120, 120))
		_parents_button.name = "ParentsButton"
		_parents_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_parents_button.pressed.connect(func() -> void:
			AudioManager.play_sfx("tap")
			open_screen("parents"))
		row.add_child(_parents_button)
		row.move_child(_parents_button, 0)
		if spacer != null:
			spacer.visible = false
	if _gift_button == null:
		_gift_button = UiKit.button("🎁", Color("ffd166"), COLOR_TEXT, 86, Vector2(150, 150))
		_gift_button.name = "GiftButton"
		_gift_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_gift_button.offset_left = -186.0
		_gift_button.offset_right = -36.0
		_gift_button.offset_top = 430.0
		_gift_button.offset_bottom = 580.0
		_gift_button.pressed.connect(_open_daily_gift)
		map_panel.add_child(_gift_button)
		var wob: Tween = _gift_button.create_tween().set_loops()
		_gift_button.pivot_offset = Vector2(75, 75)
		wob.tween_property(_gift_button, "rotation_degrees", -9.0, 0.18)
		wob.tween_property(_gift_button, "rotation_degrees", 9.0, 0.24)
		wob.tween_property(_gift_button, "rotation_degrees", 0.0, 0.18)
		wob.tween_interval(1.6)
	_gift_button.visible = LevelManager.can_claim_gift()


func _open_daily_gift() -> void:
	var got: Dictionary = LevelManager.claim_daily_gift()
	_gift_button.visible = false
	if got.is_empty():
		return
	AudioManager.play_sfx("win")
	var shade: ColorRect = ColorRect.new()
	shade.name = "GiftPopup"
	shade.color = Color(0.05, 0.1, 0.25, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _flat(Color.WHITE, 60, 14, Color("e0a100"), 40.0))
	card.custom_minimum_size = Vector2(820, 0)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	shade.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)
	box.add_child(UiKit.label("🎁", 190))
	box.add_child(UiKit.label("Dhurata e ditës!", 76, COLOR_ACCENT, Color.WHITE, 18))
	box.add_child(UiKit.label("+%d ⭐" % int(got["stars"]), 110, Color("f4a300"), Color("1d3557"), 22))
	var streak: int = int(got["streak"])
	var streak_text: String = "🔥 %d ditë radhazi!" % streak if streak > 1 else "Kthehu nesër për më shumë yje!"
	box.add_child(UiKit.label(streak_text, 46, COLOR_TEXT))
	var ok_button: Button = UiKit.button("Faleminderit! 👍", Color("2bb673"), Color.WHITE, 50, Vector2(600, 140))
	ok_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ok_button)
	ok_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("tap")
		_update_map_light_text()
		var tw: Tween = shade.create_tween()
		tw.tween_property(shade, "modulate:a", 0.0, 0.25)
		tw.tween_callback(shade.queue_free))
	await get_tree().process_frame
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.3, 0.3)
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_confetti(Vector2(get_viewport_rect().size.x * 0.5, get_viewport_rect().size.y * 0.42), 70)


func _dock_button(icon: String, text: String, color: Color, action: String, badge: int = 0) -> void:
	var b: Button = UiKit.button("", color, Color.WHITE, 30, Vector2(180, 180))
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	box.add_child(UiKit.label(icon, 72))
	box.add_child(UiKit.label(text, 30, Color.WHITE, color.darkened(0.45), 8))
	if badge > 0:
		var dot: Label = UiKit.label(str(badge), 34, Color.WHITE)
		dot.add_theme_stylebox_override("normal", UiKit.flat(COLOR_ACCENT, 28, 0, Color.TRANSPARENT, 4.0))
		dot.custom_minimum_size = Vector2(56, 56)
		dot.name = "Badge"
		dot.position = Vector2(132, -14)
		b.add_child(dot)
	b.pressed.connect(_on_dock.bind(action))
	_dock.add_child(b)


func _on_dock(action: String) -> void:
	AudioManager.play_sfx("tap")
	if action == "review":
		_start_review()
		return
	open_screen(action)


func open_screen(screen_name: String) -> Control:
	if not SCREENS.has(screen_name):
		push_warning("Okänd skärm: %s" % screen_name)
		return null
	var path: String = str(SCREENS[screen_name])
	var script: GDScript = load(path) as GDScript if ResourceLoader.exists(path) else null
	if script == null:
		push_warning("Kunde inte ladda %s" % path)
		return null
	var screen: Control = script.new() as Control
	if screen == null:
		return null
	if _open_screen != null and is_instance_valid(_open_screen):
		_open_screen.queue_free()
	add_child(screen)
	_open_screen = screen
	screen.connect("closed", func() -> void:
		_open_screen = null
		_update_mute_buttons()
		if screen.get("needs_refresh") == true:
			_refresh_map()
		else:
			_update_map_light())
	return screen


func _update_map_light_text() -> void:
	map_progress_label.text = "🔤 %d / %d shkronja     ⭐ %d" % [
		LevelManager.get_learned_count(), LevelManager.total_letters, LevelManager.collected_stars]


## Efter Albumi/Arusha/Ngjyros: uppdatera bara siffror, knapprad och Arushas kläder – bygg inte om kartan.
func _update_map_light() -> void:
	_update_map_light_text()
	if _arusha_marker != null and is_instance_valid(_arusha_marker):
		ArushaAvatar.dress(_arusha_marker, LevelManager.equipped)
	_refresh_dock()


# ---------- Moment 4: Lojë (minispel) ----------

func _start_mini_game() -> void:
	var station: Dictionary = LevelManager.get_station(station_index)
	var config: Dictionary = station.get("mini_game", {})
	var path: String = str(MINI_GAME_SCENES.get(str(config.get("type", "")), ""))
	if path == "" or not ResourceLoader.exists(path):
		_finish_station()
		return
	current_screen = Screen.GAME
	_update_step(5)
	_clear_children(game_layer)
	var scene: PackedScene = load(path) as PackedScene
	var game: MiniGameBase = scene.instantiate() as MiniGameBase if scene != null else null
	if game == null:
		_finish_station()
		return
	game_layer.add_child(game)
	game.game_finished.connect(_on_mini_game_finished)
	game.game_exited.connect(_on_mini_game_exited)
	game.start(LevelManager.game_config(station_index, config), station_letters)
	AudioManager.play_sfx("whoosh")


func _on_mini_game_finished(stars: int, game_score: int) -> void:
	if current_screen != Screen.GAME:
		return
	score += game_score
	LevelManager.add_collected_stars(stars)
	_clear_children(game_layer)
	_finish_station()


func _on_mini_game_exited() -> void:
	AudioManager.play_sfx("tap")
	_go_to_map()


# ---------- Resultat ----------

func _finish_station() -> void:
	current_screen = Screen.RESULT
	var stars: int = 3
	if mistakes > 4:
		stars = 1
	elif mistakes > 1:
		stars = 2
	var first_time: bool = LevelManager.get_station_stars(station_index) == 0
	LevelManager.complete_station(station_index, stars)
	if LevelManager.difficulty_level == "hard":
		LevelManager.bump_stat("hard_stations")
	LevelManager.check_medals()
	if first_time and LevelManager.is_station_unlocked(station_index + 1):
		_pending_unlock_from = station_index
	_show_result(stars)


func _show_result(stars: int) -> void:
	var session: int = _session_id
	result_overlay.visible = true
	result_overlay.modulate.a = 0.0
	result_title.text = "Bravo! Stacioni %d u krye!" % (station_index + 1)
	score_label.text = "Pikë: %d" % score
	var letters: PackedStringArray = PackedStringArray()
	for entry in station_letters:
		letters.append(str(entry["letter"]))
	var message: String = "Tani i di shkronjat: %s" % ", ".join(letters)
	var next_index: int = station_index + 1
	var next_unlocked: bool = LevelManager.is_station_unlocked(next_index)
	next_station_button.visible = next_unlocked
	_update_boss_button()
	if not next_unlocked and not LevelManager.get_station(next_index).is_empty():
		message += "\n🚧 Stacioni tjetër vjen së shpejti!"
	elif LevelManager.get_station(next_index).is_empty():
		message += "\n🏁 Arrite në fund të udhëtimit! 🎓 Diploma të pret te harta."
	result_message.text = message

	var star_nodes: Array[Label] = [star_1, star_2, star_3]
	for i in star_nodes.size():
		var star: Label = star_nodes[i]
		star.scale = Vector2.ZERO
		star.modulate = Color.WHITE if i < stars else Color(0.35, 0.35, 0.4, 0.35)

	await get_tree().process_frame
	if session != _session_id:
		return
	for star in star_nodes:
		star.pivot_offset = star.size * 0.5
	result_card.pivot_offset = result_card.size * 0.5
	result_card.scale = Vector2(0.7, 0.7)
	AudioManager.play_sfx("win")
	_confetti(Vector2(get_viewport_rect().size.x * 0.5, -20), 90, true)
	_result_rays()
	var tw: Tween = create_tween()
	tw.tween_property(result_overlay, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(result_card, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in star_nodes.size():
		var star: Label = star_nodes[i]
		if i < stars:
			tw.tween_callback(AudioManager.play_sfx.bind("star"))
		tw.tween_property(star, "scale", Vector2(1.25, 1.25), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "scale", Vector2.ONE, 0.12)


## Den roterande solstrålen bakom resultatkortet snurrar i evighet – ta bort den när kortet stängs.
func _free_result_rays() -> void:
	var old: Node = result_overlay.get_node_or_null("Rays")
	if old != null:
		result_overlay.remove_child(old)
		old.queue_free()


func _result_rays() -> void:
	_free_result_rays()
	var tex: Texture2D = _load_texture("res://images/map/sun_rays.png")
	if tex == null:
		return
	var rays: TextureRect = TextureRect.new()
	rays.name = "Rays"
	rays.texture = tex
	rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rays.size = Vector2(1500, 1500)
	rays.position = get_viewport_rect().size * 0.5 - rays.size * 0.5 + Vector2(0, -180)
	rays.pivot_offset = rays.size * 0.5
	rays.modulate = Color(1, 0.9, 0.5, 0.9)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_overlay.add_child(rays)
	result_overlay.move_child(rays, 1)
	var spin: Tween = rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 14.0).from(0.0)


## Ndërto: stationens första ord + två slumpade av de andra – olika varje gång.
func _pick_build_words(all_words: Array[Dictionary]) -> Array[Dictionary]:
	if all_words.size() <= 3:
		return all_words
	var rest: Array[Dictionary] = all_words.slice(1)
	rest.shuffle()
	var out: Array[Dictionary] = [all_words[0]]
	out.append_array(rest.slice(0, 2))
	return out


# ---------- Medaljer: banderoll som glider ner ovanpå allt ----------

var _medal_queue: Array[String] = []
var _medal_layer: CanvasLayer
var _medal_showing: bool = false


func _on_medal_unlocked(id: String) -> void:
	_medal_queue.append(id)
	if not _medal_showing:
		_show_next_medal()


func _show_next_medal() -> void:
	if _medal_queue.is_empty():
		_medal_showing = false
		return
	_medal_showing = true
	var m: Dictionary = Medals.find(_medal_queue.pop_front())
	if m.is_empty():
		_show_next_medal()
		return
	if _medal_layer == null:
		_medal_layer = CanvasLayer.new()
		_medal_layer.layer = 90
		add_child(_medal_layer)
	var w: float = get_viewport_rect().size.x
	var card: PanelContainer = PanelContainer.new()
	card.name = "MedalBanner"
	card.add_theme_stylebox_override("panel", _flat(Color("fff8e1"), 44, 10, Color("e0a100"), 22.0))
	card.custom_minimum_size = Vector2(w - 80.0, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medal_layer.add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var icon: Label = UiKit.label(str(m["icon"]), 110)
	row.add_child(icon)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var head: Label = UiKit.label("🏅 Medalje e re!", 38, Color("b07d00"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texts.add_child(head)
	var name_label: Label = UiKit.label(str(m["name"]), 54, COLOR_TEXT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texts.add_child(name_label)
	await get_tree().process_frame
	card.position = Vector2(40.0, -card.size.y - 20.0)
	AudioManager.play_sfx("star")
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "position:y", 60.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(Fx.bounce.bind(icon, 1.4)).set_delay(0.4)
	tw.tween_interval(2.2)
	tw.tween_property(card, "position:y", -card.size.y - 20.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		card.queue_free()
		_show_next_medal())


# ---------- Sfida e kurorës (stationens utmaning) ----------

var _boss_button: Button


func _update_boss_button() -> void:
	if _boss_button == null:
		_boss_button = UiKit.button("👑 Sfida e kurorës", Color("7b2cbf"), Color.WHITE, 50, Vector2(0, 150))
		_boss_button.name = "BossButton"
		_boss_button.pressed.connect(_start_boss)
		var box: Node = next_station_button.get_parent()
		box.add_child(_boss_button)
		box.move_child(_boss_button, next_station_button.get_index())
	var crowned: bool = LevelManager.has_crown(station_index)
	_boss_button.visible = not crowned and not _review_mode
	_boss_button.text = "👑 Sfida e kurorës"


func _start_boss() -> void:
	AudioManager.play_sfx("tap")
	_session_id += 1
	var session: int = _session_id
	result_overlay.visible = false
	_free_result_rays()
	current_screen = Screen.GAME
	_clear_children(game_layer)
	var scene: PackedScene = load(str(MINI_GAME_SCENES["boss"])) as PackedScene
	var game: MiniGameBase = scene.instantiate() as MiniGameBase if scene != null else null
	if game == null:
		_go_to_map()
		return
	game_layer.add_child(game)
	game.game_exited.connect(func() -> void:
		if session == _session_id:
			_clear_children(game_layer)
			_show_result(LevelManager.get_station_stars(station_index)))
	game.game_finished.connect(func(stars: int, _s: int) -> void:
		if session != _session_id:
			return
		_clear_children(game_layer)
		if stars > 0:
			LevelManager.set_crown(station_index)
			LevelManager.add_collected_stars(2)
		current_screen = Screen.RESULT
		_show_result(LevelManager.get_station_stars(station_index))
		if stars > 0:
			_show_toast("👑 Kurora është jotja! +2 ⭐")
			_confetti(Vector2(get_viewport_rect().size.x * 0.5, 600), 80)
		else:
			_boss_button.text = "👑 Provo përsëri")
	game.start(LevelManager.boss_config(station_index), station_letters)
	AudioManager.play_sfx("whoosh")


func _on_next_station_pressed() -> void:
	AudioManager.play_sfx("tap")
	_start_station(station_index + 1)


func _on_result_map_pressed() -> void:
	AudioManager.play_sfx("tap")
	_go_to_map()


# ======================================================================
# Hjälpfunktioner och effekter
# ======================================================================

func _highlight_word(word: String, letter: String) -> String:
	var length: int = letter.length()
	var head: String = word.substr(0, length)
	if head.to_lower() != letter.to_lower():
		return "[center]%s[/center]" % word
	return "[center][color=#%s]%s[/color]%s[/center]" % [COLOR_ACCENT.to_html(false), head, word.substr(length)]


func _set_image(entry: Dictionary, holder: PanelContainer, rect: TextureRect, fallback: Label) -> void:
	var color: Color = entry.get("color", COLOR_SECONDARY)
	holder.add_theme_stylebox_override("panel", _flat(color.lightened(0.35), 48, 10, color.darkened(0.15), 16.0))
	var texture: Texture2D = _load_texture(str(entry.get("image_path", "")))
	if texture != null:
		rect.texture = texture
		rect.visible = true
		fallback.visible = false
	else:
		rect.texture = null
		rect.visible = false
		fallback.visible = true
		fallback.text = str(entry.get("emoji", "❓"))


func _load_texture(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var resource: Resource = load(path)
	return resource as Texture2D


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _bounce(ctrl: Control, amount: float = 1.2) -> void:
	Fx.bounce(ctrl, amount)


func _wiggle(ctrl: Control) -> void:
	Fx.wiggle(ctrl)


func _shake(ctrl: Control) -> void:
	Fx.shake(ctrl)


func _flash(ctrl: Control, color: Color) -> void:
	Fx.flash(ctrl, color)


func _fly_star(from_global: Vector2) -> void:
	var star: Label = Label.new()
	star.text = "⭐"
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.add_theme_font_size_override("font_size", 110)
	add_child(star)
	var half: Vector2 = Vector2(60, 60)
	star.global_position = from_global - half
	star.pivot_offset = half
	var target: Vector2 = stars_label.global_position + stars_label.size * 0.5 - half
	var tw: Tween = create_tween()
	tw.tween_property(star, "scale", Vector2(1.4, 1.4), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(star, "global_position", target, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(star, "scale", Vector2(0.45, 0.45), 0.55)
	tw.tween_callback(star.queue_free)
	tw.tween_callback(AudioManager.play_sfx.bind("star"))
	tw.tween_callback(_bounce.bind(stars_label, 1.35))
