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


## Gör en ScrollContainer lätt att dra med fingret, oavsett vad som ligger i den:
## - alla rutor/knappar i den (även sådana som läggs till senare) släpper igenom dragningen (MOUSE_FILTER_PASS)
## - en knapp man börjat trycka på avbryts när innehållet rört sig > CANCEL_PX, så att scroll aldrig blir ett tryck
##   (gäller även håll-in-knappar: button_up skickas så att deras timer stoppas)
const SCROLL_CANCEL_PX: float = 14.0

static func make_touch_scroll(sc: ScrollContainer) -> void:
	if sc.has_meta("touch_scroll"):
		return
	sc.set_meta("touch_scroll", true)
	sc.scroll_deadzone = 18
	var state: Dictionary = {"button": null, "start": Vector2.ZERO, "edits": [], "down": Vector2.ZERO}
	var cancel_check: Callable = func(_v: float) -> void:
		var b: Variant = state["button"]
		if b == null or not is_instance_valid(b):
			return
		var now: Vector2 = Vector2(sc.scroll_horizontal, sc.scroll_vertical)
		if now.distance_to(state["start"]) > SCROLL_CANCEL_PX:
			var btn: BaseButton = b
			state["button"] = null
			if not btn.disabled:
				btn.disabled = true   # nollställer knappens tryck-läge – släppet räknas inte som tryck
				btn.set_deferred("disabled", false)
			btn.button_up.emit()
	sc.get_v_scroll_bar().value_changed.connect(cancel_check)
	sc.get_h_scroll_bar().value_changed.connect(cancel_check)
	var prepare: Callable = func(node: Node) -> void:
		if not (node is Control) or node == sc or not sc.is_ancestor_of(node) or node.has_meta("touch_ready"):
			return
		node.set_meta("touch_ready", true)
		var c: Control = node
		if c is LineEdit or c is TextEdit:
			# textfält fångar alltid drag (textmarkering) – släpp igenom och öppna dem på ett kort tryck i stället
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			(state["edits"] as Array).append(c)
			return
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
		if c is BaseButton:
			var btn: BaseButton = c
			btn.button_down.connect(func() -> void:
				state["button"] = btn
				state["start"] = Vector2(sc.scroll_horizontal, sc.scroll_vertical))
			btn.button_up.connect(func() -> void:
				if state["button"] == btn:
					state["button"] = null)
	sc.gui_input.connect(func(e: InputEvent) -> void:
		var is_press: bool = (e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch
		if not is_press:
			return
		var p: Vector2 = sc.get_global_transform() * (e as InputEvent).get("position")
		if e.is_pressed():
			state["down"] = p
			return
		if p.distance_to(state["down"]) > 20.0:
			return
		for edit in state["edits"]:
			if not is_instance_valid(edit):
				continue
			var ed: Control = edit
			if ed.is_visible_in_tree() and ed.get_global_rect().has_point(p):
				ed.grab_focus()
				if ed is LineEdit:
					(ed as LineEdit).caret_column = (ed as LineEdit).text.length()
				return
			if ed.has_focus():
				ed.release_focus())
	var walk: Callable = func(root: Node, self_ref: Callable) -> void:
		prepare.call(root)
		for child in root.get_children():
			self_ref.call(child, self_ref)
	walk.call(sc, walk)
	var hook: Callable = func() -> void:
		var tree: SceneTree = sc.get_tree()
		if not tree.node_added.is_connected(prepare):
			tree.node_added.connect(prepare)
		sc.tree_exiting.connect(func() -> void:
			if tree.node_added.is_connected(prepare):
				tree.node_added.disconnect(prepare), CONNECT_ONE_SHOT)
	if sc.is_inside_tree():
		hook.call()
	else:
		sc.tree_entered.connect(hook, CONNECT_ONE_SHOT)
