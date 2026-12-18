extends OverlayScreen
## 🎨 Libri i ngjyrave – översikt över alla sidor (en per bokstav).

const PageScreen = preload("res://scripts/screens/coloring_page.gd")

var _grid: GridContainer


func _ready() -> void:
	build("Libri i ngjyrave", Color("ffc8dd"), Color("fff0f6"))
	body.add_child(UiKit.label("Zgjidh një faqe dhe ngjyrose! 🖍", 42, UiKit.TEXT))
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 18)
	body.add_child(_grid)
	_refresh()


func _refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for page in ColoringBook.pages():
		_grid.add_child(_thumb(page))


func _thumb(page: Dictionary) -> Control:
	var unlocked: bool = ColoringBook.is_unlocked(page)
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(300, 400)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb: StyleBoxFlat = UiKit.flat(Color.WHITE, 30, 10, Color("e5a3c0"), 10.0)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	var palette: Image = ColoringBook.load_palette(page)
	var view: TextureRect = ColoringBook.make_view(page, ImageTexture.create_from_image(palette))
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.offset_left = 12.0
	view.offset_top = 12.0
	view.offset_right = -12.0
	view.offset_bottom = -22.0
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(view)
	if not unlocked:
		view.modulate = Color(1, 1, 1, 0.35)
		var lock: Label = UiKit.label("🔒\nStacioni %d" % (int(page["station"]) + 1), 40, Color("9a6b80"))
		lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(lock)
		b.disabled = true
	elif ColoringBook.colored_ratio(page, palette) >= 0.8:
		var done: Label = UiKit.label("⭐", 60)
		done.position = Vector2(220, 4)
		b.add_child(done)
	b.pressed.connect(_open.bind(page))
	return b


func _open(page: Dictionary) -> void:
	AudioManager.play_sfx("tap")
	var screen: Control = PageScreen.new()
	screen.set("page", page)
	get_parent().add_child(screen)
	screen.connect("closed", _refresh)
