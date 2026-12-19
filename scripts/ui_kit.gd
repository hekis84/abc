class_name UiKit
extends RefCounted
## Små gemensamma hjälpfunktioner för utseendet i de nya vyerna.

const TITLE_FONT_PATH: String = "res://fonts/Fredoka-Bold.ttf"
const EMOJI_FONT_PATH: String = "res://fonts/NotoColorEmoji.ttf"
const TEXT: Color = Color("1d2b3a")
const RED: Color = Color("e63946")
const GREEN: Color = Color("2b9348")
const YELLOW: Color = Color("ffbe0b")
const BLUE: Color = Color("3a86ff")

static var _title_font: Font


static func title_font() -> Font:
	if _title_font == null and ResourceLoader.exists(TITLE_FONT_PATH):
		var v: FontVariation = FontVariation.new()
		v.base_font = load(TITLE_FONT_PATH) as Font
		if ResourceLoader.exists(EMOJI_FONT_PATH):
			v.fallbacks = [load(EMOJI_FONT_PATH) as Font]
		_title_font = v
	return _title_font


static func flat(color: Color, radius: int, border_bottom: int = 0, border_color: Color = Color.TRANSPARENT, margin: float = 12.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	if border_bottom > 0:
		sb.border_width_bottom = border_bottom
		sb.border_color = border_color
	return sb


static func label(text: String, font_size: int, color: Color = TEXT, outline: Color = Color.TRANSPARENT, outline_size: int = 0) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline_size > 0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", outline_size)
	var f: Font = title_font()
	if f != null:
		l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Gemensam 3D-knappstil (tjock underkant som trycks ner). Används av kartan, momenten och skärmarna.
static func style_button(b: Button, bg: Color, fg: Color, font_size: int, radius: int = 34, margin: float = 16.0) -> void:
	var normal: StyleBoxFlat = flat(bg, radius, 10, bg.darkened(0.28), margin)
	var pressed: StyleBoxFlat = flat(bg.darkened(0.1), radius, 3, bg.darkened(0.28), margin)
	pressed.content_margin_top = margin + 7.0
	var disabled_bg: Color = bg.lerp(Color("c9d1dc"), 0.65)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", flat(disabled_bg, radius, 10, disabled_bg.darkened(0.2), margin))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", fg.lerp(Color("5c6b7a"), 0.6))
	if font_size > 0:
		b.add_theme_font_size_override("font_size", font_size)


static func button(text: String, bg: Color, fg: Color, font_size: int, min_size: Vector2) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, bg, fg, font_size)
	var f: Font = title_font()
	if f != null:
		b.add_theme_font_override("font", f)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		b.create_tween().tween_property(b, "scale", Vector2(0.94, 0.94), 0.06))
	b.button_up.connect(func() -> void:
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return b


## Rund siffer-/textbricka (t.ex. stationsnummer).
static func badge(text: String, size_px: int, fg: Color, bg: Color, radius: int) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(radius * 2, radius * 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", fg)
	l.add_theme_stylebox_override("normal", flat(bg, radius, 5, Color(0, 0, 0, 0.18), 0.0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = title_font()
	if f != null:
		l.add_theme_font_override("font", f)
	return l


static func pop(ctrl: Control, amount: float = 1.25) -> void:
	Fx.bounce(ctrl, amount)


static func shake(ctrl: Control) -> void:
	Fx.shake(ctrl, 14.0)


## Färg som går att läsa med vit text: pastellfärger blir mättade och lite mörkare, men behåller sin kulör.
static func readable(c: Color) -> Color:
	return Color.from_hsv(c.h, maxf(c.s, 0.72), minf(c.v, 0.86))
