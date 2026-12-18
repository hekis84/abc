extends OverlayScreen
## 🎓 Diplomë – när alla 36 bokstäver är klara. Namnet skrivs in och diplomet kan sparas som bild.

var _name_edit: LineEdit
var _card: PanelContainer
var _name_label: Label
var _status: Label


func _ready() -> void:
	build("Diplomë", Color("ffd166"), Color("fff3d6"), false)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Shkruaj emrin..."
	_name_edit.text = LevelManager.child_name
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 120)
	_name_edit.add_theme_font_size_override("font_size", 52)
	_name_edit.add_theme_color_override("font_color", UiKit.TEXT)
	_name_edit.add_theme_color_override("font_placeholder_color", Color("9aa3ad"))
	_name_edit.add_theme_color_override("caret_color", UiKit.TEXT)
	_name_edit.add_theme_stylebox_override("normal", UiKit.flat(Color.WHITE, 30, 6, Color("e0a100"), 20.0))
	_name_edit.text_changed.connect(_on_name_changed)
	row.add_child(_name_edit)
	var save: Button = UiKit.button("💾 Ruaj", UiKit.GREEN, Color.WHITE, 44, Vector2(260, 120))
	save.pressed.connect(_save_image)
	row.add_child(save)
	_status = UiKit.label("", 34, UiKit.TEXT)
	body.add_child(_status)

	_card = PanelContainer.new()
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = UiKit.flat(Color("fffaf0"), 40, 0, Color.TRANSPARENT, 40.0)
	sb.set_border_width_all(18)
	sb.border_color = Color("e63946")
	_card.add_theme_stylebox_override("panel", sb)
	body.add_child(_card)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	_card.add_child(box)
	var eagle: TextureRect = TextureRect.new()
	eagle.texture = load("res://images/diploma/eagle.png") as Texture2D
	eagle.custom_minimum_size = Vector2(0, 170)
	eagle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eagle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(eagle)
	box.add_child(UiKit.label("DIPLOMË", 120, Color("e63946"), Color.WHITE, 12))
	box.add_child(UiKit.label("Kjo diplomë i jepet", 44, UiKit.TEXT))
	_name_label = UiKit.label("", 96, Color("3a86ff"), Color.WHITE, 10)
	box.add_child(_name_label)
	var why: Label = UiKit.label("për mësimin e të 36 shkronjave\ntë alfabetit shqip!", 46, UiKit.TEXT)
	box.add_child(why)
	box.add_child(UiKit.label("⭐".repeat(5), 70))
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 30)
	box.add_child(bottom)
	var bear: TextureRect = TextureRect.new()
	bear.texture = load("res://images/games/bear.png") as Texture2D
	bear.custom_minimum_size = Vector2(190, 190)
	bear.size = Vector2(190, 190)
	bear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bottom.add_child(bear)
	ArushaAvatar.dress(bear, LevelManager.equipped)
	var date: Dictionary = Time.get_date_dict_from_system()
	bottom.add_child(UiKit.label("Data:\n%02d.%02d.%d" % [int(date["day"]), int(date["month"]), int(date["year"])], 40, UiKit.TEXT))
	_on_name_changed(_name_edit.text)
	AudioManager.play_sfx("win")


func _on_name_changed(value: String) -> void:
	_name_label.text = value.strip_edges() if value.strip_edges() != "" else "..."
	LevelManager.set_child_name(value)


## Sparar diplomkortet som PNG (i appens mapp och, om det går, i telefonens Bilder-mapp).
func _save_image() -> void:
	_name_edit.release_focus()
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var rect: Rect2 = _card.get_global_rect()
	var xf: Transform2D = get_viewport().get_final_transform()
	var r: Rect2i = Rect2i(Vector2i(xf * rect.position), Vector2i(rect.size * xf.get_scale()))
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x <= 0 or r.size.y <= 0:
		_status.text = "Nuk u ruajt."
		return
	var part: Image = img.get_region(r)
	var file_name: String = "diploma_%s.png" % (LevelManager.child_name.to_lower().replace(" ", "_") if LevelManager.child_name != "" else "abc")
	part.save_png("user://" + file_name)
	var pictures: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pictures != "" and part.save_png(pictures.path_join(file_name)) == OK:
		_status.text = "✔ U ruajt te Fotot: %s" % file_name
	else:
		_status.text = "✔ U ruajt në aplikacion."
	AudioManager.play_sfx("star")
