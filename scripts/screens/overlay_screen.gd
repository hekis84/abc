class_name OverlayScreen
extends Control
## Bas för helskärmsvyer (album, garderob, inspelning, diplom): bakgrund, rubrik och "Kthehu"-knapp.

signal closed

var body: VBoxContainer
var header_title: Label


func build(title: String, top: Color, bottom: Color, scrollable: bool = true) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var grad: Gradient = Gradient.new()
	grad.set_color(0, top)
	grad.set_color(1, bottom)
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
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

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 32)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 20)
	margin.add_child(root)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	root.add_child(row)
	var back: Button = UiKit.button("◀", UiKit.YELLOW, UiKit.TEXT, 54, Vector2(120, 120))
	back.pressed.connect(close)
	row.add_child(back)
	header_title = UiKit.label(title, 70, Color.WHITE, Color("1d3557"), 20)
	header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(header_title)
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(120, 0)
	row.add_child(spacer)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scrollable:
		var sc: ScrollContainer = ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.scroll_deadzone = 18
		root.add_child(sc)
		sc.add_child(body)
		UiKit.make_touch_scroll(sc)
	else:
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(body)


func close() -> void:
	AudioManager.play_sfx("tap")
	closed.emit()
	queue_free()
