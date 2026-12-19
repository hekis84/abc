extends OverlayScreen
## Målarvy för en ritbokssida: välj färg och tryck på en yta för att fylla den.

const COLORS: Array = [
	"e63946", "ff8c42", "ffd166", "8ac926", "2bb673", "4cc9f0", "3a86ff",
	"9d4edd", "ff70a6", "a0522d", "f4c095", "8d99ae", "1d2b3a", "ffffff",
]

var page: Dictionary = {}
var _palette: Image
var _palette_tex: ImageTexture
var _labels: Image
var _view: TextureRect
var _color: Color = Color("e63946")
var _swatches: Array[Button] = []
var _rewarded: bool = false


func _ready() -> void:
	build("%s – %s" % [str(page["letter"]), str(page["word"])], Color("ffc8dd"), Color("fff0f6"), false)
	_palette = ColoringBook.load_palette(page)
	_palette_tex = ImageTexture.create_from_image(_palette)
	_rewarded = ColoringBook.colored_ratio(page, _palette) >= 0.8
	var tex: Texture2D = load(str(page["labels"])) as Texture2D
	_labels = tex.get_image()
	if _labels.is_compressed():
		_labels.decompress()

	var frame: AspectRatioContainer = AspectRatioContainer.new()
	frame.ratio = 900.0 / 1100.0
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(frame)
	var card: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = UiKit.flat(Color.WHITE, 40, 0, Color.TRANSPARENT, 10.0)
	sb.shadow_color = Color(0.4, 0.1, 0.25, 0.2)
	sb.shadow_size = 18
	card.add_theme_stylebox_override("panel", sb)
	frame.add_child(card)
	_view = ColoringBook.make_view(page, _palette_tex)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.gui_input.connect(_on_view_input)
	card.add_child(_view)

	var swatches: GridContainer = GridContainer.new()
	swatches.columns = 7
	swatches.add_theme_constant_override("h_separation", 12)
	swatches.add_theme_constant_override("v_separation", 12)
	var center: CenterContainer = CenterContainer.new()
	center.add_child(swatches)
	body.add_child(center)
	for hex in COLORS:
		var c: Color = Color(str(hex))
		var s: Button = Button.new()
		s.custom_minimum_size = Vector2(118, 104)
		s.focus_mode = Control.FOCUS_NONE
		s.set_meta("color", c)
		s.pressed.connect(_pick.bind(s))
		swatches.add_child(s)
		_swatches.append(s)
	_pick(_swatches[0])

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	body.add_child(row)
	var reset: Button = UiKit.button("🔄 Fillo nga e para", UiKit.BLUE, Color.WHITE, 40, Vector2(470, 130))
	reset.pressed.connect(_reset)
	row.add_child(reset)
	var done: Button = UiKit.button("✔ Gati", UiKit.GREEN, Color.WHITE, 44, Vector2(330, 130))
	done.pressed.connect(close)
	row.add_child(done)


func _pick(s: Button) -> void:
	_color = s.get_meta("color")
	for sw in _swatches:
		var c: Color = sw.get_meta("color")
		var selected: bool = sw == s
		var box: StyleBoxFlat = UiKit.flat(c, 52, 0, Color.TRANSPARENT, 0.0)
		box.set_border_width_all(10 if selected else 4)
		box.border_color = UiKit.TEXT if selected else c.darkened(0.25)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			sw.add_theme_stylebox_override(st, box)
		sw.scale = Vector2(1.12, 1.12) if selected else Vector2.ONE
		sw.pivot_offset = sw.custom_minimum_size * 0.5
	AudioManager.play_sfx("tap")


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		fill_at((event as InputEventMouseButton).position)


## Fyller ytan under en punkt (i vyns lokala koordinater).
func fill_at(local: Vector2) -> bool:
	var px: Vector2i = Vector2i((local / _view.size) * Vector2(_labels.get_size()))
	if px.x < 0 or px.y < 0 or px.x >= _labels.get_width() or px.y >= _labels.get_height():
		return false
	var lab: Color = _labels.get_pixel(px.x, px.y)
	var id: int = int(round(lab.r * 255.0)) + int(round(lab.g * 255.0)) * 256
	if id <= 0:
		return false
	_palette.set_pixel(id % ColoringBook.PALETTE_SIZE, id / ColoringBook.PALETTE_SIZE, _color)
	_palette_tex.update(_palette)
	ColoringBook.save_palette(page, _palette)
	LevelManager.bump_stat("fills")
	AudioManager.play_sfx("pop")
	if not _rewarded and ColoringBook.colored_ratio(page, _palette) >= 0.8:
		_rewarded = true
		LevelManager.add_collected_stars(2)
		AudioManager.play_sfx("win")
		header_title.text = "Bravo! +2 ⭐"
		UiKit.pop(header_title, 1.2)
	return true


func _reset() -> void:
	_palette.fill(Color.WHITE)
	_palette.set_pixel(0, 0, Color.BLACK)
	_palette_tex.update(_palette)
	ColoringBook.save_palette(page, _palette)
	AudioManager.play_sfx("whoosh")
